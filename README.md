# Mm Exam

**GED + Grade 12 mock exam app for Myanmar students — fully offline, Burmese explanations, lifetime.**

> မြန်မာကျောင်းသားတွေအတွက် GED + Grade 12 mock စာမေးပွဲ app — internet မလို၊ account မလို၊ မြန်မာလို ရှင်းလင်းချက်ပါ၊ တစ်ခါဝယ် ထာဝရ။

## What it does / ဘာလုပ်ပေးလဲ

- **Two tracks in one app** — GED (Mathematical Reasoning, RLA, Science, Social Studies) and Myanmar Grade 12 (STEAMS 1/2, STAMS 1/2 combinations, compulsory Myanmar/English/Mathematics + 3 electives).
- **Mock Exam mode** — real-format timer, question palette (answered / skipped / flagged), auto-submit on timeout, on-screen calculator + formula sheet for GED Math/Science/Social Studies, scratch note.
- **Practice mode** — by chapter/topic, instant answer with Burmese explanation.
- **Question types** — multiple choice (single/multi), true/false, fill-in-the-blank (accepted variants), numeric (tolerance), matching, ordering, passage-based sets, and written answers with model answer + rubric **self-marking** (written work is never claimed to be auto-marked; the GED essay exists in RLA only).
- **Results** — GED 100–200 scale estimate with the 145 pass line; Grade 12 marks /100 per subject and /600 total estimate; per-topic accuracy, weakest topics first, AtuThin lesson links, full answer review. Scores are labelled estimates, never guarantees.
- **Wrong-question book** — mistakes collect automatically and return on a 1 → 3 → 7 → 14 day spaced-repetition schedule. Bookmarks and per-question notes included.
- **Study plan** — pick your exam date, get a daily target and 7-day plan, streak tracking (in-app reminder only, no notifications).
- **In-app lessons** — step-by-step Burmese lessons per subject/chapter with examples, key points, mini check questions, search and completion progress (first 50 lessons per subject free, rest Lifetime). AtuThin course links included.
- **Offline first** — no account, no API, no internet. Progress is stored locally on the device only. UI-first startup: the app shows its screen immediately and loads data behind it.
- **Burmese UI by default** with English toggle; dark mode follows the system.
- **Free core forever** (1 mock + 10 practice questions + first 50 lessons per subject) with optional **Lifetime unlock**: 29,000 MMK per track, 49,000 MMK for both — pay once, no subscription.
- **Pro (Lifetime)** — all questions/mocks plus weak-topic drill (auto-built from your weakest topics), custom mock builder (chapters / count / time), mock history with score-trend chart, per-subject readiness estimate, bookmark review, and a copyable progress report for a teacher/parent.
- **Licence keys are Ed25519-signed and device-bound (1 device = 1 key)**, verified fully offline. The app shows a Device code on the Lifetime screen; the buyer sends it to the author, who issues a key that works only on that device (reinstall = new Device code = new key). See [docs/LICENCE.md](docs/LICENCE.md).

Content: 13 question packs, 1,395 own-written questions, every question with a Burmese explanation, plus in-app Burmese lessons under `assets/lessons/` (schema in [docs/CONTENT_SCHEMA.md](docs/CONTENT_SCHEMA.md)). Mocks are exam-style subsets, not full official papers. See [docs/CONTENT_SCHEMA.md](docs/CONTENT_SCHEMA.md) to add packs.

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
