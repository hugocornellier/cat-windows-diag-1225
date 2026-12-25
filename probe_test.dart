// ignore_for_file: avoid_print
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_litert/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

String work(Uint8List bytes) {
  try {
    final cm = CompiledModel.fromBuffer(bytes, accelerators: {Accelerator.gpu});
    try {
      final out = cm.run([for (final s in cm.inputByteSizes) Float32List(s ~/ 4)]);
      return 'ok ${out.first.first.toStringAsFixed(4)}';
    } finally {
      cm.close();
    }
  } catch (e) {
    return 'ERROR $e';
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final mode = Platform.environment['MODE']!;
  final n = int.parse(Platform.environment['N']!);
  testWidgets(mode, (_) async {
    final data = await rootBundle.load('assets/efficientdet_lite0.tflite');
    final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    var errors = 0;
    for (var i = 1; i <= n; i++) {
      final r = switch (mode) {
        'same' => [work(bytes)],
        'parallel' => await Future.wait([for (var k = 0; k < 2; k++) Isolate.run(() => work(bytes))]),
        _ => [await Isolate.run(() => work(bytes))],
      };
      errors += r.where((x) => x.startsWith('ERROR')).length;
      if (i <= 3 || i % 10 == 0 || errors == 1) {
        print('PROBE $mode $i rssMB=${ProcessInfo.currentRss >> 20} errors=$errors ${r.last}');
      }
    }
    print('PROBE END $mode errors=$errors');
    expect(errors, 0);
  }, timeout: Timeout.none);
}
