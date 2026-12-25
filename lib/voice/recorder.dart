import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import 'ink.dart';

class Take {
  const Take(this.bytes, this.type, this.url, this.length);
  final Uint8List bytes;
  final String type;
  final String url;
  final Duration length;
}

/// The microphone. Collects the audio and the loudness that draws the ink.
class VoiceRecorder {
  static const longest = Duration(minutes: 3);
  static const _beat = Duration(milliseconds: 60);

  final ink = VoiceInk();
  final elapsed = ValueNotifier(Duration.zero);

  web.MediaStream? _stream;
  web.MediaRecorder? _media;
  Completer<void>? _stopped;
  web.AudioContext? _context;
  Timer? _timer;
  web.HTMLAudioElement? _player;
  final _chunks = <web.Blob>[];

  /// Returns what went wrong, or null once the microphone is live.
  Future<String?> start({required VoidCallback onLimit}) async {
    stopPlaying();
    try {
      _stream = await web.window.navigator.mediaDevices
          .getUserMedia(web.MediaStreamConstraints(audio: true.toJS))
          .toDart;
    } catch (e) {
      debugPrint('Microphone: $e');
      if ('$e'.contains('NotFound')) return 'No microphone was found. You can type instead.';
      return 'The microphone is blocked. Allow it from the address bar, or type instead.';
    }
    try {
      _chunks.clear();
      final type = const ['audio/webm', 'audio/mp4', 'audio/ogg']
          .where((t) => web.MediaRecorder.isTypeSupported(t))
          .firstOrNull;
      final media = type == null
          ? web.MediaRecorder(_stream!)
          : web.MediaRecorder(_stream!, web.MediaRecorderOptions(mimeType: type));
      final stopped = _stopped = Completer<void>();
      media.ondataavailable = ((web.BlobEvent event) {
        if (event.data.size > 0) _chunks.add(event.data);
      }).toJS;
      media.onstop = ((web.Event _) {
        if (!stopped.isCompleted) stopped.complete();
      }).toJS;
      _media = media;

      final context = _context = web.AudioContext();
      final meter = context.createAnalyser()..fftSize = 1024;
      context.createMediaStreamSource(_stream!).connect(meter);
      final buffer = JSUint8Array.withLength(1024);
      final watch = Stopwatch()..start();
      media.start();
      ink.clear();
      elapsed.value = Duration.zero;
      _timer = Timer.periodic(_beat, (_) {
        meter.getByteTimeDomainData(buffer);
        final samples = buffer.toDart;
        var sum = 0.0;
        for (final s in samples) {
          sum += (s - 128) * (s - 128);
        }
        ink.add(math.min(1, math.sqrt(sum / samples.length) / 128 * 5));
        elapsed.value = watch.elapsed;
        if (watch.elapsed >= longest) onLimit();
      });
      return null;
    } catch (e) {
      debugPrint('Recorder: $e');
      _release();
      return 'The recording could not start. Try again, or type instead.';
    }
  }

  Future<Take?> stop() async {
    final media = _media;
    if (media == null) return null;
    _timer?.cancel();
    if (media.state != 'inactive') {
      media.stop();
      await _stopped!.future.timeout(const Duration(seconds: 5), onTimeout: () {});
    }
    final type = (media.mimeType.isEmpty ? 'audio/webm' : media.mimeType).split(';').first;
    _release();
    final blob = web.Blob(_chunks.toJS, web.BlobPropertyBag(type: type));
    final bytes = (await blob.arrayBuffer().toDart).toDart.asUint8List();
    return Take(bytes, type, web.URL.createObjectURL(blob), elapsed.value);
  }

  /// Plays a take back. [onEnd] fires when it reaches the end or cannot play.
  void play(Take take, VoidCallback onEnd) {
    stopPlaying();
    final player = _player = web.HTMLAudioElement()..src = take.url;
    player.onended = ((web.Event _) => onEnd()).toJS;
    player.play().toDart.then<void>((_) {}, onError: (Object _) => onEnd());
  }

  void stopPlaying() {
    _player?.pause();
    _player = null;
  }

  void forget(Take? take) {
    if (take != null) web.URL.revokeObjectURL(take.url);
  }

  void _release() {
    _timer?.cancel();
    _stream?.getTracks().toDart.forEach((t) => t.stop());
    _context?.close();
    _stream = null;
    _media = null;
    _context = null;
  }

  void dispose() {
    stopPlaying();
    _release();
  }
}
