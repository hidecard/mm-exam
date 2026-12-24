/// Content-pack models. Schema documented in docs/CONTENT_SCHEMA.md.
library;

class Chapter {
  final String id, title, titleMm;
  const Chapter(this.id, this.title, this.titleMm);
  factory Chapter.fromJson(Map<String, dynamic> j) => Chapter(
    j['id'] as String,
    (j['title'] ?? '') as String,
    (j['titleMm'] ?? j['title'] ?? '') as String,
  );
}

class Question {
  final String id, chapterId, topic, type, prompt;
  final String? promptMm, passage, modelAnswer, lessonUrl;
  final int difficulty;
  final List<String> options;
  final dynamic answer;
  final List<String> acceptedVariants;
  final double? tolerance;
  final List<List<String>> pairs; // [left, right]
  final List<String> rubric;
  final String explanationMm;
  final double marks;

  const Question({
    required this.id,
    required this.chapterId,
    required this.topic,
    required this.type,
    required this.prompt,
    this.promptMm,
    this.passage,
    this.modelAnswer,
    this.lessonUrl,
    this.difficulty = 1,
    this.options = const [],
    this.answer,
    this.acceptedVariants = const [],
    this.tolerance,
    this.pairs = const [],
    this.rubric = const [],
    this.explanationMm = '',
    this.marks = 1,
  });

  bool get isWritten => type == 'written';

