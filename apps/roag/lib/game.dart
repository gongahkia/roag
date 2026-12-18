import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/game.dart';

import 'sprites.dart';
import 'terrain.dart';
import 'terrain_image.dart';

/// The calm builder's world view. Input arrives from the widget layer.
class RoagGame extends Game {
  RoagGame({required this.seed});

  final int seed;
  late final SpriteAtlas atlas;
  late final Terrain terrain;
  late final ui.Image ground;
  late final Float32List _propTransforms;
  late final Float32List _propRects;

  Vector2 camera = Vector2.zero(); // world pixel at the screen centre
  double zoom = 3, _targetZoom = 3;
  Vector2? _zoomAnchor; // screen point that stays fixed while zooming
  final Vector2 keyPan = Vector2.zero(); // -1..1 per axis from held keys
  Vector2 screen = Vector2.zero();
  static const minZoom = 1.0, maxZoom = 8.0;
  bool _ready = false;

  @override
  Future<void> onLoad() async {
    atlas = await SpriteAtlas.load();
    terrain = Terrain(seed);
    final size = terrainPixels(terrain);
    ground = await _image(paintTerrain(terrain), size.x, size.y);
    _buildProps();
    camera = Vector2(size.x / 2, size.y / 2);
    _ready = true;
    _clamp();
  }

  static Future<ui.Image> _image(Uint8List rgba, int w, int h) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(rgba);
    final descriptor = ui.ImageDescriptor.raw(
      buffer,
      width: w,
      height: h,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    final codec = await descriptor.instantiateCodec();
    return (await codec.getNextFrame()).image;
  }

  // static decorations drawn in one batched call, back to front.
  void _buildProps() {
    final props = [...terrain.props]
      ..sort((a, b) {
        final ay = a.y * cellPixels + a.dy, by = b.y * cellPixels + b.dy;
        return ay != by ? ay.compareTo(by) : a.x.compareTo(b.x);
      });
    _propTransforms = Float32List(props.length * 4);
    _propRects = Float32List(props.length * 4);
    for (var k = 0; k < props.length; k++) {
      final p = props[k], src = atlas[p.sprite];
      _propTransforms
        ..[k * 4] = 1
        ..[k * 4 + 1] = 0
        ..[k * 4 + 2] = p.x * cellPixels + p.dx
        ..[k * 4 + 3] = p.y * cellPixels + p.dy;
      _propRects
        ..[k * 4] = src.left
        ..[k * 4 + 1] = src.top
        ..[k * 4 + 2] = src.right
        ..[k * 4 + 3] = src.bottom;
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    screen = size.clone();
    _clamp();
  }

  void panBy(Vector2 screenDelta) {
    camera -= screenDelta / zoom;
    _clamp();
  }

  void zoomAt(Vector2 screenPoint, double factor) {
    _targetZoom = (_targetZoom * factor).clamp(minZoom, maxZoom);
    _zoomAnchor = screenPoint.clone();
  }

  Vector2 toWorld(Vector2 screenPoint) =>
      camera + (screenPoint - screen / 2) / zoom;

  void _clamp() {
    if (!_ready) return;
    final w = terrain.width * cellPixels, h = terrain.height * cellPixels;
    final half = screen / (2 * zoom);
    camera.x = w < half.x * 2 ? w / 2 : camera.x.clamp(half.x, w - half.x);
    camera.y = h < half.y * 2 ? h / 2 : camera.y.clamp(half.y, h - half.y);
  }

  @override
  void update(double dt) {
    if (!_ready) return;
    if (keyPan.length2 > 0) {
      camera += keyPan * (420 * dt / zoom);
      _clamp();
    }
    if ((zoom - _targetZoom).abs() > 1e-4) {
      final anchor = _zoomAnchor ?? screen / 2;
      final before = toWorld(anchor);
      final k = 1 - math.exp(-dt * 14); // ease towards the target
      zoom += (_targetZoom - zoom) * k;
      if ((zoom - _targetZoom).abs() < 1e-3) zoom = _targetZoom;
      camera += before - toWorld(anchor);
      _clamp();
    }
  }

  @override
  void render(ui.Canvas canvas) {
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, screen.x, screen.y),
      ui.Paint()..color = const ui.Color(0xff28507a),
    );
    if (!_ready) return;
    canvas.save();
    canvas.translate(screen.x / 2, screen.y / 2);
    canvas.scale(zoom);
    canvas.translate(-camera.x, -camera.y);
    final paint = ui.Paint()..filterQuality = ui.FilterQuality.none;
    canvas.drawImage(ground, ui.Offset.zero, paint);
    canvas.drawRawAtlas(
      atlas.image,
      _propTransforms,
      _propRects,
      null,
      null,
      null,
      paint,
    );
    canvas.restore();
  }
}
