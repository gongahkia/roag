import 'dart:math';

import 'rng.dart';

String tidyName(String name) => name.trim().replaceAll(RegExp(r'\s+'), ' ');

// keep generated names outside the range used by old random worlds.
int townSeed(String name) {
  var seed = 0x524f4147;
  for (final unit in tidyName(name).toLowerCase().codeUnits) {
    seed = hash(seed, unit);
  }
  return seed | 0x80000000;
}

String randomTownName(Random random) {
  final roots =
      'Alder Amber Apple Ash Birch Briar Cedar Clover '
              'Dawn Elder Fern Fox Hazel Holly Honey Ivy '
              'Juniper Lark Linden Maple Moss Oak Otter Pine '
              'Rose Rowan Silver Star Summer Thistle Willow Wren'
          .split(' ');
  final ends =
      'bank bay bell brook bury combe crest dale '
              'down field ford gate glen grove haven hill '
              'hollow hurst marsh mere mill moor port ridge '
              'stead stone vale view water well wick wood'
          .split(' ');
  return roots[random.nextInt(roots.length)] +
      ends[random.nextInt(ends.length)];
}
