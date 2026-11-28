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

const foodTools = [Tool.bakehouse, Tool.communityKitchen, Tool.foodStall];
void main() {
  test('all sixty food crops load into native separate service-room cells', () {
    final ledger = jsonDecode(
          File('../../docs/world-builder/sprite-selections/round-05-plan.json')
              .readAsStringSync(),
        ),
        frames = jsonDecode(
          File('assets/manifest.json').readAsStringSync(),
        )['frames'];
    final rows = (ledger['sprites'] as List)
        .where((r) => r['tranche'] == 'Food, kitchens and hospitality')
        .toList();
    expect(rows, hasLength(60));
    for (final r in rows) {
      expect(frames[r['binding']]['id'], r['id']);
      expect(frames[r['binding']]['rect'], r['rect']);
      expect(r['rect'].skip(2), [12, 12]);
      expect(InteriorPlan.sprites, contains(r['binding']));
    }
    for (final tool in foodTools) {
      final plan = InteriorPlan(InteriorKind.building, place: tool.place),
          cells = <Cell>{};
      expect(plan.objects, hasLength(22));
      for (final o in plan.objects) {
        expect(cells.add(o.cell), isTrue);
        expect(plan.edge(o.cell), isFalse);
        expect(plan.contains(o.cell), isTrue);
        expect(InteriorPlan.actorCells, isNot(contains(o.cell)));
      }
    }
  });
  final fixtures = <String, Object>{};
  for (final mode in PlayMode.values) {
    for (final tool in foodTools) {
      test(
        '${mode.label} ${tool.label} consumes stock through actual work and arrived meals',
        () {
          final r = habitatTown(mode, populated: false),
              t = r.capital,
              c = t.colony,
              money = c.session.money;
          paint(c, tool, const Cell(2, 16));
          final id = c.world.at(const Cell(2, 16)).placeId!,
              target = InteriorTarget.at(c, const Cell(2, 16))!;
          expect(
            c.session.money,
            money -
                (mode == PlayMode.survival
                    ? {
                        'bakehouse': 16000,
                        'communityKitchen': 14000,
                        'foodStall': 10000,
                      }[tool.name]!
                    : 0),
          );
          paint(c, Tool.cottage, const Cell(2, 14), const Cell(7, 14));
          advanceRegion(r, 5);
          expect(c.workEarned, 0);
          expect(t.industry.batches, isEmpty);
          expect(c.staffed(id), isFalse);
          final initial = r.encode();
          t.stock[TradeGood.provisions] = 8;
          t.produced[TradeGood.provisions] = 8;
          until(
            r,
            () =>
                t.industry.batches[id]?.served != null &&
                t.industry.batches[id]!.served > 0,
          );
          final b = t.industry.batches[id]!;
          expect(b.consumed, greaterThan(0));
          expect(b.completed, b.served + b.portions);
          expect(t.stock[TradeGood.provisions]! + b.consumed, 8);
          expect(t.produced[TradeGood.provisions], 8);
          expect(c.workEarned, greaterThan(0));
          expect(
            c.people.values.any((p) => p.mealBenefitUntil > c.clock),
            isTrue,
          );
          final before = r.encode(),
              servedBefore = b.served,
              portionsBefore = b.portions;
          final invalid = c.people.values.firstWhere(
            (p) => p.mealBenefitUntil > c.clock,
          )..socialProgress = 0;
          final benefitBefore = invalid.mealBenefitUntil;
          c.onServiceVisit!(id, invalid);
          expect(b.served, servedBefore);
          expect(b.portions, portionsBefore);
          expect(invalid.mealBenefitUntil, benefitBefore);
          // restore the authoritative snapshot after deliberately invalidating the test actor's visit progress.
          final active = SettlementRegion.decode(before),
              ac = active.capital.colony,
              at = active.capital;
          expect(active.encode(), before);
          final copy = SettlementRegion.decode(before);
          active.setSpeed(1);
          copy.setSpeed(1);
          for (var i = 0; i < 300; i++) {
            active.update(.05);
            copy.update(.05);
          }
          expect(active.encode(), copy.encode());
          active.setSpeed(0);
          final treasury = ac.session.money,
              clock = ac.clock,
              earned = ac.workEarned,
              accounts = jsonEncode(at.industry.toJson()),
              stock = Map.of(at.stock);
          expect(
            ac.session.relocate(
              evaluateMove(ac.world, const Cell(2, 16), const Cell(8, 16)),
            ),
            isTrue,
          );
          ac.reconcile(ac.session.world);
          expect(ac.session.undo(), isTrue);
          ac.reconcile(ac.session.world);
          expect(ac.session.redo(), isTrue);
          ac.reconcile(ac.session.world);
          expect(ac.clock, clock);
          expect(ac.session.money, treasury);
          expect(ac.workEarned, earned);
          expect(at.stock, stock);
          expect(jsonEncode(at.industry.toJson()), accounts);
          expect(
            SettlementRegion.decode(active.encode()).encode(),
            active.encode(),
          );
          paint(ac, Tool.remove, const Cell(1, 15));
          final frozen = jsonEncode(at.industry.toJson());
          advanceRegion(active, 10);
          expect(ac.workEarned, earned);
          expect(jsonEncode(at.industry.toJson()), frozen);
          expect(at.stock, stock);
          final broken = jsonDecode(before);
          final town = (broken['towns'] as List).first;
          town['industry']['batches'][id]['consumed'] = 0;
          expect(
            () => SettlementRegion.decode(jsonEncode(broken)),
            throwsFormatException,
          );
          if (tool == Tool.communityKitchen) {
            final build = habitatTown(mode, populated: false);
            paint(
              build.capital.colony,
              Tool.cottage,
              const Cell(2, 14),
              const Cell(7, 14),
            );
            fixtures[mode.label] = {
              'build': build.encode(),
              'empty': initial,
              'active': before,
              'id': id,
              'label': tool.label,
              'cell': [2, 16],
            };
          }
          expect(target.exists(c), isTrue);
        },
      );
    }
  }
  test('two competing kitchens cannot spend the final provision twice', () {
    final r = habitatTown(PlayMode.survival, populated: false),
        t = r.capital,
        c = t.colony;
    paint(c, Tool.communityKitchen, const Cell(2, 16));
    paint(c, Tool.communityKitchen, const Cell(5, 16));
    paint(c, Tool.cottage, const Cell(2, 14), const Cell(9, 14));
    t.stock[TradeGood.provisions] = 1;
    t.produced[TradeGood.provisions] = 1;
    advanceRegion(r, 70);
    expect(t.industry.batches.values.fold<int>(0, (n, b) => n + b.consumed), 1);
    expect(
      t.industry.batches.values.fold<int>(0, (n, b) => n + b.completed),
      1,
    );
    expect(t.stock[TradeGood.provisions], 0);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });
  test('a full serving buffer stops input use and pay while workers can finish idle shifts', () {
    final r = habitatTown(PlayMode.survival, populated: false),
        t = r.capital,
        c = t.colony;
    paint(c, Tool.bakehouse, const Cell(2, 16));
    paint(c, Tool.cottage, const Cell(2, 14));
    final id = c.world.at(const Cell(2, 16)).placeId!;
    t.stock[TradeGood.provisions] = 8;
    t.produced[TradeGood.provisions] = 8;
    until(r, () => t.industry.portions(id) == 4);
    final earned = c.workEarned,
        inputs = t.industry.batches[id]!.consumed,
        productive = c.session.conditions[id]!.productive;
    advanceRegion(r, 40);
    expect(t.industry.portions(id), 4);
    expect(t.industry.batches[id]!.consumed, inputs);
    expect(c.workEarned, earned);
    expect(c.session.conditions[id]!.productive, productive);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    for (final change in ['progress', 'portions', 'consumed']) {
      final raw = jsonDecode(r.encode());
      final data = raw['towns'][0]['industry']['batches'][id];
      data[change] = change == 'progress' ? double.nan.toString() : 999999;
      expect(
        () => SettlementRegion.decode(jsonEncode(raw)),
        throwsFormatException,
      );
    }
  });
  tearDownAll(() {
    final out = Platform.environment['ROUND5_FOOD_OUT'];
    if (out != null) {
      Directory(out).createSync(recursive: true);
      File('$out/fixtures.json').writeAsStringSync(jsonEncode(fixtures));
    }
  });
}
