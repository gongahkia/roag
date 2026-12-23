import 'dart:convert';
import 'dart:math' show sqrt;
import 'dart:ui';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

/// 12px tiles packed by tool/sprites.py from the Urizen sheet.
class SpriteAtlas {
  SpriteAtlas(this.image, this.frames, this.tile);

  final Image image;
  final Map<String, Rect> frames;
  final double tile;

  static Map<String, Rect> parseFrames(String json) {
    final meta = jsonDecode(json) as Map<String, dynamic>;
    final tile = (meta['tile'] as num).toDouble();
    return {
      for (final e in (meta['frames'] as Map<String, dynamic>).entries)
        e.key: Rect.fromLTWH(
          (e.value[0] as num).toDouble(),
          (e.value[1] as num).toDouble(),
          tile,
          tile,
        ),
    };
  }

  static Future<SpriteAtlas> load([AssetBundle? bundle]) async {
    final assets = bundle ?? rootBundle;
    final json = await assets.loadString('assets/sprites/atlas.json');
    final bytes = await assets.load('assets/sprites/atlas.png');
    final codec = await instantiateImageCodec(bytes.buffer.asUint8List());
    final image = (await codec.getNextFrame()).image;
    final tile = ((jsonDecode(json) as Map)['tile'] as num).toDouble();
    return SpriteAtlas(image, parseFrames(json), tile);
  }

  Rect operator [](String name) =>
      frames[name] ?? (throw ArgumentError('Unknown sprite: $name'));

  Image? _outlines;
  final _outlineAt = <String, Rect>{};

  /// a sheet of every sprite's 1px dark outline, each two pixels larger than
  /// its tile, and where [name]'s is on it. Drawn once, on first use.
  (Image, Rect) outline(String name) {
    final size = tile + 2, across = sqrt(frames.length).ceil();
    if (_outlines == null) {
      final recorder = PictureRecorder(), canvas = Canvas(recorder);
      var k = 0;
      for (final MapEntry(:key, value: src) in frames.entries) {
        final at = Rect.fromLTWH(
          (k % across) * size,
          (k ~/ across) * size,
          size,
          size,
        );
        _outlineAt[key] = at;
        k++;
        drawOutline(canvas, src, at.deflate(1), outlinePaint(1));
      }
      final picture = recorder.endRecording(), side = (across * size).ceil();
      _outlines = picture.toImageSync(side, side);
      picture.dispose();
    }
    this[name]; // an unknown name fails here, as it does everywhere else
    return (_outlines!, _outlineAt[name]!);
  }

  static Paint outlinePaint(double alpha) => Paint()
    ..filterQuality = FilterQuality.none
    ..colorFilter = ColorFilter.mode(
      Color.fromRGBO(27, 23, 22, .75 * alpha),
      BlendMode.srcIn,
    );

  /// a 1px dark outline of [src], so small figures read against any ground.
  void drawOutline(Canvas canvas, Rect src, Rect dst, Paint paint) {
    for (final o in const [
      Offset(1, 0),
      Offset(-1, 0),
      Offset(0, 1),
      Offset(0, -1),
    ]) {
      canvas.drawImageRect(image, src, dst.shift(o), paint);
    }
  }

  /// draws [name] into [dst], optionally tinted (multiplied) by [tint].
  void draw(Canvas canvas, String name, Rect dst, {Color? tint, Paint? paint}) {
    final p = paint ?? Paint()
      ..filterQuality = FilterQuality.none;
    if (tint != null) {
      p.colorFilter = ColorFilter.mode(tint, BlendMode.modulate);
    }
    canvas.drawImageRect(image, this[name], dst, p);
  }
}
