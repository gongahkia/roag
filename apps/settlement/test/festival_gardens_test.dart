import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/build_art.dart';
import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'local_village_test.dart' show advanceRegion;

void main() {
  test('all 22 festival sources occupy native separate cells', () {
    final ledger = jsonDecode(
      File('../../docs/world-builder/sprite-selections/round-04-plan.json')
          .readAsStringSync(),
    );
    final frames = jsonDecode(
      File('assets/manifest.json').readAsStringSync(),
    )['frames'];
    final rows = (ledger['sprites'] as List)
        .where((r) => r['tranche'] == 'Gardens and small festivals')
        .toList();
    expect(rows, hasLength(22));
    final all = InteriorPlan.buildingObjects[Place.festivalGarden]!,
        cells = <Cell>{};
    for (final r in rows) {
      expect(frames[r['binding']]['id'], r['id']);
      expect(frames[r['binding']]['rect'], r['rect']);
      expect(r['rect'].skip(2), [12, 12]);
      expect(InteriorPlan.sprites, contains(r['binding']));
      expect(all.where((o) => o.sprite == r['binding']), hasLength(1));
    }
    final plan = InteriorPlan(
      InteriorKind.building,
      place: Place.festivalGarden,
    );
    for (final o in all) {
      expect(cells.add(o.cell), isTrue);
      expect(plan.contains(o.cell), isTrue);
      expect(plan.edge(o.cell), isFalse);
      expect(InteriorPlan.actorCells, isNot(contains(o.cell)));
    }
    expect(Place.festivalGarden.workCapacity, 0);
    expect(Place.festivalGarden.income, 0);
    expect(Place.festivalGarden.visitorCapacity, 8);
    expect(Place.festivalGarden.coveredLeisure, isFalse);
  });
  test('seasonal planting and two attended-festival lights are bounded', () {
    final seen = <String>{}, exteriors = <String>{};
    for (final season in Season.values) {
      final quiet = InteriorPlan(
            InteriorKind.building,
            place: Place.festivalGarden,
            season: season,
          ),
          active = InteriorPlan(
            InteriorKind.building,
            place: Place.festivalGarden,
            season: season,
            celebrating: true,
          );
      expect(
        quiet.objects.where((o) => o.label.startsWith('Festival light')),
        isEmpty,
      );
      expect(
        active.objects.where((o) => o.label.startsWith('Festival light')),
        hasLength(2),
      );
      expect(
        active.objects.where((o) => o.label.startsWith('Heraldic banner')),
        hasLength(12),
      );
      seen.addAll(active.objects.map((o) => o.sprite));
      exteriors.add(BuildArt.festivalFrame(season));
    }
    expect(exteriors, hasLength(4));
    expect(
      seen,
      containsAll(
        InteriorPlan.buildingObjects[Place.festivalGarden]!
            .map((o) => o.sprite)
            .toSet(),
      ),
    );
  });
  final fixtures = <String, Object>{};
  for (final mode in PlayMode.values) {
    test(
      '${mode.label} natural festivals reward actual arrivals and preserve saves and history',
      () {
        final r = habitatTown(mode, populated: false), c = r.capital.colony;
        paint(c, Tool.windmill, const Cell(2, 16));
        paint(c, Tool.windmill, const Cell(5, 16));
        paint(c, Tool.cottage, const Cell(2, 14), const Cell(7, 14));
        final build = r.encode(),
            money = c.session.money,
            identities = {
              for (final p in c.people.values)
                p.homeId: (p.name, p.bodyId, p.palette),
            };
        paint(c, Tool.festivalGarden, const Cell(8, 16));
        final id = c.world.at(const Cell(8, 16)).placeId!,
            target = InteriorTarget.at(c, const Cell(8, 16))!;
        expect(c.session.money, money - (mode == PlayMode.survival ? 9000 : 0));
        expect(InteriorPlan.forTarget(target, c).celebrating, isFalse);
        expect(
          c.people.values.every((p) => p.eventBenefitUntil <= c.clock),
          isTrue,
        );
        final empty = r.encode();
        r.setSpeed(1);
        for (
          var i = 0;
          i < 18000 &&
              !(c.event?.green == id &&
                  c.event?.state == 'active' &&
                  c.event!.awarded.length >= Rules.gatheringStart);
          i++
        ) {
          r.update(.05);
        }
        expect(c.event?.green, id);
        expect(c.event?.state, 'active');
        expect(
          c.event!.awarded.length,
          greaterThanOrEqualTo(Rules.gatheringStart),
        );
        r.setSpeed(0);
        final attendees = target.attendees(c);
        expect(
          attendees.where((p) => p.activity == Activity.gathering).length,
          greaterThanOrEqualTo(Rules.gatheringStart),
        );
        expect(
          attendees.length,
          lessThanOrEqualTo(InteriorPlan.actorCells.length),
        );
        expect(InteriorPlan.forTarget(target, c).celebrating, isTrue);
        for (final key in c.event!.awarded) {
          final p = c.people[key]!;
          expect(p.cell, c.placeAccess(id));
          expect(p.activity, Activity.gathering);
          expect(p.eventBenefitUntil, greaterThan(c.clock));
        }
        final active = r.encode(), copy = SettlementRegion.decode(r.encode());
        expect(copy.encode(), active);
        fixtures[mode.label] = {
          'build': build,
          'empty': empty,
          'active': active,
          'names': attendees.map((p) => p.name).toList(),
        };
        r.setSpeed(1);
        copy.setSpeed(1);
        for (var i = 0; i < 300; i++) {
          InteriorPlan.forTarget(target, c).actors(target, c);
          r.update(.05);
          copy.update(.05);
        }
        expect(copy.encode(), r.encode());
        r.setSpeed(0);
        final clock = c.clock,
            treasury = c.session.money,
            awarded = c.event!.awarded.toSet();
        expect(
          c.session.relocate(
            evaluateMove(c.world, const Cell(8, 16), const Cell(11, 16)),
          ),
          isTrue,
        );
        c.reconcile(c.session.world);
        expect(target.location(c), const Cell(11, 16));
        expect(c.session.undo(), isTrue);
        c.reconcile(c.session.world);
        expect(target.location(c), const Cell(8, 16));
        expect(c.session.redo(), isTrue);
        c.reconcile(c.session.world);
        expect(target.location(c), const Cell(11, 16));
        expect(c.clock, clock);
        expect(c.session.money, treasury);
        expect(c.event!.awarded, awarded);
        for (final p in c.people.values) {
          expect((p.name, p.bodyId, p.palette), identities[p.homeId]);
        }
        expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
        final cut = SettlementRegion.decode(active),
            cc = cut.capital.colony,
            ct = InteriorTarget.at(cc, const Cell(8, 16))!,
            benefits = {
              for (final p in cc.people.values) p.homeId: p.eventBenefitUntil,
            },
            oldAwards = cc.event!.awarded.toSet();
        paint(cc, Tool.remove, const Cell(1, 15));
        expect(cc.event!.state, 'ended');
        expect(InteriorPlan.forTarget(ct, cc).celebrating, isFalse);
        expect(ct.attendees(cc), isEmpty);
        expect(SettlementRegion.decode(cut.encode()).encode(), cut.encode());
        advanceRegion(cut, 1);
        expect(cc.event!.awarded, oldAwards);
        for (final p in cc.people.values) {
          expect(p.eventBenefitUntil, benefits[p.homeId]);
        }
      },
    );
  }
  tearDownAll(() {
    final out = Platform.environment['FESTIVALS_OUT'];
    if (out != null) {
      Directory(out).createSync(recursive: true);
      File('$out/fixtures.json').writeAsStringSync(jsonEncode(fixtures));
    }
  });
}
