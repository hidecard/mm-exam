/// Pure logic: answer checking, scoring, spaced repetition, calculator.
/// Licence (Ed25519) lives in licence.dart and is re-exported here.
/// All unit-tested in test/.
library;

import 'dart:math' as math;
import 'models.dart';

export 'licence.dart';

// ---------------------------------------------------------------------------
// Answer checking. Returns a fraction 0..1 (partial credit where sensible).
// User answer encodings (JSON-safe):
//   mcq_single / true_false : int option index
//   mcq_multi               : List<int>
//   fill_blank              : String
//   numeric                 : num (or numeric String)
//   matching                : Map<String,String> left -> chosen right
//   ordering                : List<int> option indices in user's order
//   written                 : {'text': String, 'rubricChecked': List<bool>}
//                             self-marked against the rubric — never auto-marked.
// ---------------------------------------------------------------------------

String _normalize(String s) => s
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll('²', '^2')
    .replaceAll('³', '^3')
    .replaceAll(',', '');

bool fillBlankMatches(Question q, String user) {
  final u = _normalize(user);
  if (u.isEmpty) return false;
  final candidates = [q.answer?.toString() ?? '', ...q.acceptedVariants];
  return candidates.any((c) => _normalize(c) == u);
}

bool numericMatches(Question q, dynamic user) {
  final expected = (q.answer as num?)?.toDouble();
  if (expected == null) return false;
  final got = user is num
      ? user.toDouble()
      : double.tryParse(user.toString().replaceAll(',', ''));
  if (got == null) return false;
  final tol = q.tolerance ?? 0.001;
  return (got - expected).abs() <= tol;
}

double checkAnswer(Question q, dynamic user) {
  if (user == null) return 0;
  switch (q.type) {
    case 'mcq_single':
    case 'passage_set': // single question with a shared passage + options
    case 'true_false':
      var expected = q.answer;
      if (expected is bool) expected = expected ? 0 : 1;
      return (user is num &&
              expected is num &&
              user.toInt() == expected.toInt())
          ? 1
          : 0;
    case 'mcq_multi':
      final expected = ((q.answer as List?) ?? const [])
          .map((e) => (e as num).toInt())
          .toSet();
      final got = (user is List)
          ? user.map((e) => (e as num).toInt()).toSet()
          : <int>{};
      if (expected.isEmpty) return 0;
      final hits = got.intersection(expected).length;
      final misses = got.difference(expected).length;
      return math.max(0, (hits - misses) / expected.length).toDouble();
    case 'fill_blank':
      return fillBlankMatches(q, user.toString()) ? 1 : 0;
    case 'numeric':
      return numericMatches(q, user) ? 1 : 0;
    case 'matching':
      if (q.pairs.isEmpty || user is! Map) return 0;
      var correct = 0;
      for (final pair in q.pairs) {
        if (user[pair[0]]?.toString() == pair[1]) correct++;
      }
      return correct / q.pairs.length;
    case 'ordering':
      final expected = ((q.answer as List?) ?? const [])
          .map((e) => (e as num).toInt())
          .toList();
      final got = (user is List)
          ? user.map((e) => (e as num).toInt()).toList()
          : <int>[];
      if (expected.isEmpty || got.length != expected.length) return 0;
      var correct = 0;
      for (var i = 0; i < expected.length; i++) {
        if (got[i] == expected[i]) correct++;
      }
      return correct / expected.length;
    case 'written':
      // Self-mark only: fraction of rubric points the student honestly ticked.
      if (user is! Map || q.rubric.isEmpty) return 0;
      final checked = (user['rubricChecked'] as List?) ?? const [];
      final n = checked.where((e) => e == true).length;
      return (n / q.rubric.length).clamp(0, 1).toDouble();
    default:
      return 0;
  }
}

