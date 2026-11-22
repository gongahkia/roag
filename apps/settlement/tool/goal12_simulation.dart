// Reproducible model measurements and multi-year, full-fidelity simulations.
import 'dart:convert';
import 'dart:io';

import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/rules.dart';

import 'goal08_fixture.dart' show paint;
import 'goal12_fixture.dart' show run;

Map<String, Object> stats(List<int> values) {
  if (values.isEmpty) return {'samples': 0};
  values.sort();
  return {
    'samples': values.length,
    'meanUs': values.reduce((a, b) => a + b) / values.length,
    'p95Us': values[(values.length * .95).floor()],
    'maxUs': values.last,
  };
}

int minted(SettlementRegion r) => r.towns.values.fold(
  0,
  (n, t) =>
      n +
      t.colony.workEarned +
      t.colony.grantEarned +
      t.colony.tradeEarned +
      t.colony.visitorEarned -
      t.colony.civicSpent -
      t.colony.visitorSpent -
      t.colony.incidentSpent,
);
int cash(SettlementRegion r) =>
    r.treasury +
    r.shipments.values
        .where((s) => !s.terminal)
        .fold<int>(0, (n, s) => n + s.price);
void require(bool condition, String message) {
  if (!condition) throw StateError(message);
}

bool build(Colony c, Tool tool, Cell cell) =>
    c.session.preview(tool, cell).valid &&
    (c.session.unlimited ||
        c.session.money >= c.session.preview(tool, cell).cost) &&
    paint(c, tool, cell);

Map<String, Object?> metrics(SettlementRegion r) => {
  'clock': r.clock,
  'towns': r.towns.length,
  'population': r.towns.values.fold<int>(
    0,
    (n, t) => n + t.colony.people.length,
  ),
  'treasury': r.treasury,
  'discoveries': r.discoveries.map((d) => d.id).toList(),
  'pending': r.pendingDiscovery?.milestone,
  'shipments': r.shipments.length,
  'deliveries': r.tradeRoutes.values.fold<int>(0, (n, t) => n + t.deliveries),
  'history': r.history.length,
  'saveBytes': utf8.encode(r.encode()).length,
  'societies': {
    for (final t in r.towns.values) t.siteId: t.colony.society.toJson(),
  },
};

void audit(SettlementRegion r, Map<String, List<Object?>> identities) {
  require(
    r.discoveries.length <= Discovery.values.length &&
        r.discoveryMilestones.length <= 32,
    'unbounded discoveries',
  );
  require(
    r.history.length <= 120 && r.shipments.length <= 128,
    'unbounded regional queues',
  );
  for (final t in r.towns.values) {
    final c = t.colony, s = c.society;
    require(c.clock == r.clock, 'regional clock drift');
    require(
      [
        s.satisfaction,
        s.anxiety,
        s.relations,
      ].every((v) => v.isFinite && v >= 0 && v <= 100),
      'unstable concerns',
    );
    require(
      s.productive <= s.employed &&
          s.employed <= s.labour &&
          s.labour <= s.population,
      'invented labour',
    );
    require(
      c.planning.length <= c.people.length + c.visits.length + 1,
      'unbounded planning queue',
    );
    require(
      c.incidentHistory.length <= 24 && c.stories.length <= 100,
      'unbounded town history',
    );
    for (final p in c.records) {
      final key = '${t.siteId}/${p.homeId}';
      final identity = [p.name, p.bodyId, p.peopleKind.id, p.trait.name];
      require(
        !identities.containsKey(key) ||
            jsonEncode(identities[key]) == jsonEncode(identity),
        'identity changed: $key',
      );
      identities[key] = identity;
    }
  }
  final text = r.encode();
  require(SettlementRegion.decode(text).encode() == text, 'inexact checkpoint');
}

