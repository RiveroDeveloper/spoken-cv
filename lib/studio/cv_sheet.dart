import 'package:flutter/material.dart';

import '../cv/cv_model.dart';
import '../ui/theme.dart';
import '../voice/ink.dart';

/// Voice being written on the page, in the place its words will take.
class SheetInk {
  const SheetInk({
    required this.section,
    required this.levels,
    required this.repaint,
    this.count,
    this.waiting = false,
  });
  final String section;
  final List<double> levels;
  final Listenable repaint;
  final int Function()? count;

  /// The recording ended and its words are on the way.
  final bool waiting;

  int get length => count?.call() ?? levels.length;
}

/// The CV as a sheet of A4 paper, drawn at print size and scaled to fit.
class CvSheet extends StatelessWidget {
  const CvSheet({
    super.key,
    required this.values,
    required this.lang,
    this.active,
    this.ink,
    this.only,
    this.onTap,
  });

  final CvValues values;
  final String lang;
  final String? active;
  final SheetInk? ink;

  /// Sections allowed to show. The rest stays blank paper. Null shows all.
  final Set<String>? only;
  final ValueChanged<String>? onTap;

  static const width = 595.0;
  static const _side = 42.0;
  static const _rail = 112.0;
  static const _body = TextStyle(
    fontFamily: 'Familjen',
    color: Tone.print,
    fontSize: 11.5,
    height: 1.45,
  );

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.fitWidth,
        alignment: Alignment.topCenter,
        child: Container(
          width: width,
          constraints: const BoxConstraints(minHeight: 842),
          padding: const EdgeInsets.symmetric(vertical: 30),
          decoration: BoxDecoration(
            color: Tone.paper,
            borderRadius: BorderRadius.circular(3),
            boxShadow: const [
              BoxShadow(color: Color(0x59100810), blurRadius: 44, offset: Offset(0, 24)),
              BoxShadow(color: Color(0x40100810), blurRadius: 6, offset: Offset(0, 2)),
            ],
          ),
          child: DefaultTextStyle(
            style: _body,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _block('personal_info', _header(), space: 14),
                for (final s in cvSections.skip(1)) _block(s.id, _section(s)),
              ],
            ),
          ),
        ),
      );

  bool _shows(String id) => only?.contains(id) ?? true;

  Widget _block(String id, Widget child, {double space = 9}) {
    final body = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      color: active == id ? const Color(0x0F9B3A5F) : const Color(0x009B3A5F),
      padding: EdgeInsets.symmetric(horizontal: _side, vertical: space),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        layoutBuilder: (now, before) => Stack(children: [...before, if (now != null) now]),
        child: KeyedSubtree(
          key: ValueKey('$id ${ink?.section == id} ${_shows(id)}'),
          child: child,
        ),
      ),
    );
    if (onTap == null) return body;
    final title = cvSections.firstWhere((s) => s.id == id).title;
    return Semantics(
      button: true,
      label: 'Edit $title on the page',
      child: Material(
        type: MaterialType.transparency,
        textStyle: _body, // or Material brings the light text of the desk
        child: InkWell(
          onTap: () => onTap!(id),
          hoverColor: const Color(0x0A9B3A5F),
          mouseCursor: SystemMouseCursors.click,
          child: body,
        ),
      ),
    );
  }

  Widget _inkLines(double width) {
    final mark = ink!;
    final lines = ListenableBuilder(
      listenable: mark.repaint,
      builder: (_, __) => SizedBox(
        width: width,
        height: InkPainter.heightFor(mark.length, width),
        child: CustomPaint(
          painter: InkPainter(
            levels: mark.levels,
            count: mark.count,
            color: Tone.voice,
            repaint: mark.repaint,
          ),
        ),
      ),
    );
    return Align(
      alignment: Alignment.topLeft,
      heightFactor: 1,
      child: mark.waiting ? _Breathing(child: lines) : lines,
    );
  }

  Widget _header() {
    if (ink?.section == 'personal_info') return _inkLines(width - _side * 2);
    if (!_shows('personal_info')) return const SizedBox(height: 84);
    final name = cvName(values);
    final job = (values['profesion'] ?? '').trim();
    final contact = cvContact(values);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          name.isEmpty ? 'Your name' : name,
          style: TextStyle(
            fontSize: 38,
            height: 1.05,
            letterSpacing: -.8,
            fontWeight: FontWeight.w700,
            color: name.isEmpty ? const Color(0xFFCFC6CC) : Tone.print,
          ),
        ),
        if (job.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(job, style: const TextStyle(fontSize: 15.5, color: Tone.voice, fontWeight: FontWeight.w500)),
        ],
        if (contact.isNotEmpty) ...[
          const SizedBox(height: 11),
          Wrap(
            spacing: 18,
            runSpacing: 2,
            children: [for (final c in contact) Text(c, style: const TextStyle(color: Tone.printSoft))],
          ),
        ],
      ],
    );
  }

  Widget _section(CvSection s) {
    if (ink?.section == s.id) {
      return _row(heading(s.title, lang), _inkLines(width - _side * 2 - _rail));
    }
    if (!_shows(s.id)) return const SizedBox(height: 30);
    final parts = [for (final p in cvParts(values, lang)) if (p.section == s.id) p];
    if (parts.isEmpty) {
      return _row(
        heading(s.title, lang),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final w in const [300.0, 220.0])
              Container(
                width: w,
                height: 6,
                margin: const EdgeInsets.only(top: 5, bottom: 5),
                decoration: BoxDecoration(color: Tone.blank, borderRadius: BorderRadius.circular(3)),
              ),
          ],
        ),
        faint: true,
      );
    }
    return Column(
      children: [
        for (final (i, p) in parts.indexed) ...[
          if (i > 0) const SizedBox(height: 16),
          _row(p.label, _entries(p.entries)),
        ],
      ],
    );
  }

  Widget _row(String label, Widget child, {bool faint = false}) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _rail,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: faint ? const Color(0xFFB9ADB5) : Tone.print,
                ),
              ),
            ),
          ),
          Expanded(child: child),
        ],
      );

  Widget _entries(List<CvEntry> entries) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, e) in entries.indexed) ...[
            if (i > 0) SizedBox(height: e.title == null ? 5 : 11),
            if (e.title != null) Text(e.title!, style: const TextStyle(fontWeight: FontWeight.w600)),
            for (final l in e.lines) Text(l),
            for (final b in e.bullets)
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(width: 12, child: Text('•', style: TextStyle(color: Tone.voice))),
                    Expanded(child: Text(b)),
                  ],
                ),
              ),
          ],
        ],
      );
}

