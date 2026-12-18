import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'rules.dart';
import 'terrain.dart';
import 'condition.dart';
export 'terrain.dart';

enum Tool {
  cottage,
  path,
  remove,
  garden,
  green,
  workshop,
  market,
  hall,
  stoneRoad,
  gardenPath,
  clear,
  plant,
  bridge,
  firehouse,
  watchpost,
  refuge,
  inn,
  repair,
  lumberCamp,
  commons,
  mineralWorks,
  mushroomFarm,
  causeway,
  lanternRoad,
  wellCourt,
  kennel,
  pasture,
  chickenCoop,
  apiary,
  forge,
  loadingYard,
  granary,
  quarry,
  storehouse,
  chimneyCottage,
  clayCottage,
  rowHouse,
  fountainSquare,
  gatePlaza,
  readingRoom,
  musicHall,
  fishingWharf,
  cargoWharf,
  ruinCourt,
  weaver,
  carpenter,
  shadeGrove,
  palmGrove,
  meadow,
  reedGarden,
  dryGarden,
  duckPond,
  wetlandSanctuary,
  gableCottage,
  courtyardHouse,
  forum,
  archive,
  chapel,
  domedSanctuary,
  steppedShrine,
  pagoda,
  civicPalace,
  citadel,
  ancientColumn,
  ceremonialGate,
  waysideChapel,
  starShrine,
  memorial,
  ferryLanding,
  flowerBed,
  plantNursery,
  coniferGrove,
  potteryStall,
  leatherStall,
  toolStall,
  pyramidalHall,
  domedPavilion,
  terracedShrine,
  fortifiedGate,
  stoneRetreat,
  windmill,
  festivalGarden,
  bakehouse,
  communityKitchen,
  foodStall,
  apothecary,
  alchemist,
  jeweller,
  foragingCamp,
  rangerLodge,
  mineTrack,
  mineDepot,
  tailor,
  wardrobe,
  cultivatedBed,
  trough,
  cistern,
  washPlace,
  boundaryPanel,
  stockade,
  barFence,
  boundaryTower,
  frontierGate,
  wideFrontierGate,
  fieldClinic,
  councilHouse,
  surveyCamp,
  mountainCut,
  retainedPass,
  roadLantern;

  String get label => switch (this) {
    roadLantern => 'Road Lantern',
    mineTrack => 'Mine Track',
    surveyCamp => 'Survey Camp',
    mountainCut => 'Mountain Cut',
    retainedPass => 'Retained Pass',
    cottage => 'Cottage',
    path => 'Path',
    remove => 'Remove',
    boundaryPanel => 'Boundary Panel',
    stockade => 'Stockade',
    barFence => 'Bar Fence',
    boundaryTower => 'Boundary Tower',
    frontierGate => 'Frontier Gate',
    wideFrontierGate => 'Wide Frontier Gate',
    fieldClinic => 'Field Clinic',
    councilHouse => 'Council House',
    garden => 'Farm',
    green => 'Park',
    workshop => 'Workshop',
    market => 'Market',
    hall => 'Community Hall',
    stoneRoad => 'Stone Road',
    gardenPath => 'Garden Path',
    clear => 'Clear',
    plant => 'Plant',
    bridge => 'Bridge',
    firehouse => 'Firehouse',
    watchpost => 'Watchpost',
    refuge => 'Refuge',
    inn => 'Inn',
    repair => 'Repair',
    lumberCamp => 'Lumber Camp',
    commons => 'Commons',
    mineralWorks => 'Mineral Works',
    mushroomFarm => 'Mushroom Farm',
    causeway => 'Causeway',
    lanternRoad => 'Lantern Road',
    wellCourt => 'Well Court',
    kennel => 'Dog Kennel',
    pasture => 'Livestock Pen',
    chickenCoop => 'Chicken Coop',
    apiary => 'Apiary',
    forge => 'Forge',
    loadingYard => 'Loading Yard',
    granary => 'Granary',
    quarry => 'Quarry',
    storehouse => 'Storehouse',
    chimneyCottage => 'Chimney Cottage',
    clayCottage => 'Clay Cottage',
    rowHouse => 'Row House',
    fountainSquare => 'Fountain Square',
    gatePlaza => 'Gate Plaza',
    readingRoom => 'Reading Room',
    musicHall => 'Music Hall',
    fishingWharf => 'Fishing Wharf',
    cargoWharf => 'Cargo Wharf',
    ruinCourt => 'Ruin Court',
    weaver => 'Weaver’s House',
    carpenter => 'Carpenter’s Shop',
    shadeGrove => 'Shade Grove',
    palmGrove => 'Palm Grove',
    meadow => 'Meadow',
    reedGarden => 'Reed Garden',
    dryGarden => 'Dry Garden',
    duckPond => 'Duck Pond',
    wetlandSanctuary => 'Hippo Sanctuary',
    gableCottage => 'Gabled Cottage',
    courtyardHouse => 'Courtyard House',
    forum => 'Forum',
    archive => 'Archive',
    chapel => 'Chapel',
    domedSanctuary => 'Domed Sanctuary',
    steppedShrine => 'Stepped Shrine',
    pagoda => 'Tiered Shrine',
    civicPalace => 'Civic Palace',
    citadel => 'Citadel Hall',
    ancientColumn => 'Ancient Column',
    ceremonialGate => 'Ceremonial Gate',
    waysideChapel => 'Wayside Chapel',
    starShrine => 'Star Chapel',
    memorial => 'Memorial Garden',
    ferryLanding => 'Ferry Landing',
    flowerBed => 'Wildflower Bed',
    plantNursery => 'Plant Nursery',
    coniferGrove => 'Conifer Grove',
    potteryStall => 'Pottery Stall',
    leatherStall => 'Leather Stall',
    toolStall => 'Tool Stall',
    pyramidalHall => 'Pyramidal Hall',
    domedPavilion => 'Domed Pavilion',
    terracedShrine => 'Terraced Shrine',
    fortifiedGate => 'Fortified Gate',
    stoneRetreat => 'Stone Retreat',
    windmill => 'Windmill',
    bakehouse => 'Bakehouse',
    communityKitchen => 'Community Kitchen',
    apothecary => 'Apothecary',
    alchemist => 'Alchemy Workshop',
    foragingCamp => 'Foraging Camp',
    rangerLodge => 'Ranger Lodge',
    mineDepot => 'Mine Depot',
    tailor => 'Tailor',
    wardrobe => 'Wardrobe',
    cultivatedBed => 'Cultivated Bed',
    trough => 'Straight Trough',
    cistern => 'Cistern',
    washPlace => 'Wash Place',
    jeweller => 'Jeweller',
    foodStall => 'Food Stall',
    festivalGarden => 'Festival Garden',
  };
  int? get housingVariant => switch (this) {
    cottage => 0,
    chimneyCottage => 2,
    clayCottage => 3,
    rowHouse => 4,
    gableCottage => 5,
    courtyardHouse => 6,
    _ => null,
  };
  static Tool homeTool(int variant) => switch (variant) {
    2 => chimneyCottage,
    3 => clayCottage,
    4 => rowHouse,
    5 => gableCottage,
    6 => courtyardHouse,
    _ => cottage,
  };
  bool get isLandscape => this == clear || this == plant || this == bridge;
  bool get isRoad => [
    path,
    stoneRoad,
    gardenPath,
    causeway,
    lanternRoad,
    mineTrack,
    mountainCut,
    retainedPass,
  ].contains(this);
  RoadKind get roadKind => this == mountainCut
      ? RoadKind.mountainCut
      : this == retainedPass
      ? RoadKind.retainedPass
      : this == mineTrack
      ? RoadKind.mineTrack
      : this == stoneRoad
      ? RoadKind.stone
      : this == gardenPath
      ? RoadKind.gardenPath
      : this == causeway
      ? RoadKind.causeway
      : this == lanternRoad
      ? RoadKind.lantern
      : RoadKind.dirt;
  Place? get place => switch (this) {
    boundaryPanel => Place.boundaryPanel,
    stockade => Place.stockade,
    barFence => Place.barFence,
    boundaryTower => Place.boundaryTower,
    frontierGate => Place.frontierGate,
    wideFrontierGate => Place.wideFrontierGate,

    mineDepot => Place.mineDepot,
    tailor => Place.tailor,
    wardrobe => Place.wardrobe,
    cultivatedBed => Place.cultivatedBed,
    trough => Place.trough,
    cistern => Place.cistern,
    washPlace => Place.washPlace,
    garden => Place.garden,
    green => Place.green,
    workshop => Place.workshop,
    market => Place.market,
    hall => Place.hall,
    firehouse => Place.firehouse,
    watchpost => Place.watchpost,
    refuge => Place.refuge,
    inn => Place.inn,
    lumberCamp => Place.lumberCamp,
    commons => Place.commons,
    mineralWorks => Place.mineralWorks,
    mushroomFarm => Place.mushroomFarm,
    wellCourt => Place.wellCourt,
    kennel => Place.kennel,
    pasture => Place.pasture,
    chickenCoop => Place.chickenCoop,
    apiary => Place.apiary,
    forge => Place.forge,
    loadingYard => Place.loadingYard,
    granary => Place.granary,
    quarry => Place.quarry,
    storehouse => Place.storehouse,
    fountainSquare => Place.fountainSquare,
    gatePlaza => Place.gatePlaza,
    readingRoom => Place.readingRoom,
    musicHall => Place.musicHall,
    fishingWharf => Place.fishingWharf,
    cargoWharf => Place.cargoWharf,
    ruinCourt => Place.ruinCourt,
    weaver => Place.weaver,
    carpenter => Place.carpenter,
    shadeGrove => Place.shadeGrove,
    palmGrove => Place.palmGrove,
    meadow => Place.meadow,
    reedGarden => Place.reedGarden,
    dryGarden => Place.dryGarden,
    duckPond => Place.duckPond,
    wetlandSanctuary => Place.wetlandSanctuary,
    forum => Place.forum,
    archive => Place.archive,
    chapel => Place.chapel,
    domedSanctuary => Place.domedSanctuary,
    steppedShrine => Place.steppedShrine,
    pagoda => Place.pagoda,
    civicPalace => Place.civicPalace,
    citadel => Place.citadel,
    ancientColumn => Place.ancientColumn,
    ceremonialGate => Place.ceremonialGate,
    waysideChapel => Place.waysideChapel,
    starShrine => Place.starShrine,
    memorial => Place.memorial,
    ferryLanding => Place.ferryLanding,
    flowerBed => Place.flowerBed,
    plantNursery => Place.plantNursery,
    coniferGrove => Place.coniferGrove,
    potteryStall => Place.potteryStall,
    leatherStall => Place.leatherStall,
    toolStall => Place.toolStall,
    pyramidalHall => Place.pyramidalHall,
    domedPavilion => Place.domedPavilion,
    terracedShrine => Place.terracedShrine,
    fortifiedGate => Place.fortifiedGate,
    stoneRetreat => Place.stoneRetreat,
    windmill => Place.windmill,
    bakehouse => Place.bakehouse,
    communityKitchen => Place.communityKitchen,
    apothecary => Place.apothecary,
    alchemist => Place.alchemist,
    foragingCamp => Place.foragingCamp,
    rangerLodge => Place.rangerLodge,
    jeweller => Place.jeweller,
    foodStall => Place.foodStall,
    festivalGarden => Place.festivalGarden,
    fieldClinic => Place.fieldClinic,
    councilHouse => Place.councilHouse,
    surveyCamp => Place.surveyCamp,
    roadLantern => Place.roadLantern,
    _ => null,
  };
  String get purpose => switch (this) {
    roadLantern => 'Lights bridges, forks and gates within two tiles so long-distance travellers can pass after dark.',
    surveyCamp => 'One surveyor works near a ridge. A staffed camp lets crews cut and retain mountain roads within eight tiles.',
    mountainCut => 'Cut a straight road through a ridge up to three rock tiles wide. Start at a connected bank and finish on the opposite side.',
    retainedPass => 'Line a mountain cut with retaining stone and a snow fence. The protected road stays open during rockfalls and avalanches.',
    fieldClinic => 'A worker prepares care from Provisions. Reaches sick homes up to eleven tiles away.',
    councilHouse => 'Six covered gathering spaces. Helps end unrest and shortens mourning in nearby homes.',
    boundaryPanel || stockade || barFence || boundaryTower => 'Native boundary piece · build adjoining roads or a connected boundary chain. Blocks its own ground cell; no shelter or defence bonus.',
    frontierGate => 'Gate beside an ordinary road on its right · inspect to open/close · closure requires safe return access · 4 coins.',
    wideFrontierGate => 'Two native gate halves: one pier cell and its road cell on the right · inspect to open/close · 6 coins.',

    cultivatedBed => 'Maintained ground within two cells of farms or pens; a supplied straight trough gives bounded support.',
    trough => 'Straight water line only; connect to a staffed waterside Cistern. No bends or junctions.',
    cistern => '1 worker · adjacent water · one Material prepares maintenance after eight productive seconds.',
    washPlace => '1 attendant · supplied water and one Ware prepare a wash · real visits share the care benefit.',
    tailor => '1 tailor · consumes Materials to make Wares through actual work · native garment samples.',
    wardrobe => '1 attendant · Wares support fittings after work and arrived visits · comfort shares the care benefit.',
    mineTrack => 'Connected cavern tracks · actual mine carts carry recorded Materials loads · 2 coins/cell.',
    mineDepot => '1 loader · connected Mine Tracks collect Mineral Works loads after actual work.',
    cottage => 'A cottage beside a connected path.',
    path => 'Extend the lane, one cell at a time.',
    remove => 'Leave a little history behind.',
    garden =>
      '${Rules.gardenCapacity} work positions · rotates crops with the season.',
    green =>
      '${Rules.greenCapacity} visitor spaces · social visits improve mood; evening gatherings.',
    workshop => '1 specialised job · 0.4 coin/s while working.',
    market => '1 vendor + 3 customers · staffed visits earn trade income.',
    hall => '8 covered visitor spaces · preferred in rain.',
    stoneRoad => '18% quicker travel · stays quick in rain · 2 coins/cell.',
    gardenPath =>
      'Normal pace · +3 mood after traversal, once per day · 1 coin/cell.',
    clear =>
      'Clear woodland or marsh beside a connected road · 1 coin per tile.',
    plant =>
      'Plant a tree on empty ground · 1 coin/cell · no automatic benefit.',
    bridge => 'Drag bank to bank, straight across 1–6 water cells · 3 coins/water cell.',
    firehouse =>
      '2 automatic responder jobs · real road travel to fires · 18 coins.',
    watchpost => '1 guard job · reachable wildlife response within 10 road-cost units · 14 coins.',
    refuge => '8 temporary shelter places · real evacuation, no permanent housing · 10 coins.',
    inn => '1 innkeeper + 4 covered places · 16 coins. Overnight guests travel 10% faster for the rest of that leg.',
    repair => 'Repair damaged, safe buildings · 1–5 coins each · drag for one transaction.',
    lumberCamp => '1 forestry job · needs woodland within 3 cells · produces regional Materials through actual work.',
    commons => '12 covered social places · shared access supports community cooperation · 18 coins.',
    mineralWorks => '2 jobs beside Cavern or Emberlands rock · produces regional Materials through actual work · 16 coins.',
    mushroomFarm => '2 underground jobs · produces Provisions without surface seasons · 8 coins.',
    causeway => 'Raised road · ignores wet ground/weather/flood closures · Causeways beside both town entrances keep snowbound passes open · 3 coins/cell.',
    lanternRoad => 'Cavern road · 35% quicker travel · 2 coins/cell.',
    wellCourt => '4 outdoor visitor spaces · social visits improve mood.',
    kennel => '2 outdoor visitor spaces · meet the settlement dog.',
    pasture =>
      '1 livestock job · raises goats and pigs for regional Provisions.',
    chickenCoop => '1 poultry job · keeps chickens for regional Provisions.',
    apiary => '1 beekeeper · a staffed hive boosts Farms within 2 tiles in warm seasons.',
    forge => '2 smiths · productive work generates regional Crafted Wares.',
    loadingYard => '1 handler · staffed loading yard handles freight 50% faster at Markets within 2 tiles.',
    granary => '1 porter · stores 60 food and slows spoilage · the porter fetches full workplace shelves.',
    quarry => '1 quarrier beside surface rock · cuts Stone for construction.',
    storehouse => '1 porter · stores 60 Timber and Stone · the porter collects shelves and salvage and supplies building sites.',
    chimneyCottage =>
      'A chimney-roof home for one resident by a connected road.',
    clayCottage => 'A clay-roof home for one resident by a connected road.',
    rowHouse =>
      'One resident per plot · adjoining Row Houses share a longhouse facade.',
    fountainSquare =>
      '6 outdoor seats · hosts evening gatherings and visiting storytellers.',
    gatePlaza => '4 outdoor seats · attracts Wayfarers and visiting guides.',
    readingRoom =>
      '4 covered seats · attracts Lanternfolk and visiting librarians.',
    musicHall => '8 covered seats · attracts Bellkin and visiting musicians.',
    fishingWharf => '2 fishing jobs · build beside navigable water and a connected road to produce Provisions.',
    cargoWharf => '1 harbour job · build beside water with an unbridged route to the open sea.',
    ruinCourt => '4 outdoor seats · a gathering place around a ruined column.',
    weaver =>
      '1 weaver job · 0.35 coin/s and Crafted Wares through actual work.',
    carpenter => '1 carpenter job · Crafted Wares or supplied room commissions through actual work · enter homes and community rooms to furnish.',
    shadeGrove => 'Native tree plot · two nature-visit spaces · groves shelter rabbits and hawks.',
    palmGrove =>
      'Native palm plot · two nature-visit spaces · supports grove wildlife.',
    meadow => 'Native meadow plants · two nature-visit spaces · pollination, compost and livestock grazing nearby.',
    reedGarden => 'Native shoots · two nature-visit spaces · wet ground attracts snails; sanctuary keepers protect nearby crops.',
    flowerBed => 'Native flowers and grasses · two nature-visit spaces · warm-season butterfly visits; enriches nearby working poultry yards.',
    plantNursery => 'Native young plantings · two nature-visit spaces · mice and warm-season hornets; enriches nearby working ponds and dry gardens.',
    pyramidalHall =>
      '4 covered civic visitor spaces · completed visits support fellowship.',
    domedPavilion =>
      '4 covered civic visitor spaces · completed visits support fellowship.',
    terracedShrine =>
      '2 covered civic visitor spaces · completed visits support fellowship.',
    fortifiedGate =>
      '4 outdoor civic visitor spaces · completed visits support fellowship.',
    stoneRetreat =>
      '4 covered civic visitor spaces · completed visits support fellowship.',
    bakehouse => '1 cook · uses Provisions through actual work · meals require staff and arrived diners.',
    communityKitchen => '1 cook · uses Provisions through actual work · meals require staff and arrived diners.',
    apothecary => '1 apothecary · Provisions become care servings through work · arrived visits grant brief comfort.',
    alchemist =>
      '1 alchemist · consumes Materials to craft Wares through actual work.',
    foragingCamp =>
      '1 forager · nearby woodland supports actual Provisions work.',
    rangerLodge => '1 ranger · three nearby woodland cells support Materials work and bounded wildlife visits.',
    jeweller =>
      '1 jeweller · consumes Materials to craft Wares through actual work.',
    foodStall => '1 cook · uses Provisions through actual work · meals require staff and arrived diners.',
    festivalGarden =>
      '8 outdoor visitor spaces · seasonal planting and evening gatherings.',
    windmill => '1 miller · actual work earns 0.25 coin/s and Provisions · two exterior styles.',
    potteryStall => '1 artisan · actual work earns 0.35 coin/s and regional Crafted Wares · 2 covered visitor spaces · 18 coins.',
    leatherStall => '1 artisan · actual work earns 0.35 coin/s and regional Crafted Wares · 2 covered visitor spaces · 18 coins.',
    toolStall => '1 artisan · actual work earns 0.35 coin/s and regional Crafted Wares · 2 covered visitor spaces · 18 coins.',
    coniferGrove => 'Native conifers and bent trees · two nature-visit spaces · woodland visitors; a nearby staffed sanctuary can host elephants beside its water.',
    dryGarden => 'Native cactus bed · two nature-visit spaces · beetle compost supports nearby Farms.',
    duckPond => 'One keeper job and three nature-visit spaces · needs adjacent water · actual work produces Provisions.',
    wetlandSanctuary => 'One keeper job and four nature-visit spaces · needs three water cells within two tiles · protects nearby wet gardens.',
    forum => '6 civic visitor spaces · completed visits support fellowship.',
    archive => '1 archivist + 3 visitor spaces · 30 seconds of actual research supports heritage visits within 6 tiles · optional Field Journal records completed freight journeys.',
    chapel => '4 civic visitor spaces · completed visits support fellowship.',
    domedSanctuary =>
      '4 civic visitor spaces · completed visits support fellowship.',
    steppedShrine =>
      '2 civic visitor spaces · completed visits support fellowship.',
    pagoda => '4 civic visitor spaces · completed visits support fellowship.',
    civicPalace => '1 steward + 6 visitor spaces · a working steward supports civic visits within 4 tiles.',
    citadel => '8 civic visitor spaces · completed visits support fellowship.',
    ancientColumn =>
      '2 civic visitor spaces · completed visits support fellowship.',
    ceremonialGate =>
      '4 civic visitor spaces · completed visits support fellowship.',
    waysideChapel =>
      '2 civic visitor spaces · completed visits support fellowship.',
    starShrine =>
      '2 civic visitor spaces · completed visits support fellowship.',
    memorial => '2 civic visitor spaces · completed visits support fellowship.',
    ferryLanding => '1 dockkeeper · includes a road approach · pair two landings using Ferries · 2 passengers per boat · click for the landing room.',
    gableCottage => 'One resident per plot · native house exterior · click to inspect the home.',
    courtyardHouse => 'One resident per plot · native house exterior · click to inspect the home.',
  };
}

