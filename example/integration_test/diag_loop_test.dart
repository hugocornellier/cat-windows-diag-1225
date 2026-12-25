// Diagnostic only.
import 'dart:io';
import 'package:cat_detection/cat_detection.dart';
import 'package:flutter/services.dart';
import 'package:flutter_litert/diag.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

Future<int> once(String mode) async {
  final d = CatDetector(performanceConfig: PerformanceConfig.disabled);
  await d.initialize(
    useCompiledModel: mode != 'interp',
    accelerators: mode == 'cpu'
        ? const {Accelerator.cpu}
        : const {Accelerator.gpu, Accelerator.cpu},
  );
  try {
    final data = await rootBundle.load('integration_test/test_images/cat.jpg');
    return (await d.detect(data.buffer.asUint8List())).length;
  } finally {
    await d.dispose();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  test('loop', () async {
    final mode = Platform.environment['DIAG_MODE'] ?? 'gpu';
    final n = int.parse(Platform.environment['DIAG_N'] ?? '100');
    final empty = <int>[];
    for (var i = 1; i <= n && empty.length < 6; i++) {
      final w = Stopwatch()..start();
      int count;
      try {
        count = await once(mode).timeout(const Duration(minutes: 4));
      } catch (e) {
        diag('LOOP $i threw $e');
        count = -1;
      }
      diag('LOOP $mode $i cats=$count ms=${w.elapsedMilliseconds} '
          'rssMB=${ProcessInfo.currentRss >> 20}');
      if (count <= 0) {
        empty.add(i);
        if (empty.length == 1) {
          for (final other in ['interp', 'cpu']) {
            diag('AFTER FAILURE $other cats=${await once(other)}');
          }
        }
      }
    }
    diag('LOOP END empty=$empty');
    expect(empty, isEmpty);
  }, timeout: Timeout.none);
}
