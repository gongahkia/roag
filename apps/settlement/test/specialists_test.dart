import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'local_village_test.dart' show advanceRegion;
import 'round2_habitats_test.dart' show until;

const specialistTools = [Tool.apothecary, Tool.alchemist, Tool.jeweller];
void main() {
  final fixtures = <String, Object>{};
  test('seventeen specialist crops load at native scale, bottles reflect actual stock', () {
    final ledger = jsonDecode(
          File('../../docs/world-builder/sprite-selections/round-05-plan.json')
              .readAsStringSync(),
        ),
        frames = jsonDecode(
          File('assets/manifest.json').readAsStringSync(),
        )['frames'];
    final rows = (ledger['sprites'] as List).where(
      (r) => r['tranche'] == 'Specialist crafts and apothecaries',
    );
    expect(rows, hasLength(17));
    for (final r in rows) {
      expect(frames[r['binding']]['id'], r['id']);
      expect(frames[r['binding']]['rect'], r['rect']);
      expect(InteriorPlan.sprites, contains(r['binding']));
    }
    for (final tool in specialistTools) {
      final p = InteriorPlan(InteriorKind.building, place: tool.place),
          cells = <Cell>{};
      for (final o in p.objects) {
        expect(cells.add(o.cell), isTrue);
        expect(p.edge(o.cell), isFalse);
        expect(InteriorPlan.actorCells, isNot(contains(o.cell)));
      }
    }
    final seen = <String>{};
    for (var stock = 0; stock <= 4; stock++) {
      final p = InteriorPlan(
            InteriorKind.building,
            place: Place.apothecary,
            serviceStock: stock,
          ),
          bottles = p.objects.where((o) => o.emptySprite != null).toList();
      expect(bottles, hasLength(4));
      for (var i = 0; i < 4; i++) {
        expect(
          p.objectSprite(bottles[i]),
          i < stock ? bottles[i].sprite : bottles[i].emptySprite,
        );
        seen.add(p.objectSprite(bottles[i]));
      }
    }
    expect(seen, hasLength(8));
  });
  for (final mode in PlayMode.values) {
    for (final tool in specialistTools) {
      test(
        '${mode.label} ${tool.label} accounts for real input, work and services',
        () {
          final r = habitatTown(mode, populated: false),
              t = r.capital,
              c = t.colony,
              money = c.session.money;
          paint(c, tool, const Cell(2, 16));
          paint(c, Tool.cottage, const Cell(2, 14), const Cell(7, 14));
          final id = c.world.at(const Cell(2, 16)).placeId!,
              good = TownIndustry.input(tool.place!);
          expect(
            c.session.money,
            money -
                (mode == PlayMode.survival
                    ? {
                        'apothecary': 18000,
                        'alchemist': 22000,
                        'jeweller': 20000,
                      }[tool.name]!
                    : 0) -
                (mode == PlayMode.survival ? 30000 : 0),
          );
          advanceRegion(r, 5);
          expect(c.workEarned, 0);
          expect(t.industry.batches, isEmpty);
          t.stock[good] = 8;
          t.produced[good] = 8;
          until(
            r,
            () => tool == Tool.apothecary
                ? (t.industry.batches[id]?.served ?? 0) > 0
                : (t.industry.batches[id]?.completed ?? 0) > 0,
          );
          final b = t.industry.batches[id]!;
          expect(t.stock[good]! + b.consumed, 8);
          expect(c.workEarned, greaterThan(0));
          if (tool == Tool.apothecary) {
            expect(b.served + b.portions, b.completed);
            expect(
              c.people.values.any((p) => p.careBenefitUntil > c.clock),
              isTrue,
            );
            expect(
              c.people.values.every((p) => p.mealBenefitUntil < 0),
              isTrue,
            );
          } else {
            expect(t.stock[TradeGood.wares], b.completed);
            expect(t.produced[TradeGood.wares], b.completed);
            expect(b.portions, 0);
            expect(b.served, 0);
          }
          final save = r.encode(), clone = SettlementRegion.decode(save);
          if (tool == Tool.apothecary) {
            fixtures[mode.label] = {'active': save, 'id': id};
          }
          expect(clone.encode(), save);
          r.setSpeed(1);
          clone.setSpeed(1);
          for (var i = 0; i < 300; i++) {
            r.update(.05);
            clone.update(.05);
          }
          expect(clone.encode(), r.encode());
          r.setSpeed(0);
          final accounts = jsonEncode(t.industry.toJson()),
              stock = Map.of(t.stock),
              earned = c.workEarned,
              clock = c.clock;
          expect(
            c.session.relocate(
              evaluateMove(c.world, const Cell(2, 16), const Cell(8, 16)),
            ),
            isTrue,
          );
          c.reconcile(c.session.world);
          expect(c.session.undo(), isTrue);
          c.reconcile(c.session.world);
          expect(c.session.redo(), isTrue);
          c.reconcile(c.session.world);
          expect(jsonEncode(t.industry.toJson()), accounts);
          expect(t.stock, stock);
          expect(c.clock, clock);
          expect(c.workEarned, earned);
          paint(c, Tool.remove, const Cell(1, 15));
          advanceRegion(r, 10);
          expect(jsonEncode(t.industry.toJson()), accounts);
          expect(t.stock, stock);
          expect(c.workEarned, earned);
          expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
          for (final field in ['consumed', 'portions', 'progress']) {
            final raw = jsonDecode(save);
            raw['towns'][0]['industry']['batches'][id][field] =
                field == 'progress' ? 100.0 : 999999;
            expect(
              () => SettlementRegion.decode(jsonEncode(raw)),
              throwsFormatException,
            );
          }
        },
      );
    }
    test('${mode.label} specialist browser fixture', () {
      final r = habitatTown(mode, populated: false), c = r.capital.colony;
      final trees = {
        const Cell(11, 13),
        const Cell(12, 14),
        const Cell(10, 14),
      };
      final old = c.world;
      c.session.world = Landscape(old.seed, old.width, old.height, [
        for (final cell in old.cells)
          if (trees.contains(cell))
            const Lot(terrain: Terrain.forest, scenery: Scenery.oak)
          else
            old.at(cell),
      ], generation: old.generation);
      c.reconcile(c.session.world);
      paint(c, Tool.cottage, const Cell(2, 14), const Cell(7, 14));
      final save = r.encode();
      expect(SettlementRegion.decode(save).encode(), save);
      (fixtures[mode.label] as Map<String, Object>)['build'] = save;
      for (final (tool, x) in [
        (Tool.apothecary, 2),
        (Tool.alchemist, 5),
        (Tool.jeweller, 8),
        (Tool.lumberCamp, 11),
        (Tool.windmill, 14),
      ]) {
        paint(c, tool, Cell(x, 16));
      }
      until(r, () {
        final batches = r.capital.industry.batches.values;
        return batches.length == 3 &&
            batches.every((b) => b.completed > 0) &&
            batches.any((b) => b.kind == Place.apothecary && b.served > 0);
      });
      (fixtures[mode.label] as Map<String, Object>)['combined'] = r.encode();
    });
  }
  test('two workshops cannot reserve the same final Material', () {
    final r = habitatTown(PlayMode.survival, populated: false),
        t = r.capital,
        c = t.colony;
    paint(c, Tool.alchemist, const Cell(2, 16));
    paint(c, Tool.jeweller, const Cell(5, 16));
    paint(c, Tool.cottage, const Cell(2, 14), const Cell(9, 14));
    t.stock[TradeGood.materials] = 1;
    t.produced[TradeGood.materials] = 1;
    advanceRegion(r, 70);
    expect(t.industry.batches.values.fold(0, (int n, b) => n + b.consumed), 1);
    expect(t.stock[TradeGood.wares], 1);
    expect(t.produced[TradeGood.wares], 1);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });
  test('full Wares storage holds production and reservation without earning idle pay', () {
    final r = habitatTown(PlayMode.survival, populated: false),
        t = r.capital,
        c = t.colony;
    paint(c, Tool.jeweller, const Cell(2, 16));
    paint(c, Tool.cottage, const Cell(2, 14));
    t.stock[TradeGood.materials] = 8;
    t.produced[TradeGood.materials] = 8;
    t.stock[TradeGood.wares] = 23;
    t.produced[TradeGood.wares] = 23;
    until(r, () => t.stock[TradeGood.wares] == 24);
    final id = c.world.at(const Cell(2, 16)).placeId!, earned = c.workEarned;
    expect(t.industry.batches[id]!.completed, 1);
    advanceRegion(r, 40);
    expect(t.industry.batches[id]!.consumed, 1);
    expect(c.workEarned, earned);
    expect(t.stock[TradeGood.materials], 7);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });
  test('background town processors preserve the same authoritative work', () {
    final r = habitatTown(PlayMode.creative, populated: false),
        t = r.capital,
        c = t.colony;
    paint(c, Tool.alchemist, const Cell(2, 16));
    paint(c, Tool.cottage, const Cell(2, 14));
    t.stock[TradeGood.materials] = 3;
    t.produced[TradeGood.materials] = 3;
    expect(r.discover('site-01'), isTrue);
    expect(r.found('site-01'), isTrue);
    final other = SettlementRegion.decode(r.encode());
    expect(other.visit('site-01'), isTrue);
    r.setSpeed(1);
    other.setSpeed(1);
    for (var i = 0; i < 1200; i++) {
      r.update(.05);
      other.update(.05);
    }
    expect(t.produced[TradeGood.wares], greaterThan(0));
    for (final id in r.towns.keys) {
      expect(
        jsonEncode(r.towns[id]!.toJson()),
        jsonEncode(other.towns[id]!.toJson()),
      );
    }
  });
  for (final tool in [Tool.apothecary, Tool.alchemist]) {
    test(
      '${tool.label} removed reservations survive history without funding a new site',
      () {
        final r = habitatTown(PlayMode.survival, populated: false),
            t = r.capital,
            c = t.colony,
            good = TownIndustry.input(tool.place!);
        paint(c, tool, const Cell(2, 16));
        paint(c, Tool.cottage, const Cell(2, 14), const Cell(7, 14));
        final id = c.world.at(const Cell(2, 16)).placeId!;
        t.stock[good] = 1;
        t.produced[good] = 1;
        until(r, () => (t.industry.batches[id]?.progress ?? 0) > 0);
        final ledger = jsonEncode(t.industry.toJson()),
            clock = c.clock,
            earned = c.workEarned;
        expect(t.stock[good], 0);
        paint(c, Tool.remove, const Cell(2, 16));
        expect(c.session.undo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.world.at(const Cell(2, 16)).placeId, id);
        expect(c.session.redo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.clock, clock);
        expect(jsonEncode(t.industry.toJson()), ledger);
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
        paint(c, tool, const Cell(2, 16));
        expect(c.world.at(const Cell(2, 16)).placeId, isNot(id));
        advanceRegion(r, 20);
        expect(jsonEncode(t.industry.toJson()), ledger);
        expect(t.stock[good], 0);
        expect(t.stock[TradeGood.wares], 0);
        expect(c.workEarned, earned);
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
      },
    );
  }
  tearDownAll(() {
    final out = Platform.environment['ROUND5_SPECIALIST_OUT'];
    if (out != null) {
      Directory(out).createSync(recursive: true);
      File('$out/fixtures.json').writeAsStringSync(jsonEncode(fixtures));
    }
  });
}
