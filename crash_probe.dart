// The steps of environment_release_test.dart up to its first GPU isolates,
// writing each step to a log, so that a crash shows where it happened.
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_litert/native.dart';

CompiledModel open(Uint8List b, Accelerator a) => CompiledModel.fromBuffer(b, accelerators: {a});
double run(CompiledModel m) => m.run([for (final s in m.inputByteSizes) Float32List(s ~/ 4)]).first.first;
double openRunClose(Uint8List b, Accelerator a) {
  final m = open(b, a);
  try { return run(m); } finally { m.close(); }
}
Future<List<double>> inIsolate(Uint8List b, Accelerator a) =>
    Isolate.run(() => [for (var i = 0; i < 2; i++) openRunClose(b, a)]);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(home: Text('crash probe')));
  final file = File(Platform.environment['PROBE_LOG']!);
  final n = int.parse(Platform.environment['PROBE_GPU_ISOLATES']!);
  final t = Stopwatch()..start();
  void log(String s) => file.writeAsStringSync('${t.elapsedMilliseconds} $s\n', mode: FileMode.append, flush: true);
  try {
    final d = await rootBundle.load('assets/efficientdet_lite0.tflite');
    final b = d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);
    for (var i = 0; i < 15; i++) { await inIsolate(b, Accelerator.cpu); }
    log('cpu-isolates');
    final m = open(b, Accelerator.cpu);
    run(m);
    await inIsolate(b, Accelerator.cpu);
    run(m);
    await Isolate.run(() => run(open(b, Accelerator.cpu)));
    run(m);
    m.close();
    log('GPU');
    final g = open(b, Accelerator.gpu);
    log('gpu-opened');
    g.close();
    log('gpu-closed');
    for (var i = 0; i < n; i++) { await inIsolate(b, Accelerator.gpu); log('gpu-isolate-$i'); }
    log('DONE');
  } catch (e) { log('ERROR $e'); }
}
