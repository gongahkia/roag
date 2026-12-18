import 'dart:ui';

import 'package:flame/events.dart';
import 'package:flame/game.dart';

import 'meadow.dart';
import 'sprites.dart';

class RoagGame extends Game with PanDetector, ScrollDetector {
  RoagGame({this.seed = 1});

  final int seed;
  static const cell = 12.0;
  late final SpriteAtlas atlas;
  late final Meadow meadow;
  Vector2 camera = Vector2.zero(); // world position at the screen centre
  double zoom = 4;
  Vector2 screen = Vector2.zero();

  @override
  Future<void> onLoad() async {
    atlas = await SpriteAtlas.load();
    meadow = Meadow(seed);
    camera = Vector2(meadow.width * cell / 2, meadow.height * cell / 2);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    screen = size.clone();
  }

  @override
  void onPanUpdate(DragUpdateInfo info) {
    camera -= info.delta.global / zoom;
  }

  @override
  void onScroll(PointerScrollInfo info) {
    final factor = info.scrollDelta.global.y > 0 ? 1 / 1.15 : 1.15;
    zoom = (zoom * factor).clamp(1.5, 10.0);
  }

  @override
  void update(double dt) {}

  @override
  void render(Canvas canvas) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, screen.x, screen.y),
      Paint()..color = const Color(0xff2f4a3a),
    );
    canvas.save();
    canvas.translate(screen.x / 2, screen.y / 2);
    canvas.scale(zoom);
    canvas.translate(-camera.x, -camera.y);
    final ground = Paint();
    for (var y = 0; y < meadow.height; y++) {
      for (var x = 0; x < meadow.width; x++) {
        final dst = Rect.fromLTWH(x * cell, y * cell, cell + .02, cell + .02);
        canvas.drawRect(dst, ground..color = meadow.ground(x, y));
        final prop = meadow.props[(x, y)];
        if (prop != null) atlas.draw(canvas, prop, dst);
      }
    }
    canvas.restore();
  }
}
