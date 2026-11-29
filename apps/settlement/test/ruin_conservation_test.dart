import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/ruin_art.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/world_creation.dart';

import 'civic_fixture.dart';
import 'colony_test.dart' show paint;
import 'frontier_test.dart' show roadToFind;
import 'local_village_test.dart' show advanceRegion;
import 'round2_habitats_test.dart' show until;

SettlementRegion conservationTown(PlayMode mode) {
  final r = civicTown(mode), c = r.active.colony;
  r.active.stage = DevelopmentStage.village;
  expect(r.unlockParcel(EnvironmentPreset.plains), isTrue);
  final f = r.frontier.singleWhere((f) => f.kind == FrontierKind.ruins);
  roadToFind(r, f, prepareTerrain: true);
  paint(c, Tool.remove, f.cell);
  expect(r.exploreFrontier(f), isTrue);
  until(r, () => c.hasArchiveResearch);
  for (final g in [TradeGood.materials, TradeGood.wares]) {
    r.active.stock[g] = r.active.stock[g]! + 4;
    r.active.produced[g] = r.active.produced[g]! + 4;
  }
  return r;
}

void main() {
  test('thirty native ruin fragments form six deterministic nonoverlapping surveys', () {
    final frames = jsonDecode(
      File('assets/manifest.json').readAsStringSync(),
    )['frames'];
    expect(RuinArt.sprites.toSet(), hasLength(30));
    final covered = <String>{};
    for (var i = 0; i < 200; i++) {
      final pieces = RuinArt.pieces(i, 'site-00/1/ruins');
      expect(pieces, hasLength(5));
      expect(pieces, RuinArt.pieces(i, 'site-00/1/ruins'));
      covered.addAll(pieces.values);
    }
    expect(covered, RuinArt.sprites.toSet());
    for (final sprite in covered) {
      expect(frames[sprite]['rect'].skip(2), [12, 12]);
    }
  });
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} supplied conservation does real work, records construction, and resumes exactly',
      () {
        final r = conservationTown(mode),
            c = r.active.colony,
            f = r.frontier.singleWhere((f) => f.kind == FrontierKind.ruins);
        final before = r.encode(),
            money = c.session.money,
            identities = {
              for (final p in c.people.values)
                p.homeId: [p.name, p.bodyId, p.palette],
            };
        RuinArt.pieces(c.world.seed, f.id);
        expect(r.encode(), before);
        expect(r.conserveRuin(f), isTrue);
        expect(r.conserveRuin(f), isFalse);
        expect(r.restoreRuin(f), isFalse);
        final o = r.active.conservation.orders[f.id]!;
        expect(o.reserved, isFalse);
        until(r, () => o.progress > 0);
        expect(o.reserved, isTrue);
        r.setSpeed(1);
        final copy = SettlementRegion.decode(r.encode());
        for (var i = 0; i < 400; i++) {
          r.update(.05);
          copy.update(.05);
        }
        expect(copy.encode(), r.encode());
        until(r, () => o.complete);
        expect(o.progress, 24);
        expect(c.world.at(f.cell).place, Place.ruinCourt);
        expect(o.paid, mode == PlayMode.creative ? 0 : Rules.cost('ruinCourt'));
        expect(c.session.money, greaterThanOrEqualTo(money - o.paid));
        expect(
          r.history.where((h) => h['kind'] == 'ruin-conserved'),
          hasLength(1),
        );
        expect({
          for (final p in c.people.values.where(
            (p) => identities.containsKey(p.homeId),
          ))
            p.homeId: [p.name, p.bodyId, p.palette],
        }, identities);
        r.setSpeed(0);
        expect(c.session.undo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.world.at(f.cell).place, isNull);
        expect(r.conserveRuin(f), isFalse);
        expect(c.session.redo(), isTrue);
        c.reconcile(c.session.world);
        expect(c.world.at(f.cell).place, Place.ruinCourt);
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
        final raw = jsonDecode(r.encode());
        raw['towns'][0]['conservation']['orders'][0]['paid'] = 999999;
        expect(
          () => SettlementRegion.decode(jsonEncode(raw)),
          throwsFormatException,
        );
      },
    );
    test(
      '${mode.label} research, road and occupied site hold paid conservation without consuming twice',
      () {
        final r = conservationTown(mode),
            c = r.active.colony,
            f = r.frontier.singleWhere((f) => f.kind == FrontierKind.ruins);
        expect(r.conserveRuin(f), isTrue);
        final o = r.active.conservation.orders[f.id]!;
        until(r, () => o.progress > 0);
        paint(c, Tool.ancientColumn, f.cell);
        final progress = o.progress;
        advanceRegion(r, 20);
        expect(o.progress, progress);
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
        paint(c, Tool.remove, f.cell);
        paint(c, Tool.remove, const Cell(1, 15));
        advanceRegion(r, 20);
        expect(o.progress, progress);
        expect(r.active.conservation.budget(r, r.active), 0);
        paint(c, Tool.path, const Cell(1, 15));
        until(r, () => o.complete);
        expect(r.active.conservation.orders, hasLength(1));
      },
    );
  }
}
