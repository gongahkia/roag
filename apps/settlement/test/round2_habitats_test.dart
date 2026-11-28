import 'dart:convert';
import 'dart:io';

import 'package:roag_settlement/world_creation.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/appearance.dart';
import 'package:roag_settlement/build_art.dart';
import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/habitat_art.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/outdoor_animals.dart';
import 'package:roag_settlement/peoples.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/rules.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'local_village_test.dart' show advanceRegion;

String id(Colony c, int x, int y) => c.world.at(Cell(x, y)).placeId!;
void until(SettlementRegion r, bool Function() done) {
  r.setSpeed(1);
  for (var i = 0; i < 3500 && !done(); i++) {
    r.update(.05);
  }
  r.setSpeed(0);
  expect(done(), isTrue);
}

void main() {
  test(
    'all 28 selected sources have loaded 12px habitat or actor bindings',
    () {
      final ledger = jsonDecode(
        File('../../docs/world-builder/sprite-selections/round-02-plan.json')
            .readAsStringSync(),
      );
      final manifest =
          jsonDecode(File('assets/manifest.json').readAsStringSync())['frames']
              as Map;
      final selected = ledger['slices'][1]['sprites'] as List;
      expect(selected, hasLength(28));
      for (final s in selected) {
        final bindings = manifest.entries
            .where((e) => e.value['id'] == s['id'])
            .toList();
        expect(bindings, isNotEmpty, reason: s['id']);
        expect(
          bindings.any(
            (e) =>
                BuildArt.habitatSprites.contains(e.key) ||
                Appearance.habitatBodies.any(
                  (b) => e.key.toString().startsWith('person-$b-'),
                ),
          ),
          isTrue,
          reason: s['id'],
        );
        for (final b in bindings) {
          expect(b.value['rect'], s['rect']);
          expect((b.value['rect'] as List).skip(2), [12, 12]);
        }
      }
      for (final p in HabitatPlant.variants.keys) {
        expect({
          for (var i = 0; i < 200; i++) HabitatPlant.sprite(p, 'place-$i', 202),
        }, HabitatPlant.variants[p]!.toSet());
      }
    },
  );
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} habitats cost coins only in Survival, require outdoor water, and Undo preserves forms',
      () {
        final r = habitatTown(mode, populated: false),
            c = r.capital.colony,
            money = c.session.money;
        expect(
          c.session.preview(Tool.duckPond, const Cell(2, 16)).valid,
          isFalse,
        );
        expect(
          c.session.preview(Tool.wetlandSanctuary, const Cell(2, 16)).valid,
          isFalse,
        );
        paint(c, Tool.duckPond, const Cell(8, 16));
        paint(c, Tool.wetlandSanctuary, const Cell(10, 16));
        paint(c, Tool.meadow, const Cell(5, 13));
        final key = id(c, 5, 13),
            sprite = HabitatPlant.sprite(Place.meadow, key, c.world.seed);
        expect(
          c.session.money,
          money - (mode == PlayMode.creative ? 0 : 23500),
        );
        expect(c.session.undo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.session.redo(), isTrue);
        c.reconcile(c.session.world);
        expect(id(c, 5, 13), key);
        expect(HabitatPlant.sprite(Place.meadow, key, c.world.seed), sprite);
        expect(c.workEarned, 0);
        expect(c.staffed(id(c, 8, 16)), isFalse);
        expect(c.habitatFauna(id(c, 10, 16)), isEmpty);
        final restored = SettlementRegion.decode(r.encode());
        expect(restored.encode(), r.encode());
      },
    );
    test(
      '${mode.label} actual keepers, grazing, nature visits and exact save continuation',
      () {
        final r = habitatTown(mode),
            c = r.capital.colony,
            duck = id(c, 8, 16),
            hippo = id(c, 10, 16),
            farm = id(c, 6, 16),
            pasture = id(c, 2, 16);
        expect(c.natureVisits, 0);
        expect(c.natureObserved, isEmpty);
        until(
          r,
          () =>
              c.workers(duck) > 0 &&
              c.workers(hippo) > 0 &&
              c.workers(farm) > 0 &&
              c.workers(pasture) > 0 &&
              c.natureVisits > 0 &&
              r.capital.produced[TradeGood.provisions]! > 0,
        );
        expect(c.habitatFauna(duck), contains(OutdoorAnimal.duck));
        expect(c.habitatFauna(hippo), contains(OutdoorAnimal.hippo));
        expect(c.habitatFauna(pasture), contains(OutdoorAnimal.cow));
        // meadow is within three tiles of the farm, but the wet garden also attracts snails.
        expect(c.habitatMultiplier(farm), closeTo(1.12, .0001));
        expect(c.habitatKeeperNear(c.world.places[farm]!), isTrue);
        expect(
          c.people.values.any((p) => p.natureBenefitUntil > c.clock),
          isTrue,
        );
        expect(c.natureObserved, isNotEmpty);
        final before = r.encode(), copy = SettlementRegion.decode(before);
        expect(copy.encode(), before);
        r.setSpeed(1);
        copy.setSpeed(1);
        for (var i = 0; i < 200; i++) {
          r.update(.05);
          copy.update(.05);
        }
        expect(copy.encode(), r.encode());
        r.setSpeed(0);
        // isolate the entire developed district from arrival: no ghost production or observations.
        paint(c, Tool.remove, const Cell(1, 15));
        final earned = c.workEarned,
            visits = c.natureVisits,
            provisions = r.capital.produced[TradeGood.provisions];
        advanceRegion(r, 10);
        expect(c.workEarned, earned);
        expect(c.natureVisits, visits);
        expect(r.capital.produced[TradeGood.provisions], provisions);
        expect(c.habitatFauna(duck), isEmpty);
        expect(c.habitatMultiplier(farm), 1);
      },
    );
  }
  test('eight new communities are facility-attracted, keep old identities and use correct live room bodies', () {
    final r = habitatTown(PlayMode.creative), c = r.capital.colony;
    expect(
      c.people.values
          .map((p) => p.peopleKind)
          .toSet()
          .containsAll(PeopleKind.habitat),
      isTrue,
    );
    final old = {
      for (final p in c.people.values)
        p.homeId: (p.peopleKind, p.bodyId, p.name),
    };
    for (final p in c.people.values.where(
      (p) => PeopleKind.habitat.contains(p.peopleKind),
    )) {
      expect(p.bodyId, p.peopleKind.body(p.homeId));
      expect(p.peopleKind.compatible(p.bodyId), isTrue);
      expect(InteriorTarget.at(c, c.world.cottages[p.homeId]!), isNotNull);
    }
    paint(c, Tool.remove, const Cell(5, 13));
    for (final p in c.people.values) {
      expect((p.peopleKind, p.bodyId, p.name), old[p.homeId]);
    }
    final restored = Colony.decode(c.encode());
    expect(restored.encode(), c.encode());
    for (final kind in PeopleKind.habitat) {
      expect({
        for (var i = 0; i < 300; i++)
          PeopleKind.arrival(202, 'house-$i', unlocked: {kind.id}),
      }, contains(kind));
      expect({
        for (var i = 0; i < 300; i++) PeopleKind.arrival(202, 'house-$i'),
      }, isNot(contains(kind)));
    }
  });
  test('all nine animals retreat and return at native cell positions on paths or water without changing saves', () {
    final c = habitatTown(PlayMode.creative).capital.colony,
        home = const Cell(8, 16),
        approach = const Cell(8, 15),
        before = c.encode();
    for (final a in OutdoorAnimal.habitat) {
      final poses = [
        for (var t = 0; t < 32; t++)
          a.pose(
            world: c.world,
            home: home,
            approach: approach,
            id: 'pond',
            clock: t.toDouble(),
          ),
      ];
      expect(poses.any((p) => p == null), isTrue);
      expect(poses.any((p) => p != null), isTrue);
      for (final p in poses.whereType<OutdoorAnimalPose>()) {
        final cell = Cell((p.feet.dx / 12).floor(), (p.feet.dy / 12).floor());
        expect(
          c.world.at(cell).terrain == Terrain.water || c.world.at(cell).path,
          isTrue,
        );
        expect(c.world.at(cell).place, isNull);
        expect(c.world.at(cell).cottage, isNull);
      }
      expect(
        a.pose(
          world: c.world,
          home: home,
          approach: approach,
          id: 'pond',
          clock: 15,
          greeting: true,
        ),
        isNotNull,
      );
    }
    expect(c.encode(), before);
  });
  test('season and real working keeper change farm ecology; assignment alone grants nothing', () {
    final r = habitatTown(PlayMode.creative),
        c = r.capital.colony,
        farm = id(c, 6, 16),
        hippo = id(c, 10, 16);
    expect(c.habitatMultiplier(farm), 1);
    until(r, () => c.workers(farm) > 0 && c.workers(hippo) > 0);
    expect(c.habitatMultiplier(farm), closeTo(1.12, .0001));
    c.climate = Climate(
      c.world.seed,
      calendar: const Calendar(initialSeason: Season.winter),
      fixedWeather: WeatherKind.snow,
    );
    expect(c.habitatMultiplier(farm), 1);
    expect(c.habitatFauna(id(c, 5, 13)), isEmpty);
    expect(c.habitatFauna(id(c, 7, 16)), isEmpty);
    c.climate = Climate(
      c.world.seed,
      calendar: const Calendar(initialSeason: Season.summer),
      fixedWeather: WeatherKind.clear,
    );
    paint(c, Tool.remove, const Cell(10, 16));
    expect(c.habitatKeeperNear(c.world.places[farm]!), isFalse);
    expect(c.habitatMultiplier(farm), closeTo(1.07, .0001));
  });
  test('meadow grazing, reed pond output, grove timber and hawk shelter respond to live surroundings', () {
    final r = habitatTown(PlayMode.creative, populated: false),
        c = r.capital.colony;
    paint(c, Tool.pasture, const Cell(2, 14));
    paint(c, Tool.meadow, const Cell(3, 14));
    paint(c, Tool.duckPond, const Cell(8, 16));
    paint(c, Tool.reedGarden, const Cell(7, 16));
    paint(c, Tool.garden, const Cell(6, 14));
    paint(c, Tool.shadeGrove, const Cell(7, 14));
    paint(c, Tool.lumberCamp, const Cell(8, 14));
    paint(c, Tool.cottage, const Cell(2, 11), const Cell(9, 11));
    final pasture = id(c, 2, 14), duck = id(c, 8, 16), farm = id(c, 6, 14);
    expect(nearbyTimber(c.world, const Cell(8, 14)), greaterThan(0));
    until(
      r,
      () =>
          c.workers(pasture) > 0 && c.workers(duck) > 0 && c.workers(farm) > 0,
    );
    expect(c.habitatMultiplier(pasture), closeTo(1.10, .0001));
    expect(c.habitatMultiplier(duck), closeTo(1.08, .0001));
    expect(c.habitatMultiplier(farm), closeTo(1.09, .0001));
    expect(c.habitatFauna(id(c, 7, 14)), isNot(contains(OutdoorAnimal.hawk)));
    paint(c, Tool.shadeGrove, const Cell(9, 14));
    expect(c.habitatFauna(id(c, 7, 14)), contains(OutdoorAnimal.hawk));
    expect(c.habitatMultiplier(farm), closeTo(1.12, .0001));
    paint(c, Tool.remove, const Cell(3, 14));
    expect(c.habitatMultiplier(pasture), 1);
    paint(c, Tool.remove, const Cell(7, 16));
    expect(c.habitatMultiplier(duck), 1);
    for (final cell in [
      const Cell(7, 17),
      const Cell(8, 17),
      const Cell(9, 17),
    ]) {
      c.session.world = c.world.replace(
        cell,
        const Lot(terrain: Terrain.water, path: true),
      );
      c.reconcile(c.session.world);
    }
    expect(c.workSourceAvailable(duck), isFalse);
    expect(c.habitatFauna(duck), isEmpty);
  });
  test('nature rewards require a completed physical visit; malformed optional checkpoint data fails', () {
    final r = habitatTown(PlayMode.creative),
        c = r.capital.colony,
        p = c.people.values.first;
    c.completeNatureVisit(p);
    expect(c.natureVisits, 0);
    expect(p.natureBenefitUntil, -1);
    until(r, () => c.natureVisits > 0);
    final encoded = c.encode();
    expect(Colony.decode(encoded).encode(), encoded);
    for (final edit in <void Function(Map)>[
      (d) => d['colony']['habitats']['observed'] = ['dragon'],
      (d) => d['colony']['habitats']['observed'] = ['duck', 'duck'],
      (d) => d['colony']['habitats']['lastVisitAt'] = c.clock + 1,
      (d) => d['colony']['habitats']['visits'] = 0,
      (d) => d['colony']['habitats']['version'] = 2,
      (d) => d['colony'].remove('habitats'),
      (d) => d['colony']['residents'][0]['natureBenefitUntil'] =
          c.clock + Rules.natureDuration + 1,
    ]) {
      final d = jsonDecode(encoded) as Map;
      edit(d);
      expect(() => Colony.decode(jsonEncode(d)), throwsFormatException);
    }
    final legacy = habitatTown(
      PlayMode.creative,
      populated: false,
    ).capital.colony.encode();
    expect(
      (jsonDecode(legacy)['colony'] as Map).containsKey('habitats'),
      isFalse,
    );
    expect(Colony.decode(legacy).encode(), legacy);
  });
}
