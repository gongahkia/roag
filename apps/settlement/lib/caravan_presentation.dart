import 'dart:ui';

import 'colony.dart';
import 'region.dart';
import 'field_journal.dart';

class CaravanPose {
  final String shipment, actor, sprite;
  final Offset position;
  const CaravanPose(this.shipment, this.actor, this.sprite, this.position);
  Rect get bounds => position & const Size(12, 12);
}

// cargo is projected only on the real carrier's local approach, after collection.
Iterable<CaravanPose> caravanPoses(Colony c, SettlementRegion? region) sync* {
  if (region == null) return;
  for (final v in c.visits.values) {
    final s = region.shipments[v.freight], p = v.actor;
    if (s == null ||
        s.maritime ||
        s.terminal ||
        !s.collected ||
        !p.active ||
        !p.visible ||
        v.leaving && !v.exporting ||
        !c.world.roadCell(p.cell)) {
      continue;
    }
    yield CaravanPose(
      s.id,
      p.homeId,
      JourneyArt.crop(29, s.good == TradeGood.wares ? 31 : 32),
      Offset(p.x * 12 + 6, p.y * 12 - 12),
    );
  }
}
