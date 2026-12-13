import 'package:flame/components.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roag_settlement/civic_mandates_dialog.dart';
import 'package:roag_settlement/discovery_dialog.dart';
import 'package:roag_settlement/frontier_dialog.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/settlement_game.dart';
import 'package:roag_settlement/world_creation.dart';

import 'frontier_test.dart' show roadToFind;
import 'goal12_discovery_test.dart' show discoveryRegion;
import 'mountain_expedition_test.dart' show ridge;

const discoveryChoices = [
  Discovery.causeway,
  Discovery.stonefolk,
  Discovery.hospitality,
];

(SettlementRegion, FrontierFind) woodlandCache({bool connected = true}) {
  final region = ridge();
  final find = FrontierFind(
    region.activeId,
    -1,
    Cell(4, connected ? 16 : 18),
    FrontierKind.treasure,
    expedition: ExpeditionTerrain.woodland,
    expeditionOrigin: const Cell(4, 16),
  )..reportedAt = region.clock;
  region.frontier.add(find);
  return (region, find);
}

void main() {
  testWidgets('current Survival names Village as the first discovery trigger', (
    tester,
  ) async {
    final region = const WorldDraft(
      '202',
      EnvironmentPreset.plains,
    ).createRegion(paidTechnology: true);
    await tester.pumpWidget(MaterialApp(home: DiscoveryDialog(region)));
    expect(find.textContaining('Village'), findsOneWidget);
    expect(find.textContaining('three days'), findsNothing);
  });

  test(
    'locating a report pans at the current zoom and respects reduced motion',
    () {
      final (region, findSite) = woodlandCache();
      final game = SettlementGame(region.active.colony, (_) {})
        ..onGameResize(Vector2(320, 240))
        ..canvasReady = true
        ..discoveryVisible = true;
      final view = game.camera.viewfinder..zoom = 2;
      game.locate(findSite.focusCell);
      final target = view.position.clone();
      const start = Cell(18, 12);
      game.locate(start);
      final origin = view.position.clone();
      expect(origin, isNot(target));

      game.panToLand(findSite.focusCell, keepZoom: true);
      expect(view.position, origin);
      game.update(.1);
      expect(
        view.position.distanceTo(target),
        lessThan(origin.distanceTo(target)),
      );
      expect(view.position, isNot(target));
      for (var frame = 0; frame < 15; frame++) {
        game.update(.1);
      }
      expect(view.position, target);
      expect(view.zoom, 2);

      game.locate(start);
      game.reducedMotion = true;
      game.panToLand(findSite.focusCell, keepZoom: true);
      expect(view.position, target);
      expect(view.zoom, 2);
    },
  );

  testWidgets(
    'trade commissions center their terms and group keep and withdraw actions',
    (tester) async {
      tester.view.physicalSize = const Size(1024, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final region = discoveryRegion();
      expect(RegionalLetter.commissions.notice(region), isNull);
      region.active.stage = DevelopmentStage.town;
      final offers = region.civicOffers(region.activeId);
      expect(offers, isNotEmpty);
      expect(RegionalLetter.commissions.notice(region)?.pending, 1);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => CivicMandatesDialog(
                    region,
                    RegionalLetter.commissions,
                    onChanged: () {},
                    onVisitPost: (_) {},
                  ),
                ),
                child: const Text('Read letters'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Read letters'));
      await tester.pumpAndSettle();
      expect(find.byType(DecisionOffer), findsNWidgets(offers.length));
      final accept = find.widgetWithText(
        FilledButton,
        offers.length == 1
            ? 'Accept commission'
            : 'Accept ${offers.first.title} commission',
      );
      await tester.ensureVisible(accept);
      await tester.pumpAndSettle();
      await tester.tap(accept);
      await tester.pumpAndSettle();
      expect(region.activeCivicOrder(region.activeId)?.mandate, offers.first);
      expect(RegionalLetter.commissions.notice(region)?.pending, 0);
      expect(find.text('Trade commissions'), findsNothing);

      region.activeCivicOrder(region.activeId)!.delivered = 1;
      await tester.tap(find.text('Read letters'));
      await tester.pumpAndSettle();
      expect(find.text('If withdrawn'), findsOneWidget);
      expect(
        find.text('1 of ${offers.first.quantity} delivered.'),
        findsOneWidget,
      );
      final withdraw = find.widgetWithText(FilledButton, 'Withdraw commission');
      final keep = find.byWidgetPredicate(
        (widget) =>
            widget is DecisionUtility && widget.label == 'Keep commission',
      );
      final dialog = tester.getRect(
        find.byWidget(tester.widget<Dialog>(find.byType(Dialog)).child!),
      );
      expect(dialog.center, const Offset(512, 320));
      expect(tester.getCenter(withdraw).dy, tester.getCenter(keep).dy);
      final group = tester
          .getRect(keep)
          .expandToInclude(tester.getRect(withdraw));
      expect(group.center.dx, closeTo(dialog.center.dx, 1));
      await tester.tap(keep);
      await tester.pumpAndSettle();
      expect(region.activeCivicOrder(region.activeId)?.delivered, 1);
      await tester.tap(find.text('Read letters'));
      await tester.pumpAndSettle();
      await tester.tap(withdraw);
      await tester.pumpAndSettle();
      expect(region.activeCivicOrder(region.activeId), isNull);
      expect(RegionalLetter.commissions.notice(region)?.pending, 1);
      expect(find.text('Trade commissions'), findsNothing);
    },
  );

  test('frontier supplies are exclusive and survive reload', () {
    final (region, find) = woodlandCache();
    final money = region.active.colony.session.money;
    region.active.supplied[TradeGood.provisions] = 32;
    expect(
      region.exploreFrontier(find, resolution: FrontierResolution.supplies),
      isFalse,
    );
    region.active.supplied[TradeGood.provisions] = 29;
    find.reportRead = true;
    expect(region.pendingFrontierReport, isNull);
    expect(region.openFrontierChoices, [find]);
    expect(
      region.exploreFrontier(find, resolution: FrontierResolution.supplies),
      isTrue,
    );
    expect(region.active.supplied[TradeGood.provisions], 32);
    expect(region.active.colony.session.money, money);
    expect(region.frontierCoins(region.activeId), 0);
    final copy = SettlementRegion.decode(region.encode());
    expect(copy.openFrontierChoices, isEmpty);
    expect(copy.frontier.single.keptSupplies, isTrue);
    expect(copy.exploreFrontier(copy.frontier.single), isFalse);
    expect(copy.frontierCoins(copy.activeId), 0);
  });

  test('stewardship requires a road and puts the player in charge', () {
    final region = const WorldDraft(
      '202',
      EnvironmentPreset.plains,
      PlayMode.creative,
    ).createRegion();
    expect(region.unlockParcel(EnvironmentPreset.plains), isTrue);
    final find = region.frontier.singleWhere(
      (find) => find.kind == FrontierKind.village,
    );
    expect(
      region.exploreFrontier(find, resolution: FrontierResolution.stewardship),
      isFalse,
    );
    roadToFind(region, find);
    expect(
      region.exploreFrontier(find, resolution: FrontierResolution.stewardship),
      isTrue,
    );
    final copy = SettlementRegion.decode(region.encode());
    final village = copy.frontier.singleWhere((entry) => entry.id == find.id);
    expect(village.claimed, isTrue);
    expect(village.localVillage!.managed, isTrue);
  });

  testWidgets(
    'a frontier report can be located while the decision still requires a road',
    (tester) async {
      tester.view.physicalSize = const Size(1024, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final (region, findSite) = woodlandCache(connected: false);
      FrontierChoiceResult? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showDialog<FrontierChoiceResult>(
                    context: context,
                    builder: (_) => FrontierChoiceDialog(
                      region,
                      findSite,
                      choose: (_) => throw StateError('Road is not connected'),
                    ),
                  );
                },
                child: const Text('Read report'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Read report'));
      await tester.pumpAndSettle();
      expect(find.byType(DecisionOffer), findsNWidgets(2));
      expect(find.text('Woodcutter’s cache'), findsOneWidget);
      expect(
        find.text(
          'Build or reopen a road from your town to a tile beside this site.',
        ),
        findsOneWidget,
      );
      final actions = find.byType(DecisionActions);
      expect(
        find.descendant(of: actions, matching: find.text('Consider later')),
        findsOneWidget,
      );
      expect(
        tester
            .widgetList<FilledButton>(find.byType(FilledButton))
            .where((button) => button.enabled),
        hasLength(2),
      );
      expect(find.text('Survey landscape'), findsNothing);
      await tester.tap(find.text('Show on map'));
      await tester.pumpAndSettle();
      expect(result, FrontierChoiceResult.locate);
      expect(region.openFrontierChoices, [findSite]);
    },
  );

  testWidgets(
    'the road surveyor reports the outcome and updates after restoration',
    (tester) async {
      final region = ridge()..setFreeBuild(true);
      const cell = Cell(4, 16);
      final ruins = FrontierFind(region.activeId, -1, cell, FrontierKind.ruins)
        ..ruinTheme = RuinTheme.colonnade
        ..reportedAt = 0;
      region.frontier.add(ruins);
      expect(region.exploreFrontier(ruins), isTrue);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FrontierDialog(
              region,
              find: ruins,
              restore: region.restoreRuin,
            ),
          ),
        ),
      );
      expect(find.text('The road surveyor'), findsOneWidget);
      await tester.tap(find.text('Show full line'));
      await tester.pump();
      expect(
        find.textContaining('We finished studying the ruins'),
        findsOneWidget,
      );
      expect(find.text('Show on map'), findsOneWidget);
      expect(find.text('Survey ruins'), findsNothing);
      await tester.tap(find.text('Restore heritage site'));
      await tester.pump();
      expect(region.active.colony.world.at(cell).place, Place.ancientColumn);
      expect(find.text('Restored as Ancient Column.'), findsOneWidget);
      expect(find.text('Restore heritage site'), findsNothing);
    },
  );

  testWidgets(
    'three discoveries are listed in order and choose the displayed offer',
    (tester) async {
      tester.view.physicalSize = const Size(1024, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final region = discoveryRegion();
      region.pendingDiscovery = DiscoveryOffer('first', 0, discoveryChoices);
      String? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  selected = await showDialog<String>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => DiscoveryDialog(region, celebrate: true),
                  );
                },
                child: const Text('Open offer'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open offer'));
      await tester.pumpAndSettle();
      final buttons = [
        for (final discovery in discoveryChoices)
          find.widgetWithText(FilledButton, 'Choose ${discovery.label}'),
      ];
      expect(find.byType(DecisionOffer), findsNWidgets(3));
      expect(
        tester
            .widgetList<DecisionOffer>(find.byType(DecisionOffer))
            .map((o) => o.title),
        orderedEquals(discoveryChoices.map((d) => d.label)),
      );
      final actions = find.byType(DecisionActions);
      for (final button in buttons) {
        expect(find.descendant(of: actions, matching: button), findsOneWidget);
      }
      final group = buttons
          .map(tester.getRect)
          .reduce((a, b) => a.expandToInclude(b));
      expect(group.center.dx, closeTo(tester.getCenter(actions).dx, 1));
      for (final d in discoveryChoices) {
        expect(find.text(d.description), findsOneWidget);
      }
      expect(find.text('Choose later'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(DecisionOffer), findsNWidgets(3));
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(find.byType(DecisionOffer), findsNWidgets(3));
      await tester.ensureVisible(buttons[1]);
      await tester.pumpAndSettle();
      await tester.tap(buttons[1]);
      await tester.pumpAndSettle();
      expect(selected, Discovery.stonefolk.id);
    },
  );

  testWidgets('choices stay visible while the terms scroll on a small screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final region = discoveryRegion();
    region.pendingDiscovery = DiscoveryOffer('first', 0, discoveryChoices);
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: DiscoveryDialog(region))),
    );
    await tester.pumpAndSettle();
    final lastChoice = find.widgetWithText(
      FilledButton,
      'Choose ${discoveryChoices.last.label}',
    );
    expect(lastChoice.hitTestable(), findsOneWidget);
    final actions = find.byType(DecisionActions);
    final firstChoice = find.widgetWithText(
      FilledButton,
      'Choose ${discoveryChoices.first.label}',
    );
    expect(
      tester.getTopLeft(lastChoice).dy,
      greaterThan(tester.getTopLeft(firstChoice).dy),
    );
    expect(
      tester.getCenter(lastChoice).dx,
      closeTo(tester.getCenter(actions).dx, 1),
    );
    final footer = tester.getRect(actions);
    final title = find.text('Seasonal Discoveries');
    final top = tester.getTopLeft(title).dy;
    await tester.drag(title, const Offset(0, -150));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(title).dy, lessThan(top));
    expect(tester.getRect(actions), footer);
    expect(lastChoice.hitTestable(), findsOneWidget);
  });
}