bool isAnswered(Question q, dynamic user) {
  if (user == null) return false;
  if (user is String) return user.trim().isNotEmpty;
  if (user is List) return user.isNotEmpty;
  if (user is Map) {
    if (q.type == 'written')
      return (user['text']?.toString().trim().isNotEmpty ?? false);
    return user.isNotEmpty;
  }
  return true;
}

// ---------------------------------------------------------------------------
// Scoring
// ---------------------------------------------------------------------------

class ScoreResult {
  final double earned, total; // raw marks
  final Map<String, List<double>> byTopic; // topic -> [earned, total]
  const ScoreResult(this.earned, this.total, this.byTopic);
  double get fraction => total == 0 ? 0 : earned / total;
}

ScoreResult scoreQuestions(
  List<Question> questions,
  Map<String, dynamic> answers,
) {
  var earned = 0.0, total = 0.0;
  final byTopic = <String, List<double>>{};
  for (final q in questions) {
    final e = checkAnswer(q, answers[q.id]) * q.marks;
    earned += e;
    total += q.marks;
    final t = byTopic.putIfAbsent(
      q.topic.isEmpty ? q.chapterId : q.topic,
      () => [0, 0],
    );
    t[0] += e;
    t[1] += q.marks;
  }
  return ScoreResult(earned, total, byTopic);
}

/// GED scaled score estimate: 100–200, pass at 145.
/// This is a linear estimate from mock fraction — the real GED scale is not
/// linear and this must always be labelled an estimate, never a guarantee.
int gedScaledScore(double fraction) =>
    (100 + (fraction.clamp(0, 1) * 100)).round().clamp(100, 200);

bool gedPassEstimate(double fraction) => gedScaledScore(fraction) >= 145;

/// Grade 12 subject marks out of 100 (pass 40). Six subjects total 600.
int g12SubjectMarks(double fraction) => (fraction.clamp(0, 1) * 100).round();

/// Weakest topics first (accuracy ascending), at most [count].
List<MapEntry<String, double>> weakTopics(ScoreResult r, {int count = 3}) {
  final entries =
      r.byTopic.entries
          .map(
            (e) => MapEntry(
              e.key,
              e.value[1] == 0 ? 1.0 : e.value[0] / e.value[1],
            ),
          )
          .where((e) => e.value < 1.0)
          .toList()
        ..sort((a, b) => a.value.compareTo(b.value));
  return entries.take(count).toList();
}

// ---------------------------------------------------------------------------
// Spaced repetition for the wrong-question book: 1 / 3 / 7 / 14 days.
// ---------------------------------------------------------------------------

const srsIntervalsDays = [1, 3, 7, 14];

class WrongEntry {
  String packId, questionId;
  int stage; // index into srsIntervalsDays; >= length means mastered
  int wrongCount;
  DateTime due;
  WrongEntry(
    this.packId,
    this.questionId,
    this.stage,
    this.wrongCount,
    this.due,
  );

  bool get mastered => stage >= srsIntervalsDays.length;
  bool dueOn(DateTime day) =>
      !mastered &&
      !DateTime(
        due.year,
        due.month,
        due.day,
      ).isAfter(DateTime(day.year, day.month, day.day));

  Map<String, dynamic> toJson() => {
    'packId': packId,
    'questionId': questionId,
    'stage': stage,
    'wrongCount': wrongCount,
    'due': due.toIso8601String(),
  };
  factory WrongEntry.fromJson(Map<String, dynamic> j) => WrongEntry(
    j['packId'] as String,
    j['questionId'] as String,
    (j['stage'] as num).toInt(),
    (j['wrongCount'] as num).toInt(),
    DateTime.parse(j['due'] as String),
  );
}

/// A question answered wrong (re)enters at stage 0, due tomorrow.
WrongEntry srsOnWrong(
  String packId,
  String questionId,
  DateTime now, {
  WrongEntry? existing,
}) {
  return WrongEntry(
    packId,
    questionId,
    0,
    (existing?.wrongCount ?? 0) + 1,
    now.add(Duration(days: srsIntervalsDays[0])),
  );
}

