/// Home, subject, wrong-book, study-plan, licence screens.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import 'calculator.dart';
import 'design.dart';
import 'exam_screen.dart';
import 'extended_response.dart';
import 'lessons_screens.dart';
import 'logic.dart';
import 'models.dart';
import 'old_questions.dart';
import 'pro.dart';
import 'pro_screens.dart';
import 'store.dart';

Widget page(Widget child) => Center(
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 900),
    child: child,
  ),
);

/// AtuThin Ecosystem card (Smith 2026-12-25: Mm Exam lives under the
/// AtuThin ecosystem). Links follow the app's copy-to-clipboard pattern —
/// no url_launcher dependency, works fully offline.
class EcosystemCard extends StatelessWidget {
  final AppState state;
  final bool compact;
  const EcosystemCard({super.key, required this.state, this.compact = false});

  static const url = 'https://www.atuthin.com/';

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Medallion(
              icon: Icons.school_rounded,
              color: Brand.primary,
              size: 52,
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.ecosystemTitle, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    compact ? s.ecosystemHomeDesc : s.ecosystemDesc,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  const SelectableText(url),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(const ClipboardData(text: url));
                      if (context.mounted) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(s.copied)));
                      }
                    },
                    icon: const Icon(Icons.copy, size: 18),
                    label: Text(s.copyAtuThinLink),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Home
// ---------------------------------------------------------------------------

