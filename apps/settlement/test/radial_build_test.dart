import 'dart:ui';

import 'package:flame/components.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/construction_catalogue.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/radial_build_menu.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/region_map.dart';
import 'package:roag_settlement/regional_viewport.dart';
import 'package:roag_settlement/settlement_game.dart';
import 'package:roag_settlement/settlement_land.dart';
import 'package:roag_settlement/world_creation.dart';

import 'goal11_trade_test.dart' show commerceFixture;

void main() {
  test(
    'a frontier charter joins a trading post and town without moving either',
    () {
      final region = commerceFixture(connect: false)..enableConnectedCharters();
      final home = region.activeId;
      const post = 'site-01';
      final origins = region.surveyedLand.origins;
      expect(region.surveyedLand.group(home), {home});
      expect(region.surveyedLand.group(post), {post});
      expect(region.visit(post), isTrue);

      late final SettlementGame game;
      game = SettlementGame(
        region.active.colony,
        (_) {},
        onEnterTown: (id, centre) {
          region.visit(id);
          game.colony = region.active.colony;
          game.camera.viewfinder.position = Vector2(centre.dx, centre.dy);
        },
      )..region = region;
      game.onGameResize(Vector2(940, 720));
      game.home();
      game.canvasReady = true;
      game.discoveryVisible = true;
      expect(game.regionalViewport, isNull);
      expect(game.panToRegionalTown(home), isFalse);

      final direction = region.charterDirection(home)!;
      expect(region.issueLandOffer(), isTrue);
      expect(region.offeredRegions.first.id, home);
      final pending = SettlementRegion.decode(region.encode());
      expect(pending.offeredRegions.first.id, home);
      expect(pending.charterDirection(home), direction);
      expect(region.unlockRegion(home), isTrue);
      expect(region.surveyedLand.origins, origins);
      expect(region.surveyedLand.group(post), {home, post});
      expect(region.surveyedLand.neighbours[post], {home});
      expect(region.canSurveyEdge(region.active, direction), isFalse);
      expect(region.towns.length, 2);
      expect(region.charterDistricts, isEmpty);
      expect(region.history.last['text'], contains('share a land frontier'));

      final layout = game.regionalViewport!;
      final copy = SettlementRegion.decode(region.encode());
      expect(copy.surveyedLand.bounds, region.surveyedLand.bounds);
      expect(copy.surveyedLand.group(post), {post, home});

      final view = game.camera.viewfinder;
      final start = view.position.clone();
      expect(game.panToRegionalTown(home), isTrue);
      expect(view.position, start);
      for (var i = 0; i < 7; i++) {
        game.update(.1);
      }
      expect(view.position, isNot(start));
      expect(region.activeId, post);
      for (var i = 0; i < 9; i++) {
        game.update(.1);
      }
      expect(region.activeId, home);
      expect(
        landscapeBounds(region.active.colony.world)
            .contains(Offset(view.position.x, view.position.y)),
        isTrue,
      );

      final centre =
          Offset(view.position.x, view.position.y) + layout.origins[home]!;
      game.pan((centre - layout.bounds[post]!.center) * view.zoom);
      expect(region.activeId, post);
      expect(SettlementRegion.decode(region.encode()).activeId, post);
    },
  );

  test('chart trails are seeded orthogonal chains of tiles', () {
    const from = Offset(8, 16), to = Offset(248, 152);
    final trail = chartedTrail(from, to, 123, 4);
    expect(trail, chartedTrail(from, to, 123, 4));
    expect(trail, isNot(chartedTrail(from, to, 456, 4)));
    expect(trail.first, const Offset(10, 18));
    expect(trail.last, const Offset(250, 154));
    for (var i = 1; i < trail.length; i++) {
      final step = trail[i] - trail[i - 1];
      expect(step.dx.abs() + step.dy.abs(), 4);
    }
  });

  test('crowded place names avoid their markers and each other', () {
    const area = Rect.fromLTWH(6, 28, 320, 385);
    const markers = [
      Offset(70, 190),
      Offset(121, 184),
      Offset(169, 190),
      Offset(215, 185),
      Offset(250, 192),
      Offset(208, 240),
      Offset(262, 300),
      Offset(123, 117),
    ];
    final occupied = [
      for (final marker in markers)
        Rect.fromCenter(center: marker, width: 34, height: 34),
    ];
    for (final marker in markers) {
      final name = placeMapLabel(marker, const Size(132, 31), area, occupied)!;
      expect(area.intersect(name), name);
      expect(occupied.any((block) => block.overlaps(name)), isFalse);
      occupied.add(name);
    }
  });

  test('camera connections follow shared edges through intermediate towns', () {
    final world = commerceFixture(connect: false).capital.colony.world;
    final w = world.width, h = world.height;
    final land = SettlementLand(
      {
        'a': const Cell(0, 0),
        'b': Cell(w, 0),
        'c': Cell(w, h),
        'd': Cell(2 * w, 2 * h),
      },
      {'a': world, 'b': world, 'c': world, 'd': world},
    );
    expect(land.group('a'), {'a', 'b', 'c'});
    expect(land.group('d'), {'d'});
    expect(land.crossings('a', 'c'), [
      (world.right.toDouble(), world.top + h / 2),
      (world.right + w / 2, world.bottom.toDouble()),
    ]);
  });

  test('charter reveal glides into the district and offers a static reduced-motion view', () {
    final region = const WorldDraft(
      '202',
      EnvironmentPreset.plains,
    ).createRegion()..enableConnectedCharters();
    region.capital.stage = DevelopmentStage.village;
    expect(region.issueLandOffer(), isTrue);
    final game = SettlementGame(region.active.colony, (_) {});
    game.onGameResize(Vector2(940, 720));
    game.home();
    game.canvasReady = true;
    game.discoveryVisible = true;
    final view = game.camera.viewfinder;
    final start = view.position.clone();
    final site = region.offeredRegions.first.id;
    expect(region.unlockRegion(site), isTrue);
    final target = region.charterFocus(site)!;
    final clock = region.clock;
    game.panToLand(target);
    expect(view.position, start);
    for (var i = 0; i < 8; i++) {
      game.update(.1);
    }
    final middle = view.position.clone();
    expect(middle, isNot(start));
    for (var i = 0; i < 9; i++) {
      game.update(.1);
    }
    final end = view.position.clone();
    expect(end, isNot(middle));
    expect(
      region
          .districtParcel(site)!
          .contains(
            (end.x / SettlementGame.tile).floor(),
            (end.y / SettlementGame.tile).floor(),
          ),
      isTrue,
    );
    expect(region.clock, clock);

    game.home();
    game.reducedMotion = true;
    game.panToLand(target);
    expect(view.position, end);
    game.reducedMotion = false;
    game.home();
    game.panToLand(target);
    game.pan(const Offset(0, 40));
    final manual = view.position.clone();
    game.update(.1);
    expect(view.position, manual);
  });

  test('pan and resize keep unlocked land centered when fully zoomed out', () {
    final region = const WorldDraft(
      '202',
      EnvironmentPreset.plains,
    ).createRegion();
    final game = SettlementGame(region.capital.colony, (_) {})..region = region;
    game.onGameResize(Vector2(940, 720));
    game.home();
    game.canvasReady = true;
    void check() {
      final world = region.capital.colony.world;
      final size = game.canvasSize;
      final view = game.camera.viewfinder;
      final extent = size / (2 * view.zoom);
      final bounds = landscapeBounds(world);
      void checkAxis(double position, double half, double start, double end) {
        if (half * 2 >= end - start) {
          expect(position, closeTo((start + end) / 2, 1e-8));
        } else {
          expect(position - half, greaterThanOrEqualTo(start - 1e-8));
          expect(position + half, lessThanOrEqualTo(end + 1e-8));
        }
      }

      checkAxis(view.position.x, extent.x, bounds.left, bounds.right);
      checkAxis(view.position.y, extent.y, bounds.top, bounds.bottom);
    }

    game.pan(const Offset(100000, 100000));
    check();
    game.zoom(-4, const Offset(2, 2));
    expect(game.camera.viewfinder.zoom, 1);
    check();
    game.pan(const Offset(-100000, -100000));
    check();
    game.onGameResize(Vector2(1400, 950));
    check();
    expect(game.hasLandAt(const Offset(2, 2)), isFalse);
    game.rememberLocalCamera();
    expect(SettlementRegion.decode(region.encode()).active.camera![2], 1);
    game.zoom(20);
    expect(game.camera.viewfinder.zoom, 6);
    check();
  });

  test('frequency ranks usable tools ahead of starter order', () {
    final region = const WorldDraft(
      '202',
      EnvironmentPreset.plains,
    ).createRegion(guidedConstruction: true);
    final ranked = ConstructionCatalogue.ranked(region, {
      'market': 4,
      'hall': 8,
      'path': 1,
    });
    expect(ranked.take(3), [Tool.market, Tool.path, Tool.cottage]);
    expect(ranked, isNot(contains(Tool.hall)));
    expect(ranked.toSet(), hasLength(ranked.length));
  });

  test(
    'radial targets fit across map sizes and expanded pages reach every tool',
    () {
      const options = Tool.values;
      for (final viewport in [const Size(220, 620), const Size(940, 800)]) {
        final bounds = Offset.zero & viewport;
        final first = RadialBuildLayout(
          viewport,
          const Offset(6, 6),
          options,
          null,
        );
        expect(first.choices, [...options.take(5), null]);
        final seen = <Tool>{...first.choices.whereType<Tool>()};
        final pageCount = RadialBuildLayout(
          viewport,
          const Offset(6, 6),
          options,
          0,
        ).pages;
        for (var page = 0; page < pageCount; page++) {
          final layout = RadialBuildLayout(
            viewport,
            const Offset(6, 6),
            options,
            page,
          );
          seen.addAll(layout.choices.whereType<Tool>());
          for (var i = 0; i < layout.targets.length; i++) {
            final rect = layout.targets[i];
            expect(rect.left, greaterThanOrEqualTo(bounds.left - 1e-8));
            expect(rect.right, lessThanOrEqualTo(bounds.right + 1e-8));
            expect(rect.top, greaterThanOrEqualTo(bounds.top - 1e-8));
            expect(rect.bottom, lessThanOrEqualTo(bounds.bottom + 1e-8));
            expect(layout.hit(rect.center), i);
          }
        }
        expect(seen, options.toSet());
      }
    },
  );
}
