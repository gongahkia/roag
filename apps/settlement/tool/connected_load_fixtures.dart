// Generates disposable, validated regional saves for the connected browser load test.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/technology.dart';
import 'package:roag_settlement/world_creation.dart';

import 'goal08_fixture.dart' show add;

void main() {
  test('generate a fully connected set of surface settlements', () {
    final out = Directory(Platform.environment['CONNECTED_LOAD_OUT']!)
      ..createSync(recursive: true);
    final seed = Platform.environment['CONNECTED_LOAD_SEED'] ?? '202';
    final region =
        WorldDraft(
          seed,
          EnvironmentPreset.plains,
          PlayMode.creative,
          true,
        ).createRegion(
          paidTechnology: true,
          ecologicalTerrain: true,
          livingTowns: true,
        );
    region.setSpeed(4);
    void learn(Technology technology) {
      if (region.hasTechnology(technology)) return;
      for (final required in technology.requires) {
        learn(required);
      }
      expect(region.researchTechnology(technology), isTrue);
    }

    Technology.values.forEach(learn);
    while (true) {
      final site = region.tradePostSites.firstOrNull;
      if (site == null) break;
      expect(region.charterTradePost(site.id), isTrue, reason: site.id);
    }
    final coast = region.towns.values.firstWhere(
      (town) =>
          region.geography.site(town.siteId).environment ==
          EnvironmentPreset.saltCoast,
    );
    buildHarbour(coast.colony);
    expect(region.chartHarbour(coast.siteId), isTrue);
    expect(region.found(RegionalCommerce.offshoreSite), isTrue);
    buildHarbour(region.towns[RegionalCommerce.offshoreSite]!.colony);

    for (final (index, town) in region.towns.values.indexed) {
      town.colony
        ..incidentMode = IncidentMode.peaceful
        ..nextSpecialAt = 1000000000;
      develop(town.colony, town == region.capital ? 60 : 30);
      town.stock[TradeGood.provisions] = index.isEven ? 18 : 2;
      town.stock[TradeGood.materials] = index.isOdd ? 16 : 2;
      town.stock[TradeGood.wares] = index.isEven ? 2 : 12;
      town.produced.addAll(town.stock);
    }
    for (final edge in region.geography.connections) {
      if (region.towns.containsKey(edge.a) &&
          region.towns.containsKey(edge.b)) {
        region.connectTrade(edge.a, edge.b);
      }
    }
    while (region.clock < 120) {
      region.update(.05);
    }
    expect(
      region.towns.values.fold<int>(0, (n, t) => n + t.colony.workEarned),
      greaterThan(0),
    );
    expect(region.shipments, isNotEmpty);
    region.almanac.enabled = true;
    region.collectAlmanac();
    region.enableConnectedCharters();

    final manifests = <String, Object>{};
    void capture(String name) {
      // These snapshots start after the generated letters and reports have been read.
      for (final id in region.patronBonds.keys.toList()) {
        region.patronBonds[id] = PatronBond.invited;
        expect(region.choosePatron(id, PatronBond.sponsor), isTrue);
      }
      for (final find in region.frontier) {
        find.reportedAt ??= region.clock;
        find.reportRead = true;
      }
      final towns = region.towns.values
          .where(
            (town) =>
                region.geography.site(town.siteId).environment !=
                EnvironmentPreset.caverns,
          )
          .toList();
      final capital = towns.removeAt(0);
      towns.insert(5, capital);
      final origins = <String, List<int>>{};
      var top = 0;
      for (var index = 0; index < towns.length; index += 4) {
        var left = 0, rowHeight = 0;
        for (final town in towns.skip(index).take(4)) {
          final world = town.colony.world;
          origins[town.siteId] = [left - world.left, top - world.top];
          left += world.width;
          rowHeight = math.max(rowHeight, world.height);
        }
        top += rowHeight;
      }
      final datum = jsonDecode(region.encode()) as Map<String, dynamic>;
      datum['connectedCharters']['origins'] = origins;
      final restored = SettlementRegion.decode(jsonEncode(datum));
      expect(restored.towns, hasLength(restored.geography.sites.length));
      expect(
        restored.surveyedLand.group(restored.activeId),
        unorderedEquals(origins.keys),
      );
      final save = restored.encode();
      expect(SettlementRegion.decode(save).encode(), save);
      final compact = restored.encode(compactTerrain: true);
      expect(SettlementRegion.decode(compact).encode(), save);
      File('${out.path}/$name.json').writeAsStringSync(save);
      final central = restored.active.colony.world;
      final build = central.cells.firstWhere(
        (cell) =>
            cell.x > 0 &&
            cell.x < 16 &&
            cell.y >= central.arrival.y - 3 &&
            cell.y <= central.arrival.y &&
            restored.active.colony.session.preview(Tool.green, cell).valid,
      );
      final data = {
        'towns': restored.towns.length,
        'connectedSurface': origins.length,
        'people': restored.towns.values.fold(
          0,
          (n, t) => n + t.colony.people.length,
        ),
        'parcels': restored.towns.values.fold(
          0,
          (n, t) => n + t.colony.world.parcels.length,
        ),
        'surfaceCells': restored.surveyedLand.bounds.values.fold(
          0,
          (n, w) => n + w.width * w.height,
        ),
        'maximumTown': [central.width, central.height],
        'routes': restored.tradeRoutes.length,
        'shipments': restored.shipments.length,
        'saveBytes': utf8.encode(save).length,
        'west': towns[4].siteId,
        'far': towns.last.siteId,
        'active': restored.activeId,
        'names': {
          for (final town in restored.towns.values) town.siteId: town.name,
        },
        'search': restored.active.colony.people.values.first.name,
        'build': [build.x, build.y],
        'arrival': [central.arrival.x, central.arrival.y],
      };
      manifests[name] = data;
      stdout.writeln('$name: $data');
    }

    capture('connected');
    region.connectedCharters = false;
    for (final town in region.towns.values) {
      if (region.geography.site(town.siteId).environment ==
          EnvironmentPreset.caverns) {
        continue;
      }
      region.visit(town.siteId);
      for (final direction in [LandDirection.east, LandDirection.south]) {
        while (town.colony.world.canExpand(direction)) {
          final index = town.colony.world.parcels.length;
          final biome = LandParcel.biomes[index % LandParcel.biomes.length];
          expect(
            region.appendAdjoiningParcel(town, biome, direction, 0),
            isTrue,
          );
        }
      }
    }
    region.enableConnectedCharters();
    region.visit(region.capital.siteId);
    capture('maximum');
    File(
      '${out.path}/connected-load.json',
    ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(manifests));
  }, timeout: const Timeout(Duration(minutes: 8)));
}

