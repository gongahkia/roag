import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import 'model.dart';
import 'boundary_art.dart';
import 'biome_art.dart';
import 'biome_transitions.dart';
import 'mine_art.dart';
import 'water_art.dart';
import 'appearance.dart';
import 'climate.dart';
import 'housing_appearance.dart';
import 'habitat_art.dart';
import 'outdoor_animals.dart';

// shared runtime composition: world, relocation ghosts and catalogue thumbnails.
class BuildArt {
  final Map<String, Sprite> art;
  Season season = Season.summer;
  BuildArt(this.art);
  static const commonsSprites = [
    'court-well',
    'court-table',
    'court-stool',
    'court-shrub',
    'yard-kennel',
    'yard-dog',
    'yard-fence',
    'yard-gate',
    'yard-goat',
    'yard-pig',
    'yard-fork',
    'yard-nest',
    'yard-chicken',
  ];
  static const workSprites = [
    'mountain-survey-camp',
    'mountain-trail-marker',
    'mountain-retaining-wall',
    'windmill-a',
    'windmill-b',
    'stall-pottery',
    'stall-leather',
    'stall-tools',
    'weaver-house',
    'carpenter-shop',
    'plot-wheat',
    'plot-corn',
    'plot-cabbage',
    'plot-greens',
    'plot-scarecrow',
    'plot-watering-can',
    'plot-wheelbarrow',
    'plot-button-mushroom',
    'hive-bee',
    'forge-anvil',
    'forge-boiler',
    'forge-tongs',
    'yard-gravel',
    'yard-horse',
    'yard-llama',
  ];
  static const ferrySprites = [
    'ferry-hull',
    'ferry-anchor',
    'ferry-barrel',
    'ferry-crate',
    'coast-rdl',
    'coast-url',
    'coast-udl',
    'coast-wave',
    'coast-urd',
    'coast-ur',
    'coast-dl',
    'ferry-landing',
  ];
  static const civicSprites = [
    'regional-monument',
    'field-clinic',
    'council-house',
    'landmark-pyramid',
    'landmark-pavilion',
    'landmark-terrace',
    'landmark-fortified-gate',
    'landmark-retreat',
    'cottage5',
    'cottage6',
    'civic-forum',
    'civic-archive',
    'civic-chapel',
    'civic-dome',
    'civic-stepped',
    'civic-tiered',
    'civic-palace',
    'civic-citadel',
    'civic-column',
    'civic-gate',
    'civic-cross-chapel',
    'civic-star-chapel',
    'civic-memorial',
    'civic-bell',
    'civic-torch',
    'civic-ladder',
    'civic-hatch',
  ];
  static const cultureSprites = [
    'cottage2',
    'cottage3',
    'cottage4',
    'row-house-left',
    'row-house-right',
    'town-silhouette',
    'fountain-square',
    'gate-arch',
    'gate-sign',
    'music-bellhouse',
    'music-harp',
    'music-flute',
    'music-table',
    'reading-hearth',
    'reading-bookcase',
    'reading-lantern',
  ];
  static const coastSprites = [
    'shore-crab',
    'shore-waterlily',
    'shore-cane',
    'shore-willow',
    'sea-surface',
    'shore-bend',
    'shore-corner',
    'wharf-deck',
    'fishing-skiff',
    'sailing-ship',
    'arctic-ground',
    'glacier',
    'swamp-ground',
    'cave-entrance',
    'ruin-column',
  ];
  static final habitatSprites = [
    'frontier-r33-c016',
    'frontier-r33-c017',
    ...HabitatPlant.sprites,
    ...OutdoorAnimal.habitatSprites,
  ];
  static const badlandsSprites = [
    'badlands-layered-face',
    'badlands-broken-face',
    'badlands-low-ledge',
    'badlands-pale-bands',
    'badlands-pale-patches',
    'badlands-crossed-wash',
    'badlands-granular-wash',
    'badlands-angular-silt',
    'badlands-broken-silt',
    'badlands-diagonal-slab',
    'badlands-angular-slab',
    'badlands-two-mark-slab',
  ];
  static const roadArt = {
    5: 0,
    10: 2,
    12: 4,
    9: 5,
    6: 6,
    3: 7,
    13: 8,
    14: 9,
    7: 10,
    11: 11,
    15: 12,
  };
  void frame(
    Canvas canvas,
    String name,
    Cell c,
    Color tint, {
    double opacity = 1,
    int quarterTurns = 0,
  }) {
    if (quarterTurns != 0) {
      canvas.save();
      canvas.translate(c.x * 12.0 + 6, c.y * 12.0 + 6);
      canvas.rotate(quarterTurns * math.pi / 2);
      canvas.translate(-c.x * 12.0 - 6, -c.y * 12.0 - 6);
    }
    art[name]?.render(
      canvas,
      position: Vector2(c.x * 12.0, c.y * 12.0),
      size: Vector2.all(12),
      overridePaint: Paint()
        ..filterQuality = FilterQuality.none
        ..isAntiAlias = false
        ..colorFilter = ColorFilter.mode(
          tint.withValues(alpha: opacity),
          BlendMode.srcIn,
        ),
    );
    if (quarterTurns != 0) canvas.restore();
  }

  final _fringePaint = Paint()..isAntiAlias = false;

  void ground(
    Canvas canvas,
    Landscape scene,
    Cell c, {
    BiomeTransition? transition,
  }) {
    if (transition == null) {
      _ground(canvas, scene, c);
      return;
    }
    final lot = scene.at(c), forest = lot.terrain == Terrain.forest;
    final from = _soil(transition.source, forest);
    final across = _soil(transition.neighbour, forest);
    if (from == across) {
      _ground(canvas, scene, c);
      return;
    }
    final patch =
        (variation(scene.seed, Cell(c.x >> 1, c.y >> 1), 12791) >> 13) % 67;
    final grain = (variation(scene.seed, c, 25747) >> 11) % 33;
    _ground(
      canvas,
      scene,
      c,
      fringeTexture: patch + grain < transition.strength
          ? _fringeTexture(scene, c, lot, transition.neighbour)
          : null,
    );
    canvas.drawRect(
      Rect.fromLTWH(c.x * 12.0, c.y * 12.0, 12, 12),
      _fringePaint..color = across.withValues(alpha: transition.strength / 100),
    );
  }

