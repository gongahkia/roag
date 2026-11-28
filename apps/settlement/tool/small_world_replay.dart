// Disposable browser inputs and full authoritative replay checkpoints.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/colony_test.dart' show ordinaryClimate, paint;
import '../test/goal11_trade_test.dart' show runUntil;
import 'goal08_fixture.dart' show add;

void tick(SettlementRegion region, int count) {
  for (var i = 0; i < count; i++) {
    region.update(.05);
  }
}

void main() {
  test('prepare small worlds and replay exact fixed-tick checkpoints', () {
    final input = Platform.environment['SETTLEMENT_FIXTURE_DIR']!;
    final output = Directory(Platform.environment['SETTLEMENT_REPLAY_OUT']!)
      ..createSync(recursive: true);
    final village = jsonDecode(
      File('$input/villages/fixtures.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final ferries = jsonDecode(
      File('$input/ferries/fixtures.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final cases = <String, Object>{};

    void record(String name, SettlementRegion region, {bool browser = true}) {
      region.setSpeed(0);
      while (region.pendingDiscovery != null) {
        final offer = region.pendingDiscovery!;
        expect(
          region.chooseDiscovery(offer.milestone, offer.choices.first.id),
          isTrue,
        );
      }
      final initial = region.encode();
      expect(SettlementRegion.decode(initial).encode(), initial);
      File('${output.path}/$name-initial.json').writeAsStringSync(initial);
      final colony = region.active.colony;
      final drag = <Cell>[];
      if (browser) {
        // Three ordinary buildable cells near the default camera.
        for (var y = 12; y <= 18 && drag.isEmpty; y++) {
          for (var x = 2; x <= 11 && drag.isEmpty; x++) {
            final row = [for (var i = 0; i < 3; i++) Cell(x + i, y)];
            if (row.every((c) => colony.session.preview(Tool.path, c).valid)) {
              drag.addAll(row);
            }
          }
        }
        expect(drag, hasLength(3));
        final world = colony.world;
        final home = world.cottages.values.firstWhere(
          (c) => c.x >= 2 && c.x <= 12 && c.y >= 12 && c.y <= 17,
        );
        cases[name] = {
          'mode': name.split('-').last,
          'towns': [
            for (final town in region.towns.values)
              {
                'site': town.siteId,
                'residents': town.colony.people.length,
                'arrived': town.colony.people.values
                    .where((p) => p.arrived)
                    .length,
                'weather': town.colony.weather.name,
                'season': town.colony.season.name,
                'size': [town.colony.world.width, town.colony.world.height],
              },
          ],
          'villages': region.localFinds
              .where((f) => f.localVillage != null)
              .length,
          'exploredFinds': region.localFinds.where((f) => f.claimed).length,
          'parcels': world.parcels.length,
          'knownSites': region.discovered.length,
          'shipments': region.shipments.values
              .map((s) => s.state.name)
              .toList(),
          'drag': [
            for (final c in drag) [c.x, c.y],
          ],
          'home': [home.x, home.y],
        };
        paint(colony, Tool.path, drag.first, drag.last);
      }
      region.setSpeed(1);
      tick(region, 200);
      if (browser) {
        final session = colony.session, money = colony.session.money;
        expect(session.undo(), isTrue);
        colony.reconcile(session.world, restored: true);
        expect(session.redo(), isTrue);
        colony.reconcile(session.world, restored: true);
        expect(session.money, money);
      }
      tick(region, 200);
      final checkpoint = region.encode();
      File('${output.path}/$name-tick400.json').writeAsStringSync(checkpoint);
      final restored = SettlementRegion.decode(checkpoint);
      expect(restored.encode(), checkpoint);
      for (final run in [region, restored]) {
        tick(run, 200);
        if (run.towns.length > 1) expect(run.visit('site-01'), isTrue);
        tick(run, 3400);
        expect(
          run.towns.values.every((t) => t.colony.clock == run.clock),
          isTrue,
        );
      }
      expect(restored.encode(), region.encode());
      File('${output.path}/$name-tick4000.json')
          .writeAsStringSync(region.encode());
    }

    for (final mode in PlayMode.values) {
      final name = mode.label;
      final starter = WorldDraft(
        '202',
        EnvironmentPreset.plains,
        mode,
      ).createRegion();
      final colony = ordinaryClimate(starter.active.colony);
      for (var x = 2; x <= 5; x++) {
        paint(colony, Tool.cottage, Cell(x, 14));
      }
      starter.setSpeed(1);
      tick(starter, 240);
      record('starter-$name', starter);

      final local = SettlementRegion.decode(village['pair-$name'] as String);
      expect(local.towns, hasLength(1));
      expect(local.active.colony.world.parcels, hasLength(2));
      expect(
        local.localFinds.where((f) => f.localVillage != null && f.claimed),
        hasLength(2),
      );
      record('local-$name', local);

      final regional = SettlementRegion.decode(
        village['before-$name'] as String,
      );
      expect(
        regional.discover('site-01') || regional.discovered.contains('site-01'),
        isTrue,
      );
      expect(regional.found('site-01'), isTrue);
      final remote = ordinaryClimate(regional.towns['site-01']!.colony);
      // Author a single timber stand; production and freight use ordinary work.
      remote.session.world = remote.world.replace(
        const Cell(2, 10),
        const Lot(terrain: Terrain.forest, scenery: Scenery.oak),
      );
      remote.reconcile(remote.session.world);
      for (var y = 14; y >= 12; y--) {
        add(remote, Tool.path, Cell(1, y));
      }
      for (var x = 2; x <= 5; x++) {
        add(remote, Tool.cottage, Cell(x, 14));
      }
      add(remote, Tool.market, const Cell(6, 16));
      add(remote, Tool.lumberCamp, const Cell(2, 12));
      expect(regional.connectTrade('site-00', 'site-01'), isTrue);
      regional.setSpeed(1);
      runUntil(
        regional,
        () => regional.shipments.values.any(
          (s) => s.state == ShipmentState.transit,
        ),
      );
      record('regional-$name', regional);
      record(
        'ferry-$name',
        SettlementRegion.decode(ferries['sailing-$name'] as String),
        browser: false,
      );
    }

    final legacy = File('test/fixtures/goal09-town.json').readAsStringSync();
    final oldColony = Colony.decode(legacy);
    final migrated = SettlementRegion.decode(legacy);
    expect(migrated.active.colony.encode(), oldColony.encode());
    record('legacy', migrated, browser: false);
    File('${output.path}/cases.json').writeAsStringSync(jsonEncode(cases));
  });
}
