import 'dart:ui';

import 'appearance.dart';
import 'colony.dart';
import 'model.dart';
import 'region.dart';

class VesselPose {
  final String dockId;
  final Cell dock;
  final bool sailing;
  final bool ferry;
  final Offset position;
  const VesselPose(
    this.dockId,
    this.dock,
    this.sailing,
    this.position, {
    this.ferry = false,
  });
  Rect get bounds => position & const Size(12, 12);
  String get sprite => ferry
      ? 'ferry-hull'
      : sailing
      ? 'sailing-ship'
      : 'fishing-skiff';
}

// hit testing and drawing share the same physical berth and voyage position.
Iterable<VesselPose> vesselPoses(
  Colony colony,
  SettlementRegion? region,
) sync* {
  for (final ferry in colony.ferries) {
    yield VesselPose(
      ferry.id,
      ferry.side == 0 ? ferry.landingA : ferry.landingB,
      true,
      ferry.position,
      ferry: true,
    );
  }
  final world = colony.world;
  for (final kind in [Place.fishingWharf, Place.cargoWharf]) {
    final sailing = kind == Place.cargoWharf;
    for (final dock in colony.places(kind)) {
      if (colony.placeAccess(dock.key) == null ||
          !sailing && colony.workers(dock.key) == 0) {
        continue;
      }
      final berth = world.berth(dock.value, sailing: sailing);
      if (berth == null) continue;
      final course = sailing
          ? world.courseToSea(berth).take(5).toList()
          : [berth, ...berth.neighbours.where(world.navigableWater).take(1)];
      final voyage = sailing && region != null
          ? region.shipments.values
                .where(
                  (shipment) =>
                      shipment.maritime &&
                      !shipment.terminal &&
                      (shipment.originMarket == dock.key &&
                              shipment.origin == region.activeId ||
                          shipment.destinationMarket == dock.key &&
                              shipment.destination == region.activeId),
                )
                .firstOrNull
          : null;
      final phase =
          (colony.clock + Appearance.identityHash(dock.key) % 19) % 20 / 20;
      var travel = sailing ? 0.0 : 1 - (2 * phase - 1).abs();
      if (voyage != null && voyage.state == ShipmentState.transit) {
        final town = region!.activeId;
        if (voyage.leg >= voyage.path.length) {
          travel = voyage.node == town ? 0 : 1;
        } else if (voyage.node == town) {
          travel = (voyage.progress / 15).clamp(0.0, 1.0);
        } else {
          final edge = region.geography.connections.firstWhere(
            (e) => e.id == voyage.path[voyage.leg],
          );
          travel = ((edge.seconds - voyage.progress) / 15).clamp(0.0, 1.0);
        }
      }
      if (sailing && travel == 1) continue;
      final part = (course.length - 1) * travel;
      final current = course[part.floor()], next = course[part.ceil()];
      yield VesselPose(
        dock.key,
        dock.value,
        sailing,
        Offset(
          (current.x + (next.x - current.x) * (part % 1)) * 12.0,
          (current.y + (next.y - current.y) * (part % 1)) * 12.0,
        ),
      );
    }
  }
}
