import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/build_art.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/vessel_presentation.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'ferry_fixture.dart';
import 'local_village_test.dart' show advanceRegion;
import 'round2_habitats_test.dart' show until;

void main() {
  test('all twelve selected source sprites are native loaded ferry or shore bindings', () {
    final ledger = jsonDecode(
      File('../../docs/world-builder/sprite-selections/round-02-plan.json')
          .readAsStringSync(),
    );
    final manifest =
        jsonDecode(File('assets/manifest.json').readAsStringSync())['frames']
            as Map;
    final selected = ledger['slices'][3]['sprites'] as List;
    expect(selected, hasLength(12));
    for (final s in selected) {
      final frames = manifest.entries
          .where((e) => e.value['id'] == s['id'])
          .toList();
      expect(frames, isNotEmpty, reason: s['id']);
      expect(
        frames.any((e) => BuildArt.ferrySprites.contains(e.key)),
        isTrue,
        reason: s['id'],
      );
      for (final f in frames) {
        expect(f.value['rect'], s['rect']);
        expect((f.value['rect'] as List).skip(2), [12, 12]);
      }
    }
    expect(
      {
        for (final mask in [1, 2, 3, 4, 8, 12]) BuildArt.coastFrame(mask),
      },
      containsAll([
        'coast-rdl',
        'coast-udl',
        'coast-dl',
        'coast-url',
        'coast-urd',
        'coast-ur',
      ]),
    );
    expect(BuildArt.coastFrame(0, wave: true), 'coast-wave');
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} remote landing apron is paid/free, remains disconnected before configuration, and survives Undo',
      () {
        final r = ferryTown(mode, connected: false, houses: false),
            c = r.active.colony;
        expect(
          c.session.money,
          1000000 - (mode == PlayMode.creative ? 0 : 24000),
        );
        expect(c.world.at(const Cell(10, 15)).path, isTrue);
        expect(c.world.activePaths.contains(const Cell(10, 15)), isFalse);
        final right = c.world.at(const Cell(10, 14)).placeId!,
            left = c.world.at(const Cell(5, 14)).placeId!;
        expect(c.session.undo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.world.at(const Cell(10, 15)).path, isFalse);
        expect(c.session.redo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.world.at(const Cell(10, 14)).placeId, right);
        expect(c.connectFerry(left, right), isTrue);
        expect(c.world.activePaths.contains(const Cell(10, 15)), isTrue);
        expect(c.world.pathRoute(const Cell(5, 15), const Cell(10, 15)), [
          const Cell(5, 15),
          const Cell(10, 15),
        ]);
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
      },
    );
    test(
      '${mode.label} real actors board, sail hidden and arrive before earning remote work or visits; exact in-flight continuation',
      () {
        final r = ferryTown(mode), c = r.active.colony, f = c.ferries.single;
        expect(c.workEarned, 0);
        until(r, () => f.passengers.isNotEmpty && f.progress > .2);
        final riders = f.passengers.map(c.actor).whereType<Resident>().toList();
        expect(riders, isNotEmpty);
        expect(riders.length, lessThanOrEqualTo(2));
        for (final p in riders) {
          expect(p.visible, isFalse);
          expect(p.moving, isTrue);
          expect(p.cell, f.fromRoad);
          expect(p.ferryRide, f.id);
        }
        final before = r.encode(), copy = SettlementRegion.decode(before);
        expect(copy.encode(), before);
        r.setSpeed(1);
        copy.setSpeed(1);
        for (var i = 0; i < 200; i++) {
          r.update(.05);
          copy.update(.05);
        }
        expect(copy.encode(), r.encode());
        r.setSpeed(0);
        until(
          r,
          () =>
              f.delivered > 0 &&
              c
                  .places(Place.garden)
                  .any(
                    (p) => (c.session.conditions[p.key]?.productive ?? 0) > 0,
                  ),
        );
        expect(
          c.people.values.any(
            (p) =>
                p.workId != null &&
                c.kind(p.workId) == Place.garden &&
                p.workedSeconds > 0,
          ),
          isTrue,
        );
        expect(c.people, hasLength(4));
        expect(c.records.map((p) => p.homeId).toSet(), hasLength(4));
        expect(c.ferries.single.delivered, greaterThan(0));
      },
    );
  }
  test('no actual dockkeeper means no boarding; paused departures retain queues without moving actors over water', () {
    final r = ferryTown(PlayMode.creative),
        c = r.active.colony,
        f = c.ferries.single;
    c.setFerryPaused(f.id, true);
    advanceRegion(r, 15);
    expect(f.passengers, isEmpty);
    expect(f.delivered, 0);
    expect(
      c.actors.every(
        (p) => !c.world.navigableWater(Cell(p.x.floor(), p.y.floor())),
      ),
      isTrue,
    );
    final before = r.encode();
    expect(SettlementRegion.decode(before).encode(), before);
    c.setFerryPaused(f.id, false);
    until(r, () => f.delivered > 0);
  });
  test('decks contain the actual manifest in separate native cells; read-only views do not change checkpoint state', () {
    final r = ferryTown(PlayMode.creative),
        c = r.active.colony,
        f = c.ferries.single;
    until(r, () => f.passengers.length == 2 && f.progress > .2);
    final before = r.encode(),
        target = InteriorTarget(InteriorKind.ferryDeck, f.id),
        plan = InteriorPlan.forTarget(target, c);
    expect(target.exists(c), isTrue);
    expect(target.attendees(c).map((p) => p.homeId), f.passengers);
    final cells = <Cell>{};
    for (final object in plan.objects) {
      expect(plan.contains(object.cell), isTrue);
      expect(plan.edge(object.cell), isFalse);
      expect(cells.add(object.cell), isTrue);
    }
    for (final (person, cell) in plan.actors(target, c)) {
      expect(cells.add(cell), isTrue);
      expect(person.ferryRide, f.id);
      expect(plan.contains(cell), isTrue);
    }
    expect(plan.actors(target, c), hasLength(2));
    expect(r.encode(), before);
    final pose = vesselPoses(c, r).singleWhere((v) => v.ferry);
    expect(pose.sprite, 'ferry-hull');
    expect(pose.bounds.width, 12);
    expect(pose.bounds.height, 12);
    expect(pose.position, f.position);
  });
  test('missing destination road holds riders aboard, survives reload and a safe return preserves position and awards no delivery', () {
    final r = ferryTown(PlayMode.creative),
        c = r.active.colony,
        f = c.ferries.single;
    until(r, () => f.passengers.isNotEmpty && f.progress > .2);
    final ids = f.passengers.toList();
    paint(c, Tool.remove, f.toRoad);
    advanceRegion(r, 8);
    expect(f.underway, isTrue);
    expect(f.passengers, ids);
    expect(f.progress, f.course.length - 1);
    expect(c.ferryStatus(f), contains('restore'));
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    final position = f.position, delivered = f.delivered;
    expect(c.returnFerry(f.id), isTrue);
    expect(f.position, position);
    expect(f.paused, isTrue);
    final checkpoint = r.encode(), copy = SettlementRegion.decode(checkpoint);
    expect(copy.encode(), checkpoint);
    advanceRegion(r, 5);
    advanceRegion(copy, 5);
    expect(copy.encode(), r.encode());
    expect(f.underway, isFalse);
    expect(f.passengers, isEmpty);
    expect(f.delivered, delivered);
    expect(ids.every((id) => c.actor(id)!.ferryRide == null), isTrue);
  });
  test('a bridge cannot be placed under a boat, and a newly blocked future channel holds travel until cleared', () {
    final r = ferryTown(PlayMode.creative, targetY: 18),
        c = r.active.colony,
        f = c.ferries.single;
    until(
      r,
      () => f.passengers.isNotEmpty && f.progress > .05 && f.progress < .8,
    );
    final path = f.sailingCourse, occupied = f.occupiedWater.first;
    expect(
      evaluateBridge(c.world, const Cell(5, 15), const Cell(10, 15)).valid,
      isFalse,
      reason: 'ferry occupies this crossing',
    );
    final next = path.last;
    paint(c, Tool.path, const Cell(5, 16), const Cell(5, 17));
    paint(c, Tool.bridge, const Cell(5, 17), const Cell(10, 17));
    advanceRegion(r, 5);
    expect(f.passengers, isNotEmpty);
    expect(f.progress, lessThan(f.course.length - 1));
    expect(c.ferryStatus(f), contains('blocked'));
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    paint(c, Tool.remove, const Cell(6, 17));
    advanceRegion(r, .1);
    expect(c.session.undo(), isFalse);
    expect(c.session.historyError, contains('ferry'));
    until(r, () => f.delivered > 0);
    expect(f.passengers, isEmpty);
    expect(occupied, isNot(next));
  });
  test('removed or relocated landings do not teleport riders; completed trips retain identities and can retire only while moored', () {
    final r = ferryTown(PlayMode.creative),
        c = r.active.colony,
        f = c.ferries.single;
    until(r, () => f.passengers.isNotEmpty && f.progress > .2);
    final ids = f.passengers.toList();
    expect(c.removeFerry(f.id), isFalse);
    paint(c, Tool.remove, f.landingB);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    until(r, () => !f.underway);
    expect(f.passengers, isEmpty);
    expect(f.delivered, ids.length);
    expect(ids.every((id) => c.actor(id)!.ferryRide == null), isTrue);
    expect(c.ferryStatus(f), contains('Restore'));
    expect(c.removeFerry(f.id), isTrue);
    expect(c.ferries, isEmpty);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });
  test('removing a destination workplace while its worker is aboard keeps an immediately valid checkpoint', () {
    final r = ferryTown(PlayMode.creative),
        c = r.active.colony,
        f = c.ferries.single;
    until(
      r,
      () =>
          f.passengers.any((id) => c.kind(c.actor(id)?.workId) == Place.garden),
    );
    final farm = c.places(Place.garden).single.value;
    paint(c, Tool.remove, farm);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    advanceRegion(r, 5);
    expect(c.people, hasLength(4));
  });
  test('wind/snow holds departures and exact resume; actual people still walk to their dock jobs', () {
    final r = ferryTown(PlayMode.creative),
        c = r.active.colony,
        f = c.ferries.single;
    c.climate = Climate(
      c.world.seed,
      calendar: const Calendar(initialSeason: Season.summer),
      fixedWeather: WeatherKind.wind,
    );
    advanceRegion(r, 15);
    expect(f.delivered, 0);
    expect(f.passengers, isEmpty);
    expect(c.ferryStatus(f), contains('Wind'));
    expect(c.workers(f.a), greaterThan(0));
    c.climate = Climate(
      c.world.seed,
      calendar: const Calendar(initialSeason: Season.summer),
      fixedWeather: WeatherKind.clear,
    );
    until(r, () => f.delivered > 0);
  });
  test(
    'far-bank homes do not spawn extra identities or arrive without boarding',
    () {
      final r = ferryTown(PlayMode.creative),
          c = r.active.colony,
          f = c.ferries.single;
      paint(c, Tool.cottage, const Cell(12, 16));
      final id = c.world.at(const Cell(12, 16)).cottageId!;
      c.setFerryPaused(f.id, true);
      advanceRegion(r, 12);
      expect(c.people[id]!.arrived, isFalse);
      expect(c.people[id]!.cell.x, lessThan(6));
      c.setFerryPaused(f.id, false);
      until(r, () => c.people[id]!.arrived);
      expect(c.people[id]!.cell.x, greaterThanOrEqualTo(10));
      expect(c.people, hasLength(5));
    },
  );
  test('a real visiting actor can ride without duplication; its in-flight checkpoint preserves visitor identity and continuations', () {
    final r = ferryTown(PlayMode.creative),
        c = r.active.colony,
        f = c.ferries.single;
    paint(c, Tool.market, const Cell(12, 16));
    final venue = c.world.at(const Cell(12, 16)).placeId!,
        v = Visit(
          'visit-1',
          VisitorRole.merchant,
          venue,
          c.clock,
          c.world.arrival,
        );
    c.visits[v.id] = v;
    c.nextVisitId = 2;
    c.plan(v.actor);
    until(r, () => v.actor.ferryRide != null);
    expect(f.passengers, contains(v.id));
    expect(v.actor.visible, isFalse);
    final before = r.encode(), copy = SettlementRegion.decode(before);
    expect(copy.encode(), before);
    advanceRegion(r, 8);
    advanceRegion(copy, 8);
    expect(copy.encode(), r.encode());
    expect(c.visits.keys.where((id) => id == v.id), hasLength(1));
  });
  test('ferry state validates course geometry, manifests, capacity, finite bounds and unique ownership; old saves omit all ferry fields', () {
    final r = ferryTown(PlayMode.creative),
        c = r.active.colony,
        f = c.ferries.single;
    until(r, () => f.passengers.isNotEmpty && f.progress > .2);
    final encoded = c.encode();
    for (final edit in <void Function(Map)>[
      (d) => d['colony']['ferries']['version'] = 2,
      (d) => d['colony']['ferries']['nextId'] = 1,
      (d) => d['colony']['ferries']['routes'][0]['progress'] = 999,
      (d) => d['colony']['ferries']['routes'][0]['side'] = 2,
      (d) => d['colony']['ferries']['routes'][0]['course'][1] = [0, 0],
      (d) =>
          d['colony']['ferries']['routes'][0]['passengers'] = ['missing-actor'],
      (d) =>
          d['colony']['ferries']['routes'][0]['passengers'] = ['a', 'b', 'c'],
      (d) => d['colony']['ferries']['routes'][0]['passengers'] = [],
      (d) => d['colony']['ferries']['routes'][0]['underway'] = false,
      (d) => d['colony'].remove('ferries'),
    ]) {
      final data = jsonDecode(encoded) as Map;
      edit(data);
      expect(() => Colony.decode(jsonEncode(data)), throwsFormatException);
    }
    final old = File('test/fixtures/goal09-town.json').readAsStringSync(),
        loaded = Colony.decode(old),
        data = jsonDecode(loaded.encode());
    expect((data['colony'] as Map).containsKey('ferries'), isFalse);
    expect(loaded.records.every((p) => p.ferryRide == null), isTrue);
  });
  test('queued visitors need an actual keeper; route configuration alone cannot launch a boat', () {
    final r = ferryTown(PlayMode.creative, houses: false),
        c = r.active.colony,
        f = c.ferries.single;
    paint(c, Tool.market, const Cell(12, 16));
    final v = Visit(
      'visit-1',
      VisitorRole.merchant,
      c.world.at(const Cell(12, 16)).placeId!,
      c.clock,
      c.world.arrival,
    );
    c.visits[v.id] = v;
    c.nextVisitId = 2;
    c.plan(v.actor);
    advanceRegion(r, 15);
    expect(c.ferryQueue(f), contains(v.actor));
    expect(c.workers(f.a) + c.workers(f.b), 0);
    expect(f.trips, 0);
    expect(f.passengers, isEmpty);
    expect(c.ferryStatus(f), contains('actual dockkeeper'));
    paint(c, Tool.cottage, const Cell(4, 14));
    until(r, () => f.delivered > 0);
  });
  test('house removal prunes a retired passenger without duplicating or losing its saved identity', () {
    final r = ferryTown(PlayMode.creative),
        c = r.active.colony,
        f = c.ferries.single;
    until(r, () => f.passengers.isNotEmpty && f.progress > .2);
    final id = f.passengers.first,
        person = c.people[id]!,
        body = person.bodyId,
        name = person.name;
    paint(c, Tool.remove, c.world.cottages[id]!);
    expect(f.passengers, isNot(contains(id)));
    expect(c.inactive[id]!.ferryRide, isNull);
    expect(c.inactive[id]!.bodyId, body);
    expect(c.inactive[id]!.name, name);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });
  test('passenger movement remains identical at 30 and 120 Hz', () {
    final a = ferryTown(PlayMode.creative),
        b = SettlementRegion.decode(a.encode());
    a.setSpeed(1);
    b.setSpeed(1);
    for (var i = 0; i < 900; i++) {
      a.update(1 / 30);
    }
    for (var i = 0; i < 3600; i++) {
      b.update(1 / 120);
    }
    expect(b.encode(), a.encode());
    expect(a.active.colony.ferries.single.delivered, greaterThan(0));
  });
}
