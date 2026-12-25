/// Scientific calculator (TI-30XS-style feature set, own design — no TI
/// branding) + grouped, searchable GED formula sheet with Burmese labels.
/// Opened from mock, practice, and subject screens.
library;

import 'package:flutter/material.dart';

import 'logic.dart';
import 'strings.dart';

/// Subjects where calculator + formula sheet open in practice/subject
/// (learning) screens. Mock mode keeps the stricter GED rule in models.dart.
const learningCalculatorSubjects = {
  'ged-math',
  'ged-science',
  'ged-social',
  'g12-mathematics',
  'g12-physics',
  'g12-chemistry',
  'g12-biology',
  'g12-economics',
  'g12-geography',
};

/// App-bar actions for calculator + formula sheet, or empty when the
/// subject does not use them.
List<Widget> calculatorActions(BuildContext context, S s, String subjectId) {
  if (!learningCalculatorSubjects.contains(subjectId)) return const [];
  return [
    IconButton(
      icon: const Icon(Icons.calculate),
      tooltip: s.calculator,
      onPressed: () => showCalculator(context, s),
    ),
    IconButton(
      icon: const Icon(Icons.functions),
      tooltip: s.formulaSheet,
      onPressed: () => showFormulaSheet(context, s),
    ),
  ];
}

