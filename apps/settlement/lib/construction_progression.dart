import 'model.dart';
import 'discoveries.dart';

// only new guided regions use these families; existing saves retain their access.
abstract final class ConstructionProgression {
  static const foundation = {
    Tool.cottage,
    Tool.path,
    Tool.garden,
    Tool.workshop,
    Tool.market,
    Tool.green,
    Tool.clear,
    Tool.bridge,
    Tool.remove,
  };
  static const villageTrades = {
    Tool.chimneyCottage,
    Tool.clayCottage,
    Tool.stoneRoad,
    Tool.gardenPath,
    Tool.plant,
    Tool.repair,
    Tool.watchpost,
    Tool.firehouse,
    Tool.refuge,
    Tool.granary,
    Tool.quarry,
    Tool.storehouse,
  };
  static const townStudies = {
    Discovery.civicPalace,
    Discovery.mineralWorks,
    Discovery.mushroomFarm,
    Discovery.lanternRoad,
    Discovery.stonefolk,
    Discovery.tundra,
    Discovery.caverns,
    Discovery.emberlands,
  };
  static const cavernFoundation = {Tool.mushroomFarm, Tool.lanternRoad};

  static const starter = {
    Tool.cottage,
    Tool.path,
    Tool.garden,
    Tool.workshop,
    Tool.market,
    Tool.green,
    Tool.clear,
    Tool.plant,
    Tool.bridge,
    Tool.remove,
    Tool.repair,
    Tool.firehouse,
    Tool.watchpost,
    Tool.refuge,
  };
  static const families = <Discovery, Set<Tool>>{
    Discovery.commons: {
      Tool.chimneyCottage,
      Tool.clayCottage,
      Tool.rowHouse,
      Tool.gableCottage,
      Tool.courtyardHouse,
      Tool.hall,
      Tool.wellCourt,
      Tool.kennel,
      Tool.fountainSquare,
      Tool.gatePlaza,
      Tool.musicHall,
    },
    Discovery.harvest: {
      Tool.windmill,
      Tool.apiary,
      Tool.pasture,
      Tool.chickenCoop,
      Tool.granary,
      Tool.cultivatedBed,
      Tool.trough,
      Tool.cistern,
      Tool.washPlace,
    },
    Discovery.craft: {
      Tool.weaver,
      Tool.carpenter,
      Tool.forge,
      Tool.potteryStall,
      Tool.leatherStall,
      Tool.toolStall,
      Tool.loadingYard,
      Tool.tailor,
      Tool.wardrobe,
      Tool.apothecary,
      Tool.alchemist,
      Tool.jeweller,
    },
    Discovery.hospitality: {
      Tool.inn,
      Tool.bakehouse,
      Tool.communityKitchen,
      Tool.foodStall,
    },
    Discovery.stewardship: {
      Tool.lumberCamp,
      Tool.shadeGrove,
      Tool.palmGrove,
      Tool.meadow,
      Tool.reedGarden,
      Tool.dryGarden,
      Tool.flowerBed,
      Tool.plantNursery,
      Tool.coniferGrove,
      Tool.duckPond,
      Tool.wetlandSanctuary,
      Tool.festivalGarden,
      Tool.foragingCamp,
      Tool.rangerLodge,
    },
    Discovery.rootkin: {
      Tool.lumberCamp,
      Tool.shadeGrove,
      Tool.palmGrove,
      Tool.meadow,
      Tool.reedGarden,
      Tool.dryGarden,
      Tool.flowerBed,
      Tool.plantNursery,
      Tool.coniferGrove,
      Tool.duckPond,
      Tool.wetlandSanctuary,
      Tool.festivalGarden,
      Tool.foragingCamp,
      Tool.rangerLodge,
    },
    Discovery.routes: {
      Tool.stoneRoad,
      Tool.roadLantern,
      Tool.gardenPath,
      Tool.fishingWharf,
      Tool.cargoWharf,
      Tool.ferryLanding,
    },
    Discovery.tidalIsles: {
      Tool.fishingWharf,
      Tool.cargoWharf,
      Tool.ferryLanding,
    },
    Discovery.preparedness: {
      Tool.boundaryPanel,
      Tool.stockade,
      Tool.barFence,
      Tool.boundaryTower,
      Tool.frontierGate,
      Tool.wideFrontierGate,
    },
    Discovery.archive: {Tool.readingRoom, Tool.ruinCourt},
    Discovery.civicPalace: {
      Tool.forum,
      Tool.chapel,
      Tool.domedSanctuary,
      Tool.steppedShrine,
      Tool.pagoda,
      Tool.citadel,
      Tool.ancientColumn,
      Tool.ceremonialGate,
      Tool.waysideChapel,
      Tool.starShrine,
      Tool.memorial,
      Tool.pyramidalHall,
      Tool.domedPavilion,
      Tool.terracedShrine,
      Tool.fortifiedGate,
      Tool.stoneRetreat,
    },
  };
  static final direct = {
    for (final d in Discovery.values)
      if (d.tool != null) d.tool!: d,
  };
  static final sources = <Tool, Set<Discovery>>{
    for (final tool in Tool.values)
      if (families.values.any((tools) => tools.contains(tool)))
        tool: {
          for (final e in families.entries)
            if (e.value.contains(tool)) e.key,
        },
  };
  static List<Tool> unlocks(Discovery discovery) => [
    if (discovery.tool != null) discovery.tool!,
    ...?families[discovery],
    if (discovery == Discovery.mineralWorks) ...[
      Tool.mineDepot,
      Tool.mineTrack,
    ],
  ];
}
