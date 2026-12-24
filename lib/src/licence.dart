/// Ed25519 signed licence keys (replaces the v0.1.0 checksum placeholder).
///
/// Key format:
///   `MMEXAM-<GED|G12|ALL>-<SERIAL8>-<base32 signature, grouped by 4>`
/// The signature is Ed25519 over the UTF-8 message
///   `"MMEXAM|v1|<GED|G12|ALL>|<SERIAL8>"`
/// made with Smith's private seed (offline only, never in this repo/app).
/// The app embeds only the public key below and verifies fully offline —
/// no account, no phone-home. See docs/LICENCE.md for issuing keys.
///
/// An invalid / tampered / old-placeholder key verifies as
/// [LicenceScope.none]: the user stays on free core, data untouched.
library;

import 'dart:convert' show utf8;

import 'ed25519.dart';

enum LicenceScope { none, ged, grade12, all }

/// Mm Exam licence public key (Ed25519, 32 bytes hex).
/// Generated 2026-12-24; private seed held by Smith outside this repo.
const licencePublicKeyHex =
    '67a908226ecd4f0dfac1996e89cd24d7a95be8c3b527bafbb3f86306e88cb044';

const _base32Alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

String _scopeTag(LicenceScope scope) => switch (scope) {
  LicenceScope.ged => 'GED',
  LicenceScope.grade12 => 'G12',
  LicenceScope.all => 'ALL',
  LicenceScope.none => 'NON',
};

LicenceScope _scopeFromTag(String tag) => switch (tag) {
  'GED' => LicenceScope.ged,
  'G12' => LicenceScope.grade12,
  'ALL' => LicenceScope.all,
  _ => LicenceScope.none,
};

List<int> _licenceMessage(String tag, String serial) =>
    utf8.encode('MMEXAM|v1|$tag|$serial');

String base32Encode(List<int> bytes) {
  final out = StringBuffer();
  var buffer = 0, bits = 0;
  for (final byte in bytes) {
    buffer = (buffer << 8) | byte;
    bits += 8;
    while (bits >= 5) {
      bits -= 5;
      out.write(_base32Alphabet[(buffer >> bits) & 31]);
    }
  }
  if (bits > 0) out.write(_base32Alphabet[(buffer << (5 - bits)) & 31]);
  return out.toString();
}

/// Returns null on any invalid character / impossible length.
List<int>? base32Decode(String text) {
  final out = <int>[];
  var buffer = 0, bits = 0;
  for (final unit in text.codeUnits) {
    final value = _base32Alphabet.indexOf(String.fromCharCode(unit));
    if (value < 0) return null;
    buffer = (buffer << 5) | value;
    bits += 5;
    if (bits >= 8) {
      bits -= 8;
      out.add((buffer >> bits) & 0xff);
    }
  }
  return out;
}

List<int> hexDecode(String hex) => [
  for (var i = 0; i + 1 < hex.length; i += 2)
    int.parse(hex.substring(i, i + 2), radix: 16),
];

String hexEncode(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

/// Builds a signed licence key. [seed] is Smith's private 32-byte seed —
/// this runs in the offline issuing tool (and tests), never in the app UI.
String buildLicenceKey(LicenceScope scope, String serial, List<int> seed) {
  final tag = _scopeTag(scope);
  final cleanSerial = serial.trim().toUpperCase();
  final signature = ed25519Sign(seed, _licenceMessage(tag, cleanSerial));
  final encoded = base32Encode(signature);
  final groups = <String>[
    for (var i = 0; i < encoded.length; i += 4)
      encoded.substring(i, i + 4 > encoded.length ? encoded.length : i + 4),
  ];
  return 'MMEXAM-$tag-$cleanSerial-${groups.join('-')}';
}

/// Verify against an explicit public key (tests / key rotation).
LicenceScope verifyLicenceKeyWith(String key, List<int> publicKey) {
  final cleaned = key.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
  final parts = cleaned.split('-');
  if (parts.length < 4 || parts[0] != 'MMEXAM') return LicenceScope.none;
  final scope = _scopeFromTag(parts[1]);
  if (scope == LicenceScope.none) return LicenceScope.none;
  final serial = parts[2];
  if (!RegExp(r'^[A-Z0-9]{4,16}$').hasMatch(serial)) return LicenceScope.none;
  final signature = base32Decode(parts.sublist(3).join());
  if (signature == null || signature.length != 64) return LicenceScope.none;
  final ok = ed25519Verify(
    publicKey,
    _licenceMessage(parts[1], serial),
    signature,
  );
  return ok ? scope : LicenceScope.none;
}

/// Verify against the embedded Mm Exam public key.
LicenceScope verifyLicenceKey(String key) =>
    verifyLicenceKeyWith(key, hexDecode(licencePublicKeyHex));

bool scopeUnlocks(LicenceScope scope, String track) =>
    scope == LicenceScope.all ||
    (scope == LicenceScope.ged && track == 'ged') ||
    (scope == LicenceScope.grade12 && track == 'grade12');
