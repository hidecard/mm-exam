/// On-screen calculator + GED formula sheet (dialogs used in mock mode).
library;

import 'package:flutter/material.dart';

import 'logic.dart';
import 'strings.dart';

Future<void> showCalculator(BuildContext context, S s) {
  return showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(s.calculator),
      content: const _CalculatorBody(),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
      ],
    ),
  );
}

class _CalculatorBody extends StatefulWidget {
  const _CalculatorBody();
  @override
  State<_CalculatorBody> createState() => _CalculatorBodyState();
}

class _CalculatorBodyState extends State<_CalculatorBody> {
  String _expr = '';
  String _result = '';

  void _press(String key) {
    setState(() {
      if (key == 'C') {
        _expr = '';
        _result = '';
      } else if (key == '⌫') {
        if (_expr.isNotEmpty) _expr = _expr.substring(0, _expr.length - 1);
      } else if (key == '=') {
        final v = evaluateExpression(_expr);
        _result = v == null
            ? 'Error'
            : (v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(6).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), ''));
      } else {
        _expr += key;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const keys = [
      '7', '8', '9', '/', 'C',
      '4', '5', '6', '*', '⌫',
      '1', '2', '3', '-', '(',
      '0', '.', '%', '+', ')',
      'sqrt(', '^', '=',
    ];
    return SizedBox(
      width: 320,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: Theme.of(context).dividerColor),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SelectableText(_expr.isEmpty ? '0' : _expr,
                    style: Theme.of(context).textTheme.titleLarge),
                if (_result.isNotEmpty)
                  SelectableText('= $_result', style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 5,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            childAspectRatio: 1.4,
            children: [
              for (final k in keys)
                FilledButton.tonal(
                  onPressed: () => _press(k),
                  style: FilledButton.styleFrom(padding: EdgeInsets.zero),
                  child: Text(k),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

const _formulaLines = <String>[
  'Area of rectangle: A = l × w',
  'Area of triangle: A = ½ × b × h',
  'Area of circle: A = πr²   Circumference: C = 2πr',
  'Perimeter of rectangle: P = 2l + 2w',
  'Volume of box: V = l × w × h',
  'Volume of cylinder: V = πr²h',
  'Pythagorean theorem: a² + b² = c²',
  'Slope: m = (y₂ − y₁) / (x₂ − x₁)',
  'Slope-intercept: y = mx + b',
  'Quadratic formula: x = (−b ± √(b² − 4ac)) / 2a',
  'Simple interest: I = P × r × t',
  'Distance: d = r × t',
  'Mean = sum of values ÷ number of values',
  'Probability = favourable outcomes ÷ total outcomes',
];

Future<void> showFormulaSheet(BuildContext context, S s) {
  return showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(s.formulaSheet),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final line in _formulaLines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: SelectableText(line),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
      ],
    ),
  );
}
