import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mm_exam_admin/main.dart';
import 'package:mm_exam_admin/src/ed25519.dart';
import 'package:mm_exam_admin/src/licence.dart';
import 'package:mm_exam_admin/src/sha512.dart';
import 'dart:convert' show utf8;

void main() {
  test('SHA-512 abc FIPS vector', () {
    expect(hexEncode(sha512(utf8.encode('abc'))),
        'ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f');
  });
  test('RFC 8032 TEST 1', () {
    final seed = hexDecode(
        '9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60');
    expect(hexEncode(ed25519PublicKey(seed)),
        'd75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a');
    expect(hexEncode(ed25519Sign(seed, const [])),
        'e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b');
  });
  test('issue -> verify roundtrip, wrong device, tamper', () {
    final seed = hexDecode(
        '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff');
    final pub = ed25519PublicKey(seed);
    for (final scope in [LicenceScope.ged, LicenceScope.grade12, LicenceScope.all]) {
      final key = buildLicenceKey(scope, 'TEST1234', seed,
          deviceCode: 'K7XF-H5CO-KCUW-UIQP');
      final ok = checkLicenceKeyWith(key, pub, deviceCode: 'K7XF-H5CO-KCUW-UIQP');
      expect(ok.ok, isTrue);
      expect(ok.scope, scope);
      expect(
          checkLicenceKeyWith(key, pub, deviceCode: 'AAAA-BBBB-CCCC-DDDD')
              .verdict,
          LicenceVerdict.wrongDevice);
      expect(
          checkLicenceKeyWith(key.replaceFirst('TEST1234', 'TEST1235'), pub,
                  deviceCode: 'K7XF-H5CO-KCUW-UIQP')
              .verdict,
          LicenceVerdict.invalid);
    }
  });
  test('CSV export escapes', () {
    final csv = salesCsv([
      Sale(date: '2026-12-24', serial: 'ABC12345', scope: 'ALL',
          deviceCode: 'K7XF-H5CO-KCUW-UIQP', buyer: 'A "B"', note: '49k',
          key: 'MMEXAM-ALL-...')
    ]);
    expect(csv, contains('"A ""B"""'));
    expect(csv.split('\n').length, 2);
  });
  testWidgets('admin UI renders issue page', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const AdminApp());
    await tester.pump();
    expect(find.textContaining('Mm Exam Admin'), findsWidgets);
    expect(find.byIcon(Icons.vpn_key_outlined), findsWidgets);
  });
}