enum RoadKind {
  dirt,
  stone,
  gardenPath,
  causeway,
  lantern,
  mineTrack,
  mountainCut,
  retainedPass;

  bool get mountainPass => this == mountainCut || this == retainedPass;
}

enum Place {
  garden,
  green,
  workshop,
  market,
  hall,
  firehouse,
  watchpost,
  refuge,
  inn,
  lumberCamp,
  commons,
  mineralWorks,
  mushroomFarm,
  wellCourt,
  kennel,
  pasture,
  chickenCoop,
  apiary,
  forge,
  loadingYard,
  granary,
  quarry,
  storehouse,
  fountainSquare,
  gatePlaza,
  readingRoom,
  musicHall,
  fishingWharf,
  cargoWharf,
  ruinCourt,
  weaver,
  carpenter,
  shadeGrove,
  palmGrove,
  meadow,
  reedGarden,
  dryGarden,
  duckPond,
  wetlandSanctuary,
  forum,
  archive,
  chapel,
  domedSanctuary,
  steppedShrine,
  pagoda,
  civicPalace,
  citadel,
  ancientColumn,
  ceremonialGate,
  waysideChapel,
  starShrine,
  memorial,
  ferryLanding,
  flowerBed,
  plantNursery,
  coniferGrove,
  potteryStall,
  leatherStall,
  toolStall,
  pyramidalHall,
  domedPavilion,
  terracedShrine,
  fortifiedGate,
  stoneRetreat,
  windmill,
  festivalGarden,
  bakehouse,
  communityKitchen,
  foodStall,
  apothecary,
  alchemist,
  jeweller,
  foragingCamp,
  rangerLodge,
  mineDepot,
  tailor,
  wardrobe,
  cultivatedBed,
  trough,
  cistern,
  washPlace,
  boundaryPanel,
  stockade,
  barFence,
  boundaryTower,
  frontierGate,
  wideFrontierGate,
  fieldClinic,
  councilHouse,
  surveyCamp,
  roadLantern;