  static Color _soil(EnvironmentPreset biome, bool forest) =>
      Color(switch ((biome, forest)) {
        (EnvironmentPreset.paintedBadlands, true) => 0xff5e5339,
        (EnvironmentPreset.paintedBadlands, false) => 0xff84694a,
        (EnvironmentPreset.graniteFjord, true) => 0xff354b44,
        (EnvironmentPreset.graniteFjord, false) => 0xff526762,
        (EnvironmentPreset.honeywoodGlades, true) => 0xff394b2d,
        (EnvironmentPreset.honeywoodGlades, false) => 0xff58663b,
        (EnvironmentPreset.chalkHollows, false) => 0xff5a5c45,
        (EnvironmentPreset.braidedRiver, false) => 0xff68614c,
        (EnvironmentPreset.heatherMoor, false) => 0xff4e414c,
        (EnvironmentPreset.tundra, _) => 0xff7e9091,
        (EnvironmentPreset.sunlands, _) => 0xff746548,
        (EnvironmentPreset.emberlands, _) => 0xff3c373e,
        (EnvironmentPreset.wetlands || EnvironmentPreset.saltCoast, _) =>
          0xff354b40,
        (EnvironmentPreset.woodlands || EnvironmentPreset.deepForest, _) =>
          0xff293c30,
        (_, true) => biome.hasLandscapeVariant ? 0xff343d2d : 0xff293c30,
        _ => 0xff2e4032,
      });

  String _fringeTexture(
    Landscape scene,
    Cell cell,
    Lot lot,
    EnvironmentPreset biome,
  ) => switch (biome) {
    EnvironmentPreset.paintedBadlands => 'badlands-crossed-wash',
    EnvironmentPreset.tundra => 'arctic-ground',
    EnvironmentPreset.sunlands ||
    EnvironmentPreset.braidedRiver => 'region-r05-c002',
    EnvironmentPreset.chalkHollows ||
    EnvironmentPreset.graniteFjord ||
    EnvironmentPreset.emberlands => 'region-r05-c017',
    _ =>
      lot.terrain == Terrain.forest
          ? WaterArt.crop(6, 19 + variation(scene.seed, cell, 9134) % 2)
          : 'grass${lot.grass}',
  };