/// A correct review advances one stage; after the 14-day stage it is mastered.
WrongEntry srsOnCorrect(WrongEntry e, DateTime now) {
  final next = e.stage + 1;
  final due = next >= srsIntervalsDays.length
      ? now.add(const Duration(days: 3650))
      : now.add(Duration(days: srsIntervalsDays[next]));
  return WrongEntry(e.packId, e.questionId, next, e.wrongCount, due);
}

/// Free-core limits.
const freePracticeLimit = 10; // practice questions per subject
const freeMockLimit = 1; // mock sets per subject

// ---------------------------------------------------------------------------
// Scientific calculator (TI-30XS-style feature set, own implementation):
// + - * / ^ parentheses, implicit multiplication, %, factorial !,
// pi/e constants, sqrt/cbrt/root, log/ln/10^x/e^x, trig + inverse + hyp,
// DEG/RAD angle mode, variables (x y z a b c), ans, data functions
// mean/median/mode/sum/min/max, nCr/nPr. Returns null on any error.
// ---------------------------------------------------------------------------

double? evaluateExpression(
  String input, {
  bool angleDegrees = true,
  Map<String, double> variables = const {},
  double? ans,
}) {
  try {
    final normalized = input
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .replaceAll('π', 'pi')
        .replaceAll('√', 'sqrt')
        .replaceAll('⁻¹', '^-1')
        .replaceAll('²', '^2')
        .replaceAll('³', '^3');
    final p = _CalcParser(normalized, angleDegrees, variables, ans);
    final v = p.parseExpr();
    p.skipSpaces();
    if (!p.atEnd) return null;
    if (v.isNaN || v.isInfinite) return null;
    return v;
  } catch (_) {
    return null;
  }
}

/// Formats a calculator result: integers plain, else up to 10 significant
/// decimals trimmed; very large/small magnitudes in scientific notation.
String formatCalcResult(double v) {
  if (v == 0) return '0';
  final a = v.abs();
  if (a >= 1e12 || a < 1e-9) {
    var s = v.toStringAsExponential(6);
    s = s.replaceAll(RegExp(r'0+e'), 'e').replaceAll('.e', 'e');
    return s.replaceAll('e+', '×10^').replaceAll('e', '×10^');
  }
  if (v == v.roundToDouble() && a < 1e15) return v.toInt().toString();
  var s = v.toStringAsFixed(10);
  s = s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  return s;
}

/// Best rational approximation p/q (q <= [maxDenominator]) for f<>d display,
/// or null when no close fraction exists.
({int numerator, int denominator})? toFraction(
  double v, {
  int maxDenominator = 10000,
}) {
  if (v.isNaN || v.isInfinite) return null;
  final sign = v < 0 ? -1 : 1;
  var x = v.abs();
  var h1 = 1, h2 = 0, k1 = 0, k2 = 1;
  for (var iter = 0; iter < 64; iter++) {
    final a = x.floor();
    final h = a * h1 + h2;
    final k = a * k1 + k2;
    if (k > maxDenominator) break;
    h2 = h1;
    h1 = h;
    k2 = k1;
    k1 = k;
    final frac = x - a;
    if (frac < 1e-12) break;
    x = 1 / frac;
  }
  if (k1 == 0) return null;
  final approx = h1 / k1;
  if ((approx - v.abs()).abs() > 1e-9) return null;
  return (numerator: sign * h1, denominator: k1);
}

class _CalcParser {
  final String s;
  final bool angleDegrees;
  final Map<String, double> variables;
  final double? ans;
  int i = 0;
  _CalcParser(this.s, this.angleDegrees, this.variables, this.ans);
  bool get atEnd => i >= s.length;
  void skipSpaces() {
    while (!atEnd && s[i] == ' ') {
      i++;
    }
  }

