/// Pro (Lifetime) feature logic — pure functions, unit-tested.
///
/// Free core stays: 1 mock/subject + 10 practice/subject + basic wrong book,
/// plus the readiness verdict band + weak-topic list (Smith 2026-12-26:
/// verdict band free, weak drill Pro). Pro adds, per unlocked track:
/// weak-topic drill, custom mock builder, mock history + score trend,
/// bookmark review and an exportable progress report. Gating is by licence
/// scope per track; the UI shows a locked upsell card instead of a broken
/// screen for free users.
library;

import 'dart:math' as math;

import 'logic.dart';
import 'models.dart';

/// Per-question practice/mock history, keyed `packId/questionId`.
/// [seen] counts graded answers, [scoreSum] sums answer fractions (0..1).
class QuestionStat {
  int seen;
  double scoreSum;
  QuestionStat(this.seen, this.scoreSum);
  double get accuracy => seen == 0 ? 1 : scoreSum / seen;
  Map<String, dynamic> toJson() => {'seen': seen, 'scoreSum': scoreSum};
  factory QuestionStat.fromJson(Map<String, dynamic> j) => QuestionStat(
    (j['seen'] as num?)?.toInt() ?? 0,
    (j['scoreSum'] as num?)?.toDouble() ?? 0,
  );
}

/// Topic accuracy for one pack from question stats.
/// Returns topic -> [earned, seen] for topics with at least one graded answer.
Map<String, List<double>> topicAccuracy(
  ContentPack pack,
  Map<String, QuestionStat> stats,
) {
  final out = <String, List<double>>{};
  for (final q in pack.questions) {
    final stat = stats['${pack.packId}/${q.id}'];
    if (stat == null || stat.seen == 0) continue;
    final topic = q.topic.isEmpty ? q.chapterId : q.topic;
    final entry = out.putIfAbsent(topic, () => [0, 0]);
    entry[0] += stat.scoreSum;
    entry[1] += stat.seen;
  }
  return out;
}

/// Weakest topics first (accuracy ascending, more evidence breaks ties).
List<MapEntry<String, double>> weakestTopics(
  ContentPack pack,
  Map<String, QuestionStat> stats, {
  int count = 5,
}) {
  final entries =
      topicAccuracy(pack, stats).entries
          .map(
            (e) => MapEntry(
              e.key,
              e.value[1] == 0 ? 1.0 : e.value[0] / e.value[1],
            ),
          )
          .toList()
        ..sort((a, b) => a.value.compareTo(b.value));
  return entries.take(count).toList();
}

/// Weak-topic drill set: questions from the weakest topics first, preferring
/// questions the student has actually got wrong, then unseen ones in those
/// topics. Deterministic for a given [seed] (stable within a day/session).
/// Falls back to wrong-book questions, then to a plain sample, so the drill
/// is never empty when the pack has questions.
List<Question> weakTopicDrill(
  ContentPack pack,
  Map<String, QuestionStat> stats, {
  int count = 15,
  int seed = 0,
}) {
  if (pack.questions.isEmpty) return const [];
  final random = math.Random(seed);
  final weak = weakestTopics(pack, stats, count: 5).map((e) => e.key).toList();
  final rank = {for (var i = 0; i < weak.length; i++) weak[i]: i};

  double questionScore(Question q) {
    final stat = stats['${pack.packId}/${q.id}'];
    final topic = q.topic.isEmpty ? q.chapterId : q.topic;
    final topicRank = rank[topic] ?? 99;
    // Lower is drilled earlier: weak topic, then low personal accuracy,
    // unseen questions sit in the middle of their topic.
    final accuracy = (stat == null || stat.seen == 0) ? 0.5 : stat.accuracy;
    return topicRank * 10 + accuracy + random.nextDouble() * 0.01;
  }

  final sorted = List<Question>.of(pack.questions)
    ..sort((a, b) => questionScore(a).compareTo(questionScore(b)));
  return sorted.take(math.min(count, sorted.length)).toList();
}

