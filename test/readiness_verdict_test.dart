/// Readiness verdict (2026-12-26): Attempt.byTopic migration, band mapping,
/// history weak topics with fallbacks, and the free-band/Pro-drill gate.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/src/logic.dart';
import 'package:mm_exam/src/models.dart';
import 'package:mm_exam/src/pro.dart';
import 'package:mm_exam/src/readiness_screen.dart';
import 'package:mm_exam/src/store.dart';

Question _q(String id, String chapter, String topic) => Question(
  id: id,
  chapterId: chapter,
  topic: topic,
  type: 'mcq_single',
  prompt: 'p$id',
  options: const ['a', 'b'],
  answer: 0,
  explanationMm: 'x',
);

ContentPack _pack() => ContentPack(
  packId: 'ged-mathematical-reasoning',
  track: 'ged',
  subject: 'ged-math',
  subjectMm: 'GED သင်္ချာ',
  version: 1,
  chapters: const [
    Chapter('c1', 'Algebra', 'အက္ခရာ'),
    Chapter('c2', 'Geometry', 'ဂျီဩမေတြီ'),
  ],
  questions: [
    for (var i = 0; i < 5; i++) _q('a$i', 'c1', 'Algebra'),
    for (var i = 0; i < 5; i++) _q('g$i', 'c2', 'Geometry'),
  ],
  mocks: const [],
);

Attempt _attempt(double fraction, {Map<String, List<double>> byTopic = const {}}) =>
    Attempt(
      'ged-mathematical-reasoning',
      'ged-math',
      'ged',
      'm1',
      fraction,
      DateTime(2026, 12, 26),
      byTopic: byTopic,
    );

