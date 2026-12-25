import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Loudness over time, one value per beat.
class VoiceInk extends ChangeNotifier {
  final levels = <double>[];

  void add(double level) {
    levels.add(level.clamp(0, 1).toDouble());
    notifyListeners();
  }

  void clear() {
    levels.clear();
    notifyListeners();
  }
}

/// A steady, speech-like loudness for the example. Same input, same shape.
double speechLevel(int i) {
  final word = math.sin(i * .31) * math.sin(i * .073 + 1.3);
  final grain = (math.sin(i * 12.9898) * 43758.5453).abs() % 1;
  final pause = math.sin(i * .12 + 2) > .82 ? .08 : 1.0;
  return ((.22 + word.abs() * .7) * (.45 + grain * .55) * pause).clamp(.05, 1).toDouble();
}

/// Draws loudness as short strokes that fill a line and move to the next,
/// the way writing does.
class InkPainter extends CustomPainter {
  InkPainter({required this.levels, required this.color, super.repaint, this.count});
  final List<double> levels;
  final Color color;

  /// How many strokes to show. All of them when null.
  final int Function()? count;

  static const step = 3.2;
  static const line = 15.0;

  static int perLine(double width) => math.max(1, (width / step).floor());
  static double heightFor(int count, double width) =>
      math.max(1, (count / perLine(width)).ceil()) * line;

  @override
  void paint(Canvas canvas, Size size) {
    final per = perLine(size.width);
    final n = math.min(count?.call() ?? levels.length, levels.length);
    final pen = Paint()
      ..color = color
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < n; i++) {
      final x = (i % per) * step + 1;
      final y = (i ~/ per) * line + line / 2;
      final h = .4 + levels[i] * (line * .42);
      canvas.drawLine(Offset(x, y - h), Offset(x, y + h), pen);
    }
  }

  @override
  bool shouldRepaint(InkPainter old) => old.levels != levels || old.color != color;
}

/// The strokes under the record button: the last few seconds, newest at the right.
class LiveInk extends StatelessWidget {
  const LiveInk(this.ink, {super.key, required this.color});
  final VoiceInk ink;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _LivePainter(ink, color), size: const Size(double.infinity, 48));
}

class _LivePainter extends CustomPainter {
  _LivePainter(this.ink, this.color) : super(repaint: ink);
  final VoiceInk ink;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 5.0;
    final room = size.width ~/ step;
    final levels = ink.levels;
    final pen = Paint()
      ..color = color
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < room; i++) {
      final at = levels.length - room + i;
      final level = at < 0 ? 0.0 : levels[at];
      final x = i * step + 2;
      final h = 1 + level * (size.height * .46);
      canvas.drawLine(
        Offset(x, size.height / 2 - h),
        Offset(x, size.height / 2 + h),
        pen..color = color.withValues(alpha: at < 0 ? .25 : 1),
      );
    }
  }

  @override
  bool shouldRepaint(_LivePainter old) => old.color != color;
}
