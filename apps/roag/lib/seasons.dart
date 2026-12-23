import 'dart:ui';

import 'rng.dart';
import 'terrain.dart';

/// the year: four seasons of [length] days, starting in spring on day 0.
/// Each season blends in over its first half day.
class Seasons {
  Seasons(double day, [this.landscape = Landscape.temperate]) {
    final d = day < 0 ? 0.0 : day;
    index = (d / length).floor() % 4;
    into = d - (d / length).floor() * length;
    // the very first spring starts in full; later seasons blend in.
    final blend = d < length ? 1.0 : (into / .5).clamp(0.0, 1.0);
    weights[index] = blend;
    weights[(index + 3) % 4] += 1 - blend;
    dayOfSeason = into.floor() + 1;
  }

  final Landscape landscape;
  static const length = 5.0;
  static const names = ['Spring', 'Summer', 'Autumn', 'Winter'];

  late final int index, dayOfSeason;
  late final double into; // days into this season
  final weights = [0.0, 0.0, 0.0, 0.0]; // spring, summer, autumn, winter

  double get spring => weights[0];
  double get autumn => weights[2];
  double get winter => weights[3];

  String get label => '${names[index]}, day $dayOfSeason';

  /// snow on the ground and roofs: builds over winter's first day, and melts
  /// over spring's first half day. Quantised to eighths.
  double get snow {
    final s = index == 3 ? (into / 1).clamp(0.0, 1.0) : winter;
    final cover = switch (landscape) {
      Landscape.temperate ||
      Landscape.crystalHighlands ||
      Landscape.mistyMarsh ||
      Landscape.terracedHills ||
      Landscape.autumnWoodland => s,
      Landscape.desert ||
      Landscape.mushroomForest ||
      Landscape.volcanicIsland ||
      Landscape.tropicalCoast => 0.0,
      Landscape.tundra => .75 * s + .25 * (1 - weights[1]),
    };
    return (cover * 8).floorToDouble() / 8;
  }

  /// how warm it is for the beach, 0 to 1 (24b).
  double get warmth => switch (landscape) {
    Landscape.tropicalCoast || Landscape.volcanicIsland => 1,
    Landscape.desert => 1 - winter,
    Landscape.tundra => 0,
    _ => weights[1],
  };

  /// a key that changes whenever the look of plants or snow changes, so the
  /// scene is re-recorded only then.
  int get lookKey =>
      (spring * 8).floor() +
      (autumn * 8).floor() * 9 +
      (winter * 8).floor() * 81 +
      (snow * 8).floor() * 729;

  /// the ground colour for this season, as a matrix blended by weight.
  ColorFilter get groundFilter {
    const identity = [
      1.0, 0, 0, 0, 0, //
      0, 1, 0, 0, 0,
      0, 0, 1, 0, 0,
      0, 0, 0, 1, 0,
    ];
    const spring = [
      1.0, 0, 0, 0, 0, //
      0, 1.07, 0, 0, 4,
      0, 0, .98, 0, 0,
      0, 0, 0, 1, 0,
    ];
    const autumn = [
      1.0, .14, 0, 0, 0, //
      0, .92, 0, 0, 0,
      0, 0, .82, 0, 0,
      0, 0, 0, 1, 0,
    ];
    const winter = [
      .6, .3, .1, 0, 8, //
      .22, .66, .1, 0, 8,
      .2, .3, .52, 0, 18,
      0, 0, 0, 1, 0,
    ];
    final m = List<double>.filled(20, 0);
    for (final (w, src) in [
      (weights[0], spring),
      (weights[1], identity),
      (weights[2], autumn),
      (weights[3], winter),
    ]) {
      for (var k = 0; k < 20; k++) {
        m[k] += w * src[k];
      }
    }
    // preserve the regional palette through seasonal tints.
    if (landscape != Landscape.temperate) {
      for (var k = 0; k < 20; k++) {
        m[k] = m[k] * .28 + identity[k] * .72;
      }
    }
    return ColorFilter.matrix(m);
  }
}

const _deciduous = {
  'oak',
  'habitat-tree',
  'habitat-bent-tree',
  'shore-willow',
  'wood-poplar',
};
const _flowers = {
  'habitat-red-flower',
  'habitat-violet-flower',
  'habitat-leafy-flower',
  'habitat-flowering-sprig',
  'season-flowers',
  'mushroom',
  'shore-waterlily', // under the ice
};
const _greens = {
  'habitat-grass-a',
  'habitat-grass-b',
  'habitat-grass-c',
  'habitat-wild-grass',
  'habitat-rounded-shrub',
  'habitat-leafy-shoot',
  'shore-cane',
  'court-shrub',
  'vegetables',
};

