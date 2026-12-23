/// Pure logic: answer checking, scoring, spaced repetition, licence
/// placeholder verification, calculator. All unit-tested in test/.
library;

import 'dart:math' as math;
import 'models.dart';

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
  final got = user is num ? user.toDouble() : double.tryParse(user.toString().replaceAll(',', ''));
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
      return (user is num && expected is num && user.toInt() == expected.toInt()) ? 1 : 0;
    case 'mcq_multi':
      final expected = ((q.answer as List?) ?? const []).map((e) => (e as num).toInt()).toSet();
      final got = (user is List) ? user.map((e) => (e as num).toInt()).toSet() : <int>{};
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
      final expected = ((q.answer as List?) ?? const []).map((e) => (e as num).toInt()).toList();
      final got = (user is List) ? user.map((e) => (e as num).toInt()).toList() : <int>[];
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
    if (q.type == 'written') return (user['text']?.toString().trim().isNotEmpty ?? false);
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

ScoreResult scoreQuestions(List<Question> questions, Map<String, dynamic> answers) {
  var earned = 0.0, total = 0.0;
  final byTopic = <String, List<double>>{};
  for (final q in questions) {
    final e = checkAnswer(q, answers[q.id]) * q.marks;
    earned += e;
    total += q.marks;
    final t = byTopic.putIfAbsent(q.topic.isEmpty ? q.chapterId : q.topic, () => [0, 0]);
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
  final entries = r.byTopic.entries
      .map((e) => MapEntry(e.key, e.value[1] == 0 ? 1.0 : e.value[0] / e.value[1]))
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
  WrongEntry(this.packId, this.questionId, this.stage, this.wrongCount, this.due);

  bool get mastered => stage >= srsIntervalsDays.length;
  bool dueOn(DateTime day) =>
      !mastered && !DateTime(due.year, due.month, due.day).isAfter(DateTime(day.year, day.month, day.day));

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
WrongEntry srsOnWrong(String packId, String questionId, DateTime now, {WrongEntry? existing}) {
  return WrongEntry(packId, questionId, 0, (existing?.wrongCount ?? 0) + 1,
      now.add(Duration(days: srsIntervalsDays[0])));
}

/// A correct review advances one stage; after the 14-day stage it is mastered.
WrongEntry srsOnCorrect(WrongEntry e, DateTime now) {
  final next = e.stage + 1;
  final due = next >= srsIntervalsDays.length
      ? now.add(const Duration(days: 3650))
      : now.add(Duration(days: srsIntervalsDays[next]));
  return WrongEntry(e.packId, e.questionId, next, e.wrongCount, due);
}

// ---------------------------------------------------------------------------
// Licence — PLACEHOLDER verifier.
// TODO(production): replace with Ed25519 signed licence keys (same approach
// as DB Studio: private key held offline by Smith, public key in app,
// no phone-home). The checksum below is NOT secure and must not be sold
// against. Key format: MMEXAM-<GED|G12|ALL>-<6 chars>-<check char>
// Invalid key => free core, user data untouched.
// ---------------------------------------------------------------------------

enum LicenceScope { none, ged, grade12, all }

const _keyAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

String _licenceCheckChar(String body) {
  var sum = 0;
  for (final c in body.codeUnits) {
    sum = (sum * 31 + c) % 9973;
  }
  return _keyAlphabet[sum % _keyAlphabet.length];
}

/// Builds a placeholder key (for tests / manual issuing until Ed25519 lands).
String makePlaceholderLicenceKey(LicenceScope scope, String serial) {
  final tag = switch (scope) {
    LicenceScope.ged => 'GED',
    LicenceScope.grade12 => 'G12',
    LicenceScope.all => 'ALL',
    LicenceScope.none => 'NON',
  };
  final body = 'MMEXAM-$tag-${serial.toUpperCase()}';
  return '$body-${_licenceCheckChar(body)}';
}

LicenceScope verifyLicenceKey(String key) {
  final k = key.trim().toUpperCase();
  final parts = k.split('-');
  if (parts.length != 4 || parts[0] != 'MMEXAM') return LicenceScope.none;
  final body = parts.sublist(0, 3).join('-');
  if (parts[3] != _licenceCheckChar(body)) return LicenceScope.none;
  return switch (parts[1]) {
    'GED' => LicenceScope.ged,
    'G12' => LicenceScope.grade12,
    'ALL' => LicenceScope.all,
    _ => LicenceScope.none,
  };
}

bool scopeUnlocks(LicenceScope scope, String track) =>
    scope == LicenceScope.all ||
    (scope == LicenceScope.ged && track == 'ged') ||
    (scope == LicenceScope.grade12 && track == 'grade12');

/// Free-core limits.
const freePracticeLimit = 10; // practice questions per subject
const freeMockLimit = 1; // mock sets per subject

// ---------------------------------------------------------------------------
// Calculator: + - * / ^ parentheses, sqrt(), %, unary minus.
// ---------------------------------------------------------------------------

double? evaluateExpression(String input) {
  try {
    final p = _CalcParser(input.replaceAll('×', '*').replaceAll('÷', '/').replaceAll('−', '-'));
    final v = p.parseExpr();
    p.skipSpaces();
    if (!p.atEnd) return null;
    if (v.isNaN || v.isInfinite) return null;
    return v;
  } catch (_) {
    return null;
  }
}

class _CalcParser {
  final String s;
  int i = 0;
  _CalcParser(this.s);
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
      } else {
        return v;
      }
    }
  }

  double _factor() {
    var v = _unary();
    if (_eat('^')) v = math.pow(v, _factor()).toDouble();
    if (_eat('%')) v = v / 100;
    return v;
  }

  double _unary() {
    if (_eat('-')) return -_unary();
    if (_eat('+')) return _unary();
    return _atom();
  }

  double _atom() {
    skipSpaces();
    if (_eat('(')) {
      final v = parseExpr();
      if (!_eat(')')) throw const FormatException('missing )');
      return v;
    }
    if (s.startsWith('sqrt', i)) {
      i += 4;
      if (!_eat('(')) throw const FormatException('sqrt(');
      final v = parseExpr();
      if (!_eat(')')) throw const FormatException('missing )');
      return math.sqrt(v);
    }
    final start = i;
    while (!atEnd && RegExp(r'[0-9.]').hasMatch(s[i])) {
      i++;
    }
    if (start == i) throw const FormatException('number expected');
    return double.parse(s.substring(start, i));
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
    day = day.subtract(const Duration(days: 1)); // streak still alive until end of today
    if (!activityDays.contains(dayKey(day))) return 0;
  }
  while (activityDays.contains(dayKey(day))) {
    streak++;
    day = day.subtract(const Duration(days: 1));
  }
  return streak;
}
