import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roag_settlement/build_art.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/interior_view.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show ordinaryClimate, paint;
import 'local_village_test.dart' show advanceRegion;

void main() {
  test('all 91 selections have a slice and the first 32 have loaded native source bindings', () {
    final ledger = jsonDecode(
          File('../../docs/world-builder/sprite-selections/round-02-plan.json')
              .readAsStringSync(),
        ),
        selected = jsonDecode(
          File('../../docs/world-builder/sprite-selections/round-02.json')
              .readAsStringSync(),
        ) as List,
        manifest =
            jsonDecode(
                  File('assets/manifest.json').readAsStringSync(),
                )['frames']
                as Map;
    final planned = [
      for (final slice in ledger['slices'])
        for (final sprite in slice['sprites']) sprite['id'],
    ];
    expect(planned.toSet(), selected.toSet());
    expect(planned.length, selected.length);
    expect(planned.toSet(), hasLength(91));
    final first = ledger['slices'][0]['sprites'] as List;
    expect(first, hasLength(32));
    for (final sprite in first) {
      final bindings = manifest.entries
          .where((e) => e.value['id'] == sprite['id'])
          .toList();
      expect(bindings, isNotEmpty, reason: sprite['id']);
      expect(
        bindings.any(
          (e) =>
              InteriorPlan.sprites.contains(e.key) ||
              BuildArt.workSprites.contains(e.key),
        ),
        isTrue,
        reason: sprite['id'],
      );
      for (final binding in bindings) {
        expect(binding.value['rect'], sprite['rect']);
        expect((binding.value['rect'] as List).skip(2), [12, 12]);
      }
    }
  });
  test('all furnished rooms reserve separate full cells for props, sofa segments and real actors', () {
    final plans = [
      for (var v = 0; v < InteriorPlan.houseLayouts.length; v++)
        InteriorPlan(InteriorKind.house, variant: v),
      for (final place in InteriorTarget.buildings)
        InteriorPlan(InteriorKind.building, place: place),
      const InteriorPlan(InteriorKind.shipDeck),
    ];
    for (final plan in plans) {
      final occupied = <Cell>{};
      for (final object in plan.objects) {
        expect(plan.contains(object.cell), isTrue);
        expect(plan.edge(object.cell), isFalse);
        expect(occupied.add(object.cell), isTrue, reason: object.label);
      }
      final actors = plan.kind == InteriorKind.building
          ? InteriorPlan.actorCells
          : plan.kind == InteriorKind.house
          ? [plan.occupantCell]
          : <Cell>[];
      for (final cell in actors) {
        expect(plan.contains(cell), isTrue);
        expect(plan.edge(cell), isFalse);
        expect(occupied.contains(cell), isFalse);
      }
      final sofa = plan.objects
          .where((o) => o.sprite.startsWith('room-sofa-'))
          .toList();
      if (sofa.isNotEmpty) {
        expect(sofa, hasLength(3));
        expect(sofa[1].cell, Cell(sofa[0].cell.x + 1, sofa[0].cell.y));
        expect(sofa[2].cell, Cell(sofa[0].cell.x + 2, sofa[0].cell.y));
      }
    }
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} craft jobs pay only for reachable actual work, generate wares and resume exactly',
      () {
        final r = WorldDraft(
              '202',
              EnvironmentPreset.plains,
              mode,
            ).createRegion(),
            c = ordinaryClimate(r.capital.colony);
        final money = c.session.money;
        paint(c, Tool.weaver, const Cell(2, 16));
        paint(c, Tool.carpenter, const Cell(5, 16));
        expect(
          c.session.money,
          money -
              (mode == PlayMode.creative
                  ? 0
                  : Rules.cost('weaver') + Rules.cost('carpenter')),
        );
        advanceRegion(r, 5);
        expect(c.workEarned, 0);
        expect(r.capital.produced[TradeGood.wares], 0);
        paint(c, Tool.cottage, const Cell(2, 14));
        paint(c, Tool.cottage, const Cell(5, 14));
        final targets = [
          for (final cell in [const Cell(2, 16), const Cell(5, 16)])
            InteriorTarget.at(c, cell)!,
        ];
        expect(targets.every((t) => t.attendees(c).isEmpty), isTrue);
        advanceRegion(r, 35);
        for (final target in targets) {
          expect(c.jobs(target.id), 1);
          expect(c.session.conditions[target.id]!.productive, greaterThan(0));
        }
        expect(c.workEarned, greaterThan(0));
        expect(r.capital.produced[TradeGood.wares], greaterThan(0));
        final before = r.encode(), restored = SettlementRegion.decode(before);
        expect(restored.encode(), before);
        r.setSpeed(1);
        restored.setSpeed(1);
        for (var i = 0; i < 200; i++) {
          r.update(.05);
          restored.update(.05);
        }
        expect(restored.encode(), r.encode());
        r.setSpeed(0);
        paint(c, Tool.remove, const Cell(1, 15));
        final earned = c.workEarned,
            produced = r.capital.produced[TradeGood.wares];
        advanceRegion(r, 10);
        expect(c.workEarned, earned);
        expect(r.capital.produced[TradeGood.wares], produced);
        expect(targets.every((t) => t.attendees(c).isEmpty), isTrue);
      },
    );
  }
  test(
    'each artisan independently produces regional wares after real work',
    () {
      for (final mode in PlayMode.values) {
        for (final tool in [Tool.weaver, Tool.carpenter]) {
          final r = WorldDraft(
                '202',
                EnvironmentPreset.plains,
                mode,
              ).createRegion(),
              c = ordinaryClimate(r.capital.colony);
          paint(c, tool, const Cell(2, 16));
          paint(c, Tool.cottage, const Cell(2, 14));
          r.setSpeed(1);
          for (
            var i = 0;
            i < 1700 && r.capital.produced[TradeGood.wares] == 0;
            i++
          ) {
            r.update(.05);
          }
          r.setSpeed(0);
          expect(
            r.capital.produced[TradeGood.wares],
            greaterThan(0),
            reason: '${mode.label} ${tool.label}',
          );
          expect(c.people.values.single.workedSeconds, greaterThan(0));
          expect(c.people.values.single.earned, greaterThan(0));
        }
      }
    },
  );
  test('room attendance uses actual venue arrival and activity, including temporary Inn guests', () {
    final r = WorldDraft(
          '202',
          EnvironmentPreset.plains,
          PlayMode.creative,
        ).createRegion(),
        c = ordinaryClimate(r.capital.colony);
    paint(c, Tool.inn, const Cell(2, 16));
    paint(c, Tool.cottage, const Cell(2, 14));
    final target = InteriorTarget.at(c, const Cell(2, 16))!,
        person = c.people.values.single;
    expect(target.attendees(c), isEmpty);
    r.setSpeed(1);
    for (var i = 0; i < 800 && target.attendees(c).isEmpty; i++) {
      r.update(.05);
    }
    r.setSpeed(0);
    expect(target.attendees(c), [person]);
    final visit = Visit(
      'visitor-1',
      VisitorRole.merchant,
      target.id,
      c.clock,
      c.world.arrival,
    );
    visit.actor
      ..cell = c.placeAccess(target.id)!
      ..activity = Activity.socialising
      ..destination = target.id;
    c.visits[visit.id] = visit;
    expect(target.attendees(c).map((p) => p.homeId).toSet(), {
      person.homeId,
      visit.id,
    });
    final plan = InteriorPlan.forTarget(target, c), before = r.encode();
    expect(plan.actors(target, c), hasLength(2));
    expect(r.encode(), before);
    visit.actor.activity = Activity.socialTravel;
    expect(target.attendees(c), [person]);
    person.activity = Activity.workTravel;
    expect(target.attendees(c), isEmpty);
    person.activity = Activity.working;
    c.session.condition(target.id).health = 0;
    expect(target.attendees(c), isEmpty);
  });
  test('furnishing identity survives home and workplace relocation, Undo and legacy loading', () {
    final r = WorldDraft(
          '202',
          EnvironmentPreset.plains,
          PlayMode.creative,
        ).createRegion(),
        c = r.capital.colony;
    paint(c, Tool.cottage, const Cell(2, 14));
    paint(c, Tool.weaver, const Cell(2, 16));
    for (final cell in [const Cell(2, 14), const Cell(2, 16)]) {
      final target = InteriorTarget.at(c, cell)!,
          before = InteriorPlan.forTarget(target, c);
      final move = evaluateMove(c.world, cell, Cell(5, cell.y));
      expect(c.session.relocate(move), isTrue);
      c.reconcile(c.session.world);
      expect(target.location(c), Cell(5, cell.y));
      expect(InteriorPlan.forTarget(target, c).variant, before.variant);
      expect(c.session.undo(), isTrue);
      c.reconcile(c.session.world);
      expect(target.location(c), cell);
      expect(c.session.redo(), isTrue);
      c.reconcile(c.session.world);
      expect(target.exists(c), isTrue);
      paint(c, Tool.remove, Cell(5, cell.y));
      expect(target.exists(c), isFalse);
      expect(c.session.undo(), isTrue);
      c.reconcile(c.session.world);
      expect(target.exists(c), isTrue);
    }
    final saved = r.encode();
    expect(SettlementRegion.decode(saved).encode(), saved);
    final legacy = File('test/fixtures/goal09-town.json').readAsStringSync();
    final restored = SettlementRegion.decode(legacy);
    expect(restored.capital.colony.world.cottages, isNotEmpty);
    expect(
      InteriorTarget.at(
        restored.capital.colony,
        restored.capital.colony.world.cottages.values.first,
      ),
      isNotNull,
    );
  });
  testWidgets(
    'live building interiors use native actor cells, return controls and do not mutate paused saves',
    (tester) async {
      final r = WorldDraft(
            '202',
            EnvironmentPreset.plains,
            PlayMode.creative,
          ).createRegion(),
          c = ordinaryClimate(r.capital.colony);
      paint(c, Tool.weaver, const Cell(2, 16));
      paint(c, Tool.cottage, const Cell(2, 14));
      final target = InteriorTarget.at(c, const Cell(2, 16))!;
      r.setSpeed(1);
      for (var i = 0; i < 800 && target.attendees(c).isEmpty; i++) {
        r.update(.05);
      }
      r.setSpeed(0);
      expect(target.attendees(c), hasLength(1));
      final before = r.encode();
      var exits = 0;
      for (final size in [const Size(700, 700), const Size(300, 540)]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: size.width,
                  height: size.height,
                  child: InteriorView(
                    target: target,
                    colony: c,
                    art: const {},
                    onExit: () => exits++,
                    onSpeed: (_) {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final painter =
            tester
                    .widgetList<CustomPaint>(find.byType(CustomPaint))
                    .where((w) => w.painter is InteriorPainter)
                    .single
                    .painter!
                as InteriorPainter;
        expect(painter.zoom, painter.zoom.floorToDouble());
        expect(painter.zoom, greaterThanOrEqualTo(2));
        final actor = find.byWidgetPredicate(
          (w) => w is Image && w.semanticLabel == null,
        );
        expect(tester.getSize(actor), Size.square(12 * painter.zoom));
        expect(r.encode(), before);
        await tester.tap(find.byTooltip('Back to town'));
        await tester.pump();
      }
      expect(exits, 2);
    },
  );
}
