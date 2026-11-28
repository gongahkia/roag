import 'dart:ui';

import 'appearance.dart';

abstract final class HousingAppearance {
  static const colours = [
    Color(0xffd8a078),
    Color(0xffa9bd95),
    Color(0xff93b6c2),
    Color(0xffc0a3c4),
    Color(0xffdfc88e),
    Color(0xffca8e7b),
  ];
  static Color colour(int seed, String id) =>
      colours[Appearance.identityHash('$seed:$id') % colours.length];
}
