import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/src/exam_screen.dart';
import 'package:mm_exam/src/logic.dart';
import 'package:mm_exam/src/models.dart';
import 'package:mm_exam/src/pro.dart';
import 'package:mm_exam/src/store.dart';

ContentPack _pack() => ContentPack(
  packId: 'ged-social-studies',
  track: 'ged',
  subject: 'ged-social',
  subjectMm: 'GED လူမှုရေးဘာသာ',
  version: 1,
  chapters: const [
    Chapter('civics', 'Civics', 'နိုင်ငံသားပညာ'),
    Chapter('history', 'History', 'သမိုင်း'),
  ],
  questions: [
    Question(
      id: 'q0',
      chapterId: 'civics',
      topic: 'local government speech',
      type: 'mcq_single',
      prompt: 'What democratic principle does the speaker emphasize?',
      options: const ['a', 'b'],
      answer: 0,
      explanationMm: 'x',
    ),
    for (var i = 1; i < 8; i++)
      Question(
        id: 'q$i',
        chapterId: 'civics',
        topic: 'civics topic $i',
        type: 'mcq_single',
        prompt: 'Civics question $i',
        options: const ['a', 'b'],
        answer: 0,
        explanationMm: 'x',
      ),
    for (var i = 8; i < 12; i++)
      Question(
        id: 'q$i',
        chapterId: 'history',
        topic: 'history topic $i',
        type: 'mcq_single',
        prompt: 'History question $i',
        options: const ['a', 'b'],
        answer: 0,
        explanationMm: 'x',
      ),
  ],
  mocks: const [],
);

void main() {
  test('topicDrillQuestions: exact topic first, then same chapter', () {
    final drill = topicDrillQuestions(_pack(), 'local government speech', {});
    expect(drill.first.topic, 'local government speech');
    // All civics-chapter questions come before history ones.
    final firstHistory = drill.indexWhere((q) => q.chapterId == 'history');
    expect(
      drill.take(firstHistory).every((q) => q.chapterId == 'civics'),
      isTrue,
    );
    expect(drill.length, 12);
    expect(chapterForTopic(_pack(), 'local government speech')?.titleMm,
        'နိုင်ငံသားပညာ');
  });

  testWidgets('tap weak-topic card on results opens topic drill',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final pack = _pack();
    final state = AppState.test(testPacks: [pack]);
    state.track = 'ged';
    await tester.pumpWidget(
      MaterialApp(
        home: ResultsScreen(
          state: state,
          pack: pack,
          questions: pack.questions.take(3).toList(),
          answers: const {},
          result: const ScoreResult(1, 3, {
            'local government speech': [0, 1],
            'civics topic 1': [1, 2],
          }),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('local government speech'), findsWidgets);
    expect(find.text('0%'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsWidgets);

    await tester.tap(
      find.byKey(const ValueKey('weak-topic-local government speech')),
    );
    await tester.pumpAndSettle();

    // Drill session opened, titled with the topic, first question is the
    // exact-topic question.
    expect(find.byType(PracticeScreen), findsOneWidget);
    expect(
      find.textContaining('local government speech'),
      findsWidgets,
    );
    expect(
      find.text('What democratic principle does the speaker emphasize?'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
