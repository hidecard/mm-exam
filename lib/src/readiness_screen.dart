/// Readiness verdict screen (Smith 2026-12-26, approved recommendation):
/// per-subject verdict band + pass marker + trend + weakest 3 topics +
/// next step, aggregated from mock history. The verdict band and the
/// weak-topic list are FREE for everyone; only the weak-topic drill is
/// Pro-gated. The honest label ("official prediction မဟုတ်") is shown in
/// every state, including no-mock-yet. Fully offline, own mock data only.
library;

import 'package:flutter/material.dart';

import 'exam_screen.dart';
import 'logic.dart';
import 'models.dart';
import 'pro.dart';
import 'screens.dart' show LicenceScreen, SubjectScreen, page;
import 'store.dart';

class ReadinessVerdictScreen extends StatefulWidget {
  final AppState state;
  final SubjectInfo subject;
  const ReadinessVerdictScreen({
    super.key,
    required this.state,
    required this.subject,
  });

  @override
  State<ReadinessVerdictScreen> createState() => _ReadinessVerdictScreenState();
}

class _ReadinessVerdictScreenState extends State<ReadinessVerdictScreen> {
  late SubjectInfo _subject = widget.subject;

  static const _bandColors = [
    Color(0xFFF87171), // 0 not ready
    Color(0xFFFB923C), // 1 building
    Color(0xFFFACC15), // 2 near pass
    Color(0xFF4ADE80), // 3 ready-ish
  ];

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final s = state.s;
    final track = state.track;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(s.verdictTitle)),
      body: AnimatedBuilder(
        animation: state,
        // Recompute inside the builder so returning from a mock/drill
        // (state.notifyListeners via save) refreshes the verdict.
        builder: (context, _) {
          // Inside the builder: returning from LicenceScreen after
          // unlocking must ungate the drill without leaving the screen.
          final unlocked = state.unlocked(track);
          final pack = state.packForSubject(_subject.id);
          final attempts = state.attempts
              .where((a) => a.subject == _subject.id)
              .toList();
          final readiness = readinessEstimate(
            attempts.map((a) => a.fraction).toList(),
          );
          final weak = pack == null
              ? const <MapEntry<String, double>>[]
              : verdictWeakTopics(
                  pack,
                  attempts.map((a) => a.byTopic).toList(),
                  state.questionStats,
                  wrongQuestionIds: {
                    for (final e in state.wrongBook.values)
                      if (e.packId == pack.packId && !e.mastered) e.questionId,
                  },
                );
          return page(
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Subject switcher within the current track (GED 4 subjects /
              // Grade 12 combination subjects). Track itself is chosen on
              // Home, so this screen never mutates global track state.
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final subject in state.currentSubjects)
                    ChoiceChip(
                      label: Text(subject.name(state.langMm)),
                      selected: subject.id == _subject.id,
                      onSelected: (_) => setState(() => _subject = subject),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _subject.name(state.langMm),
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      if (readiness == null) ...[
                        Text(
                          s.verdictNoMock,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(s.verdictNoMockDesc),
                      ] else ...[
                        Text(
                          s.verdictBand(readiness.band),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: _bandColors[readiness.band],
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                track == 'ged'
                                    ? '${gedScaledScore(readiness.fraction)} / 200'
                                    : '${g12SubjectMarks(readiness.fraction)} / 100',
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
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
                            const SizedBox(width: 4),
                            Text(
                              readiness.trend > 0.02
                                  ? s.verdictTrendUp
                                  : readiness.trend < -0.02
                                  ? s.verdictTrendDown
                                  : s.verdictTrendFlat,
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      _VerdictBar(
                        fraction: readiness?.fraction ?? 0,
                        passFraction: passFractionForTrack(track),
                        color: readiness == null
                            ? theme.disabledColor
                            : _bandColors[readiness.band],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(track == 'ged' ? '100' : '0'),
                          Flexible(
                            child: Text(
                              '${s.passLine} ${track == 'ged' ? 145 : 40}',
                              style: theme.textTheme.bodySmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              '${attempts.length} ${s.attempts}',
                              style: theme.textTheme.bodySmall,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Honest label: always, every state.
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              s.verdictHonestLabel,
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
              Text(s.verdictWeakTitle, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              if (weak.isEmpty)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.insights_outlined),
                    title: Text(s.verdictNoWeakYet),
                  ),
                ),
              for (final w in weak)
                Card(
                  child: ListTile(
                    key: ValueKey('verdict-weak-${w.key}'),
                    leading: const Icon(
                      Icons.trending_down,
                      color: Colors.red,
                    ),
                    title: Text(w.key),
                    subtitle: Text(
                      [
                        if (pack != null &&
                            chapterForTopic(pack, w.key) != null)
                          state.langMm
                              ? chapterForTopic(pack, w.key)!.titleMm
                              : chapterForTopic(pack, w.key)!.title,
                        s.verdictAccuracy((w.value * 100).round()),
                      ].where((e) => e.isNotEmpty).join(' · '),
                    ),
                    // Band + weak list are free; the drill itself is Pro.
                    trailing: FilledButton.icon(
                      onPressed: pack == null
                          ? null
                          : () => unlocked
                                ? _startTopicDrill(context, pack, w.key)
                                : _goLicence(context),
                      icon: Icon(
                        unlocked
                            ? Icons.fitness_center
                            : Icons.lock_outline,
                        size: 18,
                      ),
                      label: Text(s.verdictDrill),
                    ),
                  ),
                ),
              if (!unlocked) ...[
                const SizedBox(height: 8),
                Text(s.verdictFreeNote, style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.verdictNextStep,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        readiness == null
                            ? s.verdictNextNoMock
                            : s.verdictNext(readiness.band),
                      ),
                      if (readiness == null && pack != null) ...[
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SubjectScreen(
                                state: state,
                                subject: _subject,
                                pack: pack,
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.timer_outlined),
                          label: Text(s.verdictStartMock),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          );
        },
      ),
    );
  }

  void _goLicence(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => LicenceScreen(state: widget.state)),
  );

  void _startTopicDrill(BuildContext context, ContentPack pack, String topic) {
    final state = widget.state;
    final now = DateTime.now();
    final seed = now.year * 10000 + now.month * 100 + now.day;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PracticeScreen(
          state: state,
          pack: pack,
          questions: topicDrillQuestions(
            pack,
            topic,
            state.questionStats,
            seed: seed,
          ),
          title: '${_subject.name(state.langMm)} · ${state.s.weakDrill}',
        ),
      ),
    );
  }
}

/// Fraction bar with a pass-line marker (GED 0.45 / Grade 12 0.40).
class _VerdictBar extends StatelessWidget {
  final double fraction;
  final double passFraction;
  final Color color;
  const _VerdictBar({
    required this.fraction,
    required this.passFraction,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final track = Theme.of(context).colorScheme.surfaceContainerHighest;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return SizedBox(
          height: 12,
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: track,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              FractionallySizedBox(
                widthFactor: fraction.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              Positioned(
                left: (width * passFraction - 1).clamp(0.0, width - 2),
                top: 0,
                bottom: 0,
                width: 2,
                child: Container(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
