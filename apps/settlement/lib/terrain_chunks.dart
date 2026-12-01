import 'dart:math' as math;
import 'dart:ui';

import 'model.dart';
import 'biome_transitions.dart';

class _TerrainChunk {
  final Rect area;
  final List<Object?> dependencies;
  final Image image;
  int validatedScene = -1;
  int revision = -1;
  _TerrainChunk(this.area, this.dependencies, this.image);
}

// native-resolution, opaque patches; one current map, no retained scene history.
class TerrainChunks {
  static const span = 16, byteLimit = 16 * 1024 * 1024;
  final Map<(int, int), _TerrainChunk> _chunks = {};
  final biomeTransitions = BiomeTransitions();
  Object? _season;
  Color? _background;
  int? _seed;
  Landscape? _world;
  int _worldEpoch = 0;
  int builds = 0, hits = 0;
  int get pixelBytes =>
      _chunks.values.fold(0, (n, c) => n + c.image.width * c.image.height * 4);
  final _paint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  bool draw(
    Canvas canvas,
    Landscape scene,
    Object season, {
    Rect? visible,
    required Color background,
    required void Function(Canvas, Iterable<Cell>) paintCells,
  }) {
    if (scene.width * scene.height * 12 * 12 * 4 > byteLimit) {
      clear();
      biomeTransitions.prepare(scene);
      return false;
    }
    if (_season != season || _seed != scene.seed || _background != background) {
      clear();
      _season = season;
      _seed = scene.seed;
      _background = background;
    }
    biomeTransitions.prepare(scene);
    if (!identical(_world, scene)) {
      _worldEpoch++;
      final bounds = Rect.fromLTWH(
        scene.left * 12.0,
        scene.top * 12.0,
        scene.width * 12.0,
        scene.height * 12.0,
      );
      for (final key
          in _chunks.keys
              .where((k) => !_chunks[k]!.area.overlaps(bounds))
              .toList()) {
        _chunks.remove(key)!.image.dispose();
      }
      _world = scene;
    }
    final view =
        visible ??
        Rect.fromLTWH(
          scene.left * 12.0,
          scene.top * 12.0,
          scene.width * 12.0,
          scene.height * 12.0,
        );
    for (
      var cy = (scene.top / span).floor();
      cy < (scene.bottom / span).ceil();
      cy++
    ) {
      for (
        var cx = (scene.left / span).floor();
        cx < (scene.right / span).ceil();
        cx++
      ) {
        final key = (cx, cy);

        final left = math.max(scene.left, cx * span),
            top = math.max(scene.top, cy * span);
        final right = math.min(scene.right, (cx + 1) * span),
            bottom = math.min(scene.bottom, (cy + 1) * span);
        final area = Rect.fromLTRB(
          left * 12.0,
          top * 12.0,
          right * 12.0,
          bottom * 12.0,
        );
        if (!area.overlaps(view)) continue;
        var chunk = _chunks[key];
        if (chunk != null &&
            chunk.area == area &&
            chunk.validatedScene == _worldEpoch &&
            chunk.revision == scene.connectivityRevision) {
          hits++;
          canvas.drawImage(chunk.image, area.topLeft, _paint);
          continue;
        }
        final cells = <Cell>[], dependencies = <Object?>[];
        for (var y = top - 1; y <= bottom; y++) {
          for (var x = left - 1; x <= right; x++) {
            final c = Cell(x, y);
            if (!scene.contains(c)) {
              dependencies.add(null);
              continue;
            }
            cells.add(c);
            final lot = scene.at(c);
            dependencies.add((
              lot,
              scene.biomeAt(c),
              biomeTransitions.at(c, lot.terrain),
              scene.oceanWater.contains(c),
              scene.activePaths.contains(c),
              scene.roadCell(c),
              lot.path ? scene.roadMask(c) : -1,
              lot.cottage != null || lot.place != null ? scene.access(c) : null,
            ));
          }
        }
        var same =
            chunk != null &&
            chunk.area == area &&
            chunk.dependencies.length == dependencies.length;
        if (same) {
          for (var i = 0; i < dependencies.length; i++) {
            if (chunk.dependencies[i] != dependencies[i]) {
              same = false;
              break;
            }
          }
        }
        if (!same) {
          chunk?.image.dispose();
          final recorder = PictureRecorder(),
              patch = Canvas(recorder)..translate(-area.left, -area.top);
          patch.clipRect(area, doAntiAlias: false);
          patch.drawRect(area, Paint()..color = background);
          paintCells(patch, cells);
          final picture = recorder.endRecording(),
              image = picture.toImageSync(
                area.width.toInt(),
                area.height.toInt(),
              );
          picture.dispose();
          chunk = _TerrainChunk(area, dependencies, image);
          _chunks[key] = chunk;
          builds++;
        } else {
          hits++;
        }
        chunk!.validatedScene = _worldEpoch;
        chunk.revision = scene.connectivityRevision;
        canvas.drawImage(chunk.image, area.topLeft, _paint);
      }
    }
    return true;
  }

  bool drawTile(Canvas canvas, Cell cell, Rect destination, Paint paint) {
    final chunk = _chunks[((cell.x / span).floor(), (cell.y / span).floor())];
    if (chunk == null) return false;
    canvas.drawImageRect(
      chunk.image,
      Rect.fromLTWH(
        cell.x * 12 - chunk.area.left,
        cell.y * 12 - chunk.area.top,
        12,
        12,
      ),
      destination,
      paint,
    );
    return true;
  }

  void clear() {
    for (final c in _chunks.values) {
      c.image.dispose();
    }
    _chunks.clear();
    biomeTransitions.clear();
    _season = null;
    _seed = null;
    _world = null;
    _background = null;
  }
}
