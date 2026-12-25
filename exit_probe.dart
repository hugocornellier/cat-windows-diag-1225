import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show AppExitType;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_litert/native.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(home: Text('exit probe')));
  final log = File(Platform.environment['EXIT_PROBE_LOG']!);
  final d = await rootBundle.load('assets/efficientdet_lite0.tflite');
  final bytes = d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);
  final want = (Platform.environment['EXIT_PROBE_ACCEL'] ?? '').split(',');
  for (final a in [Accelerator.gpu, Accelerator.cpu].where((a) => want.contains(a.name))) {
    try {
      final m = CompiledModel.fromBuffer(bytes, accelerators: {a});
      final out = m.run([for (final s in m.inputByteSizes) Float32List(s ~/ 4)]).first.first;
      m.close();
      log.writeAsStringSync('${a.name} ran $out\n', mode: FileMode.append, flush: true);
    } catch (e) {
      log.writeAsStringSync('${a.name} unavailable: $e\n', mode: FileMode.append, flush: true);
    }
  }
  await Future<void>.delayed(const Duration(seconds: 1));
  log.writeAsStringSync('exiting\n', mode: FileMode.append, flush: true);
  await ServicesBinding.instance.exitApplication(AppExitType.required);
}