void develop(Colony colony, int target) {
  final world = colony.world, lane = colony.world.arrival.y;
  final block = {
    for (final y in [lane, lane + 3, lane + 6, lane + 9])
      for (var x = 0; x < 19; x++) Cell(x, y),
    for (var y = lane; y <= lane + 9; y++) Cell(0, y),
  };
  final plots = [
    for (final y in [
      lane + 1,
      lane + 2,
      lane + 4,
      lane + 5,
      lane + 7,
      lane + 8,
    ])
      for (var x = 1; x < 19; x++)
        if (world.contains(Cell(x, y))) Cell(x, y),
  ];
  final plotSet = plots.toSet();
  colony.session.world = Landscape(
    world.seed,
    world.width,
    world.height,
    [
      for (final cell in world.cells)
        if (block.contains(cell) && !world.occupied(cell))
          const Lot(path: true)
        else if (plotSet.contains(cell) && !world.occupied(cell))
          const Lot()
        else
          world.at(cell),
    ],
    generation: world.generation,
    nextCottageId: world.nextCottageId,
    villageRoots: world.villageRoots,
  );
  colony.reconcile(colony.session.world);
  final free = plots.where((cell) => !colony.world.occupied(cell)).toList();
  for (final tool in [
    Tool.market,
    Tool.green,
    Tool.hall,
    Tool.workshop,
    Tool.garden,
    Tool.garden,
    Tool.workshop,
    Tool.garden,
    Tool.watchpost,
    Tool.firehouse,
  ]) {
    final index = free.indexWhere(
      (cell) => colony.session.preview(tool, cell).valid,
    );
    if (index >= 0) add(colony, tool, free.removeAt(index));
  }
  for (final cell in free.reversed) {
    if (colony.people.length >= target) break;
    if (colony.session.preview(Tool.cottage, cell).valid) {
      add(colony, Tool.cottage, cell);
    }
  }
  expect(colony.people.length, greaterThanOrEqualTo(target));
}

void buildHarbour(Colony colony) {
  final world = colony.world;
  final visited = <Cell, Cell?>{world.arrival: null};
  final pending = [world.arrival];
  for (var i = 0; i < pending.length; i++) {
    final road = pending[i];
    for (final cell in road.neighbours) {
      if (!world.contains(cell) ||
          visited.containsKey(cell) ||
          world.at(cell).terrain == Terrain.water) {
        continue;
      }
      if (!world.occupied(cell) &&
          world.at(cell).terrain.buildable &&
          world.berth(cell, sailing: true) != null) {
        final path = {road};
        var at = road;
        while (true) {
          final step = visited[at];
          if (step == null) break;
          path.add(step);
          at = step;
        }
        colony.session.world = Landscape(
          world.seed,
          world.width,
          world.height,
          [
            for (final tile in world.cells)
              if (path.contains(tile))
                const Lot(path: true)
              else
                world.at(tile),
          ],
          generation: world.generation,
          villageRoots: world.villageRoots,
          nextCottageId: world.nextCottageId,
        );
        colony.reconcile(colony.session.world);
        add(colony, Tool.cargoWharf, cell);
        return;
      }
      if (!world.occupied(cell) || world.at(cell).path) {
        visited[cell] = road;
        pending.add(cell);
      }
    }
  }
  fail('Missing buildable sea berth in ${world.generation?.preset}');
}
