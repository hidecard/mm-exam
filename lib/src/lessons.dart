/// In-app lessons: models + tolerant JSON parser + gating/search logic.
///
/// LESSON ASSET SCHEMA (v1, defined 2026-12-24 for the content stream):
/// One file per subject pack at `assets/lessons/<packId>.json`, listed in
/// `assets/lessons/index.json` as `{"lessons": ["<packId>.json", ...]}`.
/// A lesson file is:
/// ```json
/// {
///   "packId": "ged-mathematical-reasoning",
///   "track": "ged",                  // "ged" | "grade12"
///   "subjectId": "ged-math",         // catalog id (see models.dart)
///   "version": 1,
///   "lessons": [
///     {
///       "id": "ged-math-lesson-01",  // unique within the pack
///       "chapterId": "math-number",  // must match a question-pack chapter
///       "title": "Integers on the number line",
///       "titleMm": "ကိန်းပြည့်များနှင့် ကိန်းတန်း",
///       "order": 1,                  // sort order within the pack
///       "minutes": 8,                // estimated reading time (optional)
///       "free": false,               // optional; see gating rule below
///       "sections": [                // step-by-step body, in order
///         {"heading": "Step 1", "headingMm": "အဆင့် ၁",
///          "body": "...", "bodyMm": "မြန်မာလို ရှင်းလင်းချက်...",
///          "example": "2 + 3 = 5", "exampleMm": "ဥပမာ ..."}
///       ],
///       "diagram": "triangle",       // optional, see lesson_diagrams.dart
///       "keyPointsMm": ["အဓိကအချက် ၁", "..."],
///       "keyPoints": ["..."],        // optional English mirror
///       "check": {                   // optional mini check question
///         "prompt": "...", "promptMm": "...",
///         "options": ["A", "B", "C", "D"],
///         "answer": 0,               // index into options
///         "explanationMm": "..."
///       }
///     }
///   ]
/// }
/// ```
/// The parser also accepts: lessons embedded in a question pack under a
/// top-level `"lessons"` key, a bare JSON list of lessons, `steps` instead
/// of `sections`, `text`/`content` instead of `body` (and `*Mm` variants),
/// `summary`/`summaryMm` instead of keyPoints, and `checkQuestion` instead
/// of `check`. Missing lesson files are fine: the UI shows an empty state.
///
/// GATING RULE: the first [freeLessonLimit] lessons of each subject (by
/// `order`) are free forever; a lesson with `"free": true` is also free.
/// All other lessons need the Lifetime licence for that lesson's track
/// (GED licence opens GED lessons, Grade 12 licence opens Grade 12
/// lessons, ALL opens both) — same per-track rule as mocks/practice/Pro.
library;

import 'models.dart';

const freeLessonLimit = 50; // free lessons per subject

class LessonSection {
  final String heading, headingMm, body, bodyMm;
  final String? example, exampleMm;
  const LessonSection({
    this.heading = '',
    this.headingMm = '',
    this.body = '',
    this.bodyMm = '',
    this.example,
    this.exampleMm,
  });

  String headingFor(bool mm) =>
      mm && headingMm.isNotEmpty ? headingMm : heading;
  String bodyFor(bool mm) => mm && bodyMm.isNotEmpty ? bodyMm : body;
  String? exampleFor(bool mm) =>
      mm && (exampleMm?.isNotEmpty ?? false) ? exampleMm : example;

  factory LessonSection.fromJson(Map<String, dynamic> j) {
    String pick(List<String> keys) {
      for (final k in keys) {
        final v = j[k];
        if (v != null && v.toString().isNotEmpty) return v.toString();
      }
      return '';
    }

    final example = pick(['example', 'exampleEn']);
    final exampleMm = pick(['exampleMm']);
    return LessonSection(
      heading: pick(['heading', 'title', 'headingEn']),
      headingMm: pick(['headingMm', 'titleMm']),
      body: pick(['body', 'text', 'content', 'bodyEn']),
      bodyMm: pick(['bodyMm', 'textMm', 'contentMm']),
      example: example.isEmpty ? null : example,
      exampleMm: exampleMm.isEmpty ? null : exampleMm,
    );
  }
}