Paint _matrix(List<double> m) => Paint()
  ..filterQuality = FilterQuality.none
  ..colorFilter = ColorFilter.matrix(m);

final _plain = Paint()..filterQuality = FilterQuality.none;
// leaves turning: green into orange, gold or red.
final _orange = _matrix(const [
  0, 1.3, 0, 0, 0, 0, .62, 0, 0, 0, 0, .1, 0, 0, 0, 0, 0, 0, 1, 0, //
]);
final _gold = _matrix(const [
  0, 1.4, 0, 0, 10, 0, 1.0, 0, 0, 0, 0, .1, 0, 0, 0, 0, 0, 0, 1, 0, //
]);
final _red = _matrix(const [
  0, 1.25, 0, 0, 0, 0, .32, 0, 0, 0, 0, .18, 0, 0, 0, 0, 0, 0, 1, 0, //
]);
// spring blossom: green into pink.
final _blossom = _matrix(const [
  0, 1.35, 0, 0, 30, 0, .75, 0, 0, 20, 0, 1.0, 0, 0, 30, 0, 0, 0, 1, 0, //
]);
// winter grasses and evergreens: dull and pale.
final _frost = _matrix(const [
  .4, .45, .2, 0, 30, .35, .5, .2, 0, 30, .3, .45, .35, 0, 40, 0, 0, 0, 1, 0, //
]);

Paint _tinted(int rgb) => Paint()
  ..filterQuality = FilterQuality.none
  ..colorFilter = ColorFilter.mode(Color(rgb), BlendMode.srcIn);
final _coral = _tinted(0xfff16254), _apricot = _tinted(0xffffb456);
final _orchid = _tinted(0xffdf80c4), _mint = _tinted(0xffade7a1);
final _cypress = _tinted(0xff214947), _moss = _tinted(0xff356653);
final _aqua = _tinted(0xff61e4eb), _amethyst = _tinted(0xffce92ff);
final _indigo = _tinted(0xff3d4079), _lilac = _tinted(0xfff2cbff);
final _granite = _tinted(0xff4d536b);
final _pine = _tinted(0xff295960), _fir = _tinted(0xff457779);
final _heather = _tinted(0xff925976), _lichen = _tinted(0xff657751);
final _sage = _tinted(0xff42754c), _palm = _tinted(0xff28634d);
final _jungle = _tinted(0xff2f7d46), _frond = _tinted(0xff1f6a3e);
final _palmLeaf = _tinted(0xffc3e35a), _palmDeep = _tinted(0xff1d5f3c);
final _hibiscus = _tinted(0xffff5f7e), _sunny = _tinted(0xffffd24a);
final _driftwood = _tinted(0xff7a6450);
final _shell = _tinted(0xffffb9a8);
final _reefs = [_tinted(0xb3ff7f8a), _tinted(0xb3ffb067), _tinted(0xb3c98af0)];
final _bracken = _tinted(0xffc06a2c), _olive = _tinted(0xff8f9a3a);
final _yew = _tinted(0xff2f5a40), _bark = _tinted(0xff5a3d2a);
final _willow = _tinted(0xff7f9a56), _sedge = _tinted(0xffa99b5c);
final _bog = _tinted(0xff4f7050), _lily = _tinted(0xff5f8f5a);
final _bamboo = _tinted(0xff6fae48), _bambooDeep = _tinted(0xff3f8248);
final _sakura = _tinted(0xffffa8c8), _petal = _tinted(0xffffd0e0);
final _maple = _tinted(0xffd8482f), _cedar = _tinted(0xff2f6a4c);
final _fern = _tinted(0xff5f9a48), _fernDeep = _tinted(0xff35703f);
final _basalt = _tinted(0xff37323e);
final _straw = _tinted(0xffa06838), _sandstone = _tinted(0xff8f4938);

/// how plants look on a given day: which sprite, drawn with which paint, or
/// null to hide (flowers in deep winter). Each plant turns at its own moment.
class PlantLook {
  PlantLook(this.season, this.seed);
  final Seasons season;
  final int seed;

