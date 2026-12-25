import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/src/calculator.dart';
import 'package:mm_exam/src/logic.dart';
import 'package:mm_exam/src/strings.dart';

void main() {
  group('scientific calculator parser', () {
    test('trig DEG/RAD, inverse, hyp', () {
      expect(evaluateExpression('sin(30)'), closeTo(0.5, 1e-9));
      expect(evaluateExpression('cos(60)'), closeTo(0.5, 1e-9));
      expect(evaluateExpression('asin(0.5)'), closeTo(30, 1e-9));
      expect(
        evaluateExpression('sin(pi/2)', angleDegrees: false),
        closeTo(1, 1e-9),
      );
      expect(evaluateExpression('sinh(0)'), 0);
      expect(evaluateExpression('tanh(0)'), 0);
    });

    test('log/ln, powers, roots, constants, implicit multiplication', () {
      expect(evaluateExpression('log(1000)'), closeTo(3, 1e-9));
      expect(evaluateExpression('ln(e)'), closeTo(1, 1e-9));
      expect(evaluateExpression('10^(2)'), 100);
      expect(evaluateExpression('sqrt(144)'), 12);
      expect(evaluateExpression('root(3,27)'), closeTo(3, 1e-9));
      expect(evaluateExpression('2π'), closeTo(6.283185307, 1e-9));
      expect(evaluateExpression('3(4+1)'), 15);
      expect(evaluateExpression('5^-1'), closeTo(0.2, 1e-9));
      expect(evaluateExpression('-2^2'), -4);
      expect(evaluateExpression('1.2e3'), 1200);
    });

    test('fraction division, percent, factorial, prb', () {
      expect(evaluateExpression('3/4+1/4'), 1);
      expect(evaluateExpression('50%*200'), 100);
      expect(evaluateExpression('5!'), 120);
      expect(evaluateExpression('nCr(5,2)'), 10);
      expect(evaluateExpression('nPr(5,2)'), 20);
      expect(evaluateExpression('3.5!'), isNull);
    });

    test('variables, ans, data/stat functions', () {
      expect(evaluateExpression('x^2+1', variables: {'x': 3}), 10);
      expect(evaluateExpression('ans*2', ans: 21), 42);
      expect(evaluateExpression('ans*2'), isNull);
      expect(evaluateExpression('mean(2,4,6)'), 4);
      expect(evaluateExpression('median(1,3,2,4)'), 2.5);
      expect(evaluateExpression('mode(1,2,2,3)'), 2);
      expect(evaluateExpression('sum(1,2,3)'), 6);
      expect(evaluateExpression('unknown(1)'), isNull);
    });

    test('format + fraction conversion', () {
      expect(formatCalcResult(42), '42');
      expect(formatCalcResult(0.5), '0.5');
      expect(formatCalcResult(1.5e12), '1.5×10^12');
      final f = toFraction(0.75)!;
      expect((f.numerator, f.denominator), (3, 4));
      expect(toFraction(3.14159265358979), isNull);
    });
  });

  group('formula sheet data', () {
    test('complete grouped coverage', () {
      final all = formulaGroups.expand((g) => g.entries).toList();
      expect(formulaGroups.length, greaterThanOrEqualTo(8));
      expect(all.length, greaterThanOrEqualTo(40));
      final text = all.map((e) => '${e.nameEn} ${e.formula}').join('\n');
      for (final needle in [
        'Quadratic formula',
        'Pythagorean',
        'Compound interest',
        'Probability',
        'Circumference',
        'Slope',
        'Median',
        'Temperature',
      ]) {
        expect(text, contains(needle), reason: needle);
      }
      for (final e in all) {
        expect(e.nameMm, isNotEmpty);
        expect(e.formula, isNotEmpty);
      }
    });
  });

  testWidgets('calculator keypad: 2nd, sin, enter, ans history', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: CalculatorBody(s: S(true)))),
      ),
    );
    await tester.tap(find.text('sin'));
    await tester.pump();
    await tester.tap(find.text('3'));
    await tester.tap(find.text('0'));
    await tester.tap(find.text(')'));
    await tester.tap(find.text('enter'));
    await tester.pump();
    expect(find.text('= 0.5'), findsOneWidget);
    // DEG/RAD mode toggle + 2nd indicator.
    await tester.tap(find.text('DEG'));
    await tester.pump();
    expect(find.text('RAD'), findsWidgets);
    await tester.tap(find.text('2nd'));
    await tester.pump();
    expect(find.textContaining('2nd'), findsWidgets);
  });

  testWidgets('formula sheet search filters', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: FormulaSheetBody(s: S(true)))),
    );
    expect(find.textContaining('A = πr²'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'quadratic');
    await tester.pump();
    expect(find.textContaining('√(b² − 4ac)'), findsOneWidget);
    expect(find.textContaining('A = πr²'), findsNothing);
  });
}
