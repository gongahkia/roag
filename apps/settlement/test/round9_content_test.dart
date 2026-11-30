import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/appearance.dart';
import 'package:roag_settlement/frontier_life_art.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/peoples.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'room_furnishings_test.dart' show furnishingTown;
import 'habitat_fixture.dart';

import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/outdoor_animals.dart';

void main() {
  test(
    '72 approved crops have reachable world, furnishing, habitat or body roles',
    () {
      final manifest = jsonDecode(
        File('assets/manifest.json').readAsStringSync(),
      );
      expect(FrontierLifeArt.sprites.length, 57);
      expect(PeopleKind.journey.length, 15);
      expect(
        Appearance.journeyBodies.toSet(),
        PeopleKind.journey.map((p) => p.body('')).toSet(),
      );
      for (final sprite in FrontierLifeArt.sprites) {
        expect(manifest['frames'].containsKey(sprite), isTrue, reason: sprite);
      }
      final covered = {
        ...FrontierLifeArt.survey(FrontierKind.treasure, 202, 'test').values,
        ...FrontierLifeArt.survey(FrontierKind.village, 202, 'test').values,
        ...FrontierLifeArt.masonry.values,
        for (var i = 0; i < 5; i++) ...FrontierLifeArt.landmark(i).values,
      };
      expect(covered, FrontierLifeArt.sprites);
      for (final p in PeopleKind.journey) {
        expect(PeopleKind.decode(p.id), p);
        expect(p.compatible(p.body('')), isTrue);
        expect(PeopleKind.human.compatible(p.body('')), isFalse);
        expect(Appearance.resolveBody(p.body('')), p.body(''));
      }
    },
  );
  test(
    'journey content is explicit for player worlds and strictly versioned',
    () {
      final old = WorldDraft('202', EnvironmentPreset.plains).createRegion(),
          fresh = WorldDraft(
            '202',
            EnvironmentPreset.plains,
          ).createRegion(guidedConstruction: true);
      expect(old.journeyVersion, 0);
      expect(jsonDecode(old.encode()).containsKey('journeyVersion'), isFalse);
      expect(fresh.journeyVersion, 1);
      expect(SettlementRegion.decode(old.encode()).encode(), old.encode());
      expect(SettlementRegion.decode(fresh.encode()).encode(), fresh.encode());
      for (final bad in [0, 2, 1.0, '1', null]) {
        final raw = jsonDecode(fresh.encode());
        raw['journeyVersion'] = bad;
        expect(
          () => SettlementRegion.decode(jsonEncode(raw)),
          throwsFormatException,
        );
      }
    },
  );
  test('new arrivals are deterministic, all 15 bodies are eligible, existing identities stay', () {
    final unlocked = PeopleKind.journey.map((p) => p.id).toSet(),
        seen = <PeopleKind>{};
    for (var i = 0; i < 3000; i++) {
      final a = PeopleKind.arrival(202, 'new-$i', unlocked: unlocked);
      expect(PeopleKind.arrival(202, 'new-$i', unlocked: unlocked), a);
      if (PeopleKind.journey.contains(a)) seen.add(a);
      expect(
        PeopleKind.journey.contains(PeopleKind.arrival(202, 'new-$i')),
        isFalse,
      );
    }
    expect(seen, PeopleKind.journey.toSet());
    final r = furnishingTown(PlayMode.creative), c = r.active.colony;
    final before = {
      for (final e in c.people.entries)
        e.key: (
          e.value.name,
          e.value.bodyId,
          e.value.palette,
          e.value.peopleKind,
        ),
    };
    expect(r.welcomeJourneyCommunities(), isTrue);
    final welcomed = r.encode();
    expect(r.welcomeJourneyCommunities(), isFalse);
    expect(r.encode(), welcomed);
    paint(c, Tool.cottage, const Cell(11, 14));
    for (final e in before.entries) {
      final p = c.people[e.key]!;
      expect((p.name, p.bodyId, p.palette, p.peopleKind), e.value);
    }
  });
  test('connected habitats and Stewardship invite new communities only after explicit opt-in', () {
    final r = habitatTown(PlayMode.survival), c = r.active.colony;
    r.discoveries.add(Discovery.stewardship);
    expect(
      c.newPeople!().intersection(PeopleKind.journey.map((p) => p.id).toSet()),
      isEmpty,
    );
    r.journeyVersion = 1;
    expect(c.newPeople!(), contains(PeopleKind.rainfolk.id));
    expect(c.newPeople!(), contains(PeopleKind.brookkin.id));
    paint(c, Tool.remove, const Cell(1, 15));
    expect(
      c.newPeople!().intersection(PeopleKind.journey.map((p) => p.id).toSet()),
      isEmpty,
    );
  });
  test(
    'pale winged visitors require new-world content and a connected habitat',
    () {
      final r = habitatTown(PlayMode.creative), c = r.active.colony;
      for (var x = 17; x <= 19; x++) {
        paint(c, Tool.flowerBed, Cell(x, 13));
      }
      Set<OutdoorAnimal> seen() => {
        for (final p in c.world.places.keys)
          ...c.habitatFauna(p).where(OutdoorAnimal.wingedVisitors.contains),
      };
      expect(seen(), isEmpty);
      r.journeyVersion = 1;
      expect(seen(), OutdoorAnimal.wingedVisitors.toSet());
      for (final animal in seen()) {
        c.natureObserved.add(animal.species);
      }
      expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    },
  );
  test(
    'world assemblies are pure, deterministic, complete and keep roads clear',
    () {
      final r = furnishingTown(PlayMode.creative), c = r.active.colony;
      final find = FrontierFind(
            'site-00',
            0,
            const Cell(20, 8),
            FrontierKind.treasure,
          ),
          before = r.encode();
      final a = FrontierLifeArt.world(c.world, [find]);
      expect(a, FrontierLifeArt.world(c.world, [find]));
      expect(r.encode(), before);
      expect(a.values, containsAll(FrontierLifeArt.tent.values));
      for (final cell in a.keys) {
        expect(c.world.contains(cell), isTrue);
        expect(c.world.at(cell).path, isFalse);
        expect(c.world.at(cell).buildingId, isNull);
      }
      var blocked = c.world;
      for (var y = 6; y <= 8; y++) {
        blocked = blocked.replace(Cell(22, y), const Lot(path: true));
      }
      final b = FrontierLifeArt.world(blocked, [find]);
      expect(b.values.any(FrontierLifeArt.tent.values.contains), isFalse);
    },
  );
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} camp furnishing earns work and resumes exactly with accounting',
      () {
        final r = furnishingTown(mode),
            t = r.active,
            c = t.colony,
            s = t.rooms,
            owner = c.world.cottages.keys.first;
        expect(s.commission(c.world, owner, 'life-r21-c012'), isTrue);
        r.setSpeed(1);
        for (var i = 0; i < 10000 && s.pending != null; i++) {
          if (r.pendingDiscovery case final offer?) {
            r.chooseDiscovery(offer.milestone, offer.choices.first.id);
          }
          r.update(.05);
        }
        expect(s.orders.single.complete, isTrue);
        expect(s.orders.single.reserved, isTrue);
        expect(
          t.produced[TradeGood.materials]! - t.stock[TradeGood.materials]!,
          1,
        );
        expect(t.produced[TradeGood.wares]! - t.stock[TradeGood.wares]!, 1);
        expect(s.emptyRoom(c.world, owner, true), isTrue);
        expect(
          s.place(c.world, owner, s.orders.single.id, const Cell(2, 2)),
          isTrue,
        );
        final saved = r.encode(), copy = SettlementRegion.decode(saved);
        expect(copy.encode(), saved);
        for (var i = 0; i < 100; i++) {
          r.update(.05);
          copy.update(.05);
        }
        expect(copy.encode(), r.encode());
      },
    );
  }
}
