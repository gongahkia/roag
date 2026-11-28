// disposable authored maps for native-scale local village browser verification.
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/colony_test.dart' show ordinaryClimate, paint;
import '../test/frontier_test.dart' show roadToFind;
import '../test/local_development_fixture.dart';
import '../test/local_village_test.dart' show advanceRegion;

List<Cell> connector(Colony c, LocalVillage village) {
  final world = c.world,
      main = world.pathComponent(world.arrival),
      goal = world.pathComponent(village.root);
  final previous = <Cell, Cell?>{for (final cell in main) cell: null},
      queue = Queue<Cell>()..addAll(main);
  Cell? found;
  while (queue.isNotEmpty && found == null) {
    final cell = queue.removeFirst();
    if (goal.contains(cell)) {
      found = cell;
      break;
    }
    for (final next in cell.neighbours) {
      if (!world.contains(next) ||
          previous.containsKey(next) ||
          world.at(next).buildingId != null ||
          [Terrain.water, Terrain.rock].contains(world.at(next).terrain)) {
        continue;
      }
      previous[next] = cell;
      queue.add(next);
    }
  }
  if (found == null) {
    throw StateError('No buildable connection for visual fixture.');
  }
  final cells = <Cell>[];
  for (Cell? next = found; next != null; next = previous[next]) {
    cells.add(next);
  }
  return cells.reversed.toList();
}

void main() {
  test('write authored local village and eight-layout fixtures', () {
    final out = Directory(
      Platform.environment['LOCAL_VILLAGE_OUT'] ?? '/tmp/roag-local-villages',
    )..createSync(recursive: true);
    final result = <String, Object>{};
    for (final mode in PlayMode.values) {
      final r = WorldDraft(
            '202',
            EnvironmentPreset.plains,
            mode,
          ).createRegion(),
          c = ordinaryClimate(r.active.colony);
      c.session.money = 1000000;
      developLocally(r, force: true);
      paint(c, Tool.cottage, const Cell(2, 14));
      paint(c, Tool.workshop, const Cell(8, 14));
      paint(c, Tool.workshop, const Cell(10, 14));
      roadToFind(
        r,
        FrontierFind(r.activeId, 0, const Cell(39, 15), FrontierKind.treasure),
      );
      advanceRegion(r, 24);
      if (r.pendingDiscovery != null) {
        final offer = r.pendingDiscovery!;
        r.chooseDiscovery(offer.milestone, offer.choices.first.id);
      }
      expect(
        r.active.stage.index,
        greaterThanOrEqualTo(DevelopmentStage.village.index),
      );
      result['before-${mode.label}'] = r.encode();
      r.unlockParcel(EnvironmentPreset.plains);
      final v = r.frontier
          .singleWhere((f) => f.localVillage != null)
          .localVillage!;
      final workshop = c.world.places.entries.firstWhere(
        (p) => v.contains(p.value) && c.kind(p.key) == Place.workshop,
      );
      paint(c, Tool.remove, workshop.value);
      final road = connector(c, v);
      for (final cell in road) {
        final lot = c.world.at(cell);
        if (lot.terrain == Terrain.forest ||
            lot.terrain == Terrain.marsh ||
            lot.scenery == Scenery.oak) {
          paint(c, Tool.clear, cell);
        }
      }
      advanceRegion(r, 15);
      result[mode.label] = {
        'save': r.encode(),
        'connection': [
          for (final cell in road) [cell.x, cell.y],
        ],
      };
      final pair = SettlementRegion.decode(
        result['before-${mode.label}'] as String,
      );
      expect(pair.unlockParcel(EnvironmentPreset.plains), isTrue);
      expect(pair.unlockParcel(EnvironmentPreset.plains), isTrue);
      for (final find in pair.localFinds.where((f) => f.localVillage != null)) {
        roadToFind(pair, find);
        expect(pair.exploreFrontier(find), isTrue);
      }
      advanceRegion(pair, 28);
      result['pair-${mode.label}'] = pair.encode();
    }
    final gallery = <Object>[];
    var i = 0;
    for (final layout in VillagePlan.layouts.keys) {
      final r = WorldDraft(
            '${202 + i++}',
            EnvironmentPreset.plains,
            PlayMode.creative,
          ).createRegion(),
          c = r.active.colony;
      final old = c.world,
          area = old.adjoining(LandDirection.east, EnvironmentPreset.plains),
          terrain = ParcelTerrain.generate(old, area.biome);
      final plan = VillagePlan.generate(old, area, terrain, layout: layout)!;
      plan.stamp(terrain, area);
      expect(
        c.session.purchaseParcel(
          old,
          area,
          terrain,
          0,
          counter: plan.counter,
          villageRoots: [plan.village.root],
        ),
        isTrue,
      );
      c.reconcile(c.session.world);
      r.revealFrontier(area, village: plan.village);
      gallery.add({'layout': layout, 'save': r.encode()});
    }
    result['gallery'] = gallery;
    File('${out.path}/fixtures.json').writeAsStringSync(jsonEncode(result));
  });
}
