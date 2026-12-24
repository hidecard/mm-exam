// Regression: Smith phone 2026-12-24 — Lessons tab showed "coming soon"
// for every subject despite 136 lessons in assets/lessons/.
// Loads the REAL bundled assets through AppState.load() (same path as
// the phone) and asserts every GED + Grade 12 subject resolves.
import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/src/lessons.dart';
import 'package:mm_exam/src/models.dart';
import 'package:mm_exam/src/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const expected = <String, int>{
    // GED (4)
    'ged-math': 12,
    'ged-rla': 8,
    'ged-science': 8,
    'ged-social': 8,
    // Grade 12 (9)
    'g12-myanmar': 16,
    'g12-english': 12,
    'g12-mathematics': 12,
    'g12-physics': 10,
    'g12-chemistry': 12,
    'g12-biology': 10,
    'g12-economics': 10,
    'g12-geography': 10,
    'g12-history': 8,
  };

  test('real assets: all 13 subjects have lessons, 136 total', () async {
    final state = AppState();
    await state.load();
    expect(state.loadError, isNull);
    var total = 0;
    for (final entry in expected.entries) {
      final lp = state.lessonPackForSubject(entry.key);
      expect(lp, isNotNull, reason: '${entry.key} must have a lesson pack');
      expect(lp!.lessons.length, entry.value, reason: entry.key);
      total += lp.lessons.length;
      for (var i = 0; i < lp.lessons.length; i++) {
        final lesson = lp.lessons[i];
        expect(lesson.titleFor(true), isNotEmpty, reason: lesson.id);
        expect(lesson.sections, isNotEmpty, reason: lesson.id);
        expect(
          lessonUnlocked(lesson: lesson, index: i, trackUnlocked: false),
          i < freeLessonLimit || lesson.free,
          reason: '${entry.key} lesson $i gating',
        );
      }
      // AtuThin deep link per subject (not just root).
      final url = subjectLessonUrl(entry.key);
      expect(url, startsWith('https://www.atuthin.com/'), reason: entry.key);
      expect(url, isNot('https://www.atuthin.com/'), reason: entry.key);
    }
    expect(total, 136);
    expect(state.lessonPacks.length, 13);
  });
}
