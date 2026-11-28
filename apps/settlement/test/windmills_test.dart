import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/build_art.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'local_village_test.dart' show advanceRegion;
import 'round2_habitats_test.dart' show until;

void main() {
  test('two native windmill sources are loaded for one workplace type', () {
    final frames = jsonDecode(
      File('assets/manifest.json').readAsStringSync(),
    )['frames'];
    for (final (name, col) in [('windmill-a', 31), ('windmill-b', 32)]) {
      expect(
        frames[name]['id'],
        'urizen-onebit-r01-c${col.toString().padLeft(3, '0')}',
      );
      expect(frames[name]['rect'], [1 + col * 13, 14, 12, 12]);
      expect(BuildArt.workSprites, contains(name));
    }
    expect(Place.windmill.workCapacity, 1);
    expect(Place.windmill.income, 250);
    expect(Place.windmill.producesProvisions, isTrue);
    expect(Place.windmill.visitorCapacity, 0);
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} mills require real work and retain style, accounts and history',
      () {
        final r = habitatTown(mode, populated: false),
            c = r.capital.colony,
            money = c.session.money;
        paint(c, Tool.windmill, const Cell(2, 16));
        paint(c, Tool.windmill, const Cell(5, 16));
        expect(
          c.session.money,
          money - (mode == PlayMode.survival ? 30000 : 0),
        );
        final id = c.world.at(const Cell(2, 16)).placeId!,
            frame = BuildArt.windmillFrame(c.world, const Cell(2, 16));
        expect(
          {frame, BuildArt.windmillFrame(c.world, const Cell(5, 16))},
          {'windmill-a', 'windmill-b'},
        );
        expect(c.staffed(id), isFalse);
        advanceRegion(r, 5);
        expect(c.workEarned, 0);
        expect(r.capital.produced[TradeGood.provisions], 0);
        paint(c, Tool.cottage, const Cell(2, 14), const Cell(7, 14));
        final identities = {
          for (final p in c.people.values)
            p.homeId: (p.name, p.bodyId, p.palette),
        };
        until(
          r,
          () =>
              c.workers(id) > 0 &&
              r.capital.produced[TradeGood.provisions]! > 0,
        );
        expect(c.session.conditions[id]!.productive, greaterThan(0));
        expect(c.workEarned, greaterThan(0));
        expect(c.staffed(id), isTrue);
        final target = InteriorTarget.at(c, const Cell(2, 16))!;
        expect(target.attendees(c), isNotEmpty);
        final copy = SettlementRegion.decode(r.encode());
        r.setSpeed(1);
        copy.setSpeed(1);
        for (var i = 0; i < 200; i++) {
          r.update(.05);
          copy.update(.05);
        }
        expect(copy.encode(), r.encode());
        r.setSpeed(0);
        final clock = c.clock,
            treasury = c.session.money,
            earned = c.workEarned,
            stock = r.capital.produced[TradeGood.provisions],
            productive = c.session.conditions[id]!.productive;
        expect(
          c.session.relocate(
            evaluateMove(c.world, const Cell(2, 16), const Cell(8, 16)),
          ),
          isTrue,
        );
        c.reconcile(c.session.world);
        expect(BuildArt.windmillFrame(c.world, const Cell(8, 16)), frame);
        expect(target.location(c), const Cell(8, 16));
        expect(c.session.undo(), isTrue);
        c.reconcile(c.session.world);
        expect(BuildArt.windmillFrame(c.world, const Cell(2, 16)), frame);
        expect(c.session.redo(), isTrue);
        c.reconcile(c.session.world);
        expect(BuildArt.windmillFrame(c.world, const Cell(8, 16)), frame);
        expect(c.clock, clock);
        expect(c.session.money, treasury);
        expect(c.workEarned, earned);
        expect(r.capital.produced[TradeGood.provisions], stock);
        expect(c.session.conditions[id]!.productive, productive);
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
        for (final p in c.people.values) {
          expect((p.name, p.bodyId, p.palette), identities[p.homeId]);
        }
        paint(c, Tool.remove, const Cell(1, 15));
        advanceRegion(r, 10);
        expect(c.workEarned, earned);
        expect(r.capital.produced[TradeGood.provisions], stock);
        expect(c.workers(id), 0);
        expect(target.attendees(c), isEmpty);
      },
    );
  }
}