  String get label => switch (this) {
    roadLantern => 'Road Lantern',
    boundaryPanel => 'Boundary Panel',
    stockade => 'Stockade',
    barFence => 'Bar Fence',
    boundaryTower => 'Boundary Tower',
    frontierGate => 'Frontier Gate',
    wideFrontierGate => 'Wide Frontier Gate',
    fieldClinic => 'Field Clinic',
    councilHouse => 'Council House',
    surveyCamp => 'Survey Camp',
    garden => 'Farm',
    green => 'Park',
    workshop => 'Workshop',
    market => 'Market',
    hall => 'Community Hall',
    firehouse => 'Firehouse',
    watchpost => 'Watchpost',
    refuge => 'Refuge',
    inn => 'Inn',
    lumberCamp => 'Lumber Camp',
    commons => 'Commons',
    mineralWorks => 'Mineral Works',
    mushroomFarm => 'Mushroom Farm',
    wellCourt => 'Well Court',
    kennel => 'Dog Kennel',
    pasture => 'Livestock Pen',
    chickenCoop => 'Chicken Coop',
    apiary => 'Apiary',
    forge => 'Forge',
    loadingYard => 'Loading Yard',
    granary => 'Granary',
    quarry => 'Quarry',
    storehouse => 'Storehouse',
    fountainSquare => 'Fountain Square',
    gatePlaza => 'Gate Plaza',
    readingRoom => 'Reading Room',
    musicHall => 'Music Hall',
    fishingWharf => 'Fishing Wharf',
    cargoWharf => 'Cargo Wharf',
    ruinCourt => 'Ruin Court',
    weaver => 'Weaver’s House',
    carpenter => 'Carpenter’s Shop',
    shadeGrove => 'Shade Grove',
    palmGrove => 'Palm Grove',
    meadow => 'Meadow',
    reedGarden => 'Reed Garden',
    dryGarden => 'Dry Garden',
    duckPond => 'Duck Pond',
    wetlandSanctuary => 'Hippo Sanctuary',
    forum => 'Forum',
    archive => 'Archive',
    chapel => 'Chapel',
    domedSanctuary => 'Domed Sanctuary',
    steppedShrine => 'Stepped Shrine',
    pagoda => 'Tiered Shrine',
    civicPalace => 'Civic Palace',
    citadel => 'Citadel Hall',
    ancientColumn => 'Ancient Column',
    ceremonialGate => 'Ceremonial Gate',
    waysideChapel => 'Wayside Chapel',
    starShrine => 'Star Chapel',
    memorial => 'Memorial Garden',
    ferryLanding => 'Ferry Landing',
    flowerBed => 'Wildflower Bed',
    plantNursery => 'Plant Nursery',
    coniferGrove => 'Conifer Grove',
    potteryStall => 'Pottery Stall',
    leatherStall => 'Leather Stall',
    toolStall => 'Tool Stall',
    pyramidalHall => 'Pyramidal Hall',
    domedPavilion => 'Domed Pavilion',
    terracedShrine => 'Terraced Shrine',
    fortifiedGate => 'Fortified Gate',
    stoneRetreat => 'Stone Retreat',
    windmill => 'Windmill',
    bakehouse => 'Bakehouse',
    communityKitchen => 'Community Kitchen',
    apothecary => 'Apothecary',
    alchemist => 'Alchemy Workshop',
    foragingCamp => 'Foraging Camp',
    rangerLodge => 'Ranger Lodge',
    mineDepot => 'Mine Depot',
    tailor => 'Tailor',
    wardrobe => 'Wardrobe',
    cultivatedBed => 'Cultivated Bed',
    trough => 'Straight Trough',
    cistern => 'Cistern',
    washPlace => 'Wash Place',
    jeweller => 'Jeweller',
    foodStall => 'Food Stall',
    festivalGarden => 'Festival Garden',
  };
  int get workCapacity => switch (this) {
    garden ||
    mushroomFarm ||
    mineralWorks ||
    fishingWharf => Rules.gardenCapacity,
    workshop ||
    lumberCamp ||
    pasture ||
    chickenCoop ||
    apiary ||
    loadingYard ||
    granary ||
    quarry ||
    storehouse ||
    weaver ||
    carpenter ||
    potteryStall ||
    leatherStall ||
    toolStall ||
    duckPond ||
    wetlandSanctuary ||
    archive ||
    civicPalace ||
    ferryLanding ||
    windmill ||
    bakehouse ||
    communityKitchen ||
    foodStall ||
    apothecary ||
    alchemist ||
    jeweller ||
    foragingCamp ||
    rangerLodge ||
    mineDepot ||
    tailor ||
    wardrobe ||
    cistern ||
    washPlace ||
    fieldClinic ||
    surveyCamp => 1,
    market ||
    watchpost ||
    inn ||
    cargoWharf ||
    chapel ||
    waysideChapel ||
    starShrine => 1,
    firehouse || forge || citadel => 2,
    _ => 0,
  };
  int get visitorCapacity => switch (this) {
    communityKitchen || fieldClinic => 4,
    bakehouse || foodStall || apothecary || wardrobe || washPlace => 2,
    green || fountainSquare => Rules.greenCapacity,
    hall || musicHall || festivalGarden => 8,
    commons => 12,
    market || cargoWharf => 3,
    inn || wellCourt || gatePlaza || readingRoom || ruinCourt => 4,
    kennel ||
    shadeGrove ||
    palmGrove ||
    meadow ||
    reedGarden ||
    dryGarden ||
    flowerBed ||
    plantNursery ||
    coniferGrove ||
    potteryStall ||
    leatherStall ||
    toolStall => 2,
    forum || councilHouse => 6,
    pyramidalHall => 4,
    domedPavilion => 4,
    terracedShrine => 2,
    fortifiedGate => 4,
    stoneRetreat => 4,
    archive => 3,
    chapel => 4,
    domedSanctuary => 4,
    steppedShrine => 2,
    pagoda => 4,
    civicPalace => 6,
    citadel => 6,
    ancientColumn => 2,
    ceremonialGate => 4,
    waysideChapel => 2,
    starShrine => 2,
    memorial => 2,
    duckPond => 3,
    wetlandSanctuary => 4,
    _ => 0,
  };
  int get income => switch (this) {
    garden || mushroomFarm => Rules.workIncomePerSecond,
    bakehouse || communityKitchen => 200,
    foodStall => 150,
    apothecary || fieldClinic => 175,
    alchemist => 300,
    jeweller => 350,
    foragingCamp => 125,
    rangerLodge => 200,
    mineDepot || surveyCamp => 100,
    tailor => 300,
    wardrobe || washPlace => 150,
    cistern => 100,
    windmill => 250,
    mineralWorks => 300,
    workshop || carpenter => 400,
    weaver || potteryStall || leatherStall || toolStall => 350,
    market ||
    firehouse ||
    watchpost ||
    citadel ||
    chapel ||
    waysideChapel ||
    starShrine => 100,
    inn || pasture || cargoWharf => 150,
    fishingWharf => 225,
    chickenCoop => 125,
    apiary || loadingYard || granary || storehouse => 100,
    quarry => 150,
    forge => 325,
    lumberCamp => 200,
    ferryLanding => 100,
    archive => 200,
    civicPalace => 150,
    duckPond => 160,
    wetlandSanctuary => 100,
    _ => 0,
  };
  bool get civicVenue => const [
    pyramidalHall,
    domedPavilion,
    terracedShrine,
    fortifiedGate,
    stoneRetreat,
    forum,
    archive,
    chapel,
    domedSanctuary,
    steppedShrine,
    pagoda,
    civicPalace,
    citadel,
    ancientColumn,
    ceremonialGate,
    waysideChapel,
    starShrine,
    memorial,
  ].contains(this);
  bool get habitatPlant => [
    shadeGrove,
    palmGrove,
    meadow,
    reedGarden,
    dryGarden,
    flowerBed,
    plantNursery,
    coniferGrove,
  ].contains(this);
  bool get natureVenue =>
      habitatPlant || this == duckPond || this == wetlandSanctuary;
  bool get mealService =>
      this == bakehouse || this == communityKitchen || this == foodStall;
  bool get servesPortions =>
      mealService || healthService || this == wardrobe || this == washPlace;
  bool get healthService => this == apothecary || this == fieldClinic;
  bool get watchStation => this == watchpost || this == citadel;
  bool get protective => this == firehouse || watchStation;
  bool get clergyVenue =>
      this == chapel || this == waysideChapel || this == starShrine;
  String? get occupation => switch (this) {
    garden || mushroomFarm => 'farmer',
    pasture || chickenCoop || duckPond => 'animal keeper',
    apiary => 'beekeeper',
    communityKitchen || foodStall => 'cook',
    bakehouse => 'baker',
    windmill => 'miller',
    washPlace => 'cleaner',
    watchpost => 'town constable',
    citadel => 'garrison guard',
    firehouse => 'firefighter',
    chapel || waysideChapel || starShrine => 'priest',
    loadingYard || cargoWharf || mineDepot => 'cargo handler',
    granary || storehouse => 'porter',
    quarry => 'quarrier',
    ferryLanding => 'ferryman',
    market => 'merchant',
    inn => 'innkeeper',
    fieldClinic => 'medic',
    apothecary => 'apothecary',
    workshop => 'artisan',
    carpenter => 'carpenter',
    forge => 'smith',
    tailor || wardrobe => 'tailor',
    weaver => 'weaver',
    archive => 'archivist',
    surveyCamp => 'surveyor',
    rangerLodge => 'ranger',
    lumberCamp => 'woodcutter',
    mineralWorks => 'miner',
    fishingWharf => 'fisher',
    _ => null,
  };
  bool get coveredLeisure =>
      servesPortions ||
      this == councilHouse ||
      this == hall ||
      this == commons ||
      this == readingRoom ||
      this == musicHall ||
      this == potteryStall ||
      this == leatherStall ||
      this == toolStall ||
      this == pyramidalHall ||
      this == domedPavilion ||
      this == terracedShrine ||
      this == stoneRetreat ||
      const [
        forum,
        archive,
        chapel,
        domedSanctuary,
        steppedShrine,
        pagoda,
        civicPalace,
        citadel,
        waysideChapel,
        starShrine,
      ].contains(this);
  bool get eveningGathering =>
      this == green || this == fountainSquare || this == ruinCourt;
  bool get craftsWares => [
    tailor,
    workshop,
    forge,
    weaver,
    carpenter,
    potteryStall,
    leatherStall,
    toolStall,
  ].contains(this);
  bool get producesProvisions => switch (this) {
    windmill || foragingCamp => true,
    garden ||
    mushroomFarm ||
    pasture ||
    chickenCoop ||
    fishingWharf ||
    duckPond => true,
    _ => false,
  };
  // staffed 20:00-05:30 under Colony.lifeRules >= 1; protective places stay on day duty.
  bool get nightShift =>
      this == bakehouse || this == inn || this == mushroomFarm;
  double get workDuration => this == ferryLanding
      ? 60
      : protective
      ? 60
      : this == market || this == inn || this == cargoWharf
      ? 35
      : Rules.workDuration;
}

enum Scenery { none, oak, vegetables }

enum Trace { none, pad, scar }

class Cell {
  final int x, y;
  const Cell(this.x, this.y);
  // south, east, west, north is also the stable cottage access preference.
  Iterable<Cell> get neighbours sync* {
    yield Cell(x, y + 1);
    yield Cell(x + 1, y);
    yield Cell(x - 1, y);
    yield Cell(x, y - 1);
  }

  @override
  bool operator ==(Object other) =>
      other is Cell && x == other.x && y == other.y;
  @override
  int get hashCode => x * 65537 + y;
}

class Lot {
  static const homeTokens = [
    'cottage0',
    'cottage1',
    'cottage2',
    'cottage3',
    'cottage4',
    'cottage5',
    'cottage6',
  ];
  final Terrain terrain;
  final BridgeAxis? bridge;
  final int grass;
  final Scenery scenery;
  final Trace trace;
  final bool path;
  final RoadKind road;
  final int? cottage;
  final String? cottageId;
  final Place? place;
  final String? placeId;
  const Lot({
    this.terrain = Terrain.ground,
    this.bridge,
    this.grass = 0,
    this.scenery = Scenery.none,
    this.trace = Trace.none,
    this.path = false,
    this.road = RoadKind.dirt,
    this.cottage,
    this.cottageId,
    this.place,
    this.placeId,
  });

  String? get buildingId => cottageId ?? placeId;
  bool get clearable =>
      terrain == Terrain.forest ||
      terrain == Terrain.marsh ||
      scenery == Scenery.oak;

  // Keep ordinary terrain keys allocation-free. Each field gets a distinct
  // place in the number. Only buildings need an identity in the key.
  Object _paletteKey(String? identity) {
    var key = grass * Terrain.values.length + terrain.index;
    key = key * (BridgeAxis.values.length + 1) + (bridge?.index ?? -1) + 1;
    key = key * Scenery.values.length + scenery.index;
    key = key * Trace.values.length + trace.index;
    key = key * 2 + (path ? 1 : 0);
    key = key * RoadKind.values.length + road.index;
    if (cottage == null && place == null && placeId == null) return key;
    return (key, cottage, identity, place, placeId);
  }

  List<Object?> toJson([String? identity]) => [
    'grass$grass',
    scenery.name,
    trace.name,
    path,
    cottage == null ? null : 'cottage$cottage',
    cottage == null ? null : identity ?? cottageId,
    place?.name,
    placeId,
    if (terrain != Terrain.ground || bridge != null) ...[
      path ? road.name : null,
      terrain.name,
      bridge?.name,
    ] else if (path && road != RoadKind.dirt)
      road.name,
  ];
}

int variation(int seed, Cell c, int salt) {
  // bounded integer arithmetic gives the same variants in the VM and JavaScript.
  var n = (seed + c.x * 193 + c.y * 389 + salt * 997) % 2147483647;
  n = (n * 48271) % 2147483647;
  return n;
}

class Landscape {
  final int seed, width, height;
  final GenerationInfo? generation;
  final List<LandParcel> parcels;
  final List<Cell> villageRoots;
  final int baseWidth, baseHeight;
  final List<Lot> lots;
  final int nextCottageId;
  Landscape(
    this.seed,
    this.width,
    this.height,
    Iterable<Lot> lots, {
    this.nextCottageId = 1,
    this.generation,
    LandParcel? parcel,
    List<LandParcel>? parcels,
    Iterable<Cell> villageRoots = const [],
    int? baseWidth,
    int? baseHeight,
  }) : lots = List.unmodifiable(lots),
       villageRoots = List.unmodifiable(villageRoots),
       parcels = List.unmodifiable(parcels ?? [?parcel]),
       baseWidth = baseWidth ?? parcel?.start ?? width,
       baseHeight = baseHeight ?? height;
  LandParcel? get parcel => parcels.lastOrNull;
  // parcels are immutable; tile and route lookups share their derived bounds.
  late final int left = parcels.fold(
    0,
    (value, p) => p.start < value ? p.start : value,
  );
  late final int top = parcels.fold(
    0,
    (value, p) => p.top < value ? p.top : value,
  );
  int get right => left + width;
  int get bottom => top + height;
  int indexOf(Cell cell) => (cell.y - top) * width + cell.x - left;
  Cell cellAtIndex(int index) =>
      Cell(left + index % width, top + index ~/ width);
  EnvironmentPreset? biomeAt(Cell cell) {
    for (var i = 0; i < parcels.length; i++) {
      final parcel = parcels[i];
      if (parcel.contains(cell.x, cell.y)) return parcel.biome;
    }
    return generation?.preset;
  }

  LandParcel adjoining(LandDirection direction, EnvironmentPreset biome) =>
      switch (direction) {
        LandDirection.east => LandParcel.area(
          right,
          top,
          LandParcel.span,
          height,
          biome,
          direction,
        ),
        LandDirection.west => LandParcel.area(
          left - LandParcel.span,
          top,
          LandParcel.span,
          height,
          biome,
          direction,
        ),
        LandDirection.south => LandParcel.area(
          left,
          bottom,
          width,
          LandParcel.span,
          biome,
          direction,
        ),
        LandDirection.north => LandParcel.area(
          left,
          top - LandParcel.span,
          width,
          LandParcel.span,
          biome,
          direction,
        ),
      };
  bool canExpand(LandDirection direction) => direction.horizontal
      ? width + LandParcel.span <= LandParcel.maxWidth
      : height + LandParcel.span <= LandParcel.maxHeight;
  Landscape appendParcel(
    LandParcel addition,
    List<Lot> terrain, {
    int? counter,
    Iterable<Cell> roots = const [],
  }) {
    final west = addition.start < left ? addition.start : left;
    final north = addition.top < top ? addition.top : top;
    final w = width + (addition.direction.horizontal ? LandParcel.span : 0);
    final h = height + (addition.direction.horizontal ? 0 : LandParcel.span);
    final merged = List<Lot>.filled(w * h, terrain.first);
    for (var y = 0; y < height; y++) {
      final start = (top - north + y) * w + left - west;
      merged.setRange(start, start + width, lots, y * width);
    }
    for (var y = 0; y < addition.height; y++) {
      final start = (addition.top - north + y) * w + addition.start - west;
      merged.setRange(
        start,
        start + addition.width,
        terrain,
        y * addition.width,
      );
    }
    return Landscape(
      seed,
      w,
      h,
      merged,
      nextCottageId: counter == null || nextCottageId > counter
          ? nextCottageId
          : counter,
      generation: generation,
      parcels: [...parcels, addition],
      villageRoots: [...villageRoots, ...roots],
      baseWidth: baseWidth,
      baseHeight: baseHeight,
    )..closeRoads(closures);
  }

  Cell get arrival => Cell(0, baseHeight ~/ 2);
  bool contains(Cell c) =>
      c.x >= left && c.x < right && c.y >= top && c.y < bottom;
  Lot at(Cell c) => lots[indexOf(c)];
  Iterable<Cell> get cells sync* {
    for (var y = top; y < bottom; y++) {
      for (var x = left; x < right; x++) {
        yield Cell(x, y);
      }
    }
  }

