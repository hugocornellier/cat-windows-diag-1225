import 'package:flutter/foundation.dart';

/// The text of this package's NOTICE file: the licences and credits of the
/// model files. A unit test checks that it equals the NOTICE file.
const String dogModelNotice = r'''dog_detection
Copyright 2026 Hugo Cornellier

The Dart source code of this package is licensed under the Apache License, Version 2.0.
See LICENSE. species_mapping.json is this package's own work under the same
licence.

The model files this package uses are not part of the pub.dev package. They
are downloaded or bundled by the app. Apps that bundle or download them must
keep the notices below and animal_detection's NOTICE.

--------------------------------------------------------------------------------
DOG FACE MODELS: CC BY-NC 4.0, NON-COMMERCIAL USE ONLY
--------------------------------------------------------------------------------

    dog_face_localizer.tflite
    dog_face_landmarks_full.tflite

These files are NOT covered by the Apache-2.0 licence of this package. They are
trained model weights by Hugo Cornellier, licensed under Creative Commons
Attribution-NonCommercial 4.0 International (CC BY-NC 4.0):

    https://creativecommons.org/licenses/by-nc/4.0/

NON-COMMERCIAL USE ONLY.

They were trained on the DogFLW dataset, which is licensed CC BY-NC 4.0 by
its authors (Martvel et al., Tech4Animals Lab, University of Haifa). The
authors were asked directly how they wanted weights derived from their
annotations to be licensed. They asked for CC BY-NC 4.0, to remain consistent
with the non-commercial terms of the source data, and granted permission to
publish the weights on that basis. Commercial permission is not the package
author's alone to give. For commercial use, contact the dataset authors at the
Tech4Animals Lab, University of Haifa.

The backbones were initialised from ImageNet-pretrained Keras weights
(EfficientNetB0 for the localizer, MobileNetV3-Large for the landmark model).

Any use or redistribution of these weights must retain this notice and cite:

    Martvel, G., Zamansky, A., Pedretti, G., Canori, C., Shimshoni, I., Bremhorst, A. "Dog facial landmarks detection and its applications for facial analysis." Scientific Reports 15, 21886 (2025).

    Dataset:       https://github.com/martvelge/DogFLW
    Kaggle:        https://www.kaggle.com/datasets/georgemartvel/dogflw
    Hosted:        https://github.com/hugocornellier/dog_detection/releases/tag/models-v1
    Mirror:        https://huggingface.co/hugocornellier/dog_detection-models
                   (commit 91bfaa09342e1d24cd6a671ec454afb26623611c)
    Weights:       https://huggingface.co/hugocornellier/dog-face-landmarks
                   (revision ffe69649279e0c226e7061f917550ca8608abbfe)
    Training code: https://github.com/hugocornellier/dog-face-landmarks-training
                   (commit 82097b5f5368b137c54c69e7361e1509b3cf6330, Apache License 2.0)

--------------------------------------------------------------------------------
MODELS USED FROM animal_detection
--------------------------------------------------------------------------------

In full and poseOnly modes this package also runs these animal_detection files,
downloaded from https://github.com/hugocornellier/animal_detection/releases/tag/models-v1.
Their full notices, including the BSD-3-Clause text for the species classifier,
are in animal_detection's NOTICE.

    superanimal_ssdlite_float16.tflite
    superanimal_rtmpose_s_float16.tflite
    superanimal_hrnet_w32_float16.tflite
        float16 TensorFlow Lite conversions of the SuperAnimal-Quadruped
        checkpoints of the Mathis Laboratory (https://huggingface.co/mwmathis/DeepLabCutModelZoo-SuperAnimal-Quadruped).
        "Modified MIT. Copyright 2023 by Mackenzie Mathis, Shaokai Ye, and
        contributors." Licensed for academic, non-commercial purposes only;
        non-transferable; "This software may not be used to harm any animal
        deliberately." Commercial licensing: Prof. Mackenzie W. Mathis
        (mackenzie@post.harvard.edu) and/or the EPFL TTO (tto@epfl.ch).
        Cite: Ye, S. et al. "SuperAnimal pretrained pose estimation models for
        behavioral analysis." Nature Communications 15, 5165 (2024).
        https://doi.org/10.1038/s41467-024-48792-2

    species_classifier_float16.tflite
        Conversion of torchvision MobileNet_V3_Small_Weights.IMAGENET1K_V1,
        BSD 3-Clause License, Copyright (c) Soumith Chintala 2016. Trained on
        ImageNet, whose terms of access may apply
        (https://image-net.org/download.php).
''';

bool _dogModelNoticeRegistered = false;

/// Adds [dogModelNotice] to Flutter's licence page (`showLicensePage`), once.
///
/// Flutter collects only a package's LICENSE file, and the model files are not
/// part of the package, so their notices are registered here, on the first
/// model load.
void registerDogModelNotice() {
  if (_dogModelNoticeRegistered) return;
  _dogModelNoticeRegistered = true;
  LicenseRegistry.addLicense(
    () => Stream<LicenseEntry>.value(
      const LicenseEntryWithLineBreaks([
        'dog_detection models',
      ], dogModelNotice),
    ),
  );
}
