// Regression: Smith phone 2026-12-24 — Lessons tab showed "coming soon".
// Smith 2026-12-25: 100+ lessons per subject, first 50 free, rest Pro.
// Loads REAL bundled assets through AppState.load() (phone path).
import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/src/lessons.dart';
import 'package:mm_exam/src/models.dart';
import 'package:mm_exam/src/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const subjects = <String>[
    'ged-math',
    'ged-rla',
    'ged-science',
    'ged-social',
    'g12-myanmar',
    'g12-english',
    'g12-mathematics',
    'g12-physics',
    'g12-chemistry',
    'g12-biology',
    'g12-economics',
    'g12-geography',
    'g12-history',
  ];
  test('real assets: 13 subjects, >=100 lessons each, 50 free each', () async {
    final state = AppState();
    await state.load();
    expect(state.loadError, isNull);
    expect(freeLessonLimit, 50);
    var total = 0;
    for (final subjectId in subjects) {
      final lp = state.lessonPackForSubject(subjectId);
      expect(lp, isNotNull, reason: '$subjectId must have a lesson pack');
      expect(
        lp!.lessons.length,
        greaterThanOrEqualTo(100),
        reason: '$subjectId must have 100+ lessons',
      );
      total += lp.lessons.length;
      var freeCount = 0;
      for (var i = 0; i < lp.lessons.length; i++) {
        final lesson = lp.lessons[i];
        expect(lesson.titleFor(true), isNotEmpty, reason: lesson.id);
        expect(lesson.sections, isNotEmpty, reason: lesson.id);
        final unlocked = lessonUnlocked(
          lesson: lesson,
          index: i,
          trackUnlocked: false,
        );
        expect(
          unlocked,
          i < freeLessonLimit || lesson.free,
          reason: '$subjectId lesson $i gating',
        );
        if (unlocked) freeCount++;
      }
      expect(
        freeCount,
        greaterThanOrEqualTo(50),
        reason: '$subjectId first 50 free',
      );
      if (lp.lessons.length > 50 && !lp.lessons[50].free) {
        expect(
          lessonUnlocked(
            lesson: lp.lessons[50],
            index: 50,
            trackUnlocked: false,
          ),
          isFalse,
          reason: '$subjectId lesson 51 needs Pro',
        );
      }
      final url = subjectLessonUrl(subjectId);
      expect(url, startsWith('https://www.atuthin.com/'), reason: subjectId);
      expect(url, isNot('https://www.atuthin.com/'), reason: subjectId);
    }
    expect(total, greaterThanOrEqualTo(1300));
    expect(state.lessonPacks.length, 13);
  });
}
