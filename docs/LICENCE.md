# Mm Exam licence keys (Ed25519)

Lifetime keys are **Ed25519-signed** and verified fully offline in the app.
No account, no server, no phone-home. This replaces the v0.1.0 checksum
placeholder — old placeholder keys no longer verify (none were sold).

## How it works

- Key format: `MMEXAM-<GED|G12|ALL>-<SERIAL8>-<base32 signature>`
- Signed message: `MMEXAM|v1|<scope>|<serial>`
- The app embeds only the **public key** (`lib/src/licence.dart`):
  `67a908226ecd4f0dfac1996e89cd24d7a95be8c3b527bafbb3f86306e88cb044`
- The **private seed** was generated 2026-12-24 and is held by Smith
  **outside this repo**. Anyone with the seed can mint keys — treat it like
  the shop's cash-box key: back it up offline (paper / USB), never commit,
  never send it in chat, never put it in the repo (`.gitignore` blocks
  `*licence-seed*` as a safety net, not a guarantee).

## Issuing a key (Smith, offline)

```sh
dart tools/licence_keygen.dart issue <seed-file> GED          # GED lifetime
dart tools/licence_keygen.dart issue <seed-file> G12          # Grade 12 lifetime
dart tools/licence_keygen.dart issue <seed-file> ALL          # both tracks
dart tools/licence_keygen.dart issue <seed-file> ALL ABC12345 # chosen serial
```

Send the printed key to the buyer (Telegram / Messenger / SMS). They paste
it into **Lifetime ဖွင့်ရန်** in the app. Keep your own sales log of
`serial -> buyer + date + payment` so a leaked/shared key can be traced.
A key works on any device (offline by design — no device binding), so the
serial log is the sharing deterrent.

## Checking / rotating

```sh
dart tools/licence_keygen.dart pubkey <seed-file>   # must match the app
dart tools/licence_keygen.dart genkey <new-seed-file>
```

Rotating to a new keypair means embedding the new public key and shipping an
app update; **all previously issued keys stop verifying** in the new build.
Only rotate if the seed leaks, and re-issue keys to real buyers from the
sales log.

## Honest limits

- Offline keys cannot be revoked per-buyer and are not device-bound.
- Verification is pure-Dart Ed25519 (RFC 8032 vectors in
  `test/licence_test.dart`), not constant-time; it only handles public data
  in the app. Signing happens offline on Smith's machine.