  factory Landscape.create([int seed = 202]) {
    const w = 40, h = 30;
    return Landscape(seed, w, h, [
      for (var y = 0; y < h; y++)
        for (var x = 0; x < w; x++)
          Lot(
            grass: (variation(seed, Cell(x, y), 1) ~/ 37) % 2,
            path: y == h ~/ 2 && x <= 7,
            scenery: (x <= 19 && y >= 11 && y <= 19)
                ? Scenery.none
                : variation(seed, Cell(x, y), 2) % 19 == 0
                ? Scenery.oak
                : variation(seed, Cell(x, y), 3) % 29 == 0
                ? Scenery.vegetables
                : Scenery.none,
          ),
    ]);
  }

  Map<Cell, (Cell, double)> _ferryLinks = const {};
  int connectivityRevision = 0;
  bool Function(Cell)? waterOccupied;
  double? ferryCost(Cell from, Cell to) =>
      _ferryLinks[from]?.$1 == to ? _ferryLinks[from]!.$2 : null;
  bool setFerryLinks(Map<Cell, (Cell, double)> next) {
    if (next.length == _ferryLinks.length &&
        next.entries.every((e) => _ferryLinks[e.key] == e.value)) {
      return false;
    }
    _ferryLinks = Map.unmodifiable(next);
    connectivityRevision++;
    _activePaths = null;
    _arrivalPaths = null;
    _access.clear();
    _arrivalOrigins.clear();
    return true;
  }

  Set<Cell>? _activePaths, _arrivalPaths;
  final Map<int, Cell?> _access = {};
  final Map<Cell, Cell> _arrivalOrigins = {};
  Set<Cell> get activePaths => _activePaths ??= _connected();
  Set<Cell> get arrivalPaths => villageRoots.isEmpty
      ? activePaths
      : _arrivalPaths ??= pathComponent(arrival);
  // temporary hazards never enter concrete terrain saves or construction history.
  Set<Cell> closures = const {};
  void closeRoads(Set<Cell> cells) {
    connectivityRevision++;
    if (cells.isEmpty && closures.isEmpty) return;
    closures = Set.unmodifiable(cells);
    _activePaths = null;
    _arrivalPaths = null;
    _access.clear();
    _arrivalOrigins.clear();
  }

  late final Set<Cell> completeBridgeCells = _completeBridges();
  bool navigableWater(Cell c) =>
      contains(c) && at(c).terrain == Terrain.water && at(c).bridge == null;

  late final Set<Cell> oceanWater = Set.unmodifiable(
    _coastalWater(underBridges: true).keys,
  );
  late final Map<Cell, Cell?> _sailingCourse = _coastalWater(
    underBridges: false,
  );
  bool reachesSea(Cell c) => _sailingCourse.containsKey(c);

  Map<Cell, Cell?> _coastalWater({required bool underBridges}) {
    final preset = generation?.preset;
    if (preset != EnvironmentPreset.saltCoast &&
        preset != EnvironmentPreset.tidalIsles &&
        preset != EnvironmentPreset.graniteFjord) {
      return {};
    }
    // The fjord's original mouth retains its connection as parcels grow north.
    final fjord = preset == EnvironmentPreset.graniteFjord;
    final mouth = fjord ? 0 : top;
    bool eligible(Cell c) =>
        contains(c) &&
        at(c).terrain == Terrain.water &&
        (underBridges || navigableWater(c));
    final course = <Cell, Cell?>{
      for (var x = fjord ? 17 : left; x < (fjord ? 27 : right); x++)
        if (eligible(Cell(x, mouth))) Cell(x, mouth): null,
    };
    final queue = Queue<Cell>.of(course.keys);
    while (queue.isNotEmpty) {
      final current = queue.removeFirst();
      for (final next in current.neighbours) {
        if (!eligible(next) || course.containsKey(next)) continue;
        course[next] = current;
        queue.add(next);
      }
    }
    return course;
  }

  Cell? berth(Cell shore, {bool sailing = false}) =>
      shore.neighbours.where(sailing ? reachesSea : navigableWater).firstOrNull;

  Iterable<Cell> courseToSea(Cell berth) sync* {
    for (Cell? cell = berth; cell != null; cell = _sailingCourse[cell]) {
      if (!reachesSea(cell)) return;
      yield cell;
    }
  }

  late final Set<Cell> floodRisk = {
    for (final c in cells.where((c) => at(c).terrain == Terrain.water))
      for (var dy = -2; dy <= 2; dy++)
        for (var dx = -2; dx <= 2; dx++)
          if (dx.abs() + dy.abs() <= 2 && contains(Cell(c.x + dx, c.y + dy)))
            Cell(c.x + dx, c.y + dy),
  };
  Set<Cell> _completeBridges() {
    final valid = <Cell>{};
    for (var i = 0; i < lots.length; i++) {
      final axis = lots[i].bridge;
      if (axis == null) continue;
      final c = cellAtIndex(i);
      if (valid.contains(c)) continue;
      final dx = axis == BridgeAxis.horizontal ? 1 : 0, dy = 1 - dx;
      Cell offset(Cell p, int n) => Cell(p.x + dx * n, p.y + dy * n);
      var start = c;
      while (contains(offset(start, -1)) &&
          at(offset(start, -1)).bridge == axis) {
        start = offset(start, -1);
      }
      final span = <Cell>[];
      var end = start;
      while (contains(end) && at(end).bridge == axis) {
        span.add(end);
        end = offset(end, 1);
      }
      final bank = offset(start, -1);
      bool landRoad(Cell p) =>
          contains(p) &&
          at(p).path &&
          at(p).bridge == null &&
          at(p).terrain.roadAllowed;
      if (span.length <= 6 && landRoad(bank) && landRoad(end)) {
        valid.addAll(span);
      }
    }
    return Set.unmodifiable(valid);
  }

  bool roadCell(Cell c) {
    if (!contains(c)) return false;
    if (closures.contains(c)) return false;
    final lot = at(c);
    return lot.path &&
        (lot.bridge != null
            ? completeBridgeCells.contains(c)
            : lot.terrain.roadAllowed ||
                  lot.terrain == Terrain.rock && lot.road.mountainPass);
  }

  bool physicalRoadStep(Cell from, Cell to) =>
      contains(from) &&
      roadCell(to) &&
      (from.x - to.x).abs() + (from.y - to.y).abs() == 1 &&
      _aligned(from, to) &&
      _aligned(to, from);
  bool roadStep(Cell from, Cell to) =>
      physicalRoadStep(from, to) ||
      contains(from) && roadCell(to) && ferryCost(from, to) != null;
  bool _aligned(Cell c, Cell n) =>
      at(c).bridge == null ||
      (at(c).bridge == BridgeAxis.horizontal ? c.y == n.y : c.x == n.x);
  Iterable<Cell> pathNeighbours(Cell c, {bool ferries = true}) sync* {
    yield* c.neighbours.where(
      (n) => roadCell(n) && _aligned(n, c) && (!contains(c) || _aligned(c, n)),
    );
    final ferry = ferries ? _ferryLinks[c]?.$1 : null;
    if (ferry != null && roadCell(c) && roadCell(ferry)) yield ferry;
  }

  Set<Cell> _connected() {
    final connected = <Cell>{};
    for (final root in [arrival, ...villageRoots]) {
      if (!connected.contains(root)) connected.addAll(pathComponent(root));
    }
    return Set.unmodifiable(connected);
  }

  Cell arrivalFor(Cell home) {
    // the main entrance is also the fallback when no other root is reachable.
    if (villageRoots.isEmpty) return arrival;
    return contains(home)
        ? _arrivalOrigins.putIfAbsent(home, () => _findArrivalOrigin(home))
        : _findArrivalOrigin(home);
  }

  Cell _findArrivalOrigin(Cell home) {
    final access = localAccess(home);
    if (access == null) return arrival;
    final component = pathComponent(access);
    final roots = [arrival, ...villageRoots].where(component.contains).toList();
    roots.sort(
      (a, b) => ((a.x - home.x).abs() + (a.y - home.y).abs()).compareTo(
        (b.x - home.x).abs() + (b.y - home.y).abs(),
      ),
    );
    return roots.firstOrNull ?? arrival;
  }

  Set<Cell> pathComponent(Cell start) {
    final result = <Cell>{};
    final queue = Queue<Cell>()..add(start);
    while (queue.isNotEmpty) {
      final c = queue.removeFirst();
      if (!contains(c) || !roadCell(c) || !result.add(c)) continue;
      queue.addAll(pathNeighbours(c));
    }
    return Set.unmodifiable(result);
  }

  List<Cell>? pathRoute(Cell start, Cell goal) {
    if (!contains(start) ||
        !contains(goal) ||
        !roadCell(start) ||
        !roadCell(goal)) {
      return null;
    }
    final previous = <Cell, Cell?>{start: null};
    final queue = Queue<Cell>()..add(start);
    while (queue.isNotEmpty) {
      final c = queue.removeFirst();
      if (c == goal) {
        final route = <Cell>[];
        for (Cell? n = goal; n != null; n = previous[n]) {
          route.add(n);
        }
        return route.reversed.toList();
      }
      for (final n in pathNeighbours(c)) {
        if (!previous.containsKey(n)) {
          previous[n] = c;
          queue.add(n);
        }
      }
    }
    return null;
  }

  String cottageKey(Cell c) => at(c).cottageId ?? 'legacy-${c.x}-${c.y}';
  late final Map<String, Cell> cottages = Map.unmodifiable({
    for (var i = 0; i < lots.length; i++)
      if (lots[i].cottage != null)
        (lots[i].cottageId ?? cottageKey(cellAtIndex(i))): cellAtIndex(i),
  });
  late final Map<String, Cell> places = Map.unmodifiable({
    for (var i = 0; i < lots.length; i++)
      if (lots[i].place != null) lots[i].placeId!: cellAtIndex(i),
  });
  late final Map<Place, List<MapEntry<String, Cell>>> placesByKind =
      _indexPlaces();
  Map<Place, List<MapEntry<String, Cell>>> _indexPlaces() {
    final indexed = <Place, List<MapEntry<String, Cell>>>{};
    for (final entry in places.entries) {
      (indexed[at(entry.value).place!] ??= []).add(entry);
    }
    return Map.unmodifiable({
      for (final e in indexed.entries)
        e.key: List<MapEntry<String, Cell>>.unmodifiable(e.value),
    });
  }

  late final List<MapEntry<String, Cell>> workplaces = List.unmodifiable(
    places.entries.where((p) => at(p.value).place!.workCapacity > 0),
  );
  late final List<MapEntry<String, Cell>> venues = List.unmodifiable(
    places.entries.where(
      (p) =>
          at(p.value).place != Place.cargoWharf &&
          at(p.value).place!.visitorCapacity > 0,
    ),
  );
  late final Map<String, Cell> serviceVenues = Map.unmodifiable({
    for (final p in venues)
      if (at(p.value).place!.servesPortions) p.key: p.value,
  });
  bool occupied(Cell c) =>
      at(c).path || at(c).cottage != null || at(c).place != null;
  Landscape withCounter(int counter) =>
      Landscape(
          seed,
          width,
          height,
          lots,
          nextCottageId: counter,
          generation: generation,
          parcels: parcels,
          villageRoots: villageRoots,
          baseWidth: baseWidth,
          baseHeight: baseHeight,
        )
        ..closeRoads(closures)
        ..setFerryLinks(_ferryLinks)
        ..waterOccupied = waterOccupied;
  Cell? localAccess(Cell home, {Cell? from}) {
    for (final n in pathNeighbours(home)) {
      if (from == null || pathRoute(from, n) != null) return n;
    }
    return null;
  }

  Cell? access(Cell c) {
    // immutable terrain and shared closures determine access for every actor.
    // outside approach queries remain uncached, bounding this map by lot count.
    if (!contains(c)) return _findAccess(c);
    final index = indexOf(c);
    final value = _access[index];
    if (value != null || _access.containsKey(index)) return value;
    return _access[index] = _findAccess(c);
  }

  Cell? _findAccess(Cell c) {
    for (final n in pathNeighbours(c)) {
      if (activePaths.contains(n)) return n;
    }
    return null;
  }

  // bits N/E/S/W; cottage access adds a visual spur, never a network edge.
  int roadMask(Cell c) {
    var mask = 0;
    final ns = [
      Cell(c.x, c.y - 1),
      Cell(c.x + 1, c.y),
      Cell(c.x, c.y + 1),
      Cell(c.x - 1, c.y),
    ];
    for (var i = 0; i < ns.length; i++) {
      final n = ns[i];
      if (contains(n) &&
          (pathNeighbours(c).contains(n) ||
              ((at(n).cottage != null || at(n).place != null) &&
                  access(n) == c))) {
        mask |= 1 << i;
      }
    }
    if (c == arrival) mask |= 8;
    return mask;
  }

  Landscape replace(Cell c, Lot lot, {bool allocateCottage = false}) {
    final next = lots.toList();
    next[indexOf(c)] = lot;
    return Landscape(
        seed,
        width,
        height,
        next,
        nextCottageId: nextCottageId + (allocateCottage ? 1 : 0),
        generation: generation,
        parcels: parcels,
        villageRoots: villageRoots,
        baseWidth: baseWidth,
        baseHeight: baseHeight,
      )
      ..closeRoads(closures)
      ..setFerryLinks(_ferryLinks)
      ..waterOccupied = waterOccupied;
  }

  static const villageRootLimit = 24;

  bool _baseCell(Cell c) =>
      c.x >= 0 && c.y >= 0 && c.x < baseWidth && c.y < baseHeight;

  int get _villageRootVersion {
    final native =
        generation?.preset.newFrontier == true && generation!.version >= 6;
    final legacyLimit = generation?.preset.newFrontier == true ? 13 : 10;
    return villageRoots.length > legacyLimit ||
            !native && villageRoots.any(_baseCell)
        ? 2
        : 1;
  }

