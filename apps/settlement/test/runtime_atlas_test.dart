import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('atlas source rectangles retain native terrain, props, icons and integer zoom pixels', () async {
    final definition = jsonDecode(
      File('assets/manifest.json').readAsStringSync(),
    )['runtime_atlas'];
    Future<ui.Image> load(String path) async {
      final codec = await ui.instantiateImageCodec(
        File(path).readAsBytesSync(),
      );
      final image = (await codec.getNextFrame()).image;
      codec.dispose();
      return image;
    }

    final sheet = await load('assets/${definition['file']}'),
        originals = <ui.Image>[],
        packed = <Sprite>[];
    for (final name in [
      'grass0',
      'road12',
      'food-r20-c019',
      'frontier-r33-c017',
      'clear',
    ]) {
      originals.add(await load('assets/images/$name.png'));
      final r = List<int>.from(definition['frames'][name]);
      packed.add(
        Sprite(
          sheet,
          srcPosition: Vector2(r[0].toDouble(), r[1].toDouble()),
          srcSize: Vector2(r[2].toDouble(), r[3].toDouble()),
        ),
      );
    }
    Future<List<int>> pixels(List<Sprite> sprites, int zoom, double pan) async {
      final recorder = ui.PictureRecorder(), canvas = ui.Canvas(recorder);
      canvas.translate(pan, pan);
      canvas.scale(zoom.toDouble());
      for (var i = 0; i < sprites.length; i++) {
        sprites[i].render(
          canvas,
          position: Vector2(i * 16.0, 0),
          size: Vector2.all(12),
          overridePaint: ui.Paint()
            ..filterQuality = ui.FilterQuality.none
            ..isAntiAlias = false
            ..colorFilter = zoom == 1
                ? null
                : const ui.ColorFilter.mode(
                    ui.Color(0xffc4b095),
                    ui.BlendMode.srcIn,
                  ),
        );
      }
      final picture = recorder.endRecording(),
          image = await picture.toImage(sprites.length * 16 * zoom, 16 * zoom),
          data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      picture.dispose();
      return data!.buffer.asUint8List().toList();
    }

    for (final zoom in [1, 2, 4]) {
      for (final pan in [0.0, .25, .5, .75]) {
        expect(
          await pixels(packed, zoom, pan),
          await pixels(originals.map(Sprite.new).toList(), zoom, pan),
          reason: 'native $zoom× rendering at $pan pixel camera offset',
        );
      }
    }
    sheet.dispose();
    for (final image in originals) {
      image.dispose();
    }
  });
}
