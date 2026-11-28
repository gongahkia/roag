import 'dart:ui';

import 'appearance.dart';
import 'model.dart';

abstract final class HabitatPlant {
  static const variants = <Place, List<String>>{
    Place.shadeGrove: ['habitat-tree', 'habitat-poplar'],
    Place.palmGrove: ['habitat-palm-a', 'habitat-palm-b'],
    Place.meadow: [
      'habitat-grass-a',
      'habitat-grass-b',
      'habitat-grass-c',
      'habitat-clover',
    ],
    Place.reedGarden: ['habitat-leafy-shoot', 'habitat-forked-shoot'],
    Place.dryGarden: ['habitat-cactus'],
    Place.flowerBed: [
      'habitat-wild-grass',
      'habitat-flowering-sprig',
      'habitat-leafy-flower',
      'habitat-red-flower',
      'habitat-violet-flower',
    ],
    Place.plantNursery: [
      'habitat-paired-shoots',
      'habitat-broad-leaf',
      'habitat-rounded-shrub',
      'habitat-young-plant',
    ],
    Place.coniferGrove: [
      'habitat-bent-tree',
      'habitat-tall-conifer',
      'habitat-slender-conifer',
    ],
  };
  static Iterable<String> get sprites => variants.values.expand((v) => v);
  static String sprite(Place place, String id, int seed) {
    final options = variants[place]!;
    return options[Appearance.identityHash('$seed:$id:plant') % options.length];
  }

  static Color tint(Place place) => switch (place) {
    Place.shadeGrove => const Color(0xffa7bf85),
    Place.palmGrove => const Color(0xff99b98c),
    Place.meadow => const Color(0xffc0c68b),
    Place.reedGarden => const Color(0xff8db8a8),
    _ => const Color(0xffb8bd7f),
  };
}
