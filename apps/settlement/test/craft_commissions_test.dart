import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/craft_commissions.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/room_layout.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'local_village_test.dart' show advanceRegion;
import 'room_furnishings_test.dart' show furnishingTown;
import 'habitat_fixture.dart';

SettlementRegion craftTown(PlayMode mode) {
  final region = furnishingTown(mode), c = region.capital.colony;
  for (final (tool, cell) in const [
    (Tool.alchemist, Cell(11, 16)),
    (Tool.jeweller, Cell(14, 16)),
    (Tool.tailor, Cell(17, 16)),
  ]) {
    paint(c, tool, cell);
  }
  for (final g in [TradeGood.materials, TradeGood.wares]) {
    region.capital.stock[g] = 8;
    region.capital.produced[g] = 8;
  }
  return region;
}

void main() {
  test(
    'thirty native designs keep explicit workshop and full-cell display roles',
    () {
      expect(CraftArt.designs, hasLength(30));
      expect(CraftArt.sprites, hasLength(30));
      for (final d in CraftArt.designs) {
        final kind = RoomArt.byId['craft-${d.id}']!;
        expect(kind.workshop, d.workshop);
        expect(kind.pieces, [(d.sprite, const Cell(0, 0))]);
        expect(kind.finish, isNull);
      }
    },
  );
  test('seeded proposals do not advance state and pending requests cannot duplicate', () {
    final r = craftTown(PlayMode.survival), store = r.capital.rooms;
    final owner = r.capital.colony.world.cottages.keys.first;
    final before = r.encode(),
        ids = store
            .proposals(r.active.colony.world, owner)
            .map((p) => p.id)
            .toList();
    expect(ids, hasLength(3));
    for (var i = 0; i < 100; i++) {
      expect(
        store.proposals(r.active.colony.world, owner).map((p) => p.id),
        ids,
      );
    }
    expect(r.encode(), before);
    expect(
      {
        for (final home in r.active.colony.world.cottages.keys)
          store
              .proposals(r.active.colony.world, home)
              .map((p) => p.id)
              .join(','),
      }.length,
      greaterThan(1),
    );
    expect(store.requestCraft(r.active.colony.world, owner, ids.first), isTrue);
    final next = store.next;
    expect(
      store.requestCraft(r.active.colony.world, owner, ids.first),
      isFalse,
    );
    expect(store.next, next);
    expect(
      store.requestCraft(r.active.colony.world, owner, 'long-table'),
      isFalse,
    );
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });
  test('an unfunded specialist order allows ordinary work to produce its required Ware', () {
    final r = habitatTown(PlayMode.survival, populated: false),
        c = r.active.colony;
    paint(c, Tool.alchemist, const Cell(5, 16));
    paint(c, Tool.cottage, const Cell(2, 14), const Cell(5, 14));
    r.active.stock[TradeGood.materials] = 4;
    r.active.produced[TradeGood.materials] = 4;
    final store = r.active.rooms, owner = c.world.cottages.keys.first;
    store.commission(c.world, owner, 'craft-vessel-34');
    r.setSpeed(1);
    for (var i = 0; i < 10000 && !store.orders.single.complete; i++) {
      r.update(.05);
      if (r.pendingDiscovery case final offer?) {
        r.chooseDiscovery(offer.milestone, offer.choices.first.id);
      }
    }
    expect(store.orders.single.complete, isTrue);
    expect(r.active.produced[TradeGood.wares], 1);
    expect(r.active.stock[TradeGood.wares], 0);
    final batch = r.active.industry.batches.values.single;
    expect(batch.completed, 1);
    expect(r.active.stock[TradeGood.materials]! + batch.consumed + 1, 4);
    expect(batch.consumed - batch.completed, batch.reserved ? 1 : 0);
  });
  test('parallel workshop reservations remain separate and never pay twice on resume', () {
    final r = craftTown(PlayMode.survival),
        c = r.active.colony,
        s = r.active.rooms;
    final owner = c.world.cottages.keys.first;
    s.commission(c.world, owner, 'craft-vessel-34');
    s.commission(c.world, owner, 'craft-material-3');
    var paid = 0;
    s.work(5, () => paid++, workshop: Place.alchemist);
    s.work(3, () => paid++, workshop: Place.tailor);
    expect(paid, 2);
    expect(s.pendingFor(Place.alchemist)!.progress, 5);
    expect(s.pendingFor(Place.tailor)!.progress, 3);
    expect(s.pendingFor(Place.green), isNull);
    final copy = RoomFurnishings()..restore(s.toJson(), c.world, 2, 2);
    for (final store in [s, copy]) {
      store.work(7, () => fail('reserved twice'), workshop: Place.alchemist);
      expect(store.pendingFor(Place.alchemist), isNull);
      expect(store.pendingFor(Place.tailor)!.progress, 3);
      expect(store.commission(c.world, owner, 'craft-vessel-35'), isTrue);
      expect(store.pendingFor(Place.alchemist)!.kind, 'craft-vessel-35');
    }
    expect(jsonEncode(copy.toJson()), jsonEncode(s.toJson()));
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} matching workers conserve supplies and identities across reload',
      () {
        final r = craftTown(mode), t = r.active, c = t.colony, s = t.rooms;
        final owner = c.world.cottages.keys.first,
            counter = c.world.nextCottageId;
        final identities = {
          for (final p in c.people.values)
            p.homeId: '${p.bodyId}:${p.palette}:${p.peopleKind}',
        };
        for (final id in [
          'craft-material-0',
          'craft-vessel-34',
          'craft-pendant-2',
          'craft-material-3',
        ]) {
          expect(s.commission(c.world, owner, id), isTrue);
        }
        r.setSpeed(1);
        for (var tick = 0; tick < 12000 && s.pending != null; tick++) {
          r.update(.05);
          if (r.pendingDiscovery case final offer?) {
            r.chooseDiscovery(offer.milestone, offer.choices.first.id);
          }
        }
        expect(s.orders.every((o) => o.complete), isTrue);
        expect(
          r.history.where((h) => h['kind'] == 'craft-commission'),
          hasLength(4),
        );
        final inputs = t.industry.batches.entries
            .where(
              (e) => [
                Place.alchemist,
                Place.jeweller,
                Place.tailor,
              ].contains(e.value.kind),
            )
            .fold<int>(0, (n, e) => n + e.value.consumed);
        expect(
          t.stock[TradeGood.materials]! + inputs + 4,
          t.produced[TradeGood.materials],
        );
        expect(t.stock[TradeGood.wares]! + 4, t.produced[TradeGood.wares]);
        final saved = r.encode(), copy = SettlementRegion.decode(saved);
        expect(copy.encode(), saved);
        advanceRegion(r, 10);
        advanceRegion(copy, 10);
        expect(copy.encode(), r.encode());
        expect(c.world.nextCottageId, counter);
        expect({
          for (final p in c.people.values)
            p.homeId: '${p.bodyId}:${p.palette}:${p.peopleKind}',
        }, identities);
      },
    );
    test('${mode.label} broken access holds paid specialist work', () {
      final r = craftTown(mode), c = r.active.colony, s = r.active.rooms;
      final owner = c.world.cottages.keys.first;
      s.commission(c.world, owner, 'craft-vessel-34');
      r.setSpeed(1);
        for (var i = 0; i < 10000 && !s.orders.first.reserved; i++) {
          r.update(.05);
        }
      expect(s.orders.first.reserved, isTrue);
      expect(s.orders.first.complete, isFalse);
      paint(c, Tool.remove, const Cell(1, 15));
      final held = jsonEncode(s.toJson());
      advanceRegion(r, 10);
      expect(jsonEncode(s.toJson()), held);
      final saved = r.encode(), copy = SettlementRegion.decode(saved);
      expect(copy.encode(), saved);
    });
  }
}
