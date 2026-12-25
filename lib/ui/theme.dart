import 'package:flutter/material.dart';

/// A dark plum desk under a lamp, white paper, and one ink for the voice.
abstract final class Tone {
  static const desk = Color(0xFF21141F);
  static const lamp = Color(0xFF4A2B42);
  static const text = Color(0xFFF6EEF3);
  static const soft = Color(0xFFC9B6C3);
  static const rose = Color(0xFFF0BFCD);
  static const glass = Color(0x14FFFFFF);
  static const edge = Color(0x29FFFFFF);

  static const paper = Color(0xFFFFFFFF);
  static const print = Color(0xFF231A22);
  static const printSoft = Color(0xFF6A5D67);
  static const voice = Color(0xFF9B3A5F);
  static const blank = Color(0xFFEDE8EC);
}

ThemeData studioTheme() {
  const scheme = ColorScheme.dark(
    primary: Tone.rose,
    onPrimary: Tone.desk,
    secondary: Tone.rose,
    onSecondary: Tone.desk,
    surface: Color(0xFF33212F),
    onSurface: Tone.text,
    error: Color(0xFFFFB4AB),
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
      cursorColor: Tone.rose,
      selectionColor: Color(0x66F0BFCD),
      selectionHandleColor: Tone.rose,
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
      hintStyle: const TextStyle(color: Color(0xFFA9949F)),
      hintMaxLines: 5,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(Tone.edge),
      enabledBorder: border(Tone.edge),
      focusedBorder: border(Tone.rose, 2),
      errorBorder: border(scheme.error),
      focusedErrorBorder: border(scheme.error, 2),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: Tone.text, borderRadius: BorderRadius.circular(6)),
      textStyle: const TextStyle(fontFamily: 'Familjen', fontSize: 14, color: Tone.print),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Tone.text,
      contentTextStyle: label.copyWith(color: Tone.print, fontWeight: FontWeight.w500),
      actionTextColor: Tone.voice,
      behavior: SnackBarBehavior.floating,
      width: 420,
      shape: shape,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: const Color(0xFF33212F),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}

/// The desk and the lamp over it.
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
            colors: const [Tone.lamp, Color(0xFF321E2E), Tone.desk],
            stops: const [0, .45, 1],
          ),
        ),
        child: child,
      );
}

/// The name: "CV" on a sheet with a folded corner, "Scanner" half written and
/// half still sound.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.height = 34});
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'CV Scanner',
        header: true,
        child: CustomPaint(size: Size(height * 5, height), painter: const _WordmarkPainter()),
      );
}

class _WordmarkPainter extends CustomPainter {
  const _WordmarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final w = h * 1.12;
    final fold = h * .3;
    final sheet = Path()
      ..moveTo(0, 0)
      ..lineTo(w - fold, 0)
      ..lineTo(w, fold)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(sheet, Paint()..color = Tone.paper);
    canvas.drawPath(
      Path()
        ..moveTo(w - fold, 0)
        ..lineTo(w - fold, fold)
        ..lineTo(w, fold)
        ..close(),
      Paint()..color = Tone.rose,
    );
    TextPainter word(String text, Color color, double fontSize, double spacing) => TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
              fontFamily: 'Familjen',
              fontWeight: FontWeight.w700,
              fontSize: fontSize,
              letterSpacing: spacing,
              color: color,
              height: 1,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
    final cv = word('CV', Tone.voice, h * .66, -h * .02);
    cv.paint(canvas, Offset((w - cv.width) / 2 - h * .02, h * .30));

    // Solid on top. Towards the foot it breaks into scan lines, each one thinner.
    final name = word('Scanner', Tone.text, h * 1.08, -h * .03);
    final at = Offset(
      w + h * .2,
      h - name.computeDistanceToActualBaseline(TextBaseline.alphabetic),
    );
    final printed = Path()..addRect(Rect.fromLTRB(at.dx - 4, -h, at.dx + name.width + 4, h * .7));
    var y = h * .745;
    for (final line in const [.075, .055, .035]) {
      printed.addRect(Rect.fromLTWH(at.dx - 4, y, name.width + 8, h * line));
      y += h * (line + .05);
    }
    canvas.save();
    canvas.clipPath(printed);
    name.paint(canvas, at);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WordmarkPainter old) => false;
}
