/// Home, subject, wrong-book, study-plan, licence screens + backup dialog.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import 'exam_screen.dart';
import 'logic.dart';
import 'models.dart';
import 'pro.dart';
import 'pro_screens.dart';
import 'store.dart';

Widget page(Widget child) => Center(
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 900),
    child: child,
  ),
);

// ---------------------------------------------------------------------------
// Home
// ---------------------------------------------------------------------------

class HomeScreen extends StatelessWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final subjects = state.currentSubjects;
    return page(
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!state.studiedToday && state.examDate != null)
            Card(
              color: Colors.orange.withValues(alpha: 0.15),
              child: ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: Text(s.reminderBanner),
                subtitle: Text(s.inAppReminderNote),
              ),
            ),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'grade12',
                label: Text('Grade 12'),
                icon: Icon(Icons.school),
              ),
              ButtonSegment(
                value: 'ged',
                label: Text('GED'),
                icon: Icon(Icons.public),
              ),
            ],
            selected: {state.track},
            onSelectionChanged: (v) {
              state.track = v.first;
              state.save();
            },
          ),
          const SizedBox(height: 12),
          if (state.track == 'grade12')
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text('${s.combination}: '),
                DropdownButton<String>(
                  value: state.combination,
                  items: g12Combinations.keys
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    state.combination = v;
                    state.save();
                  },
                ),
                if (_g12TotalEstimate() != null)
                  Chip(
                    avatar: const Icon(Icons.emoji_events_outlined, size: 18),
                    label: Text(
                      '${s.totalEstimate}: ${_g12TotalEstimate()} / 600',
                    ),
                  ),
              ],
            ),
          if (state.streak > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  const Icon(Icons.local_fire_department, color: Colors.orange),
                  const SizedBox(width: 6),
                  Text('${state.streak} ${s.streak}'),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Icon(
                  state.unlocked(state.track)
                      ? Icons.workspace_premium
                      : Icons.lock_outline,
                ),
              ),
              title: Text(s.proTitle),
              subtitle: Text(
                state.unlocked(state.track) ? s.proDesc : s.locked,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ProHubScreen(state: state)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 700 ? 2 : 1;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: columns == 2 ? 3.4 : 4.2,
                children: [
                  for (final subject in subjects)
                    _subjectCard(context, subject),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  int? _g12TotalEstimate() {
    var total = 0;
    var any = false;
    for (final subject in state.currentSubjects) {
      final best = state.bestFraction(subject.id);
      if (best != null) {
        total += g12SubjectMarks(best);
        any = true;
      }
    }
    return any ? total : null;
  }

  Widget _subjectCard(BuildContext context, SubjectInfo subject) {
    final s = state.s;
    final pack = state.packForSubject(subject.id);
    final best = state.bestFraction(subject.id);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(pack == null ? Icons.hourglass_empty : Icons.menu_book),
        ),
        title: Text(subject.name(state.langMm)),
        subtitle: Text(
          pack == null
              ? s.contentComing
              : '${pack.questions.length} ${s.questions} · ${subject.examMinutes} ${s.minutes}'
                    '${best != null ? '\n${s.bestScore}: ${state.track == 'ged' ? '${gedScaledScore(best)}/200' : '${g12SubjectMarks(best)}/100'} · ${state.attemptCount(subject.id)} ${s.attempts}' : ''}',
        ),
        isThreeLine: best != null,
        trailing: const Icon(Icons.chevron_right),
        onTap: pack == null
            ? null
            : () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      SubjectScreen(state: state, subject: subject, pack: pack),
                ),
              ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Subject detail: mocks + practice by chapter
// ---------------------------------------------------------------------------

class SubjectScreen extends StatefulWidget {
  final AppState state;
  final SubjectInfo subject;
  final ContentPack pack;
  const SubjectScreen({
    super.key,
    required this.state,
    required this.subject,
    required this.pack,
  });
  @override
  State<SubjectScreen> createState() => _SubjectScreenState();
}

class _SubjectScreenState extends State<SubjectScreen> {
  String? _chapterId; // null = all

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final s = state.s;
    final pack = widget.pack;
    final unlocked = state.unlocked(pack.track);
    final mocks = pack.mocks.isNotEmpty
        ? pack.mocks
        : [
            MockSet(
              '${pack.packId}-full',
              '${widget.subject.title} Mock',
              widget.subject.examMinutes,
              pack.questions.map((q) => q.id).toList(),
            ),
          ];
    var practiceQuestions = _chapterId == null
        ? pack.questions
        : pack.questions.where((q) => q.chapterId == _chapterId).toList();
    final practiceLocked =
        !unlocked && practiceQuestions.length > freePracticeLimit;
    if (practiceLocked)
      practiceQuestions = practiceQuestions.take(freePracticeLimit).toList();

    return Scaffold(
      appBar: AppBar(title: Text(widget.subject.name(state.langMm))),
      body: page(
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(s.mockExam, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (var i = 0; i < mocks.length; i++)
              Card(
                child: ListTile(
                  leading: Icon(
                    i < freeMockLimit || unlocked ? Icons.timer : Icons.lock,
                  ),
                  title: Text(mocks[i].title),
                  subtitle: Text(
                    '${mocks[i].questionIds.length} ${s.questions} · ${mocks[i].durationMinutes} ${s.minutes}'
                    '${i >= freeMockLimit && !unlocked ? '\n${s.locked}' : ''}',
                  ),
                  trailing: FilledButton(
                    onPressed: () {
                      if (i >= freeMockLimit && !unlocked) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LicenceScreen(state: state),
                          ),
                        );
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MockExamScreen(
                              state: state,
                              pack: pack,
                              mock: mocks[i],
                            ),
                          ),
                        );
                      }
                    },
                    child: Text(s.start),
                  ),
                ),
              ),
            const SizedBox(height: 20),
            Text(s.practice, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: Text(s.allChapters),
                  selected: _chapterId == null,
                  onSelected: (_) => setState(() => _chapterId = null),
                ),
                for (final ch in pack.chapters)
                  ChoiceChip(
                    label: Text(state.langMm ? ch.titleMm : ch.title),
                    selected: _chapterId == ch.id,
                    onSelected: (_) => setState(() => _chapterId = ch.id),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.school),
                title: Text(s.lessonLink),
                subtitle: SelectableText(subjectLessonUrl(widget.subject.id)),
                trailing: IconButton(
                  icon: const Icon(Icons.copy),
                  onPressed: () => Clipboard.setData(
                    ClipboardData(text: subjectLessonUrl(widget.subject.id)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.fitness_center),
                title: Text('${practiceQuestions.length} ${s.questions}'),
                subtitle: practiceLocked
                    ? Text('${s.freeCore}: $freePracticeLimit · ${s.locked}')
                    : null,
                trailing: FilledButton(
                  onPressed: practiceQuestions.isEmpty
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PracticeScreen(
                              state: state,
                              pack: pack,
                              questions: practiceQuestions,
                              title:
                                  '${widget.subject.name(state.langMm)} · ${s.practice}',
                            ),
                          ),
                        ),
                  child: Text(s.start),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(s.proTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (!unlocked) proLockedCard(context, state, s.proTitle),
            Card(
              child: ListTile(
                leading: Icon(
                  unlocked ? Icons.fitness_center : Icons.lock_outline,
                ),
                title: Text(s.weakDrill),
                subtitle: Text(unlocked ? s.weakDrillDesc : s.locked),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  if (!unlocked) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LicenceScreen(state: state),
                      ),
                    );
                    return;
                  }
                  final now = DateTime.now();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PracticeScreen(
                        state: state,
                        pack: pack,
                        questions: weakTopicDrill(
                          pack,
                          state.questionStats,
                          seed: now.year * 10000 + now.month * 100 + now.day,
                        ),
                        title:
                            '${widget.subject.name(state.langMm)} · ${s.weakDrill}',
                      ),
                    ),
                  );
                },
              ),
            ),
            Card(
              child: ListTile(
                leading: Icon(unlocked ? Icons.tune : Icons.lock_outline),
                title: Text(s.customMock),
                subtitle: Text(unlocked ? s.customMockDesc : s.locked),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => unlocked
                        ? CustomMockScreen(
                            state: state,
                            subject: widget.subject,
                            pack: pack,
                          )
                        : LicenceScreen(state: state),
                  ),
                ),
              ),
            ),
            Card(
              child: ListTile(
                leading: Icon(unlocked ? Icons.show_chart : Icons.lock_outline),
                title: Text(s.historyTrend),
                subtitle: Text(
                  unlocked
                      ? '${state.attemptCount(widget.subject.id)} ${s.attempts}'
                      : s.locked,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => unlocked
                        ? HistoryScreen(state: state, subject: widget.subject)
                        : LicenceScreen(state: state),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Wrong book
// ---------------------------------------------------------------------------

class WrongBookScreen extends StatelessWidget {
  final AppState state;
  const WrongBookScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final entries = state.wrongBook.values.toList()
      ..sort((a, b) => a.due.compareTo(b.due));
    final due = state.dueWrong;
    return page(
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.replay_circle_filled),
              title: Text('${s.dueToday}: ${due.length}'),
              subtitle: const Text('1 → 3 → 7 → 14 days'),
              trailing: FilledButton(
                onPressed: due.isEmpty
                    ? null
                    : () => _startReview(context, due),
                child: Text(s.start),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (entries.isEmpty) Text(s.noWrongYet),
          for (final e in entries) _entryTile(context, e),
        ],
      ),
    );
  }

  void _startReview(BuildContext context, List<WrongEntry> due) {
    // Group by pack; review the first pack's due questions in one session.
    final byPack = <String, List<Question>>{};
    for (final e in due) {
      final pack = state.packs.where((p) => p.packId == e.packId).firstOrNull;
      final q = pack?.questionById(e.questionId);
      if (pack != null && q != null)
        byPack.putIfAbsent(pack.packId, () => []).add(q);
    }
    if (byPack.isEmpty) return;
    final pack = state.packs.firstWhere((p) => p.packId == byPack.keys.first);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PracticeScreen(
          state: state,
          pack: pack,
          questions: byPack[pack.packId]!,
          title: state.s.wrongBook,
        ),
      ),
    );
  }

  Widget _entryTile(BuildContext context, WrongEntry e) {
    final pack = state.packs.where((p) => p.packId == e.packId).firstOrNull;
    final q = pack?.questionById(e.questionId);
    return Card(
      child: ListTile(
        leading: Icon(
          e.mastered ? Icons.verified : Icons.schedule,
          color: e.mastered ? Colors.green : null,
        ),
        title: Text(
          q?.prompt ?? e.questionId,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${q?.topic ?? ''} · stage ${e.stage}/${srsIntervalsDays.length} · due ${dayKey(e.due)} · wrong ×${e.wrongCount}',
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Study plan
// ---------------------------------------------------------------------------

class StudyPlanScreen extends StatelessWidget {
  final AppState state;
  const StudyPlanScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final now = DateTime.now();
    final exam = state.examDate;
    final daysLeft = exam == null
        ? null
        : DateTime(
            exam.year,
            exam.month,
            exam.day,
          ).difference(DateTime(now.year, now.month, now.day)).inDays;
    final totalQuestions = state.currentSubjects.fold<int>(
      0,
      (sum, sub) => sum + (state.packForSubject(sub.id)?.questions.length ?? 0),
    );
    final dailyTarget = (daysLeft != null && daysLeft > 0 && totalQuestions > 0)
        ? (totalQuestions / daysLeft).ceil().clamp(5, 100)
        : 20;
    return page(
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.event),
              title: Text(
                exam == null
                    ? s.pickExamDate
                    : '${s.examDate}: ${dayKey(exam)}',
              ),
              subtitle: daysLeft == null
                  ? null
                  : Text('$daysLeft ${s.daysLeft}'),
              trailing: FilledButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: exam ?? now.add(const Duration(days: 60)),
                    firstDate: now,
                    lastDate: now.add(const Duration(days: 730)),
                  );
                  if (picked != null) {
                    state.examDate = picked;
                    state.save();
                  }
                },
                child: Text(s.examDate),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(
                avatar: const Icon(
                  Icons.local_fire_department,
                  size: 18,
                  color: Colors.orange,
                ),
                label: Text('${state.streak} ${s.streak}'),
              ),
              Chip(
                avatar: const Icon(Icons.flag_outlined, size: 18),
                label: Text('${s.dailyTarget}: $dailyTarget ${s.questions}'),
              ),
              Chip(
                avatar: const Icon(Icons.replay, size: 18),
                label: Text('${s.dueToday}: ${state.dueWrong.length}'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(s.studyPlan, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (var d = 0; d < 7; d++)
            _planDay(context, now.add(Duration(days: d)), d, dailyTarget),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.info_outline, size: 18),
              const SizedBox(width: 6),
              Expanded(child: Text(s.inAppReminderNote)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _planDay(
    BuildContext context,
    DateTime day,
    int offset,
    int dailyTarget,
  ) {
    final subjects = state.currentSubjects;
    final subject = subjects.isEmpty
        ? null
        : subjects[offset % subjects.length];
    final isMockDay = offset % 7 == 6;
    return Card(
      child: ListTile(
        leading: CircleAvatar(child: Text('${day.day}')),
        title: Text(dayKey(day)),
        subtitle: Text(
          subject == null
              ? ''
              : '${subject.name(state.langMm)} · ${isMockDay ? state.s.mockExam : '${state.s.practice} $dailyTarget ${state.s.questions}'}',
        ),
        trailing: state.activityDays.contains(dayKey(day))
            ? const Icon(Icons.check_circle, color: Colors.green)
            : null,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Licence
// ---------------------------------------------------------------------------

class LicenceScreen extends StatefulWidget {
  final AppState state;
  const LicenceScreen({super.key, required this.state});
  @override
  State<LicenceScreen> createState() => _LicenceScreenState();
}

class _LicenceScreenState extends State<LicenceScreen> {
  final _controller = TextEditingController();
  String? _message;
  bool _messageOk = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final s = state.s;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.licence)),
      body: page(
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.lock_open),
                title: Text(s.freeCore),
                subtitle: Text(s.freeCoreDesc),
                trailing: state.licence == LicenceScope.none
                    ? const Icon(Icons.check_circle, color: Colors.green)
                    : null,
              ),
            ),
            const SizedBox(height: 8),
            _priceCard(
              context,
              'GED Lifetime',
              '29,000 MMK',
              state.unlocked('ged'),
            ),
            _priceCard(
              context,
              'Grade 12 Lifetime',
              '29,000 MMK',
              state.unlocked('grade12'),
            ),
            _priceCard(
              context,
              'GED + Grade 12 Lifetime',
              '49,000 MMK',
              state.licence == LicenceScope.all,
            ),
            const SizedBox(height: 8),
            Text(s.lifetimeDesc, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Text(
              '${s.proTitle}: ${s.weakDrill} · ${s.customMock} · '
              '${s.historyTrend} · ${s.readiness} · ${s.bookmarkReview} · '
              '${s.progressReport}',
            ),
            Text(
              s.t(
                'မေးခွန်းအားလုံးနှင့် mock အားလုံးလည်း ပွင့်ပါမယ်။',
                'All questions and all mocks unlock too.',
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _controller,
              decoration: InputDecoration(
                labelText: s.enterKey,
                hintText: 'MMEXAM-ALL-XXXXXXXX-XXXX-…',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.key),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () {
                final ok = state.applyLicenceKey(_controller.text);
                setState(() {
                  _messageOk = ok;
                  _message = ok ? s.keyValid : s.keyInvalid;
                });
              },
              icon: const Icon(Icons.lock_open),
              label: Text(s.unlock),
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    _messageOk ? Icons.check_circle : Icons.error_outline,
                    color: _messageOk ? Colors.green : Colors.red,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_message!)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _priceCard(
    BuildContext context,
    String title,
    String price,
    bool active,
  ) {
    return Card(
      child: ListTile(
        leading: Icon(
          active ? Icons.verified : Icons.workspace_premium_outlined,
          color: active ? Colors.green : null,
        ),
        title: Text(title),
        subtitle: Text(widget.state.s.lifetimeDesc),
        trailing: Text(price, style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Backup dialog (copy / paste JSON — no file plugin needed)
// ---------------------------------------------------------------------------

Future<void> showBackupDialog(BuildContext context, AppState state) async {
  final s = state.s;
  final controller = TextEditingController();
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(s.backup),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: state.exportBackupJson()),
                );
                if (ctx.mounted) {
                  ScaffoldMessenger.of(
                    ctx,
                  ).showSnackBar(SnackBar(content: Text(s.copied)));
                }
              },
              icon: const Icon(Icons.copy),
              label: Text(s.exportCopy),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: s.importPaste,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                final ok = state.applyBackupJson(controller.text);
                if (ok) state.save();
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text(ok ? s.restored : s.restoreFailed)),
                );
                if (ok) Navigator.pop(ctx);
              },
              icon: const Icon(Icons.restore),
              label: Text(s.importPaste),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
      ],
    ),
  );
}
