import 'dart:ui';

import 'appearance.dart';
import 'model.dart';

class OutdoorAnimal {
  final String sprite;
  final Color tint;
  final int stagger;
  const OutdoorAnimal(this.sprite, this.tint, [this.stagger = 0]);

  static const dog = OutdoorAnimal('yard-dog', Color(0xfff1d69b));
  static const goat = OutdoorAnimal('yard-goat', Color(0xfff2dfb7));
  static const pig = OutdoorAnimal('yard-pig', Color(0xffe7ae9c), 8);
  static const chicken = OutdoorAnimal('yard-chicken', Color(0xfff6e3ad));
  static const horse = OutdoorAnimal('yard-horse', Color(0xffe0b98e));
  static const llama = OutdoorAnimal('yard-llama', Color(0xffe1d9bc), 8);
  static const bee = OutdoorAnimal('hive-bee', Color(0xfff2d48d));
  static const crab = OutdoorAnimal('shore-crab', Color(0xffe5a485));

  static const duck = OutdoorAnimal('habitat-duck', Color(0xffebd59b));
  static const rooster = OutdoorAnimal('habitat-rooster', Color(0xffdfa674), 4);
  static const youngRabbit = OutdoorAnimal(
    'habitat-young-rabbit',
    Color(0xffc8c1a5),
    6,
  );
  static const cow = OutdoorAnimal('habitat-cow', Color(0xffd4b18c), 12);
  static const hawk = OutdoorAnimal('habitat-hawk', Color(0xffbdac8e), 8);
  static const butterfly = OutdoorAnimal(
    'habitat-butterfly',
    Color(0xffd0a6cb),
    2,
  );
  static const snail = OutdoorAnimal('habitat-snail', Color(0xffcdb18b), 10);
  static const beetle = OutdoorAnimal('habitat-beetle', Color(0xffb9b78a), 5);
  static const hippo = OutdoorAnimal('habitat-hippo', Color(0xffaaaebb), 7);
  static const mouse = OutdoorAnimal('habitat-mouse', Color(0xffc7b8a1), 1);
  static const dolphinFish = OutdoorAnimal(
    'habitat-dolphin-fish',
    Color(0xff81cbd2),
    2,
  );
  static const turkey = OutdoorAnimal('habitat-turkey', Color(0xffd5bb8c), 3);
  static const elephant = OutdoorAnimal(
    'habitat-elephant',
    Color(0xffb2b8b4),
    4,
  );
  static const blueAquatic = OutdoorAnimal(
    'habitat-blue-aquatic',
    Color(0xff83b7cc),
    5,
  );
  static const spinyVisitor = OutdoorAnimal(
    'habitat-spiny-visitor',
    Color(0xffc3ae8c),
    6,
  );
  static const lizard = OutdoorAnimal('habitat-lizard', Color(0xff8bbba3), 7);
  static const hornet = OutdoorAnimal('habitat-hornet', Color(0xffe9c56c), 8);
  static const butterflyRose = OutdoorAnimal(
    'habitat-butterfly-rose',
    Color(0xffd591b8),
    9,
  );
  static const butterflyBlue = OutdoorAnimal(
    'habitat-butterfly-blue',
    Color(0xff9ecbdc),
    10,
  );
  static const round3 = [
    mouse,
    dolphinFish,
    turkey,
    elephant,
    blueAquatic,
    spinyVisitor,
    lizard,
    hornet,
    butterflyRose,
    butterflyBlue,
  ];
  static const frontier = [
    OutdoorAnimal('frontier-r14-c012', Color(0xffc1be9e), 0),
    OutdoorAnimal('frontier-r14-c014', Color(0xffc1be9e), 1),
    OutdoorAnimal('frontier-r14-c024', Color(0xffc1be9e), 2),
    OutdoorAnimal('frontier-r15-c000', Color(0xffc1be9e), 3),
    OutdoorAnimal('frontier-r15-c005', Color(0xffc1be9e), 4),
    OutdoorAnimal('frontier-r15-c009', Color(0xffc1be9e), 5),
    OutdoorAnimal('frontier-r15-c010', Color(0xffc1be9e), 6),
    OutdoorAnimal('frontier-r15-c011', Color(0xffc1be9e), 7),
  ];
  static List<OutdoorAnimal> forOutpost(Place kind, int seed, String id) {
    if (kind != Place.foragingCamp && kind != Place.rangerLodge) {
      return const [];
    }
    final offset = kind == Place.foragingCamp ? 0 : 4;
    final first = Appearance.identityHash('$seed:$id:fauna') % 4;
    return [frontier[offset + first], frontier[offset + (first + 1) % 4]];
  }