  factory Question.fromJson(
    Map<String, dynamic> j, {
    String? inheritedPassage,
  }) {
    final type = (j['type'] ?? 'mcq_single') as String;
    var options = ((j['options'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList();
    if (type == 'true_false' && options.isEmpty) options = ['True', 'False'];
    final pairs = <List<String>>[];
    for (final p in ((j['pairs'] as List?) ?? const [])) {
      if (p is Map) {
        pairs.add([
          (p['left'] ?? '').toString(),
          (p['right'] ?? '').toString(),
        ]);
      } else if (p is List && p.length >= 2) {
        pairs.add([p[0].toString(), p[1].toString()]);
      }
    }
    return Question(
      id: j['id'] as String,
      chapterId: (j['chapterId'] ?? '') as String,
      topic: (j['topic'] ?? '') as String,
      type: type,
      prompt: (j['prompt'] ?? '') as String,
      promptMm: j['promptMm'] as String?,
      passage: (j['passage'] as String?) ?? inheritedPassage,
      modelAnswer: j['modelAnswer'] as String?,
      lessonUrl: j['lessonUrl'] as String?,
      difficulty: (j['difficulty'] as num?)?.toInt() ?? 1,
      options: options,
      answer: j['answer'],
      acceptedVariants: ((j['acceptedVariants'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      tolerance: (j['tolerance'] as num?)?.toDouble(),
      pairs: pairs,
      rubric: ((j['rubric'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      explanationMm: (j['explanationMm'] ?? '') as String,
      marks: (j['marks'] as num?)?.toDouble() ?? (type == 'written' ? 5 : 1),
    );
  }
}

class MockSet {
  final String id, title;
  final int durationMinutes;
  final List<String> questionIds;
  const MockSet(this.id, this.title, this.durationMinutes, this.questionIds);
  factory MockSet.fromJson(Map<String, dynamic> j) => MockSet(
    j['id'] as String,
    (j['title'] ?? j['id']) as String,
    (j['durationMinutes'] as num?)?.toInt() ?? 60,
    ((j['questionIds'] as List?) ?? const []).map((e) => e.toString()).toList(),
  );
}

class ContentPack {
  final String packId, track, subject, subjectMm;
  final int version;
  final List<Chapter> chapters;
  final List<Question> questions;
  final List<MockSet> mocks;
  const ContentPack({
    required this.packId,
    required this.track,
    required this.subject,
    required this.subjectMm,
    required this.version,
    required this.chapters,
    required this.questions,
    required this.mocks,
  });

  Question? questionById(String id) {
    for (final q in questions) {
      if (q.id == id) return q;
    }
    return null;
  }

  factory ContentPack.fromJson(Map<String, dynamic> j) {
    final questions = <Question>[];
    for (final raw in ((j['questions'] as List?) ?? const [])) {
      final qj = Map<String, dynamic>.from(raw as Map);
      if (qj['type'] == 'passage_set' && qj['subQuestions'] is List) {
        // Expand a passage set into individual questions sharing the passage.
        for (final sub in (qj['subQuestions'] as List)) {
          final sj = Map<String, dynamic>.from(sub as Map);
          sj['chapterId'] ??= qj['chapterId'];
          sj['topic'] ??= qj['topic'];
          sj['explanationMm'] ??= qj['explanationMm'];
          questions.add(
            Question.fromJson(sj, inheritedPassage: qj['passage'] as String?),
          );
        }
      } else {
        questions.add(Question.fromJson(qj));
      }
    }
    return ContentPack(
      packId: (j['packId'] ?? '') as String,
      track: (j['track'] ?? '') as String,
      subject: normalizeSubjectId(
        (j['track'] ?? '') as String,
        (j['packId'] ?? '') as String,
        (j['subject'] ?? '') as String,
      ),
      subjectMm: (j['subjectMm'] ?? j['subject'] ?? '') as String,
      version: (j['version'] as num?)?.toInt() ?? 1,
      chapters: ((j['chapters'] as List?) ?? const [])
          .map((e) => Chapter.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      questions: questions,
      mocks: ((j['mocks'] as List?) ?? const [])
          .map((e) => MockSet.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

/// Subject catalog (exam structure). Content packs attach by [id].
class SubjectInfo {
  final String id, track, title, titleMm;
  final int examMinutes;
  const SubjectInfo(
    this.id,
    this.track,
    this.title,
    this.titleMm,
    this.examMinutes,
  );
  String name(bool mm) => mm ? titleMm : title;
}

const gedSubjects = <SubjectInfo>[
  SubjectInfo('ged-math', 'ged', 'Mathematical Reasoning', 'GED သင်္ချာ', 115),
  SubjectInfo(
    'ged-rla',
    'ged',
    'Reasoning Through Language Arts',
    'GED RLA (အင်္ဂလိပ်စာ)',
    150,
  ),
  SubjectInfo('ged-science', 'ged', 'Science', 'GED သိပ္ပံ', 90),
  SubjectInfo('ged-social', 'ged', 'Social Studies', 'GED လူမှုရေးဘာသာ', 70),
];

const g12Subjects = <String, SubjectInfo>{
  'g12-myanmar': SubjectInfo(
    'g12-myanmar',
    'grade12',
    'Myanmar',
    'မြန်မာစာ',
    180,
  ),
  'g12-english': SubjectInfo(
    'g12-english',
    'grade12',
    'English',
    'အင်္ဂလိပ်စာ',
    180,
  ),
  'g12-mathematics': SubjectInfo(
    'g12-mathematics',
    'grade12',
    'Mathematics',
    'သင်္ချာ',
    180,
  ),
  'g12-chemistry': SubjectInfo(
    'g12-chemistry',
    'grade12',
    'Chemistry',
    'ဓာတုဗေဒ',
    180,
  ),
  'g12-physics': SubjectInfo(
    'g12-physics',
    'grade12',
    'Physics',
    'ရူပဗေဒ',
    180,
  ),
  'g12-biology': SubjectInfo(
    'g12-biology',
    'grade12',
    'Biology',
    'ဇီဝဗေဒ',
    180,
  ),
  'g12-economics': SubjectInfo(
    'g12-economics',
    'grade12',
    'Economics',
    'ဘောဂဗေဒ',
    180,
  ),
  'g12-history': SubjectInfo(
    'g12-history',
    'grade12',
    'History',
    'သမိုင်း',
    180,
  ),
  'g12-geography': SubjectInfo(
    'g12-geography',
    'grade12',
    'Geography',
    'ပထဝီဝင်',
    180,
  ),
  'g12-optional-myanmar': SubjectInfo(
    'g12-optional-myanmar',
    'grade12',
    'Optional Myanmar',
    'မြန်မာစာ (ရွေးချယ်)',
    180,
  ),
  'g12-social-science': SubjectInfo(
    'g12-social-science',
    'grade12',
    'Social Science',
    'လူမှုသိပ္ပံ',
    180,
  ),
};

/// Grade 12 combinations: compulsory 3 + elective 3.
/// NOTE: STAMS 1 elective set differs between sources — verify against the
/// official announcement before launch (see plan §2/§8).
const g12Combinations = <String, List<String>>{
  'STEAMS 1': [
    'g12-myanmar',
    'g12-english',
    'g12-mathematics',
    'g12-chemistry',
    'g12-physics',
    'g12-biology',
  ],
  'STEAMS 2': [
    'g12-myanmar',
    'g12-english',
    'g12-mathematics',
    'g12-chemistry',
    'g12-physics',
    'g12-economics',
  ],
  'STAMS 1': [
    'g12-myanmar',
    'g12-english',
    'g12-mathematics',
    'g12-history',
    'g12-geography',
    'g12-economics',
  ],
  'STAMS 2': [
    'g12-myanmar',
    'g12-english',
    'g12-mathematics',
    'g12-optional-myanmar',
    'g12-economics',
    'g12-social-science',
  ],
};

/// Subjects where an on-screen calculator + formula sheet are allowed in GED.
const gedCalculatorSubjects = {'ged-math', 'ged-science', 'ged-social'};

/// Maps a pack's subject/packId to the catalog subject id used by the UI.
/// Content packs may carry a display name in `subject` (e.g. "Mathematics")
/// and a descriptive packId (e.g. "grade12-mathematics"); both are accepted.
String normalizeSubjectId(String track, String packId, String subject) {
  const byPackId = {
    'ged-mathematical-reasoning': 'ged-math',
    'ged-math': 'ged-math',
    'ged-rla': 'ged-rla',
    'ged-science': 'ged-science',
    'ged-social-studies': 'ged-social',
    'ged-social': 'ged-social',
  };
  if (byPackId.containsKey(packId)) return byPackId[packId]!;
  if (packId.startsWith('grade12-')) return 'g12-${packId.substring(8)}';
  if (subject.startsWith('ged-') || subject.startsWith('g12-')) return subject;
  final slug = subject.toLowerCase().replaceAll(RegExp(r'[^a-z]+'), '-');
  return track == 'ged' ? 'ged-$slug' : 'g12-$slug';
}

/// AtuThin course slugs per subject, verified against the live sitemap
/// (https://www.atuthin.com/sitemap-1.xml, checked 2026-12-24):
/// ged-math, ged-rla, ged-science, ged-social, g12-myanmar, g12-english,
/// g12-math, g12-physics, g12-chemistry, g12-biology, g12-economics,
/// g12-geography, g12-history. Subjects without a course fall back to root.
const atuthinCourseSlug = <String, String>{
  'ged-math': 'ged-math',
  'ged-rla': 'ged-rla',
  'ged-science': 'ged-science',
  'ged-social': 'ged-social',
  'g12-myanmar': 'g12-myanmar',
  'g12-english': 'g12-english',
  'g12-mathematics': 'g12-math',
  'g12-physics': 'g12-physics',
  'g12-chemistry': 'g12-chemistry',
  'g12-biology': 'g12-biology',
  'g12-economics': 'g12-economics',
  'g12-geography': 'g12-geography',
  'g12-history': 'g12-history',
};

String subjectLessonUrl(String subjectId) {
  final slug = atuthinCourseSlug[subjectId];
  return slug == null
      ? 'https://www.atuthin.com/'
      : 'https://www.atuthin.com/$slug/';
}

/// Lesson link for a question: a real deep link in the content pack wins;
/// the old root-only placeholder is upgraded to the subject course page.
String effectiveLessonUrl(ContentPack pack, Question q) {
  final url = q.lessonUrl;
  if (url != null &&
      url.isNotEmpty &&
      url != 'https://www.atuthin.com/' &&
      url != 'https://www.atuthin.com') {
    return url;
  }
  return subjectLessonUrl(pack.subject);
}
