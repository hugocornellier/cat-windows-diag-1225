import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' show AppExitType;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_litert/native.dart';

void say(String s) => File(Platform.environment['EXIT_PROBE_LOG']!)
    .writeAsStringSync('$s\n', mode: FileMode.append, flush: true);

final kept = <Object>[];

void use(Uint8List bytes, Accelerator a, {required bool close}) {
  try {
    final m = CompiledModel.fromBuffer(bytes, accelerators: {a});
    final out = m.run([for (final s in m.inputByteSizes) Float32List(s ~/ 4)]).first.first;
    if (close) {
      m.close();
    } else {
      kept.add(m);
    }
    say('${a.name} ran $out');
  } catch (e) {
    say('${a.name} unavailable: $e');
  }
}

void worker(List<Object> args) {
  use(args[0] as Uint8List, Accelerator.gpu, close: args[1] as bool);
  kept.add(ReceivePort()); // Stays alive until the app closes.
  (args[2] as SendPort).send(null);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(home: Text('exit probe')));
  final d = await rootBundle.load('assets/efficientdet_lite0.tflite');
  final bytes = d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);
  final mode = Platform.environment['EXIT_PROBE_CASE']!;
  if (mode == 'gpu') use(bytes, Accelerator.gpu, close: true);
  if (mode == 'cpu') use(bytes, Accelerator.cpu, close: true);
  if (mode == 'gpu-open') use(bytes, Accelerator.gpu, close: false);
  if (mode.startsWith('worker')) {
    final done = ReceivePort();
    await Isolate.spawn(worker, [bytes, mode == 'worker', done.sendPort]);
    await done.first;
  }
  await Future<void>.delayed(const Duration(seconds: 1));
  say('ready');
  if (Platform.environment['EXIT_PROBE_HOW'] == 'inside') {
    await ServicesBinding.instance.exitApplication(AppExitType.required);
  }
}