  void _ground(
    Canvas canvas,
    Landscape scene,
    Cell c, {
    String? fringeTexture,
  }) {
    final lot = scene.at(c), x = c.x * 12.0, y = c.y * 12.0;
    final environment = scene.biomeAt(c);
    if (environment?.hasLandscapeVariant == true &&
        lot.terrain != Terrain.water) {
      final (surface, texture, tint) = switch ((environment, lot.terrain)) {
        (EnvironmentPreset.paintedBadlands, _) => _badlandsSurface(scene, c),
        (EnvironmentPreset.graniteFjord, Terrain.rock) => (
          0xff5f656a,
          'region-r05-c009',
          0xffadb3b2,
        ),
        (EnvironmentPreset.graniteFjord, Terrain.forest) => (
          0xff354b44,
          'grass0',
          0xff4c6256,
        ),
        (EnvironmentPreset.graniteFjord, _) => (
          0xff526762,
          'region-r05-c017',
          0xff748980,
        ),
        (EnvironmentPreset.honeywoodGlades, Terrain.forest) => (
          0xff394b2d,
          'grass0',
          0xff4b5e37,
        ),
        (EnvironmentPreset.honeywoodGlades, _) => (
          0xff58663b,
          'grass${lot.grass}',
          0xff828a4f,
        ),
        (_, Terrain.forest) => (0xff343d2d, 'grass0', 0xff4b5438),
        (EnvironmentPreset.chalkHollows, Terrain.rock) => (
          0xff837f72,
          'region-r05-c009',
          0xffc0b9a2,
        ),
        (EnvironmentPreset.chalkHollows, _) => (
          0xff5a5c45,
          'region-r05-c017',
          0xff76775b,
        ),
        (EnvironmentPreset.braidedRiver, Terrain.marsh) => (
          0xff435b50,
          'swamp-ground',
          0xff668173,
        ),
        (EnvironmentPreset.braidedRiver, _) => (
          0xff68614c,
          'region-r05-c002',
          0xff877d62,
        ),
        (EnvironmentPreset.heatherMoor, Terrain.marsh) => (
          0xff3e5149,
          'swamp-ground',
          0xff657660,
        ),
        (EnvironmentPreset.heatherMoor, Terrain.rock) => (
          0xff535158,
          'region-r05-c014',
          0xff90858b,
        ),
        _ => (0xff4e414c, 'grass${lot.grass}', 0xff745c70),
      };
      canvas.drawRect(
        Rect.fromLTWH(x, y, 12, 12),
        Paint()..color = Color(surface),
      );
      frame(canvas, fringeTexture ?? texture, c, Color(tint));
      return;
    }
    if ([
          EnvironmentPreset.sunlands,
          EnvironmentPreset.emberlands,
        ].contains(environment) &&
        lot.terrain != Terrain.water) {
      final arid = environment == EnvironmentPreset.sunlands;
      canvas.drawRect(
        Rect.fromLTWH(x, y, 12, 12),
        Paint()
          ..color = arid ? const Color(0xff746548) : const Color(0xff3c373e),
      );
      frame(
        canvas,
        fringeTexture ??
            (lot.terrain == Terrain.rock
                ? BiomeArt.ground(scene, c)!
                : arid
                ? BiomeArt.crop(5, 2)
                : BiomeArt.crop(5, 17)),
        c,
        arid ? const Color(0xffb8a173) : const Color(0xff7c6d71),
      );
      if (arid &&
          !scene.occupied(c) &&
          lot.terrain == Terrain.ground &&
          variation(scene.seed, c, 20903) % 31 == 0) {
        frame(canvas, 'habitat-cactus', c, const Color(0xff9bab76));
      }
      return;
    }
    if (environment == EnvironmentPreset.caverns) {
      final rock = lot.terrain == Terrain.rock;
      canvas.drawRect(
        Rect.fromLTWH(x, y, 12, 12),
        Paint()
          ..color = rock ? const Color(0xff20232d) : const Color(0xff444553),
      );
      frame(
        canvas,
        rock ? MineArt.crop(13, variation(scene.seed, c, 8622) % 4) : 'dirt',
        c,
        rock ? const Color(0xff545267) : const Color(0xff616071),
      );
      if (rock) {
        for (final n in c.neighbours.where(scene.contains)) {
          if (scene.at(n).terrain == Terrain.rock) continue;
          canvas.drawRect(
            n.x != c.x
                ? Rect.fromLTWH(x + (n.x > c.x ? 11 : 0), y, 1, 12)
                : Rect.fromLTWH(x, y + (n.y > c.y ? 11 : 0), 12, 1),
            Paint()..color = const Color(0xff8c8399),
          );
        }
      } else if (!lot.path &&
          !scene.occupied(c) &&
          variation(scene.seed, c, 700) % 29 == 0) {
        frame(canvas, 'mushroom', c, const Color(0xff829f9d));
      }
      return;
    }
    if (environment == EnvironmentPreset.tundra &&
        lot.terrain != Terrain.water) {
      final glacier = lot.terrain == Terrain.rock;
      canvas.drawRect(
        Rect.fromLTWH(x, y, 12, 12),
        Paint()
          ..color = glacier
              ? const Color(0xff637f8e)
              : lot.terrain == Terrain.marsh
              ? const Color(0xff6f8d96)
              : const Color(0xff7e9091),
      );
      frame(
        canvas,
        fringeTexture ??
            (glacier ? BiomeArt.ground(scene, c)! : 'arctic-ground'),
        c,
        glacier ? const Color(0xff95acb8) : const Color(0xff9aa9a8),
      );
      return;
    }
    final coastal = environment == EnvironmentPreset.saltCoast;
    final wetlands = environment == EnvironmentPreset.wetlands;
    if (scene.oceanWater.contains(c)) {
      _sea(canvas, scene, c);
      return;
    }
    if ((coastal || wetlands) && lot.terrain == Terrain.marsh) {
      canvas.drawRect(
        Rect.fromLTWH(x, y, 12, 12),
        Paint()..color = const Color(0xff3e574d),
      );
      final edge = c.neighbours.any(
        (n) => scene.contains(n) && scene.at(n).terrain == Terrain.water,
      );
      final roll = variation(scene.seed, c, 623) % 19;
      final (cover, tint) = lot.path || lot.place != null
          ? ('swamp-ground', const Color(0xff557263))
          : edge && roll < 7
          ? ('shore-cane', const Color(0xffb5ae79))
          : roll == 8 || roll == 9
          ? ('shore-willow', const Color(0xff92ad86))
          : (
              WaterArt.surface(scene, c) ?? 'swamp-ground',
              const Color(0xff58756a),
            );
      frame(canvas, cover, c, tint);
      return;
    }
    if (lot.terrain == Terrain.water) {
      canvas.drawRect(
        Rect.fromLTWH(x, y, 12, 12),
        Paint()..color = const Color(0xff294d57),
      );
      final lily =
          lot.bridge == null &&
          c.neighbours.any(
            (n) => scene.contains(n) && scene.at(n).terrain == Terrain.marsh,
          ) &&
          variation(scene.seed, c, 761) % 9 < 2;
      frame(
        canvas,
        lily
            ? 'shore-waterlily'
            : (BiomeArt.river(scene, c)?.$1 ??
                  WaterArt.surface(scene, c) ??
                  'water'),
        c,
        lily ? const Color(0xff94bba0) : const Color(0xff3b6670),
        quarterTurns: lily ? 0 : (BiomeArt.river(scene, c)?.$2 ?? 0),
      );
      // stepped shore edges are compositions, not invented source atlas masks.
      for (final n in c.neighbours) {
        if (!scene.contains(n) || scene.at(n).terrain == Terrain.water) {
          continue;
        }
        final edge = n.x < c.x
            ? Rect.fromLTWH(x, y, 1, 12)
            : n.x > c.x
            ? Rect.fromLTWH(x + 11, y, 1, 12)
            : n.y < c.y
            ? Rect.fromLTWH(x, y, 12, 1)
            : Rect.fromLTWH(x, y + 11, 12, 1);
        canvas.drawRect(edge, Paint()..color = const Color(0xff8b9570));
      }
    } else {
      final wet = lot.terrain == Terrain.marsh;
      if (wet || lot.terrain == Terrain.forest || lot.terrain == Terrain.rock) {
        canvas.drawRect(
          Rect.fromLTWH(x, y, 12, 12),
          Paint()
            ..color = wet
                ? const Color(0xff3c5146)
                : lot.terrain == Terrain.forest
                ? const Color(0xff293c30)
                : const Color(0xff46504b),
        );
      }
      frame(
        canvas,
        fringeTexture ??
            WaterArt.surface(scene, c) ??
            BiomeArt.ground(scene, c) ??
            'grass${lot.grass}',
        c,
        wet
            ? const Color(0xff647462)
            : season == Season.winter
            ? const Color(0xff52685b)
            : season == Season.autumn
            ? const Color(0xff5c6140)
            : const Color(0xff344a36),
      );
      if (!wet &&
          !lot.path &&
          lot.cottage == null &&
          lot.place == null &&
          lot.scenery == Scenery.none &&
          variation(scene.seed, c, 29) % 19 == 0) {
        if (season == Season.spring) {
          frame(canvas, 'season-flowers', c, const Color(0xffb8bb88));
        }
        if (season == Season.autumn) {
          frame(canvas, 'autumn-leaf', c, const Color(0xff9f804d));
        }
      }
      if (wet) {
        for (final d in [const Offset(2, 4), const Offset(7, 8)]) {
          canvas.drawRect(
            Rect.fromLTWH(x + d.dx, y + d.dy, 3, 1),
            Paint()..color = const Color(0xff59817c),
          );
        }
      }
      if (lot.terrain == Terrain.rock) {
        frame(
          canvas,
          BiomeArt.ground(scene, c) ?? 'boulder',
          c,
          const Color(0xffa0aaa1),
        );
      }
    }
  }

