import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/opening_guide.dart';
import 'package:roag_settlement/opening_guide_widgets.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/technology.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'local_staffing_test.dart' show busyHamlet, until;
import 'settlement_continuity_test.dart' show plan;

void main() {
  test(
    'the guide counts reserved homes and jobs through cancellation and reload',
    () {
      final r = const WorldDraft(
        '202',
        EnvironmentPreset.plains,
      ).createRegion(paidTechnology: true)..setSpeed(1);
      final c = r.active.colony;
      expect(
        plan(c, Tool.cottage, const Cell(2, 14), const Cell(4, 14)),
        isTrue,
      );
      expect(OpeningGuide.of(r).message, contains('1 more home'));
      const fourth = Cell(5, 14);
      expect(r.researchTechnology(Technology.homesteads), isTrue);
      expect(plan(c, Tool.chimneyCottage, fourth), isTrue);
      final save = r.encode();
      final guide = OpeningGuide.of(r);
      expect(guide.requirements.first.label, contains('4 planned'));
      expect(guide.choice.tool, isNull);
      expect(r.encode(), save);
      expect(
        OpeningGuide.of(SettlementRegion.decode(save)).choice.tool,
        isNull,
      );
      expect(c.construction.cancelAt(fourth), isTrue);
      expect(OpeningGuide.of(r).choice.tool, Tool.cottage);
      expect(plan(c, Tool.cottage, fourth), isTrue);
      until(r, () => c.construction.orders.isEmpty);
      expect(OpeningGuide.of(r).choice.tool, Tool.garden);
      expect(plan(c, Tool.garden, const Cell(2, 16)), isTrue);
      expect(OpeningGuide.of(r).title, 'Farm planned');
      until(r, () => c.construction.orders.isEmpty);
      expect(OpeningGuide.of(r).choice.tool, Tool.market);
      expect(plan(c, Tool.market, const Cell(5, 16)), isTrue);
      expect(OpeningGuide.of(r).title, 'Market planned');
      until(r, () => r.active.stage == DevelopmentStage.village);
      expect(c.people.length, 4);
      expect(OpeningGuide.of(r).choice.action, 'discoveries');
    },
  );

  test('a connected charter uses the survey price and leads to Town goals', () {
    final r = busyHamlet(), c = r.active.colony;
    expect(OpeningGuide.of(r).title, 'A Market shift is coming');
    expect(OpeningGuide.of(r).choice.tool, isNull);
    until(r, () => r.active.stage == DevelopmentStage.village);
    expect(r.issueLandOffer(), isTrue);
    final discovery = r.pendingDiscovery!;
    expect(
      r.chooseDiscovery(discovery.milestone, discovery.choices.first.id),
      isTrue,
    );
    final guide = OpeningGuide.of(r);
    expect(guide.choice.action, 'land-offer');
    expect(guide.message, contains('adjoining district'));
    expect(
      guide.requirements.single.label,
      contains('/${Rules.coins(SettlementRegion.connectedCharterFee)} coins'),
    );
    final before = c.session.money;
    expect(r.unlockRegion(r.offeredRegions.first.id), isTrue);
    expect(c.session.money, before - SettlementRegion.connectedCharterFee);
    expect(r.towns.length, 1);
    expect(OpeningGuide.of(r).choice.tool, Tool.green);
    expect(plan(c, Tool.green, const Cell(4, 16)), isTrue);
    expect(OpeningGuide.of(r).title, 'Park planned');
    final loaded = SettlementRegion.decode(r.encode(compactTerrain: true));
    until(loaded, () => loaded.active.stage == DevelopmentStage.town);
    expect(loaded.active.townRequirements, everyElement(isTrue));
  });

  test('a closed Market needs a connection before anyone can work', () {
    final r = busyHamlet(), c = r.active.colony;
    paint(c, Tool.remove, const Cell(5, 15));
    final guide = OpeningGuide.of(r);
    expect(guide.choice.tool, Tool.path);
  });

  testWidgets(
    'the compact checklist explains autonomous shifts without orders',
    (tester) async {
      final r = busyHamlet(), before = r.encode();
      tester.view.physicalSize = const Size(820, 540);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      GuideChoice? chosen;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                chosen = await showDialog<GuideChoice>(
                  context: context,
                  builder: (_) => OpeningGuideDialog(r),
                );
              },
              child: const Text('Checklist'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Checklist'));
      await tester.pumpAndSettle();
      expect(find.text('A Market shift is coming'), findsOneWidget);
      expect(find.textContaining('One worker stays'), findsOneWidget);
      expect(find.textContaining('Move '), findsNothing);
      expect(find.text('Choose Cottage'), findsNothing);
      await tester.tap(find.text('Back to settlement'));
      await tester.pumpAndSettle();
      expect(chosen, isNull);
      expect(r.encode(), before);
    },
  );

  SettlementRegion fourWorkshops() {
    final r = const WorldDraft(
      '202',
      EnvironmentPreset.plains,
    ).createRegion(paidTechnology: true)..setSpeed(1);
    final c = r.active.colony;
    paint(c, Tool.cottage, const Cell(2, 14), const Cell(5, 14));
    paint(c, Tool.workshop, const Cell(2, 16), const Cell(5, 16));
    until(r, () => c.people.values.every((p) => p.workId != null));
    return r;
  }

  for (final assigned in [false, true]) {
    test(
      'the fifth home loses access ${assigned ? 'after' : 'before'} taking the Market shift',
      () {
        final r = fourWorkshops(), c = r.active.colony;
        paint(c, Tool.cottage, const Cell(6, 14));
        until(r, () => c.people.values.every((p) => p.arrived));

        const stall = Cell(1, 16), lane = Cell(6, 15);
        if (assigned) {
          paint(c, Tool.market, stall);
          until(r, () => c.jobs(c.places(Place.market).single.key) > 0);
        }
        paint(c, Tool.remove, lane);
        if (!assigned) paint(c, Tool.market, stall);
        final saved = r.encode(compactTerrain: true);
        final copy = SettlementRegion.decode(saved);
        final guide = OpeningGuide.of(copy);
        expect(guide.choice.tool, Tool.path);
        expect(guide.message, contains('home at 7, 15'));
        expect(copy.encode(compactTerrain: true), saved);
        expect(plan(copy.active.colony, Tool.path, lane), isTrue);
        until(copy, () => copy.active.stage == DevelopmentStage.village);
        expect(copy.active.colony.people.length, 5);

        // a new arrival can only help if the disconnected keeper has no post.
        paint(c, Tool.cottage, const Cell(1, 14));
        expect(OpeningGuide.of(r).choice.tool, assigned ? Tool.path : isNull);
      },
    );
  }

  test('when every workplace has one person a Cottage opens the Market', () {
    final r = fourWorkshops(), c = r.active.colony;
    paint(c, Tool.market, const Cell(6, 16));
    expect(OpeningGuide.of(r).choice.tool, Tool.cottage);
    expect(plan(c, Tool.cottage, const Cell(6, 14)), isTrue);
    expect(OpeningGuide.of(r).title, 'Cottage planned');
    until(r, () => r.active.stage == DevelopmentStage.village);
    expect(c.places(Place.workshop).map((e) => c.jobs(e.key)), everyElement(1));
    expect(c.jobs(c.places(Place.market).single.key), 1);
  });
}