Future<void> showCalculator(BuildContext context, S s) {
  return showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(s.calculator),
      contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      content: CalculatorBody(s: s),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

/// One keypad key: primary label/insert, optional 2nd-function label/insert,
/// or a special [action] id handled by the state.
class _Key {
  final String label;
  final String? insert;
  final String? secondLabel;
  final String? secondInsert;
  final String? action;
  const _Key(
    this.label, {
    this.insert,
    this.secondLabel,
    this.secondInsert,
    this.action,
  });
}

class CalculatorBody extends StatefulWidget {
  final S s;
  const CalculatorBody({super.key, required this.s});
  @override
  State<CalculatorBody> createState() => _CalculatorBodyState();
}

class _CalculatorBodyState extends State<CalculatorBody> {
  String _expr = '';
  int _cursor = 0;
  String _result = '';
  double? _ans;
  bool _second = false;
  bool _hyp = false;
  bool _degrees = true;
  bool _overwrite = false;
  bool _justEvaluated = false;
  bool _showFraction = false;
  String? _pendingStore; // 'sto' | 'recall' while variable chips are shown
  bool _showData = false;
  bool _showTable = false;
  final Map<String, double> _vars = {};
  final List<String> _history = [];
  final _tableStart = TextEditingController(text: '0');
  final _tableEnd = TextEditingController(text: '5');
  final _tableStep = TextEditingController(text: '1');
  List<String> _tableRows = const [];

  @override
  void dispose() {
    _tableStart.dispose();
    _tableEnd.dispose();
    _tableStep.dispose();
    super.dispose();
  }

  S get s => widget.s;

  void _insert(String text) {
    setState(() {
      if (_justEvaluated) {
        // Operator continues from ans; anything else starts a new entry.
        final continues = '+-*/^%!'.contains(text[0]);
        _expr = continues ? 'ans' : '';
        _cursor = _expr.length;
        _result = '';
        _justEvaluated = false;
      }
      if (_overwrite && text.length == 1 && _cursor < _expr.length) {
        _expr = _expr.replaceRange(_cursor, _cursor + 1, text);
        _cursor++;
      } else {
        _expr = _expr.replaceRange(_cursor, _cursor, text);
        _cursor += text.length;
      }
      _second = false;
    });
  }

  void _evaluate() {
    final v = evaluateExpression(
      _expr,
      angleDegrees: _degrees,
      variables: _vars,
      ans: _ans,
    );
    setState(() {
      _second = false;
      if (v == null) {
        _result = 'Error';
        return;
      }
      _ans = v;
      _showFraction = false;
      _result = formatCalcResult(v);
      _history.add('$_expr = $_result');
      if (_history.length > 3) _history.removeAt(0);
      _justEvaluated = true;
    });
  }

  String get _displayResult {
    if (_showFraction && _ans != null && _justEvaluated) {
      final f = toFraction(_ans!);
      if (f != null && f.denominator != 1) {
        return '= ${f.numerator}/${f.denominator}';
      }
    }
    return _result.isEmpty ? '' : '= $_result';
  }

  void _press(_Key key) {
    final action = key.action;
    if (action == null) {
      final text = _second && key.secondInsert != null
          ? key.secondInsert!
          : (key.insert ?? key.label);
      _insert(_hypText(text));
      if (_hyp && _isTrig(text)) setState(() => _hyp = false);
      return;
    }
    setState(() {
      switch (action) {
        case 'second':
          _second = !_second;
        case 'mode':
          _degrees = !_degrees;
          _second = false;
        case 'hyp':
          _hyp = !_hyp;
          _second = false;
        case 'delete':
          if (_cursor > 0) {
            _expr = _expr.replaceRange(_cursor - 1, _cursor, '');
            _cursor--;
          }
          _justEvaluated = false;
          _second = false;
        case 'clear':
          _expr = '';
          _cursor = 0;
          _result = '';
          _justEvaluated = false;
          _second = false;
          _tableRows = const [];
        case 'left':
          if (_cursor > 0) _cursor--;
        case 'right':
          if (_cursor < _expr.length) _cursor++;
        case 'insertMode':
          _overwrite = !_overwrite;
        case 'enter':
          _evaluate();
        case 'sto':
          _pendingStore = _pendingStore == 'sto' ? null : 'sto';
          _second = false;
        case 'recall':
          _pendingStore = _pendingStore == 'recall' ? null : 'recall';
          _second = false;
        case 'data':
          _showData = !_showData;
          _second = false;
        case 'table':
          _showTable = !_showTable;
          _second = false;
        case 'fraction':
          _showFraction = !_showFraction;
          _second = false;
      }
    });
  }

  bool _isTrig(String text) =>
      text.startsWith('sin') ||
      text.startsWith('cos') ||
      text.startsWith('tan');

  String _hypText(String text) {
    if (!_hyp) return text;
    for (final fn in ['asin', 'acos', 'atan', 'sin', 'cos', 'tan']) {
      if (text.startsWith('$fn(')) return '${fn}h${text.substring(fn.length)}';
    }
    return text;
  }

  void _pickVariable(String name) {
    if (_pendingStore == 'sto') {
      final v =
          _ans ??
          evaluateExpression(
            _expr,
            angleDegrees: _degrees,
            variables: _vars,
            ans: _ans,
          );
      setState(() {
        if (v != null) _vars[name] = v;
        _pendingStore = null;
        _result = v == null ? 'Error' : '$name = ${formatCalcResult(v)}';
      });
    } else {
      setState(() => _pendingStore = null);
      _insert(name);
    }
  }

  void _buildTable() {
    final start = double.tryParse(_tableStart.text) ?? 0;
    final end = double.tryParse(_tableEnd.text) ?? 5;
    var step = double.tryParse(_tableStep.text) ?? 1;
    if (step == 0) step = 1;
    final rows = <String>[];
    var x = start;
    var guard = 0;
    while ((step > 0 ? x <= end + 1e-9 : x >= end - 1e-9) && guard < 51) {
      final v = evaluateExpression(
        _expr,
        angleDegrees: _degrees,
        variables: {..._vars, 'x': x},
        ans: _ans,
      );
      rows.add(
        'x = ${formatCalcResult(x)}   →   ${v == null ? 'Error' : formatCalcResult(v)}',
      );
      x += step;
      guard++;
    }
    setState(() => _tableRows = rows);
  }

  List<_Key> get _keys => [
    const _Key('2nd', action: 'second'),
    _Key(_degrees ? 'DEG' : 'RAD', action: 'mode'),
    const _Key('delete', action: 'delete'),
    const _Key('clear', action: 'clear'),
    const _Key('ans', insert: 'ans'),
    const _Key('log', insert: 'log(', secondLabel: '10ˣ', secondInsert: '10^('),
    const _Key('data', action: 'data'),
    const _Key('table', action: 'table'),
    const _Key('(', insert: '('),
    const _Key(')', insert: ')'),
    const _Key('ln', insert: 'ln(', secondLabel: 'eˣ', secondInsert: 'e^('),
    const _Key('n/d', insert: '/', secondLabel: 'U n/d', secondInsert: '+'),
    const _Key('×10ⁿ', insert: '×10^(', secondLabel: 'π', secondInsert: 'π'),
    const _Key('prb', insert: 'nCr(', secondLabel: 'nPr', secondInsert: 'nPr('),
    const _Key('÷', insert: '÷'),
    const _Key('hyp', action: 'hyp'),
    const _Key(
      'sin',
      insert: 'sin(',
      secondLabel: 'sin⁻¹',
      secondInsert: 'asin(',
    ),
    const _Key(
      'cos',
      insert: 'cos(',
      secondLabel: 'cos⁻¹',
      secondInsert: 'acos(',
    ),
    const _Key(
      'tan',
      insert: 'tan(',
      secondLabel: 'tan⁻¹',
      secondInsert: 'atan(',
    ),
    const _Key('×', insert: '×'),
    const _Key('π', insert: 'π', secondLabel: 'e', secondInsert: 'e'),
    const _Key('x²', insert: '^2', secondLabel: '√', secondInsert: 'sqrt('),
    const _Key('^', insert: '^', secondLabel: 'ˣ√', secondInsert: 'root('),
    const _Key('x⁻¹', insert: '^-1', secondLabel: '|x|', secondInsert: 'abs('),
    const _Key('−', insert: '-'),
    const _Key('sto>', action: 'sto'),
    const _Key('7', insert: '7'),
    const _Key('8', insert: '8'),
    const _Key('9', insert: '9'),
    const _Key('+', insert: '+'),
    const _Key('recall', action: 'recall'),
    const _Key('4', insert: '4'),
    const _Key('5', insert: '5'),
    const _Key('6', insert: '6'),
    const _Key('%', insert: '%', secondLabel: '!', secondInsert: '!'),
    const _Key('f<>d', action: 'fraction'),
    const _Key('1', insert: '1'),
    const _Key('2', insert: '2'),
    const _Key('3', insert: '3'),
    const _Key('(−)', insert: '-'),
    const _Key(',', insert: ','),
    const _Key('0', insert: '0'),
    const _Key('.', insert: '.'),
    const _Key('x', insert: 'x'),
    const _Key('enter', action: 'enter'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final displayExpr = _expr.isEmpty
        ? '0'
        : '${_expr.substring(0, _cursor)}|${_expr.substring(_cursor)}';
    return SizedBox(
      width: 380,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Multi-line display: indicators, history, expression, result.
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF1E2A24) : const Color(0xFFDCE8D8),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.dividerColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    [
                      _degrees ? 'DEG' : 'RAD',
                      if (_second) '2nd',
                      if (_hyp) 'HYP',
                      _overwrite ? 'OVR' : 'INS',
                      if (_vars.isNotEmpty)
                        _vars.entries
                            .map((e) => '${e.key}=${formatCalcResult(e.value)}')
                            .join('  '),
                    ].join('   '),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  for (final h in _history.take(
                    _history.length - (_justEvaluated ? 1 : 0),
                  ))
                    Text(
                      h,
                      textAlign: TextAlign.right,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  SelectableText(
                    displayExpr,
                    textAlign: TextAlign.right,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (_displayResult.isNotEmpty)
                    SelectableText(
                      _displayResult,
                      textAlign: TextAlign.right,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: _result == 'Error'
                            ? theme.colorScheme.error
                            : null,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            // Editing row: cursor arrows + insert/overwrite.
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_left),
                  tooltip: s.t('ဘယ်ရွှေ့', 'Cursor left'),
                  onPressed: () => _press(const _Key('', action: 'left')),
                ),
                IconButton(
                  icon: const Icon(Icons.arrow_right),
                  tooltip: s.t('ညာရွှေ့', 'Cursor right'),
                  onPressed: () => _press(const _Key('', action: 'right')),
                ),
                TextButton(
                  onPressed: () => _press(const _Key('', action: 'insertMode')),
                  child: Text(
                    _overwrite
                        ? s.t('အစားထိုး (OVR)', 'Overwrite')
                        : s.t('ထည့်သွင်း (INS)', 'Insert'),
                  ),
                ),
                Expanded(
                  child: Text(
                    s.t('f(x) အတွက် x သုံးပါ', 'Use x for f(x)'),
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            if (_pendingStore != null) ...[
              Text(
                _pendingStore == 'sto'
                    ? s.t('သိမ်းမည့် variable ရွေးပါ', 'Store into variable')
                    : s.t('ပြန်ခေါ်မည့် variable ရွေးပါ', 'Recall variable'),
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                children: [
                  for (final name in ['x', 'y', 'z', 'a', 'b', 'c'])
                    ActionChip(
                      label: Text(
                        _vars.containsKey(name)
                            ? '$name = ${formatCalcResult(_vars[name]!)}'
                            : name,
                      ),
                      onPressed: () => _pickVariable(name),
                    ),
                ],
              ),
              const SizedBox(height: 6),
            ],
            if (_showData) ...[
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final fn in [
                    'mean',
                    'median',
                    'mode',
                    'sum',
                    'min',
                    'max',
                  ])
                    ActionChip(
                      label: Text('$fn(…)'),
                      onPressed: () => _insert('$fn('),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  s.t(
                    'ဥပမာ mean(2,4,6) — ကော်မာဖြင့် ခွဲပါ',
                    'Example: mean(2,4,6) — separate with commas',
                  ),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
            if (_showTable) ...[
              Text(
                s.t(
                  'Table: အပေါ် expression ကို f(x) အဖြစ် တွက်မည်',
                  'Table: evaluate the expression above as f(x)',
                ),
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  for (final (label, controller) in [
                    (s.t('စ', 'Start'), _tableStart),
                    (s.t('ဆုံး', 'End'), _tableEnd),
                    (s.t('အဆင့်', 'Step'), _tableStep),
                  ]) ...[
                    Expanded(
                      child: TextField(
                        controller: controller,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: InputDecoration(
                          labelText: label,
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  FilledButton(
                    onPressed: _buildTable,
                    child: Text(s.t('တွက်', 'Build')),
                  ),
                ],
              ),
              if (_tableRows.isNotEmpty)
                Container(
                  constraints: const BoxConstraints(maxHeight: 160),
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.dividerColor),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final row in _tableRows) SelectableText(row),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 6),
            ],
            GridView.count(
              crossAxisCount: 5,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 5,
              crossAxisSpacing: 5,
              childAspectRatio: 1.25,
              children: [for (final k in _keys) _keyButton(context, k)],
            ),
          ],
        ),
      ),
    );
  }

  Widget _keyButton(BuildContext context, _Key key) {
    final theme = Theme.of(context);
    final isDigit = RegExp(r'^[0-9.]$').hasMatch(key.label);
    final isEnter = key.action == 'enter';
    final active =
        (key.action == 'second' && _second) ||
        (key.action == 'hyp' && _hyp) ||
        (key.action == 'data' && _showData) ||
        (key.action == 'table' && _showTable);
    final bg = isEnter
        ? theme.colorScheme.primary
        : active
        ? theme.colorScheme.secondaryContainer
        : isDigit
        ? theme.colorScheme.surfaceContainerHighest
        : theme.colorScheme.surfaceContainer;
    final fg = isEnter
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurface;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _press(key),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (key.secondLabel != null)
              Text(
                key.secondLabel!,
                style: TextStyle(
                  fontSize: 9,
                  height: 1,
                  color: _second
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: _second ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            Text(
              key.label,
              style: TextStyle(
                fontSize: key.label.length > 4 ? 12 : 15,
                fontWeight: isDigit || isEnter
                    ? FontWeight.bold
                    : FontWeight.w600,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Formula sheet: grouped, searchable, Burmese + English labels.
// Own wording/layout (standard GED formulas).
// ---------------------------------------------------------------------------

class FormulaEntry {
  final String nameMm;
  final String nameEn;
  final String formula;
  final String noteMm;
  const FormulaEntry(
    this.nameMm,
    this.nameEn,
    this.formula, [
    this.noteMm = '',
  ]);
}

class FormulaGroup {
  final String titleMm;
  final String titleEn;
  final List<FormulaEntry> entries;
  const FormulaGroup(this.titleMm, this.titleEn, this.entries);
}

const formulaGroups = <FormulaGroup>[
  FormulaGroup('ဧရိယာ နှင့် ပတ်လည်', 'Area & perimeter', [
    FormulaEntry('စတုဂံ ဧရိယာ', 'Area of rectangle', 'A = l × w'),
    FormulaEntry('စတုဂံ ပတ်လည်', 'Perimeter of rectangle', 'P = 2l + 2w'),
    FormulaEntry('စတုရန်း ဧရိယာ', 'Area of square', 'A = s²', 'P = 4s'),
    FormulaEntry('တြိဂံ ဧရိယာ', 'Area of triangle', 'A = ½ × b × h'),
    FormulaEntry('စက်ဝိုင်း ဧရိယာ', 'Area of circle', 'A = πr²'),
    FormulaEntry('စက်ဝိုင်း ပတ်လည်', 'Circumference', 'C = 2πr = πd'),
    FormulaEntry('အပြိုင်စတုဂံ ဧရိယာ', 'Area of parallelogram', 'A = b × h'),
    FormulaEntry(
      'ထရက်ပီဇွိုက် ဧရိယာ',
      'Area of trapezoid',
      'A = ½ × h × (b₁ + b₂)',
    ),
  ]),
  FormulaGroup('ထုထည် နှင့် မျက်နှာပြင်', 'Volume & surface area', [
    FormulaEntry('သေတ္တာ ထုထည်', 'Volume of box/prism', 'V = l × w × h'),
    FormulaEntry('ဆလင်ဒါ ထုထည်', 'Volume of cylinder', 'V = πr²h'),
    FormulaEntry('ကုန်း ထုထည်', 'Volume of cone', 'V = ⅓πr²h'),
    FormulaEntry('လုံး ထုထည်', 'Volume of sphere', 'V = ⁴⁄₃πr³'),
    FormulaEntry('ပီရမစ် ထုထည်', 'Volume of pyramid', 'V = ⅓ × B × h'),
    FormulaEntry(
      'ဆလင်ဒါ မျက်နှာပြင်',
      'Surface area of cylinder',
      'SA = 2πr² + 2πrh',
    ),
    FormulaEntry('လုံး မျက်နှာပြင်', 'Surface area of sphere', 'SA = 4πr²'),
    FormulaEntry(
      'သေတ္တာ မျက်နှာပြင်',
      'Surface area of box',
      'SA = 2(lw + lh + wh)',
    ),
  ]),
  FormulaGroup('ဂျီဩမေတြီ', 'Geometry', [
    FormulaEntry('ပိုက်သာဂိုရပ်', 'Pythagorean theorem', 'a² + b² = c²'),
    FormulaEntry('အကွာအဝေး', 'Distance formula', 'd = √[(x₂−x₁)² + (y₂−y₁)²]'),
    FormulaEntry('အလယ်မှတ်', 'Midpoint', 'M = ((x₁+x₂)/2 , (y₁+y₂)/2)'),
    FormulaEntry(
      'ထောင့်များ ပေါင်း (တြိဂံ)',
      'Triangle angles',
      'A + B + C = 180°',
    ),
    FormulaEntry('ဖြောင့်မျဉ်း ထောင့်', 'Angles on a line', 'ပေါင်း = 180°'),
    FormulaEntry('တစ်ပတ် ထောင့်', 'Angles around a point', 'ပေါင်း = 360°'),
  ]),
  FormulaGroup('အက္ခရာသင်္ချာ', 'Algebra', [
    FormulaEntry('လျှောစောက်', 'Slope', 'm = (y₂ − y₁) / (x₂ − x₁)'),
    FormulaEntry('မျဉ်းညီမျှခြင်း', 'Slope-intercept form', 'y = mx + b'),
    FormulaEntry(
      'အမှတ်-လျှောစောက် ပုံစံ',
      'Point-slope form',
      'y − y₁ = m(x − x₁)',
    ),
    FormulaEntry(
      'ကွာဒရက်တစ် ဖော်မြူလာ',
      'Quadratic formula',
      'x = (−b ± √(b² − 4ac)) / 2a',
    ),
    FormulaEntry('ခွဲခြားကိန်း', 'Discriminant', 'D = b² − 4ac'),
    FormulaEntry('အထွတ် (vertex)', 'Vertex of parabola', 'x = −b / 2a'),
    FormulaEntry(
      'ထပ်ကိန်း စည်းမျဉ်း',
      'Exponent rules',
      'aᵐ·aⁿ = aᵐ⁺ⁿ ; aᵐ/aⁿ = aᵐ⁻ⁿ ; (aᵐ)ⁿ = aᵐⁿ',
    ),
    FormulaEntry('အကွာအဝေး-အမြန်နှုန်း', 'Distance rate time', 'd = r × t'),
  ]),
  FormulaGroup('ငွေကြေး နှင့် ရာခိုင်နှုန်း', 'Money & percent', [
    FormulaEntry('ရိုးရိုး အတိုး', 'Simple interest', 'I = P × r × t'),
    FormulaEntry('စုပေါင်း အတိုး', 'Compound interest', 'A = P(1 + r/n)ⁿᵗ'),
    FormulaEntry(
      'ရာခိုင်နှုန်း ပြောင်းလဲမှု',
      'Percent change',
      '% change = (အသစ် − အဟောင်း) / အဟောင်း × 100',
    ),
    FormulaEntry('ရာခိုင်နှုန်း', 'Percent of a number', 'part = % × whole'),
    FormulaEntry('လျှော့ဈေး', 'Discount price', 'ဈေး = မူလဈေး × (1 − လျှော့%)'),
    FormulaEntry('အခွန်/တစ်(ပ်)', 'Tax / tip', 'ပေါင်း = ဈေး × (1 + %)'),
    FormulaEntry('အချိုး', 'Proportion', 'a/b = c/d  →  ad = bc'),
    FormulaEntry('ယူနစ်နှုန်း', 'Unit rate', 'rate = စုစုပေါင်း ÷ အရေအတွက်'),
  ]),
  FormulaGroup('စာရင်းအင်း နှင့် ဖြစ်နိုင်ခြေ', 'Statistics & probability', [
    FormulaEntry('ပျမ်းမျှ', 'Mean', 'mean = ပေါင်း ÷ အရေအတွက်'),
    FormulaEntry('အလယ်ကိန်း', 'Median', 'စီပြီးနောက် အလယ်တန်ဖိုး'),
    FormulaEntry('အများဆုံးကိန်း', 'Mode', 'အကြိမ်ရေ အများဆုံး တန်ဖိုး'),
    FormulaEntry('အပိုင်းအခြား', 'Range', 'range = အကြီးဆုံး − အငယ်ဆုံး'),
    FormulaEntry(
      'ဖြစ်နိုင်ခြေ',
      'Probability',
      'P = လိုချင်သော ရလဒ် ÷ စုစုပေါင်း ရလဒ်',
    ),
    FormulaEntry('ဖြည့်ဖက် ဖြစ်နိုင်ခြေ', 'Complement', 'P(not A) = 1 − P(A)'),
    FormulaEntry('ပေါင်းစပ်မှု', 'Combinations', 'nCr = n! / (r!(n−r)!)'),
    FormulaEntry('အစီအစဉ်', 'Permutations', 'nPr = n! / (n−r)!'),
  ]),
  FormulaGroup('ထရီဂိုနိုမေတြီ', 'Trigonometry', [
    FormulaEntry('sin', 'Sine', 'sin θ = မျက်နှာချင်းဆိုင် / ဟိုက်ပိုတီနုစ်'),
    FormulaEntry('cos', 'Cosine', 'cos θ = ကပ်လျက် / ဟိုက်ပိုတီနုစ်'),
    FormulaEntry('tan', 'Tangent', 'tan θ = မျက်နှာချင်းဆိုင် / ကပ်လျက်'),
    FormulaEntry('သက်သေ', 'Identity', 'sin²θ + cos²θ = 1'),
  ]),
  FormulaGroup('ယူနစ် ပြောင်းလဲမှု', 'Conversions', [
    FormulaEntry(
      'အပူချိန်',
      'Temperature',
      '°C = (°F − 32) × 5/9 ; °F = °C × 9/5 + 32',
    ),
    FormulaEntry(
      'အလျား',
      'Length',
      '1 in = 2.54 cm ; 1 ft = 12 in ; 1 mi ≈ 1.61 km',
    ),
    FormulaEntry('အလေးချိန်', 'Mass', '1 kg ≈ 2.2 lb ; 1 lb = 16 oz'),
    FormulaEntry('ထုထည်', 'Volume', '1 L = 1000 mL ; 1 gal = 4 qt'),
    FormulaEntry('အချိန်', 'Time', '1 hr = 60 min ; 1 min = 60 s'),
    FormulaEntry(
      'မက်ထရစ်',
      'Metric prefixes',
      'kilo=1000, centi=1/100, milli=1/1000',
    ),
  ]),
];

Future<void> showFormulaSheet(BuildContext context, S s) {
  return showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(s.formulaSheet),
      content: FormulaSheetBody(s: s),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

class FormulaSheetBody extends StatefulWidget {
  final S s;
  const FormulaSheetBody({super.key, required this.s});
  @override
  State<FormulaSheetBody> createState() => _FormulaSheetBodyState();
}

class _FormulaSheetBodyState extends State<FormulaSheetBody> {
  String _query = '';

  bool _matches(FormulaGroup g, FormulaEntry e) {
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return e.nameMm.contains(_query) ||
        e.nameEn.toLowerCase().contains(q) ||
        e.formula.toLowerCase().contains(q) ||
        g.titleMm.contains(_query) ||
        g.titleEn.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final theme = Theme.of(context);
    final groups = [
      for (final g in formulaGroups)
        if (g.entries.any((e) => _matches(g, e))) g,
    ];
    return SizedBox(
      width: 440,
      height: MediaQuery.of(context).size.height * 0.65,
      child: Column(
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v.trim()),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: s.t('Formula ရှာရန်…', 'Search formulas…'),
              isDense: true,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: groups.isEmpty
                ? Center(child: Text(s.t('မတွေ့ပါ', 'No formulas found')))
                : ListView(
                    children: [
                      for (final g in groups) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                          child: Text(
                            s.mm ? g.titleMm : g.titleEn,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        for (final e in g.entries)
                          if (_matches(g, e))
                            Card(
                              margin: const EdgeInsets.symmetric(vertical: 3),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.mm ? e.nameMm : e.nameEn,
                                      style: theme.textTheme.labelLarge,
                                    ),
                                    SelectableText(
                                      e.formula,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    if (e.noteMm.isNotEmpty)
                                      Text(
                                        e.noteMm,
                                        style: theme.textTheme.bodySmall,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