  (int, String, int) _badlandsSurface(Landscape scene, Cell c) {
    final lot = scene.at(c);
    if (lot.terrain == Terrain.rock) {
      final band =
          (c.y + variation(scene.seed, Cell(c.x ~/ 5, 0), 116) % 2) % 7;
      return switch (band) {
        0 => (0xff9a6650, 'badlands-pale-bands', 0xffd7ad80),
        1 => (0xff90604d, 'badlands-pale-patches', 0xffc79873),
        2 || 3 => (0xff704132, 'badlands-layered-face', 0xffa56449),
        4 || 5 => (0xff804837, 'badlands-broken-face', 0xffb57252),
        _ => (0xff8b513d, 'badlands-low-ledge', 0xffc39163),
      };
    }
    if (lot.terrain == Terrain.forest) {
      return (0xff5e5339, 'grass0', 0xff726345);
    }
    if (lot.terrain == Terrain.marsh) {
      return lot.grass == 0
          ? (0xff645e47, 'badlands-angular-silt', 0xff817d57)
          : (0xff605c44, 'badlands-broken-silt', 0xff7c7856);
    }
    if (!lot.path && lot.place == null && lot.bridge == null) {
      final marker = switch (c) {
        Cell(x: 18, y: 13) => 'badlands-diagonal-slab',
        Cell(x: 21, y: 14) => 'badlands-angular-slab',
        Cell(x: 24, y: 15) => 'badlands-two-mark-slab',
        _ => null,
      };
      if (marker != null) return (0xff826447, marker, 0xffbc966a);
    }
    final wash = variation(scene.seed, Cell(c.x ~/ 3, c.y ~/ 2), 173) % 7;
    return wash < 2
        ? (0xff795c44, 'badlands-granular-wash', 0xff88694b)
        : (0xff84694a, 'badlands-crossed-wash', 0xff947858);
  }

  static String coastFrame(int banks, {bool wave = false}) => switch (banks) {
    1 => 'coast-rdl',
    2 => 'coast-udl',
    3 => 'coast-dl',
    4 => 'coast-url',
    6 => 'shore-corner',
    8 => 'coast-urd',
    9 => 'shore-bend',
    12 => 'coast-ur',
    _ => wave ? 'coast-wave' : 'sea-surface',
  };
  void _sea(Canvas canvas, Landscape scene, Cell c) {
    final x = c.x * 12.0, y = c.y * 12.0;
    final neighbours = [
      Cell(c.x, c.y - 1),
      Cell(c.x + 1, c.y),
      Cell(c.x, c.y + 1),
      Cell(c.x - 1, c.y),
    ];
    var banks = 0;
    for (var i = 0; i < 4; i++) {
      if (scene.contains(neighbours[i]) &&
          scene.at(neighbours[i]).terrain != Terrain.water) {
        banks |= 1 << i;
      }
    }
    final shore = banks != 0;
    const water = Color(0xff254857);
    canvas.drawRect(
      Rect.fromLTWH(x, y, 12, 12),
      Paint()
        ..color = shore ? const Color(0xff777861) : const Color(0xff1b3b48),
    );
    frame(
      canvas,
      coastFrame(
        banks,
        wave: banks == 0 && variation(scene.seed, c, 1139) % 7 == 0,
      ),
      c,
      water,
    );
    if (![0, 1, 2, 3, 4, 6, 8, 9, 12].contains(banks)) {
      // rare opposing/multi-bank channels retain full-size water art with native bank edges.
      for (var i = 0; i < 4; i++) {
        if (banks & (1 << i) == 0) continue;
        canvas.drawRect(switch (i) {
          0 => Rect.fromLTWH(x, y, 12, 2),
          1 => Rect.fromLTWH(x + 10, y, 2, 12),
          2 => Rect.fromLTWH(x, y + 10, 12, 2),
          _ => Rect.fromLTWH(x, y, 2, 12),
        }, Paint()..color = const Color(0xff777861));
      }
    }
  }

