import 'model.dart';
import 'region.dart';

abstract final class ConstructionCatalogue {
  static const basics = [
    Tool.cottage,
    Tool.path,
    Tool.garden,
    Tool.workshop,
    Tool.market,
    Tool.green,
    Tool.clear,
    Tool.remove,
  ];
  static const groups = <String, List<Tool>>{
    'Homes': [
      Tool.cottage,
      Tool.chimneyCottage,
      Tool.clayCottage,
      Tool.rowHouse,
      Tool.gableCottage,
      Tool.courtyardHouse,
    ],
    'Work': [
      Tool.garden,
      Tool.mushroomFarm,
      Tool.workshop,
      Tool.lumberCamp,
      Tool.market,
      Tool.inn,
    ],
    'Preparedness': [Tool.firehouse, Tool.watchpost, Tool.refuge, Tool.repair],
    'Social': [
      Tool.councilHouse,
      Tool.green,
      Tool.hall,
      Tool.commons,
      Tool.wellCourt,
      Tool.kennel,
      Tool.fountainSquare,
      Tool.gatePlaza,
      Tool.readingRoom,
      Tool.musicHall,
      Tool.ruinCourt,
    ],
    'Civic life': [
      Tool.archive,
      Tool.civicPalace,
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
    ],
    'Animal husbandry': [
      Tool.pasture,
      Tool.chickenCoop,
      Tool.duckPond,
      Tool.wetlandSanctuary,
    ],
    'Habitats': [
      Tool.festivalGarden,
      Tool.shadeGrove,
      Tool.palmGrove,
      Tool.meadow,
      Tool.reedGarden,
      Tool.dryGarden,
      Tool.flowerBed,
      Tool.plantNursery,
      Tool.coniferGrove,
    ],
    'Food and hospitality': [
      Tool.bakehouse,
      Tool.communityKitchen,
      Tool.foodStall,
    ],
    'Frontier outposts': [Tool.foragingCamp, Tool.rangerLodge],
    'Boundaries and gates': [
      Tool.boundaryPanel,
      Tool.stockade,
      Tool.barFence,
      Tool.boundaryTower,
      Tool.frontierGate,
      Tool.wideFrontierGate,
    ],
    'Specialist workshops': [
      Tool.apothecary,
      Tool.fieldClinic,
      Tool.alchemist,
      Tool.jeweller,
    ],
    'Farming and crafts': [
      Tool.windmill,
      Tool.apiary,
      Tool.forge,
      Tool.weaver,
      Tool.carpenter,
      Tool.potteryStall,
      Tool.leatherStall,
      Tool.toolStall,
      Tool.loadingYard,
      Tool.granary,
      Tool.storehouse,
      Tool.quarry,
    ],
    'Waterfront': [Tool.fishingWharf, Tool.cargoWharf, Tool.ferryLanding],
    'Textiles and household life': [Tool.tailor, Tool.wardrobe],
    'Soils and waterworks': [
      Tool.cultivatedBed,
      Tool.trough,
      Tool.cistern,
      Tool.washPlace,
    ],
    'Mountain works': [Tool.surveyCamp, Tool.mountainCut, Tool.retainedPass],
    'Mine logistics': [Tool.mineralWorks, Tool.mineDepot, Tool.mineTrack],
    'Roads': [
      Tool.path,
      Tool.stoneRoad,
      Tool.gardenPath,
      Tool.causeway,
      Tool.lanternRoad,
      Tool.roadLantern,
    ],
    'Landscape': [Tool.clear, Tool.plant, Tool.bridge],
    'Manage': [Tool.remove],
  };
  static Map<String, List<Tool>> available(SettlementRegion region) {
    final guided =
        region.constructionVersion > 0 &&
        !region.freeBuild &&
        region.progression == ProgressionMode.discovery;
    final seen = <Tool>{};
    return {
      if (guided)
        'Start here': [
          for (final t in basics)
            if (region.toolAvailable(t) && seen.add(t)) t,
        ],
      for (final entry in groups.entries)
        if (entry.value.any(
          (t) => region.toolAvailable(t) && !seen.contains(t),
        ))
          entry.key: [
            for (final t in entry.value)
              if (region.toolAvailable(t) && seen.add(t)) t,
          ],
    };
  }

  static List<Tool> ranked(SettlementRegion region, Map<String, int> uses) {
    final options = {
      ...basics.where(region.toolAvailable),
      ...available(region).values.expand((tools) => tools),
    }.toList();
    final order = {for (var i = 0; i < options.length; i++) options[i]: i};
    return options..sort((a, b) {
      final frequency = (uses[b.name] ?? 0).compareTo(uses[a.name] ?? 0);
      return frequency == 0 ? order[a]!.compareTo(order[b]!) : frequency;
    });
  }
}
