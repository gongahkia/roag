import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';

import 'colony_test.dart' show paint;

// connected homes, productive work, a social space and paved roads fund expansion.
void developLocally(SettlementRegion region, {bool force = false}) {
  if (!force && region.progression != ProgressionMode.discovery) return;
  final c = region.active.colony;
  for (var x = 1; x <= 14; x++) {
    final cell = Cell(x, 15), lot = c.world.at(Cell(x, 15));
    if (lot.terrain == Terrain.forest ||
        lot.terrain == Terrain.marsh ||
        lot.scenery == Scenery.oak) {
      paint(c, Tool.clear, cell);
    }
    paint(c, Tool.stoneRoad, cell);
  }
  for (var x = 3; x <= 5; x++) {
    paint(c, Tool.cottage, Cell(x, 14));
  }
  paint(c, Tool.garden, const Cell(2, 16));
  paint(c, Tool.market, const Cell(4, 16));
  paint(c, Tool.green, const Cell(6, 16));
}
