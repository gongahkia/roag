import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/opening_guide.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'local_village_test.dart' show advanceRegion;
import 'round2_habitats_test.dart' show until;

const stall = Cell(4, 16);
SettlementRegion grow(int homes, {bool market = true}) {
  final r = habitatTown(PlayMode.survival, populated: false);
  final c = r.active.colony;
  paint(c, Tool.garden, const Cell(2, 16));
  if (market) paint(c, Tool.market, stall);
  if (homes >= 8) {
    paint(c, Tool.green, const Cell(2, 13));
    paint(c, Tool.workshop, const Cell(3, 16));
  }
  paint(c, Tool.cottage, const Cell(2, 14), Cell(homes + 1, 14));
  return r;
}

void main() {
  test(
    'a busy Hamlet still needs its first staffed Market to become a Town',
    () {
      final r = grow(8, market: false), t = r.active, c = t.colony;
      advanceRegion(r, 135);
      expect(t.townRequirements, everyElement(isTrue));
      expect(t.villageRequirements, [true, true, false]);
      expect(t.stage, DevelopmentStage.hamlet);
      expect(r.pendingDiscovery, isNull);
      expect(OpeningGuide.of(r).choice.tool, Tool.market);
      paint(c, Tool.market, stall);
      until(r, () => t.stage == DevelopmentStage.town);
      expect(c.staffed(c.world.at(stall).placeId), isTrue);
      paint(c, Tool.remove, stall);
      final copy = SettlementRegion.decode(r.encode(compactTerrain: true));
      advanceRegion(copy, 15);
      expect(copy.active.stage, DevelopmentStage.town);
    },
  );
  test('building the fourth Cottage starts a walk before recognition', () {
    final r = grow(3), t = r.active, c = t.colony;
    advanceRegion(r, 12.25);
    const far = Cell(25, 14);
    paint(c, Tool.cottage, far);
    advanceRegion(r, 1);
    final resident = c.people[c.world.at(far).cottageId]!;
    expect(resident.arrived, isFalse);
    expect(t.stage, DevelopmentStage.hamlet);
    expect(t.villageRequirements, [false, true, true]);
    final guide = OpeningGuide.of(r);
    expect(guide.requirements.first.met, isFalse);
    expect(guide.title, contains('arriv'));
    expect(guide.choice.tool, isNull);
    final copy = SettlementRegion.decode(r.encode());
    until(copy, () => copy.active.stage == DevelopmentStage.village);
    expect(copy.active.colony.people[resident.homeId]!.arrived, isTrue);
    expect(copy.pendingDiscovery, isNotNull);
  });
  for (final homes in [4, 8]) {
    test(
      'a cut $homes-home street advances after reconnection and keeps its rank',
      () {
        final r = grow(homes), t = r.active, c = t.colony;
        final road = Cell(homes + 1, 15);
        final before = homes == 4
            ? DevelopmentStage.hamlet
            : DevelopmentStage.village;
        final after = homes == 4
            ? DevelopmentStage.village
            : DevelopmentStage.town;
        paint(c, Tool.remove, road);
        advanceRegion(r, 120);
        expect(c.people, hasLength(homes));
        expect(t.stage, before);
        final reached = homes == 4 ? t.villageRequirements : t.townRequirements;
        expect(reached.first, isFalse);
        if (homes == 4) expect(OpeningGuide.of(r).choice.tool, Tool.path);
        final copy = SettlementRegion.decode(r.encode(compactTerrain: true));
        paint(copy.active.colony, Tool.path, road);
        until(copy, () => copy.active.stage == after);
        paint(copy.active.colony, Tool.remove, road);
        advanceRegion(copy, 20);
        expect(copy.active.stage, after);
        expect(SettlementRegion.decode(copy.encode()).active.stage, after);
      },
    );
  }
  test('a closed home needs real repairs before it counts', () {
    final r = grow(4), c = r.active.colony;
    const home = Cell(5, 14);
    final id = c.world.at(home).cottageId!;
    c.damageBuilding(id, 70);
    advanceRegion(r, 60);
    expect(c.homeUsable(c.people[id]!), isFalse);
    expect(r.active.stage, DevelopmentStage.hamlet);
    paint(c, Tool.repair, home);
    until(r, () => r.active.stage == DevelopmentStage.village);
    expect(c.people[id]!.arrived, isTrue);
  });
  test('an imported pre-region colony keeps its earned Town status', () {
    final original = File('test/fixtures/goal08-town.json').readAsStringSync();
    final r = SettlementRegion.decode(original);
    expect(r.active.stage, DevelopmentStage.town);
    expect(r.active.colony.encode(), Colony.decode(original).encode());
    expect(
      SettlementRegion.decode(r.encode()).active.stage,
      DevelopmentStage.town,
    );
  });
}
