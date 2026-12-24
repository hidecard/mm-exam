/// Lessons tab: subject list -> chapter-grouped lesson list (+ search)
/// -> step-by-step lesson reader with mini check + completion marking.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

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
        leading: const CircleAvatar(child: Icon(Icons.menu_book_outlined)),
        title: Text(s.lessons),
        subtitle: Text(
          lp == null
              ? s.lessonsDesc
              : '${lp.lessons.length} ${s.lessons} · '
                    '${s.lessonsProgress(state.lessonsDone(lp), lp.lessons.length)}',
        ),
        trailing: const Icon(Icons.chevron_right),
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
  final bool embedded; // true when shown as a bottom tab (shell has AppBar)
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
            padding: const EdgeInsets.all(16),
            children: [
              Text(s.lessonsDesc),
              const SizedBox(height: 4),
              Text(s.freeLessonsNote),
              const SizedBox(height: 12),
              for (final subject in state.currentSubjects)
                _subjectTile(context, subject),
            ],
          ),
        ),
      ),
    );
  }

  Widget _subjectTile(BuildContext context, SubjectInfo subject) {
    final s = state.s;
    final lp = state.lessonPackForSubject(subject.id);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(
            lp == null ? Icons.hourglass_empty : Icons.menu_book_outlined,
          ),
        ),
        title: Text(subject.name(state.langMm)),
        subtitle: Text(
          lp == null
              ? s.lessonsComing
              : '${lp.lessons.length} ${s.lessons} · '
                    '${s.lessonsProgress(state.lessonsDone(lp), lp.lessons.length)}',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                SubjectLessonsScreen(state: state, subject: subject),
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
              padding: const EdgeInsets.all(16),
              children: [
                LinearProgressIndicator(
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
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 4),
                      child: Text(
                        chapterTitle[entry.key]!,
                        style: Theme.of(context).textTheme.titleMedium,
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

  Widget _lessonTile(
    BuildContext context,
    LessonPack lp,
    int index,
    Lesson lesson,
    bool unlocked,
  ) {
    final state = widget.state;
    final s = state.s;
    final open = lessonUnlocked(
      lesson: lesson,
      index: index,
      trackUnlocked: unlocked,
    );
    final done = state.isLessonDone(lp, lesson);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(
            done
                ? Icons.check_circle
                : open
                ? Icons.play_lesson_outlined
                : Icons.lock_outline,
          ),
        ),
        title: Text(lesson.titleFor(state.langMm)),
        subtitle: Text(
          [
            if (lesson.minutes != null) '${lesson.minutes} ${s.minutes}',
            if (!unlocked && open) s.lessonFree,
            if (!open) s.locked,
            if (done) s.completed,
          ].join(' · '),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => open
                ? LessonReaderScreen(
                    state: state,
                    subject: widget.subject,
                    pack: lp,
                    index: index,
                  )
                : LicenceScreen(state: state),
          ),
        ),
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
