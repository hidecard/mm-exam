import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/src/calculator.dart';
import 'package:mm_exam/src/design.dart' show mmTheme;
import 'package:mm_exam/src/strings.dart';

/// Preview screenshots for Smith (calculator + formula sheet, phone
/// light/dark). Regenerate: flutter test --update-goldens
/// test/calculator_preview_test.dart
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

  ThemeData theme(Brightness b) {
    final base = mmTheme(b);
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamilyFallback: ['Roboto']),
    );
  }

  Widget app(Brightness brightness, Widget child) => MaterialApp(
    theme: theme(Brightness.light),
    darkTheme: theme(Brightness.dark),
    themeMode: brightness == Brightness.dark
        ? ThemeMode.dark
        : ThemeMode.light,
    home: Scaffold(body: child),
  );

  for (final brightness in Brightness.values) {
    final name = brightness == Brightness.dark ? 'dark' : 'light';
    testWidgets('preview calculator phone $name', (tester) async {
      await loadRealFonts();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        app(
          brightness,
          Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () => showCalculator(context, const S(true)),
                child: const Text('Calculator'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Calculator'));
      await tester.pumpAndSettle();
      // sin(30) + sqrt(144) = 12.5
      for (final label in ['sin', '3', '0', ')', '+', '2nd', 'x²', '1', '4', '4', ')', 'enter']) {
        await tester.tap(find.text(label).last);
        await tester.pump();
      }
      expect(find.text('= 12.5'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../screenshots/calculator-v150/calculator-phone-$name.png',
        ),
      );
    });

    testWidgets('preview formula sheet phone $name', (tester) async {
      await loadRealFonts();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        app(
          brightness,
          Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () => showFormulaSheet(context, const S(true)),
                child: const Text('Formula'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Formula'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../screenshots/calculator-v150/formula-phone-$name.png',
        ),
      );
    });
  }
}
