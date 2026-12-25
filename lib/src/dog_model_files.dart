import 'package:animal_detection/animal_detection.dart'
    show AnimalDetector, AnimalPoseModel;

import 'types.dart';

/// Dog face localizer (`full` and `faceOnly` modes).
const String dogFaceLocalizerModelFile = 'dog_face_localizer.tflite';

/// Dog face landmark model of [DogLandmarkModel.full].
const String dogFaceLandmarksFullModelFile = 'dog_face_landmarks_full.tflite';

/// Species mapping data file, still bundled as a package asset.
const String dogSpeciesMappingAsset =
    'packages/dog_detection/assets/models/species_mapping.json';

/// File name of the face landmark model for [model].
String dogLandmarkModelFile(DogLandmarkModel model) => switch (model) {
  DogLandmarkModel.full => dogFaceLandmarksFullModelFile,
};

/// Whether [mode] runs the face pipeline (face localizer + face landmarks).
bool dogModeNeedsFace(DogDetectionMode mode) =>
    mode == DogDetectionMode.full || mode == DogDetectionMode.faceOnly;

/// Whether [mode] runs the body pipeline (animal_detection's body detector,
/// species classifier and pose model).
bool dogModeNeedsBody(DogDetectionMode mode) =>
    mode == DogDetectionMode.full || mode == DogDetectionMode.poseOnly;

/// Model files a detector with these settings loads, in load order: the face
/// localizer and face landmark model (face modes), then animal_detection's
/// body detector, species classifier and the pose model of [poseModel] (body
/// modes).
List<String> dogModelFilesFor({
  DogDetectionMode mode = DogDetectionMode.full,
  AnimalPoseModel poseModel = AnimalPoseModel.rtmpose,
  DogLandmarkModel landmarkModel = DogLandmarkModel.full,
}) => [
  if (dogModeNeedsFace(mode)) ...[
    dogFaceLocalizerModelFile,
    dogLandmarkModelFile(landmarkModel),
  ],
  if (dogModeNeedsBody(mode))
    ...AnimalDetector.modelFilesFor(poseModel: poseModel),
];
