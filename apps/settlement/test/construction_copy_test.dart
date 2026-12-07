import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/rules.dart';

void main() {
  test('copied road clears woodland and uses a surveyed cut through rock', () {
    var world = Landscape.create(202);
    const source = Cell(5, 15), wood = Cell(8, 15), rock = Cell(9, 15);
    world = world
        .replace(wood, const Lot(terrain: Terrain.forest, scenery: Scenery.oak))
        .replace(rock, const Lot(terrain: Terrain.rock))
        .replace(const Cell(10, 15), const Lot());
    final session = LandscapeSession(world)..mountainCrew = (_) => true;
    final money = session.money;
    session.beginStroke(Tool.path, source, copying: true);
    session.stroke!.paintTo(const Cell(10, 15));
    expect(session.stroke!.firstInvalid, isNull);
    expect(session.finishStroke(), isTrue);
    expect(session.world.at(wood).terrain, Terrain.ground);
    expect(session.world.at(wood).path, isTrue);
    expect(session.world.at(rock).road, RoadKind.mountainCut);
    expect(session.money, money - 1000 - Rules.cost(Tool.mountainCut.name));
  });

  test('dragging a bridge sideways stages only complete parallel spans', () {
    const width = 12, height = 10, middle = height ~/ 2;
    final world = Landscape(202, width, height, [
      for (var y = 0; y < height; y++)
        for (var x = 0; x < width; x++)
          Lot(
            terrain: x == 5 || x == 6 ? Terrain.water : Terrain.ground,
            path: y == middle && x < 5,
          ),
    ]);
    final session = LandscapeSession(world);
    session.beginStroke(Tool.bridge, const Cell(4, middle));
    session.stroke!.paintTo(const Cell(7, middle));
    expect(session.finishStroke(), isTrue);
    final start = session.money;
    const template = Cell(5, middle);
    expect(copyTileTool(session.world.at(template)), Tool.bridge);
    session.beginStroke(Tool.bridge, template, copying: true);
    session.stroke!.paintTo(const Cell(5, middle + 2));
    expect(session.world.completeBridgeCells, hasLength(2));
    expect(session.stroke!.staged.completeBridgeCells, hasLength(6));
    expect(session.finishStroke(), isTrue);
    expect(session.money, start - 4 * Rules.cost('bridge'));
    expect(session.world.completeBridgeCells, hasLength(6));
  });

  test(
    'copy strokes charge only for placed cells and allocate new buildings',
    () {
      final s = LandscapeSession(Landscape.create(202));
      void place(Tool tool, Cell cell) {
        s.beginStroke(tool, cell);
        expect(s.finishStroke(), isTrue);
      }

      const road = Cell(5, 15);
      place(Tool.stoneRoad, road);
      expect(copyTileTool(s.world.at(road)), Tool.stoneRoad);
      s.beginStroke(Tool.stoneRoad, road, copying: true);
      s.stroke!.paintTo(const Cell(9, 15));
      expect(s.stroke!.changed, hasLength(4));
      expect(s.stroke!.changed, isNot(contains(road)));
      expect(s.finishStroke(), isTrue);

      const source = Cell(2, 14);
      place(Tool.chimneyCottage, source);
      final old = s.world.at(source), money = s.money;
      final tool = copyTileTool(old)!;
      expect(tool, Tool.chimneyCottage);
      s.beginStroke(tool, source, copying: true);
      s.stroke!.paintTo(const Cell(5, 14));
      s.stroke!.paintTo(source);
      expect(s.money, money);
      expect(s.stroke!.firstInvalid, isNull);
      expect(s.finishStroke(), isTrue);
      expect(s.money, money - 3 * Rules.cost(tool.name));
      expect(s.world.at(source).cottageId, old.cottageId);
      expect(s.world.cottages.keys.toSet(), hasLength(4));
      expect(s.world.at(const Cell(5, 14)).cottage, old.cottage);

      const park = Cell(4, 16);
      place(Tool.green, park);
      final beforeCancel = s.world.encode(), beforeMoney = s.money;
      s.beginStroke(copyTileTool(s.world.at(park))!, park, copying: true);
      s.stroke!.paintTo(const Cell(6, 16));
      expect(s.stroke!.changed, hasLength(2));
      s.cancelStroke();
      expect(s.world.encode(), beforeCancel);
      expect(s.money, beforeMoney);
    },
  );
}
