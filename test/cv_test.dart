import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scanner_personal/cv/cv_model.dart';
import 'package:scanner_personal/cv/cv_pdf.dart';
import 'package:scanner_personal/studio/cv_sheet.dart';
import 'package:scanner_personal/ui/theme.dart';
import 'package:scanner_personal/voice/ink.dart';
import 'package:scanner_personal/voice/transcriber.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every field that is filled reaches the page', () {
    final values = {for (final k in cvKeys) k: 'value of $k'};
    final shown = [
      cvName(values),
      values['profesion']!,
      ...cvContact(values),
      for (final p in cvParts(values, 'en'))
        for (final e in p.entries) ...[if (e.title != null) e.title!, ...e.lines, ...e.bullets],
    ].join('\n');
    for (final k in cvKeys) {
      expect(shown, contains('value of $k'), reason: k);
    }
  });

  test('jobs split into title, lines and bullets', () {
    final jobs = cvParts(cvExample, 'es').firstWhere((p) => p.label == 'Experiencia').entries;
    expect(jobs, hasLength(2));
    expect(jobs.first.title, startsWith('Senior product designer'));
    expect(jobs.first.bullets, hasLength(2));
  });

  test('reads the reply of the model, however it is wrapped', () {
    final about = cvSections.first;
    expect(readFields('<think>{x}</think>```json\n{"nombres":"Ana","telefono":300,}\n```', about),
        {'nombres': 'Ana', 'telefono': '300'});
    expect(readFields('{"nombres":null,"correo":"N/A","otra":"x"}', about), isEmpty);
    expect(readFields('{"profesion":"web developer","correo":"ana@mail.com"}', about),
        {'profesion': 'Web developer', 'correo': 'ana@mail.com'});
    expect(readFields('sorry', about), isNull);
    expect(readFields('{"habilidades":["Dart","SQL"]}', cvSections[4]), {'habilidades': 'Dart, SQL'});
  });

  test('the PDF holds text and grows past one page', () async {
    final one = await buildCvPdf(cvExample, 'en');
    expect(latin1.decode(one.sublist(0, 5)), '%PDF-');
    int pages(List<int> b) => RegExp(r'/Type\s*/Page\b(?!s)').allMatches(latin1.decode(b)).length;
    expect(pages(one), 1);
    final long = await buildCvPdf({
      ...cvExample,
      'experiencia_laboral': List.generate(30, (i) => 'Job $i, Place\n- Did one thing\n- And another').join('\n\n'),
      'perfil_profesional': 'Una frase larga con ñ y acentos. ' * 400,
    }, 'es');
    expect(pages(long), greaterThan(2));
    await buildCvPdf({'nombres': 'Иван Ωmega'}, 'en');
  });

  test('reads the basics when no model answers', () {
    expect(readAbout('Hola, me llamo Laura Sofía Gómez Pérez. Mi correo es laura@ejemplo.com y mi teléfono 300 123 4567.'), {
      'nombres': 'Laura Sofía',
      'apellidos': 'Gómez Pérez',
      'correo': 'laura@ejemplo.com',
      'telefono': '300 123 4567',
    });
    expect(readAbout('I like boats'), isEmpty);
  });

  testWidgets('the page prints dark text while it is being edited', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: studioTheme(),
      home: Scaffold(
        body: SingleChildScrollView(child: CvSheet(values: cvExample, lang: 'en', onTap: (_) {})),
      ),
    ));
    final text = tester.element(find.textContaining('Spanish, native'));
    expect(DefaultTextStyle.of(text).style.color, Tone.print);
  });

  test('links and file names', () {
    expect(linkFor('ana@mail.com'), 'mailto:ana@mail.com');
    expect(linkFor('github.com/ana'), 'https://github.com/ana');
    expect(linkFor('+57 300 000 0000'), isNull);
    expect(linkFor('Medellín, Colombia'), isNull);
    expect(cvFileName({'nombres': 'Ana/B', 'apellidos': 'Ruiz'}), 'AnaB Ruiz CV.pdf');
  });

  testWidgets('the example writes itself and ends complete', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: ExampleSheet())),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Elena Marín Soto'), findsNothing);
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    expect(find.text('Elena Marín Soto'), findsOneWidget);
    expect(find.textContaining('Spanish, native'), findsOneWidget);
  });

  test('voice ink wraps like writing', () {
    expect(InkPainter.heightFor(0, 320), InkPainter.line);
    expect(InkPainter.heightFor(101, 320), InkPainter.line * 2);
  });
}
