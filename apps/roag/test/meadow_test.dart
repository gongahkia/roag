import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/meadow.dart';
import 'package:roag/sprites.dart';

void main() {
  test('the same seed always grows the same meadow', () {
    expect(Meadow(7).props, Meadow(7).props);
    expect(Meadow(7).props, isNot(Meadow(8).props));
  });

  test('every sprite the meadow uses is in the atlas', () {
    final frames = SpriteAtlas.parseFrames(
      File('assets/sprites/atlas.json').readAsStringSync(),
    );
    for (final name in [...Meadow.trees, ...Meadow.flowers]) {
      expect(frames, contains(name));
    }
  });
}