/// Drill set for ONE weak topic (tapped on the results screen).
/// Exact-topic questions first (wrong ones before unseen), then other
/// questions from the same chapter(s) — most topics have only 1–2 questions
/// in the pack, so chapter fill is what makes the drill useful — then the
/// rest of the pack by personal accuracy. Never empty if the pack has
/// questions, so the tap always lands on a real practice session.
List<Question> topicDrillQuestions(
  ContentPack pack,
  String topic,
  Map<String, QuestionStat> stats, {
  int count = 15,
  int seed = 0,
}) {
  if (pack.questions.isEmpty) return const [];
  final random = math.Random(seed);
  final chapterIds = pack.questions
      .where((q) => (q.topic.isEmpty ? q.chapterId : q.topic) == topic)
      .map((q) => q.chapterId)
      .toSet();

  double questionScore(Question q) {
    final stat = stats['${pack.packId}/${q.id}'];
    final accuracy = (stat == null || stat.seen == 0) ? 0.5 : stat.accuracy;
    final tier = (q.topic.isEmpty ? q.chapterId : q.topic) == topic
        ? 0
        : chapterIds.contains(q.chapterId)
        ? 1
        : 2;
    return tier * 10 + accuracy + random.nextDouble() * 0.01;
  }

  final sorted = List<Question>.of(pack.questions)
    ..sort((a, b) => questionScore(a).compareTo(questionScore(b)));
  return sorted.take(math.min(count, sorted.length)).toList();
}

/// Burmese chapter label for a topic, for UI where the topic itself is an
/// English content label. Null when the topic is not in the pack.
Chapter? chapterForTopic(ContentPack pack, String topic) {
  for (final q in pack.questions) {
    if ((q.topic.isEmpty ? q.chapterId : q.topic) == topic) {
      for (final ch in pack.chapters) {
        if (ch.id == q.chapterId) return ch;
      }
      return null;
    }
  }
  return null;
}

/// Custom mock builder: sample [count] questions from chosen chapters
/// (empty [chapterIds] = whole pack), deterministic for [seed].
List<Question> customMockQuestions(
  ContentPack pack, {
  Set<String> chapterIds = const {},
  int count = 20,
  int seed = 0,
}) {
  final pool = chapterIds.isEmpty
      ? List<Question>.of(pack.questions)
      : pack.questions.where((q) => chapterIds.contains(q.chapterId)).toList();
  pool.shuffle(math.Random(seed));
  return pool.take(math.min(count, pool.length)).toList();
}

/// Readiness estimate for one subject from mock attempt fractions
/// (chronological). Recent attempts weigh more. Null = no attempts yet.
/// Always present as an estimate, never a pass guarantee.
class Readiness {
  final double fraction; // weighted recent performance 0..1
  final int attempts;
  final double trend; // last minus first-half average, -1..1
  const Readiness(this.fraction, this.attempts, this.trend);

  /// Coarse band for UI: 0 not ready, 1 building, 2 near pass, 3 ready-ish.
  int get band => readinessBandForFraction(fraction);
}

/// Band thresholds on a readiness fraction (single source of truth):
/// <0.35 not ready, <0.45 building, <0.60 near pass, >=0.60 ready-ish.
/// Note GED pass (145/200) sits at fraction 0.45, Grade 12 pass (40/100)
/// at 0.40 — band 2 therefore starts below the GED pass line on purpose:
/// "near" must not read as "passed".
int readinessBandForFraction(double fraction) => fraction < 0.35
    ? 0
    : fraction < 0.45
    ? 1
    : fraction < 0.6
    ? 2
    : 3;

/// Pass line as a fraction, for bar markers: GED 145 = 0.45 of the
/// 100..200 estimate scale, Grade 12 40/100 = 0.40.
double passFractionForTrack(String track) => track == 'ged' ? 0.45 : 0.40;

/// Weakest topics from mock history: aggregates Attempt.byTopic maps
/// (chronological, topic -> [earned, total] marks) with the same recency
/// weighting as [readinessEstimate] (newest attempt weighs most), so a
/// topic the student has since fixed stops topping the list. Returns
/// topic -> weighted accuracy, weakest first, perfect topics excluded.
/// Empty when no attempt carries byTopic (pre-migration history).
List<MapEntry<String, double>> historyWeakTopics(
  List<Map<String, List<double>>> attemptByTopics, {
  int count = 3,
}) {
  final earned = <String, double>{};
  final total = <String, double>{};
  for (var i = 0; i < attemptByTopics.length; i++) {
    final weight = math.pow(1.5, i).toDouble();
    for (final e in attemptByTopics[i].entries) {
      if (e.value.length < 2 || e.value[1] <= 0) continue;
      earned[e.key] = (earned[e.key] ?? 0) + e.value[0] * weight;
      total[e.key] = (total[e.key] ?? 0) + e.value[1] * weight;
    }
  }
  final entries =
      total.entries
          .map((e) => MapEntry(e.key, (earned[e.key] ?? 0) / e.value))
          .where((e) => e.value < 1.0)
          .toList()
        ..sort((a, b) {
          final byAccuracy = a.value.compareTo(b.value);
          // More evidence first on ties (same rule as weakestTopics intent).
          return byAccuracy != 0
              ? byAccuracy
              : (total[b.key] ?? 0).compareTo(total[a.key] ?? 0);
        });
  return entries.take(count).toList();
}

