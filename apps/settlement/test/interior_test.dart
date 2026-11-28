import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/interior_view.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/vessel_presentation.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show ordinaryClimate, paint;
import 'working_coasts_test.dart' show buildCoast;

void main() {
  test(
    'interior objects and residents use separate, full-size floor cells',
    () {
      for (final kind in InteriorKind.values) {
        final plan = InteriorPlan(kind), occupied = <Cell>{};
        for (final object in plan.objects) {
          expect(plan.contains(object.cell), isTrue);
          expect(plan.edge(object.cell), isFalse);
          expect(occupied.add(object.cell), isTrue);
        }
        if (kind == InteriorKind.house) {
          expect(occupied.contains(plan.occupantCell), isFalse);
          expect(plan.contains(plan.occupantCell), isTrue);
        }
      }
    },
  );
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} resolves real houses, occupants and ships without changing a save',
      () {
        final r = WorldDraft(
          '5',
          EnvironmentPreset.saltCoast,
          mode,
        ).createRegion();
        final c = ordinaryClimate(r.capital.colony),
            port = buildCoast(r.capital.colony);
        final cell = c.world.cottages.values.first;
        final target = InteriorTarget.at(c, cell)!;
        expect(target.kind, InteriorKind.house);
        expect(target.occupied(c), isFalse);
        final before = r.encode();
        final deck = InteriorTarget(
          InteriorKind.shipDeck,
          c.world.at(port.cargo).placeId!,
        );
        final vessel = vesselPoses(c, r).where((v) => v.sailing).single;
        expect(vessel.dockId, deck.id);
        expect(vessel.bounds.width, 12);
        expect(vessel.bounds.height, 12);
        expect(
          vessel.position.dx,
          c.world.berth(port.cargo, sailing: true)!.x * 12,
        );
        expect(
          vessel.position.dy,
          c.world.berth(port.cargo, sailing: true)!.y * 12,
        );
        for (var i = 0; i < 15; i++) {
          expect(target.exists(c), isTrue);
          expect(deck.exists(c), isTrue);
          expect(InteriorTarget.forBuilding(c, port.cargo)!.id, deck.id);
        }
        expect(r.encode(), before);
        expect(SettlementRegion.decode(before).encode(), before);
        final resident = target.occupant(c)!;
        resident
          ..arrived = true
          ..cell = c.world.access(cell)!
          ..activity = Activity.resting
          ..route.clear();
        expect(target.occupied(c), isTrue);
        resident.activity = Activity.sheltering;
        resident.sheltered = true;
        expect(target.occupied(c), isFalse);
        resident.activity = Activity.working;
        expect(target.occupied(c), isFalse);
        paint(c, Tool.remove, cell);
        expect(target.exists(c), isFalse);
      },
    );
  }
  test('a moved house retains the same interior identity and its new exterior location', () {
    final c = ordinaryClimate(Colony(LandscapeSession(Landscape.create())));
    paint(c, Tool.cottage, const Cell(2, 14));
    final target = InteriorTarget.at(c, const Cell(2, 14))!;
    final move = evaluateMove(c.world, const Cell(2, 14), const Cell(5, 14));
    expect(c.session.relocate(move), isTrue);
    c.reconcile(c.session.world);
    expect(target.location(c), const Cell(5, 14));
    expect(target.exists(c), isTrue);
  });
  testWidgets(
    'interior return controls fire once and narrow deck layouts scroll',
    (tester) async {
      final r = WorldDraft(
        '5',
        EnvironmentPreset.saltCoast,
        PlayMode.creative,
      ).createRegion();
      final c = r.capital.colony, port = buildCoast(r.capital.colony);
      var exits = 0, speed = -1;
      for (final kind in [InteriorKind.house, InteriorKind.shipDeck]) {
        final target = InteriorTarget(
          kind,
          kind == InteriorKind.house
              ? c.world.cottages.keys.first
              : c.world.at(port.cargo).placeId!,
        );
        if (kind == InteriorKind.house) {
          target.occupant(c)!
            ..arrived = true
            ..cell = c.world.access(target.location(c)!)!
            ..activity = Activity.resting
            ..route.clear();
        }
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 300,
                  height: 540,
                  child: InteriorView(
                    target: target,
                    colony: c,
                    art: const {},
                    onExit: () => exits++,
                    onSpeed: (value) => speed = value,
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
                    .where((widget) => widget.painter is InteriorPainter)
                    .single
                    .painter!
                as InteriorPainter;
        expect(painter.zoom.floorToDouble(), painter.zoom);
        expect(painter.zoom, greaterThanOrEqualTo(2));
        for (final image in tester.widgetList<Image>(find.byType(Image))) {
          expect(image.fit, BoxFit.contain);
        }
        if (kind == InteriorKind.house) {
          final actor = find.byWidgetPredicate(
            (widget) => widget is Image && widget.semanticLabel == null,
          );
          expect(tester.getSize(actor), Size.square(12 * painter.zoom));
        }
        final before = exits;
        await tester.tap(find.byTooltip('Back to town'));
        await tester.pump();
        expect(exits, before + 1);
        await tester.tap(
          find.byWidgetPredicate(
            (widget) =>
                widget is Image &&
                widget.semanticLabel == 'Click again to return',
          ),
        );
        await tester.pump();
        expect(exits, before + 2);
        final paused = c.speed == 0;
        await tester.tap(
          find.byTooltip(paused ? 'Resume simulation' : 'Pause simulation'),
        );
        await tester.pump();
        expect(speed, paused ? 1 : 0);
      }
    },
  );
}
