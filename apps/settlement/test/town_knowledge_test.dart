import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/construction_catalogue.dart';
import 'package:roag_settlement/construction_progression.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;

SettlementRegion start([PlayMode mode = PlayMode.survival]) => WorldDraft(
  '202',
  EnvironmentPreset.plains,
  mode,
).createRegion(knowledgeProgression: true)..enableConnectedCharters();

void stepRegion(SettlementRegion region) {
  for (var i = 0; i < 30; i++) {
    region.update(.05);
  }
}

void main() {
  test('new Survival starts with an essentials-only radial menu and learns at real milestones', () {
    final r = start();
    expect(r.constructionVersion, 2);
    expect(
      ConstructionCatalogue.ranked(r, {}).toSet(),
      ConstructionProgression.foundation,
    );
    expect(r.toolAvailable(Tool.rowHouse), isFalse);
    expect(r.toolAvailable(Tool.watchpost), isFalse);
    expect(r.toolAvailable(Tool.stoneRoad), isFalse);
    expect(r.capital.colony.session.available!(Tool.chimneyCottage), isFalse);
    r.capital.colony.clock = 4 * Rules.day;
    stepRegion(r);
    expect(r.pendingDiscovery, isNull);

    r.capital.stage = DevelopmentStage.village;
    stepRegion(r);
    expect(r.toolAvailable(Tool.watchpost), isTrue);
    expect(r.toolAvailable(Tool.chimneyCottage), isTrue);
    expect(r.toolAvailable(Tool.stoneRoad), isTrue);
    expect(r.toolAvailable(Tool.rowHouse), isFalse);
    final offer = r.pendingDiscovery!;
    expect(offer.milestone, 'first');
    expect(offer.choices, hasLength(3));
    expect(
      offer.choices.any(ConstructionProgression.townStudies.contains),
      isFalse,
    );
    expect(r.chooseDiscovery(offer.milestone, offer.choices.first.id), isTrue);
    stepRegion(r);
    expect(r.pendingDiscovery, isNull);

    r.capital.stage = DevelopmentStage.town;
    stepRegion(r);
    expect(r.pendingDiscovery?.milestone, 'town-council');
    expect(r.eligibleDiscovery(Discovery.civicPalace), isTrue);
    final save = r.encode();
    expect(SettlementRegion.decode(save).encode(), save);
    expect(Tool.values.every(start(PlayMode.creative).toolAvailable), isTrue);
  });

  test('a native cavern start can establish food and roads before advanced studies', () {
    final r = const WorldDraft(
      '5',
      EnvironmentPreset.caverns,
      PlayMode.survival,
    ).createRegion(knowledgeProgression: true);
    expect(r.toolAvailable(Tool.mushroomFarm), isTrue);
    expect(r.toolAvailable(Tool.lanternRoad), isTrue);
    expect(r.toolAvailable(Tool.mineralWorks), isFalse);
  });

  test(
    'survey reports wait for both Village and a connected road, then persist',
    () {
      final r = start(), c = r.capital.colony;
      var world = c.world;
      final edge = world.right, y = world.arrival.y;
      final parcel = world.adjoining(
        LandDirection.east,
        EnvironmentPreset.woodlands,
      );
      world = world.appendParcel(
        parcel,
        List.filled(parcel.width * parcel.height, const Lot()),
      );
      for (var x = 1; x < edge + 3; x++) {
        world = world.replace(Cell(x, y), const Lot(path: true));
      }
      c.session.world = world;
      c.reconcile(world);
      final find = FrontierFind(
        r.activeId,
        0,
        Cell(edge + 5, y),
        FrontierKind.treasure,
      );
      r.frontier.add(find);

      stepRegion(r);
      expect(r.pendingFrontierReport, isNull);
      expect(r.frontierAt(find.cell), isNull);
      r.capital.stage = DevelopmentStage.village;
      stepRegion(r);
      expect(r.pendingFrontierReport, same(find));
      expect(r.frontierAt(find.cell), same(find));
      expect(r.exploreFrontier(find), isFalse);
      final reported = find.reportedAt;
      find.reportRead = true;
      final saved = r.encode();
      final restored = SettlementRegion.decode(saved);
      expect(restored.encode(), saved);
      expect(restored.pendingFrontierReport, isNull);
      expect(restored.frontierAt(find.cell)?.reportedAt, reported);
      expect(
        r.history.where((entry) => entry['kind'] == 'frontier-report'),
        hasLength(1),
      );

      final bad = jsonDecode(saved);
      bad['frontier']['finds'][0]['reportedAt'] = r.clock + 5;
      expect(
        () => SettlementRegion.decode(jsonEncode(bad)),
        throwsFormatException,
      );

      paint(c, Tool.path, Cell(edge + 3, y), Cell(edge + 4, y));
      final money = c.session.money;
      expect(r.exploreFrontier(find), isTrue);
      expect(r.exploreFrontier(find), isFalse);
      expect(c.session.money, money + r.frontierReward(find));
    },
  );
}
