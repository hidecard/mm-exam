import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/src/design.dart';
import 'package:mm_exam/src/screens.dart';
import 'package:mm_exam/src/store.dart';
import 'package:mm_exam/src/strings.dart';

void main() {
  test('ecosystem strings MM/EN mention AtuThin', () {
    expect(const S(true).appSubtitle, contains('AtuThin Ecosystem'));
    expect(const S(false).appSubtitle, 'Part of the AtuThin Ecosystem');
    expect(const S(true).ecosystemDesc, contains('AtuThin'));
    expect(const S(false).ecosystemLifetimeNote, contains('atuthin.com'));
    expect(EcosystemCard.url, 'https://www.atuthin.com/');
  });

  testWidgets('home shows ecosystem subtitle + card with link', (tester) async {
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState.test();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: HomeScreen(state: state)),
      ),
    );
    await tester.pump();
    expect(find.textContaining('AtuThin Ecosystem'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('https://www.atuthin.com/'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('https://www.atuthin.com/'), findsOneWidget);
    expect(find.textContaining('AtuThin သင်တန်းများ'), findsOneWidget);
  });

  testWidgets('licence screen shows ecosystem card + lifetime note', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState.test();
    await tester.pumpWidget(
      MaterialApp(
        theme: mmTheme(Brightness.light),
        home: LicenceScreen(state: state),
      ),
    );
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('AtuThin Ecosystem'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('AtuThin Ecosystem'), findsOneWidget);
    expect(find.text('https://www.atuthin.com/'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Lifetime သည် Mm Exam အတွက်သာ'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Lifetime သည် Mm Exam အတွက်သာ'), findsOneWidget);
  });
}