class HomeScreen extends StatelessWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  int get _doneLessons =>
      state.lessonPacks.fold(0, (a, lp) => a + state.lessonsDone(lp));
  int get _totalLessons =>
      state.lessonPacks.fold(0, (a, lp) => a + lp.lessons.length);
  int get _xp {
    final correct = state.questionStats.values.fold<int>(
      0,
      (a, q) => a + q.seen,
    );
    return _doneLessons * 20 + correct * 2 + state.attempts.length * 50;
  }

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final subjects = state.currentSubjects;
    return page(
      ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _hud(context),
          const SizedBox(height: Space.md),
          _continueCard(context),
          const SizedBox(height: Space.md),
          _weeklyGoal(context),
          if (!state.studiedToday && state.examDate != null) ...[
            const SizedBox(height: Space.md),
            _reminder(context),
          ],
          const SizedBox(height: Space.lg),
          _trackPills(context),
          if (state.track == 'grade12') ...[
            const SizedBox(height: Space.sm),
            _combinationRow(context),
          ],
          const SizedBox(height: Space.lg),
          SectionHeader(title: s.subjects),
          const SizedBox(height: Space.md),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 760 ? 3 : 2;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: columns == 3 ? 1.02 : 0.92,
                children: [
                  for (final subject in subjects)
                    _subjectTile(context, subject),
                ],
              );
            },
          ),
          const SizedBox(height: Space.lg),
          _proCard(context),
          const SizedBox(height: Space.md),
          EcosystemCard(state: state, compact: true),
        ],
      ),
    );
  }

  Widget _hud(BuildContext context) {
    final s = state.s;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            HudChip(
              icon: Icons.local_fire_department_rounded,
              value: '${state.streak}',
              color: Brand.streak,
            ),
            const SizedBox(width: Space.sm),
            HudChip(
              icon: Icons.bolt_rounded,
              value: '$_xp XP',
              color: Brand.xp,
            ),
          ],
        ),
        const SizedBox(height: Space.sm),
        Text(s.greeting, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 2),
        Row(
          children: [
            const Icon(Icons.school_rounded, size: 16, color: Brand.primary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                s.appSubtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Brand.primary,
                  fontWeight: FontWeight.w700,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _continueCard(BuildContext context) {
    final s = state.s;
    final progress = _totalLessons == 0 ? 0.0 : _doneLessons / _totalLessons;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.hero),
        gradient: const LinearGradient(
          colors: [Color(0xFF0E9F6E), Color(0xFF0B7A8C), Color(0xFF3D5AFE)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Brand.primaryDeep.withValues(alpha: 0.45),
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.continueLearning,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.lessonsProgress(_doneLessons, _totalLessons),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: Space.md),
                ChunkyButton(
                  label: s.start,
                  icon: Icons.play_arrow_rounded,
                  color: Colors.white,
                  foreground: Brand.primaryDeep,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LessonsHomeScreen(state: state),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.md),
          ProgressRing(
            value: progress,
            size: 92,
            child: Text(
              '${(progress * 100).round()}%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _weeklyGoal(BuildContext context) {
    final s = state.s;
    final theme = Theme.of(context);
    final now = DateTime.now();
    final days = [for (var i = 6; i >= 0; i--) now.subtract(Duration(days: i))];
    final active = days
        .where((d) => state.activityDays.contains(dayKey(d)))
        .length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            ProgressRing(
              value: active / 7,
              size: 64,
              color: Brand.streak,
              trackColor: theme.colorScheme.surfaceContainerHigh,
              child: Text(
                '$active/7',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('ဒီအပတ် ပန်းတိုင်', 'Weekly goal'),
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final d in days) ...[
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: state.activityDays.contains(dayKey(d))
                                ? Brand.streak
                                : theme.colorScheme.surfaceContainerHigh,
                          ),
                          child: state.activityDays.contains(dayKey(d))
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                        if (d != days.last) const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reminder(BuildContext context) {
    final s = state.s;
    return Card(
      color: Brand.xp.withValues(alpha: 0.14),
      child: ListTile(
        leading: const Icon(
          Icons.notifications_active_rounded,
          color: Brand.streak,
        ),
        title: Text(s.reminderBanner),
        subtitle: Text(s.inAppReminderNote),
      ),
    );
  }

  Widget _trackPills(BuildContext context) {
    final theme = Theme.of(context);
    Widget pill(String value, String label, IconData icon) {
      final selected = state.track == value;
      return Expanded(
        child: GestureDetector(
          onTap: () {
            state.track = value;
            state.save();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: selected ? Brand.indigo : theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(Radii.pill),
              border: Border.all(
                color: selected ? Brand.indigo : theme.colorScheme.outline,
                width: 2,
              ),
              boxShadow: selected
                  ? [
                      const BoxShadow(
                        color: Brand.indigoDeep,
                        offset: Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected
                      ? Colors.white
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: selected
                        ? Colors.white
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        pill('grade12', 'Grade 12', Icons.school_rounded),
        const SizedBox(width: 12),
        pill('ged', 'GED', Icons.public_rounded),
      ],
    );
  }

  Widget _combinationRow(BuildContext context) {
    final s = state.s;
    final estimate = _g12TotalEstimate();
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 8,
      children: [
        Text(
          '${s.combination}:',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        OutlinedButton.icon(
          onPressed: () => showCombinationSheet(
            context,
            current: state.combination,
            title: s.combination,
            options: [
              for (final e in g12Combinations.entries)
                CombinationOption(
                  e.key,
                  e.value
                      .map((id) => g12Subjects[id]?.name(state.langMm) ?? id)
                      .join(' · '),
                  subjectColor(e.value.last),
                ),
            ],
            onSelected: (v) {
              state.combination = v;
              state.save();
            },
          ),
          icon: const Icon(Icons.school_rounded),
          label: Text(state.combination),
        ),
        if (estimate != null)
          HudChip(
            icon: Icons.emoji_events_rounded,
            value: '$estimate / 600',
            color: Brand.xp,
          ),
      ],
    );
  }

  Widget _proCard(BuildContext context) {
    final s = state.s;
    final unlocked = state.unlocked(state.track);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.card),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ProHubScreen(state: state)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Medallion(
                icon: unlocked
                    ? Icons.workspace_premium_rounded
                    : Icons.lock_rounded,
                color: Brand.xp,
                size: 52,
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.proTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      // Verdict band is free, so free users get a reason
                      // to open the hub instead of a bare lock message.
                      unlocked ? s.proDesc : s.verdictFreeNote,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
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

  Widget _subjectTile(BuildContext context, SubjectInfo subject) {
    final s = state.s;
    final theme = Theme.of(context);
    final pack = state.packForSubject(subject.id);
    final best = state.bestFraction(subject.id);
    final lp = state.lessonPackForSubject(subject.id);
    final color = subjectColor(subject.id);
    final done = lp == null ? 0 : state.lessonsDone(lp);
    final total = lp?.lessons.length ?? 0;
    final progress = total == 0 ? 0.0 : done / total;
    return Card(
      // Grid cell already provides spacing; theme card margin would overflow.
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: pack == null
            ? null
            : () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      SubjectScreen(state: state, subject: subject, pack: pack),
                ),
              ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Medallion(
                    icon: pack == null
                        ? Icons.hourglass_empty_rounded
                        : subjectIcon(subject.id),
                    color: color,
                    size: 54,
                  ),
                  const Spacer(),
                  if (best != null)
                    HudChip(
                      icon: Icons.emoji_events_rounded,
                      value: state.track == 'ged'
                          ? '${gedScaledScore(best)}'
                          : '${g12SubjectMarks(best)}',
                      color: Brand.xp,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                subject.name(state.langMm),
                style: theme.textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Text(
                pack == null
                    ? s.contentComing
                    : '${pack.questions.length} ${s.questions} · $total ${s.lessons}',
                style: theme.textTheme.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: ThickBar(value: progress, color: color),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$done/$total',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ],
              ),
            ],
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
      appBar: AppBar(
        title: Text(widget.subject.name(state.langMm)),
        actions: calculatorActions(context, s, widget.subject.id),
      ),
      body: page(
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  colors: [
                    subjectColor(widget.subject.id),
                    deepOf(subjectColor(widget.subject.id)),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: deepOf(
                      subjectColor(widget.subject.id),
                    ).withValues(alpha: 0.5),
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Medallion(
                    icon: subjectIcon(widget.subject.id),
                    color: Colors.white.withValues(alpha: 0.25),
                    size: 62,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.subject.name(state.langMm),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        Text(
                          '${pack.questions.length} ${s.questions} · '
                          '${state.lessonPackForSubject(widget.subject.id)?.lessons.length ?? 0} ${s.lessons} · '
                          '${widget.subject.examMinutes} ${s.minutes}',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            LessonsEntryCard(state: state, subject: widget.subject),
            const SizedBox(height: 20),
            SectionHeader(title: s.mockExam),
            const SizedBox(height: 12),
            for (var i = 0; i < mocks.length; i++)
              Card(
                child: ListTile(
                  leading: Medallion(
                    icon: i < freeMockLimit || unlocked
                        ? Icons.timer_rounded
                        : Icons.lock_rounded,
                    color: subjectColor(widget.subject.id),
                    size: 46,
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
            SectionHeader(title: s.oldQuestions),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: Medallion(
                  icon: Icons.history_edu_rounded,
                  color: subjectColor(widget.subject.id),
                  size: 46,
                ),
                title: Text(s.oldQuestions),
                subtitle: Text(
                  '${s.oldQuestionsDesc}\n${s.oldQuestionsHonestNote}',
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showOldQuestionSheet(
                  context,
                  state: state,
                  subject: widget.subject,
                  pack: pack,
                  unlocked: unlocked,
                  onLocked: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LicenceScreen(state: state),
                    ),
                  ),
                ),
              ),
            ),
            if (widget.subject.id == 'ged-rla') ...[
              const SizedBox(height: 20),
              SectionHeader(title: s.erTitle),
              const SizedBox(height: 12),
              ErEntryCard(
                state: state,
                onLocked: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LicenceScreen(state: state),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            SectionHeader(title: s.practice),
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
            SectionHeader(title: s.proTitle),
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
            Card(
              child: ListTile(
                leading: const Icon(Icons.phone_android_outlined),
                title: Text(s.deviceCode),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      state.deviceCode,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(s.deviceCodeDesc),
                  ],
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.copy),
                  tooltip: s.deviceCode,
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: state.deviceCode),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(s.copied)));
                    }
                  },
                ),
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
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.send_rounded, size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            s.buyProContact,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(s.buyProSteps, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 6),
                    const SelectableText('https://t.me/hidecard1'),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          const ClipboardData(text: 'https://t.me/hidecard1'),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(s.copied)));
                        }
                      },
                      icon: const Icon(Icons.copy),
                      label: Text(s.copyTelegram),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            EcosystemCard(state: state),
            const SizedBox(height: 8),
            Text(s.ecosystemLifetimeNote, style: theme.textTheme.bodySmall),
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
                hintText: 'MMEXAM-ALL-XXXXXXXX-XXXXXXXX-XXXX-…',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.key),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () {
                final check = state.applyLicenceKey(_controller.text);
                setState(() {
                  _messageOk = check.ok;
                  _message = check.ok
                      ? s.keyValid
                      : check.verdict == LicenceVerdict.wrongDevice
                      ? s.keyWrongDevice
                      : s.keyInvalid;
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