  Map<String, Object> headerJson() => {
    'schema': 3,
    'nextCottageId': nextCottageId,
    'seed': seed,
    if (generation != null) 'generation': generation!.toJson(),
    if (parcels.length == 1 && parcel!.legacy) 'parcel': parcel!.toJson(),
    if (parcels.isNotEmpty && !(parcels.length == 1 && parcel!.legacy))
      'expansion': {
        'version': 2,
        'baseWidth': baseWidth,
        'baseHeight': baseHeight,
        'parcels': parcels
            .map(
              (p) => LandParcel.area(
                p.start,
                p.top,
                p.width,
                p.height,
                p.biome,
                p.direction,
              ).toJson(),
            )
            .toList(),
      },
    if (villageRoots.isNotEmpty)
      'villageRoots': {
        'version': _villageRootVersion,
        'cells': [
          for (final root in villageRoots) [root.x, root.y],
        ],
      },
    'width': width,
    'height': height,
  };
  List<Object?> lotsJson() => [
    for (final c in cells)
      at(c).toJson(at(c).cottage != null ? cottageKey(c) : null),
  ];

  Map<String, Object> terrainPalette() {
    final palette = <List<Object?>>[];
    final indices = Uint8List(lots.length * 2);
    final entries = <Object, int>{};
    for (var i = 0; i < lots.length; i++) {
      final lot = lots[i];
      final identity = lot.cottage == null ? null : cottageKey(cellAtIndex(i));
      final key = lot._paletteKey(identity);
      var index = entries[key];
      if (index == null) {
        index = palette.length;
        entries[key] = index;
        palette.add(lot.toJson(identity));
      }
      indices[i * 2] = index >> 8;
      indices[i * 2 + 1] = index & 255;
    }
    return {
      r'$tiles': [palette, base64Encode(indices)],
    };
  }

  static List<dynamic> _expandTerrainPalette(Map raw, int size) {
    Never invalid() => throw const FormatException('Invalid terrain palette.');
    final table = raw[r'$tiles'];
    if (raw.length != 1 || table is! List || table.length != 2) invalid();
    final palette = table[0], encoded = table[1];
    if (palette is! List ||
        palette.isEmpty ||
        palette.length > size ||
        encoded is! String ||
        encoded.length != 4 * ((size * 2 + 2) ~/ 3)) {
      invalid();
    }
    final indices = base64Decode(encoded);
    if (indices.length != size * 2) invalid();
    return List.generate(size, (i) {
      final index = indices[i * 2] * 256 + indices[i * 2 + 1];
      return index < palette.length ? palette[index] : invalid();
    }, growable: false);
  }

  Map<String, Object> toJson() => {...headerJson(), 'lots': lotsJson()};
  String encode() => jsonEncode(toJson());

  factory Landscape.decode(String text) => decodeCheckpoint(text).$1;

  // validate the terrain and share the parsed checkpoint with the colony loader.
  static (Landscape, Map<String, dynamic>) decodeCheckpoint(Object source) {
    // nested towns are already parsed. keep the same per-town encoded size limit.
    final length = source is String ? source.length : jsonEncode(source).length;
    if (length > 2000000) {
      throw const FormatException('File is too large.');
    }
    final d = source is String ? jsonDecode(source) : source;
    if (d is! Map<String, dynamic> ||
        ![1, 2, 3, 4, 5, 6].contains(d['schema'])) {
      throw const FormatException('Unsupported landscape format.');
    }
    int integer(String key, int min, int max) {
      final v = d[key];
      if (v is! int || v < min || v > max) {
        throw FormatException('Invalid $key.');
      }
      return v;
    }

    final seed = integer('seed', 0, 2147483646);
    final expanded = d.containsKey('expansion');
    final w = integer('width', 16, expanded ? LandParcel.maxWidth : 80),
        h = integer('height', 12, expanded ? LandParcel.maxHeight : 60);
    final layout = decodeExpansion(d, w, h);
    final left = layout.$1.fold<int>(0, (n, p) => p.start < n ? p.start : n),
        top = layout.$1.fold<int>(0, (n, p) => p.top < n ? p.top : n);
    final legacy = d['schema'] == 1;
    final modern = [3, 4, 5, 6].contains(d['schema']);
    final nextId = legacy ? 1 : integer('nextCottageId', 1, 1000000000);
    final rawLots = d['lots'];
    final data = modern && rawLots is Map
        ? _expandTerrainPalette(rawLots, w * h)
        : rawLots;
    if (data is! List || data.length != w * h) {
      throw const FormatException('Invalid landscape dimensions.');
    }
    final lots = <Lot>[];
    final identities = <String>{};
    for (final row in data) {
      if (row is! List ||
          row.length !=
              (legacy
                  ? 5
                  : modern
                  ? (row.length == 11
                        ? 11
                        : row.length == 9
                        ? 9
                        : 8)
                  : 6) ||
          !['grass0', 'grass1'].contains(row[0]) ||
          !Scenery.values.any((s) => s.name == row[1]) ||
          !Trace.values.any((t) => t.name == row[2]) ||
          row[3] is! bool ||
          (row[4] != null &&
              !(modern ? Lot.homeTokens : const ['cottage0', 'cottage1'])
                  .contains(row[4]))) {
        throw const FormatException('Invalid terrain or content identifier.');
      }
      final extended = modern && row.length == 11;
      final l = Lot(
        terrain: extended
            ? Terrain.values.firstWhere(
                (t) => t.name == row[9],
                orElse: () => throw const FormatException('Invalid terrain.'),
              )
            : Terrain.ground,
        bridge: extended && row[10] != null
            ? BridgeAxis.values.firstWhere(
                (a) => a.name == row[10],
                orElse: () =>
                    throw const FormatException('Invalid bridge axis.'),
              )
            : null,
        grass: row[0] == 'grass0' ? 0 : 1,
        scenery: Scenery.values.firstWhere((s) => s.name == row[1]),
        trace: Trace.values.firstWhere((t) => t.name == row[2]),
        path: row[3],
        road: modern && (row.length == 9 || (extended && row[8] != null))
            ? RoadKind.values.firstWhere(
                (r) => r.name == row[8],
                orElse: () => throw const FormatException('Invalid road kind.'),
              )
            : RoadKind.dirt,
        cottage: row[4] == null ? null : Lot.homeTokens.indexOf(row[4]),
        cottageId: row[4] == null
            ? null
            : legacy
            ? 'legacy-${left + lots.length % w}-${top + lots.length ~/ w}'
            : row[5] is String
            ? row[5]
            : null,
        place: modern && row[6] != null
            ? Place.values.firstWhere(
                (p) => p.name == row[6],
                orElse: () => throw const FormatException('Invalid place.'),
              )
            : null,
        placeId: modern && row[7] is String ? row[7] : null,
      );
      if (extended &&
          ((l.bridge != null &&
                  (l.terrain != Terrain.water ||
                      !l.path ||
                      l.road != RoadKind.dirt)) ||
              (l.path &&
                  l.bridge == null &&
                  (l.road.mountainPass
                      ? l.terrain != Terrain.rock
                      : !l.terrain.roadAllowed)) ||
              ((l.cottage != null || l.place != null) &&
                  !l.terrain.buildable) ||
              (l.terrain == Terrain.forest && l.scenery != Scenery.oak) ||
              ((l.terrain == Terrain.water || l.terrain == Terrain.rock) &&
                  l.scenery != Scenery.none) ||
              (!l.path && row[8] != null))) {
        throw const FormatException('Inconsistent terrain footprint.');
      }
      if (l.road.mountainPass &&
          (!extended || !l.path || l.terrain != Terrain.rock)) {
        throw const FormatException('Mountain roads need a rock footprint.');
      }
      if (row.length == 9 && !l.path) {
        throw const FormatException('Road kind without a road.');
      }
      if (modern &&
          ((l.place == null) != (row[7] == null) ||
              (l.place != null &&
                  (l.placeId == null ||
                      l.cottage != null ||
                      l.path ||
                      l.scenery != Scenery.none ||
                      l.trace != Trace.pad)))) {
        throw const FormatException('Invalid place footprint or identity.');
      }
      if (l.place != null &&
          (!RegExp('^${l.place!.name}-[0-9]+\$').hasMatch(l.placeId!) ||
              !identities.add(l.placeId!) ||
              int.parse(l.placeId!.split('-').last) < 1 ||
              int.parse(l.placeId!.split('-').last) >= nextId)) {
        throw const FormatException('Invalid or duplicate place identity.');
      }
      if (!legacy && row[4] == null && row[5] != null) {
        throw const FormatException('Orphan cottage identity.');
      }
      if (l.cottage != null) {
        final id = l.cottageId;
        if (id == null ||
            !RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(id) ||
            !identities.add(id)) {
          throw const FormatException('Invalid or duplicate cottage identity.');
        }
        if (id.startsWith('home-')) {
          final number = int.tryParse(id.substring(5));
          if (number == null || number < 1 || number >= nextId) {
            throw const FormatException('Invalid cottage identity counter.');
          }
        }
      }
      if ((l.path && l.cottage != null) ||
          ((l.path || l.cottage != null) && l.scenery != Scenery.none) ||
          (l.path && l.trace != Trace.none) ||
          (l.cottage != null && l.trace != Trace.pad)) {
        throw const FormatException('Overlapping or inconsistent contents.');
      }
      lots.add(l);
    }
    final generation = d.containsKey('generation')
        ? GenerationInfo.decode(d['generation'])
        : null;
    if (generation != null &&
        (generation.seed != seed || layout.$2 != 40 || layout.$3 != 30)) {
      throw const FormatException(
        'Generation metadata does not match this world.',
      );
    }
    final villageRoots = <Cell>[];
    if (d['villageRoots'] != null) {
      final raw = d['villageRoots'];
      if (raw is! Map ||
          ![1, 2].contains(raw['version']) ||
          raw['cells'] is! List ||
          raw['cells'].length >
              (raw['version'] == 2
                  ? villageRootLimit
                  : generation?.preset.newFrontier == true
                  ? 13
                  : 10)) {
        throw const FormatException('Invalid village arrival points.');
      }
      for (final value in raw['cells']) {
        if (value is! List ||
            value.length != 2 ||
            value.any((n) => n is! int)) {
          throw const FormatException('Invalid village arrival point.');
        }
        final root = Cell(value[0], value[1]);
        final base =
            (raw['version'] == 2 ||
                generation?.preset.newFrontier == true &&
                    generation!.version >= 6) &&
            root.x >= 0 &&
            root.y >= 0 &&
            root.x < layout.$2 &&
            root.y < layout.$3;
        if ((!base && !layout.$1.any((p) => p.contains(root.x, root.y))) ||
            villageRoots.contains(root)) {
          throw const FormatException(
            'Village arrival outside purchased land or duplicated.',
          );
        }
        villageRoots.add(root);
      }
    }
    final result = Landscape(
      seed,
      w,
      h,
      lots,
      nextCottageId: nextId,
      generation: generation,
      parcels: layout.$1,
      villageRoots: villageRoots,
      baseWidth: layout.$2,
      baseHeight: layout.$3,
    );
    if (!result.roadCell(result.arrival)) {
      throw const FormatException('The arrival path is missing.');
    }
    return (result, d);
  }
}

class Placement {
  final Landscape before;
  final Landscape? after;
  final Cell cell;
  final String message;
  final Cell? access;
  final Cell? movingFrom;
  final int? charge;
  Placement(
    this.before,
    this.after,
    this.cell,
    this.message, [
    this.access,
    this.movingFrom,
    this.charge,
  ]);
  bool get valid => after != null;
  int get cost {
    if (!valid) return 0;
    if (charge != null) return charge!;
    final lot = after!.at(cell);
    if (!lot.path && lot.cottage == null && lot.place == null) return 0;
    return Rules.cost(
      lot.place?.name ??
          (lot.cottage != null
              ? Tool.homeTool(lot.cottage!).name
              : lot.road == RoadKind.stone
              ? 'stoneRoad'
              : lot.road == RoadKind.gardenPath
              ? 'gardenPath'
              : 'path'),
    );
  }

  late final List<Cell> _affected = _findAffected().toList(growable: false);
  Iterable<Cell> get affected => _affected;
  Iterable<Cell> _findAffected() sync* {
    if (after == null) return;
    for (final c in before.cells) {
      if (c == cell ||
          c == movingFrom ||
          ((before.at(c).path || after!.at(c).path) &&
              (before.at(c).path != after!.at(c).path ||
                  before.roadMask(c) != after!.roadMask(c) ||
                  before.activePaths.contains(c) !=
                      after!.activePaths.contains(c))) ||
          ((before.at(c).cottage != null || before.at(c).place != null) &&
              before.access(c) != after!.access(c))) {
        yield c;
      }
    }
  }
}

Tool? buildingTool(Lot lot) => lot.cottage != null
    ? Tool.homeTool(lot.cottage!)
    : lot.place == null
    ? null
    : Tool.values.firstWhere((t) => t.place == lot.place);

Tool? copyTileTool(Lot lot) =>
    buildingTool(lot) ??
    (lot.bridge != null
        ? Tool.bridge
        : lot.path
        ? Tool.values.firstWhere((t) => t.isRoad && t.roadKind == lot.road)
        : lot.scenery == Scenery.oak
        ? Tool.plant
        : null);

Placement evaluateMove(Landscape world, Cell from, Cell to) {
  Placement no(String why) => Placement(world, null, to, why, null, from);
  if (!world.contains(from) || buildingTool(world.at(from)) == null) {
    return no('Choose an existing building.');
  }
  if (from == to) return no('Choose another plot · Escape cancels.');
  final original = world.at(from);
  final vacated = evaluate(world, Tool.remove, from).after!;
  final placement = evaluate(vacated, buildingTool(original)!, to);
  if (!placement.valid) return no(placement.message);
  final destination = world.at(to);
  final after = vacated.replace(
    to,
    Lot(
      grass: destination.grass,
      terrain: destination.terrain,
      trace: Trace.pad,
      cottage: original.cottage,
      cottageId: original.cottage == null ? null : world.cottageKey(from),
      place: original.place,
      placeId: original.placeId,
    ),
  );
  return Placement(
    world,
    after,
    to,
    'Move ${buildingTool(original)!.label} · Free · click to place · Escape cancels',
    after.access(to),
    from,
    0,
  );
}