  void road(Canvas canvas, Landscape scene, Cell c, {double opacity = 1}) {
    final bridge = scene.at(c).bridge;
    if (bridge != null) {
      frame(
        canvas,
        bridge == BridgeAxis.horizontal ? 'bridge-h' : 'bridge-v',
        c,
        scene.roadCell(c) ? const Color(0xffc1a26a) : const Color(0xff867c64),
        opacity: opacity,
      );
      return;
    }
    if (scene.at(c).road == RoadKind.mineTrack) {
      final isolated = MineArt.mask(scene, c) == 0;
      if (isolated) {
        canvas.save();
        canvas.clipRect(
          Rect.fromLTWH(c.x * 12 + 3, c.y * 12 + 3, 6, 6),
          doAntiAlias: false,
        );
      }
      frame(
        canvas,
        MineArt.track(scene, c),
        c,
        scene.roadCell(c) ? const Color(0xffc1b59d) : const Color(0xff746d60),
        opacity: opacity,
      );
      if (isolated) canvas.restore();
      return;
    }
    final mask = scene.roadMask(c);
    final road = scene.at(c).road;
    final color = Color.lerp(
      const Color(0xff7b7660),
      road == RoadKind.retainedPass
          ? const Color(0xffc5d9dc)
          : road == RoadKind.mountainCut
          ? const Color(0xffbda28b)
          : road == RoadKind.lantern
          ? const Color(0xffb5a08c)
          : road == RoadKind.causeway
          ? const Color(0xffb9c1b6)
          : road == RoadKind.stone
          ? const Color(0xffa3b2ad)
          : road == RoadKind.gardenPath
          ? const Color(0xff8f9f65)
          : const Color(0xffbba47d),
      scene.activePaths.contains(c) ? 1 : 0,
    )!.withValues(alpha: opacity);
    var index = roadArt[mask];
    if (index == 0 || index == 2) {
      index = index! + variation(scene.seed, c, 5) % 2;
    }
    if (index != null) {
      frame(canvas, 'road$index', c, color);
      if (road != RoadKind.dirt) {
        for (final d in [const Offset(4, 4), const Offset(7, 7)]) {
          canvas.drawRect(
            Rect.fromLTWH(
              c.x * 12 + d.dx,
              c.y * 12 + d.dy,
              road == RoadKind.stone ? 2 : 1,
              1,
            ),
            Paint()
              ..color =
                  (road == RoadKind.stone
                          ? const Color(0xff657c78)
                          : const Color(0xffe5d3a0))
                      .withValues(alpha: opacity),
          );
        }
      }
    } else {
      // clip a matching straight road to a short, stepped end cap.
      final x = c.x * 12.0, y = c.y * 12.0;
      final cap = Path()
        ..addRect(Rect.fromLTWH(x + 4, y + 3, 4, 6))
        ..addRect(Rect.fromLTWH(x + 3, y + 4, 6, 4));
      if (mask == 1) cap.addRect(Rect.fromLTWH(x, y, 12, 6));
      if (mask == 2) cap.addRect(Rect.fromLTWH(x + 6, y, 6, 12));
      if (mask == 4) cap.addRect(Rect.fromLTWH(x, y + 6, 12, 6));
      if (mask == 8) cap.addRect(Rect.fromLTWH(x, y, 6, 12));
      canvas.save();
      canvas.clipPath(cap, doAntiAlias: false);
      frame(
        canvas,
        mask == 1 || mask == 4 ? 'road0' : 'road2',
        c,
        color,
        opacity: opacity,
      );
      canvas.restore();
    }
    if (road.mountainPass) {
      frame(
        canvas,
        road == RoadKind.retainedPass
            ? 'mountain-retaining-wall'
            : 'mountain-trail-marker',
        c,
        const Color(0xffd5c5a2),
        opacity: opacity,
      );
    }
    if (road == RoadKind.lantern) {
      canvas.drawRect(
        Rect.fromLTWH(c.x * 12 + 1, c.y * 12 + 2, 2, 2),
        Paint()..color = const Color(0xffe1c67b).withValues(alpha: opacity),
      );
    }
  }

  void cottage(
    Canvas canvas,
    Landscape scene,
    Cell c,
    int variant, {
    double opacity = 1,
    bool bodyOnly = false,
    bool groundOnly = false,
  }) {
    final x = c.x * 12.0, y = c.y * 12.0;
    final access = scene.access(c);
    if (!bodyOnly) {
      canvas.drawRect(
        Rect.fromLTWH(x + 1, y + 3, 10, 9),
        Paint()..color = const Color(0xff746345).withValues(alpha: opacity),
      );
      frame(canvas, 'dirt', c, const Color(0xff8b7954), opacity: opacity);
      if (access != null) {
        final end = Offset((access.x + .5) * 12, (access.y + .5) * 12);
        canvas.drawLine(
          Offset(x + 6, y + 8),
          end,
          Paint()
            ..color = const Color(0xffa7946e).withValues(alpha: opacity)
            ..strokeWidth = 2
            ..isAntiAlias = false,
        );
      }
      canvas.drawRect(
        Rect.fromLTWH(x + 3, y + 10, 8, 2),
        Paint()..color = const Color(0xff1d2924).withValues(alpha: opacity),
      );
    }
    if (groundOnly) return;
    frame(
      canvas,
      housingFrame(scene, c, variant),
      c,
      HousingAppearance.colour(scene.seed, scene.cottageKey(c)),
      opacity: opacity,
    );
    if (access == null && opacity == 1) {
      canvas.drawRect(
        Rect.fromLTWH(x + 8, y + 1, 4, 3),
        Paint()..color = const Color(0xffe2c477),
      );
      canvas.drawRect(
        Rect.fromLTWH(x + 9, y + 2, 2, 1),
        Paint()..color = const Color(0xff403d30),
      );
    }
  }

  static String housingFrame(Landscape scene, Cell cell, int variant) {
    if (variant != Tool.rowHouse.housingVariant) return 'cottage$variant';
    bool rowHouseAt(int x) {
      final at = Cell(x, cell.y);
      return scene.contains(at) && scene.at(at).cottage == variant;
    }

    var start = cell.x;
    while (rowHouseAt(start - 1)) {
      start--;
    }
    if ((cell.x - start).isOdd) return 'row-house-right';
    return rowHouseAt(cell.x + 1) ? 'row-house-left' : 'cottage$variant';
  }

  static String windmillFrame(Landscape world, Cell cell) =>
      Appearance.identityHash(world.at(cell).placeId!) % 2 == 0
      ? 'windmill-a'
      : 'windmill-b';

  static String festivalFrame(Season season) => switch (season) {
    Season.spring => 'festival-r27-c027',
    Season.summer => 'festival-r27-c029',
    Season.autumn => 'festival-r27-c028',
    Season.winter => 'festival-r27-c032',
  };

