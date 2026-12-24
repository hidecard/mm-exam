import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/src/logic.dart';
import 'package:mm_exam/src/models.dart';
import 'package:mm_exam/src/pro.dart';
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
  packId: 'ged-math-pack',
  track: 'ged',
  subject: 'ged-math',
  subjectMm: 'GED သင်္ချာ',
  version: 1,
  chapters: const [
    Chapter('c1', 'Algebra', 'အက္ခရာ'),
    Chapter('c2', 'Geometry', 'ဂျီဩမေတြီ'),
  ],
  questions: [
    for (var i = 0; i < 10; i++) _q('a$i', 'c1', 'Algebra'),
    for (var i = 0; i < 10; i++) _q('g$i', 'c2', 'Geometry'),
  ],
  mocks: const [],
);

void main() {
  group('weak-topic drill', () {
    test('weakest topic questions come first', () {
      final pack = _pack();
      final stats = <String, QuestionStat>{
        // Algebra: always wrong. Geometry: always right.
        for (var i = 0; i < 10; i++) 'ged-math-pack/a$i': QuestionStat(2, 0),
        for (var i = 0; i < 10; i++) 'ged-math-pack/g$i': QuestionStat(2, 2),
      };
      expect(weakestTopics(pack, stats).first.key, 'Algebra');
      final drill = weakTopicDrill(pack, stats, count: 10, seed: 42);
      expect(drill.length, 10);
      expect(drill.every((q) => q.topic == 'Algebra'), isTrue);
    });

    test('no history still returns a full drill, deterministic by seed', () {
      final pack = _pack();
      final a = weakTopicDrill(pack, const {}, count: 15, seed: 7);
      final b = weakTopicDrill(pack, const {}, count: 15, seed: 7);
      expect(a.length, 15);
      expect(a.map((q) => q.id).toList(), b.map((q) => q.id).toList());
    });
  });

  group('custom mock builder', () {
    test('chapter filter and count respected', () {
      final pack = _pack();
      final picked = customMockQuestions(
        pack,
        chapterIds: {'c2'},
        count: 5,
        seed: 1,
      );
      expect(picked.length, 5);
      expect(picked.every((q) => q.chapterId == 'c2'), isTrue);
      expect(customMockQuestions(pack, count: 100, seed: 1).length, 20);
      expect(customMockQuestions(pack, chapterIds: {'nope'}), isEmpty);
    });
  });

  group('readiness estimate', () {
    test('null without attempts, recent weighs more, trend signed', () {
      expect(readinessEstimate(const []), isNull);
      final improving = readinessEstimate([0.2, 0.4, 0.8])!;
      expect(improving.fraction, greaterThan(0.5));
      expect(improving.trend, greaterThan(0));
      final declining = readinessEstimate([0.9, 0.5, 0.3])!;
      expect(declining.trend, lessThan(0));
      expect(readinessEstimate([0.9])!.band, 3);
      expect(readinessEstimate([0.1])!.band, 0);
    });
  });

  group('bookmark review + report', () {
    test('bookmarks grouped by pack, track filtered', () {
      final pack = _pack();
      final grouped = bookmarkedQuestions(
        [pack],
        {'ged-math-pack/a1', 'ged-math-pack/g2', 'other/x'},
        'ged',
      );
      expect(grouped[pack]!.map((q) => q.id).toSet(), {'a1', 'g2'});
      expect(
        bookmarkedQuestions([pack], {'ged-math-pack/a1'}, 'grade12'),
        isEmpty,
      );
    });

    test('report contains streak, subjects and honest estimate note', () {
      final text = progressReportText(
        mm: true,
        trackLabel: 'GED',
        streakDays: 5,
        totalAttempts: 3,
        wrongDue: 2,
        wrongTotal: 9,
        subjectLines: const ['GED သင်္ချာ: 160/200'],
        date: DateTime(2026, 12, 24),
      );
      expect(text, contains('2026-12-24'));
      expect(text, contains('160/200'));
      expect(text, contains('အာမခံချက် မဟုတ်ပါ'));
    });
  });

  group('lesson links', () {
    test('subject course slugs verified, root fallback kept', () {
      expect(subjectLessonUrl('ged-math'), 'https://www.atuthin.com/ged-math/');
      expect(
        subjectLessonUrl('g12-mathematics'),
        'https://www.atuthin.com/g12-math/',
      );
      expect(
        subjectLessonUrl('g12-optional-myanmar'),
        'https://www.atuthin.com/',
      );
    });

    test('root placeholder upgraded, real deep link wins', () {
      final pack = _pack();
      final placeholder = Question(
        id: 'x',
        chapterId: 'c1',
        topic: 'Algebra',
        type: 'mcq_single',
        prompt: 'p',
        lessonUrl: 'https://www.atuthin.com/',
      );
      expect(
        effectiveLessonUrl(pack, placeholder),
        'https://www.atuthin.com/ged-math/',
      );
      final deep = Question(
        id: 'y',
        chapterId: 'c1',
        topic: 'Algebra',
        type: 'mcq_single',
        prompt: 'p',
        lessonUrl: 'https://www.atuthin.com/ged-math/1/',
      );
      expect(
        effectiveLessonUrl(pack, deep),
        'https://www.atuthin.com/ged-math/1/',
      );
    });
  });

  group('store stats + gating', () {
    test('practice answers feed question stats and survive persistence', () {
      final pack = _pack();
      final state = AppState.test(testPacks: [pack]);
      state.recordPracticeAnswer(pack, pack.questions.first, 1); // wrong
      state.recordPracticeAnswer(pack, pack.questions.first, 0); // right
      final stat = state.questionStats['ged-math-pack/a0']!;
      expect(stat.seen, 2);
      expect(stat.accuracy, 0.5);

      final restored = AppState.test(testPacks: [pack]);
      expect(restored.decodeStateJson(state.encodeStateJson()), isTrue);
      expect(restored.questionStats['ged-math-pack/a0']!.seen, 2);
    });

    test('invalid licence key keeps free core and data', () {
      final state = AppState.test(testPacks: [_pack()]);
      state.bookmarks.add('ged-math-pack/a1');
      expect(state.applyLicenceKey('MMEXAM-ALL-FAKEFAKE-AAAA').ok, isFalse);
      expect(state.licence, LicenceScope.none);
      expect(state.unlocked('ged'), isFalse);
      expect(state.bookmarks, contains('ged-math-pack/a1'));
    });
  });
}