  // cultivated beds keep their layout and age, even where the species differ.
  (String, Paint)? garden(String sprite, int key) {
    final shrub =
        sprite == 'habitat-rounded-shrub' || sprite == 'habitat-leafy-shoot';
    if (shrub) {
      return call(switch (season.landscape) {
        Landscape.temperate ||
        Landscape.autumnWoodland ||
        Landscape.terracedHills => sprite,
        Landscape.mistyMarsh => 'shore-cane',
        Landscape.volcanicIsland => 'habitat-broad-leaf',
        Landscape.tropicalCoast => 'habitat-broad-leaf',
        Landscape.tundra => 'polar-pines',
        Landscape.desert => 'wild-cactus',
        Landscape.mushroomForest => 'mushroom',
        Landscape.crystalHighlands => 'wild-crystal',
      }, key);
    }
    if (!_flowers.contains(sprite)) return call(sprite, key);
    final accent = hash(seed, key, 114).isEven;
    return switch (season.landscape) {
      Landscape.tundra =>
        call(sprite, key) == null
            ? null
            : (sprite, accent ? _heather : _orchid),
      Landscape.desert =>
        accent ? ('habitat-broad-leaf', _sage) : (sprite, _sandstone),
      Landscape.mushroomForest => call(
        accent ? 'wild-mushrooms' : 'mushroom',
        key,
      ),
      Landscape.crystalHighlands when accent => call('wild-crystal', key),
      _ => call(sprite, key),
    };
  }

