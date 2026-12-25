# AtuThin Ecosystem — Mm Exam

Mm Exam is the exam-practice app of the **AtuThin Ecosystem**
(https://www.atuthin.com/). AtuThin teaches; Mm Exam tests.

## How the two sides link

| Direction | Where | What happens |
|---|---|---|
| AtuThin → Mm Exam | AtuThin course pages (GED / Grade 12) | Students who finish lessons are pointed to Mm Exam mocks to check readiness. |
| Mm Exam → AtuThin | Results weak topics, lesson reader, empty-lesson state | Deep link to the matching AtuThin course slug (verified against the live sitemap; root `https://www.atuthin.com/` fallback, never an invented slug). |
| Mm Exam → AtuThin | Home ecosystem card, Lifetime screen | Ecosystem card with copyable `https://www.atuthin.com/` link (the app has no `url_launcher` dependency and works fully offline, so links are copy-to-clipboard like the Telegram contact). |
| Branding | Home header subtitle, loading screen | "Part of the AtuThin Ecosystem" / "AtuThin Ecosystem ၏ အစိတ်အပိုင်း" (MM/EN strings in `lib/src/strings.dart`). |

## Rules

- **Lifetime covers Mm Exam only.** AtuThin courses stay free; the Lifetime
  screen says so explicitly so buyers are not misled.
- **Offline first stays.** Ecosystem links are copyable text; nothing in the
  app requires internet, an account, or an API.
- **Honest labels stay.** Mock scores are estimates, written answers are
  self-marked, and old-question sets are own-written year-style practice —
  ecosystem branding does not change any of that.
- Course slugs live in `lib/src/models.dart` (`atuthinCourseSlug`); re-verify
  against https://www.atuthin.com/sitemap-1.xml before adding a new one.