int nearbyWater(Landscape world, Cell cell, int range) {
  var water = 0;
  for (var y = -range; y <= range; y++) {
    for (var x = -range + y.abs(); x <= range - y.abs(); x++) {
      final c = Cell(cell.x + x, cell.y + y);
      if (world.contains(c) &&
          world.at(c).terrain == Terrain.water &&
          !world.at(c).path) {
        water++;
      }
    }
  }
  return water;
}

int nearbyTimber(Landscape world, Cell cell) {
  var count = 0;
  final queue = <(Cell, int)>[(cell, 0)], seen = <Cell>{cell};
  for (var i = 0; i < queue.length; i++) {
    final (current, depth) = queue[i];
    if (depth >= 3) continue;
    for (final at in current.neighbours) {
      if (!world.contains(at) || !seen.add(at)) continue;
      final lot = world.at(at);
      if ([
        Place.shadeGrove,
        Place.palmGrove,
        Place.coniferGrove,
      ].contains(lot.place)) {
        count++;
        continue;
      }
      if (lot.terrain == Terrain.rock ||
          lot.terrain == Terrain.water ||
          lot.cottage != null ||
          lot.place != null) {
        continue;
      }
      if (lot.terrain == Terrain.forest || lot.scenery == Scenery.oak) count++;
      queue.add((at, depth + 1));
    }
  }
  return count;
}

bool _shortRidge(Landscape world, Cell cell) {
  for (final (dx, dy) in const [(1, 0), (0, 1)]) {
    final first = Cell(cell.x - dx, cell.y - dy);
    final second = Cell(cell.x + dx, cell.y + dy);
    if (!world.activePaths.contains(first) &&
        !world.activePaths.contains(second)) {
      continue;
    }
    var width = 1, dryBanks = 0;
    for (final direction in [-1, 1]) {
      for (var distance = 1; distance <= 3; distance++) {
        final next = Cell(
          cell.x + dx * distance * direction,
          cell.y + dy * distance * direction,
        );
        if (!world.contains(next)) break;
        final lot = world.at(next);
        if (lot.terrain == Terrain.rock) {
          width++;
          continue;
        }
        if (lot.terrain == Terrain.ground &&
            lot.buildingId == null &&
            lot.scenery != Scenery.oak) {
          dryBanks++;
        }
        break;
      }
    }
    if (width <= 3 && dryBanks == 2) return true;
  }
  return false;
}

Placement evaluate(
  Landscape world,
  Tool tool,
  Cell c, {
  Map<String, BuildingCondition>? conditions,
  bool Function(String)? unsafe,
  bool Function(Tool)? available,
  bool Function(Cell)? mountainCrew,
}) {
  Placement no(String why) => Placement(world, null, c, why);
  if (!world.contains(c)) return no('Stay within the landscape.');
  if (available != null && !available(tool)) {
    return no('Look for ${tool.label} in the tech tree or a seasonal letter.');
  }
  final old = world.at(c);
  if (tool == Tool.bridge) {
    return no('Drag from a land bank across water to the opposite bank.');
  }
  if (tool == Tool.clear) {
    if (world.occupied(c)) {
      return no('Remove the road or building before preparing this ground.');
    }
    if (!old.clearable) {
      return no('Clear prepares trees or wet ground; water and rock stay.');
    }
    return Placement(
      world,
      world.replace(
        c,
        Lot(
          grass: old.grass,
          trace: old.trace == Trace.none ? Trace.scar : old.trace,
        ),
      ),
      c,
      'Prepare ${old.terrain == Terrain.marsh ? 'wet ground' : 'woodland'} · 1 coin',
      null,
      null,
      1000,
    );
  }
  if (tool == Tool.plant) {
    if (world.occupied(c) ||
        old.scenery != Scenery.none ||
        old.terrain != Terrain.ground) {
      return no(
        'Plant on empty ordinary ground, away from roads and buildings.',
      );
    }
    return Placement(
      world,
      world.replace(
        c,
        Lot(
          grass: old.grass,
          terrain: Terrain.forest,
          scenery: Scenery.oak,
          trace: old.trace,
        ),
      ),
      c,
      'Plant a tree · 1 coin',
      null,
      null,
      1000,
    );
  }
  if (tool == Tool.repair) {
    final id = old.buildingId, record = conditions?[old.buildingId];
    if (id == null || record == null || record.health == 100) {
      return no('Choose a damaged building.');
    }
    if (unsafe?.call(id) ?? false) {
      return no(
        'The incident is still active here. Wait until it is safe to repair.',
      );
    }
    return Placement(
      world,
      world,
      c,
      'Repair ${old.place?.label ?? 'Cottage'} · ${Rules.exactCoins(record.repairCost)} coins · restores operation',
      null,
      null,
      record.repairCost,
    );
  }
  if (tool == Tool.remove) {
    if (c == world.arrival) return no('The arrival lane is protected.');
    if (!old.path && old.cottage == null && old.place == null) {
      if (old.clearable) return no('Choose Clear to prepare this ground.');
      return no('Nothing to remove here.');
    }
    final next = world.replace(
      c,
      Lot(
        grass: old.grass,
        terrain: old.terrain,
        trace: old.path ? Trace.scar : Trace.pad,
      ),
    );
    final lost = world.cells
        .where(
          (n) =>
              world.at(n).cottage != null &&
              world.access(n) != null &&
              next.access(n) == null,
        )
        .length;
    return Placement(
      world,
      next,
      c,
      old.path
          ? 'Remove path${lost > 0 ? ' · $lost ${lost == 1 ? 'cottage loses' : 'cottages lose'} access' : ''} · leaves a scar'
          : 'Remove ${old.place?.label ?? 'cottage'} · leaves a buildable pad',
    );
  }
  if (old.bridge != null) {
    return no('Use Remove for bridges; complete a crossing with Bridge.');
  }
  if (tool == Tool.mountainCut || tool == Tool.retainedPass) {
    if (old.terrain != Terrain.rock ||
        world.biomeAt(c) == EnvironmentPreset.caverns) {
      return no('Choose surface mountain rock. Caverns use their own routes.');
    }
    if (!(mountainCrew?.call(c) ?? true)) {
      return no('Staff a connected Survey Camp within eight tiles first.');
    }
    if (tool == Tool.retainedPass) {
      if (!old.path || old.road != RoadKind.mountainCut) {
        return no('Lay a Mountain Cut here before adding retaining stone.');
      }
    } else if (old.path || !_shortRidge(world, c)) {
      return no(
        'Start at a connected lane and cut straight through at most three rock tiles between dry banks.',
      );
    }
    return Placement(
      world,
      world.replace(
        c,
        Lot(
          grass: old.grass,
          terrain: Terrain.rock,
          path: true,
          road: tool.roadKind,
        ),
      ),
      c,
      tool == Tool.mountainCut
          ? 'Cut the surveyed ridge'
          : 'Retain the mountain road',
      null,
      null,
      Rules.cost(tool.name),
    );
  }
  if (tool == Tool.quarry &&
      !c.neighbours.any(
        (n) => world.contains(n) && world.at(n).terrain == Terrain.rock,
      )) {
    return no('Build the Quarry next to surface rock and a connected road.');
  }
  if (tool == Tool.surveyCamp &&
      !c.neighbours.any(
        (n) => world.contains(n) && world.at(n).terrain == Terrain.rock,
      )) {
    return no(
      'Build the Survey Camp next to surface rock and a connected road.',
    );
  }
  if (tool.isRoad && !old.terrain.roadAllowed ||
      !tool.isRoad && !old.terrain.buildable) {
    if (tool.isRoad &&
        old.terrain == Terrain.rock &&
        world.generation?.preset != EnvironmentPreset.caverns) {
      return no(
        'Research Mountain Surveying to cut a road through a narrow ridge.',
      );
    }
    return no(old.terrain.instruction);
  }
  if ([Tool.lanternRoad, Tool.mineTrack, Tool.mineDepot].contains(tool) &&
      world.generation?.preset != EnvironmentPreset.caverns) {
    return no('Lantern Roads belong in Underground Caverns.');
  }
  if (tool.isRoad && old.path) {
    if (old.road == tool.roadKind) {
      return no('This road already has that surface.');
    }
    return Placement(
      world,
      world.replace(
        c,
        Lot(
          grass: old.grass,
          terrain: old.terrain,
          path: true,
          road: tool.roadKind,
        ),
      ),
      c,
      'Change to ${tool.label} · ${Rules.coins(Rules.cost(tool.name))} coins',
    );
  }
  if (world.occupied(c)) return no('This ground is occupied.');
  if (old.scenery == Scenery.oak) return no('A tree occupies this ground.');
  if (tool == Tool.cistern &&
      !c.neighbours.any(
        (n) =>
            world.contains(n) &&
            world.at(n).terrain == Terrain.water &&
            !world.at(n).path,
      )) {
    return no('A Cistern needs adjacent open water and a connected path.');
  }
  if (tool == Tool.trough) {
    final seen = <Cell>{c}, queue = <Cell>[c];
    for (var i = 0; i < queue.length; i++) {
      for (final n in queue[i].neighbours) {
        if (world.contains(n) &&
            world.at(n).place == Place.trough &&
            seen.add(n)) {
          queue.add(n);
        }
      }
    }
    if (seen.any((n) => n.x != c.x) && seen.any((n) => n.y != c.y)) {
      return no(
        'Troughs support straight runs only; leave a gap between lines.',
      );
    }
  }
  if (tool == Tool.lumberCamp && nearbyTimber(world, c) == 0) {
    return no('A Lumber Camp needs standing woodland within 3 cells.');
  }
  if (tool == Tool.duckPond &&
      !c.neighbours.any(
        (cell) =>
            world.contains(cell) &&
            world.at(cell).terrain == Terrain.water &&
            !world.at(cell).path,
      )) {
    return no('A Duck Pond needs adjacent water and a connected road.');
  }
  if (tool == Tool.wetlandSanctuary && nearbyWater(world, c, 2) < 3) {
    return no(
      'A Hippo Sanctuary needs at least three water cells within two tiles.',
    );
  }
  if (tool == Tool.ferryLanding && world.berth(c) == null) {
    return no(
      'A Ferry Landing needs adjacent unbridged water and a road on its bank.',
    );
  }
  if (tool == Tool.fishingWharf && world.berth(c) == null) {
    return no('A Fishing Wharf needs adjoining water with a clear berth.');
  }
  if (tool == Tool.cargoWharf && world.berth(c, sailing: true) == null) {
    return no('A Cargo Wharf needs a clear water route to the open sea.');
  }
  final environment = world.generation?.preset;
  if (tool == Tool.garden && !frontierFarmSuitable(world, c)) {
    return no(
      'This frontier Farm needs water within ${world.biomeAt(c) == EnvironmentPreset.sunlands ? 4 : 3} cells.',
    );
  }
  if ([Tool.mineralWorks, Tool.mushroomFarm, Tool.lanternRoad].contains(tool) &&
      environment != EnvironmentPreset.caverns &&
      !(tool == Tool.mineralWorks &&
          environment == EnvironmentPreset.emberlands)) {
    return no(
      '${tool.label} belongs in Underground Caverns${tool == Tool.mineralWorks ? ' or Emberlands' : ''}.',
    );
  }
  if (tool == Tool.mineralWorks &&
      !c.neighbours.any(
        (n) => world.contains(n) && world.at(n).terrain == Terrain.rock,
      )) {
    return no('Mineral Works need adjoining rock.');
  }
  if (tool == Tool.garden && environment == EnvironmentPreset.caverns) {
    return no(
      'Underground farming needs Mushroom Farms; Workshops and trade also support a town.',
    );
  }
  if (environment == EnvironmentPreset.caverns &&
      [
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
        Tool.ferryLanding,
        Tool.ancientColumn,
        Tool.ceremonialGate,
        Tool.memorial,
        Tool.wellCourt,
        Tool.kennel,
        Tool.pasture,
        Tool.chickenCoop,
        Tool.apiary,
        Tool.loadingYard,
        Tool.granary,
        Tool.quarry,
        Tool.storehouse,
        Tool.fishingWharf,
      ].contains(tool)) {
    return no('${tool.label} needs outdoor ground.');
  }
  if (tool == Tool.garden &&
      environment == EnvironmentPreset.tundra &&
      c.y < 11) {
    return no(
      'The northern frost shelf cannot support a Farm. Use the sheltered southern ground.',
    );
  }
  if (tool == Tool.ferryLanding) {
    final local = world.localAccess(c);
    final apron =
        local ??
        c.neighbours
            .where(
              (n) =>
                  world.contains(n) &&
                  world.at(n).terrain.roadAllowed &&
                  !world.occupied(n) &&
                  world.at(n).scenery != Scenery.oak,
            )
            .firstOrNull;
    if (apron == null) {
      return no('Leave clear land beside the landing for a road approach.');
    }
    var next = world.replace(
      c,
      Lot(
        grass: old.grass,
        terrain: old.terrain,
        trace: Trace.pad,
        place: Place.ferryLanding,
        placeId: 'ferryLanding-${world.nextCottageId}',
      ),
      allocateCottage: true,
    );
    if (local == null) {
      final lot = world.at(apron);
      next = next.replace(
        apron,
        Lot(grass: lot.grass, terrain: lot.terrain, path: true),
      );
    }
    return Placement(
      world,
      next,
      c,
      'Place Ferry Landing with a road approach',
      apron,
    );
  }
  if ([Tool.frontierGate, Tool.wideFrontierGate].contains(tool)) {
    final entrance = Cell(c.x + 1, c.y);
    if (!world.contains(entrance) ||
        !world.at(entrance).path ||
        world.at(entrance).bridge != null ||
        world.at(entrance).terrain != Terrain.ground ||
        world.access(entrance) == null ||
        entrance == world.arrival ||
        world.villageRoots.contains(entrance) ||
        world.places.entries.any(
          (e) =>
              e.value.neighbours.contains(entrance) &&
              [
                Place.ferryLanding,
                Place.cargoWharf,
                Place.fishingWharf,
              ].contains(world.at(e.value).place),
        )) {
      return no(
        'A gate needs a connected ordinary dry road on its right, clear of arrival lanes and waterfront approaches.',
      );
    }
    if (world.places.entries.any(
      (e) =>
          [
            Place.frontierGate,
            Place.wideFrontierGate,
          ].contains(world.at(e.value).place) &&
          Cell(e.value.x + 1, e.value.y) == entrance,
    )) {
      return no('Keep each gate approach separate.');
    }
  }
  final access = world.access(c);
  if (access == null && boundaryTool(tool) && boundaryAccess(world, c)) {
    return Placement(
      world,
      world.replace(
        c,
        Lot(
          grass: old.grass,
          terrain: old.terrain,
          trace: Trace.pad,
          place: tool.place,
          placeId: '${tool.place!.name}-${world.nextCottageId}',
        ),
        allocateCottage: true,
      ),
      c,
      'Build ${tool.label} on connected boundary',
    );
  }
  if (access == null && !(tool.isRoad && world.villageRoots.contains(c))) {
    return no(
      tool.isRoad
          ? 'Extend a path connected to the arrival lane.'
          : 'This place needs an adjoining connected path.',
    );
  }
  final replacement = old.scenery == Scenery.vegetables
      ? ' · replaces plants'
      : '';
  final housing = tool == Tool.cottage
      ? variation(world.seed, c, 4) % 2
      : tool.housingVariant;
  return Placement(
    world,
    world.replace(
      c,
      Lot(
        grass: old.grass,
        terrain: old.terrain,
        path: tool.isRoad,
        road: tool.roadKind,
        trace: tool.isRoad ? Trace.none : Trace.pad,
        cottage: housing,
        cottageId: housing == null ? null : 'home-${world.nextCottageId}',
        place: tool.place,
        placeId: tool.place == null
            ? null
            : '${tool.place!.name}-${world.nextCottageId}',
      ),
      allocateCottage: !tool.isRoad,
    ),
    c,
    '${tool.isRoad ? 'Extend ${tool.label}' : 'Place ${tool.label}'}$replacement',
    access,
  );
}

