/// Lessons tab: subject list -> chapter-grouped lesson list (+ search)
/// -> step-by-step lesson reader with mini check + completion marking.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import 'design.dart';
import 'lesson_diagrams.dart';
import 'lessons.dart';
import 'models.dart';
import 'screens.dart' show LicenceScreen, page;
import 'store.dart';

/// Entry card used on Home / Subject screens.
class LessonsEntryCard extends StatelessWidget {
  final AppState state;
  final SubjectInfo? subject; // null = all subjects of current track
  const LessonsEntryCard({super.key, required this.state, this.subject});

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final lp = subject == null ? null : state.lessonPackForSubject(subject!.id);
    return Card(
      child: ListTile(
        leading: Medallion(
          icon: subject == null
              ? Icons.menu_book_rounded
              : subjectIcon(subject!.id),
          color: subjectColor(subject?.id ?? ''),
          size: 52,
        ),
        title: Text(s.lessons, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(
          lp == null
              ? s.lessonsDesc
              : '${lp.lessons.length} ${s.lessons} · '
                    '${s.lessonsProgress(state.lessonsDone(lp), lp.lessons.length)}',
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => subject == null
                ? LessonsHomeScreen(state: state)
                : SubjectLessonsScreen(state: state, subject: subject!),
          ),
        ),
      ),
    );
  }
}

