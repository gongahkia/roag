import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'detail_art.dart';
import 'details.dart';
import 'scene.dart';
import 'sprites.dart';
import 'terrain.dart';
import 'terrain_image.dart';
import 'town.dart';

/// The calm builder's world view. Input arrives from the widget layer.
class RoagGame extends Game {
  RoagGame({required this.seed});

  final int seed;
  late final SpriteAtlas atlas;
  late final Terrain terrain;
  late final ui.Image ground;
  late final Town town;
  late Details details;
  ui.Picture? _scene; // everything settled; re-recorded when that changes
  bool _sceneDirty = true;
  int _detailsRevision = 0;
  double clock = 0; // seconds since load
  static const fadeTime = .4;
  final _born = <int, double>{}; // detail key -> when it appeared
  final _dying = <int, (Detail, double)>{}; // detail -> when it went

  // a click-and-hold stroke: raising or lowering, on one roof level.
  bool? _raising;
  int _plane = 0;
  final _touched = <int>{};
  Vector2? _last;
  Vector2? hover; // pointer position on screen, for the target outline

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
    final masks = parseMasks(
      await rootBundle.loadString('assets/sprites/atlas.json'),
    );
    ground = await _image(paintTerrain(terrain, masks), size.x, size.y);
    town = Town(terrain);
    details = Details(town);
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

  void strokeStart(Vector2 screenPoint, {required bool raise}) {
    if (!_ready) return;
    final w = toWorld(screenPoint), hit = town.pick(w.x, w.y);
    _raising = raise;
    _touched.clear();
    _last = w;
    _plane = hit?.level ?? 0;
    if (hit != null) _apply(hit.x, hit.y);
  }

  void strokeTo(Vector2 screenPoint) {
    final from = _last;
    if (_raising == null || from == null) return;
    final to = toWorld(screenPoint), d = to - from;
    final steps = (d.length / 3).ceil().clamp(1, 400);
    for (var s = 1; s <= steps; s++) {
      final p = from + d * (s / steps);
      final cell = town.cellOnPlane(p.x, p.y, _plane);
      if (cell != null) _apply(cell.x, cell.y);
    }
    _last = to;
  }

  void strokeEnd() {
    _raising = null;
    _last = null;
  }

  // each cell changes at most once per stroke.
  void _apply(int x, int y) {
    if (!_touched.add(terrain.index(x, y))) return;
    _raising! ? town.raise(x, y) : town.lower(x, y);
  }

  void _clamp() {
    if (!_ready) return;
    final w = terrain.width * cellPixels, h = terrain.height * cellPixels;
    final half = screen / (2 * zoom);
    camera.x = w < half.x * 2 ? w / 2 : camera.x.clamp(half.x, w - half.x);
    camera.y = h < half.y * 2 ? h / 2 : camera.y.clamp(half.y, h - half.y);
  }

  // re-derives details once per frame after edits, noting what came and went.
  void _refreshDetails() {
    if (_detailsRevision == town.revision) return;
    final next = Details(town);
    for (final k in next.byKey.keys) {
      if (!details.byKey.containsKey(k)) _born[k] = clock;
      _dying.remove(k);
    }
    for (final e in details.byKey.entries) {
      if (!next.byKey.containsKey(e.key)) _dying[e.key] = (e.value, clock);
    }
    _born.removeWhere((k, _) => !next.byKey.containsKey(k));
    details = next;
    _detailsRevision = town.revision;
    _sceneDirty = true;
  }

  @override
  void update(double dt) {
    if (!_ready) return;
    clock += dt;
    _refreshDetails();
    final before = _born.length;
    _born.removeWhere((_, t) => clock - t >= fadeTime);
    if (_born.length != before) _sceneDirty = true;
    _dying.removeWhere((_, e) => clock - e.$2 >= fadeTime);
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
    if (_sceneDirty) {
      _scene?.dispose();
      _scene = recordScene(town, atlas, details, _born.keys.toSet());
      _sceneDirty = false;
    }
    canvas.drawPicture(_scene!);
    _drawFading(canvas);
    _drawTarget(canvas);
    canvas.restore();
  }

  // details that just appeared pop up; ones that just went fade away.
  void _drawFading(ui.Canvas canvas) {
    void draw(Detail d, double alpha, double scale) {
      final ax = d.x * cellPixels + 6.0, ay = (d.y + 1) * cellPixels * 1.0;
      canvas.save();
      canvas.translate(ax, ay);
      canvas.scale(scale);
      canvas.translate(-ax, -ay);
      canvas.saveLayer(
        ui.Rect.fromLTWH(ax - 30, ay - 100, 60, 112),
        ui.Paint()..color = ui.Color.fromRGBO(0, 0, 0, alpha.clamp(0, 1)),
      );
      drawDetail(canvas, atlas, town, d);
      canvas.restore();
      canvas.restore();
    }

    for (final e in _born.entries) {
      final d = details.byKey[e.key];
      if (d == null) continue;
      final p = ((clock - e.value) / fadeTime).clamp(0.0, 1.0);
      // ease out with a little overshoot.
      final q = p - 1, back = 1 + 2.2 * q * q * q + 1.2 * q * q;
      draw(d, p * 2, .4 + .6 * back);
    }
    for (final (d, t) in _dying.values) {
      draw(d, 1 - (clock - t) / fadeTime, 1);
    }
  }

  // a faint outline on the roof or ground cell under the pointer.
  void _drawTarget(ui.Canvas canvas) {
    final s = hover;
    if (s == null) return;
    final w = toWorld(s), hit = town.pick(w.x, w.y);
    if (hit == null) return;
    const c = cellPixels * 1.0;
    final top =
        (hit.y - hit.level) * c - (hit.level > 0 ? town.lift(hit.x, hit.y) : 0);
    canvas.drawRect(
      ui.Rect.fromLTWH(hit.x * c + .5, top + .5, c - 1, c - 1),
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const ui.Color(0x99fff6dc),
    );
  }
}