class ConstructionEdit {
  final Landscape before, after;
  final int paid;
  final List<RepairChange> repairs;
  ConstructionEdit(
    this.before,
    this.after,
    this.paid, [
    this.repairs = const [],
  ]);
}

class ConstructionIntent {
  const ConstructionIntent(
    this.tool,
    this.cell,
    this.price, {
    this.from,
    this.prepare = false,
    this.move = false,
  });

  final Tool tool;
  final Cell cell;
  final int price;
  final Cell? from;
  final bool prepare, move;
}

class LandscapeSession {
  Landscape world;
  final Map<String, BuildingCondition> conditions = {};
  bool Function(String)? unsafeBuilding;
  bool Function(Tool)? available;
  bool Function(Cell)? mountainCrew;
  // a reason when the edit would strand people; refuses player road removal.
  String? Function(Landscape before, Landscape after)? stranding;
  double Function()? clock;
  // Layer 2b: coins cover half the price; delivered materials cover the rest.
  double costScale = 1;
  int charge(int full) => (full * costScale).round();
  BrushStroke? stroke;
  BuildingCondition condition(String id) =>
      conditions.putIfAbsent(id, () => BuildingCondition());
  Placement preview(Tool tool, Cell c) {
    final plan = evaluate(
      world,
      tool,
      c,
      conditions: conditions,
      unsafe: unsafeBuilding,
      available: available,
      mountainCrew: mountainCrew,
    );
    if (tool != Tool.remove || !plan.valid) return plan;
    final issue = stranding?.call(world, plan.after!);
    return issue == null ? plan : Placement(world, null, c, issue);
  }

  int revision = 0;
  int money;
  bool unlimited;
  String? historyError;
  Landscape get view => stroke?.staged ?? world;
  final List<ConstructionEdit> _undo = [], _redo = [];
  static const historyLimit = 80;
  LandscapeSession(
    this.world, {
    this.money = Rules.startingMoney,
    this.unlimited = false,
  });
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  bool commit(Placement plan) {
    if (stroke != null ||
        plan.movingFrom != null ||
        !identical(plan.before, world) ||
        !plan.valid) {
      return false;
    }
    final lot = plan.after!.at(plan.cell);
    final builtTool =
        buildingTool(lot) ??
        (lot.path
            ? Tool.values.firstWhere((t) => t.isRoad && t.roadKind == lot.road)
            : null);
    if (builtTool != null && !(available?.call(builtTool) ?? true)) {
      return false;
    }
    if (identical(plan.before, plan.after)) {
      final checked = preview(Tool.repair, plan.cell);
      if (!checked.valid) return false;
      beginStroke(Tool.repair, plan.cell);
      return finishStroke();
    }
    final price = unlimited ? 0 : charge(plan.cost);
    if (price > money) return false;
    return _commit(plan.after!, price);
  }

  bool relocate(Placement plan) {
    if (stroke != null ||
        plan.movingFrom == null ||
        !identical(plan.before, world) ||
        !plan.valid) {
      return false;
    }
    if (unsafeBuilding?.call(world.at(plan.movingFrom!).buildingId!) ?? false) {
      return false;
    }
    final checked = evaluateMove(world, plan.movingFrom!, plan.cell);
    if (!checked.valid) return false;
    return _commit(checked.after!, 0);
  }

  bool _safeFerryWater(Landscape next) =>
      world.waterOccupied == null ||
      next.cells.every(
        (c) =>
            next.at(c).bridge == null ||
            world.at(c).bridge != null ||
            !(world.waterOccupied?.call(c) ?? false),
      );
  bool _commit(Landscape next, int price) {
    if (!_safeFerryWater(next)) {
      historyError = 'Wait for the ferry to clear this crossing.';
      return false;
    }
    _undo.add(ConstructionEdit(world, next, price));
    if (_undo.length > historyLimit) _undo.removeAt(0);
    _redo.clear();
    world = next;
    money -= price;
    revision++;
    return true;
  }

  void _restore(Landscape next) {
    // durable identities are never reused after undo or a history branch.
    final counter = world.nextCottageId > next.nextCottageId
        ? world.nextCottageId
        : next.nextCottageId;
    world = next.withCounter(counter);
  }

  bool undo() {
    historyError = null;
    if (stroke != null) {
      cancelStroke();
      return false;
    }
    if (!canUndo) return false;
    if (!_safeFerryWater(_undo.last.before)) {
      historyError = 'Wait for the ferry to clear this crossing.';
      return false;
    }
    if (_undo.last.repairs.isEmpty) {
      final issue = stranding?.call(world, _undo.last.before);
      if (issue != null) {
        historyError = issue;
        return false;
      }
    }
    final edit = _undo.removeLast();
    if (edit.repairs.isNotEmpty) {
      if (edit.repairs.any(
        (r) =>
            condition(r.id).damageRevision != r.damageRevision ||
            condition(r.id).health != 100 ||
            condition(r.id).productive != r.productive ||
            condition(r.id).uses != r.uses ||
            (unsafeBuilding?.call(r.id) ?? false),
      )) {
        historyError = 'This repair has since been used or met another incident. Its completed work and cost stay forward; Undo again for earlier construction.';
        return false;
      }
      for (final r in edit.repairs) {
        condition(r.id).health = r.health;
      }
    } else {
      _restore(edit.before);
    }
    money += edit.paid;
    _redo.add(edit);
    revision++;
    return true;
  }

  bool redo() {
    historyError = null;
    if (stroke != null) {
      cancelStroke();
      return false;
    }
    if (!canRedo) return false;
    final edit = _redo.last;
    if (!_safeFerryWater(edit.after)) {
      historyError = 'Wait for the ferry to clear this crossing.';
      return false;
    }
    if (money < edit.paid) {
      historyError =
          'Redo needs ${Rules.coins(edit.paid)} coins. The grant and farm work can help.';
      return false;
    }
    if (edit.repairs.isNotEmpty &&
        edit.repairs.any(
          (r) =>
              condition(r.id).damageRevision != r.damageRevision ||
              condition(r.id).health != r.health ||
              (unsafeBuilding?.call(r.id) ?? false),
        )) {
      _redo.removeLast();
      historyError = 'This repair changed after Undo. Make a new Repair stroke at its current cost.';
      return false;
    }
    if (edit.repairs.isEmpty) {
      final issue = stranding?.call(world, edit.after);
      if (issue != null) {
        historyError = issue;
        return false;
      }
    }
    _redo.removeLast();
    if (edit.repairs.isNotEmpty) {
      for (final r in edit.repairs) {
        final record = condition(r.id);
        record.health = 100;
        record.repairs++;
        record.repairedAt = clock?.call() ?? 0;
      }
    } else {
      _restore(edit.after);
    }
    money -= edit.paid;
    _undo.add(edit);
    revision++;
    return true;
  }

  bool purchaseParcel(
    Landscape expected,
    LandParcel parcel,
    List<Lot> terrain,
    int price, {
    int? counter,
    Iterable<Cell> villageRoots = const [],
  }) {
    if (counter != null &&
        (counter < world.nextCottageId || counter > 1000000000)) {
      return false;
    }
    if (villageRoots.any(
          (root) =>
              !parcel.contains(root.x, root.y) ||
              world.villageRoots.contains(root),
        ) ||
        {...villageRoots}.length != villageRoots.length ||
        world.villageRoots.length + villageRoots.length >
            Landscape.villageRootLimit) {
      return false;
    }
    if (!identical(world, expected) ||
        stroke != null ||
        !world.canExpand(parcel.direction) ||
        !parcel.sameArea(world.adjoining(parcel.direction, parcel.biome)) ||
        terrain.length != parcel.width * parcel.height ||
        price < 0 ||
        money < price) {
      return false;
    }
    Landscape extend(Landscape old) => old.appendParcel(
      parcel,
      terrain,
      counter: counter,
      roots: villageRoots,
    );
    // Adjacent edits often share a landscape. Keep the live map separate so
    // changes to its derived road state do not leak into history.
    final history = HashMap<Landscape, Landscape>.identity();
    Landscape extendHistory(Landscape old) =>
        history.putIfAbsent(old, () => extend(old));
    ConstructionEdit extendEdit(ConstructionEdit edit) => ConstructionEdit(
      extendHistory(edit.before),
      extendHistory(edit.after),
      edit.paid,
      edit.repairs,
    );
    final next = extend(world);
    final undo = _undo.map(extendEdit).toList();
    final redo = _redo.map(extendEdit).toList();
    world = next;
    _undo
      ..clear()
      ..addAll(undo);
    _redo
      ..clear()
      ..addAll(redo);
    money -= price;
    revision++;
    return true;
  }

  bool installCommunity(
    Landscape expected,
    Map<Cell, Lot> patch,
    int counter, {
    Iterable<Cell> roots = const [],
    int price = 0,
  }) {
    if (!identical(world, expected) ||
        stroke != null ||
        world.villageRoots.length + roots.length > Landscape.villageRootLimit ||
        roots.toSet().length != roots.length ||
        roots.any(
          (root) =>
              root == world.arrival ||
              world.villageRoots.contains(root) ||
              patch[root]?.path != true,
        ) ||
        money < price ||
        price < 0 ||
        patch.keys.any((cell) => !world.contains(cell)) ||
        counter < world.nextCottageId ||
        counter > 1000000000) {
      return false;
    }
    final histories = [..._undo, ..._redo];
    // preserve earlier player edits and their Undo/Redo instead of replacing history.
    if (histories.any(
      (edit) => [edit.before, edit.after].any(
        (old) => patch.keys.any(
          (cell) =>
              !old.contains(cell) ||
              !identical(old.at(cell), expected.at(cell)),
        ),
      ),
    )) {
      return false;
    }
    Landscape merge(Landscape old) {
      final lots = old.lots.toList(growable: false);
      for (final entry in patch.entries) {
        lots[old.indexOf(entry.key)] = entry.value;
      }
      final next = Landscape(
        old.seed,
        old.width,
        old.height,
        lots,
        nextCottageId: old.nextCottageId > counter
            ? old.nextCottageId
            : counter,
        generation: old.generation,
        parcels: old.parcels,
        baseWidth: old.baseWidth,
        baseHeight: old.baseHeight,
        villageRoots: [...old.villageRoots, ...roots],
      )..closeRoads(old.closures);
      // Adding cottages off the road leaves the immutable road components
      // intact. Ferry links, closures and village entrances can change them.
      if (roots.isEmpty &&
          old._ferryLinks.isEmpty &&
          old.closures.isEmpty &&
          patch.entries.every((entry) {
            final before = old.at(entry.key), after = entry.value;
            return !before.path &&
                !after.path &&
                before.bridge == null &&
                after.bridge == null;
          })) {
        next._activePaths = old._activePaths;
        next._arrivalPaths = old._arrivalPaths;
      }
      return next;
    }

    ConstructionEdit mergeEdit(ConstructionEdit edit) => ConstructionEdit(
      merge(edit.before),
      merge(edit.after),
      edit.paid,
      edit.repairs,
    );
    final next = merge(world),
        undo = _undo.map(mergeEdit).toList(),
        redo = _redo.map(mergeEdit).toList();
    world = next;
    _undo
      ..clear()
      ..addAll(undo);
    _redo
      ..clear()
      ..addAll(redo);
    money -= price;
    revision++;
    return true;
  }

  void replace(Landscape next) {
    cancelStroke();
    world = next;
    _undo.clear();
    _redo.clear();
    revision++;
  }

  void beginStroke(
    Tool tool,
    Cell start, {
    bool copying = false,
    Landscape? planned,
  }) {
    cancelStroke();
    stroke = BrushStroke(
      planned ?? world,
      tool,
      budget: money,
      free: unlimited,
      costScale: costScale,
      conditions: conditions,
      unsafe: unsafeBuilding,
      available: available,
      mountainCrew: mountainCrew,
      stranding: stranding,
      source: copying ? start : null,
    );
    if (copying) {
      stroke!.last = start;
    } else {
      stroke!.paintTo(start);
    }
  }

