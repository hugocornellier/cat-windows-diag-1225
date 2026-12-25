// The usage map that `download_models --auto` reads must pick the files each
// detector configuration loads (DogDetector.modelFilesFor).

import 'package:dog_detection/src/dog_model_files.dart';
import 'package:dog_detection/src/model_loading/dog_detection_model_manifest.dart';
import 'package:dog_detection/src/types.dart';
import 'package:flutter_litert/model_loading_manifest.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> _sorted(Iterable<String> files) => files.toList()..sort();

List<String> _scan(String source) {
  final scan = scanModelUsage(dogDetectionModelManifest, {
    'lib/main.dart': source,
  });
  expect(scan.used, isTrue, reason: source);
  return _sorted(scan.files);
}

/// What the scan bundles for a constant configuration: exactly
/// [dogModelFilesFor], except in faceOnly mode. The usage map cannot gate the
/// pose model on an enum option (`enabled_by` takes a bool only), so the pose
/// model of [pose] is bundled there too, although faceOnly never loads it. A
/// conservative superset: the app has one unused file, never a missing one.
List<String> _expected(DogDetectionMode mode, AnimalPoseModel pose) => _sorted({
  ...dogModelFilesFor(mode: mode, poseModel: pose),
  if (mode == DogDetectionMode.faceOnly)
    dogModelFilesFor(mode: DogDetectionMode.poseOnly, poseModel: pose).last,
});

void main() {
  for (final mode in DogDetectionMode.values) {
    for (final pose in AnimalPoseModel.values) {
      final source =
          'final d = DogDetector(mode: DogDetectionMode.${mode.name}, '
          'poseModel: AnimalPoseModel.${pose.name});';
      test(source, () {
        expect(_scan(source), _expected(mode, pose));
      });
    }
  }

  test('DogDetector() with the defaults', () {
    expect(_scan('final d = DogDetector();'), _sorted(dogModelFilesFor()));
  });

  test('DogDetector.create() with the defaults', () {
    expect(
      _scan('final d = await DogDetector.create();'),
      _sorted(dogModelFilesFor()),
    );
  });

  test('the enum shorthand is read as a constant', () {
    expect(
      _scan('final d = DogDetector(mode: .poseOnly, poseModel: .hrnet);'),
      _sorted(
        dogModelFilesFor(
          mode: DogDetectionMode.poseOnly,
          poseModel: AnimalPoseModel.hrnet,
        ),
      ),
    );
  });

  test('a non-constant choice takes every file it could need', () {
    final scan = scanModelUsage(dogDetectionModelManifest, {
      'lib/main.dart': 'final d = DogDetector(mode: chosen, poseModel: pose);',
    });
    expect(
      _sorted(scan.files),
      _sorted({
        for (final mode in DogDetectionMode.values)
          for (final pose in AnimalPoseModel.values)
            ...dogModelFilesFor(mode: mode, poseModel: pose),
      }),
    );
    expect(scan.reasons.join('\n'), contains('is not a constant'));
  });

  test('every model file of the manifest is reachable from the map', () {
    final all = _sorted({
      for (final mode in DogDetectionMode.values)
        for (final pose in AnimalPoseModel.values)
          ...dogModelFilesFor(mode: mode, poseModel: pose),
    });
    expect(_sorted(dogDetectionModelManifest.files.map((f) => f.name)), all);
  });

  test('the animal_detection files come from animal_detection', () {
    final animal = {
      for (final pose in AnimalPoseModel.values)
        ...dogModelFilesFor(mode: DogDetectionMode.poseOnly, poseModel: pose),
    };
    for (final file in dogDetectionModelManifest.files) {
      expect(
        file.package,
        animal.contains(file.name)
            ? 'animal_detection'
            : isNot('animal_detection'),
        reason: file.name,
      );
    }
  });
}
