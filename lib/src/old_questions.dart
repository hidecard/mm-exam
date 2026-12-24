/// Old Question Style sets (Smith 2026-12-25).
///
/// HONESTY: these are NOT the real past papers. Real Grade 12
/// 2024/2025 papers were found only as copyrighted exam-guide /
/// past-paper uploads (Scribd / Facebook posts), so no actual
/// question text is copied. Each year set is own-written questions
/// from the app's packs, selected deterministically by year and
/// arranged to mirror that year's general paper structure
/// (sections/topics), clearly labelled in the UI.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import 'design.dart';
import 'exam_screen.dart';
import 'models.dart';
import 'store.dart';

/// Year sets offered per subject. `pilot` = new-system pilot style.
const oldQuestionYears = <String>['2025', '2024', '2023', 'pilot'];

const oldQuestionSetSize = 25;

/// General paper-structure sections per subject (format knowledge
/// only — no copied paper content).
List<String> oldQuestionSections(String subjectId) => switch (subjectId) {
  'g12-english' => const [
    'I–II Reading',
    'III Vocabulary',
    'IV–V Grammar',
    'VI Cloze',
    'VII–VIII Writing',
    'IX Essay/Letter',
  ],
  'g12-mathematics' => const [
    'A Short questions',
    'B Algebra & functions',
    'C Calculus',
    'D Vectors, probability & geometry',
  ],
  'g12-myanmar' => const [
    'ဖတ်ရှုနားလည်မှု',
    'သဒ္ဒါနှင့် စကားလုံး',
    'စာပေလေ့လာမှု',
    'စာစီစာကုံး',
  ],
  'g12-physics' => const [
    'A Short questions',
    'B Mechanics & waves',
    'C Electricity & magnetism',
    'D Modern physics',
  ],
  'g12-chemistry' => const [
    'A Short questions',
    'B Physical chemistry',
    'C Inorganic chemistry',
    'D Organic chemistry',
  ],
  'g12-biology' => const [
    'A Short questions',
    'B Cells & genetics',
    'C Plant & animal physiology',
    'D Ecology & evolution',
  ],
  'g12-economics' => const [
    'A Short questions',
    'B Microeconomics',
    'C Macroeconomics',
    'D Myanmar economy',
  ],
  'g12-geography' => const [
    'A Short questions',
    'B Physical geography',
    'C Human geography',
    'D Myanmar geography & maps',
  ],
  'g12-history' => const [
    'A Short questions',
    'B Myanmar history',
    'C Southeast Asia',
    'D World history',
  ],
  'ged-rla' => const ['Reading', 'Argument', 'Grammar', 'Extended response'],
  'ged-math' => const [
    'Number & ratio',
    'Algebra & functions',
    'Geometry',
    'Data & probability',
  ],
  'ged-science' => const ['Life science', 'Physical science', 'Earth & space'],
  'ged-social' => const ['Civics', 'History', 'Economics', 'Geography'],
  _ => const ['Section A', 'Section B', 'Section C'],
};

int _seedFor(String packId, String year) {
  var h = 2166136261;
  for (final c in '$packId|$year'.codeUnits) {
    h = ((h ^ c) * 16777619) & 0x7fffffff;
  }
  return h;
}

/// Deterministic year set: same year+subject always gives the same
/// 25 own-written questions, round-robin across chapters so every
/// paper section/topic area is represented. Different years differ.
List<Question> oldQuestionSet(ContentPack pack, String year) {
  if (pack.questions.isEmpty) return const [];
  final rng = Random(_seedFor(pack.packId, year));
  final byChapter = <String, List<Question>>{};
  for (final q in pack.questions) {
    byChapter.putIfAbsent(q.chapterId, () => []).add(q);
  }
  final queues = byChapter.values.map((qs) => [...qs]..shuffle(rng)).toList()
    ..shuffle(rng);
  final out = <Question>[];
  var progressed = true;
  while (out.length < oldQuestionSetSize && progressed) {
    progressed = false;
    for (final queue in queues) {
      if (queue.isEmpty) continue;
      out.add(queue.removeLast());
      progressed = true;
      if (out.length >= oldQuestionSetSize) break;
    }
  }
  return out;
}

MockSet oldQuestionMock(
  SubjectInfo subject,
  ContentPack pack,
  String year,
  bool mm,
) {
  final label = year == 'pilot' ? 'Pilot' : year;
  return MockSet(
    '${pack.packId}-old-$year',
    mm ? 'မေးခွန်းဟောင်း $label' : 'Old Questions $label',
    60,
    oldQuestionSet(pack, year).map((q) => q.id).toList(),
  );
}

/// Designed year-picker sheet with the honest not-real-papers label.
Future<void> showOldQuestionSheet(
  BuildContext context, {
  required AppState state,
  required SubjectInfo subject,
  required ContentPack pack,
  required bool unlocked,
  required VoidCallback onLocked,
}) {
  final s = state.s;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) {
      final scheme = Theme.of(sheetContext).colorScheme;
      final sections = oldQuestionSections(subject.id).join(' · ');
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(Radii.hero),
              border: Border.all(color: scheme.outline, width: 1.5),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: scheme.outline,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    s.oldQuestions,
                    style: Theme.of(sheetContext).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(Radii.card),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline_rounded, size: 20),
                        const SizedBox(width: 10),
                        Expanded(child: Text(s.oldQuestionsHonestNote)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${s.oldQuestionsStructure}: $sections',
                    style: Theme.of(sheetContext).textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                  for (var i = 0; i < oldQuestionYears.length; i++)
                    Builder(
                      builder: (_) {
                        final year = oldQuestionYears[i];
                        final free = i == 0 || unlocked;
                        final label = year == 'pilot' ? 'Pilot' : year;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            Navigator.pop(sheetContext);
                            if (!free) {
                              onLocked();
                              return;
                            }
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MockExamScreen(
                                  state: state,
                                  pack: pack,
                                  mock: oldQuestionMock(
                                    subject,
                                    pack,
                                    year,
                                    state.langMm,
                                  ),
                                ),
                              ),
                            );
                          },
                          child: Container(
                            margin: const EdgeInsets.only(
                              bottom: Space.listGap,
                            ),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: scheme.surface,
                              borderRadius: BorderRadius.circular(Radii.card),
                              border: Border.all(
                                color: scheme.outline,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                Medallion(
                                  icon: free
                                      ? Icons.history_edu_rounded
                                      : Icons.lock_rounded,
                                  color: subjectColor(subject.id),
                                  size: 52,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${s.oldQuestions} $label',
                                        style: Theme.of(
                                          sheetContext,
                                        ).textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '$oldQuestionSetSize ${s.questions} · 60 ${s.minutes}'
                                        '${free ? '' : ' · ${s.locked}'}',
                                        style: Theme.of(sheetContext)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  Text(
                    s.oldQuestionsSourceNote,
                    style: Theme.of(sheetContext).textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
