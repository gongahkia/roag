import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/navigation.dart';
import 'package:roag_settlement/peoples.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/world_generation.dart';

import 'colony_test.dart' show paint;
import 'goal12_discovery_test.dart' show choose, discoveryRegion, runRegion;

SettlementRegion biomeTown(EnvironmentPreset preset, {bool free = true}) {
  final r = SettlementRegion.fromColony(
    Colony(LandscapeSession(WorldGeneration.create('202', preset))),
    progression: free ? ProgressionMode.freeBuild : ProgressionMode.discovery,
  );
  final c = r.capital.colony;
  c.incidentMode = IncidentMode.peaceful;
  paint(c, Tool.cottage, const Cell(2, 14), const Cell(5, 14));
  paint(c, Tool.market, const Cell(6, 16));
  paint(c, Tool.workshop, const Cell(4, 16));
  if (preset == EnvironmentPreset.caverns) {
    paint(c, Tool.mushroomFarm, const Cell(2, 16));
    paint(c, Tool.path, const Cell(0, 15), const Cell(0, 12));
    paint(c, Tool.mineralWorks, const Cell(0, 11));
  } else {
    paint(c, Tool.garden, const Cell(2, 16));
  }
  return r;
}

void main() {
  test('new concerns, people and spatial incidents remain identical at 30 and 120 Hz', () {
    final a = biomeTown(EnvironmentPreset.caverns);
    a.setFreeBuild(false);
    a.progression = ProgressionMode.discovery;
    a.capital.colony.incidentMode = IncidentMode.standard;
    expect(
      a.capital.colony.startIncident(IncidentKind.caveBats, fixture: true),
      isTrue,
    );
    final b = SettlementRegion.decode(a.encode());
    a.setSpeed(1);
    b.setSpeed(1);
    for (var i = 0; i < 600; i++) {
      a.update(1 / 30);
    }
    for (var i = 0; i < 2400; i++) {
      b.update(1 / 120);
    }
    expect(a.encode(), b.encode());
  });
  test('community fairness follows actual job access and recovers when construction removes competition', () {
    SettlementRegion fixture(bool unequal) {
      final r = discoveryRegion(), c = r.capital.colony;
      paint(c, Tool.cottage, const Cell(2, 14), const Cell(5, 14));
      paint(c, Tool.garden, const Cell(2, 16));
      runRegion(r, 30);
      final workers = c.people.values.where((p) => p.workId != null).toList();
      final waiting = c.people.values.where((p) => p.workId == null).toList();
      expect(workers.length, 2);
      expect(waiting.length, 2);
      // Explicit community-composition fixture; housing/jobs stay concrete and unchanged.
      for (final (p, kind) in [
        (workers[0], PeopleKind.human),
        (workers[1], unequal ? PeopleKind.human : PeopleKind.imp),
        (waiting[0], PeopleKind.imp),
        (waiting[1], unequal ? PeopleKind.imp : PeopleKind.human),
      ]) {
        p.peopleKind = kind;
        p.bodyId = kind.body(p.homeId);
      }
      return r;
    }

    final unequal = fixture(true), shared = fixture(false);
    runRegion(unequal, 900);
    runRegion(shared, 900);
    final c = unequal.capital.colony, strained = c.society.relations;
    expect(strained, lessThan(shared.capital.colony.society.relations - 3));
    paint(c, Tool.garden, const Cell(4, 16));
    paint(c, Tool.hall, const Cell(3, 16));
    runRegion(unequal, 900);
    expect(c.society.employed, c.society.labour);
    expect(c.society.relations, greaterThan(strained));
    expect(
      SettlementRegion.decode(unequal.encode()).encode(),
      unequal.encode(),
    );
  });
  test('600 seeds of each exotic biome have reproducible viable, genuinely varied topology', () {
    for (final p in [
      EnvironmentPreset.tundra,
      EnvironmentPreset.deepForest,
      EnvironmentPreset.caverns,
    ]) {
      final layouts = <String>{};
      for (var seed = 0; seed < 600; seed++) {
        final a = WorldGeneration.create('$seed', p),
            b = WorldGeneration.create('$seed', p);
        expect(a.encode(), b.encode());
        expect(a.generation!.version, 5);
        layouts.add(a.lots.map((l) => l.terrain.index).join());
        expect(a.activePaths.length, 8);
        for (var y = 11; y <= 19; y++) {
          for (var x = 0; x <= 10; x++) {
            expect(a.at(Cell(x, y)).terrain, Terrain.ground);
          }
        }
        expect(evaluate(a, Tool.cottage, const Cell(2, 14)).valid, isTrue);
        expect(evaluate(a, Tool.workshop, const Cell(2, 16)).valid, isTrue);
        if (p == EnvironmentPreset.caverns) {
          final ground = a.cells
              .where((c) => a.at(c).terrain == Terrain.ground)
              .toSet();
          final seen = <Cell>{}, queue = [a.arrival];
          for (var i = 0; i < queue.length; i++) {
            final c = queue[i];
            if (!seen.add(c)) continue;
            queue.addAll(
              c.neighbours.where(
                (n) => ground.contains(n) && !seen.contains(n),
              ),
            );
          }
          expect(seen, ground, reason: 'Disconnected cavern seed $seed');
          expect(ground.length, inInclusiveRange(350, 800));
          expect(
            a.lots.where((l) => l.terrain == Terrain.rock).length,
            greaterThan(350),
          );
          expect(a.lots.any((l) => l.terrain == Terrain.forest), isFalse);
          expect(evaluate(a, Tool.garden, const Cell(2, 16)).valid, isFalse);
          final access = LandscapeSession(a)
            ..beginStroke(Tool.path, const Cell(0, 15));
          access.stroke!.paintTo(const Cell(0, 12));
          expect(access.finishStroke(), isTrue);
          expect(
            evaluate(access.world, Tool.mineralWorks, const Cell(0, 11)).valid,
            isTrue,
          );
        } else if (p == EnvironmentPreset.deepForest) {
          expect(
            a.lots.where((l) => l.terrain == Terrain.forest).length,
            greaterThan(600),
          );
        } else {
          expect(
            a.cells
                .where((c) => c.y < 8 && c.x > 10)
                .every(
                  (c) =>
                      [Terrain.marsh, Terrain.rock].contains(a.at(c).terrain),
                ),
            isTrue,
          );
          expect(
            Climate(a.seed, environment: p).weightsFor(Season.winter)[3],
            greaterThan(Climate(a.seed).weightsFor(Season.winter)[3]),
          );
        }
      }
      expect(layouts.length, 600, reason: p.label);
    }
  });
  test('cavern weather is sheltered while local fungal and mineral work produces regional goods', () {
    final r = biomeTown(EnvironmentPreset.caverns), c = r.capital.colony;
    for (var d = 0; d < 96; d++) {
      expect(c.climate.scheduled(d), WeatherKind.clear);
    }
    c.climate.legacyShower(0, 20);
    expect(c.raining, isFalse);
    runRegion(r, 120);
    expect(r.capital.produced[TradeGood.materials], greaterThan(0));
    expect(r.capital.produced[TradeGood.provisions], greaterThan(0));
    expect(
      c.people.values.any(
        (p) => p.workedSeconds > 0 && c.kind(p.workId) == Place.mineralWorks,
      ),
      isTrue,
    );
    expect(
      c.people.values.any(
        (p) => p.workedSeconds > 0 && c.kind(p.workId) == Place.mushroomFarm,
      ),
      isTrue,
    );
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });
  test('shaft anchors are actual blockable roads and founding and transit respect them', () {
    final r = discoveryRegion();
    choose(r, Discovery.caverns);
    r.setFreeBuild(true);
    expect(r.found('site-12'), isTrue);
    final edge = r.geography.connections.firstWhere(
      (e) => e.terrain == 'shaft',
    );
    expect(edge.toJson()['anchors'], [
      [1, 15],
      [1, 15],
    ]);
    expect(edge.seconds, 35);
    expect(r.connectionReason(edge), isNull);
    final c = r.capital.colony;
    paint(c, Tool.remove, const Cell(1, 15));
    expect(r.connectionReason(edge), contains('shaft'));
    expect(r.journey('site-00', 'site-12'), isNull);
    expect(c.session.undo(), isTrue);
    c.reconcile(c.session.world);
    expect(r.connectionReason(edge), isNull);
    expect(r.journey('site-00', 'site-12'), greaterThanOrEqualTo(35));
    final raw = jsonDecode(r.encode());
    (raw['geography']['connections'] as List).firstWhere(
      (e) => e['terrain'] == 'shaft',
    )['anchors'][0][0] = 39;
    expect(
      () => SettlementRegion.decode(jsonEncode(raw)),
      throwsFormatException,
    );
    final disguised = jsonDecode(r.encode());
    (disguised['geography']['connections'] as List).firstWhere(
      (e) => e['terrain'] == 'shaft',
    )['anchors'] = [
      '[1, 15]',
      '[1, 15]',
    ];
    expect(
      () => SettlementRegion.decode(jsonEncode(disguised)),
      throwsFormatException,
    );
  });
  test(
    'a cavern starting region has a genuine connected surface expedition site',
    () {
      final r = biomeTown(EnvironmentPreset.caverns);
      final edge = r.geography.connections.firstWhere(
        (e) => e.terrain == 'shaft' && e.contains('site-00'),
      );
      expect(
        r.geography.site(edge.other('site-00')).environment,
        isNot(EnvironmentPreset.caverns),
      );
      expect(r.discovered, contains(edge.other('site-00')));
      expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    },
  );
  test('new roads share navigation and real movement costs, including frozen travel segments', () {
    const wet = Lot(
      terrain: Terrain.marsh,
      path: true,
      road: RoadKind.causeway,
    );
    expect(terrainRoadCost(wet, true, weatherCost: 1.4, marshCost: 2), 1);
    const lit = Lot(path: true, road: RoadKind.lantern);
    expect(terrainRoadCost(lit, false), 1 / 1.35);
    final r = biomeTown(EnvironmentPreset.caverns), c = r.capital.colony;
    paint(c, Tool.lanternRoad, const Cell(1, 15), const Cell(7, 15));
    expect(
      c.navigation.distance(const Cell(1, 15), const Cell(7, 15)),
      closeTo(6 / 1.35, 1e-8),
    );
    final person = c.people.values.first;
    person.cell = const Cell(2, 15);
    person.x = 2.5;
    person.y = 15.5;
    expect(
      c.walkingSpeed(person, const Cell(3, 15)),
      greaterThan(Rules.walkSpeed),
    );
    final surface = discoveryRegion();
    surface.setFreeBuild(true);
    expect(
      surface.capital.colony.session
          .preview(Tool.lanternRoad, const Cell(3, 15))
          .valid,
      isFalse,
    );
  });
  test('new communities are gated, visually distinct and preserve all old individual records', () {
    final r = discoveryRegion(), c = r.capital.colony;
    paint(c, Tool.cottage, const Cell(2, 14), const Cell(5, 14));
    final identities = {
      for (final p in c.people.values)
        p.homeId: [p.name, p.bodyId, p.peopleKind, p.trait],
    };
    choose(r, Discovery.stonefolk);
    choose(r, Discovery.rootkin);
    for (final p in c.people.values) {
      expect([p.name, p.bodyId, p.peopleKind, p.trait], identities[p.homeId]);
    }
    paint(c, Tool.cottage, const Cell(2, 16), const Cell(7, 16));
    paint(c, Tool.path, const Cell(7, 15), const Cell(10, 15));
    paint(c, Tool.cottage, const Cell(6, 14), const Cell(10, 14));
    expect(
      c.people.values.map((p) => p.peopleKind).toSet(),
      containsAll([PeopleKind.stonefolk, PeopleKind.rootkin]),
    );
    expect(PeopleKind.stonefolk.body('x'), isNot(PeopleKind.rootkin.body('x')));
    expect(
      c.people.values.every((p) => p.peopleKind.compatible(p.bodyId)),
      isTrue,
    );
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });
  test('population and labour totals come only from actual housed residents and reachable work', () {
    final r = biomeTown(EnvironmentPreset.tundra), c = r.capital.colony;
    runRegion(r, 30);
    c.society.nextAt = 0;
    c.society.update(c);
    expect(c.society.population, c.people.length);
    expect(
      c.society.labour,
      c.people.values
          .where((p) => p.arrived && c.connected(p) && c.homeUsable(p))
          .length,
    );
    expect(
      c.society.productive,
      c.people.values
          .where(
            (p) =>
                p.activity == Activity.working &&
                p.workId != null &&
                c.placeAccess(p.workId) == p.cell &&
                p.safetyRole == null &&
                p.route.isEmpty,
          )
          .length,
    );
    expect(
      c.society.communities.values.fold<int>(0, (n, g) => n + g.population),
      c.people.length,
    );
    paint(c, Tool.remove, const Cell(1, 15));
    runRegion(r, 6);
    expect(c.society.labour, 0);
    expect(c.society.employed, 0);
    expect(c.society.productive, 0);
    expect(c.session.undo(), isTrue);
    c.reconcile(c.session.world);
    runRegion(r, 30);
    expect(c.society.employed, greaterThan(0));
  });
  test('shared construction improves lasting confidence and relations without replacing momentary happiness', () {
    final r = biomeTown(EnvironmentPreset.tundra, free: false),
        c = r.capital.colony;
    runRegion(r, 250);
    final confidence = c.society.satisfaction, relations = c.society.relations;
    expect(c.society.satisfaction, isNot(closeTo(c.happinessMean, .01)));
    paint(c, Tool.hall, const Cell(3, 16));
    runRegion(r, 900);
    expect(c.society.serviceAccess, greaterThan(.5));
    expect(c.society.satisfaction, greaterThan(confidence + 5));
    expect(c.society.relations, greaterThan(relations));
    expect(c.societyOutput, inInclusiveRange(.95, 1.05));
    final saved = r.encode();
    expect(SettlementRegion.decode(saved).encode(), saved);
  });
  test('damage and actual danger raise anxiety; repair and sustained stability support recovery', () {
    final r = biomeTown(EnvironmentPreset.tundra), c = r.capital.colony;
    runRegion(r, 150);
    final before = c.society.anxiety;
    c.incidentMode = IncidentMode.standard;
    c.climate = Climate(
      c.world.seed,
      environment: EnvironmentPreset.tundra,
      fixedWeather: WeatherKind.snow,
    );
    expect(c.startIncident(IncidentKind.coldSnap, fixture: true), isTrue);
    runRegion(r, 70);
    expect(c.society.anxiety, greaterThan(before + 5));
    final uneasy = c.society.anxiety;
    c.incidentMode = IncidentMode.peaceful;
    for (final cell
        in c.world.cells
            .where((cell) => c.world.at(cell).buildingId != null)
            .toList()) {
      if (c.session.preview(Tool.repair, cell).valid) {
        paint(c, Tool.repair, cell);
      }
    }
    paint(c, Tool.refuge, const Cell(3, 16));
    runRegion(r, 600);
    expect(c.society.anxiety, lessThan(uneasy));
    expect(c.incidentHistory.last.kind, 'coldSnap');
  });
}
