part of 'region.dart';

extension RegionalProgression on SettlementRegion {
  int reliablePartners(String site) => tradeRoutes.values
      .where(
        (r) => r.enabled && r.deliveries > 0 && (r.a == site || r.b == site),
      )
      .length;
  bool landmarkStanding(RegionalTown town) =>
      town.landmark != null &&
      town.colony.kind(town.landmark) == Place.hall &&
      town.colony.placeAccess(town.landmark) != null;
  void _progress() {
    for (final town in towns.values) {
      final before = town.stage;
      town.recognise();
      if (town.stage == DevelopmentStage.town &&
          landmarkStanding(town) &&
          reliablePartners(town.siteId) >= 2 &&
          town._hasSettledHomes(12) &&
          town.protected) {
        town.stage = DevelopmentStage.centre;
      }
      if (town.stage != before) {
        remember(
          'development',
          town.siteId,
          '${town.name} became a ${town.stage.label}.',
        );
      }
    }
  }

  int goodsAvailable(RegionalTown town, TradeGood good) =>
      town.stock[good]! + town.supplied[good]!;
  void _useGoods(RegionalTown town, TradeGood good, int count) {
    final imported = math.min(count, town.supplied[good]!);
    town.supplied[good] = town.supplied[good]! - imported;
    town.stock[good] = town.stock[good]! - (count - imported);
  }

  String? _monumentHall(RegionalTown town, String? hallId) {
    final colony = town.colony;
    for (final hall in colony.places(Place.hall)) {
      if (hallId != null && hallId != hall.key) continue;
      if (colony.placeAccess(hall.key) != null &&
          (colony.status(hall.key)?.health ?? 100) == 100 &&
          colony.construction.orderAt(hall.value) == null) {
        return hall.key;
      }
    }
    return null;
  }

  List<bool> projectConditions(
    String project,
    String townId, {
    String? hallId,
  }) {
    final town = towns[townId];
    if (town == null) return [false];
    switch (project) {
      case 'network':
        return [
          towns.length >= 3,
          tradeRoutes.values
                  .where((r) => r.enabled && r.deliveries > 0)
                  .length >=
              2,
          tradeRoutes.values.fold<int>(0, (n, r) => n + r.deliveries) >= 4,
          goodsAvailable(town, TradeGood.materials) >= 4 &&
              goodsAvailable(town, TradeGood.wares) >= 2,
        ];
      case 'landmark':
        return [
          freeBuild || town.stage.index >= DevelopmentStage.town.index,
          _monumentHall(town, hallId) != null,
          goodsAvailable(town, TradeGood.materials) >= 6 &&
              goodsAvailable(town, TradeGood.wares) >= 4,
          freeBuild || town.colony.session.money >= 40000,
        ];
      case 'resilient':
        return [
          towns.values
                  .where(
                    (t) =>
                        t.protected &&
                        t.colony
                            .places(Place.refuge)
                            .any((p) => t.colony.placeAccess(p.key) != null),
                  )
                  .length >=
              2,
          towns.values.every(
            (t) => t.colony.world.places.keys
                .followedBy(t.colony.world.cottages.keys)
                .every((id) => (t.colony.status(id)?.health ?? 100) == 100),
          ),
          towns.values.every((t) => t.colony.incident == null),
        ];
      default:
        return [false];
    }
  }

  static const projectNames = {
    'landmark': 'Wayfarer Monument',
    'network': 'Trade Network',
    'resilient': 'Resilient Region',
  };

  String projectRules(String project) => switch (project) {
    'network' => 'Three settlements, two reliable routes and four deliveries. Spend 4 Materials and 2 Crafted Wares for +2 mood across the region.',
    'landmark' =>
      'Choose a fully repaired, connected Hall${freeBuild ? '' : ' in a Town'}. '
          'Spend ${freeBuild ? '' : '40 coins, '}6 Materials and 4 Crafted Wares to draw visitors. '
          'One per region. Demolishing this Hall removes the monument without a refund.',
    'resilient' => 'Two settlements with trained protection and connected Refuges. Repair all damage and resolve incidents. Cargo waits up to 240 seconds in Standard.',
    _ => 'Unknown project.',
  };

  String? projectIssue(String project, String townId, {String? hallId}) {
    if (projects.contains(project)) return 'Already completed.';
    final conditions = projectConditions(project, townId, hallId: hallId);
    if (conditions.every((v) => v)) return null;
    if (project == 'landmark' && towns.containsKey(townId)) {
      if (!conditions[0]) return 'Grow this settlement to Town.';
      if (!conditions[1]) {
        return 'Finish any work, repair the Hall and connect its path.';
      }
      if (!conditions[2]) return 'Stock 6 Materials and 4 Crafted Wares here.';
      return 'Save 40 coins in this town.';
    }
    return '${conditions.where((v) => v).length}/${conditions.length} conditions met';
  }

  bool completeProject(String project, String townId, {String? hallId}) {
    if (projectIssue(project, townId, hallId: hallId) != null) return false;
    final town = towns[townId]!;
    if (project == 'network') {
      _useGoods(town, TradeGood.materials, 4);
      _useGoods(town, TradeGood.wares, 2);
    } else if (project == 'landmark') {
      final hall = _monumentHall(town, hallId)!;
      _useGoods(town, TradeGood.materials, 6);
      _useGoods(town, TradeGood.wares, 4);
      final cost = freeBuild ? 0 : 40000;
      town.colony.session.money -= cost;
      town.projectsSpent += cost;
      town.landmark = hall;
    }
    projects.add(project);
    remember('project', townId, '${projectNames[project]} completed.');
    return true;
  }
}
