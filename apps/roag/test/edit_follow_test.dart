import 'dart:convert';
import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:roag/details.dart';
import 'package:roag/game.dart';
import 'package:roag/terrain.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late RoagGame game;

  setUp(() async {
    game = RoagGame(seed: 36);
    game.onGameResize(Vector2(800, 600));
    await game.onLoad();
    game.update(0);
  });

  // the screen point over a cell's ground.
  Vector2 at(int x, int y) =>
      (Vector2(x * 12 + 6, y * 12 + 6) - game.camera) * game.zoom +
      game.screen / 2;
  void frame([double dt = 1 / 60]) {
    game.update(dt);
    final recorder = PictureRecorder();
    game.render(Canvas(recorder));
    recorder.endRecording().dispose();
  }

  void tap(int x, int y, {bool raise = true}) {
    game.strokeStart(at(x, y), raise: raise);
    game.strokeEnd();
  }

  // what the shown layout says, against one worked out from scratch.
  void expectCaughtUp() {
    final fresh = Details(game.town);
    expect(game.details.byKey.keys.toSet(), fresh.byKey.keys.toSet());
    expect(game.details.paths, fresh.paths);
    expect(game.details.layout.doors, fresh.layout.doors);
    expect(game.details.layout.districts, fresh.layout.districts);
  }

  (int, int) meadow() {
    final t = game.terrain;
    for (var y = 40; y < 60; y++) {
      for (var x = 50; x < 70; x++) {
        var open = true;
        for (var v = y - 1; v <= y + 2 && open; v++) {
          for (var u = x - 1; u <= x + 6 && open; u++) {
            open = game.town.buildable(u, v) && !t.at(u, v).afloat;
          }
        }
        if (open) return (x, y);
      }
    }
    throw StateError('no open ground');
  }

  test('a block shows at once; the town follows when the hand rests', () {
    final (x, y) = meadow();
    final before = game.details;
    tap(x, y);
    expect(game.town.heightAt(x, y), 1);
    // the house and its door are there before anything else is worked out.
    expect(before.layout.houses, contains(y * game.terrain.width + x));
    expect(before.layout.doors, contains(y * game.terrain.width + x));
    frame();
    expect(identical(game.details, before), isTrue);
    for (var k = 0; k < 20; k++) {
      frame();
    }
    expect(identical(game.details, before), isFalse);
    expectCaughtUp();
  });

  test('a long stroke is caught up with while it goes on', () {
    final (x, y) = meadow();
    final before = game.details;
    // quick taps that never leave a rest.
    for (var k = 0; k < 90; k++) {
      if (k % 5 == 0) tap(x + k ~/ 5 % 6, y);
      frame();
    }
    expect(identical(game.details, before), isFalse);
  });

  test('a save in the middle of building holds the finished layout', () {
    final (x, y) = meadow();
    tap(x, y);
    tap(x + 4, y);
    final save = jsonDecode(game.snapshot()) as Map;
    expect(save['paths'], isNotEmpty);
    expectCaughtUp();
  });

  test('building and removing at random while drawing ends up settled', () {
    final rnd = Random(5);
    for (var k = 0; k < 500; k++) {
      if (rnd.nextInt(3) > 0) {
        final x = 48 + rnd.nextInt(24), y = 36 + rnd.nextInt(18);
        tap(x, y, raise: rnd.nextInt(3) > 0);
      }
      if (rnd.nextInt(40) == 0) rnd.nextBool() ? game.undo() : game.redo();
      frame(rnd.nextInt(12) == 0 ? .2 : 1 / 60);
    }
    for (var k = 0; k < 40; k++) {
      frame();
    }
    expect(game.town.storeys, isNotEmpty);
    expectCaughtUp();
  });
}
