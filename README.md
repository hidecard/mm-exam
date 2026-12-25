# Mm Exam

**Part of the [AtuThin Ecosystem](https://www.atuthin.com/) — GED + Grade 12 mock exam app for Myanmar students, fully offline, Burmese explanations, lifetime.**

> မြန်မာကျောင်းသားတွေအတွက် GED + Grade 12 mock စာမေးပွဲ app — internet မလို၊ account မလို၊ မြန်မာလို ရှင်းလင်းချက်ပါ၊ တစ်ခါဝယ် ထာဝရ။

## AtuThin Ecosystem / AtuThin Ecosystem အောက်

Mm Exam lives under the **AtuThin Ecosystem**: [AtuThin](https://www.atuthin.com/) is where students **learn** (free step-by-step courses, including GED and Grade 12), and Mm Exam is where they **practise and test themselves** (timed mocks, old-question-style year sets, weak-topic drills) — fully offline once installed.

- **AtuThin → Mm Exam** — finish a course/lesson on atuthin.com, then sit the matching mock here to check readiness.
- **Mm Exam → AtuThin** — results, weak topics and lesson screens deep-link back to the matching AtuThin course (e.g. `ged-math`, `g12-physics`) so a weak topic leads straight to the lesson that fixes it.
- The app brands this on the home screen ("Part of the AtuThin Ecosystem"), in an ecosystem card linking to https://www.atuthin.com/, and on the Lifetime screen. Lifetime covers Mm Exam only; AtuThin courses stay free.

> Mm Exam သည် **AtuThin Ecosystem** အောက်မှာ ရှိပါတယ် — AtuThin မှာ သင်ခန်းစာ လေ့လာပြီး Mm Exam မှာ mock စာမေးပွဲဖြင့် ကိုယ့်ကိုယ်ကို စမ်းသပ်ပါ။ အားနည်းချက် တွေ့ရင် AtuThin သင်ခန်းစာသို့ တိုက်ရိုက် ပြန်ညွှန်ပေးပါတယ်။

See [docs/ECOSYSTEM.md](docs/ECOSYSTEM.md) for how the two sides link.

## What it does / ဘာလုပ်ပေးလဲ

- **Two tracks in one app** — GED (Mathematical Reasoning, RLA, Science, Social Studies) and Myanmar Grade 12 (STEAMS 1/2, STAMS 1/2 combinations, compulsory Myanmar/English/Mathematics + 3 electives).
- **Mock Exam mode** — real-format timer, question palette (answered / skipped / flagged), auto-submit on timeout, on-screen calculator + formula sheet, scratch note.
- **TI-30XS-style scientific calculator** — multi-line display, 2nd functions, log/ln, sin/cos/tan + inverses, hyp, fractions, data/stat (mean/median/mode), table f(x), sto/recall variables, ans, DEG/RAD. Own design, no TI branding.
- **Formula sheet** — 45 formulas in 8 groups (area/perimeter, volume, geometry, algebra, money/percent, statistics/probability, trig, conversions), Burmese/English labels, searchable.
- **Extended Response practice (GED RLA)** — 12 own-written paired-passage sets, 45-minute timer, word count, rubric self-check (analysis/evidence, development/structure, conventions), model outline + sample thesis. First 2 sets free, rest Lifetime.
- **Lesson diagrams** — 22 own-drawn diagram types (triangle, circle, coordinate graph, bar chart, fraction bar, number line, cell, atom, circuit, water cycle, supply-demand, compass, wave, timeline, food chain, essay structure, sentence tree, paragraph structure, grammar timeline, Venn, flowchart, pie chart) shown in 3,116 of 3,250 lessons, light/dark aware, fully offline.
- **Practice mode** — by chapter/topic, instant answer with Burmese explanation.
- **Question types** — multiple choice (single/multi), true/false, fill-in-the-blank (accepted variants), numeric (tolerance), matching, ordering, passage-based sets, and written answers with model answer + rubric **self-marking** (written work is never claimed to be auto-marked; the GED essay exists in RLA only).
- **Results** — GED 100–200 scale estimate with the 145 pass line; Grade 12 marks /100 per subject and /600 total estimate; per-topic accuracy, weakest topics first, AtuThin lesson links, full answer review. Scores are labelled estimates, never guarantees.
- **Wrong-question book** — mistakes collect automatically and return on a 1 → 3 → 7 → 14 day spaced-repetition schedule. Bookmarks and per-question notes included.
- **Study plan** — pick your exam date, get a daily target and 7-day plan, streak tracking (in-app reminder only, no notifications).
- **In-app lessons** — step-by-step Burmese lessons per subject/chapter with examples, key points, mini check questions, search and completion progress (first 50 lessons per subject free, rest Lifetime). AtuThin course links included.
- **Offline first** — no account, no API, no internet. Progress is stored locally on the device only. UI-first startup: the app shows its screen immediately and loads data behind it.
- **Burmese UI by default** with English toggle; theme selector System / Light / Dark.
- **Free core forever** (1 mock + 10 practice questions + first 50 lessons per subject) with optional **Lifetime unlock**: 29,000 MMK per track, 49,000 MMK for both — pay once, no subscription.
- **Pro (Lifetime)** — all questions/mocks plus weak-topic drill (auto-built from your weakest topics), custom mock builder (chapters / count / time), mock history with score-trend chart, per-subject readiness estimate, bookmark review, and a copyable progress report for a teacher/parent.
- **Licence keys are Ed25519-signed and device-bound (1 device = 1 key)**, verified fully offline. The app shows a Device code on the Lifetime screen; the buyer sends it to the author, who issues a key that works only on that device (reinstall = new Device code = new key). See [docs/LICENCE.md](docs/LICENCE.md).

Content: 13 question packs, 2,175 own-written questions, every question with a Burmese explanation, plus 3,250 in-app Burmese lessons (250 per subject, first 50 free) under `assets/lessons/` (schema in [docs/CONTENT_SCHEMA.md](docs/CONTENT_SCHEMA.md)). Mocks are exam-style subsets, not full official papers. See [docs/CONTENT_SCHEMA.md](docs/CONTENT_SCHEMA.md) to add packs.

## Platforms

Android, Windows, macOS (Linux and Web builds also compile). Built with Flutter, minimal dependencies (Flutter SDK + `path_provider` only).

## Build / ဆောက်ရန်

```bash
flutter pub get
flutter analyze
flutter test
flutter run            # or: flutter build apk / windows / macos
```

## Honest limits / အမှန်အတိုင်း ကန့်သတ်ချက်များ

- Written/essay answers are self-marked against a rubric — the app does not auto-mark essays.
- Score predictions are estimates from mock results, not a guarantee of passing.
- Question volume is below the long-term launch target (300+ per subject); packs grow by update.
- Licence keys are bound to one Device code and cannot be revoked per buyer; each key carries a serial the author logs at sale. Reinstalling the app creates a new Device code, so the author must re-issue the key.
- Grade 12 combination details should be re-checked against the official announcement each year.

## Licence

MIT — see [LICENSE](LICENSE). Bundled font: Noto Sans Myanmar (OFL, see `assets/fonts/OFL.txt`).
