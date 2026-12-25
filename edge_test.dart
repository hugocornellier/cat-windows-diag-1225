// ignore_for_file: avoid_print
// Isolates that end, overlap, idle or are killed, with no model on the main
// isolate, so the process's last LiteRT environment goes away again and again.
import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_litert/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

typedef Job = ({Uint8List bytes, Accelerator a, SendPort port, String mode});

CompiledModel open(Uint8List b, Accelerator a) =>
    CompiledModel.fromBuffer(b, accelerators: {a});
List<Float32List> zeros(CompiledModel m) =>
    [for (final s in m.inputByteSizes) Float32List(s ~/ 4)];
String sum(List<Float32List> o) =>
    o.first.take(200).fold<double>(0, (x, y) => x + y).toStringAsFixed(1);

String work(Uint8List b, Accelerator a) {
  try {
    final m = open(b, a);
    try {
      return sum(m.run(zeros(m)));
    } finally {
      m.close();
    }
  } catch (e) {
    return 'ERROR $e';
  }
}

Future<String> once(Uint8List b, Accelerator a) => Isolate.run(() => work(b, a));

/// Two models at once, one closed before the other, then a third.
Future<String> several(Uint8List b, Accelerator a) => Isolate.run(() {
      try {
        final one = open(b, a), two = open(b, a);
        final r1 = sum(one.run(zeros(one)));
        one.close();
        one.close();
        final r2 = sum(two.run(zeros(two)));
        two.close();
        final r3 = work(b, a);
        return r1 == r2 && r2 == r3 ? r1 : 'DIFF $r1 $r2 $r3';
      } catch (e) {
        return 'ERROR $e';
      }
    });

Future<String> asyncRun(Uint8List b, Accelerator a) => Isolate.run(() async {
      try {
        final m = open(b, a);
        await m.runAsync(zeros(m));
        final r = sum(await m.runAsync(zeros(m)));
        m.close();
        return r;
      } catch (e) {
        return 'ERROR $e';
      }
    });

/// Works until it is killed. 'keep' runs one open model, 'cycle' opens and
/// closes, 'async' runs in the helper isolate.
Future<void> untilKilled(Job j) async {
  j.port.send('up');
  if (j.mode == 'cycle') {
    while (true) {
      work(j.bytes, j.a);
      await Future<void>.delayed(Duration.zero);
    }
  }
  final m = open(j.bytes, j.a);
  final input = zeros(m);
  while (true) {
    if (j.mode == 'async') {
      await m.runAsync(input);
    } else {
      m.run(input);
      await Future<void>.delayed(Duration.zero);
    }
  }
}

Future<void> killOne(Uint8List b, Accelerator a, String mode, int ms) async {
  final up = ReceivePort(), exit = ReceivePort();
  final iso = await Isolate.spawn(
      untilKilled, (bytes: b, a: a, port: up.sendPort, mode: mode),
      onExit: exit.sendPort);
  await up.first;
  await Future<void>.delayed(Duration(milliseconds: ms));
  iso.kill(priority: Isolate.immediate);
  await exit.first.timeout(const Duration(seconds: 60));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('edges', (_) async {
    final data = await rootBundle.load('assets/efficientdet_lite0.tflite');
    final b = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    final rnd = Random(DateTime.now().microsecondsSinceEpoch);
    final allBad = <String>[];
    final want = <Accelerator, String>{};
    for (final a in [Accelerator.gpu, Accelerator.cpu]) {
      final first = await once(b, a);
      print('EDGE ${a.name} first $first');
      if (!first.startsWith('ERROR')) want[a] = first;
    }
    expect(want, contains(Accelerator.cpu));

    Future<void> phase(String name, int count, Future<List<String>> Function(int) body,
        Accelerator a) async {
      final sw = Stopwatch()..start();
      var done = 0, bad = 0, last = '';
      while (done < count && sw.elapsed < const Duration(seconds: 25)) {
        final r = await body(done++);
        for (final x in r.where((x) => x != want[a])) {
          bad++;
          last = x;
          allBad.add('$name ${a.name} $done: $x');
        }
      }
      print('EDGE ${a.name} $name rounds=$done bad=$bad ${sw.elapsed.inSeconds}s '
          'rssMB=${ProcessInfo.currentRss >> 20} $last');
    }

    for (final a in want.keys) {
      // Dart ends a pool thread after 5 s without work. The thread that ran
      // the model then exits after LiteRT unloaded its GPU library.
      await phase('idle', 5, (_) async {
        final r = [for (var i = 0; i < 3; i++) await once(b, a)];
        await Future<void>.delayed(const Duration(seconds: 7));
        return r;
      }, a);
      await phase('several', 10, (_) async => [await several(b, a)], a);
      await phase('async', 10, (_) async => [await asyncRun(b, a)], a);
      // Starts and ends land at different points of each other's life.
      await phase('overlap', 10, (_) => Future.wait([
            for (var k = 0; k < 4; k++)
              Future<void>.delayed(Duration(milliseconds: rnd.nextInt(400)))
                  .then((_) => once(b, a)),
          ]), a);
      for (final mode in ['keep', 'cycle', 'async']) {
        await phase('kill-$mode', Platform.isAndroid || Platform.isIOS ? 3 : 8, (_) async {
          await killOne(b, a, mode, rnd.nextInt(1500));
          return [await once(b, a)];
        }, a);
      }
      await phase('idle-after', 1, (_) async {
        await Future<void>.delayed(const Duration(seconds: 12));
        return [await once(b, a)];
      }, a);
    }
    if (want.length == 2) {
      await phase('mixed', 10, (_) async {
        final r = await Future.wait([
          for (final a in [Accelerator.gpu, Accelerator.cpu, Accelerator.gpu])
            Future<void>.delayed(Duration(milliseconds: rnd.nextInt(400)))
                .then((_) => once(b, a)),
        ]);
        return [r[0], r[2], if (r[1] != want[Accelerator.cpu]) 'cpu ${r[1]}'];
      }, Accelerator.gpu);
    }
    print('EDGE done bad=${allBad.length}');
    expect(allBad, isEmpty);
  }, timeout: Timeout.none);
}
