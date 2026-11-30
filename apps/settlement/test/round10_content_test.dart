import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/district_art.dart';
import 'package:roag_settlement/frontier_life_art.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/room_layout.dart';
import 'package:roag_settlement/world_creation.dart';

import 'room_furnishings_test.dart' show furnishingTown;

void main() {
  test(
    'all 60 approved native crops have distinct reachable runtime roles',
    () {
      final manifest = jsonDecode(
        File('assets/manifest.json').readAsStringSync(),
      );
      final covered = {
        for (final kind in FrontierKind.values)
          ...DistrictArt.survey(kind).values,
      };
      expect(covered, DistrictArt.sprites);
      expect(covered.length, 60);
      expect(DistrictArt.overview.length, 9);
      expect(RoomArt.sprites.intersection(covered).length, 51);
      for (final id in covered) {
        expect(manifest['frames'][id]['rect'].sublist(2), [12, 12]);
        expect(manifest['runtime_atlas']['frames'].containsKey(id), isTrue);
      }
      final designs = RoomArt.kinds.where(
        (k) => k.pieces.any((p) => covered.contains(p.$1)),
      );
      expect(designs.length, 43);
      expect(designs.map((k) => k.id).toSet().length, 43);
    },
  );
  test(
    'procedural timber districts are pure, complete and construction-safe',
    () {
      final r = furnishingTown(PlayMode.creative), w = r.active.colony.world;
      final f = FrontierFind(
        'timber',
        0,
        const Cell(20, 8),
        FrontierKind.village,
      );
      final before = r.encode(), a = FrontierLifeArt.world(w, [f]);
      expect(a, FrontierLifeArt.world(w, [f]));
      expect(r.encode(), before);
      expect(a.values.any(DistrictArt.sprites.contains), isTrue);
      for (final c in a.keys) {
        expect(w.contains(c), isTrue);
        expect(w.at(c).path, isFalse);
        expect(w.at(c).buildingId, isNull);
      }
      var blocked = w;
      for (final origin in DistrictArt.placements(w, [f]).first.$2) {
        blocked = blocked.replace(origin, const Lot(path: true));
      }
      final b = FrontierLifeArt.world(blocked, [f]);
      expect(b.values.any(DistrictArt.sprites.contains), isFalse);
      final edge = FrontierLifeArt.world(w, [
        FrontierFind('edge', 0, const Cell(0, 0), FrontierKind.village),
      ]);
      expect(edge.keys.every(w.contains), isTrue);
    },
  );
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} district work reserves supplies and resumes identically',
      () {
        final r = furnishingTown(mode),
            t = r.active,
            owner = t.colony.world.cottages.keys.first;
        expect(
          t.rooms.commission(t.colony.world, owner, 'district-web'),
          isTrue,
        );
        r.setSpeed(1);
        for (var i = 0; i < 10000 && !t.rooms.orders.single.complete; i++) {
          if (r.pendingDiscovery case final offer?) {
            r.chooseDiscovery(offer.milestone, offer.choices.first.id);
          }
          r.update(.05);
        }
        expect(t.rooms.orders.single.complete, isTrue);
        expect(t.rooms.orders.single.reserved, isTrue);
        expect(
          t.produced[TradeGood.materials]! - t.stock[TradeGood.materials]!,
          1,
        );
        expect(t.produced[TradeGood.wares]! - t.stock[TradeGood.wares]!, 1);
        expect(t.rooms.emptyRoom(t.colony.world, owner, true), isTrue);
        expect(
          t.rooms.place(
            t.colony.world,
            owner,
            t.rooms.orders.single.id,
            const Cell(1, 1),
          ),
          isTrue,
        );
        final copy = SettlementRegion.decode(r.encode());
        expect(copy.encode(), r.encode());
        for (var i = 0; i < 200; i++) {
          r.update(.05);
          copy.update(.05);
        }
        expect(copy.encode(), r.encode());
      },
    );
  }
}
