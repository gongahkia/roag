import 'package:flame/game.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roag/controls.dart';
import 'package:roag/game.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final game = RoagGame(seed: 1);
  const start = Offset(382, 258), end = Offset(454, 258);

  setUpAll(() async {
    await game.onLoad();
    game.onGameResize(Vector2(800, 480));
    game.update(0);
  });

  late TownControls input;
  setUp(() {
    input = TownControls(game);
    game.pinch(game.screen / 2, game.screen / 2, 3 / game.zoom);
    game.camera.setValues(768, 576);
  });
  tearDown(() => input.reset());

  void down(int id, Offset p) =>
      input.down(PointerDownEvent(pointer: id, position: p));
  void move(int id, Offset p) =>
      input.move(PointerMoveEvent(pointer: id, position: p));
  void up(int id, Offset p) =>
      input.end(PointerUpEvent(pointer: id, position: p));

  test(
    'touch taps stack, cancelled taps do nothing and drags paint and erase',
    () {
      down(1, start);
      input.end(const PointerCancelEvent(pointer: 1));
      expect(game.town.storeys, isEmpty);
      down(2, start);
      up(2, start);
      expect(game.town.storeys.values, [1]);
      down(3, start);
      up(3, start);
      expect(game.town.storeys.values, [2]);
      input.remove = true;
      for (var i = 4; i <= 5; i++) {
        down(i, start);
        up(i, start);
      }
      expect(game.town.storeys, isEmpty);
      input.remove = false;
      down(6, start);
      move(6, end);
      move(6, start);
      up(6, start);
      expect(game.town.storeys.values, [1, 1, 1]);
      input.remove = true;
      down(7, start);
      move(7, end);
      up(7, end);
      expect(game.town.storeys, isEmpty);
    },
  );

  test('mouse drags follow the original roof and wall rows', () {
    void drag(double dy, int button) {
      final offset = Offset(0, dy);
      input.down(
        PointerDownEvent(
          kind: PointerDeviceKind.mouse,
          position: start + offset,
          buttons: button,
        ),
      );
      input.move(
        PointerMoveEvent(
          kind: PointerDeviceKind.mouse,
          position: end + offset,
          buttons: button,
        ),
      );
      input.end(
        PointerUpEvent(kind: PointerDeviceKind.mouse, position: end + offset),
      );
    }

    drag(0, kPrimaryButton);
    drag(-36, kPrimaryButton);
    expect(game.town.storeys.values, [2, 2, 2]);
    drag(0, kSecondaryButton);
    expect(game.town.storeys.values, [1, 1, 1]);
    drag(-36, kSecondaryButton);
    expect(game.town.storeys, isEmpty);
  });

  void click(Offset p, {int button = kPrimaryButton, double slide = 0}) {
    const mouse = PointerDeviceKind.mouse;
    input.down(PointerDownEvent(kind: mouse, position: p, buttons: button));
    if (slide > 0) {
      input.move(
        PointerMoveEvent(
          kind: mouse,
          position: p + Offset(slide, 0),
          buttons: button,
        ),
      );
    }
    input.end(PointerUpEvent(kind: mouse, position: p));
  }

  test('clicking a roof again and again clears the building, and only it', () {
    const behind = Offset(382, 186); // two cells up the screen
    click(behind);
    for (var k = 0; k < 4; k++) {
      click(start);
    }
    expect(game.town.storeys.values, unorderedEquals([1, 4]));
    const roof = Offset(382, 114);
    for (var k = 0; k < 6; k++) {
      click(roof, button: kSecondaryButton);
    }
    expect(game.town.storeys.values, [1]); // the one behind still stands
    game.clock += 2;
    click(behind, button: kSecondaryButton);
    expect(game.town.storeys, isEmpty);
  });

  test('Control-click and Remove mode remove with the main button', () async {
    click(start);
    click(start);
    await simulateKeyDownEvent(LogicalKeyboardKey.controlLeft);
    click(start);
    await simulateKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(game.town.storeys.values, [1]);
    input.remove = true;
    click(start);
    expect(game.town.storeys, isEmpty);
  });

  test('a click that slides a little is still one click', () {
    const edge = Offset(400, 258);
    click(edge, slide: 4);
    expect(game.town.storeys.values, [1]);
    click(edge, button: kSecondaryButton, slide: 4);
    expect(game.town.storeys, isEmpty);
  });

  test('two trackpad fingers pan, a pinch and the wheel zoom', () {
    const pad = PointerDeviceKind.trackpad, down = Offset(0, 30);
    final x = game.camera.x, y = game.camera.y;
    PointerScrollEvent scroll(PointerDeviceKind kind, Offset by) =>
        PointerScrollEvent(kind: kind, position: start, scrollDelta: by);
    input.signal(scroll(pad, const Offset(60, 30)));
    expect(game.camera.x, closeTo(x + 20, 1e-6));
    expect(game.camera.y, closeTo(y + 10, 1e-6));
    game.update(.1);
    expect(game.zoom, closeTo(3, 1e-6));
    // fingers slipping during a click leave the view alone.
    input.down(
      const PointerDownEvent(
        kind: PointerDeviceKind.mouse,
        position: start,
        buttons: kSecondaryButton,
      ),
    );
    input.signal(scroll(pad, down));
    expect(game.camera.y, closeTo(y + 10, 1e-6));
    input.end(const PointerUpEvent(kind: PointerDeviceKind.mouse));
    input.signal(const PointerScaleEvent(position: start, scale: 1.2));
    game.update(.1);
    expect(game.zoom, greaterThan(3));
    final near = game.zoom;
    input.signal(scroll(PointerDeviceKind.mouse, const Offset(0, 240)));
    game.update(.3);
    expect(game.zoom, lessThan(near));
  });

  test('two fingers move the focal point without editing on either lift', () {
    final point = game.toWorld(Vector2(419, 258));
    final revision = game.town.revision;
    down(1, start);
    move(1, start + const Offset(2, 0));
    down(2, end);
    move(1, const Offset(384, 288));
    move(2, const Offset(524, 288));
    expect(game.zoom, closeTo(6, 1e-6));
    expect(game.toWorld(Vector2(454, 288)).distanceTo(point), lessThan(1e-6));
    up(1, start);
    move(2, start);
    up(2, start);
    input.hover(
      const PointerHoverEvent(kind: PointerDeviceKind.touch, position: start),
    );
    expect(game.hover, isNull);
    input.hover(
      const PointerHoverEvent(kind: PointerDeviceKind.mouse, position: start),
    );
    expect(game.hover, Vector2(382, 258));
    expect(game.town.revision, revision);
  });

  test(
    'Space tap pauses, Space drag pans through key release without edits',
    () {
      input.spaceDown();
      expect(input.spaceUp(), isTrue);
      input.spaceDown();
      final before = game.town.revision;
      input.down(
        const PointerDownEvent(kind: PointerDeviceKind.mouse, position: start),
      );
      expect(input.spaceUp(), isFalse);
      input.move(
        const PointerMoveEvent(kind: PointerDeviceKind.mouse, position: end),
      );
      input.end(
        const PointerUpEvent(kind: PointerDeviceKind.mouse, position: end),
      );
      expect(game.camera.x, 744);
      expect(game.town.revision, before);
      input.spaceDown();
      input.reset();
      expect(input.spaceUp(), isFalse);
    },
  );

  test(
    'Space pressed mid-drag turns the drag into a pan; the cursor shows it',
    () {
      final mid = Offset((start.dx + end.dx) / 2, start.dy);
      input.down(
        const PointerDownEvent(kind: PointerDeviceKind.mouse, position: start),
      );
      input.move(
        PointerMoveEvent(kind: PointerDeviceKind.mouse, position: mid),
      );
      final built = game.town.revision;
      expect(input.cursor.value, MouseCursor.defer);
      input.spaceDown();
      expect(input.cursor.value, SystemMouseCursors.grabbing);
      final x = game.camera.x;
      input.move(
        const PointerMoveEvent(kind: PointerDeviceKind.mouse, position: end),
      );
      expect(game.camera.x, lessThan(x)); // the view follows the drag
      expect(game.town.revision, built); // and nothing more is built
      input.end(
        const PointerUpEvent(kind: PointerDeviceKind.mouse, position: end),
      );
      expect(input.cursor.value, SystemMouseCursors.grab); // Space still held
      expect(input.spaceUp(), isFalse); // it panned, so no pause
      expect(input.cursor.value, MouseCursor.defer);
    },
  );

  test(
    'PNG is twice the viewport, ignores hover and uses season-local day',
    () async {
      game.update(0);
      final png = await game.screenshot();
      final header = ByteData.sublistView(png);
      expect(header.getUint32(0), 0x89504e47);
      expect(header.getUint32(16), 1600);
      expect(header.getUint32(20), 960);
      game.hover = Vector2(382, 258);
      expect(await game.screenshot(), png);
      expect(game.screenshotName, 'roag-1-spring-day1.png');
      expect(
        RoagGame(seed: 36, startDay: 17.3).screenshotName,
        'roag-36-winter-day3.png',
      );
    },
  );
}
