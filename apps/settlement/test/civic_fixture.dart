import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';

const civicPlots = [
  (Tool.forum, Cell(2, 16)),
  (Tool.archive, Cell(4, 16)),
  (Tool.civicPalace, Cell(6, 16)),
  (Tool.chapel, Cell(8, 16)),
  (Tool.domedSanctuary, Cell(10, 16)),
  (Tool.steppedShrine, Cell(12, 16)),
  (Tool.pagoda, Cell(14, 16)),
  (Tool.citadel, Cell(16, 16)),
  (Tool.ancientColumn, Cell(2, 13)),
  (Tool.ceremonialGate, Cell(4, 13)),
  (Tool.waysideChapel, Cell(6, 13)),
  (Tool.starShrine, Cell(8, 13)),
  (Tool.memorial, Cell(10, 13)),
];
SettlementRegion civicTown(
  PlayMode mode, {
  bool populated = true,
  bool charters = true,
}) {
  final r = habitatTown(mode, populated: false), c = r.capital.colony;
  if (charters) {
    r.discoveries.addAll([Discovery.archive, Discovery.civicPalace]);
  }
  if (!populated) return r;
  for (final (tool, cell) in civicPlots) {
    paint(c, tool, cell);
  }
  for (var x = 2; x <= 17; x++) {
    paint(c, x.isEven ? Tool.gableCottage : Tool.courtyardHouse, Cell(x, 14));
  }
  paint(c, Tool.cottage, const Cell(2, 11), const Cell(13, 11));
  return r;
}
