import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/src/logic.dart';
import 'package:mm_exam/src/models.dart';

Question q(
  String type, {
  dynamic answer,
  List<String> options = const [],
  List<String> variants = const [],
  double? tolerance,
  List<List<String>> pairs = const [],
  List<String> rubric = const [],
}) => Question(
  id: 't',
  chapterId: 'c',
  topic: 'Topic',
  type: type,
  prompt: 'p',
  answer: answer,
  options: options,
  acceptedVariants: variants,
  tolerance: tolerance,
  pairs: pairs,
  rubric: rubric,
);

void main() {
  group('scoring', () {
    test('GED scale 100-200, pass 145', () {
      expect(gedScaledScore(0), 100);
      expect(gedScaledScore(1), 200);
      expect(gedScaledScore(0.45), 145);
      expect(gedPassEstimate(0.45), isTrue);
      expect(gedPassEstimate(0.44), isFalse);
      expect(gedScaledScore(2), 200); // clamped
    });
    test('Grade 12 marks /100', () {
      expect(g12SubjectMarks(0), 0);
      expect(g12SubjectMarks(0.4), 40);
      expect(g12SubjectMarks(1), 100);
    });
    test('scoreQuestions weights marks and topics', () {
      final qs = [
        q('mcq_single', answer: 1, options: ['a', 'b']),
        const Question(
          id: 'w',
          chapterId: 'c',
          topic: 'Other',
          type: 'written',
          prompt: 'p',
          marks: 5,
          rubric: ['a', 'b'],
        ),
      ];
      final r = scoreQuestions(qs, {
        't': 1,
        'w': {
          'text': 'x',
          'rubricChecked': [true, false],
        },
      });
      expect(r.earned, 1 + 2.5);
      expect(r.total, 6);
      expect(weakTopics(r).first.key, 'Other');
    });
  });

  group('answer matching', () {
    test('fill blank variants and normalization', () {
      final question = q('fill_blank', answer: '3x^2', variants: ['3x²']);
      expect(checkAnswer(question, ' 3X² '), 1);
      expect(checkAnswer(question, '3x^2'), 1);
      expect(checkAnswer(question, 'x^2'), 0);
      expect(checkAnswer(question, ''), 0);
    });
    test('numeric tolerance', () {
      final question = q('numeric', answer: 0.6, tolerance: 0.01);
      expect(checkAnswer(question, 0.605), 1);
      expect(checkAnswer(question, '0.6'), 1);
      expect(checkAnswer(question, 0.65), 0);
      expect(checkAnswer(question, 'abc'), 0);
    });
    test('mcq multi partial credit with penalty', () {
      final question = q(
        'mcq_multi',
        answer: [1, 2],
        options: ['a', 'b', 'c', 'd'],
      );
      expect(checkAnswer(question, [1, 2]), 1);
      expect(checkAnswer(question, [1]), 0.5);
      expect(checkAnswer(question, [1, 3]), 0);
    });
    test('matching and ordering partial', () {
      final m = q(
        'matching',
        pairs: [
          ['a', '1'],
          ['b', '2'],
        ],
      );
      expect(checkAnswer(m, {'a': '1', 'b': '1'}), 0.5);
      final o = q('ordering', answer: [0, 1, 2], options: ['a', 'b', 'c']);
      expect(checkAnswer(o, [0, 2, 1]), closeTo(1 / 3, 0.001));
    });
    test('written is rubric self-mark only', () {
      final w = q('written', rubric: ['a', 'b', 'c', 'd']);
      expect(
        checkAnswer(w, {
          'text': 'long answer',
          'rubricChecked': [true, true, false, false],
        }),
        0.5,
      );
      expect(checkAnswer(w, {'text': 'long answer'}), 0);
    });
    test('true false bool answer', () {
      final question = q(
        'true_false',
        answer: true,
        options: ['True', 'False'],
      );
      expect(checkAnswer(question, 0), 1);
      expect(checkAnswer(question, 1), 0);
    });
  });

  group('spaced repetition 1/3/7/14', () {
    test('wrong enters due tomorrow, correct advances, then mastered', () {
      final now = DateTime(2026, 12, 23);
      var e = srsOnWrong('p', 'q1', now);
      expect(e.stage, 0);
      expect(e.due, DateTime(2026, 12, 24));
      expect(e.dueOn(DateTime(2026, 12, 24)), isTrue);
      e = srsOnCorrect(e, DateTime(2026, 12, 24));
      expect(e.due, DateTime(2026, 12, 27)); // +3
      e = srsOnCorrect(e, DateTime(2026, 12, 27));
      expect(e.due, DateTime(2027, 1, 3)); // +7
      e = srsOnCorrect(e, DateTime(2027, 1, 3));
      expect(e.due, DateTime(2027, 1, 17)); // +14
      e = srsOnCorrect(e, DateTime(2027, 1, 17));
      expect(e.mastered, isTrue);
    });
    test('wrong again resets stage and counts', () {
      final now = DateTime(2026, 12, 23);
      var e = srsOnWrong('p', 'q1', now);
      e = srsOnCorrect(e, now);
      e = srsOnWrong('p', 'q1', now, existing: e);
      expect(e.stage, 0);
      expect(e.wrongCount, 2);
    });
  });

  group('licence scope gating', () {
    test('scope unlocks only its track, ALL unlocks both', () {
      expect(scopeUnlocks(LicenceScope.ged, 'ged'), isTrue);
      expect(scopeUnlocks(LicenceScope.ged, 'grade12'), isFalse);
      expect(scopeUnlocks(LicenceScope.grade12, 'grade12'), isTrue);
      expect(scopeUnlocks(LicenceScope.grade12, 'ged'), isFalse);
      expect(scopeUnlocks(LicenceScope.all, 'ged'), isTrue);
      expect(scopeUnlocks(LicenceScope.all, 'grade12'), isTrue);
      expect(scopeUnlocks(LicenceScope.none, 'ged'), isFalse);
    });
  });

  group('calculator', () {
    test('arithmetic, parentheses, sqrt, percent', () {
      expect(evaluateExpression('2+3*4'), 14);
      expect(evaluateExpression('(2+3)*4'), 20);
      expect(evaluateExpression('sqrt(144)'), 12);
      expect(evaluateExpression('50%'), 0.5);
      expect(evaluateExpression('2^10'), 1024);
      expect(evaluateExpression('-3+5'), 2);
      expect(evaluateExpression('1/0'), isNull);
      expect(evaluateExpression('2+'), isNull);
    });
  });

  group('streak', () {
    test('counts consecutive days, alive through today', () {
      final days = {'2026-12-21', '2026-12-22'};
      expect(currentStreak(days, DateTime(2026, 12, 23)), 2);
      expect(currentStreak({...days, '2026-12-23'}, DateTime(2026, 12, 23)), 3);
      expect(currentStreak(days, DateTime(2026, 12, 25)), 0);
    });
  });

  group('content pack parsing', () {
    test('passage_set expands with shared passage', () {
      final pack = ContentPack.fromJson({
        'packId': 'p',
        'track': 'ged',
        'subject': 'ged-rla',
        'subjectMm': 'RLA',
        'version': 1,
        'chapters': [
          {'id': 'c', 'title': 'C', 'titleMm': 'C'},
        ],
        'questions': [
          {
            'id': 'set1',
            'chapterId': 'c',
            'topic': 'Reading',
            'type': 'passage_set',
            'passage': 'Text.',
            'subQuestions': [
              {
                'id': 's1',
                'type': 'mcq_single',
                'prompt': 'Q1',
                'options': ['a', 'b'],
                'answer': 0,
                'explanationMm': 'x',
              },
              {
                'id': 's2',
                'type': 'mcq_single',
                'prompt': 'Q2',
                'options': ['a', 'b'],
                'answer': 1,
                'explanationMm': 'y',
              },
            ],
          },
        ],
        'mocks': [
          {
            'id': 'm',
            'title': 'M',
            'durationMinutes': 10,
            'questionIds': ['s1', 's2'],
          },
        ],
      });
      expect(pack.questions.length, 2);
      expect(pack.questions.first.passage, 'Text.');
      expect(pack.mocks.single.questionIds, ['s1', 's2']);
    });
  });
}
