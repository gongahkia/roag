import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/architecture.dart';
import 'package:roag/details.dart';
import 'package:roag/landmarks.dart';
import 'package:roag/scene.dart';
import 'package:roag/seasons.dart';
import 'package:roag/sprites.dart';
import 'package:roag/terrain.dart';
import 'package:roag/town.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Terrain t;
  setUp(() {
    t = Terrain(36, width: 16, height: 16);
    t.ground.fillRange(0, t.ground.length, Ground.meadow);
  });

  Town build(List<String> rows, {bool reverse = false}) {
    final town = Town(t);
    final cells = [
      for (final (y, row) in rows.indexed)
        for (final x in List.generate(row.length, (i) => i))
          (x, y, int.parse(row[x])),
    ];
    for (final (x, y, h) in reverse ? cells.reversed : cells) {
      for (var k = 0; k < h; k++) {
        expect(town.raise(x, y), isTrue);
      }
    }
    return town;
  }

  test(
    'complete footprints rotate and share one palette in either build order',
    () {
      for (final (form, rows) in [
        (BuildingForm.corner, ['2222', '2000', '2000']),
        (BuildingForm.court, ['1111', '1001', '1001']),
        (BuildingForm.cloister, ['1111', '1001', '1111']),
        (BuildingForm.manor, ['222', '222']),
        (BuildingForm.hall, ['333', '333', '333']),
        (BuildingForm.terraces, ['1234', '1234']),
        (BuildingForm.castle, ['5336', '3003', '3333']),
      ]) {
        var shape = rows;
        for (var turn = 0; turn < 4; turn++) {
          final a = TownLayout(build(shape)),
              b = TownLayout(build(shape, reverse: true));
          expect(a.complexes.keys.toSet(), a.town.storeys.keys.toSet());
          expect(a.complexes.values.toSet().single.form, form);
          expect(a.houses.values.map((h) => h.colour).toSet(), hasLength(1));
          expect(b.complexes.values.toSet().single.form, form);
          expect(b.houses.values.first.colour, a.houses.values.first.colour);
          shape = List.generate(
            shape.first.length,
            (x) => shape.reversed.map((s) => s[x]).join(),
          );
        }
      }
    },
  );

  test('stairs plant only the lower roofs and split on a height edit', () {
    final town = build(['333', '222', '111']);
    final d = Details(town);
    expect(
      d.layout.houses.values.where((h) => h.roof == Roof.garden),
      hasLength(6),
    );
    expect(d.items.where((d) => d.kind == Kind.chimney), isEmpty);
    town.raise(1, 1);
    expect(TownLayout(town).complexes, isEmpty);
    town.lower(1, 1);
    expect(TownLayout(town).complexes.length, 9);
    expect(TownLayout(build(['111', '110', '010'])).complexes, isEmpty);
    expect(TownLayout(build(['222', '111'])).complexes, isEmpty);
  });

  test('cloisters keep garden paths, squares and independent interiors', () {
    final court = Details(build(['1111', '1001', '1001', '1111']));
    expect(court.gardens, isNotEmpty);
    expect(court.gardens.intersection(court.paths.keys.toSet()), isEmpty);
    final town = build(['11111', '10001', '10001', '10001', '11111']);
    final d = Details(town);
    expect(d.spaces.values.where((s) => s == Kind.square), hasLength(9));
    expect(d.gardens.intersection(d.spaces.keys.toSet()), isEmpty);
    town.raise(2, 2);
    final layout = TownLayout(town);
    expect(layout.complexes, hasLength(16));
    expect(layout.complexes, isNot(contains(t.index(2, 2))));
  });

  test('a keep links flags and battlements without filling the centre', () {
    final town = build(['5336', '3003', '3003', '6335']);
    final d = Details(town);
    expect(d.layout.landmarks, hasLength(12));
    expect(d.layout.landmarks.values, everyElement(Landmark.castle));
    expect(d.layout.complexes, isNot(contains(t.index(1, 1))));
    town.lower(0, 1);
    expect(TownLayout(town).complexes, isEmpty);
    expect(Details(town).layout.landmarks[0], Landmark.castle);
  });

  test('canal houses leave the water open and split roofs at stilts', () {
    for (final y in [1, 2]) {
      t.ground[t.index(1, y)] = Ground.lake;
    }
    final d = Details(build(['111', '101', '101']));
    expect(d.layout.complexes.values.toSet().single.form, BuildingForm.canal);
    expect(d.jetties, isNotEmpty);
    expect(d.jetties.keys.any(d.town.storeys.containsKey), isFalse);
    t.ground[0] = Ground.shallows;
    final afloat = Details(build(['111', '101', '101']));
    expect(afloat.layout.landmarks[0], Landmark.boathouse);
    expect(afloat.layout.houses[0]!.span, 1);
    expect(afloat.layout.houses[1]!.span, 2);
    expect(afloat.town.lift(0, 0), Town.stiltLift);
  });

  test(
    'larger rectangles join bounded roofs without holes on the seams',
    () async {
      final atlas = await SpriteAtlas.load();
      addTearDown(atlas.image.dispose);
      for (final land in Landscape.values) {
        t = Terrain(36, width: 16, height: 16, landscape: land);
        t.ground.fillRange(0, t.ground.length, Ground.meadow);
        t.props.clear();
        final town = build(List.filled(6, '111111111'));
        final d = Details(town);
        final plans = d.layout.complexes.values.toSet();
        expect(plans, hasLength(4));
        expect(plans.every((p) => p.width <= 5 && p.depth <= 5), isTrue);
        expect(d.layout.complexes, hasLength(54));
        final season = Seasons(16.3, land);
        final scene = recordScene(
          town,
          atlas,
          d,
          items: const [],
          look: PlantLook(season, t.seed),
          snow: season.snow,
        );
        addTearDown(scene.dispose);
        for (var y = 1; y < 6; y++) {
          final r = PictureRecorder();
          Canvas(r)
            ..translate(0, -(y - 1) * 12.0)
            ..drawPicture(scene.rows[y]!);
          final p = r.endRecording();
          final image = await p.toImage(108, 12);
          final bytes = (await image.toByteData())!.buffer.asUint8List();
          image.dispose();
          p.dispose();
          expect(
            [for (var i = 3; i < bytes.length; i += 4) bytes[i]],
            everyElement(255),
            reason: '${land.name} row $y',
          );
        }
      }
    },
  );
}
