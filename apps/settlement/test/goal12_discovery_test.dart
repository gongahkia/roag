import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/settlement_game.dart';
import 'package:roag_settlement/world_generation.dart';

import 'colony_test.dart' show paint;
import 'goal08_test.dart' show town;

SettlementRegion discoveryRegion([String seed = '202']) =>
    SettlementRegion.fromColony(
      Colony(
        LandscapeSession(
          WorldGeneration.create(seed, EnvironmentPreset.plains),
        ),
      )..incidentMode = IncidentMode.peaceful,
      progression: ProgressionMode.discovery,
    );
void runRegion(SettlementRegion r, double seconds) {
  r.setSpeed(1);
  for (var i = 0; i < (seconds * 20).round(); i++) {
    r.update(.05);
  }
}

// Explicit draft fixtures still exercise the authoritative once-only transaction.
void choose(SettlementRegion r, Discovery d) {
  final milestone = r.discoveryMilestones.contains('first')
      ? 'season-${r.discoveryMilestones.length}'
      : 'first';
  r.discoveryMilestones.add(milestone);
  r.pendingDiscovery = DiscoveryOffer(milestone, r.clock, [d]);
  expect(r.chooseDiscovery(milestone, d.id), isTrue);
}

void main() {
  test('exhaustion gracefully offers two, then one, then no choices without blocking core construction', () {
    final r = discoveryRegion()..enableFrontiers();
    choose(r, Discovery.caverns);
    for (final d in Discovery.values.where(
      (d) =>
          ![Discovery.caverns, Discovery.commons, Discovery.craft].contains(d),
    )) {
      choose(r, d);
    }
    runRegion(r, 1801);
    expect(r.pendingDiscovery!.choices.toSet(), {
      Discovery.commons,
      Discovery.craft,
    });
    r.chooseDiscovery(r.pendingDiscovery!.milestone, Discovery.commons.id);
    runRegion(r, 1801);
    expect(r.pendingDiscovery!.choices, [Discovery.craft]);
    r.chooseDiscovery(r.pendingDiscovery!.milestone, Discovery.craft.id);
    final rng = r.discoveryRng;
    runRegion(r, 1801);
    expect(r.pendingDiscovery, isNull);
    expect(r.discoveryRng, rng);
    expect(Tool.values.take(Tool.commons.index).every(r.toolAvailable), isTrue);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });
  test('creative access never creates redundant future biome offers or invalidates a saved pending offer', () {
    // keep a biome and Commons in the fixture after expanding the offer pool.
    final r = discoveryRegion('26');
    runRegion(r, 451);
    expect(r.pendingDiscovery!.choices, contains(Discovery.tundra));
    r.setFreeBuild(true);
    r.setFreeBuild(false);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    expect(
      r.chooseDiscovery(r.pendingDiscovery!.milestone, Discovery.commons.id),
      isTrue,
    );
    expect(r.eligibleDiscovery(Discovery.tundra), isFalse);
    expect(r.eligibleDiscovery(Discovery.deepForest), isFalse);
    expect(r.eligibleDiscovery(Discovery.caverns), isFalse);
  });
  test(
    'first natural offer is seeded, distinct, persisted and inspection-neutral',
    () {
      final a = discoveryRegion(), b = discoveryRegion();
      runRegion(a, 449);
      runRegion(b, 449);
      expect(a.pendingDiscovery, isNull);
      runRegion(a, 2);
      runRegion(b, 2);
      final offer = a.pendingDiscovery!;
      expect(offer.choices.length, 3);
      expect(offer.choices.toSet().length, 3);
      expect(offer.choices.every(a.eligibleDiscovery), isTrue);
      expect(
        jsonEncode(offer.toJson()),
        jsonEncode(b.pendingDiscovery!.toJson()),
      );
      final before = a.encode(), rng = a.discoveryRng;
      for (var i = 0; i < 20; i++) {
        a.pendingDiscovery!.toJson();
        a.eligibleDiscovery(Discovery.commons);
      }
      expect(a.encode(), before);
      expect(a.discoveryRng, rng);
      final loaded = SettlementRegion.decode(before);
      expect(loaded.encode(), before);
      final money = a.treasury;
      expect(
        a.chooseDiscovery(offer.milestone, offer.choices.first.id),
        isTrue,
      );
      expect(a.treasury, money);
      final after = a.encode();
      expect(
        a.chooseDiscovery(offer.milestone, offer.choices.last.id),
        isFalse,
      );
      expect(a.encode(), after);
    },
  );
  test('Village development grants an attainable early offer without waiting three days', () {
    final r = discoveryRegion(), c = r.capital.colony;
    paint(c, Tool.cottage, const Cell(2, 14), const Cell(5, 14));
    paint(c, Tool.garden, const Cell(2, 16));
    paint(c, Tool.workshop, const Cell(4, 16));
    paint(c, Tool.market, const Cell(6, 16));
    runRegion(r, 120);
    expect(
      r.capital.stage.index,
      greaterThanOrEqualTo(DevelopmentStage.village.index),
    );
    expect(r.pendingDiscovery, isNotNull);
    expect(r.pendingDiscovery!.at, lessThan(3 * Rules.day));
  });
  test('deferral is bounded at accelerated speeds and the next offer waits two seasons', () {
    final r = discoveryRegion();
    runRegion(r, 451);
    final pending = jsonEncode(r.pendingDiscovery!.toJson());
    r.setSpeed(20);
    for (var i = 0; i < 3000; i++) {
      r.update(.05);
    }
    expect(jsonEncode(r.pendingDiscovery!.toJson()), pending);
    expect(r.discoveryMilestones.length, 1);
    final offer = r.pendingDiscovery!;
    r.chooseDiscovery(offer.milestone, offer.choices.first.id);
    expect(r.nextDiscoveryAt, closeTo(r.clock + 12 * Rules.day, 1e-6));
    runRegion(r, 1799);
    expect(r.pendingDiscovery, isNull);
    runRegion(r, 2);
    expect(r.pendingDiscovery, isNotNull);
    expect(r.pendingDiscovery!.choices, isNot(contains(offer.choices.first)));
  });
  test('unlock is authoritative for brush and direct commits and remains forward through Undo', () {
    final r = discoveryRegion(), c = r.capital.colony;
    final pos = const Cell(3, 14);
    expect(c.session.preview(Tool.commons, pos).valid, isFalse);
    expect(c.session.commit(evaluate(c.world, Tool.commons, pos)), isFalse);
    c.session.beginStroke(Tool.commons, pos);
    expect(c.session.finishStroke(), isFalse);
    choose(r, Discovery.commons);
    paint(c, Tool.commons, pos);
    final id = c.world.at(pos).placeId!;
    expect(c.socialCapacity(id), 12);
    runRegion(r, 2);
    final time = r.clock, discoveries = r.discoveries.toSet();
    expect(c.session.undo(), isTrue);
    c.reconcile(c.session.world);
    expect(r.clock, time);
    expect(r.discoveries, discoveries);
    expect(c.session.redo(), isTrue);
    c.reconcile(c.session.world);
    expect(c.world.at(pos).placeId, id);
    expect(SettlementRegion.decode(r.encode()).discoveries, discoveries);
  });
  test(
    'new expansions preserve the ten established sites and their geography',
    () {
      final r = discoveryRegion(), original = r.geography.toJson();
      final world = r.capital.colony.world.encode();
      for (final d in [
        Discovery.tundra,
        Discovery.deepForest,
        Discovery.caverns,
      ]) {
        choose(r, d);
      }
      expect(r.geography.sites.length, 13);
      expect(r.geography.toJson()['sites'], [
        ...original['sites'] as List,
        ...r.geography.sites.skip(10).map((s) => s.toJson()),
      ]);
      expect(
        r.geography.connections.take(16).map((e) => e.toJson()),
        original['connections'],
      );
      expect(r.capital.colony.world.encode(), world);
      for (final id in ['site-10', 'site-11', 'site-12']) {
        expect(r.discovered, contains(id));
        expect(r.geography.path('site-00', id, known: r.discovered), isNotNull);
      }
      final encoded = r.encode();
      expect(SettlementRegion.decode(encoded).encode(), encoded);
    },
  );
  test('legacy regions preserve catalogue, identities, trade and opt in without a backlog', () {
    final old = File(
      '../../docs/world-builder/evidence/goal-11/normal-developed-region.json',
    ).readAsStringSync();
    final r = SettlementRegion.decode(old);
    expect(r.progression, ProgressionMode.legacy);
    final before = {
      for (final t in r.towns.values) t.siteId: t.colony.encode(),
    };
    for (final t in r.towns.values) {
      for (final tool in Tool.values.take(Tool.commons.index)) {
        expect(r.toolAvailable(tool), isTrue);
      }
      expect(t.colony.encode(), before[t.siteId]);
    }
    r.enableDiscoveries();
    runRegion(r, 2);
    expect(r.pendingDiscovery, isNull);
    expect(r.discoveryMilestones, contains('second-town'));
    runRegion(r, 450);
    expect(r.pendingDiscovery!.milestone, 'first');
  });
  test('Free Build exposes additions without consuming discovery RNG', () {
    final r = SettlementRegion.fromColony(
      Colony(
        LandscapeSession(
          WorldGeneration.create('202', EnvironmentPreset.plains),
        ),
      ),
      progression: ProgressionMode.freeBuild,
    );
    final rng = r.discoveryRng;
    expect(Tool.values.every(r.toolAvailable), isTrue);
    expect(r.discovered, containsAll(['site-10', 'site-11', 'site-12']));
    runRegion(r, 451);
    expect(r.pendingDiscovery, isNull);
    expect(r.discoveryRng, rng);
    expect(
      SettlementRegion.decode(r.encode()).progression,
      ProgressionMode.freeBuild,
    );
  });
  test(
    'actual work receives one bounded modifier and grants never receive it',
    () {
      final c = town();
      final r = SettlementRegion.fromColony(c);
      runRegion(r, 15);
      final baseline = SettlementRegion.decode(r.encode());
      choose(r, Discovery.harvest);
      final b = c.workEarned, other = baseline.capital.colony;
      final oldFarm = c.people.values
          .where((p) => c.kind(p.workId) == Place.garden)
          .fold<int>(0, (n, p) => n + p.earned);
      final oldBaseline = other.people.values
          .where((p) => other.kind(p.workId) == Place.garden)
          .fold<int>(0, (n, p) => n + p.earned);
      runRegion(r, 1);
      runRegion(baseline, 1);
      final farmIncome =
          c.people.values
              .where((p) => c.kind(p.workId) == Place.garden)
              .fold<int>(0, (n, p) => n + p.earned) -
          oldFarm;
      final baseIncome =
          other.people.values
              .where((p) => other.kind(p.workId) == Place.garden)
              .fold<int>(0, (n, p) => n + p.earned) -
          oldBaseline;
      expect(baseIncome, greaterThan(0));
      expect(farmIncome, closeTo(baseIncome * 1.15, 2));
      expect(c.workEarned, greaterThan(b));
      expect(c.grantEarned, other.grantEarned);
      expect(c.productionBonus!(Place.garden), 1.15);
      expect(c.productionBonus!(Place.workshop), 1);
      final game = SettlementGame(c, (_) {})
        ..inspectedCell = c.places(Place.garden).first.value;
      expect(game.inspection, contains('0.230 coin/second per actual worker'));
    },
  );
  test(
    'corrupt offers, duplicate selections and unknown unlocks are rejected',
    () {
      final r = discoveryRegion();
      runRegion(r, 451);
      final original = r.encode();
      for (final corrupt in <void Function(Map)>[
        (d) => d['discoveries']['rng'] = 0,
        (d) => d['discoveries']['pending']['choices'] = List.filled(
          3,
          d['discoveries']['pending']['choices'][0],
        ),
        (d) => d['discoveries']['selected'] = ['unknown'],
        (d) => d['discoveries']['mode'] = 'account-wide',
      ]) {
        final raw = jsonDecode(original) as Map;
        corrupt(raw);
        expect(
          () => SettlementRegion.decode(jsonEncode(raw)),
          throwsFormatException,
        );
      }
      expect(r.encode(), original);
    },
  );
}
