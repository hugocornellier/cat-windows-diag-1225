// ignore_for_file: avoid_print
// Only short-lived isolates open a model, never the main one, so each time the
// last environment of the process goes away LiteRT unloads its GPU library.
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_litert/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

String work(Uint8List bytes, Accelerator a) {
  try {
    final cm = CompiledModel.fromBuffer(bytes, accelerators: {a});
    try {
      final out = cm.run([for (final s in cm.inputByteSizes) Float32List(s ~/ 4)]);
      return 'ok ${out.first.first.toStringAsFixed(2)}';
    } finally {
      cm.close();
    }
  } catch (e) {
    return 'ERROR $e';
  }
}

Future<String> inIsolate(Uint8List b, Accelerator a) => Isolate.run(() => work(b, a));

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final a in [Accelerator.gpu, Accelerator.cpu]) {
    testWidgets('worker only ${a.name}', (_) async {
      final data = await rootBundle.load('assets/efficientdet_lite0.tflite');
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      final first = await inIsolate(bytes, a);
      print('WORKER ${a.name} first: $first rssMB=${ProcessInfo.currentRss >> 20}');
      if (a == Accelerator.gpu && first.startsWith('ERROR')) {
        markTestSkipped('no GPU here');
        return;
      }
      final bad = <String>[];
      for (var i = 1; i <= 60; i++) {
        final r = await inIsolate(bytes, a);
        if (r != first) bad.add('$i $r');
        if (i % 20 == 0) print('WORKER ${a.name} one $i rssMB=${ProcessInfo.currentRss >> 20} bad=${bad.length}');
      }
      for (var i = 1; i <= 20; i++) {
        final r = await Future.wait([for (var k = 0; k < 2; k++) inIsolate(bytes, a)]);
        bad.addAll(r.where((x) => x != first));
        if (i % 10 == 0) print('WORKER ${a.name} pair $i rssMB=${ProcessInfo.currentRss >> 20} bad=${bad.length}');
      }
      expect(bad, isEmpty);
    }, timeout: Timeout.none);
  }
}
