// all tunable colony rules use simulation seconds and thousandths of a coin.
abstract final class Rules {
  static const minCameraZoom = 1.0, maxCameraZoom = 6.0;
  static const ferrySpeed = 1.5, ferryBoarding = 1.5;
  static const ferryCapacity = 2, ferryLimit = 8, ferryCourseLimit = 129;
  static const simulationSpeeds = [0, 1, 2, 4, 8, 12, 16, 20];
  static const requestLimit = 3, requestBenefit = 5, civicBenefit = 5;
  static const requestDuration = 75.0, civicDuration = 75.0;
  static const civicCost = 3000, civicGuests = 6;
  static const planningBudget = 8;
  static const adaptivePlanningPopulation = 150, planningCohortTicks = 5;
  static const stoneSpeed = 1.18, rainCost = 1.25, briskSpeed = 1.08;
  static const wornRoadTrips = 12, wornRoadSpeed = 1.10;
  static const nightJourneyLength = 10, roadLanternRadius = 2;
  static const restedTravelSpeed = 1.10;
  static const gardenPathBenefit = 3, sociableBenefit = 3;
  static const tradeCredit = 250, marketDayBonus = 250;
  static const specialDuration = 25.0, specialCooldown = 15.0;
  static const day = 150.0;
  static const morningEnd = 15.0, eveningStart = 90.0, nightStart = 125.0;
  static const startingMoney = 200000;
  static const costs = {
    'roadLantern': 4000,
    'surveyCamp': 14000,
    'mountainCut': 5000,
    'retainedPass': 4000,
    'firehouse': 18000,
    'watchpost': 14000,
    'refuge': 10000,
    'inn': 16000,
    'cottage': 5000,
    'gableCottage': 5000,
    'courtyardHouse': 5000,
    'forum': 12000,
    'bakehouse': 16000,
    'communityKitchen': 14000,
    'foodStall': 10000,
    'apothecary': 18000,
    'fieldClinic': 26000,
    'councilHouse': 20000,
    'alchemist': 22000,
    'jeweller': 20000,
    'foragingCamp': 12000,
    'rangerLodge': 18000,
    'mineTrack': 2000,
    'mineDepot': 18000,
    'tailor': 20000,
    'wardrobe': 14000,
    'cultivatedBed': 1000,
    'trough': 2000,
    'cistern': 16000,
    'washPlace': 12000,
    'festivalGarden': 9000,
    'windmill': 15000,
    'pyramidalHall': 12000,
    'domedPavilion': 9000,
    'terracedShrine': 7000,
    'fortifiedGate': 8000,
    'stoneRetreat': 10000,
    'archive': 16000,
    'chapel': 9000,
    'domedSanctuary': 9000,
    'steppedShrine': 7000,
    'pagoda': 10000,
    'civicPalace': 22000,
    'citadel': 18000,
    'ancientColumn': 4000,
    'ceremonialGate': 8000,
    'waysideChapel': 5000,
    'starShrine': 5000,
    'memorial': 4000,
    'chimneyCottage': 5000,
    'clayCottage': 5000,
    'rowHouse': 5000,
    'clear': 1000,
    'plant': 1000,
    'bridge': 3000,
    'garden': 8000,
    'green': 6000,
    'workshop': 16000,
    'lumberCamp': 14000,
    'commons': 18000,
    'mineralWorks': 16000,
    'mushroomFarm': 8000,
    'causeway': 3000,
    'lanternRoad': 2000,
    'wellCourt': 5000,
    'kennel': 4000,
    'pasture': 7000,
    'chickenCoop': 6000,
    'apiary': 6500,
    'forge': 24000,
    'weaver': 18000,
    'potteryStall': 18000,
    'leatherStall': 18000,
    'toolStall': 18000,
    'carpenter': 16000,
    'shadeGrove': 2000,
    'palmGrove': 2000,
    'meadow': 1500,
    'reedGarden': 1500,
    'dryGarden': 1500,
    'flowerBed': 1500,
    'plantNursery': 2000,
    'coniferGrove': 2000,
    'duckPond': 8000,
    'wetlandSanctuary': 14000,
    'loadingYard': 9000,
    'fountainSquare': 9000,
    'gatePlaza': 8000,
    'readingRoom': 10000,
    'musicHall': 14000,
    'ferryLanding': 12000,
    'fishingWharf': 8000,
    'cargoWharf': 16000,
    'ruinCourt': 7000,
    'boundaryPanel': 1000,
    'stockade': 2000,
    'barFence': 2000,
    'boundaryTower': 4000,
    'frontierGate': 4000,
    'wideFrontierGate': 6000,

    'market': 14000,
    'hall': 12000,
    'stoneRoad': 2000,
    'gardenPath': 1000,
  };
  static const heritageDuration = 75.0, archiveResearch = 30.0;
  static const natureBenefit = 4;
  static const natureDuration = 75.0;
  static const serviceBenefitDuration = 75.0;
  static const grantPerDay = 20000;
  static const workIncomePerSecond = 200;
  static const gardenCapacity = 2, greenCapacity = 6;
  static const pollinationRange = 2, pollinationBonus = .20;
  static const loadingYardRange = 2, loadingYardRate = 1.5;
  static const workDuration = 12.0, socialDuration = 6.0;
  static const workRetryAfter = 24.0, leisureRepeatAfter = 18.0;
  static const grace = 75.0, connectionGrace = 10.0, recent = day;
  static const moodBase = 50, housingPenalty = -20, missingPenalty = -10;
  static const workBenefit = 15, socialBenefit = 15, gatheringBenefit = 10;
  static const arrivalStagger = .18, arrivalCap = 2.0, searchInterval = 3.0;
  static const homeDwell = 1.0, homeStagger = .18, socialWait = 2.0;
  static const walkSpeed = 3.5, walkVariation = .15, settleSpeed = 5.0;
  static const gatheringMinimum = 4, gatheringStart = 3, gatheringGuests = 6;
  static const gatheringDuration = 12.0, gatheringWait = 22.0;
  static const gatheringCooldownDays = 2, gatheringChance = .8;
  static const bubbleLimit = 2, bubbleSeconds = 3.0;
  static const bubbleCooldown = 20.0, complaintCooldown = 60.0;
  static const causeCooldown = 24.0, positiveCauseCooldown = 4.0;
  static int cost(String tool) => costs[tool] ?? 0;
  static String exactCoins(int milli) => (milli / 1000).toStringAsFixed(2);
  static String coins(int milli) => (milli / 1000).toStringAsFixed(1);
}
