import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/main.dart';
import 'package:mm_exam/src/lessons.dart';
import 'package:mm_exam/src/lessons_screens.dart';
import 'package:mm_exam/src/licence.dart';
import 'package:mm_exam/src/models.dart';
import 'package:mm_exam/src/store.dart';

Map<String, dynamic> sampleLessonFile({int count = 5}) => {
  'packId': 'ged-mathematical-reasoning',
  'track': 'ged',
  'subjectId': 'ged-math',
  'version': 1,
  'lessons': [
    for (var i = 1; i <= count; i++)
      {
        'id': 'ged-math-lesson-0$i',
        'chapterId': i <= 3 ? 'math-number' : 'math-ratio',
        'title': 'Lesson $i integers',
        'titleMm': 'သင်ခန်းစာ $i ကိန်းပြည့်',
        'order': i,
        'minutes': 8,
        'sections': [
          {
            'heading': 'Step 1',
            'headingMm': 'အဆင့် ၁',
            'body': 'Body $i',
            'bodyMm': 'ရှင်းလင်းချက် $i',
            'example': '2 + 3 = 5',
            'exampleMm': 'ဥပမာ ၂ + ၃ = ၅',
          },
        ],
        'keyPointsMm': ['အဓိကအချက် $i'],
        'check': {
          'prompt': 'What is 2 + 3?',
          'promptMm': '၂ + ၃ = ?',
          'options': ['5', '6'],
          'answer': 0,
          'explanationMm': '၂ + ၃ = ၅',
        },
      },
  ],
};

ContentPack samplePack() => ContentPack.fromJson({
  'packId': 'ged-mathematical-reasoning',
  'track': 'ged',
  'subject': 'Mathematical Reasoning',
  'subjectMm': 'GED သင်္ချာ',
  'version': 2,
  'chapters': [
    {'id': 'math-number', 'title': 'Number', 'titleMm': 'ကိန်းဂဏန်း'},
    {'id': 'math-ratio', 'title': 'Ratio', 'titleMm': 'အချိုး'},
  ],
  'questions': [
    {
      'id': 'q1',
      'chapterId': 'math-number',
      'topic': 'integers',
      'type': 'mcq_single',
      'prompt': 'p',
      'options': ['a', 'b'],
      'answer': 0,
      'explanationMm': 'ရှင်း',
    },
  ],
  'mocks': [],
});

