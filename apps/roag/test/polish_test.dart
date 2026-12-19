import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/detail_art.dart';
import 'package:roag/details.dart';
import 'package:roag/scene.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';
import 'package:roag/weather.dart';

Future<List<int>> pixels(void Function(Canvas) draw) async {
  final recorder = PictureRecorder();
  draw(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(120, 120);
  final data = await image.toByteData();
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final terrain = Terrain(1);
  final art = WeatherArt(terrain);
  late SpriteAtlas atlas;
  setUpAll(() async => atlas = await SpriteAtlas.load());
  tearDownAll(() => atlas.image.dispose());

  test(
    'water glints, smoke and hawks move and disappear at zero strength',
    () async {
      final ocean = terrain.ground.indexOf(Ground.deep);
      final view = Rect.fromLTWH(
        (ocean % terrain.width) * 12.0,
        (ocean ~/ terrain.width) * 12.0,
        120,
        120,
      );
      Future<List<int>> glints(double time, double amount) => pixels((canvas) {
        canvas.translate(-view.left, -view.top);
        art.shimmer(canvas, view, time, amount);
      });
      Future<List<int>> smoke(double time, double amount) => pixels(
        (canvas) => art.smoke(
          canvas,
          const Offset(50, 60),
          time,
          Color.fromRGBO(128, 145, 153, amount),
        ),
      );
      Future<List<int>> hawks(double time, double amount) => pixels((canvas) {
        canvas.scale(.2);
        canvas.translate(-500, -300);
        art.hawks(
          canvas,
          atlas,
          const Rect.fromLTWH(500, 300, 600, 600),
          time,
          amount,
        );
      });
      for (final draw in [glints, smoke, hawks]) {
        final visible = await draw(16, 1);
        expect(visible.any((v) => v != 0), isTrue);
        expect(visible, isNot(await draw(16.5, 1)));
        expect((await draw(16, 0)).every((v) => v == 0), isTrue);
      }
    },
  );

  test(
    'edited blocks settle on their cell and shrink away after removal',
    () async {
      final town = Town(terrain)..raise(63, 48);
      final layout = TownLayout(town);
      final building = BlockMotion(63, 48, 0, true);
      final removing = BlockMotion(63, 48, 0, false);
      Future<List<int>> frame(BlockMotion motion, double t) => pixels((canvas) {
        canvas.translate(50 - 63 * 12, 60 - 48 * 12);
        motion.draw(canvas, atlas, town, layout, t, 0);
      });
      final settled = await frame(building, BlockMotion.duration);
      expect(await frame(building, 0), isNot(settled));
      expect(await frame(building, .5), settled);
      expect(town.lower(63, 48), isTrue);
      expect((await frame(removing, .12)).any((v) => v != 0), isTrue);
      expect((await frame(removing, .24)).every((v) => v == 0), isTrue);
      expect(town.storeys, isEmpty);
    },
  );

  test('smoke starts at the chimney cap and respects the roof height', () {
    final town = Town(terrain)..raise(63, 48);
    final tip = chimneyTop(town, Detail(Kind.chimney, 63, 48, variant: 1));
    expect(tip.dy, 47 * 12 - 3);
    expect(tip.dx, inInclusiveRange(63 * 12 + 4, 63 * 12 + 9));
  });
}
