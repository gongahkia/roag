// Disposable authored fixtures. Source saves and private browser profiles are never read.
import 'dart:convert';
import 'dart:io';

import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_generation.dart';

import 'goal08_fixture.dart' show add, paint;
import 'scaling_fixture.dart' show scalingTown;

void run(SettlementRegion r, double seconds) {
  r.setSpeed(1);
  for (var i = 0; i < (seconds * 20).round(); i++) {
    r.update(.05);
  }
}

void until(SettlementRegion r, bool Function() done, [double limit = 800]) {
  r.setSpeed(1);
  for (var i = 0; i < limit * 20 && !done(); i++) {
    r.update(.05);
  }
  if (!done()) throw StateError('Condition unavailable after ${r.clock}s');
}

void selectFixture(SettlementRegion r, Discovery choice) {
  if (!r.eligibleDiscovery(choice)) {
    throw StateError('Ineligible fixture ${choice.name}');
  }
  final milestone = r.discoveryMilestones.contains('first')
      ? 'fixture-${r.discoveryMilestones.length + 1}'
      : 'first';
  r.discoveryMilestones.add(milestone);
  r.pendingDiscovery = DiscoveryOffer(milestone, r.clock, [choice]);
  if (!r.chooseDiscovery(milestone, choice.id)) {
    throw StateError('Fixture transaction failed');
  }
  r.remember(
    'debug',
    r.activeId,
    'Explicit Sudo-style discovery fixture: ${choice.label}; not a natural draft.',
  );
}

void settlement(Colony c, {bool forest = false, bool protected = false}) {
  for (var x = forest ? 3 : 2; x <= 7; x++) {
    add(c, Tool.cottage, Cell(x, 14));
  }
  add(c, Tool.market, const Cell(6, 16));
  add(c, Tool.green, const Cell(3, 16));
  if (c.world.generation?.preset == EnvironmentPreset.caverns) {
    add(c, Tool.mushroomFarm, const Cell(2, 16));
    paint(c, Tool.path, const Cell(0, 15), const Cell(0, 12));
    add(c, Tool.mineralWorks, const Cell(0, 11));
    add(c, Tool.workshop, const Cell(4, 16));
  } else if (forest) {
    final tree = [
      const Cell(2, 12),
      const Cell(2, 13),
      const Cell(1, 13),
      const Cell(3, 12),
    ].firstWhere((p) => c.session.preview(Tool.plant, p).valid);
    add(c, Tool.plant, tree);
    add(c, Tool.lumberCamp, const Cell(2, 14));
    add(c, Tool.workshop, const Cell(4, 16));
  } else {
    add(c, Tool.garden, const Cell(2, 16));
    add(c, Tool.workshop, const Cell(4, 16));
  }
  if (protected) {
    paint(c, Tool.path, const Cell(7, 15), const Cell(10, 15));
    add(c, Tool.firehouse, const Cell(8, 14));
    add(c, Tool.watchpost, const Cell(9, 14));
    add(c, Tool.refuge, const Cell(8, 16));
    add(c, Tool.hall, const Cell(9, 16));
    add(c, Tool.cottage, const Cell(10, 14));
  }
}

SettlementRegion regionalFixture() {
  final r = SettlementRegion.fromColony(
    Colony(
      LandscapeSession(WorldGeneration.create('202', EnvironmentPreset.plains)),
    ),
    progression: ProgressionMode.freeBuild,
  );
  for (final d in [
    Discovery.caverns,
    Discovery.tundra,
    Discovery.deepForest,
    Discovery.mushroomFarm,
    Discovery.mineralWorks,
    Discovery.lanternRoad,
    Discovery.commons,
    Discovery.stonefolk,
    Discovery.rootkin,
  ]) {
    selectFixture(r, d);
  }
  settlement(r.capital.colony, protected: true);
  for (final (id, name) in [
    ('site-10', 'Northlight'),
    ('site-11', 'Elder Grove'),
    ('site-12', 'Below Hearth'),
  ]) {
    if (!r.found(id, name: name)) throw StateError('Cannot found $id');
    final c = r.towns[id]!.colony;
    c.incidentMode = IncidentMode.peaceful;
    settlement(c, forest: id == 'site-11', protected: true);
    if (!r.connectTrade('site-00', id)) throw StateError('Cannot connect $id');
  }
  r.capital.colony.incidentMode = IncidentMode.peaceful;
  until(r, () => r.tradeRoutes.values.every((route) => route.deliveries > 0));
  r.setFreeBuild(false);
  r.progression = ProgressionMode.discovery;
  r.remember(
    'debug',
    'site-00',
    'Developed four-biome fixture: buildings were explicitly free-authored; work, goods, travel, service and payments are real.',
  );
  return r;
}

