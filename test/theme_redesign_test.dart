import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/main.dart';
import 'package:mm_exam/src/design.dart';
import 'package:mm_exam/src/lessons_screens.dart';
import 'package:mm_exam/src/logic.dart' show dayKey;
import 'package:mm_exam/src/models.dart' show gedSubjects;
import 'package:mm_exam/src/screens.dart' show SubjectScreen;
import 'package:mm_exam/src/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('theme mode persists through encode/decode, defaults system', () {
    final state = AppState.test();
    expect(state.themeMode, 'system');
    state.themeMode = 'dark';
    final restored = AppState.test();
    expect(restored.decodeStateJson(state.encodeStateJson()), isTrue);
    expect(restored.themeMode, 'dark');
    state.themeMode = 'light';
    expect(restored.decodeStateJson(state.encodeStateJson()), isTrue);
    expect(restored.themeMode, 'light');
  });

  Future<AppState> loadedState(WidgetTester tester) async {
    final state = AppState();
    await tester.runAsync(() => state.load());
    return state;
  }

  testWidgets('theme selector switches light/dark in app bar', (tester) async {
    final state = await loadedState(tester);
    await tester.pumpWidget(MmExamApp(state: state));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.brightness_auto_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.brightness_auto_rounded));
    await tester.pumpAndSettle();
    expect(find.text('အမှောင် (Dark)'), findsOneWidget);
    await tester.tap(find.text('အမှောင် (Dark)'));
    await tester.pumpAndSettle();
    expect(state.themeMode, 'dark');
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.dark,
    );
  });

  Future<void> loadRealFonts() async {
    for (final (family, path) in [
      ('NotoSansMyanmar', 'assets/fonts/NotoSansMyanmar-Regular.ttf'),
      (
        'MaterialIcons',
        '${Platform.environment['HOME']}/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ),
    ]) {
      final file = File(path);
      if (!file.existsSync()) continue;
      final loader = FontLoader(family)
        ..addFont(Future.value(ByteData.view(file.readAsBytesSync().buffer)));
      await loader.load();
    }
  }

  Future<void> golden(
    WidgetTester tester, {
    required String name,
    required String mode,
    required Size size,
    String screen = 'home',
  }) async {
    await loadRealFonts();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = await loadedState(tester);
    state.themeMode = mode;
    state.track = 'ged';
    // Seed believable progress so goldens show the designed states.
    final now = DateTime.now();
    for (var i = 0; i < 5; i++) {
      state.activityDays.add(dayKey(now.subtract(Duration(days: i))));
    }
    for (final lp in state.lessonPacks) {
      for (final lesson in lp.lessons.take(2)) {
        state.lessonProgress.add('${lp.packId}/${lesson.id}');
      }
    }
    await tester.pumpWidget(
      screen == 'home'
          ? MmExamApp(state: state)
          : MaterialApp(
              theme: mmTheme(Brightness.light),
              darkTheme: mmTheme(Brightness.dark),
              themeMode: mode == 'dark' ? ThemeMode.dark : ThemeMode.light,
              home: switch (screen) {
                'lessons' => LessonsHomeScreen(state: state),
                'path' => SubjectLessonsScreen(
                  state: state,
                  subject: gedSubjects.first,
                ),
                _ => SubjectScreen(
                  state: state,
                  subject: gedSubjects.first,
                  pack: state.packForSubject(gedSubjects.first.id)!,
                ),
              },
            ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('golden theme sheet phone dark', (tester) async {
    await loadRealFonts();
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = await loadedState(tester);
    state.themeMode = 'dark';
    await tester.pumpWidget(MmExamApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.dark_mode_rounded));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/theme-sheet-phone-dark.png'),
    );
  });

  testWidgets('combination sheet shows subjects, selects, golden dark', (
    tester,
  ) async {
    await loadRealFonts();
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = await loadedState(tester);
    state.themeMode = 'dark';
    state.track = 'grade12';
    await tester.pumpWidget(MmExamApp(state: state));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('STEAMS 1'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('STEAMS 1'));
    await tester.pumpAndSettle();
    expect(find.text('STEAMS 2'), findsOneWidget);
    expect(find.text('STAMS 1'), findsOneWidget);
    expect(find.text('STAMS 2'), findsOneWidget);
    expect(find.textContaining('·'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/combination-sheet-phone-dark.png'),
    );
    await tester.tap(find.text('STAMS 1'));
    await tester.pumpAndSettle();
    expect(state.combination, 'STAMS 1');
  });

  testWidgets('golden home phone light', (tester) async {
    await golden(
      tester,
      name: 'home-phone-light',
      mode: 'light',
      size: const Size(400, 850),
    );
  });
  testWidgets('golden home phone dark', (tester) async {
    await golden(
      tester,
      name: 'home-phone-dark',
      mode: 'dark',
      size: const Size(400, 850),
    );
  });
  testWidgets('golden lessons phone dark', (tester) async {
    await golden(
      tester,
      name: 'lessons-phone-dark',
      mode: 'dark',
      size: const Size(400, 850),
      screen: 'lessons',
    );
  });
  testWidgets('golden lessons path phone light', (tester) async {
    await golden(
      tester,
      name: 'path-phone-light',
      mode: 'light',
      size: const Size(400, 850),
      screen: 'path',
    );
  });
  testWidgets('golden subject phone dark', (tester) async {
    await golden(
      tester,
      name: 'subject-phone-dark',
      mode: 'dark',
      size: const Size(400, 850),
      screen: 'subject',
    );
  });
  testWidgets('golden home desktop light', (tester) async {
    await golden(
      tester,
      name: 'home-desktop-light',
      mode: 'light',
      size: const Size(1280, 850),
    );
  });
}