void policy(SettlementRegion r, String strategy) {
  final offer = r.pendingDiscovery;
  if (offer != null) {
    final priority = strategy == 'exploration'
        ? [
            Discovery.caverns,
            Discovery.tundra,
            Discovery.deepForest,
            Discovery.mineralWorks,
            Discovery.mushroomFarm,
            Discovery.lanternRoad,
            Discovery.routes,
          ]
        : strategy == 'community'
        ? [
            Discovery.rootkin,
            Discovery.stonefolk,
            Discovery.commons,
            Discovery.stewardship,
            Discovery.hospitality,
          ]
        : [
            Discovery.harvest,
            Discovery.craft,
            Discovery.causeway,
            Discovery.preparedness,
            Discovery.commons,
          ];
    final pick =
        priority.where(offer.choices.contains).firstOrNull ??
        offer.choices.first;
    require(
      r.chooseDiscovery(offer.milestone, pick.id),
      'failed offered choice',
    );
  }
  for (final town in r.towns.values) {
    final c = town.colony;
    for (final entry
        in c.world.cottages.entries
            .followedBy(c.world.places.entries)
            .toList()) {
      if ((c.status(entry.key)?.health ?? 100) < 100) {
        build(c, Tool.repair, entry.value);
      }
    }
    if (c.world.generation?.preset == EnvironmentPreset.caverns) {
      if (r.toolAvailable(Tool.mineralWorks) &&
          c.places(Place.mineralWorks).isEmpty) {
        for (var y = 14; y >= 10; y--) {
          build(c, Tool.path, Cell(1, y));
        }
        build(c, Tool.mineralWorks, const Cell(2, 10));
      }
      if (r.toolAvailable(Tool.mushroomFarm)) {
        build(c, Tool.mushroomFarm, const Cell(2, 16));
      }
      if (r.toolAvailable(Tool.lanternRoad)) {
        for (var x = 1; x <= 7; x++) {
          build(c, Tool.lanternRoad, Cell(x, 15));
        }
      }
    }
    if (c.people.length >= 6) {
      for (var x = 8; x <= 10; x++) {
        build(c, Tool.path, Cell(x, 15));
      }
      build(c, Tool.refuge, const Cell(8, 16));
      build(c, Tool.watchpost, const Cell(9, 16));
      build(c, Tool.firehouse, const Cell(9, 14));
      build(c, Tool.cottage, const Cell(10, 14));
    }
    if (r.toolAvailable(Tool.commons)) {
      build(c, Tool.commons, const Cell(3, 16));
    } else {
      build(c, Tool.hall, const Cell(3, 16));
    }
  }
  final capital = r.capital.colony;
  if (capital.clock >= 3 * Rules.day && capital.people.length < 7) {
    for (final cell in [
      const Cell(7, 14),
      const Cell(5, 16),
      const Cell(7, 16),
    ]) {
      build(capital, Tool.cottage, cell);
    }
  }
  for (final id in ['site-01', 'site-10', 'site-11', 'site-12']) {
    if (r.towns.length >= 4 ||
        r.towns.containsKey(id) ||
        capital.session.money < 100000) {
      continue;
    }
    if (!r.discovered.contains(id)) r.discover(id);
    if (r.foundingIssue(id) != null || !r.found(id)) continue;
    final c = r.towns[id]!.colony;
    for (var x = 2; x <= 4; x++) {
      build(c, Tool.cottage, Cell(x, 14));
    }
    build(c, Tool.market, const Cell(6, 16));
    build(
      c,
      c.world.generation?.preset == EnvironmentPreset.caverns
          ? Tool.workshop
          : Tool.garden,
      const Cell(5, 14),
    );
    build(c, Tool.green, const Cell(3, 16));
    r.connectTrade('site-00', id);
  }
}