void main(List<String> args) {
  final out = Directory(args.isEmpty ? '/tmp/roag-goal12/fixtures' : args.first)
    ..createSync(recursive: true);
  void save(String name, SettlementRegion r) {
    r.setSpeed(0);
    final text = r.encode();
    if (SettlementRegion.decode(text).encode() != text) {
      throw StateError('Inexact $name checkpoint');
    }
    File('${out.path}/$name.json').writeAsStringSync(text);
    stdout.writeln(
      '$name: ${r.towns.length} towns; ${r.towns.values.fold<int>(0, (n, t) => n + t.colony.people.length)} residents; ${text.length} characters',
    );
  }

  final ordinary = SettlementRegion.fromColony(
    Colony(
      LandscapeSession(WorldGeneration.create('5', EnvironmentPreset.plains)),
    ),
    progression: ProgressionMode.discovery,
  );
  final first = ordinary.capital.colony;
  paint(first, Tool.cottage, const Cell(2, 14), const Cell(5, 14));
  add(first, Tool.garden, const Cell(2, 16));
  add(first, Tool.workshop, const Cell(4, 16));
  add(first, Tool.market, const Cell(6, 16));
  add(first, Tool.green, const Cell(6, 14));
  until(ordinary, () => ordinary.pendingDiscovery != null);
  save('paid-first-discovery', ordinary);

  final region = regionalFixture();
  save('four-biome-trade', region);
  final snowbound = SettlementRegion.decode(region.encode());
  selectFixture(snowbound, Discovery.causeway);
  for (final id in ['site-00', 'site-10']) {
    final c = snowbound.towns[id]!.colony;
    c.climate = Climate(
      c.world.seed,
      calendar: c.climate.calendar,
      environment: c.world.generation!.preset,
      fixedWeather: WeatherKind.snow,
    );
  }
  save('snowbound-pass', snowbound);
  for (final id in ['site-10', 'site-11', 'site-12']) {
    final view = SettlementRegion.decode(region.encode())..visit(id);
    save('view-$id', view);
  }
  for (final (id, kind) in [
    ('site-10', IncidentKind.coldSnap),
    ('site-12', IncidentKind.caveObstruction),
    ('site-12', IncidentKind.caveBats),
    ('site-11', IncidentKind.groveCat),
  ]) {
    final r = SettlementRegion.decode(region.encode())..visit(id);
    final c = r.active.colony;
    c.incidentMode = kind == IncidentKind.groveCat
        ? IncidentMode.peaceful
        : IncidentMode.standard;
    if (kind == IncidentKind.coldSnap) {
      c.climate = Climate(
        c.world.seed,
        environment: EnvironmentPreset.tundra,
        fixedWeather: WeatherKind.snow,
      );
    }
    if (kind == IncidentKind.groveCat) add(c, Tool.plant, const Cell(4, 18));
    if (!c.startIncident(kind, fixture: true)) {
      throw StateError('No real target for $kind');
    }
    save('warning-${kind.name}', r);
  }
  for (final population in [4, 85, 250, 500]) {
    final c = scalingTown(population)..incidentMode = IncidentMode.peaceful;
    final r = SettlementRegion.fromColony(c);
    r.enableDiscoveries();
    r.setFreeBuild(false);
    save('society-scale-$population', r);
    if (population > 4) {
      run(r, 150);
      save('society-developed-$population', r);
    }
  }
  final largeFile = File('/tmp/roag-goal12/fixtures/region-scale-500.json');
  if (largeFile.existsSync()) {
    final large = SettlementRegion.decode(largeFile.readAsStringSync());
    large.setFreeBuild(true);
    large.found('site-12', name: 'Stress Cavern');
    settlement(large.towns['site-12']!.colony);
    large.connectTrade('site-00', 'site-12');
    large.setFreeBuild(false);
    large.enableDiscoveries();
    large.remember(
      'debug',
      'site-12',
      'Authored 761-person stress extension: original 755 identities retained; six real cavern homes, actual work and trade.',
    );
    save('society-region-761', large);
  }
  File('${out.path}/goal12-fixture-notes.json').writeAsStringSync(
    jsonEncode({
      'paid-first-discovery': 'Ordinary 200-coin seed 5; paid construction and real Village work; no grants, forced events, Free Build or chosen rewards.',
      'four-biome-trade': 'Explicit free-authored buildings and deterministic discovery fixtures; real generated terrain, residents, work, goods and paid freight. No private save.',
      'warnings': 'Explicit eligibility-respecting incident fixtures; six-second warnings, actors, closures, damage and recovery remain authoritative.',
      'scaling': 'Connected authored grid with real homes/residents; existing 755-person source plus six actual cavern residents for 761-person case.',
    }),
  );
}