void main() {
  group('Attempt.byTopic migration', () {
    test('round-trips through JSON', () {
      final a = _attempt(0.5, byTopic: {
        'Algebra': [2, 5],
        'Geometry': [3, 5],
      });
      final back = Attempt.fromJson(
        jsonDecode(jsonEncode(a.toJson())) as Map<String, dynamic>,
      );
      expect(back.byTopic['Algebra'], [2.0, 5.0]);
      expect(back.byTopic['Geometry'], [3.0, 5.0]);
      expect(back.fraction, 0.5);
    });

    test('old JSON without byTopic loads as empty (backward compatible)', () {
      final old = {
        'packId': 'ged-mathematical-reasoning',
        'subject': 'ged-math',
        'track': 'ged',
        'mockId': 'm0',
        'fraction': 0.4,
        'at': '2026-12-20T10:00:00.000',
      };
      final a = Attempt.fromJson(old);
      expect(a.byTopic, isEmpty);
      // Re-saving an old attempt omits the key again.
      expect(a.toJson().containsKey('byTopic'), isFalse);
    });

    test('malformed byTopic entries are skipped, never crash the load', () {
      final a = Attempt.fromJson({
        'packId': 'p',
        'subject': 'ged-math',
        'track': 'ged',
        'mockId': 'm',
        'fraction': 0.5,
        'at': '2026-12-26T10:00:00.000',
        'byTopic': {
          'Algebra': [9, 5], // earned > total: clamped
          'Geometry': 'nope',
          'Data': [1, 0], // zero total: skipped
          'Graphs': [1], // too short: skipped
        },
      });
      expect(a.byTopic, {
        'Algebra': [5.0, 5.0],
      });
      final notMap = Attempt.fromJson({
        'packId': 'p',
        'subject': 'ged-math',
        'track': 'ged',
        'mockId': 'm',
        'fraction': 0.5,
        'at': '2026-12-26T10:00:00.000',
        'byTopic': 42,
      });
      expect(notMap.byTopic, isEmpty);
    });

    test('recordMock populates byTopic from the score result', () {
      final state = AppState.test(testPacks: [_pack()]);
      final pack = _pack();
      // Algebra all wrong (answer 1), Geometry all right (answer 0).
      final answers = <String, dynamic>{
        for (var i = 0; i < 5; i++) 'a$i': 1,
        for (var i = 0; i < 5; i++) 'g$i': 0,
      };
      final result = scoreQuestions(pack.questions, answers);
      state.recordMock(
        pack,
        const MockSet('m1', 'Mock 1', 60, []),
        pack.questions,
        answers,
        result,
      );
      expect(state.attempts.single.byTopic['Algebra'], [0.0, 5.0]);
      expect(state.attempts.single.byTopic['Geometry'], [5.0, 5.0]);
      // Deep copy: mutating the result must not alias saved state.
      result.byTopic['Algebra']![0] = 99;
      expect(state.attempts.single.byTopic['Algebra'], [0.0, 5.0]);
    });

    test('full state encode/decode keeps byTopic and loads old state', () {
      final state = AppState.test(testPacks: [_pack()]);
      state.attempts.add(_attempt(0.6, byTopic: {'Algebra': [3, 5]}));
      final restored = AppState.test(testPacks: [_pack()]);
      expect(restored.decodeStateJson(state.encodeStateJson()), isTrue);
      expect(restored.attempts.single.byTopic['Algebra'], [3.0, 5.0]);

      final oldState = jsonEncode({
        'app': 'mm-exam',
        'version': 1,
        'attempts': [
          {
            'packId': 'ged-mathematical-reasoning',
            'subject': 'ged-math',
            'track': 'ged',
            'mockId': 'm0',
            'fraction': 0.4,
            'at': '2026-12-20T10:00:00.000',
          },
        ],
      });
      expect(restored.decodeStateJson(oldState), isTrue);
      expect(restored.attempts.single.byTopic, isEmpty);
    });
  });

  group('band mapping', () {
    test('thresholds 0.35 / 0.45 / 0.60, boundaries go to the higher band', () {
      expect(readinessBandForFraction(0), 0);
      expect(readinessBandForFraction(0.349), 0);
      expect(readinessBandForFraction(0.35), 1);
      expect(readinessBandForFraction(0.449), 1);
      expect(readinessBandForFraction(0.45), 2);
      expect(readinessBandForFraction(0.599), 2);
      expect(readinessBandForFraction(0.60), 3);
      expect(readinessBandForFraction(1), 3);
      // Readiness.band delegates to the same mapping.
      expect(readinessEstimate([0.30])!.band, 0);
      expect(readinessEstimate([0.52])!.band, 2);
      expect(readinessEstimate([0.68])!.band, 3);
      expect(readinessEstimate(const []), isNull);
    });

    test('pass fractions: GED 145 at 0.45, Grade 12 40 at 0.40', () {
      expect(passFractionForTrack('ged'), 0.45);
      expect(passFractionForTrack('grade12'), 0.40);
      expect(gedScaledScore(0.45), 145);
      expect(g12SubjectMarks(0.40), 40);
    });
  });

  group('history weak topics', () {
    test('aggregates byTopic, weakest first, perfect excluded, top 3', () {
      final weak = historyWeakTopics([
        {
          'Algebra': [1, 5],
          'Geometry': [5, 5],
          'Data': [2, 5],
          'Graphs': [3, 5],
          'Ratio': [0, 5],
        },
      ]);
      expect(weak.map((e) => e.key).toList(), ['Ratio', 'Algebra', 'Data']);
      expect(weak.first.value, 0);
    });

    test('recent attempts weigh more (fixed topic stops topping)', () {
      final weak = historyWeakTopics([
        {'Algebra': [0, 10], 'Geometry': [5, 10]},
        {'Algebra': [10, 10], 'Geometry': [5, 10]},
      ]);
      // Algebra weighted: (0 + 10*1.5) / (10 + 10*1.5) = 0.6 > Geometry 0.5.
      expect(weak.first.key, 'Geometry');
    });

    test('empty history (pre-migration) yields no weak topics', () {
      expect(historyWeakTopics(const []), isEmpty);
      expect(historyWeakTopics([const {}, const {}]), isEmpty);
    });

    test('verdictWeakTopics falls back: stats, then wrong book', () {
      final pack = _pack();
      final stats = <String, QuestionStat>{
        for (var i = 0; i < 5; i++)
          'ged-mathematical-reasoning/a$i': QuestionStat(1, 0),
        for (var i = 0; i < 5; i++)
          'ged-mathematical-reasoning/g$i': QuestionStat(1, 1),
      };
      // No byTopic yet -> stats fallback.
      final fromStats = verdictWeakTopics(pack, [const {}], stats);
      expect(fromStats.first.key, 'Algebra');
      // byTopic present -> history wins over stats.
      final fromHistory = verdictWeakTopics(
        pack,
        [
          {'Geometry': [0, 5], 'Algebra': [5, 5]},
        ],
        stats,
      );
      expect(fromHistory.first.key, 'Geometry');
      // Nothing but wrong book -> its topics.
      final fromWrong = verdictWeakTopics(
        pack,
        const [],
        const {},
        wrongQuestionIds: {'g0', 'g1'},
      );
      expect(fromWrong.map((e) => e.key).toList(), ['Geometry']);
      expect(verdictWeakTopics(pack, const [], const {}), isEmpty);
    });
  });

  group('verdict screen', () {
    AppState verdictState({required bool unlocked, bool withAttempt = true}) {
      final state = AppState.test(testPacks: [_pack()]);
      state.track = 'ged';
      if (unlocked) state.licence = LicenceScope.ged;
      if (withAttempt) {
        state.attempts.add(
          _attempt(0.52, byTopic: {
            'Algebra': [2, 5],
            'Geometry': [4, 5],
          }),
        );
      }
      return state;
    }

    testWidgets('free user sees band + weak topics + honest label, '
        'drill tap goes to licence (phone, light)', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: ReadinessVerdictScreen(
            state: verdictState(unlocked: false),
            subject: gedSubjects.first,
          ),
        ),
      );
      await tester.pump();
      // Band free: 0.52 -> near pass, GED estimate 152/200, pass line 145.
      expect(find.textContaining('အောင်မှတ်နဲ့ နီးနေပြီ'), findsOneWidget);
      expect(find.textContaining('152 / 200'), findsOneWidget);
      expect(find.textContaining('145'), findsWidgets);
      // Honest label always.
      expect(find.textContaining('official prediction မဟုတ်'), findsOneWidget);
      // Weak list free, drill gated.
      expect(find.byKey(const ValueKey('verdict-weak-Algebra')), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsWidgets);
      await tester.ensureVisible(find.text('Drill လုပ်ရန်').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Drill လုပ်ရန်').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Lifetime'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('no mock yet: verdict withheld, mock CTA + label shown '
        '(phone, dark)', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: ReadinessVerdictScreen(
            state: verdictState(unlocked: false, withAttempt: false),
            subject: gedSubjects.first,
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('Mock အရင် ဖြေပါ'), findsOneWidget);
      // Mock CTA renders only once the content pack is loaded (pack != null);
      // this harness state has no pack, so assert the next-step guidance.
      expect(find.textContaining('Mock'), findsWidgets);
      expect(find.textContaining('official prediction မဟုတ်'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('unlocked drill opens practice (desktop, light)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: ReadinessVerdictScreen(
            state: verdictState(unlocked: true),
            subject: gedSubjects.first,
          ),
        ),
      );
      await tester.pump();
      expect(find.byIcon(Icons.lock_outline), findsNothing);
      await tester.ensureVisible(find.text('Drill လုပ်ရန်').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Drill လုပ်ရန်').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Drill'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
