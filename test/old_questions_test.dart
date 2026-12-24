import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/src/exam_screen.dart';
import 'package:mm_exam/src/models.dart';
import 'package:mm_exam/src/old_questions.dart';
import 'package:mm_exam/src/screens.dart';
import 'package:mm_exam/src/store.dart';

ContentPack _pack() => ContentPack(
  packId: 'grade12-english',
  track: 'grade12',
  subject: 'g12-english',
  subjectMm: 'အင်္ဂလိပ်စာ',
  version: 1,
  chapters: const [
    Chapter('reading', 'Reading', 'ဖတ်ရှုမှု'),
    Chapter('grammar', 'Grammar', 'သဒ္ဒါ'),
    Chapter('writing', 'Writing', 'ရေးသားမှု'),
  ],
  questions: [
    for (var i = 0; i < 90; i++)
      Question(
        id: 'q$i',
        chapterId: ['reading', 'grammar', 'writing'][i % 3],
        topic: 'topic $i',
        type: 'mcq_single',
        prompt: 'Own-written question $i',
        options: const ['a', 'b', 'c', 'd'],
        answer: 0,
        explanationMm: 'x',
      ),
  ],
  mocks: const [],
);

void main() {
  test('year sets: 25 deterministic, years differ, chapters covered', () {
    final pack = _pack();
    final a = oldQuestionSet(pack, '2025').map((q) => q.id).toList();
    final b = oldQuestionSet(pack, '2025').map((q) => q.id).toList();
    final c = oldQuestionSet(pack, '2024').map((q) => q.id).toList();
    expect(a.length, 25);
    expect(a, b);
    expect(a, isNot(c));
    expect(a.toSet().length, 25);
    final chapters = oldQuestionSet(pack, '2023')
        .map((q) => q.chapterId)
        .toSet();
    expect(chapters, {'reading', 'grammar', 'writing'});
    expect(oldQuestionSections('g12-english').first, contains('Reading'));
  });

  testWidgets('subject old-questions entry: honest label, tap year opens set',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final pack = _pack();
    final state = AppState.test(testPacks: [pack]);
    final subject = g12Subjects['g12-english']!;
    await tester.pumpWidget(
      MaterialApp(
        home: SubjectScreen(state: state, subject: subject, pack: pack),
      ),
    );
    await tester.pump();
    // Honest label visible on the entry card.
    expect(find.textContaining('အစစ် မေးခွန်းဟောင်း မဟုတ်ပါ'), findsWidgets);
    await tester.ensureVisible(find.byIcon(Icons.history_edu_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.history_edu_rounded));
    await tester.pumpAndSettle();
    // Sheet: honest note + source note + year options.
    expect(find.textContaining('2025'), findsWidgets);
    await tester.scrollUntilVisible(find.textContaining('Scribd'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.textContaining('Scribd'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('မေးခွန်းဟောင်း ပုံစံ 2025'), -200, scrollable: find.byType(Scrollable).last);
    expect(find.textContaining('2025'), findsWidgets);
    await tester.tap(find.textContaining('မေးခွန်းဟောင်း ပုံစံ 2025'));
    await tester.pumpAndSettle();
    expect(find.byType(MockExamScreen), findsOneWidget);
  });
}
