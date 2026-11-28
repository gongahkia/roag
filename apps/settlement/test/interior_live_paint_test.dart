import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/interior_view.dart';
import 'package:roag_settlement/model.dart';

void main() {
  for (final (name, before, after, prefix) in [
    (
      'care bottles track live serving stock',
      const InteriorPlan(InteriorKind.building, place: Place.apothecary),
      const InteriorPlan(
        InteriorKind.building,
        place: Place.apothecary,
        serviceStock: 4,
      ),
      'specialist-r04-',
    ),
    (
      'festival plantings change with the live season',
      const InteriorPlan(
        InteriorKind.building,
        place: Place.festivalGarden,
        season: Season.spring,
      ),
      const InteriorPlan(
        InteriorKind.building,
        place: Place.festivalGarden,
        season: Season.summer,
      ),
      'festival-',
    ),
    (
      'attended festival lights appear in an already open room',
      const InteriorPlan(InteriorKind.building, place: Place.festivalGarden),
      const InteriorPlan(
        InteriorKind.building,
        place: Place.festivalGarden,
        celebrating: true,
      ),
      'festival-',
    ),
  ]) {
    testWidgets(name, (tester) async {
      final art = await tester.runAsync(() async {
        final result = <String, Sprite>{};
        for (final sprite in InteriorPlan.sprites.where(
          (s) => s.startsWith(prefix),
        )) {
          final codec = await ui.instantiateImageCodec(
            File('assets/images/$sprite.png').readAsBytesSync(),
          );
          result[sprite] = Sprite((await codec.getNextFrame()).image);
          codec.dispose();
        }
        return result;
      });
      final key = GlobalKey();
      Future<void> show(InteriorPlan plan) => tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RepaintBoundary(
              key: key,
              child: SizedBox(
                width: 132,
                height: 108,
                child: CustomPaint(painter: InteriorPainter(plan, art!, 1)),
              ),
            ),
          ),
        ),
      );
      Future<List<int>> pixels() async => (await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        image.dispose();
        return data!.buffer.asUint8List().toList();
      }))!;
      await show(before);
      final initial = await pixels();
      await show(after);
      expect(await pixels(), isNot(orderedEquals(initial)));
      await tester.pumpWidget(const SizedBox());
      for (final sprite in art!.values) {
        sprite.image.dispose();
      }
    });
  }
}
