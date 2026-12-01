import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/appearance.dart';
import 'package:roag_settlement/build_art.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/peoples.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';
import 'package:roag_settlement/world_generation.dart';

import 'colony_test.dart' show ordinaryClimate, paint;
import 'new_frontiers_test.dart' show connectGround;
import 'round2_habitats_test.dart' show until;
import 'surface_presets_test.dart' show reachable, terrainComponents;

const starts = [
  (
    EnvironmentPreset.paintedBadlands,
    PeopleKind.ochrefolk,
    Tool.workshop,
    Tool.wellCourt,
  ),
  (
    EnvironmentPreset.graniteFjord,
    PeopleKind.havenfolk,
    Tool.ferryLanding,
    Tool.inn,
  ),
  (
    EnvironmentPreset.honeywoodGlades,
    PeopleKind.honeykin,
    Tool.apiary,
    Tool.meadow,
  ),
];

void main() {
  test(
    'all approved native crops have runtime surface or appended body slots',
    () {
      final selected = jsonDecode(
        File('../../docs/world-builder/sprite-selections/round-11.json')
            .readAsStringSync(),
      ) as List;
      final manifest = jsonDecode(
        File('assets/manifest.json').readAsStringSync(),
      );
      final frames = manifest['frames'] as Map;
      final props = manifest['runtime_atlas']['frames'] as Map;
      final bodies = manifest['culture_atlas']['frames'] as List;
      final bound = <String>{};
      for (final key in BuildArt.badlandsSprites) {
        final frame = frames[key];
        bound.add(frame['id']);
        expect(frame['rect'].skip(2), [12, 12]);
        expect(props[key].skip(2), [12, 12]);
      }
      for (final (_, people, _, _) in starts) {
        final body = people.body('');
        final samples = bodies.where((f) => f['body'] == body).toList();
        expect(samples.length, 8);
        expect(
          bodies.indexOf(samples.first),
          greaterThan(
            bodies.lastIndexWhere(
              (f) => f['body'] == Appearance.journeyBodies.last,
            ),
          ),
        );
        for (final palette in Appearance.palettes) {
          final frame = frames['person-$body-$palette'];
          bound.add(frame['id']);
          expect(frame['rect'].skip(2), [12, 12]);
        }
        expect(PeopleKind.human.compatible(body), isFalse);
        expect(people.compatible(body), isTrue);
        expect(Appearance.resolveBody(body), body);
      }
      expect(selected.length, 15);
      expect(bound, selected.toSet());
    },
  );

  for (final (preset, people, work, venue) in starts) {
    test('${preset.label} has varied deterministic and navigable terrain', () {
      final shapes = <String>{};
      for (final seed in [
        '中庭',
        '202',
        ...List.generate(30, (i) => '${i - 15}'),
      ]) {
        final w = WorldGeneration.create(seed, preset);
        expect(w.generation!.version, 8);
        expect(w.encode(), WorldGeneration.create(seed, preset).encode());
        expect(Landscape.decode(w.encode()).encode(), w.encode());
        expect(w.activePaths.length, 8);
        bool dry(Cell c) => w.at(c).terrain.roadAllowed;
        final open = reachable(w, w.arrival, dry);
        final far = Cell(w.right - 1, 15);
        expect(open, contains(far));
        if (preset == EnvironmentPreset.paintedBadlands) {
          expect(terrainComponents(w, Terrain.water), 1);
          expect(w.oceanWater, isEmpty);
          expect(
            w.cells.any(
              (c) =>
                  w.at(c).terrain == Terrain.water &&
                  c.neighbours.any(open.contains),
            ),
            isTrue,
          );
          expect(
            reachable(w, w.arrival, (c) => c.y <= 15 && dry(c)),
            contains(far),
          );
          expect(
            reachable(
              w,
              w.arrival,
              (c) => (c.x < 18 || c.x > 23 || c.y > 23) && dry(c),
            ),
            contains(far),
          );
        } else if (preset == EnvironmentPreset.graniteFjord) {
          final water = w.cells.where((c) => w.at(c).terrain == Terrain.water);
          expect(w.oceanWater, water.toSet());
          expect(
            reachable(w, w.arrival, (c) => c.y < 20 && dry(c)),
            isNot(contains(far)),
          );
          expect(
            w.cells.where((c) => c.y == 15 && dry(c) && w.berth(c) != null),
            hasLength(2),
          );
        } else {
          expect(
            reachable(w, w.arrival, (c) => c.y >= 11 && c.y <= 19 && dry(c)),
            isNot(contains(far)),
          );
          expect(
            w.cells
                .where((c) => c.y == 15 && w.at(c).terrain == Terrain.forest)
                .length,
            greaterThanOrEqualTo(6),
          );
        }
        shapes.add(w.lots.map((l) => l.terrain.index).join());
      }
      expect(shapes.length, greaterThan(12));
    });

    for (final mode in PlayMode.values) {
      test(
        '${mode.label} ${people.label} resident and route persist exactly',
        () {
          final r = WorldDraft('202', preset, mode, true).createRegion()
            ..setSpeed(0);
          final c = ordinaryClimate(r.active.colony);
          final balance = c.session.money;
          paint(c, Tool.cottage, const Cell(2, 14), const Cell(5, 14));
          expect(
            c.session.money,
            balance - (mode == PlayMode.survival ? 20000 : 0),
          );
          expect(people.preferredJobs, contains(work.place));
          expect(people.preferredVenue, venue.place);
          paint(c, venue, const Cell(4, 16));
          if (preset == EnvironmentPreset.graniteFjord) {
            final docks = c.world.cells
                .where(
                  (p) =>
                      p.y == 15 &&
                      c.world.at(p).terrain.roadAllowed &&
                      c.world.berth(p) != null,
                )
                .toList();
            connectGround(c, const Cell(7, 15), Cell(docks[0].x - 1, 15));
            paint(c, work, docks[0]);
            paint(c, work, docks[1]);
            final ids = docks.map((p) => c.world.at(p).placeId!).toList();
            expect(c.connectFerry(ids[0], ids[1]), isTrue);
            paint(
              c,
              Tool.path,
              Cell(docks[1].x + 1, 16),
              Cell(docks[1].x + 6, 16),
            );
            paint(c, Tool.workshop, Cell(docks[1].x + 5, 15));
            final ferry = c.ferries.single;
            until(r, () => ferry.delivered > 0);
            expect(c.ferryStaffed(ferry), isTrue);
          } else {
            paint(c, work, const Cell(6, 16));
            until(
              r,
              () => c.workers(c.world.at(const Cell(6, 16)).placeId!) > 0,
            );
            if (preset == EnvironmentPreset.honeywoodGlades) {
              paint(c, Tool.path, const Cell(7, 15), const Cell(12, 15));
              final belts = c.world.cells
                  .where(
                    (p) => p.y == 15 && c.world.at(p).terrain == Terrain.forest,
                  )
                  .toList();
              for (final p in belts) {
                paint(c, Tool.clear, p);
              }
              paint(c, Tool.path, const Cell(12, 15), const Cell(32, 15));
              expect(
                c.world.pathRoute(c.world.arrival, const Cell(32, 15)),
                isNotNull,
              );
            }
          }
          expect(
            c.people.values.every(
              (p) =>
                  p.peopleKind == people && p.bodyId == people.body(p.homeId),
            ),
            isTrue,
          );
          if (mode == PlayMode.creative) {
            final original = c.world;
            expect(
              r.unlockParcel(
                EnvironmentPreset.woodlands,
                direction: LandDirection.north,
              ),
              isTrue,
            );
            expect(c.world.biomeAt(const Cell(15, 15)), preset);
            expect(c.world.oceanWater, containsAll(original.oceanWater));
          }
          final save = r.encode();
          final copy = SettlementRegion.decode(save);
          expect(copy.encode(), save);
          expect(PlayMode.of(copy), mode);
          expect(copy.active.colony.people.keys, c.people.keys);
          expect(copy.active.colony.world.generation!.preset, preset);
          ordinaryClimate(copy.active.colony);
          r.setSpeed(1);
          copy.setSpeed(1);
          for (var tick = 0; tick < 80; tick++) {
            r.update(.05);
            copy.update(.05);
          }
          expect(copy.encode(), r.encode());
        },
      );
    }
  }
}