  bool _eat(String c) {
    skipSpaces();
    if (!atEnd && s[i] == c) {
      i++;
      return true;
    }
    return false;
  }

  double _toRad(double v) => angleDegrees ? v * math.pi / 180 : v;
  double _fromRad(double v) => angleDegrees ? v * 180 / math.pi : v;

  double parseExpr() {
    var v = _term();
    while (true) {
      if (_eat('+')) {
        v += _term();
      } else if (_eat('-')) {
        v -= _term();
      } else {
        return v;
      }
    }
  }

  double _term() {
    var v = _factor();
    while (true) {
      if (_eat('*')) {
        v *= _factor();
      } else if (_eat('/')) {
        v /= _factor();
      } else if (_startsAtom()) {
        v *= _factor(); // implicit multiplication: 2pi, 3(4), 2sin(30)
      } else {
        return v;
      }
    }
  }

  bool _startsAtom() {
    skipSpaces();
    if (atEnd) return false;
    final c = s[i];
    return c == '(' || RegExp(r'[A-Za-z]').hasMatch(c);
  }

  double _factor() {
    if (_eat('-')) return -_factor();
    if (_eat('+')) return _factor();
    var v = _atom();
    if (_eat('^')) v = math.pow(v, _factor()).toDouble();
    while (true) {
      if (_eat('%')) {
        v = v / 100;
      } else if (_eat('!')) {
        v = _factorial(v);
      } else {
        return v;
      }
    }
  }

  double _factorial(double v) {
    if (v < 0 || v != v.roundToDouble() || v > 170) {
      throw const FormatException('factorial domain');
    }
    var r = 1.0;
    for (var n = 2; n <= v.toInt(); n++) {
      r *= n;
    }
    return r;
  }

  List<double> _args() {
    if (!_eat('(')) throw const FormatException('expected (');
    final args = <double>[parseExpr()];
    while (_eat(',')) {
      args.add(parseExpr());
    }
    if (!_eat(')')) throw const FormatException('missing )');
    return args;
  }

  double _one(List<double> a) {
    if (a.length != 1) throw const FormatException('one argument');
    return a.single;
  }

  double _applyFunction(String name, List<double> a) {
    switch (name) {
      case 'sqrt':
        return math.sqrt(_one(a));
      case 'cbrt':
        final v = _one(a);
        return v < 0
            ? -math.pow(-v, 1 / 3).toDouble()
            : math.pow(v, 1 / 3).toDouble();
      case 'root': // root(n, x) = x^(1/n)
        if (a.length != 2 || a[0] == 0) {
          throw const FormatException('root(n,x)');
        }
        return math.pow(a[1], 1 / a[0]).toDouble();
      case 'log':
        return math.log(_one(a)) / math.ln10;
      case 'ln':
        return math.log(_one(a));
      case 'sin':
        return math.sin(_toRad(_one(a)));
      case 'cos':
        return math.cos(_toRad(_one(a)));
      case 'tan':
        return math.tan(_toRad(_one(a)));
      case 'asin':
        return _fromRad(math.asin(_one(a)));
      case 'acos':
        return _fromRad(math.acos(_one(a)));
      case 'atan':
        return _fromRad(math.atan(_one(a)));
      case 'sinh':
        final v = _one(a);
        return (math.exp(v) - math.exp(-v)) / 2;
      case 'cosh':
        final v = _one(a);
        return (math.exp(v) + math.exp(-v)) / 2;
      case 'tanh':
        final v = _one(a);
        final e = math.exp(2 * v);
        return (e - 1) / (e + 1);
      case 'asinh':
        final v = _one(a);
        return math.log(v + math.sqrt(v * v + 1));
      case 'acosh':
        final v = _one(a);
        return math.log(v + math.sqrt(v * v - 1));
      case 'atanh':
        final v = _one(a);
        return 0.5 * math.log((1 + v) / (1 - v));
      case 'abs':
        return _one(a).abs();
      case 'mean':
        return a.reduce((x, y) => x + y) / a.length;
      case 'sum':
        return a.reduce((x, y) => x + y);
      case 'min':
        return a.reduce(math.min);
      case 'max':
        return a.reduce(math.max);
      case 'median':
        final sorted = [...a]..sort();
        final mid = sorted.length ~/ 2;
        return sorted.length.isOdd
            ? sorted[mid]
            : (sorted[mid - 1] + sorted[mid]) / 2;
      case 'mode':
        final counts = <double, int>{};
        for (final v in a) {
          counts[v] = (counts[v] ?? 0) + 1;
        }
        var best = a.first, bestCount = 0;
        counts.forEach((v, c) {
          if (c > bestCount) {
            best = v;
            bestCount = c;
          }
        });
        return best;
      case 'ncr':
      case 'npr':
        if (a.length != 2) throw const FormatException('nCr(n,r)');
        final n = a[0], r = a[1];
        if (n < 0 || r < 0 || r > n || n != n.roundToDouble()) {
          throw const FormatException('nCr domain');
        }
        final perm = _factorial(n) / _factorial(n - r);
        return name == 'npr' ? perm : perm / _factorial(r);
      default:
        throw FormatException('unknown function $name');
    }
  }

