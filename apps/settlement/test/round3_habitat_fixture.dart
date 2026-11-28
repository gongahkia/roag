import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';

SettlementRegion round3HabitatTown(PlayMode mode) {
  final r = habitatTown(mode), c = r.capital.colony;
  paint(c, Tool.path, const Cell(1, 16), const Cell(1, 19));
  paint(c, Tool.path, const Cell(2, 19), const Cell(13, 19));
  for (final (tool, cell) in [
    (Tool.flowerBed, const Cell(5, 16)),
    (Tool.flowerBed, const Cell(9, 13)),
    (Tool.flowerBed, const Cell(11, 13)),
    (Tool.flowerBed, const Cell(12, 13)),
    (Tool.flowerBed, const Cell(13, 13)),
    (Tool.plantNursery, const Cell(8, 13)),
    (Tool.plantNursery, const Cell(11, 20)),
    (Tool.coniferGrove, const Cell(9, 16)),
    (Tool.coniferGrove, const Cell(11, 16)),
    (Tool.coniferGrove, const Cell(10, 13)),
    (Tool.flowerBed, const Cell(14, 13)),
    (Tool.duckPond, const Cell(11, 18)),
  ]) {
    paint(c, tool, cell);
  }
  return r;
}