/// Weak-topic list for the verdict screen, best evidence first:
/// 1. mock-history byTopic ([historyWeakTopics]) once attempts carry it;
/// 2. per-question stats ([weakestTopics]) — covers pre-migration
///    attempts, since stats were always recorded;
/// 3. wrong-book topics (accuracy shown as 0 evidence of mastery: the
///    question is in the book because it was answered wrong).
/// [wrongQuestionIds] are question ids of this pack in the wrong book.
List<MapEntry<String, double>> verdictWeakTopics(
  ContentPack pack,
  List<Map<String, List<double>>> attemptByTopics,
  Map<String, QuestionStat> stats, {
  Set<String> wrongQuestionIds = const {},
  int count = 3,
}) {
  final fromHistory = historyWeakTopics(attemptByTopics, count: count);
  if (fromHistory.isNotEmpty) return fromHistory;
  final fromStats = weakestTopics(pack, stats, count: count)
      .where((e) => e.value < 1.0)
      .toList();
  if (fromStats.isNotEmpty) return fromStats;
  final wrongTopics = <String>{};
  for (final q in pack.questions) {
    if (wrongQuestionIds.contains(q.id)) {
      wrongTopics.add(q.topic.isEmpty ? q.chapterId : q.topic);
    }
  }
  return wrongTopics.take(count).map((t) => MapEntry(t, 0.0)).toList();
}

Readiness? readinessEstimate(List<double> attemptFractions) {
  if (attemptFractions.isEmpty) return null;
  var weightSum = 0.0, weighted = 0.0;
  for (var i = 0; i < attemptFractions.length; i++) {
    final weight = math.pow(1.5, i).toDouble(); // newest weighs most
    weighted += attemptFractions[i].clamp(0, 1) * weight;
    weightSum += weight;
  }
  final fraction = weighted / weightSum;
  double trend = 0;
  if (attemptFractions.length >= 2) {
    final half = attemptFractions.length ~/ 2;
    final firstAvg = attemptFractions.take(half).reduce((a, b) => a + b) / half;
    final lastAvg =
        attemptFractions.skip(half).reduce((a, b) => a + b) /
        (attemptFractions.length - half);
    trend = lastAvg - firstAvg;
  }
  return Readiness(fraction, attemptFractions.length, trend);
}

/// Bookmarked questions for packs of one track, grouped by pack.
/// Returns pack -> questions, only packs with at least one bookmark.
Map<ContentPack, List<Question>> bookmarkedQuestions(
  List<ContentPack> packs,
  Set<String> bookmarks,
  String track,
) {
  final out = <ContentPack, List<Question>>{};
  for (final pack in packs.where((p) => p.track == track)) {
    final questions = pack.questions
        .where((q) => bookmarks.contains('${pack.packId}/${q.id}'))
        .toList();
    if (questions.isNotEmpty) out[pack] = questions;
  }
  return out;
}

/// Plain-text progress report the student can copy/share (teacher/parent).
/// [subjectLines] are pre-formatted by the caller (needs subject names).
String progressReportText({
  required bool mm,
  required String trackLabel,
  required int streakDays,
  required int totalAttempts,
  required int wrongDue,
  required int wrongTotal,
  required List<String> subjectLines,
  required DateTime date,
}) {
  final b = StringBuffer();
  b.writeln(mm ? 'Mm Exam တိုးတက်မှု အစီရင်ခံစာ' : 'Mm Exam progress report');
  b.writeln('${dayKey(date)} · $trackLabel');
  b.writeln(
    mm
        ? 'ဆက်တိုက်လေ့လာရက်: $streakDays ရက် · Mock ဖြေပြီး: $totalAttempts ကြိမ်'
        : 'Streak: $streakDays days · Mocks finished: $totalAttempts',
  );
  b.writeln(
    mm
        ? 'အမှားစာအုပ်: ဒီနေ့ ပြန်လေ့ကျင့်ရမည် $wrongDue ခု / စုစုပေါင်း $wrongTotal ခု'
        : 'Wrong book: $wrongDue due today / $wrongTotal total',
  );
  for (final line in subjectLines) {
    b.writeln('- $line');
  }
  b.writeln(
    mm
        ? '(ရမှတ်များသည် mock ကနေ ခန့်မှန်းထားခြင်းသာ ဖြစ်ပြီး အောင်မယ်လို့ အာမခံချက် မဟုတ်ပါ)'
        : '(Scores are estimates from mocks, not a guarantee of passing)',
  );
  b.write('https://www.atuthin.com/');
  return b.toString();
}