void main(List<String> args) {
  final directory = args.isEmpty ? '/tmp/roag-goal12/fixtures' : args.first;
  final output = Directory('$directory/../simulation')
    ..createSync(recursive: true);
  SettlementRegion load(String name) =>
      SettlementRegion.decode(File('$directory/$name.json').readAsStringSync());
  final mode = args.length > 1 ? args[1] : 'all';
  if (mode == 'bench' || mode == 'all') {
    final results = <String, Object>{};
    for (final name in [
      'society-scale-4',
      'society-developed-85',
      'society-developed-250',
      'society-developed-500',
      'four-biome-trade',
      'society-region-761',
    ]) {
      final r = load(name);
      run(r, 10);
      r.profile = true;
      final samples = <int>[],
          concerns = <int>[],
          navigation = <String, Object>{};
      for (var i = 0; i < 4000; i++) {
        final before = {
          for (final t in r.towns.values) t.siteId: t.colony.society.nextAt,
        };
        final watch = Stopwatch()..start();
        r.update(.05);
        samples.add(watch.elapsedMicroseconds);
        for (final t in r.towns.values) {
          if (before[t.siteId] != t.colony.society.nextAt) {
            concerns.add(t.colony.society.updateUs);
          }
        }
      }
      final save = <int>[], loadTimes = <int>[];
      var text = '';
      for (var i = 0; i < 8; i++) {
        final watch = Stopwatch()..start();
        text = r.encode();
        save.add(watch.elapsedMicroseconds);
        watch.reset();
        final decoded = SettlementRegion.decode(text);
        loadTimes.add(watch.elapsedMicroseconds);
        require(decoded.encode() == text, 'benchmark round-trip');
      }
      for (final t in r.towns.values) {
        navigation[t.siteId] = {
          'searches': t.colony.navigation.searches,
          'hits': t.colony.navigation.hits,
          'expansions': t.colony.navigation.expansions,
          'planningBacklog': t.colony.planning.length,
          'hazardUsLast': t.colony.hazardUsLast,
          'hazardUsMax': t.colony.hazardUsMax,
        };
      }
      results[name] = {
        'population': r.towns.values.fold<int>(
          0,
          (n, t) => n + t.colony.people.length,
        ),
        'tick': stats(samples),
        'concernPass': stats(concerns),
        'activeUsPerTick': r.activeModelUs / 4000,
        'backgroundUsPerTick': r.backgroundModelUs / 4000,
        'tradeUsPerTick': r.tradeUs / 4000,
        'regionalUsPerTick': r.schedulingUs / 4000,
        'save': stats(save),
        'load': stats(loadTimes),
        'bytes': utf8.encode(text).length,
        'navigation': navigation,
      };
      stdout.writeln(jsonEncode({name: results[name]}));
    }
    File('${output.path}/performance-vm.json')
        .writeAsStringSync(jsonEncode(results));
  }
  if (mode == 'long' || mode == 'all') {
    final results = <String, Object>{};
    for (final name in [
      'prosperous',
      'community',
      'exploration',
      'exposed-four-biome',
      'large-761',
    ]) {
      final r = load(
        name == 'exposed-four-biome'
            ? 'four-biome-trade'
            : name == 'large-761'
            ? 'society-region-761'
            : 'paid-first-discovery',
      );
      if (name == 'prosperous' || name == 'large-761') {
        for (final t in r.towns.values) {
          t.colony.incidentMode = IncidentMode.peaceful;
        }
      }
      if (name == 'exposed-four-biome') {
        for (final t in r.towns.values) {
          t.colony.incidentMode = IncidentMode.standard;
        }
      }
      final initialClock = r.clock,
          identities = <String, List<Object?>>{},
          checkpoints = <Object>[],
          tickWindows = <Object>[];
      var ledgerCash = cash(r),
          ledgerMinted = minted(r),
          conservationChecks = 0,
          authoredCashDelta = 0;
      audit(r, identities);
      final watch = Stopwatch()..start();
      r.setSpeed(20);
      for (var second = 1; second <= 4 * 24 * 150; second++) {
        final step = Stopwatch()..start();
        r.update(.05);
        final stepUs = step.elapsedMicroseconds;
        if (second % 150 == 0) {
          require(
            cash(r) - ledgerCash == minted(r) - ledgerMinted,
            'non-conserved work/trade accounting in $name at $second',
          );
          final population = r.towns.values.fold<int>(
            0,
            (n, t) => n + t.colony.people.length,
          );
          require(
            minted(r) - ledgerMinted <=
                population * 800 * 150 + r.towns.length * 50000,
            'income exceeds bounded real-work ceiling',
          );
          conservationChecks++;
          final beforePolicy = cash(r);
          if (name != 'large-761') {
            policy(r, name == 'exposed-four-biome' ? 'exploration' : name);
          }
          authoredCashDelta += cash(r) - beforePolicy;
          ledgerCash = cash(r);
          ledgerMinted = minted(r);
          if (second % 900 == 0) {
            audit(r, identities);
            final m = metrics(r);
            checkpoints.add(m);
            tickWindows.add({
              'second': second,
              'lastFastForwardBatchUs': stepUs,
            });
            stdout.writeln(
              '$name: $second simulated seconds, ${m['population']} residents, ${r.discoveries.length} discoveries, ${m['deliveries']} deliveries',
            );
          }
        }
      }
      audit(r, identities);
      require(
        (r.clock - initialClock - 14400).abs() < 1e-5,
        'fast-forward calendar drift',
      );
      results[name] = {
        'settings': {
          'years': 4,
          'speed': 20,
          'seed': r.geography.seedText,
          'policy': name,
          'fixture': name.startsWith('exposed') || name.startsWith('large'),
        },
        'wallSeconds': watch.elapsedMicroseconds / 1e6,
        'modelThroughputSimSecondsPerWallSecond':
            14400 / (watch.elapsedMicroseconds / 1e6),
        'initialClock': initialClock,
        'conservationChecks': conservationChecks,
        'authoredCashDelta': authoredCashDelta,
        'final': metrics(r),
        'checkpoints': checkpoints,
        'timingWindows': tickWindows,
        'identitiesStable': true,
      };
      File('${output.path}/long-$name.json')
          .writeAsStringSync(jsonEncode(results[name]));
      File('${output.path}/final-$name.json').writeAsStringSync(r.encode());
    }
    File('${output.path}/long-run-results.json')
        .writeAsStringSync(jsonEncode(results));
  }
}
