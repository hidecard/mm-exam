import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/main.dart';
import 'package:mm_exam/src/models.dart';
import 'package:mm_exam/src/store.dart';

List<ContentPack> samplePacks() {
  final files =
      Directory('assets/content')
          .listSync()
          .whereType<File>()
          .where(
            (f) => f.path.endsWith('.json') && !f.path.endsWith('index.json'),
          )
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  return [
    for (final f in files)
      ContentPack.fromJson(
        jsonDecode(f.readAsStringSync()) as Map<String, dynamic>,
      ),
  ];
}

void main() {
  test('all 13 real content packs parse: 1395 questions, mocks resolve', () {
    final packs = samplePacks();
    expect(packs.length, greaterThanOrEqualTo(13));
    final all = packs.expand((p) => p.questions).toList();
    expect(all.length, 1395);
    final types = all.map((q) => q.type).toSet();
    for (final t in [
      'mcq_single',
      'mcq_multi',
      'true_false',
      'fill_blank',
      'numeric',
      'matching',
      'ordering',
      'passage_set',
      'written',
    ]) {
      expect(types, contains(t), reason: 'missing type $t');
    }
    for (final q in all) {
      expect(
        q.explanationMm,
        isNotEmpty,
        reason: '${q.id} needs Burmese explanation',
      );
    }
    // Every pack maps to a catalog subject and every mock reference resolves.
    final catalogIds = {...gedSubjects.map((s) => s.id), ...g12Subjects.keys};
    for (final pack in packs) {
      expect(
        catalogIds,
        contains(pack.subject),
        reason: '${pack.packId} subject ${pack.subject}',
      );
      for (final mock in pack.mocks) {
        for (final id in mock.questionIds) {
          expect(
            pack.questionById(id),
            isNotNull,
            reason: '${pack.packId} mock missing $id',
          );
        }
      }
    }
    // GED written/essay only in RLA.
    for (final pack in packs.where(
      (p) => p.track == 'ged' && p.subject != 'ged-rla',
    )) {
      expect(
        pack.questions.where((q) => q.isWritten),
        isEmpty,
        reason: '${pack.packId} must not contain written/essay questions',
      );
    }
  });

  testWidgets('app starts to home without hanging (phone, light)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MmExamApp(state: AppState.test(testPacks: samplePacks())),
    );
    await tester.pump();
    expect(find.text('Mm Exam'), findsWidgets);
    expect(find.text('Grade 12'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home renders desktop width, dark', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: MmExamApp(state: AppState.test(testPacks: samplePacks())),
      ),
    );
    await tester.pump();
    expect(find.text('Mm Exam'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('loading screen shows before state loads (UI-first)', (
    tester,
  ) async {
    await tester.pumpWidget(MmExamApp(state: AppState()));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Mm Exam'), findsOneWidget);
  });
}
