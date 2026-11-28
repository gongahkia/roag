import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show ordinaryClimate, paint;

SettlementRegion ferryTown(
  PlayMode mode, {
  bool connected = true,
  bool houses = true,
  int targetY = 14,
}) {
  final r = WorldDraft('202', EnvironmentPreset.plains, mode).createRegion(),
      c = ordinaryClimate(r.active.colony),
      old = c.world;
  r.setSpeed(0);
  c.session.money = 1000000;
  c.session.world = Landscape(old.seed, old.width, old.height, [
    for (final cell in old.cells)
      Lot(
        terrain: cell.x >= 6 && cell.x <= 9 ? Terrain.water : Terrain.ground,
        path: cell.y == 15 && cell.x <= 5,
      ),
  ], generation: old.generation);
  c.reconcile(c.session.world);
  paint(c, Tool.ferryLanding, const Cell(5, 14));
  paint(c, Tool.ferryLanding, Cell(10, targetY));
  if (connected) {
    final docks = c.places(Place.ferryLanding).map((p) => p.key).toList();
    c.connectFerry(docks[0], docks[1]);
    paint(c, Tool.path, Cell(11, targetY + 1), Cell(17, targetY + 1));
    paint(c, Tool.garden, Cell(13, targetY));
    paint(c, Tool.green, Cell(15, targetY));
  }
  if (houses) paint(c, Tool.cottage, const Cell(1, 14), const Cell(4, 14));
  return r;
}
