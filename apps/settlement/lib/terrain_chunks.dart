import 'dart:math' as math;
import 'dart:ui';

import 'model.dart';

class _TerrainChunk {
  final Rect area;
  final List<Object?> dependencies;
  final Image image;
  _TerrainChunk(this.area, this.dependencies, this.image);
}

// native-resolution, opaque patches; one current map, no retained scene history.
class TerrainChunks {
  static const span = 16, byteLimit = 16 * 1024 * 1024;
  final Map<(int, int), _TerrainChunk> _chunks = {};
  Object? _season;
  Color? _background;
  int? _seed;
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
    required Color background,
    required void Function(Canvas, Iterable<Cell>) paintCells,
  }) {
    if (scene.width * scene.height * 12 * 12 * 4 > byteLimit) {
      clear();
      return false;
    }
    if (_season != season || _seed != scene.seed || _background != background) {
      clear();
      _season = season;
      _seed = scene.seed;
      _background = background;
    }
    final used = <(int, int)>{};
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
        used.add(key);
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
              scene.oceanWater.contains(c),
              scene.activePaths.contains(c),
              scene.roadCell(c),
              lot.path ? scene.roadMask(c) : -1,
              lot.cottage != null || lot.place != null ? scene.access(c) : null,
            ));
          }
        }
        var chunk = _chunks[key];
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
        canvas.drawImage(chunk!.image, area.topLeft, _paint);
      }
    }
    for (final key in _chunks.keys.where((k) => !used.contains(k)).toList()) {
      _chunks.remove(key)!.image.dispose();
    }
    return true;
  }

  void clear() {
    for (final c in _chunks.values) {
      c.image.dispose();
    }
    _chunks.clear();
    _season = null;
    _seed = null;
    _background = null;
  }
}
