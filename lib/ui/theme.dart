import 'package:flutter/material.dart';

/// A pale desk by a window, white paper, and one pen: ballpoint blue is kept
/// for the voice and for what you can press.
abstract final class Tone {
  static const desk = Color(0xFFC3D0DA);
  static const window = Color(0xFFEAF0F4);
  static const text = Color(0xFF14202B);
  static const soft = Color(0xFF435463);
  static const pen = Color(0xFF1D3F9E);
  static const glass = Color(0x8CFFFFFF);
  static const edge = Color(0x3814202B);

  static const paper = Color(0xFFFFFFFF);
  static const print = Color(0xFF14202B);
  static const printSoft = Color(0xFF566573);
  static const blank = Color(0xFFE6EBEF);
  static const faint = Color(0xFF9AA7B2);
}

ThemeData studioTheme() {
  const scheme = ColorScheme.light(
    primary: Tone.pen,
    onPrimary: Colors.white,
    secondary: Tone.pen,
    onSecondary: Colors.white,
    surface: Color(0xFFF4F7F9),
    onSurface: Tone.text,
    error: Color(0xFFA3262B),
  );
  const label = TextStyle(fontFamily: 'Familjen', fontSize: 16, fontWeight: FontWeight.w600);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: c, width: w),
      );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Familjen',
    scaffoldBackgroundColor: Tone.desk,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: Tone.pen,
      selectionColor: Color(0x401D3F9E),
      selectionHandleColor: Tone.pen,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        textStyle: label,
        shape: shape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        foregroundColor: Tone.text,
        side: const BorderSide(color: Tone.edge),
        textStyle: label,
        shape: shape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        foregroundColor: Tone.text,
        textStyle: label.copyWith(fontWeight: FontWeight.w500),
        shape: shape,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Tone.glass,
      hintStyle: const TextStyle(color: Color(0xFF61707D)),
      hintMaxLines: 5,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(Tone.edge),
      enabledBorder: border(Tone.edge),
      focusedBorder: border(Tone.pen, 2),
      errorBorder: border(scheme.error),
      focusedErrorBorder: border(scheme.error, 2),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: Tone.text, borderRadius: BorderRadius.circular(6)),
      textStyle: const TextStyle(fontFamily: 'Familjen', fontSize: 14, color: Colors.white),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Tone.text,
      contentTextStyle: label.copyWith(color: Colors.white, fontWeight: FontWeight.w500),
      actionTextColor: const Color(0xFFB4C8FF),
      behavior: SnackBarBehavior.floating,
      width: 420,
      shape: shape,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: const Color(0xFFF4F7F9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}

/// The desk and the light that falls on it.
class Desk extends StatelessWidget {
  const Desk({super.key, required this.child, this.lamp = const Alignment(.55, -.35)});
  final Widget child;
  final Alignment lamp;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: lamp,
            radius: 1.15,
            colors: const [Tone.window, Color(0xFFD9E3EA), Tone.desk],
            stops: const [0, .45, 1],
          ),
        ),
        child: child,
      );
}

/// The name, "Vivavoz": said out loud. Its V is five beats of sound.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.height = 32});
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Vivavoz',
        header: true,
        child: CustomPaint(size: Size(height * 4.62, height), painter: const _WordmarkPainter()),
      );
}

class _WordmarkPainter extends CustomPainter {
  const _WordmarkPainter();

  // Top and foot of each beat, in the 32 units of the capital's height.
  static const _beats = [(0.0, 13.0), (9.0, 24.0), (19.0, 32.0), (9.0, 24.0), (0.0, 13.0)];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.height / 32);
    final pen = Paint()
      ..color = Tone.pen
      ..strokeWidth = 4.4
      ..strokeCap = StrokeCap.round;
    for (final (i, (top, foot)) in _beats.indexed) {
      final x = 2.2 + i * 6.2;
      canvas.drawLine(Offset(x, top + 2.2), Offset(x, foot - 2.2), pen);
    }
    final rest = TextPainter(
      text: const TextSpan(
        text: 'ivavoz',
        style: TextStyle(
          fontFamily: 'Familjen',
          fontWeight: FontWeight.w700,
          fontSize: 44,
          letterSpacing: -1.2,
          color: Tone.text,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    rest.paint(canvas, Offset(30.5, 32 - rest.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
  }

  @override
  bool shouldRepaint(_WordmarkPainter old) => false;
}
