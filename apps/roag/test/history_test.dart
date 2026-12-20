import 'dart:convert';

import 'package:flame/game.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roag/controls.dart';
import 'package:roag/game.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late RoagGame game;
  late TownControls input;
  const start = Offset(382, 258), end = Offset(454, 258);

  setUp(() async {
    game = RoagGame(seed: 1);
    await game.onLoad();
    game.onGameResize(Vector2(800, 480));
    game.update(0);
    input = TownControls(game);
    game.pinch(game.screen / 2, game.screen / 2, 3 / game.zoom);
    game.camera.setValues(768, 576);
  });

  var id = 0;
  void tap(Offset p) {
    input.down(PointerDownEvent(pointer: ++id, position: p));
    input.end(PointerUpEvent(pointer: id, position: p));
  }

  void drag(Offset a, Offset b) {
    input.down(PointerDownEvent(pointer: ++id, position: a));
    input.move(PointerMoveEvent(pointer: id, position: b));
    input.end(PointerUpEvent(pointer: id, position: b));
  }

  Map<int, double> paths() => {
    for (final row in jsonDecode(game.snapshot())['paths'] as List)
      row[0] as int: (row[1] as num).toDouble(),
  };

  test('one stroke is one step, and redo brings back the build dates', () {
    expect(game.history.value, (false, false));
    expect(game.undo(), isFalse);
    drag(start, end);
    final built = Map.of(game.town.builtAt);
    expect(built, hasLength(3));
    game.day += 1;
    tap(start);
    expect(game.town.storeys.values.toList()..sort(), [1, 1, 2]);
    expect(game.history.value, (true, false));
    expect(game.undo(), isTrue);
    expect(game.town.storeys.values, everyElement(1));
    expect(game.undo(), isTrue);
    expect(game.town.storeys, isEmpty);
    expect(game.history.value, (false, true));
    game.day += 1;
    expect(game.redo(), isTrue);
    expect(game.town.builtAt, built);
    expect(game.redo(), isTrue);
    expect(game.town.storeys.values.toList()..sort(), [1, 1, 2]);
    expect(game.redo(), isFalse);
    expect(game.undo(), isTrue);
    tap(end);
    expect(game.history.value, (true, false)); // a new stroke clears redo
  });

  test('removing a house and undoing it keeps the worn paths', () {
    tap(start);
    tap(start + const Offset(36 * 5, 0));
    tap(start + const Offset(36 * 2, 72));
    game.update(0);
    final before = paths();
    expect(before, isNotEmpty);
    game
      ..day += 3
      ..update(0);
    input.remove = true;
    tap(start + const Offset(36 * 2, 72));
    game.update(0);
    expect(paths().length, lessThan(before.length));
    game
      ..day += 1
      ..update(0);
    expect(game.undo(), isTrue);
    expect(paths(), before);
  });

  test('history keeps the last 100 strokes and waits for a stroke to end', () {
    for (var k = 0; k < 105; k++) {
      input.remove = k.isOdd;
      tap(start);
    }
    var steps = 0;
    while (game.undo()) {
      steps++;
    }
    expect(steps, RoagGame.historyLimit);
    expect(game.town.storeys.values, [1]); // as after the fifth stroke
    input.remove = false;
    final mouse = PointerDownEvent(
      pointer: ++id,
      kind: PointerDeviceKind.mouse,
      position: end,
      buttons: kPrimaryButton,
    );
    input.down(mouse);
    expect(game.redo(), isFalse); // not in the middle of a stroke
    input.end(
      PointerUpEvent(pointer: id, kind: PointerDeviceKind.mouse, position: end),
    );
    expect(game.redo(), isFalse); // the stroke cleared redo
    expect(game.undo(), isTrue);
  });
}
