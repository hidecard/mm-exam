/// Mock exam, practice session, and results screens.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import 'calculator.dart';
import 'logic.dart';
import 'models.dart';
import 'pro.dart';
import 'question_view.dart';
import 'store.dart';

String _fmtTime(int seconds) {
  final h = seconds ~/ 3600, m = (seconds % 3600) ~/ 60, sec = seconds % 60;
  final mm = m.toString().padLeft(2, '0'), ss = sec.toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
}

Widget _page(BuildContext context, Widget child) => Center(
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 900),
    child: child,
  ),
);

// ---------------------------------------------------------------------------
// Mock exam
// ---------------------------------------------------------------------------

class MockExamScreen extends StatefulWidget {
  final AppState state;
  final ContentPack pack;
  final MockSet mock;
  const MockExamScreen({
    super.key,
    required this.state,
    required this.pack,
    required this.mock,
  });
  @override
  State<MockExamScreen> createState() => _MockExamScreenState();
}

class _MockExamScreenState extends State<MockExamScreen> {
  late final List<Question> _questions;
  final Map<String, dynamic> _answers = {};
  final Set<String> _flagged = {};
  int _index = 0;
  late int _secondsLeft;
  Timer? _timer;
  bool _submitted = false;
  String _scratch = '';

  @override
  void initState() {
    super.initState();
    _questions = widget.mock.questionIds
        .map(widget.pack.questionById)
        .whereType<Question>()
        .toList();
    if (_questions.isEmpty) _questions.addAll(widget.pack.questions);
    _secondsLeft = widget.mock.durationMinutes * 60;
    if (_questions.isEmpty) return; // empty-state screen, no timer
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _submitted) return;
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) _submit(timeUp: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _submit({bool timeUp = false}) {
    if (_submitted) return;
    _submitted = true;
    _timer?.cancel();
    final result = scoreQuestions(_questions, _answers);
    widget.state.recordMock(
      widget.pack,
      widget.mock,
      _questions,
      _answers,
      result,
    );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          state: widget.state,
          pack: widget.pack,
          questions: _questions,
          answers: Map.of(_answers),
          result: result,
          timeUp: timeUp,
        ),
      ),
    );
  }

  Future<void> _confirmSubmit() async {
    final s = widget.state.s;
    final unanswered = _questions
        .where((q) => !isAnswered(q, _answers[q.id]))
        .length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(s.confirmSubmit),
        content: Text('${s.skipped}: $unanswered / ${_questions.length}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.submit),
          ),
        ],
      ),
    );
    if (ok == true) _submit();
  }

  void _showPalette() {
    final s = widget.state.s;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.palette, style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _questions.length; i++)
                  _paletteChip(i, () {
                    Navigator.pop(ctx);
                    setState(() => _index = i);
                  }),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              children: [
                _legend(ctx, Colors.green, s.answered),
                _legend(ctx, Colors.grey, s.skipped),
                _legend(ctx, Colors.orange, s.flagged),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _legend(BuildContext ctx, Color c, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text(label),
    ],
  );

  Widget _paletteChip(int i, VoidCallback onTap) {
    final q = _questions[i];
    final answered = isAnswered(q, _answers[q.id]);
    final flagged = _flagged.contains(q.id);
    final color = flagged
        ? Colors.orange
        : (answered ? Colors.green : Colors.grey);
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withValues(alpha: i == _index ? 1 : 0.35),
          borderRadius: BorderRadius.circular(8),
          border: i == _index ? Border.all(width: 2) : null,
        ),
        child: Text(
          '${i + 1}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;
    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.mock.title)),
        body: Center(child: Text(s.contentComing)),
      );
    }
    final q = _questions[_index];
    final showCalc = gedCalculatorSubjects.contains(widget.pack.subject);
    return PopScope(
      canPop: _submitted,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: Text(s.t('Mock ကနေ ထွက်မလား။', 'Leave this mock?')),
            content: Text(
              s.t(
                'ဖြေထားတာတွေ မှတ်တမ်း မဝင်ပါ။',
                'Your answers will not be recorded.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(s.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(s.t('ထွက်ရန်', 'Leave')),
              ),
            ],
          ),
        );
        if (leave == true && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.mock.title, overflow: TextOverflow.ellipsis),
          actions: [
            Chip(
              avatar: const Icon(Icons.timer, size: 18),
              label: Text(_fmtTime(_secondsLeft < 0 ? 0 : _secondsLeft)),
              backgroundColor: _secondsLeft < 300
                  ? Colors.red.withValues(alpha: 0.2)
                  : null,
            ),
            if (showCalc)
              IconButton(
                icon: const Icon(Icons.calculate),
                tooltip: s.calculator,
                onPressed: () => showCalculator(context, s),
              ),
            if (showCalc)
              IconButton(
                icon: const Icon(Icons.functions),
                tooltip: s.formulaSheet,
                onPressed: () => showFormulaSheet(context, s),
              ),
            IconButton(
              icon: const Icon(Icons.grid_view),
              tooltip: s.palette,
              onPressed: _showPalette,
            ),
          ],
        ),
        body: _page(
          context,
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              LinearProgressIndicator(value: (_index + 1) / _questions.length),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text('${_index + 1} / ${_questions.length} · ${q.topic}'),
                  const Spacer(),
                  IconButton(
                    icon: Icon(
                      _flagged.contains(q.id)
                          ? Icons.flag
                          : Icons.outlined_flag,
                      color: _flagged.contains(q.id) ? Colors.orange : null,
                    ),
                    tooltip: s.flag,
                    onPressed: () => setState(
                      () => _flagged.contains(q.id)
                          ? _flagged.remove(q.id)
                          : _flagged.add(q.id),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      widget.state.bookmarks.contains(
                            '${widget.pack.packId}/${q.id}',
                          )
                          ? Icons.bookmark
                          : Icons.bookmark_border,
                    ),
                    tooltip: s.bookmark,
                    onPressed: () => setState(
                      () => widget.state.toggleBookmark(
                        '${widget.pack.packId}/${q.id}',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              QuestionView(
                question: q,
                value: _answers[q.id],
                s: s,
                showWrittenRubric: q.isWritten,
                onChanged: (v) => setState(() => _answers[q.id] = v),
              ),
              const SizedBox(height: 16),
              ExpansionTile(
                leading: const Icon(Icons.edit_note),
                title: Text(s.scratchNote),
                children: [
                  TextFormField(
                    initialValue: _scratch,
                    minLines: 2,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) => _scratch = v,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Flexible(
                    child: OutlinedButton.icon(
                      onPressed: _index > 0
                          ? () => setState(() => _index--)
                          : null,
                      icon: const Icon(Icons.arrow_back),
                      label: Text(s.previous, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _index < _questions.length - 1
                          ? FilledButton.icon(
                              onPressed: () => setState(() => _index++),
                              icon: const Icon(Icons.arrow_forward),
                              label: Text(
                                s.next,
                                overflow: TextOverflow.ellipsis,
                              ),
                            )
                          : FilledButton.icon(
                              onPressed: _confirmSubmit,
                              icon: const Icon(Icons.check_circle),
                              label: Text(
                                s.submit,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
              if (_index < _questions.length - 1) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _confirmSubmit,
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(s.submit),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Practice session (also used for wrong-book review)
// ---------------------------------------------------------------------------

class PracticeScreen extends StatefulWidget {
  final AppState state;
  final ContentPack pack;
  final List<Question> questions;
  final String title;
  const PracticeScreen({
    super.key,
    required this.state,
    required this.pack,
    required this.questions,
    required this.title,
  });
  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  int _index = 0;
  dynamic _value;
  bool _checked = false;
  int _correctCount = 0;

  Question get _q => widget.questions[_index];

  void _check() {
    final fraction = checkAnswer(_q, _value);
    if (fraction >= 0.999) _correctCount++;
    widget.state.recordPracticeAnswer(widget.pack, _q, _value);
    setState(() => _checked = true);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;
    if (widget.questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: Center(child: Text(s.contentComing)),
      );
    }
    final fraction = _checked ? checkAnswer(_q, _value) : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title, overflow: TextOverflow.ellipsis),
        actions: calculatorActions(context, s, widget.pack.subject),
      ),
      body: _page(
        context,
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            LinearProgressIndicator(
              value: (_index + 1) / widget.questions.length,
            ),
            const SizedBox(height: 8),
            Text('${_index + 1} / ${widget.questions.length} · ${_q.topic}'),
            const SizedBox(height: 12),
            QuestionView(
              question: _q,
              value: _value,
              s: s,
              readOnly: _checked && !_q.isWritten,
              showWrittenRubric: _checked,
              onChanged: (v) => setState(() => _value = v),
            ),
            if (_checked) ...[
              const SizedBox(height: 16),
              Card(
                color: (fraction! >= 0.999 ? Colors.green : Colors.red)
                    .withValues(alpha: 0.12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            fraction >= 0.999
                                ? Icons.check_circle
                                : Icons.cancel,
                            color: fraction >= 0.999
                                ? Colors.green
                                : Colors.red,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _q.isWritten
                                  ? s.writtenSelfMark
                                  : (fraction >= 0.999
                                        ? s.correct
                                        : s.incorrect),
                            ),
                          ),
                        ],
                      ),
                      if (!_q.isWritten) ...[
                        const SizedBox(height: 8),
                        Text('${s.correctAnswer}: ${correctAnswerText(_q)}'),
                      ],
                      if (_q.explanationMm.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          s.explanation,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(_q.explanationMm),
                      ],
                      _lessonLink(context, effectiveLessonUrl(widget.pack, _q)),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                IconButton(
                  icon: Icon(
                    widget.state.bookmarks.contains(
                          '${widget.pack.packId}/${_q.id}',
                        )
                        ? Icons.bookmark
                        : Icons.bookmark_border,
                  ),
                  tooltip: s.bookmark,
                  onPressed: () => setState(
                    () => widget.state.toggleBookmark(
                      '${widget.pack.packId}/${_q.id}',
                    ),
                  ),
                ),
                const Spacer(),
                if (!_checked)
                  FilledButton.icon(
                    onPressed: _check,
                    icon: const Icon(Icons.fact_check),
                    label: Text(s.check),
                  )
                else if (_index < widget.questions.length - 1)
                  FilledButton.icon(
                    onPressed: () => setState(() {
                      _index++;
                      _value = null;
                      _checked = false;
                    }),
                    icon: const Icon(Icons.arrow_forward),
                    label: Text(s.next),
                  )
                else
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.done_all),
                    label: Text(
                      '${s.correct}: $_correctCount / ${widget.questions.length}',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Widget _lessonLink(BuildContext context, String url) {
  return Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        const Icon(Icons.school, size: 18),
        const SizedBox(width: 6),
        Expanded(child: SelectableText(url)),
        IconButton(
          icon: const Icon(Icons.copy, size: 18),
          onPressed: () => Clipboard.setData(ClipboardData(text: url)),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Results
// ---------------------------------------------------------------------------

class ResultsScreen extends StatelessWidget {
  final AppState state;
  final ContentPack pack;
  final List<Question> questions;
  final Map<String, dynamic> answers;
  final ScoreResult result;
  final bool timeUp;
  const ResultsScreen({
    super.key,
    required this.state,
    required this.pack,
    required this.questions,
    required this.answers,
    required this.result,
    this.timeUp = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final isGed = pack.track == 'ged';
    final weak = weakTopics(result);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.reviewAnswers)),
      body: _page(
        context,
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (timeUp)
              Card(
                color: Colors.orange.withValues(alpha: 0.15),
                child: ListTile(
                  leading: const Icon(Icons.timer_off),
                  title: Text(s.timeUp),
                ),
              ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      isGed
                          ? '${gedScaledScore(result.fraction)} / 200'
                          : '${g12SubjectMarks(result.fraction)} / 100',
                      style: theme.textTheme.displaySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isGed
                          ? '${s.passLine}: 145 · ${gedPassEstimate(result.fraction) ? s.correct : s.incorrect}'
                          : '${s.passLine}: 40 / 100 · ${s.totalEstimate}: / 600',
                    ),
                    Text(
                      '${result.earned.toStringAsFixed(1)} / ${result.total.toStringAsFixed(0)} ${s.questions}',
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.info_outline, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            s.estimateNote,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(s.weakTopics, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (weak.isEmpty) Text(s.correct),
            for (final w in weak) _weakTopicCard(context, w),
            _lessonLink(context, subjectLessonUrl(pack.subject)),
            const SizedBox(height: 16),
            Text(s.reviewAnswers, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (var i = 0; i < questions.length; i++)
              _reviewTile(context, i, questions[i]),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
              icon: const Icon(Icons.home),
              label: Text(s.home),
            ),
          ],
        ),
      ),
    );
  }

  /// Tappable weak-topic card: opens a practice drill for that topic
  /// (exact topic first, then same chapter). Remediation straight from
  /// results is free for everyone; the systematic weak-topic drill in the
  /// Pro hub / subject screen stays Lifetime-gated.
  Widget _weakTopicCard(BuildContext context, MapEntry<String, double> w) {
    final s = state.s;
    final chapter = chapterForTopic(pack, w.key);
    final chapterLabel = chapter == null
        ? null
        : (state.langMm ? chapter.titleMm : chapter.title);
    final barColor = w.value < 0.4
        ? Colors.red
        : w.value < 0.7
        ? Colors.orange
        : Colors.green;
    return Card(
      child: ListTile(
        key: ValueKey('weak-topic-${w.key}'),
        leading: const Icon(Icons.trending_down, color: Colors.red),
        title: Text(w.key),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (chapterLabel != null && chapterLabel.isNotEmpty)
              Text(chapterLabel),
            const SizedBox(height: 6),
            // Min fill so 0% still shows a visible red bar.
            LinearProgressIndicator(
              value: w.value < 0.04 ? 0.04 : w.value,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: barColor,
              backgroundColor: barColor.withValues(alpha: 0.18),
            ),
            const SizedBox(height: 6),
            Text(
              s.weakTopicTapHint,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${(w.value * 100).round()}%',
              style: TextStyle(color: barColor, fontWeight: FontWeight.bold),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
        onTap: pack.questions.isEmpty
            ? null
            : () {
                final now = DateTime.now();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PracticeScreen(
                      state: state,
                      pack: pack,
                      questions: topicDrillQuestions(
                        pack,
                        w.key,
                        state.questionStats,
                        seed: now.year * 10000 + now.month * 100 + now.day,
                      ),
                      title: '${s.weakDrill} · ${w.key}',
                    ),
                  ),
                );
              },
      ),
    );
  }

  Widget _reviewTile(BuildContext context, int i, Question q) {
    final s = state.s;
    final fraction = checkAnswer(q, answers[q.id]);
    final key = '${pack.packId}/${q.id}';
    return Card(
      child: ExpansionTile(
        leading: Icon(
          fraction >= 0.999
              ? Icons.check_circle
              : (fraction > 0 ? Icons.remove_circle : Icons.cancel),
          color: fraction >= 0.999
              ? Colors.green
              : (fraction > 0 ? Colors.orange : Colors.red),
        ),
        title: Text(
          '${i + 1}. ${q.prompt}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(q.topic),
        childrenPadding: const EdgeInsets.all(16),
        children: [
          QuestionView(
            question: q,
            value: answers[q.id],
            s: s,
            readOnly: true,
            showWrittenRubric: q.isWritten,
            onChanged: (_) {},
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Text('${s.correctAnswer}: ${correctAnswerText(q)}'),
          ),
          if (q.explanationMm.isNotEmpty) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                s.explanation,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(q.explanationMm),
            ),
          ],
          _lessonLink(context, effectiveLessonUrl(pack, q)),
          const SizedBox(height: 8),
          _NoteField(state: state, noteKey: key),
        ],
      ),
    );
  }
}

class _NoteField extends StatelessWidget {
  final AppState state;
  final String noteKey;
  const _NoteField({required this.state, required this.noteKey});
  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: state.notes[noteKey] ?? '',
      decoration: InputDecoration(
        labelText: state.s.note,
        prefixIcon: const Icon(Icons.sticky_note_2_outlined),
        border: const OutlineInputBorder(),
      ),
      onChanged: (v) => state.setNote(noteKey, v),
    );
  }
}
