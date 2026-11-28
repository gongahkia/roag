import 'model.dart';
import 'region.dart';
import 'colony.dart';

class LocalDevelopment {
  final int tiles, kinds;
  const LocalDevelopment(this.tiles, this.kinds);
  factory LocalDevelopment.of(RegionalTown town) {
    final c = town.colony, world = c.world;
    var tiles = 0;
    final kinds = <String>{};
    for (final home in world.cottages.entries) {
      if (world.access(home.value) == null || !c.usable(home.key)) continue;
      tiles++;
      kinds.add('housing');
    }
    for (final place in world.places.entries) {
      if (c.placeAccess(place.key) == null || !c.usable(place.key)) continue;
      tiles++;
      final kind = c.kind(place.key)!;
      if (kind.workCapacity > 0) kinds.add('work');
      if (kind.visitorCapacity > 0 &&
          kind != Place.market &&
          kind != Place.cargoWharf) {
        kinds.add('social');
      }
      if ([Place.firehouse, Place.watchpost, Place.refuge].contains(kind)) {
        kinds.add('safety');
      }
    }
    tiles += world.activePaths
        .where((cell) => world.at(cell).road != RoadKind.dirt)
        .length;
    return LocalDevelopment(tiles, kinds.length);
  }
  bool meets(int required) => tiles >= required && kinds >= 3;
  String progress(int required) =>
      '$tiles/$required connected improved tiles · $kinds/3 improvement types';
}

extension LocalExploration on SettlementRegion {
  int get parcelImprovements => 8 + active.colony.world.parcels.length * 4;
  int get explorationImprovements => 12 + (discovered.length - 1) * 4;
  int get discoveryPrice => freeBuild
      ? 0
      : progression == ProgressionMode.legacy
      ? 2000
      : 10000 + (discovered.length - 1) * 5000;
  String? localExpansionIssue(RegionalTown town, int required) {
    if (freeBuild || progression == ProgressionMode.legacy) return null;
    final development = LocalDevelopment.of(town);
    return development.meets(required)
        ? null
        : 'Improve this town first: ${development.progress(required)}. Usable connected homes, workplaces, social/safety spaces and upgraded road tiles count; ordinary dirt paths do not.';
  }
}
