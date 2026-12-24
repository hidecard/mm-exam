/// App state + local JSON persistence + content-pack loading.
///
/// Startup rule (YBS black-screen lesson): runApp immediately, then load
/// state/content asynchronously behind a loading UI. Never await storage
/// before the first frame.
library;

import 'dart:convert';
import 'dart:io' show File;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import 'logic.dart';
import 'pro.dart';
import 'models.dart';
import 'strings.dart';

class Attempt {
  final String packId, subject, track, mockId;
  final double fraction;
  final DateTime at;
  const Attempt(
    this.packId,
    this.subject,
    this.track,
    this.mockId,
    this.fraction,
    this.at,
  );
  Map<String, dynamic> toJson() => {
    'packId': packId,
    'subject': subject,
    'track': track,
    'mockId': mockId,
    'fraction': fraction,
    'at': at.toIso8601String(),
  };
  factory Attempt.fromJson(Map<String, dynamic> j) => Attempt(
    j['packId'] as String,
    j['subject'] as String,
    j['track'] as String,
    j['mockId'] as String,
    (j['fraction'] as num).toDouble(),
    DateTime.parse(j['at'] as String),
  );
}

class AppState extends ChangeNotifier {
  bool loaded = false;
  String? loadError;
  List<ContentPack> packs = [];

  // Settings
  bool langMm = true;
  String track = 'grade12';
  String combination = 'STEAMS 1';
  DateTime? examDate;

  // Progress
  List<Attempt> attempts = [];
  Map<String, WrongEntry> wrongBook = {}; // key: packId/questionId
  Set<String> bookmarks = {};
  Map<String, String> notes = {};
  Set<String> activityDays = {};
  Map<String, QuestionStat> questionStats = {}; // packId/questionId
  LicenceScope licence = LicenceScope.none;
  String? licenceKey;

  final bool _testMode;
  AppState() : _testMode = false;
  AppState.test({List<ContentPack> testPacks = const []}) : _testMode = true {
    packs = testPacks;
    loaded = true;
  }

  S get s => S(langMm);
  bool unlocked(String forTrack) => scopeUnlocks(licence, forTrack);

  ContentPack? packForSubject(String subjectId) {
    for (final p in packs) {
      if (p.subject == subjectId) return p;
    }
    return null;
  }

  List<SubjectInfo> get currentSubjects => track == 'ged'
      ? gedSubjects
      : (g12Combinations[combination] ?? const [])
            .map((id) => g12Subjects[id]!)
            .toList();

  double? bestFraction(String subjectId) {
    double? best;
    for (final a in attempts.where((a) => a.subject == subjectId)) {
      if (best == null || a.fraction > best) best = a.fraction;
    }
    return best;
  }

  int attemptCount(String subjectId) =>
      attempts.where((a) => a.subject == subjectId).length;

  List<WrongEntry> get dueWrong =>
      wrongBook.values.where((e) => e.dueOn(DateTime.now())).toList();

  int get streak => currentStreak(activityDays, DateTime.now());
  bool get studiedToday => activityDays.contains(dayKey(DateTime.now()));

  // --- loading -------------------------------------------------------------
  Future<void> load() async {
    try {
      await _loadContent();
      if (!_testMode) await _loadStateFile();
    } catch (e) {
      loadError = e.toString();
    }
    loaded = true;
    notifyListeners();
  }

