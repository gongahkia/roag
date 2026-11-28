import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show ordinaryClimate, paint;

// authored, disposable flat terrain makes water and road dependencies reproducible.
SettlementRegion habitatTown(PlayMode mode, {bool populated = true}) {
  final region = WorldDraft(
    '202',
    EnvironmentPreset.plains,
    mode,
  ).createRegion();
  final c = ordinaryClimate(region.capital.colony), old = c.world;
  region.setSpeed(0);
  c.session.money = 1000000;
  c.session.world = Landscape(old.seed, old.width, old.height, [
    for (final cell in old.cells)
      Lot(
        terrain: cell.y == 17 && cell.x >= 7 && cell.x <= 12
            ? Terrain.water
            : Terrain.ground,
        path:
            (cell.y == 15 || cell.y == 12) && cell.x <= 25 ||
            cell.x == 1 && cell.y >= 12 && cell.y <= 15,
      ),
  ], generation: old.generation);
  c.reconcile(c.session.world);
  if (!populated) return region;
  for (final (tool, cell) in [
    (Tool.shadeGrove, const Cell(2, 13)),
    (Tool.shadeGrove, const Cell(3, 13)),
    (Tool.palmGrove, const Cell(4, 13)),
    (Tool.meadow, const Cell(5, 13)),
    (Tool.meadow, const Cell(6, 13)),
    (Tool.reedGarden, const Cell(7, 16)),
    (Tool.dryGarden, const Cell(7, 13)),
    (Tool.duckPond, const Cell(8, 16)),
    (Tool.wetlandSanctuary, const Cell(10, 16)),
    (Tool.pasture, const Cell(2, 16)),
    (Tool.chickenCoop, const Cell(4, 16)),
    (Tool.garden, const Cell(6, 16)),
    (Tool.carpenter, const Cell(12, 16)),
    (Tool.weaver, const Cell(14, 16)),
    (Tool.forge, const Cell(16, 16)),
  ]) {
    paint(c, tool, cell);
  }
  paint(c, Tool.cottage, const Cell(2, 11), const Cell(25, 11));
  paint(c, Tool.cottage, const Cell(2, 14), const Cell(25, 14));
  return region;
}
