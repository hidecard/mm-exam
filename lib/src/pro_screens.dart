/// Pro (Lifetime) screens: hub with locked upsell, weak-topic drill entry,
/// custom mock builder, mock history + trend chart, bookmark review,
/// progress report. Gated per track by licence scope — except the
/// readiness verdict band, which is free (Smith 2026-12-26: verdict band
/// free, weak drill Pro); its screen lives in readiness_screen.dart.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import 'exam_screen.dart';
import 'extended_response.dart';
import 'logic.dart';
import 'models.dart';
import 'pro.dart';
import 'readiness_screen.dart';
import 'screens.dart' show LicenceScreen, page;
import 'store.dart';

/// Locked-state card shown to free users instead of a broken screen.
Widget proLockedCard(BuildContext context, AppState state, String title) {
  final s = state.s;
  return Card(
    child: ListTile(
      leading: const Icon(Icons.lock_outline),
      title: Text(title),
      subtitle: Text('${s.proLockedDesc}\n${s.buyProContact}'),
      trailing: FilledButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => LicenceScreen(state: state)),
        ),
        child: Text(s.unlock),
      ),
    ),
  );
}

Widget _proTile(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String subtitle,
  required VoidCallback? onTap,
}) {
  return Card(
    child: ListTile(
      leading: CircleAvatar(child: Icon(icon)),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );
}

// ---------------------------------------------------------------------------
// Pro hub for the current track
// ---------------------------------------------------------------------------

class ProHubScreen extends StatelessWidget {
  final AppState state;
  const ProHubScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final track = state.track;
    final unlocked = state.unlocked(track);
    final subjects = state.currentSubjects;
    return Scaffold(
      appBar: AppBar(
        title: Text('${s.proTitle} · ${track == 'ged' ? 'GED' : 'Grade 12'}'),
      ),
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) => page(
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(s.proDesc),
              const SizedBox(height: 12),
              if (!unlocked) proLockedCard(context, state, s.proTitle),
              const SizedBox(height: 8),
              Text(s.readiness, style: Theme.of(context).textTheme.titleMedium),
              if (!unlocked) ...[
                const SizedBox(height: 4),
                Text(
                  s.verdictFreeNote,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 8),
              for (final subject in subjects) _readinessTile(context, subject),
              const SizedBox(height: 16),
              Text(s.proTitle, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final subject in subjects)
                if (state.packForSubject(subject.id) != null) ...[
                  _proTile(
                    context,
                    icon: Icons.fitness_center,
                    title: '${subject.name(state.langMm)} · ${s.weakDrill}',
                    subtitle: unlocked ? s.weakDrillDesc : s.locked,
                    onTap: () => unlocked
                        ? _startDrill(context, subject)
                        : _goLicence(context),
                  ),
                  _proTile(
                    context,
                    icon: Icons.tune,
                    title: '${subject.name(state.langMm)} · ${s.customMock}',
                    subtitle: unlocked ? s.customMockDesc : s.locked,
                    onTap: () => unlocked
                        ? Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CustomMockScreen(
                                state: state,
                                subject: subject,
                                pack: state.packForSubject(subject.id)!,
                              ),
                            ),
                          )
                        : _goLicence(context),
                  ),
                  _proTile(
                    context,
                    icon: Icons.show_chart,
                    title: '${subject.name(state.langMm)} · ${s.historyTrend}',
                    subtitle: unlocked
                        ? '${state.attemptCount(subject.id)} ${s.attempts}'
                        : s.locked,
                    onTap: () => unlocked
                        ? Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  HistoryScreen(state: state, subject: subject),
                            ),
                          )
                        : _goLicence(context),
                  ),
                ],
              if (track == 'ged')
                _proTile(
                  context,
                  icon: Icons.edit_note_rounded,
                  title: s.erTitle,
                  subtitle: s.erDesc,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ErListScreen(state: state, onLocked: () => _goLicence(context)),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              _proTile(
                context,
                icon: Icons.bookmark,
                title: s.bookmarkReview,
                subtitle: unlocked ? s.bookmarkReview : s.locked,
                onTap: () => unlocked
                    ? Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BookmarkReviewScreen(state: state),
                        ),
                      )
                    : _goLicence(context),
              ),
              _proTile(
                context,
                icon: Icons.description_outlined,
                title: s.progressReport,
                subtitle: unlocked ? s.progressReportDesc : s.locked,
                onTap: () => unlocked
                    ? Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProgressReportScreen(state: state),
                        ),
                      )
                    : _goLicence(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _goLicence(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => LicenceScreen(state: state)),
  );

  void _startDrill(BuildContext context, SubjectInfo subject) {
    final pack = state.packForSubject(subject.id)!;
    final now = DateTime.now();
    final seed = now.year * 10000 + now.month * 100 + now.day;
    final questions = weakTopicDrill(pack, state.questionStats, seed: seed);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PracticeScreen(
          state: state,
          pack: pack,
          questions: questions,
          title: '${subject.name(state.langMm)} · ${state.s.weakDrill}',
        ),
      ),
    );
  }

  /// Free for everyone (verdict band free, drill Pro): shows the band and
  /// opens the verdict screen; gating happens on the drill button there.
  Widget _readinessTile(BuildContext context, SubjectInfo subject) {
    final s = state.s;
    final fractions = state.attempts
        .where((a) => a.subject == subject.id)
        .map((a) => a.fraction)
        .toList();
    final readiness = readinessEstimate(fractions);
    return Card(
      child: ListTile(
        leading: const Icon(Icons.speed),
        title: Text(subject.name(state.langMm)),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                ReadinessVerdictScreen(state: state, subject: subject),
          ),
        ),
        subtitle: readiness == null
            ? Text(s.noAttemptsYet)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${s.readinessBand(readiness.band)} · ${state.track == 'ged' ? '${gedScaledScore(readiness.fraction)}/200' : '${g12SubjectMarks(readiness.fraction)}/100'}'
                    ' · ${readiness.attempts} ${s.attempts}',
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: readiness.fraction < 0.04
                        ? 0.04
                        : readiness.fraction,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (readiness != null)
              Icon(
                readiness.trend > 0.02
                    ? Icons.trending_up
                    : readiness.trend < -0.02
                    ? Icons.trending_down
                    : Icons.trending_flat,
                color: readiness.trend > 0.02
                    ? Colors.green
                    : readiness.trend < -0.02
                    ? Colors.red
                    : null,
              ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Custom mock builder
// ---------------------------------------------------------------------------

class CustomMockScreen extends StatefulWidget {
  final AppState state;
  final SubjectInfo subject;
  final ContentPack pack;
  const CustomMockScreen({
    super.key,
    required this.state,
    required this.subject,
    required this.pack,
  });
  @override
  State<CustomMockScreen> createState() => _CustomMockScreenState();
}

class _CustomMockScreenState extends State<CustomMockScreen> {
  final Set<String> _chapters = {};
  int _count = 20;
  int _minutes = 30;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final s = state.s;
    final pack = widget.pack;
    final available = _chapters.isEmpty
        ? pack.questions.length
        : pack.questions.where((q) => _chapters.contains(q.chapterId)).length;
    final effectiveCount = _count.clamp(1, available == 0 ? 1 : available);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${widget.subject.name(state.langMm)} · ${s.customMock}',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: page(
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              s.chooseChapters,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final ch in pack.chapters)
                  FilterChip(
                    label: Text(state.langMm ? ch.titleMm : ch.title),
                    selected: _chapters.contains(ch.id),
                    onSelected: (selected) => setState(
                      () => selected
                          ? _chapters.add(ch.id)
                          : _chapters.remove(ch.id),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text('${s.questionCount}: $effectiveCount / $available'),
            Slider(
              value: effectiveCount.toDouble(),
              min: 1,
              max: (available == 0 ? 1 : available).toDouble(),
              divisions: available > 1 ? available - 1 : null,
              onChanged: available == 0
                  ? null
                  : (v) => setState(() => _count = v.round()),
            ),
            Text('${s.timeMinutes}: $_minutes'),
            Slider(
              value: _minutes.toDouble(),
              min: 5,
              max: 180,
              divisions: 35,
              onChanged: (v) => setState(() => _minutes = v.round()),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: available == 0
                  ? null
                  : () {
                      final questions = customMockQuestions(
                        pack,
                        chapterIds: _chapters,
                        count: effectiveCount,
                        seed: DateTime.now().millisecondsSinceEpoch % 100000,
                      );
                      final mock = MockSet(
                        'custom-${DateTime.now().millisecondsSinceEpoch}',
                        '${widget.subject.name(state.langMm)} · ${s.customMock}',
                        _minutes,
                        questions.map((q) => q.id).toList(),
                      );
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MockExamScreen(
                            state: state,
                            pack: pack,
                            mock: mock,
                          ),
                        ),
                      );
                    },
              icon: const Icon(Icons.timer),
              label: Text(s.start),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Mock history + trend chart
// ---------------------------------------------------------------------------

class HistoryScreen extends StatelessWidget {
  final AppState state;
  final SubjectInfo subject;
  const HistoryScreen({super.key, required this.state, required this.subject});

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final attempts = state.attempts
        .where((a) => a.subject == subject.id)
        .toList();
    final readiness = readinessEstimate(
      attempts.map((a) => a.fraction).toList(),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${subject.name(state.langMm)} · ${s.historyTrend}',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: page(
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (attempts.isEmpty) Text(s.noAttemptsYet),
            if (attempts.isNotEmpty) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.historyTrend,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 180,
                        child: CustomPaint(
                          size: const Size(double.infinity, 180),
                          painter: _TrendPainter(
                            attempts.map((a) => a.fraction).toList(),
                            passFraction: state.track == 'ged' ? 0.45 : 0.40,
                            lineColor: Theme.of(context).colorScheme.primary,
                            passColor: Colors.green,
                            gridColor: Theme.of(context).dividerColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.estimateNote,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              if (readiness != null) ...[
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.speed),
                    title: Text(
                      '${s.readiness}: ${s.readinessBand(readiness.band)}',
                    ),
                    subtitle: Text(
                      state.track == 'ged'
                          ? '${gedScaledScore(readiness.fraction)} / 200 · ${s.passLine} 145'
                          : '${g12SubjectMarks(readiness.fraction)} / 100 · ${s.passLine} 40',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              for (var i = attempts.length - 1; i >= 0; i--)
                Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text('${i + 1}')),
                    title: Text(
                      state.track == 'ged'
                          ? '${gedScaledScore(attempts[i].fraction)} / 200'
                          : '${g12SubjectMarks(attempts[i].fraction)} / 100',
                    ),
                    subtitle: Text(
                      '${dayKey(attempts[i].at)} · ${(attempts[i].fraction * 100).round()}% · ${attempts[i].mockId}',
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  final List<double> fractions;
  final double passFraction;
  final Color lineColor, passColor, gridColor;
  const _TrendPainter(
    this.fractions, {
    required this.passFraction,
    required this.lineColor,
    required this.passColor,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final passY = size.height * (1 - passFraction);
    canvas.drawLine(
      Offset(0, passY),
      Offset(size.width, passY),
      Paint()
        ..color = passColor
        ..strokeWidth = 1.5,
    );
    if (fractions.isEmpty) return;
    Offset pointAt(int i) {
      final x = fractions.length == 1
          ? size.width / 2
          : size.width * i / (fractions.length - 1);
      final y = size.height * (1 - fractions[i].clamp(0, 1));
      return Offset(x, y);
    }

    final line = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
    for (var i = 1; i < fractions.length; i++) {
      path.lineTo(pointAt(i).dx, pointAt(i).dy);
    }
    canvas.drawPath(path, line);
    final dot = Paint()..color = lineColor;
    for (var i = 0; i < fractions.length; i++) {
      canvas.drawCircle(pointAt(i), 4, dot);
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.fractions != fractions || old.lineColor != lineColor;
}

// ---------------------------------------------------------------------------
// Bookmark review
// ---------------------------------------------------------------------------

class BookmarkReviewScreen extends StatelessWidget {
  final AppState state;
  const BookmarkReviewScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final grouped = bookmarkedQuestions(
      state.packs,
      state.bookmarks,
      state.track,
    );
    return Scaffold(
      appBar: AppBar(title: Text(s.bookmarkReview)),
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          final current = bookmarkedQuestions(
            state.packs,
            state.bookmarks,
            state.track,
          );
          return page(
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (current.isEmpty) Text(s.noBookmarksYet),
                for (final entry in current.entries)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.bookmark),
                      title: Text(entry.key.subjectMm),
                      subtitle: Text('${entry.value.length} ${s.questions}'),
                      trailing: FilledButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PracticeScreen(
                              state: state,
                              pack: entry.key,
                              questions: entry.value,
                              title: s.bookmarkReview,
                            ),
                          ),
                        ),
                        child: Text(s.start),
                      ),
                    ),
                  ),
                // Keep grouped referenced for first frame before animation.
                if (grouped.isEmpty && current.isNotEmpty)
                  const SizedBox.shrink(),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Progress report
// ---------------------------------------------------------------------------

class ProgressReportScreen extends StatelessWidget {
  final AppState state;
  const ProgressReportScreen({super.key, required this.state});

  String _report() {
    final s = state.s;
    final lines = <String>[];
    for (final subject in state.currentSubjects) {
      final fractions = state.attempts
          .where((a) => a.subject == subject.id)
          .map((a) => a.fraction)
          .toList();
      final readiness = readinessEstimate(fractions);
      final best = state.bestFraction(subject.id);
      final name = subject.name(state.langMm);
      if (readiness == null) {
        lines.add('$name: ${s.noAttemptsYet}');
      } else {
        final score = state.track == 'ged'
            ? '${gedScaledScore(readiness.fraction)}/200'
            : '${g12SubjectMarks(readiness.fraction)}/100';
        final bestText = best == null
            ? ''
            : ' · ${s.bestScore} ${state.track == 'ged' ? '${gedScaledScore(best)}/200' : '${g12SubjectMarks(best)}/100'}';
        lines.add(
          '$name: $score (${s.readinessBand(readiness.band)})$bestText · ${readiness.attempts} ${s.attempts}',
        );
      }
    }
    return progressReportText(
      mm: state.langMm,
      trackLabel: state.track == 'ged'
          ? 'GED'
          : 'Grade 12 (${state.combination})',
      streakDays: state.streak,
      totalAttempts: state.attempts.length,
      wrongDue: state.dueWrong.length,
      wrongTotal: state.wrongBook.length,
      subjectLines: lines,
      date: DateTime.now(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final report = _report();
    return Scaffold(
      appBar: AppBar(title: Text(s.progressReport)),
      body: page(
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SelectableText(report),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: report));
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(s.copied)));
                }
              },
              icon: const Icon(Icons.copy),
              label: Text(s.copyReport),
            ),
          ],
        ),
      ),
    );
  }
}