class LessonCheck {
  final String prompt, promptMm, explanationMm;
  final List<String> options;
  final int answer;
  const LessonCheck({
    required this.prompt,
    this.promptMm = '',
    required this.options,
    required this.answer,
    this.explanationMm = '',
  });

  factory LessonCheck.fromJson(Map<String, dynamic> j) => LessonCheck(
    prompt: (j['prompt'] ?? '').toString(),
    promptMm: (j['promptMm'] ?? '').toString(),
    options: ((j['options'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList(),
    answer: (j['answer'] as num?)?.toInt() ?? 0,
    explanationMm: (j['explanationMm'] ?? '').toString(),
  );
}

String? diagramType(dynamic raw) {
  if (raw is Map) {
    final t = raw['type']?.toString().trim() ?? '';
    return t.isEmpty ? null : t;
  }
  final t = raw?.toString().trim() ?? '';
  return t.isEmpty ? null : t;
}

class Lesson {
  final String id, chapterId, title, titleMm;
  final int order;
  final int? minutes;
  final bool free;
  final List<LessonSection> sections;
  final List<String> keyPoints, keyPointsMm;
  final LessonCheck? check;

  /// Optional own-drawn diagram (see lesson_diagrams.dart). JSON is an
  /// object {type, titleMm, titleEn, labels[], values[]} so each lesson's
  /// diagram carries its own labels (v1.5.2); a plain string type from
  /// older packs still parses. Null/absent = no diagram.
  final String? diagram;
  final List<String> diagramLabels;
  final List<num> diagramValues;
  final String? diagramTitleMm;
  final String? diagramTitleEn;
  const Lesson({
    required this.id,
    this.chapterId = '',
    required this.title,
    this.titleMm = '',
    this.order = 0,
    this.minutes,
    this.free = false,
    this.sections = const [],
    this.keyPoints = const [],
    this.keyPointsMm = const [],
    this.check,
    this.diagram,
    this.diagramLabels = const [],
    this.diagramValues = const [],
    this.diagramTitleMm,
    this.diagramTitleEn,
  });

  String titleFor(bool mm) => mm && titleMm.isNotEmpty ? titleMm : title;
  List<String> keyPointsFor(bool mm) =>
      mm && keyPointsMm.isNotEmpty ? keyPointsMm : keyPoints;

  /// Full searchable text (both languages).
  String get searchText => [
    title,
    titleMm,
    for (final s in sections) ...[s.heading, s.headingMm, s.body, s.bodyMm],
    ...keyPoints,
    ...keyPointsMm,
  ].join(' ').toLowerCase();

  factory Lesson.fromJson(Map<String, dynamic> j, {int fallbackOrder = 0}) {
    var sections = <LessonSection>[];
    final rawSections = j['sections'] ?? j['steps'];
    if (rawSections is List) {
      sections = rawSections
          .whereType<Map>()
          .map((e) => LessonSection.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (sections.isEmpty) {
      // Flat body form: bodyMm/body (+ optional example) as one section.
      final bodyMm = (j['bodyMm'] ?? j['textMm'] ?? j['contentMm'] ?? '')
          .toString();
      final body = (j['body'] ?? j['text'] ?? j['content'] ?? '').toString();
      if (bodyMm.isNotEmpty || body.isNotEmpty) {
        sections = [
          LessonSection(
            body: body,
            bodyMm: bodyMm,
            example: j['example']?.toString(),
            exampleMm: j['exampleMm']?.toString(),
          ),
        ];
      }
    }
    List<String> strings(dynamic v) =>
        v is List ? v.map((e) => e.toString()).toList() : const [];
    final rawCheck = j['check'] ?? j['checkQuestion'];
    return Lesson(
      id: (j['id'] ?? '').toString(),
      chapterId: (j['chapterId'] ?? '').toString(),
      title: (j['title'] ?? j['titleEn'] ?? j['titleMm'] ?? '').toString(),
      titleMm: (j['titleMm'] ?? '').toString(),
      order: (j['order'] as num?)?.toInt() ?? fallbackOrder,
      minutes: (j['minutes'] as num?)?.toInt(),
      free: j['free'] == true,
      sections: sections,
      keyPoints: strings(j['keyPoints'] ?? j['summary']),
      keyPointsMm: strings(j['keyPointsMm'] ?? j['summaryMm']),
      check: rawCheck is Map
          ? LessonCheck.fromJson(Map<String, dynamic>.from(rawCheck))
          : null,
      diagram: diagramType(j['diagram']),
      diagramLabels: j['diagram'] is Map
          ? strings((j['diagram'] as Map)['labels'])
          : const [],
      diagramValues: j['diagram'] is Map &&
              (j['diagram'] as Map)['values'] is List
          ? ((j['diagram'] as Map)['values'] as List)
              .whereType<num>()
              .toList()
          : const [],
      diagramTitleMm: j['diagram'] is Map
          ? (j['diagram'] as Map)['titleMm']?.toString()
          : null,
      diagramTitleEn: j['diagram'] is Map
          ? (j['diagram'] as Map)['titleEn']?.toString()
          : null,
    );
  }
}

class LessonPack {
  final String packId, track, subjectId;
  final int version;
  final List<Lesson> lessons; // sorted by order, then id
  const LessonPack({
    required this.packId,
    required this.track,
    required this.subjectId,
    this.version = 1,
    required this.lessons,
  });

  /// Parses a lesson file, a question pack with embedded lessons, or a
  /// bare lesson list wrapped by the caller. Returns null when there are
  /// no usable lessons.
  static LessonPack? tryParse(
    dynamic raw, {
    String? fallbackPackId,
    String? fallbackTrack,
    String? fallbackSubjectId,
  }) {
    try {
      Map<String, dynamic> j;
      if (raw is List) {
        j = {'lessons': raw};
      } else if (raw is Map) {
        j = Map<String, dynamic>.from(raw);
      } else {
        return null;
      }
      final rawLessons = j['lessons'];
      if (rawLessons is! List || rawLessons.isEmpty) return null;
      final lessons = <Lesson>[];
      for (var i = 0; i < rawLessons.length; i++) {
        final e = rawLessons[i];
        if (e is! Map) continue;
        final lesson = Lesson.fromJson(
          Map<String, dynamic>.from(e),
          fallbackOrder: i + 1,
        );
        if (lesson.id.isNotEmpty) lessons.add(lesson);
      }
      if (lessons.isEmpty) return null;
      lessons.sort((a, b) {
        final byOrder = a.order.compareTo(b.order);
        return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
      });
      final packId = (j['packId'] ?? fallbackPackId ?? '').toString();
      var track = (j['track'] ?? fallbackTrack ?? '').toString();
      if (track.isEmpty) {
        track = packId.startsWith('grade12-') ? 'grade12' : 'ged';
      }
      final rawSubject =
          (j['subjectId'] ?? j['subject'] ?? fallbackSubjectId ?? '')
              .toString();
      // Accept catalog ids (ged-math, g12-physics) and packId-style ids
      // (ged-mathematical-reasoning, grade12-physics) alike.
      final subjectId =
          (rawSubject.startsWith('ged-') || rawSubject.startsWith('g12-')) &&
              rawSubject != packId
          ? rawSubject
          : normalizeSubjectId(track, packId, rawSubject);
      return LessonPack(
        packId: packId,
        track: track,
        subjectId: subjectId,
        version: (j['version'] as num?)?.toInt() ?? 1,
        lessons: lessons,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Whether [lesson] at [index] in its subject is open for this user.
bool lessonUnlocked({
  required Lesson lesson,
  required int index,
  required bool trackUnlocked,
}) => trackUnlocked || lesson.free || index < freeLessonLimit;

/// Lessons matching [query] (case-insensitive, both languages).
List<Lesson> searchLessons(List<Lesson> lessons, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return lessons;
  return lessons.where((l) => l.searchText.contains(q)).toList();
}
