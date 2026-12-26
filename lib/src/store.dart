/// App state + local JSON persistence + content-pack loading.
///
/// Startup rule (YBS black-screen lesson): runApp immediately, then load
/// state/content asynchronously behind a loading UI. Never await storage
/// before the first frame.
library;

import 'dart:convert';
import 'dart:io' show File;
import 'dart:math' show Random;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import 'lessons.dart';
import 'logic.dart';
import 'pro.dart';
import 'models.dart';
import 'strings.dart';

class Attempt {
  final String packId, subject, track, mockId;
  final double fraction;
  final DateTime at;

  /// Per-topic marks for this mock: topic -> [earned, total], same shape
  /// as ScoreResult.byTopic (marks-weighted, written partial credit kept).
  /// Empty for attempts saved before this field existed (old JSON has no
  /// 'byTopic' key) — readers must fall back to question stats/wrong book.
  final Map<String, List<double>> byTopic;
  const Attempt(
    this.packId,
    this.subject,
    this.track,
    this.mockId,
    this.fraction,
    this.at, {
    this.byTopic = const {},
  });
  Map<String, dynamic> toJson() => {
    'packId': packId,
    'subject': subject,
    'track': track,
    'mockId': mockId,
    'fraction': fraction,
    'at': at.toIso8601String(),
    // Omitted when empty so pre-byTopic saves stay byte-similar and old
    // app versions simply ignore the key when present.
    if (byTopic.isNotEmpty) 'byTopic': byTopic,
  };
  factory Attempt.fromJson(Map<String, dynamic> j) => Attempt(
    j['packId'] as String,
    j['subject'] as String,
    j['track'] as String,
    j['mockId'] as String,
    (j['fraction'] as num).toDouble(),
    DateTime.parse(j['at'] as String),
    byTopic: _byTopicFromJson(j['byTopic']),
  );

  /// Defensive parse: missing/malformed byTopic (old saves, hand-edited
  /// state) yields an empty map instead of failing the whole state load.
  static Map<String, List<double>> _byTopicFromJson(dynamic raw) {
    if (raw is! Map) return const {};
    final out = <String, List<double>>{};
    for (final entry in raw.entries) {
      final v = entry.value;
      if (v is List && v.length >= 2 && v[0] is num && v[1] is num) {
        final total = (v[1] as num).toDouble();
        if (total <= 0) continue;
        final earned = (v[0] as num).toDouble().clamp(0, total).toDouble();
        out[entry.key.toString()] = [earned, total];
      }
    }
    return out;
  }
}

class AppState extends ChangeNotifier {
  bool loaded = false;
  String? loadError;
  List<ContentPack> packs = [];
  List<LessonPack> lessonPacks = [];
  final Map<String, LessonPack> _embeddedLessons = {};

  // Settings
  bool langMm = true;
  String themeMode = 'system'; // 'system' | 'light' | 'dark'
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
  Set<String> lessonProgress = {}; // packId/lessonId completed
  LicenceScope licence = LicenceScope.none;
  String? licenceKey;

  /// Stable per-install Device code (persisted random ID). Licence keys
  /// are bound to it (1 device = 1 key). Reinstalling generates a new
  /// code and keys must be re-issued; no hardware fingerprinting.
  String deviceCode = '';

  final bool _testMode;
  AppState() : _testMode = false {
    deviceCode = _newDeviceCode();
  }

  static String _newDeviceCode() {
    final random = Random.secure();
    return formatDeviceCode(List<int>.generate(10, (_) => random.nextInt(256)));
  }

