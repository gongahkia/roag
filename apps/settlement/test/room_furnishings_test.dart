import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/room_layout.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'local_village_test.dart' show advanceRegion;

SettlementRegion furnishingTown(PlayMode mode) {
  final r = habitatTown(mode, populated: false), c = r.capital.colony;
  var w = c.world;
  for (var x = 1; x < 6; x++) {
    w = w.replace(
      Cell(x, 17),
      const Lot(terrain: Terrain.forest, scenery: Scenery.oak),
    );
  }
  c.session.world = w;
  c.reconcile(w);
  paint(c, Tool.lumberCamp, const Cell(2, 16));
  paint(c, Tool.carpenter, const Cell(5, 16));
  paint(c, Tool.weaver, const Cell(8, 16));
  paint(c, Tool.cottage, const Cell(2, 14), const Cell(10, 14));
  return r;
}

void main() {
  test(
    'all forty native crops have usable finishes or explicit table footprints',
    () {
      expect(RoomArt.sprites, hasLength(40));
      final r = furnishingTown(PlayMode.creative),
          c = r.capital.colony,
          s = r.capital.rooms,
          owner = c.world.cottages.keys.first;
      final counter = c.world.nextCottageId;
      for (final k in RoomArt.kinds) {
        expect(s.commission(c.world, owner, k.id), isTrue);
        var consumed = 0;
        s.work(12, () => consumed++);
        expect(consumed, 1);
        final id = s.orders.last.id;
        expect(s.emptyRoom(c.world, owner, true), isTrue);
        expect(s.place(c.world, owner, id, const Cell(2, 1)), isTrue);
        final plan = InteriorPlan.forTarget(
          InteriorTarget(InteriorKind.house, owner),
          c,
        );
        if (k.finish == null) {
          expect(
            plan.objects.map((o) => o.sprite),
            containsAll(k.pieces.map((p) => p.$1)),
          );
          expect(s.place(c.world, owner, id, const Cell(4, 5)), isFalse);
          expect(s.remove(c.world, owner, id), isTrue);
        } else {
          expect(plan.finish(k.finish!), k.pieces.single.$1);
        }
      }
      expect(c.world.nextCottageId, counter);
      expect(s.orders.map((o) => o.id).toSet().length, RoomArt.kinds.length);
    },
  );
  test('part-paid commissions resume without reserving twice and reject cross-room ownership', () {
    final r = furnishingTown(PlayMode.survival),
        t = r.capital,
        c = t.colony,
        s = t.rooms,
        owner = c.world.cottages.keys.first;
    s.commission(c.world, owner, 'broad-table');
    r.setSpeed(1);
    for (var i = 0; i < 8000 && (s.pending?.progress ?? 0) == 0; i++) {
      r.update(.05);
    }
    expect(s.pending!.progress, greaterThan(0));
    expect(s.pending!.progress, lessThan(12));
    paint(c, Tool.remove, const Cell(1, 15));
    final saved = r.encode(), copy = SettlementRegion.decode(saved);
    expect(copy.encode(), saved);
    advanceRegion(r, 10);
    expect(s.orders.first.complete, isFalse);
    expect(c.session.undo(), isTrue);
    c.reconcile(c.session.world);
    r.setSpeed(1);
    for (var i = 0; i < 8000 && s.pending != null; i++) {
      r.update(.05);
    }
    expect(s.pending, isNull);
    expect(t.produced[TradeGood.materials]! - t.stock[TradeGood.materials]!, 1);
    expect(s.emptyRoom(c.world, owner, true), isTrue);
    expect(
      s.place(
        c.world,
        c.world.cottages.keys.last,
        s.orders.first.id,
        const Cell(1, 1),
      ),
      isFalse,
    );
    expect(
      s.place(c.world, owner, s.orders.first.id, const Cell(1, 1)),
      isTrue,
    );
    expect(
      s.place(c.world, owner, s.orders.first.id, const Cell(8, 2)),
      isFalse,
    );
    final malformed = jsonDecode(r.encode());
    malformed['towns'][0]['rooms']['orders'][0]['reserved'] = false;
    expect(
      () => SettlementRegion.decode(jsonEncode(malformed)),
      throwsFormatException,
    );
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} supplied Carpenter commissions preserve work, identities, layouts and histories',
      () {
        final r = furnishingTown(mode),
            t = r.capital,
            c = t.colony,
            s = t.rooms,
            owner = c.world.cottages.keys.first,
            counter = c.world.nextCottageId;
        final bodies = {
          for (final p in c.people.values)
            p.homeId: '${p.peopleKind}:${p.bodyId}:${p.palette}',
        };
        expect(s.commission(c.world, owner, 'long-table'), isTrue);
        expect(s.commission(c.world, owner, 'parquet'), isTrue);
        expect(s.budget(false), 0);
        r.setSpeed(1);
        for (var i = 0; i < 8000 && s.pending != null; i++) {
          r.update(.05);
        }
        expect(s.pending, isNull);
        expect(s.orders.every((o) => o.reserved && o.complete), isTrue);
        expect(
          t.produced[TradeGood.materials]! - t.stock[TradeGood.materials]!,
          2,
        );
        expect(t.produced[TradeGood.wares]! - t.stock[TradeGood.wares]!, 2);
        expect(s.emptyRoom(c.world, owner, true), isTrue);
        expect(
          s.place(c.world, owner, s.orders.first.id, const Cell(2, 2)),
          isTrue,
        );
        expect(
          s.place(c.world, owner, s.orders.last.id, const Cell(1, 1)),
          isTrue,
        );
        final edited = r.encode();
        expect(s.remove(c.world, owner, s.orders.first.id), isTrue);
        expect(s.undo(), isTrue);
        expect(
          jsonEncode(s.layouts[owner]!.toJson()),
          jsonEncode(
            SettlementRegion.decode(edited).capital.rooms.layouts[owner]!
                .toJson(),
          ),
        );
        expect(s.redo(), isTrue);
        expect(s.undo(), isTrue);
        final save = r.encode(), copy = SettlementRegion.decode(save);
        expect(copy.encode(), save);
        advanceRegion(r, 20);
        advanceRegion(copy, 20);
        expect(copy.encode(), r.encode());
        expect(c.world.nextCottageId, counter);
        expect({
          for (final p in c.people.values)
            p.homeId: '${p.peopleKind}:${p.bodyId}:${p.palette}',
        }, bodies);
        final broken = jsonDecode(save);
        broken['towns'][0]['rooms']['layouts'][owner]['items'][s
            .orders
            .first
            .id] = [
          5,
          5,
        ];
        expect(
          () => SettlementRegion.decode(jsonEncode(broken)),
          throwsFormatException,
        );
        expect(s.commission(c.world, owner, 'showcase'), isTrue);
        paint(c, Tool.remove, const Cell(1, 15));
        final before = jsonEncode(s.toJson());
        advanceRegion(r, 10);
        expect(jsonEncode(s.toJson()), before);
      },
    );
  }
}
