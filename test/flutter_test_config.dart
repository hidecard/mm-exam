import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Golden images are generated on the dev machine; CI runners render
/// fonts/icons slightly differently (observed ~1.5% pixel diff).
/// Allow a small tolerance so real layout regressions still fail
/// while platform rendering noise does not.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  goldenFileComparator =
      _TolerantGoldenComparator(Uri.parse('test/flutter_test_config.dart'));
  await testMain();
}

class _TolerantGoldenComparator extends LocalFileComparator {
  _TolerantGoldenComparator(super.testFile);

  static const double _tolerance = 0.03; // 3% of pixels

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= _tolerance) {
      return true;
    }
    throw FlutterError(await generateFailureOutput(result, golden, basedir));
  }
}
