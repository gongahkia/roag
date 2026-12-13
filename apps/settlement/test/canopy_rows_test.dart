import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/canopy_rows.dart';
import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const oak = Lot(scenery: Scenery.oak);
  final scene = Landscape(202, 6, 2, [
    oak,
    oak,
    const Lot(cottage: 0),
    oak,
    const Lot(place: Place.hall),
    oak,
    oak,
    oak,
    oak,
    oak,
    oak,
    oak,
  ]);

  test('tree rows stop at buildings and actors, and expire with the view or season', () {
    final rows = CanopyRows();
    final cells = scene.cells.toList();
    final recorder = PictureRecorder(), canvas = Canvas(recorder);
    final drawn = <Cell>[];
    int draw(int start) =>
        rows.draw(canvas, scene, start, (_, cell) => drawn.add(cell));
    rows.prepare(cells, Season.spring);
    expect(draw(0), 1);
    expect(draw(3), 3);
    expect(draw(5), 5);
    expect(draw(6), 11);
    expect(drawn, [
      for (final cell in cells)
        if (scene.at(cell).scenery == Scenery.oak) cell,
    ]);
    drawn.clear();
    rows.prepare(cells, Season.spring);
    expect(draw(0), 1);
    expect(draw(5), 5);
    expect(drawn, isEmpty);
    rows.prepare(cells, Season.winter);
    expect(draw(0), 1);
    expect(drawn, cells.take(2));
    rows.prepare(cells.skip(5).toList(), Season.winter);
    expect(draw(0), 0);
    expect(drawn.last, cells[5]);
    rows.clear();
    recorder.endRecording().dispose();
  });

  test(
    'replaying atlas trees leaves every pixel and the street draw order intact',
    () async {
      final atlas = jsonDecode(
        File('assets/manifest.json').readAsStringSync(),
      )['runtime_atlas'];
      final codec = await instantiateImageCodec(
        File('assets/${atlas['file']}').readAsBytesSync(),
      );
      final image = (await codec.getNextFrame()).image;
      codec.dispose();
      addTearDown(image.dispose);
      final sources = <Rect>[];
      for (final name in ['oak', 'oak-winter', 'habitat-palm-a', 'spruce']) {
        final rect = List<int>.from(atlas['frames'][name]);
        sources.add(
          Rect.fromLTWH(
            rect[0].toDouble(),
            rect[1].toDouble(),
            rect[2].toDouble(),
            rect[3].toDouble(),
          ),
        );
      }
      final trees = CanopyRows();
      addTearDown(trees.clear);
      final cells = scene.cells.toList();
      final paint = Paint()
        ..filterQuality = FilterQuality.none
        ..isAntiAlias = false
        ..colorFilter = const ColorFilter.mode(
          Color(0xffad874f),
          BlendMode.srcIn,
        );
      void tree(Canvas layer, Cell cell) {
        layer.drawImageRect(
          image,
          sources[(cell.x + cell.y) % sources.length],
          Rect.fromLTWH(cell.x * 12.0, cell.y * 12.0, 12, 12),
          paint,
        );
      }

      Future<List<int>> pixels(
        int zoom,
        double offset, {
        required bool cached,
      }) async {
        final recorder = PictureRecorder(), layer = Canvas(recorder);
        layer.translate(offset, -offset);
        layer.scale(zoom.toDouble());
        // An actor steps in front of the first row and behind the second.
        for (var i = 0; i < cells.length; i++) {
          final cell = cells[i];
          if (i == 6) {
            layer.drawRect(
              const Rect.fromLTWH(2, 8, 68, 9),
              Paint()..color = const Color(0xfff7c654),
            );
          }
          if (scene.at(cell).scenery != Scenery.oak) {
            layer.drawRect(
              Rect.fromLTWH(cell.x * 12.0 - 4, 0, 20, 12),
              Paint()..color = const Color(0xffa6c8af),
            );
          } else if (cached) {
            i = trees.draw(layer, scene, i, tree);
          } else {
            tree(layer, cell);
          }
        }
        final picture = recorder.endRecording();
        final rendered = await picture.toImage(72 * zoom, 24 * zoom);
        picture.dispose();
        final bytes = await rendered.toByteData(
          format: ImageByteFormat.rawRgba,
        );
        rendered.dispose();
        return bytes!.buffer.asUint8List();
      }

      trees.prepare(cells, Season.autumn);
      for (final zoom in [1, 2]) {
        for (final offset in [0.0, .25, .5, .75]) {
          expect(
            await pixels(zoom, offset, cached: true),
            await pixels(zoom, offset, cached: false),
            reason: 'zoom $zoom offset $offset',
          );
        }
      }
    },
  );
}
