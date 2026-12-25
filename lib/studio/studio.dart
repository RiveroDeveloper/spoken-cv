import 'dart:async';

import 'package:flutter/material.dart';

import '../account/account.dart';
import '../account/account_screen.dart';
import '../cv/cv_model.dart';
import '../cv/cv_pdf.dart';
import '../cv/cv_store.dart';
import '../cv/download.dart';
import '../ui/theme.dart';
import '../voice/recorder.dart';
import '../voice/transcriber.dart';
import 'cv_sheet.dart';
import 'section_panel.dart';

class Studio extends StatefulWidget {
  const Studio({super.key, required this.store});
  final CvStore store;

  @override
  State<Studio> createState() => _StudioState();
}

class _StudioState extends State<Studio> {
  final _recorder = VoiceRecorder();
  final _transcriber = Transcriber();
  final _panelScroll = ScrollController();
  final _takes = <String, Take>{};
  final _heard = <String, String>{};
  final _problems = <String, String>{};

  late bool _started = !widget.store.isEmpty;
  int _index = 0;
  VoiceStep _step = VoiceStep.ready;
  String? _voiceIn; // the section being recorded or written down
  bool _playing = false;
  bool _printing = false;
  bool _showPage = false; // phones: the page instead of the panel

  CvStore get _store => widget.store;
  CvSection get _section => cvSections[_index];

  @override
  void dispose() {
    _recorder.dispose();
    _panelScroll.dispose();
    super.dispose();
  }

  void _go(int i) {
    if (_step == VoiceStep.listening || _step == VoiceStep.asking) return;
    _recorder.stopPlaying();
    setState(() {
      _index = i;
      _started = true;
      _playing = false;
      _showPage = false;
    });
    if (_step == VoiceStep.ready) _recorder.ink.clear();
    if (_panelScroll.hasClients) _panelScroll.jumpTo(0);
  }

  Future<void> _record() async {
    if (_step == VoiceStep.listening) return _finish();
    if (_step != VoiceStep.ready) return;
    final id = _section.id;
    setState(() {
      _started = true;
      _step = VoiceStep.asking;
      _playing = false;
      _problems.remove(id);
    });
    final problem = await _recorder.start(onLimit: _finish);
    if (!mounted) return;
    setState(() {
      if (problem != null) {
        _problems[id] = problem;
        _step = VoiceStep.ready;
      } else {
        _voiceIn = id;
        _step = VoiceStep.listening;
      }
    });
  }

  Future<void> _finish() async {
    if (_step != VoiceStep.listening) return;
    final id = _voiceIn!;
    setState(() => _step = VoiceStep.hearing);
    final take = await _recorder.stop();
    if (!mounted) return;
    if (take == null || take.bytes.isEmpty || take.length < const Duration(seconds: 1)) {
      _settle(id, problem: 'That was too short. Press once to start and again when you finish.');
      return;
    }
    _recorder.forget(_takes[id]);
    _takes[id] = take;
    await _write(id);
  }

  /// Recording to words to fields. Runs again on "Try again", with the same audio.
  Future<void> _write(String id) async {
    final section = cvSections.firstWhere((s) => s.id == id);
    final take = _takes[id];
    if (take == null) return;
    setState(() {
      _voiceIn = id;
      _step = VoiceStep.hearing;
      _problems.remove(id);
    });
    try {
      final heard = await _transcriber.hear(take.bytes, take.type);
      if (!mounted) return;
      setState(() {
        _heard[id] = heard.text;
        _step = VoiceStep.sorting;
      });
      final found = await _transcriber.sort(heard.text, section);
      if (!mounted) return;
      final before = _store.values;
      final basics = found == null && section.fallback == null ? readAbout(heard.text) : const <String, String>{};
      if (found != null) {
        _store.merge(found);
      } else if (basics.isNotEmpty) {
        _store.merge(basics);
      } else if (section.fallback case final key?) {
        final old = (before[key] ?? '').trim();
        _store.merge({key: old.isEmpty ? heard.text : '$old\n\n${heard.text}'});
      }
      _store.heard(heard.language);
      _settle(
        id,
        problem: found != null
            ? null
            : basics.isNotEmpty
                ? 'We placed only what we were sure of. Check what we heard for the rest.'
                : section.fallback == null
                    ? 'We heard you, but could not place it. Open what we heard and copy it into the fields.'
                    : 'We wrote your exact words, but could not tidy them up. Edit them below.',
      );
      if (found != null || section.fallback != null || basics.isNotEmpty) {
        _say('${section.title} written', undo: () => _store.replace(before));
      }
    } on VoiceProblem catch (e) {
      if (mounted) _settle(id, problem: e.message);
    }
  }