  Future<void> _loadContent() async {
    var files = <String>[
      'ged-mathematical-reasoning.json',
      'ged-rla.json',
      'ged-science.json',
      'ged-social-studies.json',
      'grade12-biology.json',
      'grade12-chemistry.json',
      'grade12-economics.json',
      'grade12-english.json',
      'grade12-geography.json',
      'grade12-history.json',
      'grade12-mathematics.json',
      'grade12-myanmar.json',
      'grade12-physics.json',
    ];
    try {
      final indexRaw = await rootBundle.loadString('assets/content/index.json');
      final index = jsonDecode(indexRaw) as Map<String, dynamic>;
      final listed = ((index['packs'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList();
      if (listed.isNotEmpty) files = listed;
    } catch (_) {
      // index.json optional; fall back to the built-in pack list.
    }
    final loadedPacks = <ContentPack>[];
    for (final f in files) {
      try {
        final raw = await rootBundle.loadString('assets/content/$f');
        loadedPacks.add(
          ContentPack.fromJson(jsonDecode(raw) as Map<String, dynamic>),
        );
      } catch (_) {
        // Skip a broken pack rather than failing the whole app.
      }
    }
    packs = loadedPacks;
  }

  Future<File?> _stateFile() async {
    if (kIsWeb) return null;
    try {
      final dir = await getApplicationDocumentsDirectory();
      return File('${dir.path}/mm_exam_state.json');
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadStateFile() async {
    final f = await _stateFile();
    if (f == null || !await f.exists()) return;
    applyBackupJson(await f.readAsString(), notify: false);
  }

  Future<void> save() async {
    notifyListeners();
    if (_testMode) return;
    final f = await _stateFile();
    if (f == null) return;
    try {
      await f.writeAsString(exportBackupJson());
    } catch (_) {
      // Persistence failure must never crash the exam UI.
    }
  }

  // --- backup --------------------------------------------------------------
  String exportBackupJson() => jsonEncode({
    'app': 'mm-exam',
    'version': 1,
    'langMm': langMm,
    'track': track,
    'combination': combination,
    'examDate': examDate?.toIso8601String(),
    'attempts': attempts.map((a) => a.toJson()).toList(),
    'wrongBook': wrongBook.values.map((e) => e.toJson()).toList(),
    'bookmarks': bookmarks.toList(),
    'notes': notes,
    'activityDays': activityDays.toList(),
    'questionStats': questionStats.map((k, v) => MapEntry(k, v.toJson())),
    'licenceKey': licenceKey,
  });

  bool applyBackupJson(String raw, {bool notify = true}) {
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      if (j['app'] != 'mm-exam') return false;
      langMm = j['langMm'] as bool? ?? true;
      track = j['track'] as String? ?? 'grade12';
      combination = j['combination'] as String? ?? 'STEAMS 1';
      examDate = j['examDate'] == null
          ? null
          : DateTime.tryParse(j['examDate'] as String);
      attempts = ((j['attempts'] as List?) ?? const [])
          .map((e) => Attempt.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      wrongBook = {};
      for (final e in ((j['wrongBook'] as List?) ?? const [])) {
        final entry = WrongEntry.fromJson(Map<String, dynamic>.from(e as Map));
        wrongBook['${entry.packId}/${entry.questionId}'] = entry;
      }
      bookmarks = ((j['bookmarks'] as List?) ?? const [])
          .map((e) => e.toString())
          .toSet();
      notes = ((j['notes'] as Map?) ?? const {}).map(
        (k, v) => MapEntry(k.toString(), v.toString()),
      );
      activityDays = ((j['activityDays'] as List?) ?? const [])
          .map((e) => e.toString())
          .toSet();
      questionStats = ((j['questionStats'] as Map?) ?? const {}).map(
        (k, v) => MapEntry(
          k.toString(),
          QuestionStat.fromJson(Map<String, dynamic>.from(v as Map)),
        ),
      );
      licenceKey = j['licenceKey'] as String?;
      licence = licenceKey == null
          ? LicenceScope.none
          : verifyLicenceKey(licenceKey!);
      if (notify) notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  // --- actions -------------------------------------------------------------
  void markStudiedToday() {
    activityDays.add(dayKey(DateTime.now()));
  }

  void _recordStat(ContentPack pack, Question q, double fraction) {
    final key = '${pack.packId}/${q.id}';
    final stat = questionStats.putIfAbsent(key, () => QuestionStat(0, 0));
    stat.seen += 1;
    stat.scoreSum += fraction;
  }

  /// Records a finished mock: attempt, wrong-book updates, streak.
  void recordMock(
    ContentPack pack,
    MockSet mock,
    List<Question> questions,
    Map<String, dynamic> answers,
    ScoreResult result,
  ) {
    attempts.add(
      Attempt(
        pack.packId,
        pack.subject,
        pack.track,
        mock.id,
        result.fraction,
        DateTime.now(),
      ),
    );
    for (final q in questions) {
      final key = '${pack.packId}/${q.id}';
      final fraction = checkAnswer(q, answers[q.id]);
      _recordStat(pack, q, fraction);
      if (fraction < 0.999) {
        wrongBook[key] = srsOnWrong(
          pack.packId,
          q.id,
          DateTime.now(),
          existing: wrongBook[key],
        );
      } else if (wrongBook.containsKey(key)) {
        wrongBook[key] = srsOnCorrect(wrongBook[key]!, DateTime.now());
      }
    }
    markStudiedToday();
    save();
  }

  /// Records one practice/review answer for SRS + streak.
  void recordPracticeAnswer(ContentPack pack, Question q, dynamic answer) {
    final key = '${pack.packId}/${q.id}';
    final fraction = checkAnswer(q, answer);
    _recordStat(pack, q, fraction);
    if (fraction < 0.999) {
      wrongBook[key] = srsOnWrong(
        pack.packId,
        q.id,
        DateTime.now(),
        existing: wrongBook[key],
      );
    } else if (wrongBook.containsKey(key)) {
      wrongBook[key] = srsOnCorrect(wrongBook[key]!, DateTime.now());
    }
    markStudiedToday();
    save();
  }

  bool applyLicenceKey(String key) {
    final scope = verifyLicenceKey(key);
    if (scope == LicenceScope.none) return false; // free core, data untouched
    licence = scope;
    licenceKey = key.trim().toUpperCase();
    save();
    return true;
  }

  void toggleBookmark(String key) {
    bookmarks.contains(key) ? bookmarks.remove(key) : bookmarks.add(key);
    save();
  }

  void setNote(String key, String text) {
    if (text.trim().isEmpty) {
      notes.remove(key);
    } else {
      notes[key] = text;
    }
    save();
  }
}
