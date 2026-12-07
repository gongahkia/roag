import 'dart:convert';
import 'dart:io';

import 'package:flame/components.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/actor_atlas.dart';
import 'package:roag_settlement/appearance.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/settlement_game.dart';

import 'colony_test.dart' show paint;
import 'region_unlock_test.dart' show start;

void main() {
  test('roster portraits select the same atlas frames as map residents', () {
    final manifest = jsonDecode(
      File('assets/manifest.json').readAsStringSync(),
    );
    final frames = manifest['culture_atlas']['frames'] as List<dynamic>;
    for (final frame in frames) {
      final body = frame['body'] as String;
      if (Appearance.resolveBody(body) != body) continue;
      final source = ActorAtlas.frame(
        body,
        Appearance.palettes.indexOf(frame['palette'] as String),
        mirrored: frame['mirrored'] as bool,
      );
      expect(
        [source.left, source.top, source.width, source.height],
        frame['rect'],
        reason: body,
      );
    }
  });
  test(
    'centering uses the followed actor, and home visits use the real occupant',
    () {
      final colony = start().capital.colony;
      paint(colony, Tool.cottage, const Cell(2, 14));
      final person = colony.people.values.single;
      final game = SettlementGame(colony, (_) {})..following = person.homeId;
      person.arrived = true;
      person.activity = Activity.home;
      person.route.clear();
      person.cell = colony.world.access(const Cell(2, 14))!;
      expect(
        InteriorTarget.forResident(colony, person)?.kind,
        InteriorKind.house,
      );
      final position = game.actorPosition(person);
      game.onGameResize(Vector2(600, 450));
      for (final zoom in [2.0, 4.0, 6.0]) {
        game.camera.viewfinder
          ..zoom = zoom
          ..position = Vector2.zero();
        game.clampCamera();
        expect(game.camera.viewfinder.zoom, zoom);
        expect(
          Offset(
            game.camera.viewfinder.position.x,
            game.camera.viewfinder.position.y,
          ),
          position,
        );
      }
      person.activity = Activity.workTravel;
      expect(InteriorTarget.forResident(colony, person), isNull);
      person.active = false;
      game.centerOnFollower();
      expect(game.following, isNull);
    },
  );
}
