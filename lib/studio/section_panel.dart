import 'package:flutter/material.dart';

import '../cv/cv_model.dart';
import '../ui/theme.dart';
import '../voice/ink.dart';

enum VoiceStep { ready, asking, listening, hearing, sorting }

/// One section of the CV: say it, or type it. Both fill the same fields.
class SectionPanel extends StatelessWidget {
  const SectionPanel({
    super.key,
    required this.index,
    required this.values,
    required this.step,
    required this.ink,
    required this.elapsed,
    required this.playing,
    required this.canPlay,
    required this.canRetry,
    required this.onGo,
    required this.onRecord,
    required this.onPlay,
    required this.onRetry,
    required this.onChanged,
    required this.onDone,
    this.heard,
    this.problem,
  });

  final int index;
  final CvValues values;
  final VoiceStep step;
  final VoiceInk ink;
  final ValueNotifier<Duration> elapsed;
  final bool playing;
  final bool canPlay;
  final bool canRetry;
  final String? heard;
  final String? problem;
  final ValueChanged<int> onGo;
  final VoidCallback onRecord;
  final VoidCallback onPlay;
  final VoidCallback onRetry;
  final void Function(String key, String value) onChanged;
  final VoidCallback onDone;

  CvSection get section => cvSections[index];
  bool get _locked => step == VoiceStep.asking || step == VoiceStep.listening;

