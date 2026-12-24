import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/src/logic.dart';
import 'package:mm_exam/src/models.dart';
import 'package:mm_exam/src/pro_screens.dart';
import 'package:mm_exam/src/store.dart';

ContentPack _gedMathPack() => ContentPack(
  packId: 'ged-mathematical-reasoning',
  track: 'ged',
  subject: 'ged-math',
  subjectMm: 'GED သင်္ချာ',
  version: 1,
  chapters: const [Chapter('c1', 'Algebra', 'အက္ခရာ')],
  questions: [
    for (var i = 0; i < 12; i++)
      Question(
        id: 'q$i',
        chapterId: 'c1',
        topic: 'Algebra',
        type: 'mcq_single',
        prompt: 'Question $i',
        options: const ['a', 'b'],
        answer: 0,
        explanationMm: 'x',
      ),
  ],
  mocks: const [],
);

AppState _state({required bool unlocked}) {
  final state = AppState.test(testPacks: [_gedMathPack()]);
  state.track = 'ged';
  if (unlocked) state.licence = LicenceScope.ged;
  state.attempts.add(
    Attempt(
      'ged-mathematical-reasoning',
      'ged-math',
      'ged',
      'm1',
      0.6,
      DateTime(2026, 12, 24),
    ),
  );
  return state;
}

void main() {
  testWidgets('pro hub locked for free user (phone, light)', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: ProHubScreen(state: _state(unlocked: false))),
    );
    await tester.pump();
    expect(find.byIcon(Icons.lock_outline), findsWidgets);
    expect(find.textContaining('Lifetime'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pro hub unlocked shows readiness + features (phone, dark)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: ProHubScreen(state: _state(unlocked: true)),
      ),
    );
    await tester.pump();
    expect(find.byIcon(Icons.speed), findsWidgets);
    expect(find.textContaining('160/200'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom mock builder renders (phone, dark)', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = _state(unlocked: true);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: CustomMockScreen(
          state: state,
          subject: gedSubjects.first,
          pack: _gedMathPack(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(Slider), findsNWidgets(2));
    expect(find.byType(FilterChip), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('history screen renders trend chart (desktop, light)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = _state(unlocked: true);
    state.attempts.add(
      Attempt(
        'ged-mathematical-reasoning',
        'ged-math',
        'ged',
        'm2',
        0.75,
        DateTime(2026, 12, 25),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: HistoryScreen(state: state, subject: gedSubjects.first),
      ),
    );
    await tester.pump();
    expect(find.byType(CustomPaint), findsWidgets);
    expect(find.textContaining('/ 200'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