  AppState.test({
    List<ContentPack> testPacks = const [],
    List<LessonPack> testLessonPacks = const [],
    String testDeviceCode = 'K7XF-H5CO-KCUW-UIQP',
  }) : _testMode = true {
    deviceCode = testDeviceCode;
    packs = testPacks;
    lessonPacks = testLessonPacks;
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

  LessonPack? lessonPackForSubject(String subjectId) {
    for (final lp in lessonPacks) {
      if (lp.subjectId == subjectId ||
          normalizeSubjectId(lp.track, lp.packId, lp.subjectId) == subjectId) {
        return lp;
      }
    }
    return null;
  }

  bool isLessonDone(LessonPack pack, Lesson lesson) =>
      lessonProgress.contains('${pack.packId}/${lesson.id}');

  int lessonsDone(LessonPack pack) =>
      pack.lessons.where((l) => isLessonDone(pack, l)).length;

  void setLessonDone(LessonPack pack, Lesson lesson, bool done) {
    final key = '${pack.packId}/${lesson.id}';
    done ? lessonProgress.add(key) : lessonProgress.remove(key);
    if (done) markStudiedToday();
    save();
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
      await _loadLessons();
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
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final pack = ContentPack.fromJson(decoded);
        loadedPacks.add(pack);
        // Lessons may also be embedded in the pack under "lessons".
        final embedded = LessonPack.tryParse(
          decoded,
          fallbackPackId: pack.packId,
          fallbackTrack: pack.track,
          fallbackSubjectId: pack.subject,
        );
        if (embedded != null) _embeddedLessons[embedded.subjectId] = embedded;
      } catch (_) {
        // Skip a broken pack rather than failing the whole app.
      }
    }
    packs = loadedPacks;
  }

  /// Loads in-app lessons from assets/lessons/ (see lessons.dart schema).
  /// Missing files are fine — subjects without lessons show an empty state.
  Future<void> _loadLessons() async {
    final found = <String, LessonPack>{..._embeddedLessons};
    var files = packs.map((p) => '${p.packId}.json').toList();
    try {
      final indexRaw = await rootBundle.loadString('assets/lessons/index.json');
      final index = jsonDecode(indexRaw) as Map<String, dynamic>;
      // Accept {"lessons": ["x.json"]} and
      // {"packs": [{"file": "x.json", ...}]} index shapes.
      final listed = <String>[
        for (final e in ((index['lessons'] as List?) ?? const [])) e.toString(),
        for (final e in ((index['packs'] as List?) ?? const []))
          if (e is Map && e['file'] != null) e['file'].toString(),
      ];
      // Union index + built-in names: a stale/partial index must never
      // hide real lesson files that are bundled in the app.
      files = {...files, ...listed}.toList();
    } catch (_) {
      // No lessons index yet; per-pack filenames are tried below.
    }
    for (final f in files) {
      try {
        final raw = await rootBundle.loadString('assets/lessons/$f');
        final packId = f.replaceAll('.json', '');
        final owner = packs.where((p) => p.packId == packId).firstOrNull;
        final lp = LessonPack.tryParse(
          jsonDecode(raw),
          fallbackPackId: packId,
          fallbackTrack: owner?.track,
          fallbackSubjectId: owner?.subject,
        );
        if (lp != null) found[lp.subjectId] = lp;
      } catch (_) {
        // No lesson file for this pack yet.
      }
    }
    lessonPacks = found.values.toList();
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
    decodeStateJson(await f.readAsString(), notify: false);
  }

  Future<void> save() async {
    notifyListeners();
    if (_testMode) return;
    final f = await _stateFile();
    if (f == null) return;
    try {
      await f.writeAsString(encodeStateJson());
    } catch (_) {
      // Persistence failure must never crash the exam UI.
    }
  }

  // --- local persistence (device only) ------------------------------------
  String encodeStateJson() => jsonEncode({
    'app': 'mm-exam',
    'version': 1,
    'langMm': langMm,
    'themeMode': themeMode,
    'track': track,
    'combination': combination,
    'examDate': examDate?.toIso8601String(),
    'attempts': attempts.map((a) => a.toJson()).toList(),
    'wrongBook': wrongBook.values.map((e) => e.toJson()).toList(),
    'bookmarks': bookmarks.toList(),
    'notes': notes,
    'activityDays': activityDays.toList(),
    'questionStats': questionStats.map((k, v) => MapEntry(k, v.toJson())),
    'lessonProgress': lessonProgress.toList(),
    'licenceKey': licenceKey,
    'deviceCode': deviceCode,
  });

  bool decodeStateJson(String raw, {bool notify = true}) {
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      if (j['app'] != 'mm-exam') return false;
      langMm = j['langMm'] as bool? ?? true;
      themeMode = switch (j['themeMode']) {
        'light' => 'light',
        'dark' => 'dark',
        _ => 'system',
      };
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
      lessonProgress = ((j['lessonProgress'] as List?) ?? const [])
          .map((e) => e.toString())
          .toSet();
      final savedDevice = j['deviceCode'] as String?;
      if (savedDevice != null && isValidDeviceCode(savedDevice)) {
        deviceCode = savedDevice;
      }
      licenceKey = j['licenceKey'] as String?;
      licence = licenceKey == null
          ? LicenceScope.none
          : verifyLicenceKey(licenceKey!, deviceCode: deviceCode);
      if (licence == LicenceScope.none) licenceKey = null;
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
        // Deep copy: ScoreResult.byTopic lists must not alias saved state.
        byTopic: {
          for (final e in result.byTopic.entries)
            e.key: List<double>.of(e.value),
        },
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

  /// Applies a device-bound licence key. Invalid / wrong-device keys
  /// leave the user on free core with data untouched.
  LicenceCheck applyLicenceKey(String key) {
    final check = checkLicenceKey(key, deviceCode: deviceCode);
    if (!check.ok) return check;
    licence = check.scope;
    licenceKey = key.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
    save();
    return check;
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