  void _settle(String id, {String? problem}) => setState(() {
        _step = VoiceStep.ready;
        _voiceIn = null;
        if (problem != null) _problems[id] = problem;
      });

  void _play() {
    final take = _takes[_section.id];
    if (take == null) return;
    if (_playing) {
      _recorder.stopPlaying();
      setState(() => _playing = false);
      return;
    }
    setState(() => _playing = true);
    _recorder.play(take, () {
      if (mounted) setState(() => _playing = false);
    });
  }

  Future<void> _download() async {
    if (_store.isEmpty) {
      _say('The page is still empty. Say or type something first.');
      return;
    }
    setState(() => _printing = true);
    // Lets the button show its new state before the work begins.
    await Future<void>.delayed(const Duration(milliseconds: 40));
    try {
      final bytes = await buildCvPdf(_store.values, _store.lang);
      downloadPdf(bytes, cvFileName(_store.values));
      _say('Your PDF is in your downloads');
    } catch (e) {
      debugPrint('PDF: $e');
      _say('The PDF could not be made. Try again.');
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  void _say(String text, {VoidCallback? undo}) {
    if (!mounted) return;
    final narrow = MediaQuery.sizeOf(context).width < 480;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(text),
        width: narrow ? MediaQuery.sizeOf(context).width - 32 : null,
        duration: Duration(seconds: undo == null ? 4 : 8),
        action: undo == null ? null : SnackBarAction(label: 'Undo', onPressed: undo),
      ));
  }

  void _startOver() {
    final before = _store.values;
    _recorder.stopPlaying();
    _takes.values.forEach(_recorder.forget);
    setState(() {
      _takes.clear();
      _heard.clear();
      _problems.clear();
      _index = 0;
      _started = false;
      _showPage = false;
    });
    _recorder.ink.clear();
    _store.replace({});
    _say('The page is blank again', undo: () {
      _store.replace(before);
      if (mounted) setState(() => _started = true);
    });
  }

  void _openExample() {
    _store.replace(cvExample);
    _go(0);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Desk(
          child: SafeArea(
            child: ListenableBuilder(
              listenable: _store,
              builder: (context, _) => LayoutBuilder(
                builder: (context, box) => box.maxWidth >= 900 ? _wide(box) : _narrow(box),
              ),
            ),
          ),
        ),
      );