  static const exteriors = <Place, (String, Color)>{
    Place.boundaryPanel: ('boundary-r00-c026', Color(0xffc6ad82)),
    Place.stockade: ('boundary-r05-c028', Color(0xffc6ad82)),
    Place.barFence: ('boundary-r40-c006', Color(0xffc6ad82)),
    Place.boundaryTower: ('boundary-r02-c026', Color(0xffc6ad82)),
    Place.frontierGate: ('boundary-r01-c009', Color(0xffc6ad82)),
    Place.wideFrontierGate: ('boundary-r01-c002', Color(0xffc6ad82)),
    Place.foragingCamp: ('frontier-r33-c016', Color(0xffb4c68b)),
    Place.rangerLodge: ('frontier-r33-c017', Color(0xffa0b9af)),
    Place.cultivatedBed: ('water-r06-c002', Color(0xffb29c6c)),
    Place.trough: ('water-r32-c004', Color(0xff91b9bc)),
    Place.cistern: ('water-r32-c006', Color(0xff91b9bc)),
    Place.washPlace: ('water-r32-c007', Color(0xffb2c4c1)),
    Place.mineDepot: ('mine-r02-c069', Color(0xffc3b390)),
    Place.tailor: ('weaver-house', Color(0xffc6aacb)),
    Place.wardrobe: ('weaver-house', Color(0xffb0c0d0)),
    Place.apothecary: ('weaver-house', Color(0xffa6c6a3)),
    Place.fieldClinic: ('field-clinic', Color(0xffa9c3c8)),
    Place.councilHouse: ('council-house', Color(0xffe2bf88)),
    Place.alchemist: ('civic-archive', Color(0xffb6a2d0)),
    Place.jeweller: ('stall-tools', Color(0xffdfc18c)),
    Place.bakehouse: ('carpenter-shop', Color(0xffd4af81)),
    Place.communityKitchen: ('inn', Color(0xffc59b8b)),
    Place.foodStall: ('stall-pottery', Color(0xffa4c18a)),
    Place.festivalGarden: ('festival-r27-c029', Color(0xffb9c997)),
    Place.windmill: ('windmill-a', Color(0xffd0ba8e)),
    Place.pyramidalHall: ('landmark-pyramid', Color(0xffd2bd90)),
    Place.domedPavilion: ('landmark-pavilion', Color(0xffb4c6b4)),
    Place.terracedShrine: ('landmark-terrace', Color(0xffc7ad91)),
    Place.fortifiedGate: ('landmark-fortified-gate', Color(0xffb8bfba)),
    Place.stoneRetreat: ('landmark-retreat', Color(0xffa4b5c1)),
    Place.potteryStall: ('stall-pottery', Color(0xffcfb38c)),
    Place.leatherStall: ('stall-leather', Color(0xffc49d7f)),
    Place.toolStall: ('stall-tools', Color(0xffabc0b7)),
    Place.ferryLanding: ('ferry-landing', Color(0xffa9b5aa)),
    Place.forum: ('civic-forum', Color(0xffc7bb92)),
    Place.archive: ('civic-archive', Color(0xffa8bcb7)),
    Place.chapel: ('civic-chapel', Color(0xffc8ad94)),
    Place.domedSanctuary: ('civic-dome', Color(0xffa7bbae)),
    Place.steppedShrine: ('civic-stepped', Color(0xffc8bb9b)),
    Place.pagoda: ('civic-tiered', Color(0xffc7bb92)),
    Place.civicPalace: ('civic-palace', Color(0xffa8bcb7)),
    Place.citadel: ('civic-citadel', Color(0xffc8ad94)),
    Place.ancientColumn: ('civic-column', Color(0xffa7bbae)),
    Place.ceremonialGate: ('civic-gate', Color(0xffc8bb9b)),
    Place.waysideChapel: ('civic-cross-chapel', Color(0xffc7bb92)),
    Place.starShrine: ('civic-star-chapel', Color(0xffa8bcb7)),
    Place.memorial: ('civic-memorial', Color(0xffc8ad94)),
    Place.surveyCamp: ('mountain-survey-camp', Color(0xffe0bb7c)),
    Place.roadLantern: ('reading-lantern', Color(0xffeed196)),
    Place.workshop: ('workshop', Color(0xffb5beb6)),
    Place.lumberCamp: ('workshop', Color(0xffa7be83)),
    Place.mineralWorks: ('workshop', Color(0xffa5bac5)),
    Place.forge: ('workshop', Color(0xffe5a775)),
    Place.duckPond: ('shore-waterlily', Color(0xffafd0bb)),
    Place.wetlandSanctuary: ('yard-gate', Color(0xff9fbca8)),
    Place.weaver: ('weaver-house', Color(0xffc0a3c4)),
    Place.carpenter: ('carpenter-shop', Color(0xffdfb77e)),
    Place.market: ('market', Color(0xffdbab78)),
    Place.hall: ('hall', Color(0xffc4b0ca)),
    Place.commons: ('hall', Color(0xffe1cba4)),
    Place.firehouse: ('firehouse', Color(0xffd49d82)),
    Place.watchpost: ('watchpost', Color(0xffd5c38e)),
    Place.refuge: ('refuge-gate', Color(0xffb9c9a1)),
    Place.inn: ('inn', Color(0xffc5b9a0)),
    Place.wellCourt: ('court-well', Color(0xffafd0c9)),
    Place.kennel: ('yard-kennel', Color(0xffc98e68)),
    Place.pasture: ('yard-fence', Color(0xffbd9d70)),
    Place.chickenCoop: ('yard-gate', Color(0xffdfae78)),
    Place.loadingYard: ('yard-gravel', Color(0xff9a9690)),
    Place.granary: ('workshop', Color(0xffd8c088)),
    Place.quarry: ('workshop', Color(0xffa8a49c)),
    Place.storehouse: ('workshop', Color(0xffb08a60)),
    Place.fountainSquare: ('fountain-square', Color(0xffa8d7d5)),
    Place.gatePlaza: ('gate-arch', Color(0xffdad1ab)),
    Place.readingRoom: ('hall', Color(0xffe2c496)),
    Place.musicHall: ('music-bellhouse', Color(0xffd9c2d9)),
    Place.fishingWharf: ('wharf-deck', Color(0xffb4a374)),
    Place.cargoWharf: ('wharf-deck', Color(0xffdfba82)),
    Place.ruinCourt: ('ruin-column', Color(0xffc1b8ab)),
  };

