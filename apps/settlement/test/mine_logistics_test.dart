import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/mine_art.dart';
import 'package:roag_settlement/interior.dart';

import 'colony_test.dart' show paint, ordinaryClimate;
import 'goal12_society_biome_test.dart' show biomeTown;
import 'local_village_test.dart' show advanceRegion;
import 'round2_habitats_test.dart' show until;

SettlementRegion mineTown(bool free) {
  final r = biomeTown(EnvironmentPreset.caverns),
      c = ordinaryClimate(r.capital.colony);
  r.setFreeBuild(free);
  r.discoveries.add(Discovery.mineralWorks);
  c.session.money = 1000000;
  paint(c, Tool.path, const Cell(7, 15), const Cell(10, 15));
  paint(c, Tool.cottage, const Cell(7, 14), const Cell(10, 14));
  paint(c, Tool.mineTrack, const Cell(0, 12), const Cell(0, 15));
  paint(c, Tool.mineTrack, const Cell(0, 15), const Cell(1, 15));
  paint(c, Tool.mineDepot, const Cell(1, 14));
  return r;
}

void main() {
  test(
    'all 34 native mining crops load; room floors and walls use every variant',
    () {
      final frames = jsonDecode(
        File('assets/manifest.json').readAsStringSync(),
      )['frames'];
      expect(MineArt.sprites, hasLength(34));
      for (final name in MineArt.sprites) {
        expect(frames[name]['rect'].sublist(2), [12, 12]);
        expect(InteriorPlan.sprites, contains(name));
      }
      final floors = <String>{}, walls = <String>{};
      for (var x = 0; x < 11; x++) {
        for (var y = 0; y < 9; y++) {
          floors.add(MineArt.floor(Cell(x, y)));
          walls.add(MineArt.wall(Cell(x, y)));
        }
      }
      expect(floors, hasLength(6));
      expect(walls, hasLength(5));
    },
  );
  for (final free in [false, true]) {
    test(
      '${free ? 'Creative' : 'Survival'} mine work creates one recorded load, staffed delivery conserves Materials',
      () {
        final r = mineTown(free), t = r.capital;
        until(r, () => t.mine.loads.values.any((b) => b.delivered > 0));
        expect(t.mine.loads.values.any((b) => b.delivered > 0), isTrue);
        expect(
          t.stock[TradeGood.materials],
          t.mine.loads.values.fold<int>(0, (n, b) => n + b.delivered),
        );
        expect(
          t.produced[TradeGood.materials],
          t.mine.loads.values.fold<int>(0, (n, b) => n + b.created),
        );
        final text = r.encode(), copy = SettlementRegion.decode(text);
        expect(copy.encode(), text);
        for (var i = 0; i < 400; i++) {
          r.update(.05);
          copy.update(.05);
        }
        expect(copy.encode(), r.encode());
      },
    );
    test(
      '${free ? 'Creative' : 'Survival'} disconnected tracks retain loads through reload and Undo/Redo',
      () {
        final r = mineTown(free), t = r.capital, c = t.colony;
        until(r, () => t.mine.loads.values.any((b) => b.loaded));
        expect(t.mine.loads.values.any((b) => b.loaded), isTrue);
        paint(c, Tool.remove, const Cell(0, 13));
        final before = jsonEncode(t.mine.toJson());
        advanceRegion(r, 10);
        expect(jsonEncode(t.mine.toJson()), before);
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
        expect(c.session.undo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.session.redo(), isTrue);
        c.reconcile(c.session.world);
        expect(jsonEncode(t.mine.toJson()), before);
        expect(c.session.undo(), isTrue);
        c.reconcile(c.session.world);
        until(r, () => t.mine.loads.values.any((b) => b.delivered > 0));
        expect(t.mine.loads.values.any((b) => b.delivered > 0), isTrue);
      },
    );
  }
  test('mine loads advance identically in a background town', () {
    final active = mineTown(true),
        site = active.geography.neighbours('site-00').first.other('site-00');
    if (!active.discovered.contains(site)) {
      expect(active.discover(site), isTrue);
    }
    expect(active.found(site, name: 'Satellite'), isTrue);
    final background = SettlementRegion.decode(active.encode());
    background.activeId = site;
    active.setSpeed(1);
    background.setSpeed(1);
    for (var i = 0; i < 3000; i++) {
      active.update(.05);
      background.update(.05);
    }
    expect(background.capital.colony.encode(), active.capital.colony.encode());
    expect(
      jsonEncode(background.capital.mine.toJson()),
      jsonEncode(active.capital.mine.toJson()),
    );
    expect(
      background.capital.mine.loads.values.any((b) => b.delivered > 0),
      isTrue,
    );
    expect(
      background.towns.values.every((t) => t.colony.clock == background.clock),
      isTrue,
    );
  });
  test('temporary closures invalidate cached mining routes', () {
    final r = mineTown(true),
        t = r.capital,
        c = t.colony,
        id = c.places(Place.mineralWorks).single.key;
    expect(t.mine.connection(t, id), isNotNull);
    c.world.closeRoads({const Cell(0, 13)});
    expect(t.mine.connection(t, id), isNull);
    c.world.closeRoads({});
    expect(t.mine.connection(t, id), isNotNull);
  });
  test('malformed mine checkpoints fail at decode', () {
    final r = mineTown(true);
    until(r, () => r.capital.mine.loads.isNotEmpty);
    final d = jsonDecode(r.encode());
    final loads = d['towns'][0]['mine']['loads'] as Map;
    (loads.values.first as Map)['created'] = -1;
    expect(() => SettlementRegion.decode(jsonEncode(d)), throwsFormatException);
  });
}
