import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/src/design.dart' show mmTheme;
import 'package:mm_exam/src/lesson_diagrams.dart';
import 'package:mm_exam/src/lessons.dart' show Lesson;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> loadRealFonts() async {
    for (final (family, path) in [
      ('NotoSansMyanmar', 'assets/fonts/NotoSansMyanmar-Regular.ttf'),
      (
        'Roboto',
        '${Platform.environment['HOME']}/flutter/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
      ),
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

  Widget app(Brightness brightness, Widget child) => MaterialApp(
    theme: mmTheme(Brightness.light),
    darkTheme: mmTheme(Brightness.dark),
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    home: Scaffold(body: child),
  );

  test('lesson JSON diagram field parses, absent stays null', () {
    final withDiagram = Lesson.fromJson({
      'id': 'x1',
      'titleEn': 'Triangles',
      'diagram': 'triangle',
    });
    expect(withDiagram.diagram, 'triangle');
    final without = Lesson.fromJson({'id': 'x2', 'titleEn': 'Reading'});
    expect(without.diagram, isNull);
    final object = Lesson.fromJson({
      'id': 'x3',
      'titleEn': 'Hooke',
      'diagram': {
        'type': 'force-extension',
        'titleMm': 'Hooke',
        'titleEn': 'Hooke Law',
        'labels': ['x (m)', 'F (N)', 'F = kx'],
        'values': [1, 2],
      },
    });
    expect(object.diagram, 'force-extension');
    expect(object.diagramLabels, contains('F = kx'));
    expect(object.diagramValues, [1, 2]);
    expect(object.diagramTitleEn, 'Hooke Law');
  });

  test('diagram content does not repeat across lessons (v1.5.2 audit)', () {
    final counts = <String, int>{};
    var tagged = 0;
    for (final file in Directory('assets/lessons').listSync()) {
      if (!file.path.endsWith('.json') || file.path.endsWith('index.json')) {
        continue;
      }
      final data = jsonDecode(File(file.path).readAsStringSync()) as Map;
      for (final raw in data['lessons'] as List) {
        final lesson = Lesson.fromJson(Map<String, dynamic>.from(raw as Map));
        if (lesson.diagram == null) continue;
        tagged++;
        final key =
            '${lesson.diagram}|${lesson.diagramLabels.join('~')}|${lesson.diagramValues.join(',')}';
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }
    expect(tagged, 3116);
    final worst = counts.values.reduce((a, b) => a > b ? a : b);
    expect(worst, lessThanOrEqualTo(20),
        reason: 'no identical diagram content in >20 lessons');
  });

  test('writing/grammar diagram types are registered', () {
    expect(
      lessonDiagramTypes,
      containsAll([
        'essay-structure',
        'sentence-tree',
        'paragraph-structure',
        'grammar-timeline',
        'venn',
        'flowchart',
        'pie-chart',
      ]),
    );
    expect(lessonDiagramTypes, hasLength(27));
  });

  testWidgets('every diagram type renders at phone width, light and dark', (
    tester,
  ) async {
    await loadRealFonts();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final brightness in Brightness.values) {
      for (final mm in [true, false]) {
        for (final type in lessonDiagramTypes) {
          await tester.pumpWidget(
            app(
              brightness,
              ListView(
                padding: const EdgeInsets.all(16),
                children: [LessonDiagram(type: type, mm: mm)],
              ),
            ),
          );
          await tester.pump();
          expect(
            tester.takeException(),
            isNull,
            reason: '$type ($brightness, mm=$mm) must not overflow or throw',
          );
          expect(find.byType(CustomPaint), findsWidgets);
          expect(find.byType(Card), findsOneWidget);
        }
      }
    }
  });

  testWidgets('unknown diagram type renders nothing, lesson still fine', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(Brightness.light, const LessonDiagram(type: 'nope', mm: true)),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(Card), findsNothing);
  });

  Future<void> previewSheet(
    WidgetTester tester, {
    required String name,
    required Brightness brightness,
    required List<String> types,
  }) async {
    await loadRealFonts();
    tester.view.physicalSize = const Size(400, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      app(
        brightness,
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final type in types) ...[
              LessonDiagram(type: type, mm: true),
              const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('golden diagram preview light', (tester) async {
    await previewSheet(
      tester,
      name: 'diagrams-preview-light',
      brightness: Brightness.light,
      types: const ['triangle', 'cell', 'supply-demand', 'water-cycle'],
    );
  });

  testWidgets('golden diagram preview dark', (tester) async {
    await previewSheet(
      tester,
      name: 'diagrams-preview-dark',
      brightness: Brightness.dark,
      types: const ['circuit', 'atom', 'compass', 'coordinate-graph'],
    );
  });

  testWidgets('golden writing diagrams preview light', (tester) async {
    await previewSheet(
      tester,
      name: 'diagrams-writing-light',
      brightness: Brightness.light,
      types: const [
        'essay-structure',
        'sentence-tree',
        'paragraph-structure',
        'grammar-timeline',
      ],
    );
  });

  testWidgets('golden writing diagrams preview dark', (tester) async {
    await previewSheet(
      tester,
      name: 'diagrams-writing-dark',
      brightness: Brightness.dark,
      types: const ['venn', 'flowchart', 'pie-chart'],
    );
  });

  // v1.5.2 preview: exact lessons from Smith's screenshots, phone dark.
  testWidgets('golden smith diagram examples dark', (tester) async {
    await loadRealFonts();
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Lesson load(String pack, String id) {
      final data = jsonDecode(
        File('assets/lessons/$pack.json').readAsStringSync(),
      ) as Map;
      final raw = (data['lessons'] as List).firstWhere(
        (l) => (l as Map)['id'] == id,
      );
      return Lesson.fromJson(Map<String, dynamic>.from(raw as Map));
    }

    final lessons = [
      load('grade12-physics', 'g12-phy-lesson-30'), // Hooke
      load('grade12-physics', 'g12-phy-lesson-01'), // motion
      load('grade12-myanmar', 'g12-my-lesson-grammar-01'), // nouns/verbs
      load('grade12-english', 'grade12-english-lesson-25'), // reported
      load('grade12-english', 'grade12-english-lesson-19'), // modal
      load('grade12-biology', 'g12-bio-lesson-18'), // bulk transport
      load('grade12-english', 'grade12-english-lesson-14'), // past simple
    ];
    expect(lessons.map((l) => l.diagram).toSet(), hasLength(7));
    await tester.pumpWidget(
      app(
        Brightness.dark,
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final lesson in lessons) ...[
              LessonDiagram(
                type: lesson.diagram!,
                mm: true,
                labels: lesson.diagramLabels,
                values: lesson.diagramValues,
                titleMm: lesson.diagramTitleMm,
                titleEn: lesson.diagramTitleEn,
              ),
              const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/diagrams-smith-examples-dark.png'),
    );
  });
}
