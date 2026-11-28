import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/appearance.dart';
import 'package:roag_settlement/build_art.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/peoples.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/rules.dart';

import 'colony_test.dart' show ordinaryClimate, paint;
import 'goal12_discovery_test.dart' show discoveryRegion;

void main() {
  test('housing variants join visually and keep independent residents after moves and reload', () {
    final r = discoveryRegion('5'), c = r.capital.colony;
    const chimney = Cell(2, 14),
        clay = Cell(3, 14),
        left = Cell(4, 14),
        right = Cell(5, 14);
    final before = c.session.money;
    paint(c, Tool.chimneyCottage, chimney);
    paint(c, Tool.clayCottage, clay);
    paint(c, Tool.rowHouse, left);
    expect(BuildArt.housingFrame(c.world, left, 4), 'cottage4');
    paint(c, Tool.rowHouse, right);
    expect(c.session.money, before - 4 * Rules.cost(Tool.cottage.name));
    expect(c.people.length, 4);
    expect(BuildArt.housingFrame(c.world, left, 4), 'row-house-left');
    expect(BuildArt.housingFrame(c.world, right, 4), 'row-house-right');
    final resident = c.people[c.world.cottageKey(right)]!;
    const destination = Cell(6, 16);
    expect(
      c.session.relocate(evaluateMove(c.world, right, destination)),
      isTrue,
    );
    c.reconcile(c.session.world);
    expect(c.people[resident.homeId], same(resident));
    expect(c.world.cottages[resident.homeId], destination);
    expect(BuildArt.housingFrame(c.world, left, 4), 'cottage4');
    expect(BuildArt.housingFrame(c.world, destination, 4), 'cottage4');
    final saved = r.encode();
    final restored = SettlementRegion.decode(saved);
    expect(restored.encode(), saved);
    expect(
      buildingTool(restored.capital.colony.world.at(chimney)),
      Tool.chimneyCottage,
    );
    expect(
      buildingTool(restored.capital.colony.world.at(clay)),
      Tool.clayCottage,
    );
    expect(
      buildingTool(restored.capital.colony.world.at(destination)),
      Tool.rowHouse,
    );
  });

  test(
    'connected venues attract only their community to newly built homes',
    () {
      final r = discoveryRegion('5'), c = r.capital.colony;
      final seed = c.world.seed;
      const venue = Cell(3, 16);
      paint(c, Tool.cottage, const Cell(2, 14));
      final old = c.people.values.single;
      final originalBody = old.bodyId;
      paint(c, Tool.gatePlaza, venue);
      final expected = <String, PeopleKind>{};
      for (var x = 3; x <= 7; x++) {
        final id = 'home-${c.world.nextCottageId}';
        expected[id] = PeopleKind.arrival(
          seed,
          id,
          unlocked: {PeopleKind.wayfarer.id},
        );
        paint(c, Tool.clayCottage, Cell(x, 14));
      }
      expect(expected.values, contains(PeopleKind.wayfarer));
      expect(c.people[old.homeId]!.bodyId, originalBody);
      for (final entry in expected.entries) {
        final person = c.people[entry.key]!;
        expect(person.peopleKind, entry.value);
        if (person.peopleKind == PeopleKind.wayfarer) {
          expect(person.bodyId, isIn(Appearance.cultureBodies));
        }
      }
      paint(c, Tool.remove, const Cell(1, 15));
      final disconnected = evaluate(
        c.world,
        Tool.chimneyCottage,
        const Cell(2, 16),
      );
      expect(disconnected.valid, isFalse);
      expect(
        c.people.values.map((p) => p.peopleKind),
        contains(PeopleKind.wayfarer),
      );
    },
  );

  test(
    'specialists walk to distinct venues and reward residents who attend',
    () {
      final r = discoveryRegion('5'), c = ordinaryClimate(r.capital.colony);
      const placements = {
        Tool.gatePlaza: Cell(2, 16),
        Tool.readingRoom: Cell(3, 16),
        Tool.musicHall: Cell(4, 16),
        Tool.fountainSquare: Cell(5, 16),
      };
      for (final entry in placements.entries) {
        paint(c, entry.key, entry.value);
      }
      expect(r.capital.townRequirements[2], isTrue);
      paint(c, Tool.rowHouse, const Cell(1, 14), const Cell(7, 14));
      c.nextVisitorAt = 2;
      r.setSpeed(1);
      const specialists = {
        VisitorRole.guide: Place.gatePlaza,
        VisitorRole.librarian: Place.readingRoom,
        VisitorRole.musician: Place.musicHall,
      };
      final observed = <VisitorRole>{}, awarded = <VisitorRole>{};
      for (var i = 0; i < 12000 && awarded.length < specialists.length; i++) {
        r.update(.05);
        for (final guest in c.visits.values.where(
          (v) => specialists.containsKey(v.role),
        )) {
          expect(c.kind(guest.venue), specialists[guest.role]);
          expect(guest.actor.bodyId, isIn(Appearance.cultureBodies));
          if (guest.hosting && observed.add(guest.role)) {
            expect(guest.actor.cell, c.placeAccess(guest.venue));
            final saved = r.encode();
            expect(SettlementRegion.decode(saved).encode(), saved);
          }
          if (guest.awarded.isNotEmpty) awarded.add(guest.role);
        }
      }
      expect(observed, specialists.keys.toSet());
      expect(awarded, observed);
    },
  );
}
