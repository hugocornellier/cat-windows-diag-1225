# Diagnostic only: patches the packages under <pub hosted dir> and cat's core so
# every silent path to an empty result writes a line to $DIAG_LOG.
import sys, pathlib, re
hosted, root = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
fl = hosted / 'flutter_litert-4.5.0'; an = hosted / 'animal_detection-5.0.3'
IMP = "import 'package:flutter_litert/diag.dart';\n"
def sub(p, pairs):
    s = p.read_text(encoding='utf-8').replace('\r\n', '\n')
    if 'flutter_litert/diag.dart' in s: return
    for a, b, n in pairs:
        assert s.count(a) == n, (p.name, a, s.count(a))
        s = s.replace(a, b)
    imp = IMP + ("import 'package:flutter_litert/native.dart' show CompiledModel;\n" if p.name == 'cat_detector_core.dart' else '')
    i = s.index('import ')
    p.write_text(s[:i] + imp + s[i:], encoding='utf-8', newline='\n')
(fl / 'lib/diag.dart').write_text('''import 'dart:io';
import 'dart:typed_data';
final String? _path = Platform.environment['DIAG_LOG'];
final bool diagRelease = Platform.environment['DIAG_RELEASE'] == '1';
void diag(String s) {
  final line = 'DIAG ${DateTime.now().toIso8601String()} $s';
  if (_path != null) {
    File(_path!).writeAsStringSync('$line\\n', mode: FileMode.append, flush: true);
  }
}
String diagStats(Float32List v) {
  var bad = 0; var zero = 0; var lo = double.infinity; var hi = -double.infinity;
  for (final x in v) {
    if (!x.isFinite) { bad++; continue; }
    if (x == 0) zero++;
    if (x < lo) lo = x;
    if (x > hi) hi = x;
  }
  return 'n=${v.length} nonfinite=$bad zero=$zero min=$lo max=$hi';
}
''', encoding='utf-8', newline='\n')
cm = fl / 'lib/src/compiled_model/compiled_model_native.dart'
sub(cm, [
 ('  static Pointer<Void>? _sharedEnvironment;\n', '''  static Pointer<Void>? _sharedEnvironment;
  static void diagReleaseEnvironment() {
    final e = _sharedEnvironment;
    _sharedEnvironment = null;
    if (e != null) litert.destroyEnvironment(e);
    diag('environment released: ${e != null}');
  }
''', 1),
 ('      final fallback = config.fallbackAccelerators;\n      if (fallback == null) rethrow;\n',
  "      final fallback = config.fallbackAccelerators;\n      diag('compile failed primary=$primary fallback=$fallback: $error');\n      if (fallback == null) rethrow;\n", 1),
])
sub(an / 'lib/src/models/single_interpreter_model.dart', [
 ('    var verification = verifyCompiledModel(bytes, model);\n',
  "    var verification = verifyCompiledModel(bytes, model);\n    diag('$runtimeType verify accel=${model.accelerators.map((a) => a.name).toList()} fallback=${model.didFallback} $verification');\n", 1),
])
sub(an / 'lib/src/models/animal_body_detector.dart', [
 ('    // 3. Group outputs by (H, W)', '''    diag('body input ${diagStats(usingCompiledModel ? compiledInput! : _flatInput)}');
    for (final o in outs) {
      if (o.length == 4800 || o.length == 9600 || o.any((x) => !x.isFinite)) {
        diag('body out ${diagStats(o)}');
      }
    }
    // 3. Group outputs by (H, W)''', 1),
 ('    // 7. Scale boxes to original', "    diag('body compiled=$usingCompiledModel max score=${scores.reduce((a, b) => a > b ? a : b)}');\n    // 7. Scale boxes to original", 1),
])
sub(an / 'lib/src/animal_detector_core.dart', [
 ('        debugPrint(\n', '        diag(\n', 2), ('          debugPrint(\n', '          diag(\n', 1),
 ('          speciesConfidence = conf;\n', "          speciesConfidence = conf;\n          diag('species=$sp breed=$br conf=$conf score=$score');\n", 1),
] if (an / 'lib/src/animal_detector_core.dart').read_text(encoding='utf-8').count('        debugPrint(\n') == 2 else [
 ('debugPrint(\n', 'diag(\n', 3),
 ('          speciesConfidence = conf;\n', "          speciesConfidence = conf;\n          diag('species=$sp breed=$br conf=$conf score=$score');\n", 1),
])
sub(root / 'lib/src/isolate/cat_detector_core.dart', [
 ('debugPrint(\n', 'diag(\n', 2),
 ('    } catch (e) {\n      return <Cat>[];\n', "    } catch (e, st) {\n      diag('SWALLOWED $e\\n$st');\n      return <Cat>[];\n", 1),
 ('      if (mat.isEmpty) {\n', "      if (mat.isEmpty) {\n        diag('imdecode empty, ${imageBytes.length} bytes');\n", 1),
 ('    _lm = null;\n    _isInitialized = false;\n', '    _lm = null;\n    _isInitialized = false;\n    if (diagRelease) CompiledModel.diagReleaseEnvironment();\n', 1),
])
print('patched')