  static const contents = <Place, List<(String, String)>>{
    Place.potteryStall: [('stall-urn', 'Urn'), ('stall-pot', 'Pot')],
    Place.leatherStall: [('stall-hide', 'Stretched hide')],
    Place.toolStall: [('stall-knife', 'Knife'), ('stall-bucket', 'Bucket')],
    Place.weaver: [
      ('craft-loom', 'Loom'),
      ('craft-mannequin', 'Fitting stand'),
      ('craft-shears', 'Shears'),
    ],
    Place.carpenter: [
      ('craft-saw', 'Saw'),
      ('craft-hammer', 'Hammer'),
      ('craft-nails', 'Nails'),
    ],
    Place.mineralWorks: [
      ('craft-pickaxe', 'Pickaxe'),
      ('craft-shovel', 'Shovel'),
    ],
    Place.inn: [
      ('room-cooking-fire', 'Kitchen fire'),
      ('room-goblet', 'Tableware'),
      ('craft-broom', 'Broom'),
    ],
    Place.wellCourt: [
      ('court-table', 'Table'),
      ('court-stool', 'Stool'),
      ('court-shrub', 'Shrub'),
    ],
    Place.pasture: [('yard-fork', 'Pitchfork'), ('yard-gate', 'Gate')],
    Place.chickenCoop: [('yard-nest', 'Nest')],
    Place.garden: [
      ('craft-hoe', 'Hoe'),
      ('craft-rake', 'Rake'),
      ('craft-shovel', 'Shovel'),
      ('plot-scarecrow', 'Scarecrow'),
      ('plot-watering-can', 'Watering can'),
      ('plot-wheelbarrow', 'Wheelbarrow'),
    ],
    Place.forge: [
      ('forge-anvil', 'Anvil'),
      ('forge-boiler', 'Boiler'),
      ('forge-tongs', 'Tongs'),
    ],
    Place.gatePlaza: [('gate-sign', 'Signpost')],
    Place.readingRoom: [
      ('reading-bookcase', 'Bookcase'),
      ('reading-hearth', 'Hearth'),
      ('reading-lantern', 'Lantern'),
    ],
    Place.musicHall: [
      ('music-table', 'Long table'),
      ('music-harp', 'Harp'),
      ('music-flute', 'Flute'),
    ],
    Place.fishingWharf: [('fishing-rod', 'Fishing rod')],
    Place.cargoWharf: [('ship-helm', 'Helm'), ('ship-mast', 'Mast')],
  };

  void monument(Canvas canvas, Cell cell, {required bool connected}) {
    final x = cell.x * 12.0, y = cell.y * 12.0;
    canvas.drawRect(
      Rect.fromLTWH(x + 7, y + 4, 5, 8),
      Paint()..color = const Color(0xff273328),
    );
    art['regional-monument']?.render(
      canvas,
      position: Vector2(x + 4, y + 4),
      size: Vector2.all(8),
      overridePaint: Paint()
        ..filterQuality = FilterQuality.none
        ..isAntiAlias = false
        ..colorFilter = ColorFilter.mode(
          connected ? const Color(0xffffd777) : const Color(0xffabb3aa),
          BlendMode.srcIn,
        ),
    );
  }