  (String, Paint)? call(String sprite, int key) {
    final h = hash01(seed, key, 95);
    if (season.landscape == Landscape.mushroomForest) {
      if (sprite == 'mushroom') {
        return (
          sprite,
          h < .5
              ? _coral
              : h < .8
              ? _apricot
              : _orchid,
        );
      }
      if (sprite == 'wild-mushrooms') return (sprite, _mint);
      if (sprite == 'shore-waterlily') return (sprite, _moss);
      if (_deciduous.contains(sprite)) return (sprite, _cypress);
      if (_greens.contains(sprite) || sprite == 'habitat-broad-leaf') {
        return (sprite, season.autumn > h ? _gold : _moss);
      }
      if (sprite == 'boulder') return (sprite, _heather);
    } else if (season.landscape == Landscape.crystalHighlands) {
      if (sprite == 'wild-crystal') return (sprite, h < .6 ? _aqua : _amethyst);
      if (_deciduous.contains(sprite) || sprite == 'spruce') {
        return ('spruce', season.snow > h ? _frost : _indigo);
      }
      if (sprite == 'boulder') return (sprite, _granite);
      if (_greens.contains(sprite)) return (sprite, _fir);
      if (_flowers.contains(sprite)) return (sprite, _lilac);
    } else if (season.landscape == Landscape.desert) {
      if (_deciduous.contains(sprite)) sprite = 'habitat-palm-a';
      if (sprite.startsWith('habitat-palm') || sprite == 'wild-cactus') {
        return (sprite, h < .5 ? _palm : _sage);
      }
      if (sprite == 'boulder') return (sprite, _sandstone);
      if (_greens.contains(sprite)) return (sprite, h < .7 ? _straw : _sage);
    } else if (season.landscape == Landscape.tundra) {
      if (sprite == 'boulder') return (sprite, _granite);
      if (_deciduous.contains(sprite)) sprite = 'spruce';
      if (sprite == 'spruce' || sprite == 'polar-pines') {
        if (season.snow > h) return (sprite, _frost);
        return (sprite, h < .6 ? _pine : _fir);
      }
      if (_greens.contains(sprite)) {
        if (season.snow > h) return (sprite, _frost);
        return (sprite, h < .35 + season.autumn * .4 ? _heather : _lichen);
      }
    }
    if (season.landscape == Landscape.tropicalCoast) {
      // green all year, with something always in flower.
      if (sprite == 'coast-coral') {
        return (sprite, _reefs[hash(seed, key, 96) % 3]);
      }
      if (sprite == 'coast-pearl') return (sprite, _shell);
      if (sprite == 'boulder') return (sprite, _driftwood);
      if (sprite == 'spruce') sprite = 'habitat-palm-b';
      if (sprite == 'shore-waterlily') return (sprite, _jungle);
      if (_deciduous.contains(sprite)) return (sprite, _jungle);
      if (sprite.startsWith('habitat-palm')) {
        return (sprite, h < .55 ? _palmLeaf : _palmDeep);
      }
      if (_flowers.contains(sprite)) {
        return (
          sprite,
          h < .4
              ? _hibiscus
              : h < .7
              ? _sunny
              : _orchid,
        );
      }
      if (_greens.contains(sprite) || sprite == 'habitat-broad-leaf') {
        return (sprite, h < .5 ? _frond : _jungle);
      }
    }
    if (season.landscape == Landscape.mistyMarsh) {
      if (sprite == 'shore-waterlily' && season.winter <= .3) {
        return (sprite, _lily);
      }
      if (sprite == 'shore-cane' || sprite == 'habitat-wild-grass') {
        if (season.snow > h) return (sprite, _frost);
        return (sprite, h < .5 + .4 * season.autumn ? _sedge : _willow);
      }
      if (_deciduous.contains(sprite)) {
        if (season.winter > h) return ('oak-winter', _plain);
        return (sprite, season.autumn > h ? _gold : (h < .5 ? _willow : _bog));
      }
      if (sprite == 'boulder') return (sprite, _granite);
      if (sprite == 'habitat-broad-leaf' || _greens.contains(sprite)) {
        return (sprite, season.snow > h ? _frost : (h < .5 ? _bog : _lily));
      }
    } else if (season.landscape == Landscape.terracedHills) {
      if (sprite == 'shore-waterlily' && season.winter <= .3) {
        return (sprite, _sage);
      }
      if (sprite == 'shore-cane') {
        if (season.snow > h) return (sprite, _frost);
        return (sprite, h < .5 ? _bamboo : _bambooDeep);
      }
      if (sprite == 'spruce') {
        return (sprite, season.snow > h ? _frost : _cedar);
      }
      if (_deciduous.contains(sprite)) {
        // blossom in spring, and a few trees that flower long after it.
        if (season.winter > h) return ('oak-winter', _plain);
        if (season.autumn > h * .8) return (sprite, h < .7 ? _maple : _gold);
        if (h < .75 * season.spring || h < .16) {
          return (sprite, hash(seed, key, 96).isEven ? _sakura : _petal);
        }
        return (sprite, _cedar);
      }
    } else if (season.landscape == Landscape.volcanicIsland) {
      // green all year, on dark ground.
      if (sprite == 'boulder') return (sprite, _basalt);
      if (sprite == 'spruce') sprite = 'habitat-palm-b';
      if (sprite.startsWith('habitat-palm') || _deciduous.contains(sprite)) {
        return (sprite, h < .5 ? _fern : _fernDeep);
      }
      if (_flowers.contains(sprite)) {
        return (sprite, h < .6 ? _hibiscus : _apricot);
      }
      if (_greens.contains(sprite) || sprite == 'habitat-broad-leaf') {
        return (sprite, h < .5 ? _fern : _fernDeep);
      }
    }
    if (season.landscape == Landscape.autumnWoodland) {
      if (sprite == 'court-shrub' && season.snow <= h) return (sprite, _bark);
      if (sprite == 'spruce') return (sprite, season.snow > h ? _frost : _yew);
      if (sprite == 'wild-mushrooms') return (sprite, _apricot);
      if (sprite == 'shore-waterlily' && season.winter <= .3) {
        return (sprite, _sage);
      }
      if (_deciduous.contains(sprite)) {
        // the leaves are always turning; a few last through the winter.
        if (season.winter > h * 1.3) return ('oak-winter', _plain);
        if (h < .5 * season.spring + .3 * season.weights[1]) {
          return (sprite, _olive);
        }
        final k = hash(seed, key, 96) % 3;
        return (sprite, k == 0 ? _orange : (k == 1 ? _gold : _red));
      }
      if (_greens.contains(sprite) || sprite == 'habitat-broad-leaf') {
        if (season.snow > h) return (sprite, _frost);
        return (sprite, h < .6 ? _bracken : _olive);
      }
    }
    if (_deciduous.contains(sprite)) {
      if (season.winter > h) return ('oak-winter', _plain);
      if (season.autumn > h) {
        final k = hash(seed, key, 96) % 3;
        return (sprite, k == 0 ? _orange : (k == 1 ? _gold : _red));
      }
      if (season.spring > h && h < .45) return (sprite, _blossom);
      return (sprite, _plain);
    }
    if (_flowers.contains(sprite)) {
      if (season.winter > .3 + h * .6) return null;
      return (sprite, _plain);
    }
    if (_greens.contains(sprite) || sprite == 'spruce') {
      if (season.winter > h) return (sprite, _frost);
      if (season.autumn > h && sprite != 'spruce' && h < .5) {
        return (sprite, _gold);
      }
    }
    return (sprite, _plain);
  }
}
