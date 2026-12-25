@TestOn('vm')
library;

import 'dart:io';

import 'package:dog_detection/src/model_notice.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dogModelNotice equals the NOTICE file', () {
    expect(dogModelNotice, File('NOTICE').readAsStringSync());
  });

  test(
    'registerDogModelNotice adds the notice to the licence page once',
    () async {
      registerDogModelNotice();
      registerDogModelNotice();
      final entries = await LicenseRegistry.licenses
          .where((e) => e.packages.contains('dog_detection models'))
          .toList();
      expect(entries, hasLength(1));
      final text = entries.single.paragraphs.map((p) => p.text).join('\n');
      expect(text, contains('CC BY-NC 4.0'));
      expect(text, contains('NON-COMMERCIAL USE ONLY'));
    },
  );
}