  double _atom() {
    skipSpaces();
    if (_eat('(')) {
      final v = parseExpr();
      if (!_eat(')')) throw const FormatException('missing )');
      return v;
    }
    // Identifier: function, constant, ans, or stored variable.
    if (!atEnd && RegExp(r'[A-Za-z]').hasMatch(s[i])) {
      final start = i;
      while (!atEnd && RegExp(r'[A-Za-z0-9]').hasMatch(s[i])) {
        i++;
      }
      final name = s.substring(start, i).toLowerCase();
      skipSpaces();
      if (!atEnd && s[i] == '(') {
        return _applyFunction(name, _args());
      }
      switch (name) {
        case 'pi':
          return math.pi;
        case 'e':
          return math.e;
        case 'ans':
          if (ans == null) throw const FormatException('no ans yet');
          return ans!;
        default:
          final v = variables[name];
          if (v == null) throw FormatException('unknown variable $name');
          return v;
      }
    }
    final start = i;
    var dot = false;
    while (!atEnd && RegExp(r'[0-9.]').hasMatch(s[i])) {
      if (s[i] == '.') {
        if (dot) throw const FormatException('bad number');
        dot = true;
      }
      i++;
    }
    if (start == i) throw const FormatException('number expected');
    var value = double.parse(s.substring(start, i));
    // Scientific notation typed as 1.2e3 / 1.2e-3 (but not 2e = 2 * e).
    if (!atEnd && (s[i] == 'e' || s[i] == 'E')) {
      var j = i + 1;
      if (j < s.length && (s[j] == '+' || s[j] == '-')) j++;
      if (j < s.length && RegExp(r'[0-9]').hasMatch(s[j])) {
        var k = j;
        while (k < s.length && RegExp(r'[0-9]').hasMatch(s[k])) {
          k++;
        }
        value *= math.pow(10, int.parse(s.substring(i + 1, k))).toDouble();
        i = k;
      }
    }
    return value;
  }
}

// ---------------------------------------------------------------------------
// Streak / study plan helpers
// ---------------------------------------------------------------------------

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

int currentStreak(Set<String> activityDays, DateTime today) {
  var streak = 0;
  var day = DateTime(today.year, today.month, today.day);
  if (!activityDays.contains(dayKey(day))) {
    day = day.subtract(
      const Duration(days: 1),
    ); // streak still alive until end of today
    if (!activityDays.contains(dayKey(day))) return 0;
  }
  while (activityDays.contains(dayKey(day))) {
    streak++;
    day = day.subtract(const Duration(days: 1));
  }
  return streak;
}