  @override
  Widget build(BuildContext context) {
    final last = index == cvSections.length - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _steps(),
        const SizedBox(height: 18),
        Semantics(
          header: true,
          child: Text(
            section.title,
            style: const TextStyle(fontSize: 44, height: 1, letterSpacing: -1, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 10),
        Text(section.ask, style: const TextStyle(fontSize: 17, height: 1.4, color: Tone.soft)),
        const SizedBox(height: 20),
        _voice(),
        if (index == 0 && !canPlay)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text(
              'ElevenLabs writes down your recording and an AI model sorts the words.',
              style: TextStyle(fontSize: 14, color: Tone.soft),
            ),
          ),
        if (problem != null) _Problem(problem!, onRetry: canRetry ? onRetry : null),
        if (heard != null) _Heard(heard!),
        const SizedBox(height: 24),
        _Fields(key: ValueKey(section.id), section: section, values: values, onChanged: onChanged),
        const SizedBox(height: 28),
        Row(
          children: [
            if (index > 0)
              TextButton(onPressed: _locked ? null : () => onGo(index - 1), child: const Text('Back')),
            const Spacer(),
            if (last)
              FilledButton(onPressed: _locked ? null : onDone, child: const Text('Download PDF'))
            else
              OutlinedButton(
                onPressed: _locked ? null : () => onGo(index + 1),
                child: Text('Next: ${cvSections[index + 1].title}'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _steps() => Row(
        children: [
          for (final (i, s) in cvSections.indexed)
            Expanded(
              child: Tooltip(
                message: s.title,
                child: Semantics(
                  button: true,
                  selected: i == index,
                  label: '${s.title}${sectionStarted(s, values) ? ', written' : ''}',
                  excludeSemantics: true,
                  onTap: _locked ? null : () => onGo(i),
                  child: InkWell(
                    onTap: _locked ? null : () => onGo(i),
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      height: 44,
                      child: Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          height: i == index ? 8 : 4,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: i == index
                                ? Tone.rose
                                : sectionStarted(s, values)
                                    ? Tone.soft
                                    : const Color(0x40FFFFFF),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );

  Widget _voice() {
    final listening = step == VoiceStep.listening;
    final busy = step == VoiceStep.hearing || step == VoiceStep.sorting || step == VoiceStep.asking;
    final note = switch (step) {
      VoiceStep.asking => 'Allow the microphone',
      VoiceStep.hearing => 'Writing down what you said',
      VoiceStep.sorting => 'Placing it on the page',
      VoiceStep.listening => 'Listening. Press to finish',
      VoiceStep.ready => canPlay ? 'Press to say it again' : 'Press and talk',
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Tone.glass,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: listening ? Tone.rose : Tone.edge),
      ),
      child: Row(
        children: [
          SizedBox.square(
              dimension: 72,
              child: FilledButton(
                key: const ValueKey('record'),
                onPressed: busy ? null : onRecord,
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  shape: const CircleBorder(),
                  disabledBackgroundColor: const Color(0x33F0BFCD),
                ),
                child: busy
                    ? const SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Tone.rose),
                      )
                    : Icon(
                        listening ? Icons.stop_rounded : Icons.mic_none_rounded,
                        size: 34,
                        semanticLabel: listening ? 'Finish recording' : 'Record ${section.title}',
                      ),
              ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(child: LiveInk(ink, color: listening ? Tone.rose : Tone.soft)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(note, style: const TextStyle(fontSize: 15, color: Tone.soft)),
                      ),
                    ),
                    if (listening)
                      ValueListenableBuilder(
                        valueListenable: elapsed,
                        builder: (_, t, __) => Text(
                          '${t.inMinutes}:${(t.inSeconds % 60).toString().padLeft(2, '0')}',
                          style: const TextStyle(fontSize: 15, fontFeatures: [FontFeature.tabularFigures()]),
                        ),
                      )
                    else if (canPlay && !busy)
                      InkWell(
                        onTap: onPlay,
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          child: Text(
                            playing ? 'Stop' : 'Play it back',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Tone.rose),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem(this.text, {this.onRetry});
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Semantics(
          liveRegion: true,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(fontSize: 15.5, height: 1.35, color: Theme.of(context).colorScheme.error),
                ),
              ),
              if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ),
        ),
      );
}

class _Heard extends StatefulWidget {
  const _Heard(this.text);
  final String text;

  @override
  State<_Heard> createState() => _HeardState();
}

class _HeardState extends State<_Heard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton(
            onPressed: () => setState(() => _open = !_open),
            style: TextButton.styleFrom(foregroundColor: Tone.soft, padding: const EdgeInsets.symmetric(horizontal: 4)),
            child: Text(_open ? 'Hide what we heard' : 'See what we heard'),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
              child: SelectableText(widget.text, style: const TextStyle(fontSize: 15.5, height: 1.45)),
            ),
        ],
      );
}

class _Fields extends StatefulWidget {
  const _Fields({super.key, required this.section, required this.values, required this.onChanged});
  final CvSection section;
  final CvValues values;
  final void Function(String key, String value) onChanged;

  @override
  State<_Fields> createState() => _FieldsState();
}

class _FieldsState extends State<_Fields> {
  bool _asked = false;

  @override
  Widget build(BuildContext context) {
    final more = widget.section.more;
    final open = _asked || more.any((f) => (widget.values[f.key] ?? '').isNotEmpty);
    final shown = open ? widget.section.all : widget.section.fields;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (_, box) {
            final half = box.maxWidth >= 400 ? (box.maxWidth - 14) / 2 : box.maxWidth;
            return Wrap(
              spacing: 14,
              runSpacing: 16,
              children: [
                for (final f in shown)
                  SizedBox(
                    width: f.long || widget.section.fields.length == 1 && !widget.section.more.contains(f)
                        ? box.maxWidth
                        : half,
                    child: CvInput(
                      key: ValueKey(f.key),
                      field: f,
                      value: widget.values[f.key] ?? '',
                      onChanged: (v) => widget.onChanged(f.key, v),
                    ),
                  ),
              ],
            );
          },
        ),
        if (more.isNotEmpty && !open)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: TextButton(
              onPressed: () => setState(() => _asked = true),
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
              child: Text(
                'Add ${more.take(2).map((f) => f.label).join(', ')}${more.length > 2 ? ' and more' : ''}',
              ),
            ),
          ),
      ],
    );
  }
}

class CvInput extends StatefulWidget {
  const CvInput({super.key, required this.field, required this.value, required this.onChanged});
  final CvField field;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<CvInput> createState() => _CvInputState();
}

class _CvInputState extends State<CvInput> {
  late final _text = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(CvInput old) {
    super.didUpdateWidget(old);
    // Voice, undo and "start over" write here from outside.
    if (widget.value != _text.text) _text.text = widget.value;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Text(f.label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Tone.soft)),
        ),
        const SizedBox(height: 6),
        Semantics(
          label: f.label,
          child: TextField(
            controller: _text,
            onChanged: widget.onChanged,
            minLines: f.long ? 4 : 1,
            maxLines: f.long ? 14 : 1,
            style: const TextStyle(fontSize: 16, height: 1.4),
            keyboardType: switch (f.key) {
              'correo' => TextInputType.emailAddress,
              'telefono' => TextInputType.phone,
              _ => f.long ? TextInputType.multiline : TextInputType.text,
            },
            decoration: InputDecoration(hintText: f.hint.isEmpty ? null : f.hint),
          ),
        ),
      ],
    );
  }
}
