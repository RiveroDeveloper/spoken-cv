// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:async';
import 'dart:html' as html;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:web_audio' as web_audio;

import 'package:flutter/foundation.dart';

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

  html.MediaStream? _stream;
  html.MediaRecorder? _media;
  web_audio.AudioContext? _context;
  Timer? _timer;
  html.AudioElement? _player;
  final _chunks = <html.Blob>[];

  /// Returns what went wrong, or null once the microphone is live.
  Future<String?> start({required VoidCallback onLimit}) async {
    stopPlaying();
    final devices = html.window.navigator.mediaDevices;
    if (devices == null) return 'This browser cannot record. You can type instead.';
    try {
      _stream = await devices.getUserMedia({'audio': true});
    } catch (e) {
      final text = '$e';
      if (text.contains('NotFound')) return 'No microphone was found. You can type instead.';
      return 'The microphone is blocked. Allow it from the address bar, or type instead.';
    }
    try {
      _chunks.clear();
      final type = const ['audio/webm', 'audio/mp4', 'audio/ogg']
          .where(html.MediaRecorder.isTypeSupported)
          .firstOrNull;
      final media = html.MediaRecorder(_stream!, {if (type != null) 'mimeType': type});
      media.addEventListener('dataavailable', (event) {
        final data = (event as html.BlobEvent).data;
        if (data != null && data.size > 0) _chunks.add(data);
      });
      _media = media;

      final context = _context = web_audio.AudioContext();
      final meter = context.createAnalyser()..fftSize = 1024;
      context.createMediaStreamSource(_stream!).connectNode(meter);
      final samples = Uint8List(1024);
      final watch = Stopwatch()..start();
      media.start();
      ink.clear();
      elapsed.value = Duration.zero;
      _timer = Timer.periodic(_beat, (_) {
        meter.getByteTimeDomainData(samples);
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
    final stopped = media.on['stop'].first;
    if (media.state != 'inactive') {
      media.stop();
      await stopped.timeout(const Duration(seconds: 5), onTimeout: () => html.Event('stop'));
    }
    final type = (media.mimeType ?? 'audio/webm').split(';').first;
    _release();
    final blob = html.Blob(_chunks, type);
    final reader = html.FileReader()..readAsArrayBuffer(blob);
    await reader.onLoadEnd.first;
    final result = reader.result;
    final bytes = result is ByteBuffer
        ? Uint8List.view(result)
        : Uint8List.fromList((result as List?)?.cast<int>() ?? const []);
    return Take(bytes, type, html.Url.createObjectUrlFromBlob(blob), elapsed.value);
  }

  /// Plays a take back. [onEnd] also fires when it is stopped.
  void play(Take take, VoidCallback onEnd) {
    stopPlaying();
    final player = _player = html.AudioElement(take.url);
    player.onEnded.first.then((_) => onEnd());
    player.play().catchError((Object _) => onEnd());
  }

  void stopPlaying() {
    _player?.pause();
    _player = null;
  }

  void forget(Take? take) {
    if (take != null) html.Url.revokeObjectUrl(take.url);
  }

  void _release() {
    _timer?.cancel();
    _stream?.getTracks().forEach((t) => t.stop());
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
