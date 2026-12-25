import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/src/design.dart';
import 'package:mm_exam/src/extended_response.dart';
import 'package:mm_exam/src/store.dart';

Future<void> _fonts() async {
  for (final (family, path) in [
    ('NotoSansMyanmar', 'assets/fonts/NotoSansMyanmar-Regular.ttf'),
    (
      'MaterialIcons',
      '${Platform.environment['HOME']}/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'
    ),
  ]) {
    final f = File(path);
    if (!f.existsSync()) continue;
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
    await loader.load();
  }
}

Widget _app(Widget home, {bool dark = false}) => MaterialApp(
      theme: mmTheme(Brightness.light),
      darkTheme: mmTheme(Brightness.dark),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: home,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('12 own-written sets, word count', () {
    expect(erSets.length, 12);
    expect(erSets.map((e) => e.id).toSet().length, 12);
    for (final e in erSets) {
      expect(e.aBody.length, greaterThan(200));
      expect(e.bBody.length, greaterThan(200));
      expect(e.outline.length, 4);
      expect(e.thesis, isNotEmpty);
    }
    expect(erWordCount('  one two\nthree '), 3);
    expect(erWordCount(''), 0);
    expect(erFreeLimit, 2);
    expect(erMinutes, 45);
  });

  testWidgets('ER list: free 2 open, locked goes to licence callback; golden',
      (tester) async {
    await _fonts();
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var locked = 0;
    final state = AppState.test();
    await tester.pumpWidget(
        _app(ErListScreen(state: state, onLocked: () => locked++)));
    await tester.pumpAndSettle();
    expect(find.text('Robots in the Workplace'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/er-list-phone-light.png'));
    await tester.scrollUntilVisible(find.text('School Uniforms'), 200);
    await tester.tap(find.text('School Uniforms'));
    await tester.pumpAndSettle();
    expect(locked, 1);
    await tester.scrollUntilVisible(find.text('Robots in the Workplace'), -200);
    await tester.tap(find.text('Robots in the Workplace'));
    await tester.pumpAndSettle();
    expect(find.textContaining('45:00'), findsOneWidget);
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('er-writing')), 300, scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const ValueKey('er-writing')), findsOneWidget);
  });

  testWidgets('writing: word count, submit shows rubric + model; goldens',
      (tester) async {
    await _fonts();
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState.test();
    await tester.pumpWidget(
        _app(ErWritingScreen(state: state, set: erSets.first), dark: true));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/er-writing-phone-dark.png'));
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('er-writing')), 300, scrollable: find.byType(Scrollable).first);
    await tester.enterText(find.byKey(const ValueKey('er-writing')),
        'Passage A is better supported because it gives evidence.');
    await tester.pump();
    await tester.scrollUntilVisible(find.textContaining('45:00'), -300, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('9 '), findsWidgets);
    await tester.scrollUntilVisible(find.text(state.s.submit), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text(state.s.submit));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text(state.s.erRubric), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text(state.s.erRubric), findsOneWidget);
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('er-rubric-0')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const ValueKey('er-rubric-0')));
    await tester.pump();
    await tester.scrollUntilVisible(find.text(state.s.erModelOutline), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text(state.s.erModelOutline));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sample thesis'), findsNothing);
    expect(find.textContaining(erSets.first.thesis), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/er-rubric-phone-dark.png'));
  });
}