  Widget _wide(BoxConstraints box) {
    final side = box.maxWidth >= 1240 ? 64.0 : 32.0;
    final panel = (box.maxWidth * .36).clamp(400.0, 520.0);
    return Column(
      children: [
        Padding(padding: EdgeInsets.fromLTRB(side, 20, side, 12), child: _bar(true)),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: panel + side + 12,
                child: _started
                    ? SingleChildScrollView(
                        controller: _panelScroll,
                        padding: EdgeInsets.fromLTRB(side, 8, 12, 40),
                        child: _panel(),
                      )
                    : Center(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(side, 0, 12, 72),
                          child: _opening(box.maxWidth >= 1240 ? 76 : 60),
                        ),
                      ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(44, 8, side, 56),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: SizedBox(
                        width: double.infinity,
                        child: _started ? _sheet() : _example(),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _narrow(BoxConstraints box) {
    final side = box.maxWidth < 480 ? 18.0 : 40.0;
    if (!_started) {
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(side, 16, side, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _bar(false),
            const SizedBox(height: 36),
            _opening(box.maxWidth < 480 ? 50 : 64),
            const SizedBox(height: 36),
            _example(),
          ],
        ),
      );
    }
    return Column(
      children: [
        Padding(padding: EdgeInsets.fromLTRB(side, 12, side - 6, 4), child: _bar(false)),
        Expanded(
          child: _showPage
              ? SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(side, 8, side, 24),
                  child: _sheet(),
                )
              : SingleChildScrollView(
                  controller: _panelScroll,
                  padding: EdgeInsets.fromLTRB(side, 4, side, 24),
                  child: _panel(),
                ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(side, 10, side, 10),
          decoration: const BoxDecoration(
            color: Color(0xFF2A1A27),
            border: Border(top: BorderSide(color: Tone.edge)),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _showPage = !_showPage),
                  child: Text(_showPage ? 'Keep writing' : 'See the page'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: _downloadButton()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bar(bool wide) => Row(
        children: [
          const Wordmark(),
          const Spacer(),
          if (_started && (wide || _showPage)) _languages(),
          if (_started && wide) ...[
            const SizedBox(width: 8),
            TextButton(onPressed: _step == VoiceStep.ready ? _startOver : null, child: const Text('Start over')),
            const SizedBox(width: 8),
            _downloadButton(),
          ] else if (_started && !_showPage)
            TextButton(onPressed: _step == VoiceStep.ready ? _startOver : null, child: const Text('Start over')),
          if (Account.instance.user != null) ...[const SizedBox(width: 8), AccountMenu(store: _store)],
        ],
      );

  Widget _downloadButton() => FilledButton(
        onPressed: _printing || _step != VoiceStep.ready ? null : _download,
        child: Text(_printing ? 'Preparing' : 'Download PDF'),
      );

  Widget _languages() => Semantics(
        container: true,
        label: 'Language of the headings on the page',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (code, name) in const [('en', 'English'), ('es', 'Español')])
              Semantics(
                selected: _store.lang == code,
                child: TextButton(
                  onPressed: () => _store.pickLang(code),
                  style: TextButton.styleFrom(
                    foregroundColor: _store.lang == code ? Tone.text : Tone.soft,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: TextStyle(
                      fontFamily: 'Familjen',
                      fontSize: 16,
                      fontWeight: _store.lang == code ? FontWeight.w700 : FontWeight.w400,
                      decoration: _store.lang == code ? TextDecoration.underline : null,
                      decorationColor: Tone.rose,
                      decorationThickness: 2,
                    ),
                  ),
                  child: Text(name),
                ),
              ),
          ],
        ),
      );

  Widget _opening(double size) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Say it.\nIt becomes\nyour CV.',
              style: TextStyle(fontSize: size, height: .96, letterSpacing: -size * .03, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Talk about your work as you would to a friend. Each part lands in its place on the page, ready to edit and download.',
            style: TextStyle(fontSize: 18, height: 1.45, color: Tone.soft),
          ),
          const SizedBox(height: 28),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                onPressed: () {
                  _go(0);
                  _record();
                },
                icon: const Icon(Icons.mic_none_rounded, size: 22),
                label: const Text('Start talking'),
              ),
              OutlinedButton(onPressed: () => _go(0), child: const Text('Type instead')),
            ],
          ),
        ],
      );

  Widget _example() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ExampleSheet(),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: TextButton(onPressed: _openExample, child: const Text('Open this example')),
            ),
          ),
        ],
      );

  Widget _panel() {
    final id = _section.id;
    final mine = _voiceIn == null || _voiceIn == id;
    return SectionPanel(
      index: _index,
      values: _store.values,
      step: _step,
      ink: _recorder.ink,
      elapsed: _recorder.elapsed,
      playing: _playing,
      canPlay: _takes.containsKey(id),
      canRetry: mine && _takes.containsKey(id) && !_heard.containsKey(id),
      heard: _heard[id],
      problem: _problems[id],
      onGo: _go,
      onRecord: _record,
      onPlay: _play,
      onRetry: () => _write(id),
      onChanged: _store.set,
      onDone: _download,
    );
  }

  Widget _sheet() => CvSheet(
        values: _store.values,
        lang: _store.lang,
        active: _section.id,
        onTap: (id) => _go(cvSections.indexWhere((s) => s.id == id)),
        ink: _voiceIn == null
            ? null
            : SheetInk(
                section: _voiceIn!,
                levels: _recorder.ink.levels,
                repaint: _recorder.ink,
                waiting: _step != VoiceStep.listening,
              ),
      );
}