  bool finishStroke({bool prepaid = false}) {
    final edit = stroke;
    stroke = null;
    if (edit == null ||
        !(available?.call(edit.tool) ?? true) ||
        edit.changed.isEmpty ||
        !identical(edit.before, world) ||
        (!prepaid && edit.price > money)) {
      return false;
    }
    if (edit.tool == Tool.repair) {
      if (edit.repairChanges.any(
        (r) =>
            condition(r.id).health != r.health ||
            condition(r.id).damageRevision != r.damageRevision ||
            (unsafeBuilding?.call(r.id) ?? false),
      )) {
        historyError = 'The incident changed a staged repair. Nothing was charged; try again when safe.';
        return false;
      }
      for (final r in edit.repairChanges) {
        final record = condition(r.id);
        record.health = 100;
        record.repairs++;
        record.repairedAt = clock?.call() ?? 0;
      }
      _undo.add(
        ConstructionEdit(world, world, prepaid ? 0 : edit.price, [
          for (final r in edit.repairChanges)
            RepairChange(
              r.id,
              r.health,
              r.damageRevision,
              condition(r.id).productive,
              condition(r.id).uses,
            ),
        ]),
      );
      if (_undo.length > historyLimit) _undo.removeAt(0);
      _redo.clear();
      if (!prepaid) money -= edit.price;
      revision++;
      return true;
    }
    return _commit(edit.staged, prepaid ? 0 : edit.price);
  }

  Placement evaluateIntent(ConstructionIntent intent, Landscape base) {
    if (intent.move) return evaluateMove(base, intent.from!, intent.cell);
    if (intent.tool == Tool.bridge) {
      if (!(available?.call(intent.tool) ?? true)) {
        return Placement(
          base,
          null,
          intent.cell,
          'Bridge plans are unavailable.',
        );
      }
      return evaluateBridge(base, intent.from!, intent.cell);
    }
    Placement check(Landscape scene, Tool tool) => evaluate(
      scene,
      tool,
      intent.cell,
      conditions: conditions,
      unsafe: unsafeBuilding,
      available: available,
      mountainCrew: mountainCrew,
    );
    if (!intent.prepare) return check(base, intent.tool);
    final clearing = check(base, Tool.clear);
    if (!clearing.valid) return clearing;
    final plan = check(clearing.after!, intent.tool);
    return Placement(
      base,
      plan.after,
      intent.cell,
      plan.message,
      plan.access,
      null,
      clearing.cost + plan.cost,
    );
  }

  bool completeIntent(ConstructionIntent intent, Placement plan) {
    if (stroke != null || !identical(plan.before, world) || !plan.valid) {
      return false;
    }
    if (intent.tool == Tool.repair && !intent.move) {
      stroke = BrushStroke(
        world,
        Tool.repair,
        free: true,
        conditions: conditions,
        unsafe: unsafeBuilding,
        available: available,
      )..paintTo(intent.cell);
      return finishStroke(prepaid: true);
    }
    if (intent.move) return relocate(plan);
    return _commit(plan.after!, 0);
  }

  void cancelStroke() => stroke = null;
  SaveSnapshot snapshot() => SaveSnapshot(revision, world.encode());
  bool persist(SaveSnapshot snapshot, void Function(String) write) {
    if (snapshot.revision != revision || snapshot.text != world.encode()) {
      return false;
    }
    write(snapshot.text);
    return true;
  }

  void importText(String text) => replace(Landscape.decode(text));
}

class SaveSnapshot {
  final int revision;
  final String text;
  const SaveSnapshot(this.revision, this.text);
}

Iterable<Cell> cardinalStroke(Cell from, Cell to) sync* {
  var x = from.x, y = from.y, ix = 0, iy = 0;
  final ax = (to.x - x).abs(), ay = (to.y - y).abs();
  final sx = to.x.compareTo(x), sy = to.y.compareTo(y);
  yield from;
  // centre-to-centre grid crossings; an exact corner crosses X before Y.
  while (ix < ax || iy < ay) {
    if (ix < ax && (iy >= ay || (2 * ix + 1) * ay <= (2 * iy + 1) * ax)) {
      x += sx;
      ix++;
    } else {
      y += sy;
      iy++;
    }
    yield Cell(x, y);
  }
}

class BrushStroke {
  final Landscape before;
  Landscape staged;
  final Tool tool;
  final Cell? source;
  final Set<Cell> changed = {};
  final List<ConstructionIntent> intents = [];
  Cell? last, bridgeStart;
  Placement? firstInvalid;
  final int budget;
  final bool free;
  final double costScale;
  int _charge(int full) => (full * costScale).round();
  final Map<String, BuildingCondition>? conditions;
  final bool Function(String)? unsafe;
  final bool Function(Tool)? available;
  final bool Function(Cell)? mountainCrew;
  final String? Function(Landscape before, Landscape after)? stranding;
  final List<RepairChange> repairChanges = [];
  int price = 0;
  BrushStroke(
    this.before,
    this.tool, {
    this.budget = Rules.startingMoney,
    this.free = false,
    this.costScale = 1,
    this.conditions,
    this.unsafe,
    this.available,
    this.mountainCrew,
    this.stranding,
    this.source,
  }) : staged = before;
  void paintTo(Cell target) {
    if (tool == Tool.bridge) {
      if (source case final template?) {
        _copyBridges(template, target);
        return;
      }
      bridgeStart ??= target;
      final plan = evaluateBridge(before, bridgeStart!, target);
      changed.clear();
      intents.clear();
      staged = before;
      price = 0;
      firstInvalid = null;
      if (!plan.valid || (!free && _charge(plan.cost) > budget)) {
        firstInvalid = plan.valid
            ? Placement(
                before,
                null,
                target,
                'This crossing needs ${Rules.coins(_charge(plan.cost))} coins.',
              )
            : plan;
        return;
      }
      staged = plan.after!;
      price = free ? 0 : _charge(plan.cost);
      intents.add(ConstructionIntent(tool, target, price, from: bridgeStart));
      changed.addAll(
        before.cells.where((c) => !identical(before.at(c), staged.at(c))),
      );
      return;
    }
    for (final c in cardinalStroke(last ?? target, target)) {
      if (c == source || changed.contains(c)) continue;
      if (tool.isRoad &&
          staged.contains(c) &&
          staged.at(c).path &&
          staged.at(c).road == tool.roadKind) {
        continue;
      }
      Placement attempt(Landscape world, Tool choice) => evaluate(
        world,
        choice,
        c,
        conditions: conditions,
        unsafe: unsafe,
        available: available,
        mountainCrew: mountainCrew,
      );
      final contains = staged.contains(c);
      final lot = contains ? staged.at(c) : const Lot();
      if (contains &&
          tool == Tool.clear &&
          !lot.clearable &&
          !staged.occupied(c)) {
        continue;
      }
      Placement? clearing;
      var choice = tool;
      var plan = attempt(staged, tool);
      if (!plan.valid && source != null && contains) {
        if (lot.clearable && !staged.occupied(c)) {
          final prepared = attempt(staged, Tool.clear);
          if (prepared.after case final ground?) {
            clearing = prepared;
            plan = attempt(ground, tool);
          } else {
            plan = prepared;
          }
        } else if (tool.isRoad && !lot.path && lot.terrain == Terrain.rock) {
          choice = Tool.mountainCut;
          plan = attempt(staged, choice);
        }
      }
      if (plan.valid && choice == Tool.remove) {
        // judged against the stroke's starting world, so drags accumulate.
        final issue = stranding?.call(before, plan.after!);
        if (issue != null) {
          firstInvalid ??= Placement(staged, null, c, issue);
          continue;
        }
      }
      final cost = free ? 0 : _charge(plan.cost + (clearing?.cost ?? 0));
      if (plan.valid && price + cost > budget) {
        firstInvalid ??= Placement(
          staged,
          null,
          c,
          'Stroke budget used · release before using new income.',
        );
        continue;
      }
      if (plan.valid) {
        price += cost;
        intents.add(
          ConstructionIntent(choice, c, cost, prepare: clearing != null),
        );
        if (tool == Tool.repair) {
          final id = staged.at(c).buildingId!, record = conditions![id]!;
          repairChanges.add(
            RepairChange(id, record.health, record.damageRevision),
          );
        }
        staged = plan.after!;
        changed.add(c);
      } else {
        firstInvalid ??= plan;
      }
    }
    last = target;
  }

  void _copyBridges(Cell template, Cell target) {
    final axis = before.at(template).bridge!;
    final horizontal = axis == BridgeAxis.horizontal;
    for (final point in cardinalStroke(last ?? template, target)) {
      final cell = horizontal
          ? Cell(template.x, point.y)
          : Cell(point.x, template.y);
      if (cell == template ||
          !staged.contains(cell) ||
          staged.at(cell).terrain != Terrain.water ||
          staged.at(cell).bridge != null) {
        continue;
      }
      final start = _bridgeBank(cell, horizontal, -1);
      final end = _bridgeBank(cell, horizontal, 1);
      if (start == null || end == null) continue;
      final plan = evaluateBridge(staged, start, end);
      final cost = free ? 0 : _charge(plan.cost);
      if (!plan.valid) {
        firstInvalid ??= plan;
      } else if (price + cost > budget) {
        firstInvalid ??= Placement(
          staged,
          null,
          cell,
          'Stroke budget used · release before using new income.',
        );
      } else {
        changed.addAll(
          cardinalStroke(start, end).where((c) => !staged.at(c).path),
        );
        staged = plan.after!;
        price += cost;
        intents.add(ConstructionIntent(tool, end, cost, from: start));
      }
    }
    last = target;
  }

  Cell? _bridgeBank(Cell from, bool horizontal, int direction) {
    for (var step = 1; step <= 6; step++) {
      final offset = step * direction;
      final cell = horizontal
          ? Cell(from.x + offset, from.y)
          : Cell(from.x, from.y + offset);
      if (!staged.contains(cell)) return null;
      if (staged.at(cell).terrain != Terrain.water) return cell;
    }
    return null;
  }
}

// bank-to-bank is one transaction; incomplete strokes never enter the road graph.
Placement evaluateBridge(Landscape world, Cell start, Cell end) {
  Placement no(String why) => Placement(world, null, end, why);
  if (!world.contains(start) || !world.contains(end)) {
    return no('Keep both banks inside the landscape.');
  }
  if (start == end || (start.x != end.x && start.y != end.y)) {
    return no('Drag straight from one land bank to the other.');
  }
  final cells = cardinalStroke(start, end).toList();
  if (cells.any((cell) => world.waterOccupied?.call(cell) ?? false)) {
    return no('Wait for the ferry to clear this crossing.');
  }
  if (cells.length < 3 || cells.length > 8) {
    return no('Cross 1–6 water cells, with land at both ends.');
  }
  final axis = start.y == end.y ? BridgeAxis.horizontal : BridgeAxis.vertical;
  for (final bank in [start, end]) {
    final lot = world.at(bank);
    if (!lot.terrain.roadAllowed ||
        lot.cottage != null ||
        lot.place != null ||
        lot.scenery == Scenery.oak) {
      return no('Both banks need clear land or an ordinary path.');
    }
  }
  if (!world.activePaths.contains(start) &&
      !world.activePaths.contains(end) &&
      world.access(start) == null &&
      world.access(end) == null) {
    return no('Connect one bank to the arrival lane first.');
  }
  var waterChanges = 0;
  for (final c in cells.skip(1).take(cells.length - 2)) {
    final lot = world.at(c);
    if (lot.terrain != Terrain.water ||
        (lot.bridge != null && lot.bridge != axis)) {
      return no('The span must cross uninterrupted water in one direction.');
    }
    if (lot.bridge == null) waterChanges++;
  }
  if (waterChanges == 0 && world.roadCell(cells[1])) {
    return no('This crossing is already complete.');
  }
  final lots = world.lots.toList();
  for (final c in cells) {
    final old = world.at(c);
    if (old.path) continue;
    lots[world.indexOf(c)] = Lot(
      grass: old.grass,
      terrain: old.terrain,
      path: true,
      bridge: old.terrain == Terrain.water ? axis : null,
    );
  }
  final next = Landscape(
    world.seed,
    world.width,
    world.height,
    lots,
    nextCottageId: world.nextCottageId,
    generation: world.generation,
    parcels: world.parcels,
    baseWidth: world.baseWidth,
    baseHeight: world.baseHeight,
    villageRoots: world.villageRoots,
  );
  if (!next.roadCell(cells[1])) {
    return no('This span needs both complete land approaches.');
  }
  return Placement(
    world,
    next,
    end,
    'Complete crossing · ${Rules.coins(waterChanges * Rules.cost('bridge'))} coins',
    null,
    null,
    waterChanges * Rules.cost('bridge'),
  );
}

const boundaryPlaces = {
  Place.boundaryPanel,
  Place.stockade,
  Place.barFence,
  Place.boundaryTower,
  Place.frontierGate,
  Place.wideFrontierGate,
};
bool boundaryTool(Tool t) => boundaryPlaces.contains(t.place);
bool boundaryAccess(Landscape w, Cell cell) {
  final queue = <Cell>[cell], seen = <Cell>{cell};
  for (var i = 0; i < queue.length && i < 256; i++) {
    final c = queue[i];
    if (w.access(c) != null) return true;
    for (final n in c.neighbours) {
      if (w.contains(n) &&
          seen.add(n) &&
          boundaryPlaces.contains(w.at(n).place)) {
        queue.add(n);
      }
    }
  }
  return false;
}

bool frontierFarmSuitable(Landscape world, Cell cell) {
  final p = world.biomeAt(cell);
  if (p != EnvironmentPreset.sunlands && p != EnvironmentPreset.emberlands) {
    return true;
  }
  return nearbyWater(world, cell, p == EnvironmentPreset.sunlands ? 4 : 3) > 0;
}
