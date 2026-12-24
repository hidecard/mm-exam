# Content pack schema (as implemented)

Packs are JSON files in `assets/content/`. `assets/content/index.json` lists
the pack files to load:

```json
{"packs": ["ged-rla.json", "grade12-mathematics.json"]}
```

To add a pack: copy the JSON file into `assets/content/`, add its filename to
`index.json`. The `assets/content/` directory is already declared in
`pubspec.yaml`, so no pubspec change is needed. A broken pack file is skipped
at load time instead of failing the app.

## Pack

```json
{
  "packId": "grade12-mathematics",
  "track": "grade12",
  "subject": "Mathematics",
  "subjectMm": "သင်္ချာ",
  "version": 1,
  "chapters": [{"id": "functions", "title": "Functions", "titleMm": "ဖန်ရှင်"}],
  "questions": [ ... ],
  "mocks": [{"id": "m1", "title": "Mock 1", "durationMinutes": 180, "questionIds": ["q1", "q2"]}]
}
```

- `track`: `"ged"` or `"grade12"`.
- `subject`: display name **or** catalog id. The loader normalizes to a
  catalog subject id (`ged-math`, `ged-rla`, `ged-science`, `ged-social`,
  `g12-myanmar`, `g12-english`, `g12-mathematics`, `g12-chemistry`,
  `g12-physics`, `g12-biology`, `g12-economics`, `g12-history`,
  `g12-geography`, `g12-optional-myanmar`, `g12-social-science`) using
  `packId` first (`grade12-*` → `g12-*`, `ged-mathematical-reasoning` →
  `ged-math`, `ged-social-studies` → `ged-social`), then `subject`.
- `mocks`: exam-style subsets are fine; if a pack has no mocks, the app
  generates one full mock from all questions at the subject's exam duration.
  Every `questionIds` entry must exist in `questions` (enforced by test).

## Question

```json
{
  "id": "ged-math-001",
  "chapterId": "math-number",
  "topic": "integers",
  "difficulty": 1,
  "type": "mcq_single",
  "prompt": "What is 2 + 2?",
  "promptMm": "2 + 2 = ?",
  "passage": "Optional shared reading passage shown above the prompt.",
  "options": ["3", "4"],
  "answer": 1,
  "acceptedVariants": ["four"],
  "tolerance": 0.01,
  "pairs": [["left", "right"]],
  "modelAnswer": "Written questions only.",
  "rubric": ["1 mark for ..."],
  "marks": 5,
  "explanationMm": "မြန်မာလို ရှင်းလင်းချက် (required for every question).",
  "lessonUrl": "https://www.atuthin.com/"
}
```

| Field | Used by | Notes |
|---|---|---|
| `id` | all | Unique within the pack. |
| `chapterId`, `topic` | all | Chapter filter + weak-topic analysis. |
| `difficulty` | all | 1–3. |
| `prompt`, `promptMm` | all | `promptMm` optional Burmese prompt under the main prompt. |
| `passage` | passage_set, written, any | Shown in a card above the prompt. |
| `options` | mcq_single, mcq_multi, ordering, passage_set | true_false defaults to `["True", "False"]`. |
| `answer` | see types | Encoding per type below. |
| `acceptedVariants` | fill_blank | Extra accepted spellings (case/space-insensitive; `²`/`³` normalized). |
| `tolerance` | numeric | Absolute tolerance; default 0.001. |
| `pairs` | matching | `[["left","right"], ...]` or `[{"left":..,"right":..}]`. |
| `modelAnswer`, `rubric` | written | Student self-marks against the rubric. Never auto-marked. |
| `marks` | all | Optional weight; default 1, written default 5. |
| `explanationMm` | all | Required — Burmese explanation shown after answering. |
| `lessonUrl` | all | Optional AtuThin lesson link shown in review/weak topics. |

## Types and `answer` encoding

| `type` | `answer` | Scoring |
|---|---|---|
| `mcq_single` | int option index | 1 / 0 |
| `passage_set` | int option index (single question with `passage` + `options`) | 1 / 0 |
| `true_false` | bool (or int index) | 1 / 0 |
| `mcq_multi` | list of int indices | partial: (hits − wrong picks) / correct count, min 0 |
| `fill_blank` | string (+ `acceptedVariants`) | normalized exact match |
| `numeric` | number (+ `tolerance`) | within tolerance |
| `matching` | — (the `pairs` are the key) | fraction of pairs matched |
| `ordering` | list of option indices in correct order | fraction in correct position |
| `written` | — (`modelAnswer` + `rubric`) | fraction of rubric points the student honestly ticks |

Extension: a `passage_set` may instead carry `subQuestions` (a list of
question objects); the loader expands them into individual questions sharing
the passage. The shipped packs use the single-question form.

## Content rules

- Own-written questions only; label past-paper-style material as style, never
  copy official papers verbatim.
- GED written/essay questions belong in RLA only (enforced by test).
- Every question needs a Burmese explanation.
- Scores shown to students are estimates, never pass guarantees.

## Lesson files (`assets/lessons/`)

One file per subject pack, `assets/lessons/<packId>.json`, listed in
`assets/lessons/index.json` as `{"lessons": ["<packId>.json", ...]}`
(without an index the app tries `<packId>.json` for every question pack;
lessons may also be embedded in a question pack under a top-level
`"lessons"` key). Subjects without a lesson file show a "coming soon"
empty state with the AtuThin course link.

```json
{
  "packId": "ged-mathematical-reasoning",
  "track": "ged",
  "subjectId": "ged-math",
  "version": 1,
  "lessons": [
    {
      "id": "ged-mathematical-reasoning-lesson-01",
      "chapterId": "math-number",
      "title": "Integers and Fractions",
      "titleMm": "အနှုတ်ကိန်းနှင့် အပိုင်းကိန်း တွက်ချက်မှု",
      "order": 1,
      "minutes": 8,
      "free": false,
      "sections": [
        {"heading": "Step 1", "headingMm": "အဆင့် ၁",
         "body": "...", "bodyMm": "မြန်မာလို ရှင်းလင်းချက်...",
         "example": "2 + 3 = 5", "exampleMm": "ဥပမာ ..."}
      ],
      "keyPointsMm": ["အဓိကအချက် ၁"],
      "keyPoints": ["..."],
      "check": {"prompt": "...", "promptMm": "...",
                "options": ["A", "B", "C", "D"], "answer": 0,
                "explanationMm": "..."}
    }
  ]
}
```

Parser tolerance: `subjectId` may be a catalog id (`ged-math`,
`g12-physics`) or packId-style (`ged-mathematical-reasoning`,
`grade12-physics`); `titleEn` is accepted for `title`; `checkQuestion`
for `check`; `steps` for `sections`; `text`/`content` (+`Mm`) for
`body`/`bodyMm`; `summary`/`summaryMm` for key points; a flat
`bodyMm`/`body` lesson becomes one section. `chapterId` should match a
question-pack chapter so lessons group under chapter headings.

**Gating:** the first 50 lessons of each subject (by `order`, then file
order) are free forever; `"free": true` lessons are also free. All other
lessons need the Lifetime licence for that track (GED key → GED lessons,
Grade 12 key → Grade 12 lessons, ALL → both). Completion is persisted
locally per lesson.
