import 'dart:math' as math;
import 'dart:ui';

// one viewport-sized nearest-neighbour raster; simulation and native scene stay authoritative.
class TerrainViewCache {
  static const byteLimit = 32 * 1024 * 1024;
  Image? _image;
  Object? _source;
  Rect? _area;
  Offset? _origin;
  (Object, Offset, Rect, int)? _candidate;
  int _quietFrames = 0, _scale = 1;
  int hits = 0, builds = 0;
  int get pixelBytes => (_image?.width ?? 0) * (_image?.height ?? 0) * 4;
  final Paint _paint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  bool draw(
    Canvas canvas,
    Image source,
    Offset origin,
    Rect visible,
    int scale, {
    required bool allowBuild,
  }) {
    return drawScene(
      canvas,
      source,
      origin & Size(source.width.toDouble(), source.height.toDouble()),
      visible,
      scale,
      allowBuild: allowBuild,
      paint: (layer, _) => layer.drawImage(source, origin, _paint),
    );
  }

  bool drawScene(
    Canvas canvas,
    Object source,
    Rect bounds,
    Rect visible,
    int scale, {
    required bool allowBuild,
    required void Function(Canvas, Rect) paint,
  }) {
    final origin = bounds.topLeft;
    final needed = visible.intersect(bounds);
    if (needed.isEmpty || scale < 2 || scale > 24) return false;
    final candidate = (source, origin, visible, scale);
    if (_candidate == candidate && allowBuild) {
      _quietFrames++;
    } else {
      _candidate = candidate;
      _quietFrames = 0;
    }
    var covered =
        _source == source &&
        _origin == origin &&
        _area != null &&
        _area!.left <= needed.left &&
        _area!.top <= needed.top &&
        _area!.right >= needed.right &&
        _area!.bottom >= needed.bottom;
    if ((!covered || _scale != scale) && allowBuild && _quietFrames >= 2) {
      const margin = 24.0;
      final left = math.max(0, (needed.left - origin.dx - margin).floor()),
          top = math.max(0, (needed.top - origin.dy - margin).floor());
      final right = math.min(
            bounds.width.toInt(),
            (needed.right - origin.dx + margin).ceil(),
          ),
          bottom = math.min(
            bounds.height.toInt(),
            (needed.bottom - origin.dy + margin).ceil(),
          );
      final width = right - left, height = bottom - top;
      if (width > 0 &&
          height > 0 &&
          width * height * scale * scale * 4 <= byteLimit &&
          width * scale <= 8192 &&
          height * scale <= 8192) {
        final recorder = PictureRecorder(),
            layer = Canvas(recorder)..scale(scale.toDouble());
        layer.translate(-origin.dx - left, -origin.dy - top);
        final area = Rect.fromLTWH(
          origin.dx + left,
          origin.dy + top,
          width.toDouble(),
          height.toDouble(),
        );
        paint(layer, area);
        final picture = recorder.endRecording(),
            image = picture.toImageSync(width * scale, height * scale);
        picture.dispose();
        _image?.dispose();
        _image = image;
        _source = source;
        _origin = origin;
        _scale = scale;
        _area = Rect.fromLTWH(
          origin.dx + left,
          origin.dy + top,
          width.toDouble(),
          height.toDouble(),
        );
        builds++;
        covered = true;
      }
    }
    if (!covered) return false;
    hits++;
    canvas.save();
    canvas.scale(1 / _scale);
    canvas.drawImage(_image!, _area!.topLeft * _scale.toDouble(), _paint);
    canvas.restore();
    return true;
  }

  void clear() {
    _image?.dispose();
    _image = null;
    _source = null;
    _origin = null;
    _area = null;
    _candidate = null;
    _quietFrames = 0;
  }
}