class _Breathing extends StatefulWidget {
  const _Breathing({required this.child});
  final Widget child;

  @override
  State<_Breathing> createState() => _BreathingState();
}

class _BreathingState extends State<_Breathing> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 1.0, end: .4).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
        child: widget.child,
      );
}

/// The example writing itself: strokes first, then the words they stood for.
class ExampleSheet extends StatefulWidget {
  const ExampleSheet({super.key});

  @override
  State<ExampleSheet> createState() => _ExampleSheetState();
}

class _ExampleSheetState extends State<ExampleSheet> with SingleTickerProviderStateMixin {
  // Section and how many strokes it takes to say it.
  static const _script = [
    ('personal_info', 230),
    ('professional_profile', 350),
    ('work_experience', 520),
    ('education', 110),
    ('skills', 190),
    ('languages', 110),
  ];
  static const _perSecond = 165;
  static const _rest = 70; // strokes' worth of pause while the words settle

  static final _levels = [for (var i = 0; i < 520; i++) speechLevel(i)];
  static final _total = _script.fold(0, (n, s) => n + s.$2 + _rest);

  late final _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _total * 1000 ~/ _perSecond),
  );
  int _at = 0;
  bool _speaking = true;
  int _strokes = 0;

  @override
  void initState() {
    super.initState();
    _c.addListener(_tick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else if (_c.status == AnimationStatus.dismissed) {
      _c.forward();
    }
  }

  void _tick() {
    var left = (_c.value * _total).floor();
    var at = 0;
    while (at < _script.length && left >= _script[at].$2 + _rest) {
      left -= _script[at].$2 + _rest;
      at++;
    }
    final speaking = at < _script.length && left < _script[at].$2;
    _strokes = left;
    if (at != _at || speaking != _speaking) {
      setState(() {
        _at = at;
        _speaking = speaking;
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Example of a finished CV',
        image: true,
        child: ExcludeSemantics(
          child: CvSheet(
            values: cvExample,
            lang: 'en',
            only: {
              for (final (i, s) in _script.indexed)
                if (i < _at || (i == _at && !_speaking)) s.$1,
            },
            ink: _speaking && _at < _script.length
                ? SheetInk(
                    section: _script[_at].$1,
                    levels: _levels,
                    repaint: _c,
                    count: () => _strokes,
                  )
                : null,
          ),
        ),
      );
}
