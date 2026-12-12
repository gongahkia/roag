import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'local_village_test.dart' show advanceRegion;
import 'round2_habitats_test.dart' show until;

const shop = Cell(2, 16), market = Cell(6, 16);
const materials = TradeGood.materials, wares = TradeGood.wares;

SettlementRegion prepare(Tool tool) {
  final r = habitatTown(PlayMode.survival, populated: false);
  final t = r.active;
  paint(t.colony, tool, shop);
  paint(t.colony, Tool.cottage, const Cell(2, 14));
  t.produced[materials] = t.stock[materials] = 4;
  t.produced[wares] = t.stock[wares] = 23;
  return r;
}

void main() {
  for (final tool in [Tool.tailor, Tool.jeweller, Tool.alchemist]) {
    test('a full ${tool.label} can spare its worker for the Market', () {
      final r = prepare(tool);
      until(r, () => r.active.stock[wares] == 24);
      final copy = SettlementRegion.decode(r.encode(compactTerrain: true));
      final town = copy.active, c = town.colony;
      final id = c.world.at(shop).placeId!;
      paint(c, Tool.market, market);
      until(copy, () => c.staffed(c.world.at(market).placeId));
      expect(c.jobs(id), 0);
      expect(town.stock[materials], 3);
      expect(town.stock[wares], 24);
      expect(town.industry.batches[id]!.completed, 1);
      expect(SettlementRegion.decode(copy.encode()).encode(), copy.encode());
    });
  }

  test('a blocked batch keeps its input and resumes when a shelf opens', () {
    final r = prepare(Tool.tailor);
    final t = r.active;
    until(r, () => t.industry.batches.values.firstOrNull?.reserved == true);
    final progress = t.industry.batches.values.single.progress;
    // another producer fills the last shelf while the tailor is sewing.
    t.produced[wares] = t.stock[wares] = 24;
    final paid = t.colony.workEarned;
    advanceRegion(r, 45);
    expect(t.colony.people.values.single.workId, isNull);
    expect(t.colony.workEarned, paid);
    final restored = SettlementRegion.decode(r.encode());
    final shopBatch = restored.active.industry.batches.values.single;
    expect(shopBatch.progress, progress);
    expect(shopBatch.consumed, 1);
    restored.active.stock[wares] = 23;
    until(restored, () => shopBatch.completed == 1);
    expect(restored.active.stock[materials], 3);
    expect(restored.active.stock[wares], 24);
    expect(shopBatch.consumed, 1);
    expect(shopBatch.reserved, isFalse);
    expect(restored.active.colony.workEarned, 3600);
    expect(
      SettlementRegion.decode(restored.encode()).encode(),
      restored.encode(),
    );
  });
}