  static const wingedVisitors = [
    OutdoorAnimal('life-r15-c012', Color(0xffc4d5ae)),
    OutdoorAnimal('life-r15-c013', Color(0xffb0d5c2), 3),
    OutdoorAnimal('life-r15-c014', Color(0xffd5d7b2), 6),
  ];
  static const habitat = [
    ...wingedVisitors,
    ...frontier,
    ...round3,
    duck,
    rooster,
    youngRabbit,
    cow,
    hawk,
    butterfly,
    snail,
    beetle,
    hippo,
  ];
  static Iterable<String> get habitatSprites => habitat.map((a) => a.sprite);
  String get species => sprite.replaceFirst('habitat-', '');
  String get label => switch (species) {
    'life-r15-c012' => 'Pale winged visitor A',
    'life-r15-c013' => 'Pale winged visitor B',
    'life-r15-c014' => 'Rounded-wing visitor',
    'frontier-r14-c012' => 'Woodland visitor 1',
    'frontier-r14-c014' => 'Woodland visitor 2',
    'frontier-r14-c024' => 'Woodland visitor 3',
    'frontier-r15-c000' => 'Woodland visitor 4',
    'frontier-r15-c005' => 'Woodland visitor 5',
    'frontier-r15-c009' => 'Woodland visitor 6',
    'frontier-r15-c010' => 'Woodland visitor 7',
    'frontier-r15-c011' => 'Woodland visitor 8',

    'mouse' => 'Mouse',
    'dolphin-fish' => 'Dolphin / fish',
    'turkey' => 'Turkey',
    'elephant' => 'Elephant',
    'blue-aquatic' => 'Blue aquatic visitor',
    'spiny-visitor' => 'Spiny woodland visitor',
    'lizard' => 'Lizard',
    'hornet' => 'Hornet',
    'butterfly-rose' => 'Rose butterfly',
    'butterfly-blue' => 'Blue butterfly',
    'young-rabbit' => 'Young rabbit',
    'butterfly' => 'Winged pollinator',
    'beetle' => 'Compost beetle',
    'snail' => 'Garden snail',
    'duck' => 'Duck',
    'rooster' => 'Rooster',
    'cow' => 'Cow',
    'hawk' => 'Hawk',
    'hippo' => 'Hippo',
    _ => sprite,
  };

  static List<OutdoorAnimal> forPlace(Place? place) => switch (place) {
    Place.kennel => const [dog],
    Place.pasture => const [goat, pig],
    Place.chickenCoop => const [chicken],
    Place.loadingYard => const [horse, llama],
    Place.apiary => const [bee],
    Place.fishingWharf => const [crab],
    _ => const [],
  };

  OutdoorAnimalPose? pose({
    required Landscape world,
    required Cell home,
    required Cell approach,
    required String id,
    required double clock,
    bool greeting = false,
  }) {
    final phase = (clock + Appearance.identityHash(id) % 16 + stagger) % 16;
    if (phase >= 8 && !greeting) return null;
    if (habitat.contains(this)) {
      final aquatic =
          this == duck ||
          this == hippo ||
          this == dolphinFish ||
          this == blueAquatic;
      final water =
          home.neighbours
              .followedBy(home.neighbours.expand((c) => c.neighbours))
              .toSet()
              .where(
                (c) =>
                    world.contains(c) &&
                    world.at(c).terrain == Terrain.water &&
                    !world.occupied(c),
              )
              .toList()
            ..sort(
              (a, b) => variation(
                world.seed,
                a,
                stagger + 811,
              ).compareTo(variation(world.seed, b, stagger + 811)),
            );
      if (aquatic && water.isEmpty) return null;
      final start = aquatic ? water.first : approach;
      final next =
          (aquatic
                  ? start.neighbours.where((c) => water.contains(c))
                  : world
                        .pathNeighbours(start, ferries: false)
                        .where(world.activePaths.contains))
              .toList();
      final end = next.isEmpty
          ? start
          : next[Appearance.identityHash('$id:$sprite') % next.length];
      final t = phase % 8;
      final progress = t < 2
          ? 0.0
          : t < 4
          ? (t - 2) / 2
          : t < 6
          ? (6 - t) / 2
          : 0.0;
      final feet = Offset(
        (start.x + .5 + (end.x - start.x) * progress) * 12,
        (start.y + 1 + (end.y - start.y) * progress) * 12 - 1,
      );
      return OutdoorAnimalPose(
        this,
        feet,
        end.x == start.x
            ? 1
            : ((t < 4 ? 1 : -1) * (end.x - start.x)).sign.toDouble(),
      );
    }
    if (this == crab) {
      final shore = home.neighbours
          .followedBy(home.neighbours.expand((c) => c.neighbours))
          .where(
            (c) =>
                world.contains(c) &&
                !world.occupied(c) &&
                world.at(c).terrain.roadAllowed &&
                world.at(c).scenery == Scenery.none &&
                c.neighbours.any(world.oceanWater.contains),
          )
          .firstOrNull;
      if (shore == null) return null;
      final facing = phase < 4 ? 1.0 : -1.0;
      final feet = Offset(
        (shore.x + .5) * 12 - facing * (phase.floor() % 2),
        (shore.y + 1) * 12 - 1,
      );
      return OutdoorAnimalPose(this, feet, facing);
    }
    final gate = Offset(
      (home.x - approach.x) * 4.5,
      (home.y - approach.y) * 4.5,
    );
    final centre =
        Offset((approach.x + .5) * 12, (approach.y + .5) * 12) + gate * .2;
    final route = world
        .pathNeighbours(approach, ferries: false)
        .where(world.activePaths.contains);
    final next = route.isEmpty ? approach : route.first;
    final excursion = Offset(
      (next.x - approach.x) * 12.0,
      (next.y - approach.y) * 12.0,
    );
    final feet =
        centre +
        switch (phase) {
          < 1.5 => gate * (1 - phase / 1.5),
          < 3.5 => excursion * ((phase - 1.5) / 2),
          < 4.5 => excursion,
          < 6.5 => excursion * ((6.5 - phase) / 2),
          < 8 => gate * ((phase - 6.5) / 1.5),
          _ => gate,
        };
    final facing = excursion.dx == 0 || greeting
        ? gate.dx < 0
              ? -1.0
              : 1.0
        : (phase < 4.5 ? excursion.dx : -excursion.dx).sign;
    return OutdoorAnimalPose(this, feet, facing);
  }
}

class OutdoorAnimalPose {
  final OutdoorAnimal animal;
  final Offset feet;
  final double facing;
  const OutdoorAnimalPose(this.animal, this.feet, this.facing);
}
