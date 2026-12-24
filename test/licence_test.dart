import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam/src/ed25519.dart';
import 'package:mm_exam/src/licence.dart';
import 'package:mm_exam/src/sha512.dart';

void main() {
  group('SHA-512 FIPS vectors', () {
    test('abc and empty string', () {
      expect(
        hexEncode(sha512('abc'.codeUnits)),
        'ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a'
        '2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f',
      );
      expect(
        hexEncode(sha512(const [])),
        'cf83e1357eefb8bdf1542850d66d8007d620e4050b5715dc83f4a921d36ce9ce'
        '47d0d13c5d85f2b0ff8318d2877eec2f63b931bd47417a81a538327af927da3e',
      );
    });
  });

  group('Ed25519 RFC 8032 vectors', () {
    final seed = hexDecode(
      '9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60',
    );
    final publicKey = hexDecode(
      'd75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a',
    );
    final signature = hexDecode(
      'e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e06522490155'
      '5fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b',
    );

    test('TEST 1: public key, sign, verify', () {
      expect(hexEncode(ed25519PublicKey(seed)), hexEncode(publicKey));
      expect(hexEncode(ed25519Sign(seed, const [])), hexEncode(signature));
      expect(ed25519Verify(publicKey, const [], signature), isTrue);
    });

    test('TEST 2: one-byte message', () {
      final seed2 = hexDecode(
        '4ccd089b28ff96da9db6c346ec114e0f5b8a319f35aba624da8cf6ed4fb8a6fb',
      );
      final pub2 = hexDecode(
        '3d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c',
      );
      final sig2 = hexDecode(
        '92a009a9f0d4cab8720e820b5f642540a2b27b5416503f8fb3762223ebdb69da'
        '085ac1e43e15996e458f3613d0f11d8c387b2eaeb4302aeeb00d291612bb0c00',
      );
      expect(hexEncode(ed25519PublicKey(seed2)), hexEncode(pub2));
      expect(hexEncode(ed25519Sign(seed2, const [0x72])), hexEncode(sig2));
      expect(ed25519Verify(pub2, const [0x72], sig2), isTrue);
    });

    test('tampered message / signature / key rejected', () {
      expect(ed25519Verify(publicKey, const [1], signature), isFalse);
      final badSig = List<int>.of(signature)..[10] ^= 1;
      expect(ed25519Verify(publicKey, const [], badSig), isFalse);
      final badKey = List<int>.of(publicKey)..[0] ^= 1;
      expect(ed25519Verify(badKey, const [], signature), isFalse);
      expect(
        ed25519Verify(publicKey, const [], signature.sublist(0, 63)),
        isFalse,
      );
    });
  });

  group('signed licence keys', () {
    // Throwaway test seed (RFC vector) — NOT the production seed.
    final testSeed = hexDecode(
      '9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60',
    );
    final testPub = ed25519PublicKey(testSeed);

    test('roundtrip per scope, case/space tolerant', () {
      for (final scope in [
        LicenceScope.ged,
        LicenceScope.grade12,
        LicenceScope.all,
      ]) {
        final key = buildLicenceKey(scope, 'ABC12345', testSeed);
        expect(verifyLicenceKeyWith(key, testPub), scope);
        expect(verifyLicenceKeyWith('  ${key.toLowerCase()} ', testPub), scope);
      }
    });

    test('scope or serial tampering rejected', () {
      final key = buildLicenceKey(LicenceScope.ged, 'ABC12345', testSeed);
      expect(
        verifyLicenceKeyWith(key.replaceFirst('GED', 'ALL'), testPub),
        LicenceScope.none,
      );
      expect(
        verifyLicenceKeyWith(key.replaceFirst('ABC12345', 'ABC12346'), testPub),
        LicenceScope.none,
      );
      final chars = key.split('');
      final last = chars.length - 1;
      chars[last] = chars[last] == 'A' ? 'B' : 'A';
      expect(verifyLicenceKeyWith(chars.join(), testPub), LicenceScope.none);
    });

    test('wrong public key, garbage and old placeholder rejected', () {
      final key = buildLicenceKey(LicenceScope.all, 'XYZ98765', testSeed);
      final otherPub = ed25519PublicKey(List<int>.filled(32, 7));
      expect(verifyLicenceKeyWith(key, otherPub), LicenceScope.none);
      expect(verifyLicenceKey(''), LicenceScope.none);
      expect(verifyLicenceKey('hello'), LicenceScope.none);
      // v0.1.0 checksum placeholder format must no longer verify.
      expect(verifyLicenceKey('MMEXAM-ALL-ABC123-X'), LicenceScope.none);
      // A key signed by the test seed must not verify against production.
      expect(verifyLicenceKey(key), LicenceScope.none);
    });

    test('base32 roundtrip', () {
      final bytes = List<int>.generate(64, (i) => (i * 37 + 11) % 256);
      expect(base32Decode(base32Encode(bytes)), bytes);
      expect(base32Decode('not*base32'), isNull);
    });
  });
}
