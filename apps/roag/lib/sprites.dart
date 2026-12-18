import 'dart:convert';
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
