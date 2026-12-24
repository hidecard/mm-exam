# Mm Exam licence keys (Ed25519)

Lifetime keys are **Ed25519-signed and device-bound (1 device = 1 key)**,
verified fully offline in the app. No account, no server, no phone-home.
Old unbound v1 keys (including the one ALL test key issued 2026-12-24;
none were sold) **no longer verify** — issue a fresh device-bound key.

## How it works

- Key format: `MMEXAM-<GED|G12|ALL>-<SERIAL8>-<DEV8>-<base32 signature>`
- Signed message: `MMEXAM|v2|<scope>|<serial>|<sha512(device code) hex>`
- DEV8 is a short device tag so the app can say "this key is for another
  device" in Burmese instead of a generic invalid-key error.
- The **Device code** (e.g. `K7XF-H5CO-KCUW-UIQP`) is a persisted random ID
  shown copyable on the app's Lifetime screen. No hardware fingerprinting.
  **Reinstalling the app generates a new Device code** — the buyer must
  send the new code and get a re-issued key (check your sales log first).
- The app embeds only the **public key** (`lib/src/licence.dart`):
  `67a908226ecd4f0dfac1996e89cd24d7a95be8c3b527bafbb3f86306e88cb044`
- The **private seed** was generated 2026-12-24 and is held by Smith
  **outside this repo**. Anyone with the seed can mint keys — treat it like
  the shop's cash-box key: back it up offline (paper / USB), never commit,
  never send it in chat, never put it in the repo (`.gitignore` blocks
  `*licence-seed*` as a safety net, not a guarantee).

## Issuing a key (Smith, offline)

Flow: buyer opens **Lifetime ဖွင့်ရန်**, copies their **Device code** and
sends it to Smith (Telegram / Messenger) with payment. Smith issues:

```sh
dart tools/licence_keygen.dart issue <seed-file> GED K7XF-H5CO-KCUW-UIQP
dart tools/licence_keygen.dart issue <seed-file> G12 K7XF-H5CO-KCUW-UIQP
dart tools/licence_keygen.dart issue <seed-file> ALL K7XF-H5CO-KCUW-UIQP
dart tools/licence_keygen.dart issue <seed-file> ALL K7XF-H5CO-KCUW-UIQP ABC12345 # chosen serial
```

Send the printed key back; the buyer pastes it into **Lifetime ဖွင့်ရန်**.
It unlocks only on that device — on any other device the app shows a
Burmese wrong-device message and stays on free core. Keep your own sales
log of `serial -> buyer + device code + date + payment` so re-issues
(reinstall / new phone) can be checked against the original sale.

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

- Offline keys cannot be revoked per-buyer. They are bound to the Device
  code, which is a persisted random ID: reinstalling (or clearing app
  data) changes it, so legitimate buyers need a re-issued key then.
- Verification is pure-Dart Ed25519 (RFC 8032 vectors in
  `test/licence_test.dart`), not constant-time; it only handles public data
  in the app. Signing happens offline on Smith's machine.
