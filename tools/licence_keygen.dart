/// Offline licence key tool for Smith. Run with plain Dart:
///
///   dart tools/licence_keygen.dart genkey `<seed-file-outside-repo>`
///       Generate a NEW keypair. Writes the private seed (hex) to the file
///       (refuses to overwrite), prints the public key hex to embed in
///       lib/src/licence.dart. WARNING: rotating the keypair invalidates
///       every key issued with the old seed.
///
///   dart tools/licence_keygen.dart issue `<seed-file> <GED|G12|ALL> <device-code>` [serial]
///       Issue one signed, DEVICE-BOUND licence key (1 device = 1 key).
///       The buyer sends the Device code shown on their app's Lifetime
///       screen; the key verifies only on that device. Serial is
///       auto-generated when omitted. Keep a sales log of
///       serial -> buyer + device code yourself.
///
///   dart tools/licence_keygen.dart pubkey `<seed-file>`
///       Print the public key for a seed file (check it matches the app).
///
/// The seed file is the whole business: anyone holding it can mint keys.
/// Keep it OUTSIDE this repo, back it up offline, never commit or share it.
library;

import 'dart:io';
import 'dart:math';

// ignore: avoid_relative_lib_imports
import '../lib/src/ed25519.dart';
// ignore: avoid_relative_lib_imports
import '../lib/src/licence.dart';

List<int> _readSeed(String path) {
  final hex = File(path).readAsStringSync().trim();
  final seed = hexDecode(hex);
  if (seed.length != 32) {
    stderr.writeln('Seed file must contain 64 hex characters (32 bytes).');
    exit(2);
  }
  return seed;
}

String _randomSerial() {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final random = Random.secure();
  return List.generate(
    8,
    (_) => alphabet[random.nextInt(alphabet.length)],
  ).join();
}

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln(
      'Usage: licence_keygen.dart genkey|issue|pubkey ... (see file header)',
    );
    exit(2);
  }
  switch (args[0]) {
    case 'genkey':
      if (args.length != 2) {
        stderr.writeln('Usage: genkey `<seed-file-outside-repo>`');
        exit(2);
      }
      final file = File(args[1]);
      if (file.existsSync()) {
        stderr.writeln('Refusing to overwrite existing seed file: ${args[1]}');
        exit(2);
      }
      final random = Random.secure();
      final seed = List<int>.generate(32, (_) => random.nextInt(256));
      file.parent.createSync(recursive: true);
      file.writeAsStringSync('${hexEncode(seed)}\n');
      try {
        Process.runSync('chmod', ['600', args[1]]);
      } catch (_) {
        // Windows etc.: no chmod; the warning below still applies.
      }
      stdout.writeln('Private seed written to: ${args[1]}');
      stdout.writeln('KEEP IT SECRET + BACKED UP OFFLINE. Never commit it.');
      stdout.writeln('Public key (embed in lib/src/licence.dart):');
      stdout.writeln(hexEncode(ed25519PublicKey(seed)));
    case 'issue':
      if (args.length < 4 || args.length > 5) {
        stderr.writeln(
          'Usage: issue `<seed-file> <GED|G12|ALL> <device-code>` [serial]',
        );
        exit(2);
      }
      final deviceCode = args[3];
      if (!isValidDeviceCode(deviceCode)) {
        stderr.writeln(
          'Device code looks wrong: "$deviceCode" '
          '(expected like K7XF-H5CO-KCUW-UIQP from the app Lifetime screen).',
        );
        exit(2);
      }
      final seed = _readSeed(args[1]);
      final scope = switch (args[2].toUpperCase()) {
        'GED' => LicenceScope.ged,
        'G12' => LicenceScope.grade12,
        'ALL' => LicenceScope.all,
        _ => LicenceScope.none,
      };
      if (scope == LicenceScope.none) {
        stderr.writeln('Scope must be GED, G12 or ALL.');
        exit(2);
      }
      final serial = args.length == 5 ? args[4].toUpperCase() : _randomSerial();
      stdout.writeln(
        buildLicenceKey(scope, serial, seed, deviceCode: deviceCode),
      );
    case 'pubkey':
      if (args.length != 2) {
        stderr.writeln('Usage: pubkey `<seed-file>`');
        exit(2);
      }
      stdout.writeln(hexEncode(ed25519PublicKey(_readSeed(args[1]))));
    default:
      stderr.writeln('Unknown command: ${args[0]}');
      exit(2);
  }
}
