import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:extended_image/src/extended_image.dart';

void main() {
  final cases = [
    (url: 'a.avif', platform: null, version: null, expected: false),
    (
      url: 'a.avif',
      platform: TargetPlatform.android,
      version: 14,
      expected: true,
    ),
    (
      url: 'a.avif?width=100',
      platform: TargetPlatform.android,
      version: 14,
      expected: true,
    ),
    (
      url: 'a.jpg',
      platform: TargetPlatform.android,
      version: 14,
      expected: false,
    ),
    (url: 'a', platform: TargetPlatform.android, version: 14, expected: false),
    (
      url: 'a.avif',
      platform: TargetPlatform.windows,
      version: null,
      expected: true,
    ),
    (url: 'a.avif', platform: TargetPlatform.iOS, version: 15, expected: true),
    (url: 'a.avif', platform: TargetPlatform.iOS, version: 16, expected: false),
    (
      url: 'a.avif',
      platform: TargetPlatform.iOS,
      version: null,
      expected: false,
    ),
    (url: 'a.jpg', platform: TargetPlatform.iOS, version: 15, expected: false),
    (
      url: 'a.avif',
      platform: TargetPlatform.macOS,
      version: 12,
      expected: true,
    ),
    (
      url: 'a.avif',
      platform: TargetPlatform.macOS,
      version: 13,
      expected: false,
    ),
    (
      url: 'a.avif',
      platform: TargetPlatform.macOS,
      version: null,
      expected: false,
    ),
  ];

  for (final c in cases) {
    test(
      '${c.expected ? 'decodes' : 'does not decode'} ${c.url} with the bundled decoder on ${c.platform?.name ?? 'an unknown platform'} ${c.version ?? ''}',
      () {
        expect(
          shouldUseAvif(c.url, platform: c.platform, osVersion: c.version),
          c.expected,
        );
      },
    );
  }
}