  final _cloth = Paint()..isAntiAlias = false;
  void _openMarket(Canvas canvas, double x, double y) {
    const cream = Color(0xffffebae), red = Color(0xffdc7450);
    canvas.drawRect(Rect.fromLTWH(x + 1, y + 1, 4, 1), _cloth..color = cream);
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTWH(x + i * 2, y + 2, 2, i == 1 ? 4 : 3),
        _cloth..color = i == 1 ? cream : red,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(x + 8, y + 4, 2, 2),
      _cloth..color = const Color(0xffffd060),
    );
  }

  void place(
    Canvas canvas,
    Landscape scene,
    Cell c, {
    double opacity = 1,
    double? harvestAge,
    bool gatheringActive = false,
    bool working = false,
  }) {
    final place = scene.at(c).place;
    final x = c.x * 12.0, y = c.y * 12.0;
    final bounds = Rect.fromLTWH(x, y, 12, 12);
    final paving = switch (place) {
      Place.garden || Place.mushroomFarm => const Color(0xff6c6144),
      Place.pasture || Place.chickenCoop => const Color(0xff5e533c),
      Place.loadingYard => const Color(0xff504d4b),
      Place.fountainSquare => const Color(0xff4c665f),
      Place.gatePlaza => const Color(0xff5a6552),
      Place.readingRoom => const Color(0xff584737),
      Place.musicHall => const Color(0xff514657),
      Place.fishingWharf || Place.cargoWharf => const Color(0xff405753),
      Place.ruinCourt => const Color(0xff55584d),
      _ => const Color(0xff456347),
    };
    canvas.drawRect(
      bounds.deflate(.5),
      Paint()..color = paving.withValues(alpha: opacity),
    );
    final exterior = exteriors[place];
    if (boundaryPlaces.contains(place)) {
      frame(
        canvas,
        BoundaryArt.frame(scene, c),
        c,
        const Color(0xffc6ad82),
        opacity: opacity,
      );
      if (place == Place.wideFrontierGate) {
        final entry = Cell(c.x + 1, c.y);
        if (scene.contains(entry) && scene.at(entry).path) {
          frame(
            canvas,
            BoundaryArt.crop(1, scene.closures.contains(entry) ? 7 : 3),
            entry,
            const Color(0xffc6ad82),
            opacity: opacity,
          );
        }
      }
    } else if (place?.habitatPlant == true) {
      frame(
        canvas,
        HabitatPlant.sprite(place!, scene.at(c).placeId!, scene.seed),
        c,
        HabitatPlant.tint(place),
        opacity: opacity,
      );
    } else if (place == Place.festivalGarden) {
      frame(
        canvas,
        festivalFrame(season),
        c,
        const Color(0xffb9c997),
        opacity: opacity,
      );
    } else if (exterior != null) {
      frame(
        canvas,
        place == Place.cultivatedBed
            ? WaterArt.crop(6, 2 + variation(scene.seed, c, 9135) % 13)
            : place == Place.trough
            ? WaterArt.trough(scene, c)
            : place == Place.windmill
            ? windmillFrame(scene, c)
            : exterior.$1,
        c,
        exterior.$2,
        opacity: opacity,
      );
      if (place == Place.market && working && opacity == 1) {
        _openMarket(canvas, x, y);
      }
    } else if (place == Place.apiary) {
      for (var i = 0; i < 3; i++) {
        canvas.drawRect(
          Rect.fromLTWH(x + 2 + i * .5, y + 9 - i * 2, 8.0 - i, 1.5),
          Paint()..color = const Color(0xffc6a167).withValues(alpha: opacity),
        );
      }
      canvas.drawRect(
        Rect.fromLTWH(x + 5, y + 9, 2, 1),
        Paint()..color = const Color(0xff433d34).withValues(alpha: opacity),
      );
    } else if (place == Place.garden || place == Place.mushroomFarm) {
      for (final row in [3.0, 7.0]) {
        canvas.drawRect(
          Rect.fromLTWH(x + 1, y + row, 10, 2),
          Paint()..color = const Color(0xff493e2e).withValues(alpha: opacity),
        );
      }
      final (crop, tint) = place == Place.mushroomFarm
          ? (
              'plot-button-mushroom',
              working ? const Color(0xffe9bad4) : const Color(0xffbaa3be),
            )
          : switch (season) {
              Season.spring => ('plot-greens', const Color(0xffbbd887)),
              Season.summer => ('plot-corn', const Color(0xffecce79)),
              Season.autumn => ('plot-wheat', const Color(0xffe8b26c)),
              Season.winter => ('plot-cabbage', const Color(0xffb9d3aa)),
            };
      frame(canvas, crop, c, tint, opacity: opacity);
    } else {
      final (tree, tint) = switch (season) {
        Season.autumn => ('oak', const Color(0xffc59a5f)),
        Season.winter => ('oak-winter', const Color(0xffbec9be)),
        _ => ('oak', const Color(0xffa4b878)),
      };
      frame(canvas, tree, c, tint, opacity: opacity);
    }
    if (gatheringActive || harvestAge != null && harvestAge < 1) {
      canvas.drawRect(
        bounds.inflate(.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .5
          ..color = const Color(0xffeed088).withValues(alpha: opacity),
      );
    }
    if (scene.access(c) == null && opacity == 1) {
      canvas.drawRect(
        bounds.deflate(.2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .5
          ..color = const Color(0xffe2c477),
      );
    }
  }

  static String frameFor(Tool tool) => switch (tool) {
    Tool.shadeGrove => 'habitat-tree',
    Tool.palmGrove => 'habitat-palm-a',
    Tool.meadow => 'habitat-clover',
    Tool.reedGarden => 'habitat-leafy-shoot',
    Tool.dryGarden => 'habitat-cactus',
    Tool.flowerBed => 'habitat-red-flower',
    Tool.plantNursery => 'habitat-young-plant',
    Tool.coniferGrove => 'habitat-tall-conifer',
    Tool.cottage ||
    Tool.chimneyCottage ||
    Tool.clayCottage ||
    Tool.rowHouse ||
    Tool.gableCottage ||
    Tool.courtyardHouse => 'cottage${tool.housingVariant}',
    Tool.garden => 'plot-corn',
    Tool.green || Tool.plant => 'oak',
    Tool.mushroomFarm => 'plot-button-mushroom',
    Tool.apiary => 'hive-bee',
    Tool.repair => 'workshop',
    Tool.remove || Tool.clear => 'clear',
    Tool.bridge => 'bridge-h',
    Tool.mountainCut => 'mountain-trail-marker',
    Tool.retainedPass => 'mountain-retaining-wall',
    _ => exteriors[tool.place]?.$1 ?? 'road2',
  };
  static final Map<Tool, Landscape> samples = {
    for (final tool in Tool.values)
      tool: Landscape(202, 3, 4, [
        for (var y = 0; y < 4; y++)
          for (var x = 0; x < 3; x++)
            y == 2
                ? Lot(
                    path: true,
                    road: tool.isRoad ? tool.roadKind : RoadKind.dirt,
                  )
                : x == 1 && y == 1 && !tool.isRoad && tool != Tool.remove
                ? Lot(
                    trace: Trace.pad,
                    cottage: tool.housingVariant,
                    cottageId: tool.housingVariant == null ? null : 'home-1',
                    place: tool.place,
                    placeId: tool.place == null
                        ? null
                        : '${tool.place!.name}-1',
                  )
                : const Lot(),
      ], nextCottageId: 2),
  };
  void thumbnail(Canvas canvas, Tool tool) {
    final c = tool.isRoad ? const Cell(1, 2) : const Cell(1, 1),
        scene = samples[tool]!;
    canvas.save();
    canvas.translate(-c.x * 12.0, -c.y * 12.0);
    if (tool == Tool.bridge) {
      canvas.drawRect(
        Rect.fromLTWH(c.x * 12.0, c.y * 12.0, 12, 12),
        Paint()..color = const Color(0xff294d57),
      );
      frame(canvas, 'bridge-h', c, const Color(0xffc1a26a));
    } else if (tool == Tool.plant) {
      frame(canvas, 'oak', c, const Color(0xff83a66c));
    } else if (tool == Tool.repair) {
      frame(canvas, 'workshop', c, const Color(0xffe8cc8d));
    } else if (tool == Tool.clear) {
      frame(canvas, 'clear', c, const Color(0xffb7c78d));
    } else if (tool.isRoad) {
      road(canvas, scene, c);
    } else if (tool.housingVariant != null) {
      cottage(canvas, scene, c, tool.housingVariant!);
    } else if (tool == Tool.remove) {
      frame(canvas, 'clear', c, const Color(0xff9fad97));
    } else {
      place(canvas, scene, c);
    }
    canvas.restore();
  }
}