class LessonsHomeScreen extends StatelessWidget {
  final AppState state;
  final bool embedded;
  const LessonsHomeScreen({
    super.key,
    required this.state,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    return Scaffold(
      appBar: embedded ? null : AppBar(title: Text(s.lessons)),
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) => page(
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              SectionHeader(title: s.lessons, subtitle: s.lessonsDesc),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.lock_open_rounded,
                    size: 17,
                    color: Brand.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      s.freeLessonsNote,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.md),
              LayoutBuilder(
                builder: (context, c) {
                  final cols = c.maxWidth > 760 ? 3 : 2;
                  return GridView.count(
                    crossAxisCount: cols,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: cols == 3 ? 1.02 : 0.92,
                    children: [
                      for (final sub in state.currentSubjects)
                        _tile(context, sub),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, SubjectInfo subject) {
    final s = state.s;
    final theme = Theme.of(context);
    final lp = state.lessonPackForSubject(subject.id);
    final color = subjectColor(subject.id);
    final done = lp == null ? 0 : state.lessonsDone(lp);
    final total = lp?.lessons.length ?? 0;
    return Card(
      margin: EdgeInsets.zero, // grid spacing provides the gap
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                SubjectLessonsScreen(state: state, subject: subject),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Medallion(
                icon: lp == null
                    ? Icons.hourglass_empty_rounded
                    : subjectIcon(subject.id),
                color: color,
                size: 54,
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
                lp == null ? s.lessonsComing : '$total ${s.lessons}',
                style: theme.textTheme.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: ThickBar(
                      value: total == 0 ? 0 : done / total,
                      color: color,
                    ),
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

class SubjectLessonsScreen extends StatefulWidget {
  final AppState state;
  final SubjectInfo subject;
  const SubjectLessonsScreen({
    super.key,
    required this.state,
    required this.subject,
  });
  @override
  State<SubjectLessonsScreen> createState() => _SubjectLessonsScreenState();
}

class _SubjectLessonsScreenState extends State<SubjectLessonsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final s = state.s;
    final lp = state.lessonPackForSubject(widget.subject.id);
    final pack = state.packForSubject(widget.subject.id);
    final unlocked = state.unlocked(widget.subject.track);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${widget.subject.name(state.langMm)} · ${s.lessons}',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          if (lp == null || lp.lessons.isEmpty) {
            return page(
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Icon(Icons.menu_book_outlined, size: 48),
                  const SizedBox(height: 12),
                  Text(s.lessonsComing),
                  const SizedBox(height: 12),
                  _atuthinCard(context),
                ],
              ),
            );
          }
          final visible = searchLessons(lp.lessons, _query);
          // Group visible lessons by chapter, keeping pack order.
          final chapterTitle = <String, String>{
            for (final ch in pack?.chapters ?? const <Chapter>[])
              ch.id: state.langMm ? ch.titleMm : ch.title,
          };
          final groups = <String, List<(int, Lesson)>>{};
          for (var i = 0; i < lp.lessons.length; i++) {
            final lesson = lp.lessons[i];
            if (!visible.contains(lesson)) continue;
            groups.putIfAbsent(lesson.chapterId, () => []).add((i, lesson));
          }
          return page(
            ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                _headerBanner(context, lp),
                const SizedBox(height: Space.md),
                ThickBar(
                  color: subjectColor(widget.subject.id),
                  value: lp.lessons.isEmpty
                      ? 0
                      : state.lessonsDone(lp) / lp.lessons.length,
                ),
                const SizedBox(height: 6),
                Text(
                  s.lessonsProgress(state.lessonsDone(lp), lp.lessons.length),
                ),
                if (!unlocked) ...[
                  const SizedBox(height: 4),
                  Text(s.freeLessonsNote),
                ],
                const SizedBox(height: 12),
                TextField(
                  decoration: InputDecoration(
                    labelText: s.searchLessons,
                    prefixIcon: const Icon(Icons.search),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 12),
                if (visible.isEmpty) Text(s.noLessonResults),
                for (final entry in groups.entries) ...[
                  if ((chapterTitle[entry.key] ?? '').isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 20, bottom: 14),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: subjectColor(widget.subject.id),
                        borderRadius: BorderRadius.circular(Radii.tile),
                        boxShadow: [
                          BoxShadow(
                            color: deepOf(subjectColor(widget.subject.id)),
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.flag_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              chapterTitle[entry.key]!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  for (final (index, lesson) in entry.value)
                    _lessonTile(context, lp, index, lesson, unlocked),
                ],
                const SizedBox(height: 16),
                _atuthinCard(context),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _atuthinCard(BuildContext context) {
    final s = widget.state.s;
    final url = subjectLessonUrl(widget.subject.id);
    return Card(
      child: ListTile(
        leading: const Icon(Icons.school),
        title: Text(s.lessonLink),
        subtitle: SelectableText(url),
        trailing: IconButton(
          icon: const Icon(Icons.copy),
          tooltip: s.copied,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: url));
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(s.copied)));
            }
          },
        ),
      ),
    );
  }

  Widget _headerBanner(BuildContext context, LessonPack lp) {
    final s = widget.state.s;
    final color = subjectColor(widget.subject.id);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.hero),
        gradient: LinearGradient(
          colors: [color, deepOf(color)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: deepOf(color).withValues(alpha: 0.5),
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Medallion(
            icon: subjectIcon(widget.subject.id),
            color: Colors.white.withValues(alpha: 0.25),
            size: 60,
          ),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.subject.name(widget.state.langMm),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  s.lessonsProgress(
                    widget.state.lessonsDone(lp),
                    lp.lessons.length,
                  ),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          ProgressRing(
            value: lp.lessons.isEmpty
                ? 0
                : widget.state.lessonsDone(lp) / lp.lessons.length,
            size: 64,
            child: Text(
              '${lp.lessons.isEmpty ? 0 : (widget.state.lessonsDone(lp) / lp.lessons.length * 100).round()}%',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _lessonTile(
    BuildContext context,
    LessonPack lp,
    int index,
    Lesson lesson,
    bool unlocked,
  ) {
    final state = widget.state;
    final s = state.s;
    final theme = Theme.of(context);
    final open = lessonUnlocked(
      lesson: lesson,
      index: index,
      trackUnlocked: unlocked,
    );
    final done = state.isLessonDone(lp, lesson);
    final color = subjectColor(widget.subject.id);
    // Current = first open, not-done lesson (Brilliant: clear position).
    final isCurrent =
        open &&
        !done &&
        lp.lessons
            .take(index)
            .every(
              (l) =>
                  state.isLessonDone(lp, l) ||
                  !lessonUnlocked(
                    lesson: l,
                    index: lp.lessons.indexOf(l),
                    trackUnlocked: unlocked,
                  ),
            );
    final nodeColor = done
        ? Brand.primary
        : open
        ? color
        : theme.colorScheme.surfaceContainerHigh;
    // Duolingo winding path: node column offsets in a gentle wave.
    const wave = [0.0, 14.0, 20.0, 14.0, 0.0, -14.0, -20.0, -14.0];
    final offset = wave[index % wave.length];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 96,
            child: Center(
              child: Transform.translate(
                offset: Offset(offset, 0),
                child: GestureDetector(
                  onTap: () => _openLesson(context, lp, index, open),
                  child: Container(
                    width: isCurrent ? 76 : 68,
                    height: isCurrent ? 76 : 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: nodeColor,
                      border: isCurrent
                          ? Border.all(color: Brand.gold, width: 4)
                          : null,
                      boxShadow: [
                        BoxShadow(
                          color: open || done
                              ? deepOf(nodeColor)
                              : theme.colorScheme.outline,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Icon(
                      done
                          ? Icons.check_rounded
                          : open
                          ? Icons.play_arrow_rounded
                          : Icons.lock_rounded,
                      color: open || done
                          ? Colors.white
                          : theme.colorScheme.onSurfaceVariant,
                      size: 32,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Card(
              color: isCurrent
                  ? color.withValues(
                      alpha: theme.brightness == Brightness.dark ? 0.22 : 0.10,
                    )
                  : null,
              child: InkWell(
                borderRadius: BorderRadius.circular(Radii.card),
                onTap: () => _openLesson(context, lp, index, open),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lesson.titleFor(state.langMm),
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          if (lesson.minutes != null)
                            '${lesson.minutes} ${s.minutes}',
                          if (!unlocked && open) s.lessonFree,
                          if (!open) s.locked,
                          if (done) s.completed,
                          if (isCurrent) s.t('အခု လေ့လာရန်', 'Up next'),
                        ].join(' · '),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openLesson(BuildContext context, LessonPack lp, int index, bool open) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => open
            ? LessonReaderScreen(
                state: widget.state,
                subject: widget.subject,
                pack: lp,
                index: index,
              )
            : LicenceScreen(state: widget.state),
      ),
    );
  }
}

class LessonReaderScreen extends StatefulWidget {
  final AppState state;
  final SubjectInfo subject;
  final LessonPack pack;
  final int index;
  const LessonReaderScreen({
    super.key,
    required this.state,
    required this.subject,
    required this.pack,
    required this.index,
  });
  @override
  State<LessonReaderScreen> createState() => _LessonReaderScreenState();
}

class _LessonReaderScreenState extends State<LessonReaderScreen> {
  int? _checkPicked;

  Lesson get lesson => widget.pack.lessons[widget.index];

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final s = state.s;
    final mm = state.langMm;
    final theme = Theme.of(context);
    final done = state.isLessonDone(widget.pack, lesson);
    final hasPrev = widget.index > 0;
    final hasNext = widget.index + 1 < widget.pack.lessons.length;
    final nextOpen =
        hasNext &&
        lessonUnlocked(
          lesson: widget.pack.lessons[widget.index + 1],
          index: widget.index + 1,
          trackUnlocked: state.unlocked(widget.subject.track),
        );
    return Scaffold(
      appBar: AppBar(
        title: Text(lesson.titleFor(mm), overflow: TextOverflow.ellipsis),
      ),
      body: page(
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              '${widget.subject.name(mm)} · ${widget.index + 1} / '
              '${widget.pack.lessons.length}'
              '${lesson.minutes != null ? ' · ${lesson.minutes} ${s.minutes}' : ''}',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Text(lesson.titleFor(mm), style: theme.textTheme.headlineSmall),
            if (lesson.diagram != null) ...[
              const SizedBox(height: 14),
              LessonDiagram(
                type: lesson.diagram!,
                mm: mm,
                labels: lesson.diagramLabels,
                values: lesson.diagramValues,
                titleMm: lesson.diagramTitleMm,
                titleEn: lesson.diagramTitleEn,
              ),
            ],
            for (final section in lesson.sections) ...[
              if (section.headingFor(mm).isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  section.headingFor(mm),
                  style: theme.textTheme.titleMedium,
                ),
              ],
              if (section.bodyFor(mm).isNotEmpty) ...[
                const SizedBox(height: 8),
                SelectableText(
                  section.bodyFor(mm),
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
                ),
              ],
              if ((section.exampleFor(mm) ?? '').isNotEmpty) ...[
                const SizedBox(height: 10),
                Card(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: 0.45,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.lightbulb_outline, size: 18),
                            const SizedBox(width: 6),
                            Text(s.example, style: theme.textTheme.titleSmall),
                          ],
                        ),
                        const SizedBox(height: 6),
                        SelectableText(section.exampleFor(mm)!),
                      ],
                    ),
                  ),
                ),
              ],
            ],
            if (lesson.keyPointsFor(mm).isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(s.keyPoints, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final point in lesson.keyPointsFor(mm))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(point)),
                    ],
                  ),
                ),
            ],
            if (lesson.check != null) ...[
              const SizedBox(height: 24),
              _miniCheck(context, lesson.check!),
            ],
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: () {
                state.setLessonDone(widget.pack, lesson, !done);
                setState(() {});
              },
              icon: Icon(done ? Icons.check_circle : Icons.done_all),
              label: Text(done ? s.completed : s.markComplete),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: hasPrev
                        ? () => Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => LessonReaderScreen(
                                state: state,
                                subject: widget.subject,
                                pack: widget.pack,
                                index: widget.index - 1,
                              ),
                            ),
                          )
                        : null,
                    icon: const Icon(Icons.arrow_back),
                    label: Text(s.prevLesson, overflow: TextOverflow.ellipsis),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: !hasNext
                        ? null
                        : () => Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => nextOpen
                                  ? LessonReaderScreen(
                                      state: state,
                                      subject: widget.subject,
                                      pack: widget.pack,
                                      index: widget.index + 1,
                                    )
                                  : LicenceScreen(state: state),
                            ),
                          ),
                    icon: Icon(
                      nextOpen || !hasNext
                          ? Icons.arrow_forward
                          : Icons.lock_outline,
                    ),
                    label: Text(s.nextLesson, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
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
          ],
        ),
      ),
    );
  }

  Widget _miniCheck(BuildContext context, LessonCheck check) {
    final s = widget.state.s;
    final mm = widget.state.langMm;
    final theme = Theme.of(context);
    final picked = _checkPicked;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.quiz_outlined, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(s.miniCheck, style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              mm && check.promptMm.isNotEmpty ? check.promptMm : check.prompt,
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < check.options.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: OutlinedButton(
                  onPressed: () => setState(() => _checkPicked = i),
                  style: picked == null
                      ? null
                      : OutlinedButton.styleFrom(
                          backgroundColor: i == check.answer
                              ? Colors.green.withValues(alpha: 0.18)
                              : i == picked
                              ? Colors.red.withValues(alpha: 0.18)
                              : null,
                        ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(check.options[i]),
                  ),
                ),
              ),
            if (picked != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    picked == check.answer
                        ? Icons.check_circle
                        : Icons.cancel_outlined,
                    color: picked == check.answer ? Colors.green : Colors.red,
                  ),
                  const SizedBox(width: 8),
                  Text(picked == check.answer ? s.correct : s.incorrect),
                ],
              ),
              if (check.explanationMm.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(check.explanationMm),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