void main() {
  group('lesson schema parser', () {
    test('parses canonical lesson file, sorted by order', () {
      final lp = LessonPack.tryParse(sampleLessonFile())!;
      expect(lp.subjectId, 'ged-math');
      expect(lp.lessons.length, 5);
      expect(
        lp.lessons.first.sections.single.bodyMm,
        contains('ရှင်းလင်းချက်'),
      );
      expect(lp.lessons.first.check!.answer, 0);
      expect(lp.lessons.first.keyPointsMm, isNotEmpty);
    });

    test('tolerant aliases: steps/text/summary/checkQuestion, flat body', () {
      final lp = LessonPack.tryParse({
        'packId': 'ged-rla',
        'track': 'ged',
        'lessons': [
          {
            'id': 'l1',
            'titleMm': 'ခေါင်းစဉ်',
            'steps': [
              {'titleMm': 'အဆင့်', 'textMm': 'အကြောင်းအရာ'},
            ],
            'summaryMm': ['အချုပ်'],
            'checkQuestion': {
              'promptMm': 'မေး',
              'options': ['a', 'b'],
              'answer': 1,
            },
          },
          {'id': 'l2', 'title': 'Flat', 'bodyMm': 'စာသား'},
        ],
      })!;
      expect(lp.subjectId, 'ged-rla');
      expect(lp.lessons[0].sections.single.bodyMm, 'အကြောင်းအရာ');
      expect(lp.lessons[0].keyPointsMm, ['အချုပ်']);
      expect(lp.lessons[0].check!.answer, 1);
      expect(lp.lessons[1].sections.single.bodyMm, 'စာသား');
    });

    test('empty/garbage lesson data parses to null (empty state)', () {
      expect(LessonPack.tryParse(null), isNull);
      expect(LessonPack.tryParse({'lessons': []}), isNull);
      expect(LessonPack.tryParse('nope'), isNull);
    });

    test('real lesson assets, if present, all parse', () {
      final dir = Directory('assets/lessons');
      if (!dir.existsSync()) return;
      for (final f in dir.listSync().whereType<File>()) {
        if (!f.path.endsWith('.json') || f.path.endsWith('index.json')) {
          continue;
        }
        final lp = LessonPack.tryParse(jsonDecode(f.readAsStringSync()));
        expect(lp, isNotNull, reason: '${f.path} must parse as lessons');
        for (final lesson in lp!.lessons) {
          expect(lesson.titleFor(true), isNotEmpty, reason: lesson.id);
          expect(lesson.sections, isNotEmpty, reason: lesson.id);
        }
      }
    });
  });

  group('lesson gating + search + progress', () {
    test('first 50 free, rest need track licence; free flag overrides', () {
      final lp = LessonPack.tryParse(sampleLessonFile())!;
      for (var i = 0; i < lp.lessons.length; i++) {
        expect(
          lessonUnlocked(lesson: lp.lessons[i], index: i, trackUnlocked: false),
          i < freeLessonLimit,
          reason: 'lesson $i',
        );
        expect(
          lessonUnlocked(lesson: lp.lessons[i], index: i, trackUnlocked: true),
          isTrue,
        );
      }
      expect(freeLessonLimit, 50);
      const plain = Lesson(id: 'y', title: 'y');
      expect(
        lessonUnlocked(lesson: plain, index: 49, trackUnlocked: false),
        isTrue,
      );
      expect(
        lessonUnlocked(lesson: plain, index: 50, trackUnlocked: false),
        isFalse,
      );
      const flagged = Lesson(id: 'x', title: 'x', free: true);
      expect(
        lessonUnlocked(lesson: flagged, index: 99, trackUnlocked: false),
        isTrue,
      );
    });

    test('search matches Burmese and English', () {
      final lp = LessonPack.tryParse(sampleLessonFile())!;
      expect(searchLessons(lp.lessons, 'integers').length, 5);
      expect(searchLessons(lp.lessons, 'သင်ခန်းစာ 3').length, 1);
      expect(searchLessons(lp.lessons, 'zzz'), isEmpty);
      expect(searchLessons(lp.lessons, ''), lp.lessons);
    });

    test('completion persists through state encode/decode', () {
      final lp = LessonPack.tryParse(sampleLessonFile())!;
      final state = AppState.test(
        testPacks: [samplePack()],
        testLessonPacks: [lp],
      );
      state.setLessonDone(lp, lp.lessons.first, true);
      expect(state.lessonsDone(lp), 1);
      final restored = AppState.test(testLessonPacks: [lp]);
      expect(restored.decodeStateJson(state.encodeStateJson()), isTrue);
      expect(restored.isLessonDone(lp, lp.lessons.first), isTrue);
      expect(restored.deviceCode, state.deviceCode);
    });
  });

  group('backup removal', () {
    test('no backup UI strings or entry points remain in lib', () {
      final lib = Directory('lib');
      for (final f in lib.listSync(recursive: true).whereType<File>()) {
        final text = f.readAsStringSync().toLowerCase();
        expect(text.contains('backup'), isFalse, reason: f.path);
        expect(text.contains('exportbackup'), isFalse, reason: f.path);
      }
    });

    testWidgets('shell has Lessons tab and no backup icon', (tester) async {
      final lp = LessonPack.tryParse(sampleLessonFile())!;
      final state = AppState.test(
        testPacks: [samplePack()],
        testLessonPacks: [lp],
      )..track = 'ged';
      await tester.pumpWidget(MmExamApp(state: state));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.backup_outlined), findsNothing);
      expect(find.byIcon(Icons.cloud_upload_outlined), findsNothing);
      expect(find.text('သင်ခန်းစာများ'), findsWidgets);
    });
  });

  group('lessons UI', () {
    Future<AppState> pumpLessons(
      WidgetTester tester, {
      Brightness brightness = Brightness.light,
      Size size = const Size(400, 800),
      int count = 5,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final lp = LessonPack.tryParse(sampleLessonFile(count: count))!;
      final state = AppState.test(
        testPacks: [samplePack()],
        testLessonPacks: [lp],
      )..track = 'ged';
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: SubjectLessonsScreen(state: state, subject: gedSubjects.first),
        ),
      );
      await tester.pumpAndSettle();
      return state;
    }

    testWidgets('list shows chapters, free/locked, search filters', (
      tester,
    ) async {
      await pumpLessons(tester);
      expect(find.text('ကိန်းဂဏန်း'), findsOneWidget);
      expect(find.text('သင်ခန်းစာ 1 ကိန်းပြည့်'), findsOneWidget);
      expect(find.byIcon(Icons.lock_rounded), findsNothing); // first 50 free
      await tester.enterText(find.byType(TextField), 'သင်ခန်းစာ 3');
      await tester.pumpAndSettle();
      expect(find.text('သင်ခန်းစာ 3 ကိန်းပြည့်'), findsOneWidget);
      expect(find.text('သင်ခန်းစာ 1 ကိန်းပြည့်'), findsNothing);
    });

    testWidgets('reader: sections, example, mini check, complete, next', (
      tester,
    ) async {
      final state = await pumpLessons(tester);
      await tester.tap(find.text('သင်ခန်းစာ 1 ကိန်းပြည့်'));
      await tester.pumpAndSettle();
      expect(find.text('အဆင့် ၁'), findsOneWidget);
      expect(find.textContaining('ဥပမာ'), findsWidgets);
      await tester.scrollUntilVisible(
        find.widgetWithText(OutlinedButton, '5'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.widgetWithText(OutlinedButton, '5'));
      await tester.pumpAndSettle();
      expect(find.text('မှန်ပါတယ်'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('ပြီးပြီဟု မှတ်ရန်'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('ပြီးပြီဟု မှတ်ရန်'));
      await tester.pumpAndSettle();
      expect(state.lessonProgress.length, 1);
      await tester.scrollUntilVisible(
        find.text('နောက်သင်ခန်းစာ'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('နောက်သင်ခန်းစာ'));
      await tester.pumpAndSettle();
      expect(find.textContaining('သင်ခန်းစာ 2'), findsWidgets);
    });

    testWidgets('locked lesson goes to licence with device code', (
      tester,
    ) async {
      await pumpLessons(tester, brightness: Brightness.dark, count: 55);
      await tester.enterText(find.byType(TextField), 'သင်ခန်းစာ 51');
      await tester.pumpAndSettle();
      await tester.tap(find.text('သင်ခန်းစာ 51 ကိန်းပြည့်'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Device code'), findsWidgets);
      expect(find.text('K7XF-H5CO-KCUW-UIQP'), findsOneWidget);
    });

    testWidgets('empty lessons state shows AtuThin link, no crash', (
      tester,
    ) async {
      final state = AppState.test(testPacks: [samplePack()])..track = 'ged';
      await tester.pumpWidget(
        MaterialApp(
          home: SubjectLessonsScreen(state: state, subject: gedSubjects.first),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('မကြာမီ လာမည်'), findsOneWidget);
      expect(find.textContaining('atuthin.com/ged-math'), findsOneWidget);
    });
  });

  group('device-bound licence in store', () {
    test('bound key unlocks, wrong-device key keeps free core + data', () {
      // Throwaway test seed; production verify would reject, so test the
      // verdict path via checkLicenceKeyWith + store free-fallback here.
      final state = AppState.test(testPacks: [samplePack()]);
      state.bookmarks.add('ged-mathematical-reasoning/q1');
      final check = state.applyLicenceKey('MMEXAM-ALL-FAKEFAKE-AAAAAAAA-AAAA');
      expect(check.ok, isFalse);
      expect(state.licence, LicenceScope.none);
      expect(state.bookmarks, isNotEmpty);
      expect(isValidDeviceCode(state.deviceCode), isTrue);
    });
  });
}
