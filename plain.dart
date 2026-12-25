import 'dart:io';
import 'dart:ui' show AppExitType;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(home: Text('plain')));
  await Future<void>.delayed(const Duration(seconds: 2));
  File(Platform.environment['EXIT_PROBE_LOG']!).writeAsStringSync('ready\n', flush: true);
  if (Platform.environment['EXIT_PROBE_HOW'] == 'inside') {
    await ServicesBinding.instance.exitApplication(AppExitType.required);
  }
}
