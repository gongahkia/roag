import 'dart:convert';
import 'dart:math' as math;

import 'json_fragment.dart';
import 'almanac_records.dart';
import 'reasons.dart';
import 'construction_progression.dart';
import 'technology.dart';

import 'climate.dart';
import 'colony.dart';
import 'model.dart';
import 'room_layout.dart';
import 'field_journal.dart';
import 'town_chronicle.dart';
import 'land_expansion.dart';
import 'appearance.dart';
import 'work_appearance.dart';
import 'resident_identity.dart';
import 'interior.dart';
import 'parcel_fields.dart';
import 'prepared_terrain.dart';
import 'ecological_terrain.dart';
import 'region_geometry.dart';
import 'settlement_land.dart';
import 'residents.dart';
import 'rules.dart';
import 'world_generation.dart';
import 'frontier_generation.dart';
import 'peoples.dart';
import 'discoveries.dart';
import 'local_development.dart';
import 'local_village.dart';
export 'local_village.dart';
export 'discoveries.dart';

export 'region_geometry.dart';
part 'regional_trade.dart';
part 'regional_almanac.dart';
part 'regional_mandates.dart';
part 'regional_initiatives.dart';
part 'regional_patrons.dart';
part 'regional_progression.dart';
part 'regional_discoveries.dart';
part 'regional_technology.dart';
part 'frontier.dart';
part 'terrain_expeditions.dart';
part 'industry.dart';
part 'mine_logistics.dart';
part 'waterworks.dart';
part 'ruin_conservation.dart';

enum TradeGood {
  provisions('Provisions'),
  materials('Materials'),
  wares('Crafted Wares');

  final String label;
  const TradeGood(this.label);
}

enum DevelopmentStage {
  hamlet('Hamlet'),
  village('Village'),
  town('Town'),
  centre('Regional Centre');

  final String label;
  const DevelopmentStage(this.label);
}

class RegionalTown {
  static const supplyLimit = 32;
  final String siteId;
  String name;
  final Colony colony;
  DevelopmentStage stage;
  final Map<TradeGood, int> stock = {for (final g in TradeGood.values) g: 0};
  final Map<TradeGood, int> supplied = {for (final g in TradeGood.values) g: 0};
  final Map<TradeGood, int> produced = {for (final g in TradeGood.values) g: 0};
  final Map<TradeGood, double> productionProgress = {
    for (final g in TradeGood.values) g: 0,
  };
  final FieldJournal journal = FieldJournal();
  final TownChronicle chronicle = TownChronicle();
  final RoomFurnishings rooms = RoomFurnishings();
  final Waterworks water = Waterworks();
  final RuinConservation conservation = RuinConservation();
  final TownIndustry industry = TownIndustry();
  final MineLogistics mine = MineLogistics();
  int foundingSpent = 0, importsSpent = 0, exportsEarned = 0, projectsSpent = 0;
  int deliveries = 0;
  String? landmark;
  double provisionBenefitUntil = 0;
  List<double>? camera;
  Technology? _signet;
  int _signetDay = 0;
  Technology? get signet => _signet;
  bool selfGrowing = false;
  double nextGrowthAt = 0;
  RegionalTown(
    this.siteId,
    this.name,
    this.colony, {
    this.stage = DevelopmentStage.hamlet,
  });
  bool _hasSettledHomes(int minimum) {
    if (colony.people.length < minimum) return false;
    var count = 0;
    for (final r in colony.people.values) {
      if (!r.arrived || !colony.connected(r) || !colony.homeUsable(r)) continue;
      if (++count == minimum) return true;
    }
    return false;
  }

  List<bool> get villageRequirements => _villageChecks(_hasSettledHomes(4));
  List<bool> _villageChecks(bool homes) => [
    homes,
    colony.workEarned >= 3000,
    colony
        .places(Place.market)
        .any((p) => colony.staffed(p.key) && colony.placeAccess(p.key) != null),
  ];
  List<bool> get townRequirements => _townChecks(_hasSettledHomes(8));
  List<bool> _townChecks(bool homes) => [
    homes,
    colony.people.values.fold<double>(0, (n, r) => n + r.workedSeconds) >= 120,
    [Place.green, Place.hall, Place.wellCourt, Place.fountainSquare].any(
      (place) =>
          colony.places(place).any((p) => colony.placeAccess(p.key) != null),
    ),
    deliveries > 0 || colony.workEarned >= 20000,
  ];
  bool get protected => colony.people.values.any(colony.ready);
  // standalone colonies predate saved ranks. retain the original conversion
  // rules once, including Town recognition when the Market is between shifts.
  void _inheritStage() {
    if (_townChecks(colony.people.length >= 8).every((v) => v)) {
      stage = DevelopmentStage.town;
    } else if (_villageChecks(colony.people.length >= 4).every((v) => v)) {
      stage = DevelopmentStage.village;
    }
  }

  void recognise() {
    if (stage == DevelopmentStage.hamlet &&
        villageRequirements.every((v) => v)) {
      stage = DevelopmentStage.village;
    }
    if (stage == DevelopmentStage.village && townRequirements.every((v) => v)) {
      stage = DevelopmentStage.town;
    }
  }

  String get progress {
    final requirements = stage == DevelopmentStage.hamlet
        ? villageRequirements
        : townRequirements;
    return '${stage.label} · ${requirements.where((v) => v).length}/${requirements.length} ${stage == DevelopmentStage.hamlet ? 'Village' : 'Town'} conditions';
  }

  Map<String, Object?> toJson() => _json(jsonDecode(colony.encode()));
  JsonFragment encoded({bool compactTerrain = false}) => JsonFragment.object(
    _json(colony.encoded(compactTerrain: compactTerrain)),
  );
  Map<String, Object?> _json(Object colonyState) => {
    'site': siteId,
    'name': name,
    'colony': colonyState,
    'stage': stage.name,
    'stock': {for (final g in TradeGood.values) g.name: stock[g]},
    'supplied': {for (final g in TradeGood.values) g.name: supplied[g]},
    'produced': {for (final g in TradeGood.values) g.name: produced[g]},
    'productionProgress': {
      for (final g in TradeGood.values) g.name: productionProgress[g],
    },
    if (journal.used) 'journal': journal.toJson(),
    if (chronicle.isNotEmpty) 'chronicle': chronicle.toJson(),
    if (rooms.orders.isNotEmpty ||
        rooms.layouts.isNotEmpty ||
        rooms.undoStack.isNotEmpty ||
        rooms.redoStack.isNotEmpty)
      'rooms': rooms.toJson(),
    if (water.credits.isNotEmpty) 'water': water.toJson(),
    if (conservation.orders.isNotEmpty) 'conservation': conservation.toJson(),
    if (industry.batches.isNotEmpty) 'industry': industry.toJson(),
    if (mine.loads.isNotEmpty) 'mine': mine.toJson(),
    'foundingSpent': foundingSpent,
    'importsSpent': importsSpent,
    'exportsEarned': exportsEarned,
    'projectsSpent': projectsSpent,
    'deliveries': deliveries,
    'landmark': landmark,
    'provisionBenefitUntil': provisionBenefitUntil,
    'camera': camera,
    if (_signetDay > 0) 'signet': [_signet?.id, _signetDay],
    if (selfGrowing) 'village': {'version': 1, 'nextGrowthAt': nextGrowthAt},
  };
}

// One capital clock orders every town. Only the selected town owns a Flame renderer.
class SettlementRegion {
  static const schema = 7, foundingCost = 60000, foundingAllocation = 50000;
  RegionalGeography geography;
  (RegionalGeography, bool, bool)? _regionalNameSource;
  final _siteNames = <String, String>{};
  final _authorityNames = <String, RegionalPatron>{};
  final Map<String, RegionalTown> towns;
  final Set<String> discovered;
  final Set<String> projects = {};
  int politicsVersion = 0;
  bool variedNames = false;
  bool expandedNames = false;
  final Map<String, TownInitiatives> _initiatives = {};
  final Map<String, List<CivicOrder>> _civicOrders = {};
  bool connectedCharters = false;
  final Map<String, (String, int)> charterDistricts = {};
  final Set<String> charterCommissions = {};
  String? _landOfferTown;
  double? _landOfferDeadline;
  double _nextConnectedOffer = 0;
  int _lastCharterWork = 0;
  int get _combinedWork =>
      towns.values.fold(0, (n, t) => n + t.colony.workEarned);
  final _landOrigins = <String, Cell>{};
  SettlementLand? _surveyedLand;
  int _surveyedTownCount = 0;

  Map<String, Landscape> get _surfaceLand => {
    for (final town in towns.values)
      if (geography.site(town.siteId).environment != EnvironmentPreset.caverns)
        town.siteId: town.colony.world,
  };

  SettlementLand get surveyedLand {
    if (_surveyedLand case final prior?
        when _surveyedTownCount == towns.length &&
            prior.origins.keys.every(
              (id) =>
                  towns[id] != null &&
                  prior.matchesBounds(id, towns[id]!.colony.world),
            )) {
      return prior;
    }
    final worlds = _surfaceLand;
    final placed = {
      for (final entry in worlds.entries)
        if (_landOrigins[entry.key] case final origin?)
          entry.key: landBounds(entry.value, origin),
    };
    for (final entry in worlds.entries) {
      if (placed.containsKey(entry.key)) continue;
      final origin = SettlementLand.locate(
        geography,
        entry.key,
        entry.value,
        placed,
      );
      _landOrigins[entry.key] = origin;
      placed[entry.key] = landBounds(entry.value, origin);
    }
    _surveyedTownCount = towns.length;
    return _surveyedLand = SettlementLand(
      Map.unmodifiable(_landOrigins),
      worlds,
    );
  }

  final Map<String, PatronBond> patronBonds = {};
  final Map<String, RegionalTradeRoute> tradeRoutes = {};
  final Map<String, RegionalShipment> shipments = {};
  final Set<String> observedClosures = {};
  int nextShipment = 1;
  double nextTradeAt = 0, nextSupplyAt = 0;
  final List<Map<String, Object?>> history = [];
  String activeId;
  int nextFact = 1;
  double nextRegionalAt = 0;
  PreparedTerrain? _preparedTerrain;
  Future<void>? _preparingTerrain;
  int get preparedTerrainBytes => _preparedTerrain?.fieldBytes ?? 0;
  ParcelFields? preparedFields(Landscape world) =>
      _preparedTerrain?.fieldsFor(world);
  TerrainFields? preparedEcology(Landscape world) =>
      _preparedTerrain?.ecologyFor(world);
  bool get ecologicalTerrain =>
      capital.colony.world.generation?.ecological == true;
  Future<void> prepareTerrain({void Function(double)? progress}) {
    if (_preparedTerrain != null) {
      progress?.call(1);
      return Future.value();
    }
    return _preparingTerrain ??= _prepareTerrain(progress);
  }

  Future<void> _prepareTerrain(void Function(double)? progress) async {
    try {
      _preparedTerrain = await PreparedTerrain.generate(
        geography,
        progress: progress,
        ecological: ecologicalTerrain,
      );
    } finally {
      _preparingTerrain = null;
    }
  }

  ProgressionMode progression = ProgressionMode.legacy;
  int constructionVersion = 0;
  bool get usesKnowledge => constructionVersion >= 2;
  bool get usesPaidTechnology => constructionVersion >= 3;
  bool get researchOnlyConstruction => constructionVersion >= 4;
  final Set<Technology> _technologies = {};
  final Map<Place, int> _researchOutput = {};
  final AlmanacRecords almanac = AlmanacRecords();
  final Map<String, Landscape> _almanacWorlds = {};
  double _nextAlmanacAt = 0;
  int contentVersion = 0;
  int journeyVersion = 0;
  final Set<Discovery> discoveries = {};
  final List<FrontierFind> frontier = [];
  static const frontierReportRange = 3;
  (String, Landscape, int, int)? _lastFrontierScan;
  int frontierReportRevision = 0;
  final Set<String> discoveryMilestones = {};
  DiscoveryOffer? pendingDiscovery;
  int discoveryRng = 1;
  double nextDiscoveryAt = 0;
  bool earlyDiscovery = false;
  int? _lastLandOfferDelivery;
  List<String> _landOffer = const [];
  bool _landOfferAnnounced = false;
  bool get hasLandOffer => _landOffer.isNotEmpty;
  bool get unannouncedLandOffer => hasLandOffer && !_landOfferAnnounced;
  List<RegionalSite> get offeredRegions =>
      _landOffer.map(geography.site).toList();
  SettlementRegion._(
    this.geography,
    this.towns,
    this.discovered,
    this.activeId,
  ) {
    for (final town in towns.values) {
      _wireTown(town);
    }
  }
  RegionalTown get capital => towns['site-00']!;
  RegionalTown get active => towns[activeId]!;
  double get clock => capital.colony.clock;
  int get speed => capital.colony.speed;
  int get treasury =>
      towns.values.fold(0, (n, t) => n + t.colony.session.money);
  bool welcomeJourneyCommunities() {
    if (journeyVersion > 0) return false;
    journeyVersion = 1;
    remember(
      'communities',
      activeId,
      'Regional communities welcomed; established residents keep their identities.',
    );
    return true;
  }

  bool get freeBuild => capital.colony.session.unlimited;
  factory SettlementRegion.fromColony(
    Colony colony, {
    String name = 'First Hearth',
    bool variedNames = false,
    bool expandedNames = false,
    ProgressionMode progression = ProgressionMode.legacy,
  }) {
    if (colony.visits.values.any((v) => v.freight != null)) {
      throw const FormatException(
        'Regional cargo needs its complete regional save.',
      );
    }
    final original = colony.world.generation?.seedText;
    final seed = original != null && seedNumber(original) == colony.world.seed
        ? original
        : '${colony.world.seed}';
    final g = RegionalGeography.generate(
      seed,
      colony.world.generation?.preset ?? EnvironmentPreset.plains,
      ecological: colony.world.generation?.ecological == true,
    );
    final town = RegionalTown('site-00', _name(name), colony).._inheritStage();
    final region =
        SettlementRegion._(g, {'site-00': town}, {'site-00'}, 'site-00')
          ..variedNames = variedNames
          ..expandedNames = expandedNames;
    if (colony.world.generation?.preset == EnvironmentPreset.caverns) {
      region.discovered.add('site-01');
    }
    region._seedNativeCommunity(town);
    region.progression = progression;
    region.discoveryRng = 1 + (colony.world.seed + 67867967) % 2147483646;
    region.nextDiscoveryAt = colony.clock + 3 * Rules.day;
    region.earlyDiscovery =
        progression == ProgressionMode.discovery && colony.clock < 1;
    if (progression == ProgressionMode.freeBuild) {
      region.setFreeBuild(true);
      for (final p in [
        EnvironmentPreset.tundra,
        EnvironmentPreset.deepForest,
        EnvironmentPreset.caverns,
      ]) {
        region._revealEnvironment(p);
      }
    }
    return region;
  }
  // 24-hour clock, night shifts and the road stranding guard for new worlds.
  void enableLifeRules() {
    for (final town in towns.values) {
      town.colony.lifeRules = Rules.lifeRulesVersion;
    }
  }

  void enableHouseholdLife({bool fresh = false}) {
    final used = <String>{};
    final reserved = {
      for (final town in towns.values) ...town.colony.livingNames,
    };
    String keepName(String key, String name) {
      if (used.add(name)) return name;
      final unique = ResidentIdentity.reserveName(key, name, reserved);
      used.add(unique);
      return unique;
    }

    for (final town in towns.values) {
      final c = town.colony;
      c.households.enabled = true;
      for (final resident in c.people.values) {
        resident.name = fresh
            ? c.newResidentName(resident, used)
            : keepName('${town.siteId}:${resident.homeId}', resident.name);
      }
      for (final home in c.households.homes.values) {
        for (var i = 0; i < home.members.length; i++) {
          final member = home.members[i];
          final name = fresh
              ? ResidentIdentity.reserveName(member.role, member.name, used)
              : keepName(member.role, member.name);
          if (name != member.name) {
            home.members[i] = FamilyMember(
              name,
              member.role,
              member.born,
              member.lifespan,
            );
          }
        }
      }
      for (final visit in c.visits.values) {
        visit.actor.name = fresh
            ? ResidentIdentity.reserveName(visit.id, visit.actor.name, used)
            : keepName(visit.id, visit.actor.name);
      }
    }
    final places = <String>{};
    for (final town in towns.values) {
      town.name = ResidentIdentity.reserveLabel(town.name, places);
    }
    for (final find in frontier) {
      if (find.localVillage case final village?) {
        village.name = ResidentIdentity.reserveLabel(village.name, places);
      }
    }
  }

  void Function(String, ConstructionIntent, List<Cell>)?
  onConstructionCompleted;

  void _wireTown(RegionalTown town) {
    town.colony.neighbourNames = () => {
      for (final other in towns.values)
        if (other != town) ...other.colony.livingNames,
    };
    town.colony.onTownNews = town.chronicle.add;
    town.colony.onConstructionFinished = (intent, before, cells) {
      final world = town.colony.world;
      takeVillageControl(
        edited: cells,
        localBuildingEdit: cells.any(
          (cell) =>
              before.at(cell).buildingId != null ||
              world.at(cell).buildingId != null,
        ),
        town: town,
      );
      discoverFromWork(town, before, cells);
      var recovered = 0;
      for (final cell in cells) {
        final old = before.at(cell), next = world.at(cell);
        if (old.scenery == Scenery.oak && next.scenery != Scenery.oak) {
          recovered += 2;
        } else if (!old.path && next.road == RoadKind.mountainCut) {
          recovered += 2;
        }
      }
      final stored = town.stock[TradeGood.materials]!;
      final salvaged = math.min(recovered, math.max(0, 24 - stored));
      if (salvaged > 0) {
        town.stock[TradeGood.materials] = stored + salvaged;
        town.produced[TradeGood.materials] =
            town.produced[TradeGood.materials]! + salvaged;
      }
      final message = intent.move
          ? 'The movers finished relocating the ${intent.tool.label}.'
          : switch (intent.tool) {
              Tool.clear => 'The crew cleared the land.',
              Tool.remove => 'The crew finished taking down the old structure.',
              Tool.repair => 'The menders finished repairing the building.',
              final tool when tool.isRoad =>
                'The crew completed the ${tool.label.toLowerCase()}.',
              final tool => 'The builders finished the ${tool.label}.',
            };
      town.chronicle.add(
        clock,
        salvaged == 0
            ? message
            : '$message The crew saved $salvaged Materials for trade.',
      );
      for (final find in frontier.where(
        (f) => f.site == town.siteId && f.claimed && f.cell == intent.cell,
      )) {
        if (find.ruinTheme?.tool == intent.tool) {
          remember(
            'ruin-restored',
            town.siteId,
            '${find.label} restored as ${intent.tool.label}.',
          );
        }
      }
      onConstructionCompleted?.call(town.siteId, intent, cells);
    };
    town.rooms.available = furnishingAvailable;
    town.colony.arrivalAvailable = () =>
        town.colony.world.generation?.preset != EnvironmentPreset.caverns ||
        geography
            .neighbours(town.siteId)
            .where(
              (e) =>
                  e.terrain == 'shaft' &&
                  discovered.contains(e.a) &&
                  discovered.contains(e.b),
            )
            .any((e) => connectionReason(e) == null);
    town.colony.discoveryExposure = () => discoveries.length;
    town.colony.regionalExposure = () => reliablePartners(town.siteId);
    town.colony.societyMechanics = () =>
        progression == ProgressionMode.discovery;
    town.colony.session.available = toolAvailable;
    town.colony.regionalConstructionHelp = () =>
        .20 * _loanedWorkers(town.siteId, WorkforceAssignment.roadCrew);
    town.colony.productionBonus = (place) =>
        1 +
        charterOutput(town.siteId, place) +
        _civicWork(town.siteId, place) +
        (place.producesProvisions || place == Place.communityKitchen
            ? .15 * _loanedWorkers(town.siteId, WorkforceAssignment.harvestCrew)
            : 0) +
        .10 * (_researchOutput[place] ?? 0) +
        (switch (town._signet) {
          Technology.granaryToken
              when (place == Place.garden || place == Place.windmill) &&
                  town.colony.season == Season.winter =>
            .20,
          Technology.tideSignet
              when place == Place.fishingWharf || place == Place.cargoWharf =>
            .20,
          Technology.archivistSeal when place == Place.archive => .25,
          Technology.seedCasket
              when place == Place.garden || place == Place.mushroomFarm =>
            .15,
          Technology.loomWeight
              when place == Place.weaver || place == Place.tailor =>
            .20,
          Technology.careCup when place.healthService => .20,
          _ => 0,
        }) +
        (hasTechnology(Technology.winterPantries) &&
                town.colony.season == Season.winter &&
                (place == Place.communityKitchen || place == Place.fieldClinic)
            ? .15
            : 0) +
        (place == Place.garden && discoveries.contains(Discovery.harvest) ||
                place.craftsWares && discoveries.contains(Discovery.craft)
            ? .15
            : 0);
    town.colony.onFamilyLoss = (r, member) =>
        _guildBereavement(town, r, member);
    town.colony.worksiteBonus = (id) => _guildOutput(town, id);
    town.colony.midwifery = () => hasTechnology(Technology.midwifery);
    town.colony.apprenticeships = () =>
        hasTechnology(Technology.apprenticeships);
    town.colony.usePreparedCare = (id) => _useRemedy(town, id);
    town.colony.fairSale = () => _fairSale(town);
    town.colony.hasRegionalFair = () => fairOpen(town);
    town.colony.storedWaterNear = (cell) => _storedWaterNear(town, cell);
    town.colony.ferryWorkPriority = () => town._signet == Technology.ferryWrit;
    town.colony.freightLedgerMultiplier = () =>
        (town._signet == Technology.merchantLedger ? 1.2 : 1.0) *
        _civicFreight(town.siteId);
    town.colony.floodDamageMultiplier = (cell) {
      final surveyed =
          (hasTechnology(Technology.floodSurvey) ? .8 : 1.0) *
          _initiativeFlood(town, cell);
      if (town._signet != Technology.sluiceKey) return surveyed;
      final buffered = town.colony
          .places(Place.cistern)
          .any(
            (entry) =>
                (entry.value.x - cell.x).abs() +
                        (entry.value.y - cell.y).abs() <=
                    4 &&
                town.colony.placeAccess(entry.key) != null &&
                town.colony.workers(entry.key) > 0,
          );
      return buffered ? surveyed * .75 : surveyed;
    };
    town.colony.damageMultiplier = () =>
        (discoveries.contains(Discovery.preparedness) ? .8 : 1) *
        (_technologies.contains(Technology.watch) ? .9 : 1) *
        (_technologies.contains(Technology.civilDefence) ? .9 : 1) *
        (town._signet == Technology.wardBadge ? .85 : 1);
    town.colony.visitorInterval = () =>
        (discoveries.contains(Discovery.hospitality) ? .8 : 1) *
        (_technologies.contains(Technology.hospitality) ? .9 : 1) *
        (_technologies.contains(Technology.festivalCharter) ? .9 : 1) *
        (town._signet == Technology.guestSignet ? .85 : 1);
    town.colony.communityStewardship = () =>
        (discoveries.contains(Discovery.stewardship) ? 6 : 0) +
        (_technologies.contains(Technology.landscaping) ? 3 : 0) +
        (_technologies.contains(Technology.woodlandCommons) ? 3 : 0) +
        (_technologies.contains(Technology.publicTrust) ? 4 : 0) +
        (town._signet == Technology.groveCharm ? 5 : 0);
    town.colony.journeyLife = () => journeyVersion > 0;
    town.colony.newPeople = () => {
      if (journeyVersion > 0)
        for (final p in PeopleKind.journey)
          if (freeBuild ||
              ((town.colony.world.generation?.preset == p.homeland ||
                      discoveries.contains(Discovery.stewardship)) &&
                  p.attractedBy.any(
                    (kind) => town.colony
                        .places(kind)
                        .any((e) => town.colony.placeAccess(e.key) != null),
                  )))
            p.id,
      if (discoveries.contains(Discovery.stonefolk) || freeBuild)
        'stonefolk-v1',
      if (discoveries.contains(Discovery.rootkin) || freeBuild) 'rootkin-v1',
      if (contentVersion > 0)
        for (final p in PeopleKind.frontier)
          if (freeBuild || discoveries.any((d) => d.environment == p.homeland))
            p.id,
    };
    town.colony.onPassengerCrossing = (road) {
      recordExpedition(town, road, ExpeditionTerrain.river);
    };
    town.colony.onFreightServed = _freightServed;
    town.colony.onFreightExit = _freightExit;
    town.colony.rooms = town.rooms;
    town.colony.journal = town.journal;
    town.colony.regionalSiteName = (id) => towns[id]?.name ?? id;
    town.rooms.defaultCells = (id) => InteriorPlan.forTarget(
      InteriorTarget(
        id.startsWith('home-') ? InteriorKind.house : InteriorKind.building,
        id,
      ),
      town.colony,
      defaults: true,
    ).objects.map((o) => o.cell).toList();
    bool commissioning(Place kind) =>
        town.rooms.pendingFor(kind) != null &&
        (kind == Place.carpenter ||
            town.rooms.budget(
                  town.stock[TradeGood.materials]! > 0 &&
                      town.stock[TradeGood.wares]! > 0,
                  workshop: kind,
                ) >
                0);
    town.colony.industryAvailable = (id, kind) => kind == Place.archive
        ? town.journal.pending != null
              ? town.journal.budget(town.stock[TradeGood.wares]! > 0) > 0
              : town.conservation.pending == null ||
                    town.conservation.budget(this, town) > 0
        : commissioning(kind)
        ? town.rooms.budget(
                town.stock[TradeGood.materials]! > 0 &&
                    town.stock[TradeGood.wares]! > 0,
                workshop: kind,
              ) >
              0
        : kind == Place.carpenter
        ? true
        : kind == Place.mineDepot
        ? town.mine.depotWork(town, id)
        : kind == Place.mineralWorks
        ? (!town.mine.enabled(town) || town.mine.budget(town, id) > 0)
        : town.industry.available(town, id, kind);
    town.colony.industryBudget = (id, kind) =>
        kind == Place.archive && town.journal.pending != null
        ? town.journal.budget(town.stock[TradeGood.wares]! > 0)
        : kind == Place.archive && town.conservation.pending != null
        ? town.conservation.budget(this, town)
        : commissioning(kind)
        ? town.rooms.budget(
            town.stock[TradeGood.materials]! > 0 &&
                town.stock[TradeGood.wares]! > 0,
            workshop: kind,
          )
        : kind == Place.washPlace
        ? math.min(
            town.industry.budget(town, id, kind),
            town.water.budget(town, id),
          )
        : kind == Place.cistern &&
              !town.colony.world.places[id]!.neighbours.any(
                (n) =>
                    town.colony.world.contains(n) &&
                    town.colony.world.at(n).terrain == Terrain.water &&
                    !town.colony.world.at(n).path,
              )
        ? 0
        : TownIndustry.processor(kind)
        ? town.industry.budget(town, id, kind)
        : kind == Place.mineralWorks && town.mine.enabled(town)
        ? town.mine.budget(town, id)
        : kind == Place.mineDepot && !town.mine.depotWork(town, id)
        ? 0
        : double.infinity;
    town.colony.servicePortions = (id) =>
        town.industry.batches[id]?.ready(town.colony) ?? 0;
    town.colony.onServiceVisit = (id, p) =>
        town.industry.serve(town.colony, id, p);
    town.colony.industryDescription = (id) {
      if (town.colony.kind(id) case final kind?
          when town.rooms.pendingFor(kind) != null) {
        final order = town.rooms.pendingFor(kind)!;
        return 'Local commission: ${RoomArt.byId[order.kind]!.label} · ${order.progress.toStringAsFixed(1)}/12 productive ${kind.label} seconds. Materials: ${town.stock[TradeGood.materials]} · Wares: ${town.stock[TradeGood.wares]}. Paid inputs stay reserved during interruptions.\n';
      }
      if (town.journal.pending case final report?
          when town.colony.kind(id) == Place.archive) {
        return 'Field report: ${towns[report.origin]?.name} → ${towns[report.destination]?.name} · ${report.progress.toStringAsFixed(1)}/12 productive seconds. Wares: ${town.stock[TradeGood.wares]}. Writing requires a present archivist.\n';
      }
      final kind = town.colony.kind(id);
      if ((kind == Place.foragingCamp || kind?.healthService == true) &&
          _initiativeTech(Technology.midwifery)) {
        final chest = initiatives(town.siteId);
        return '${town.industry.describe(town, id)}'
            'Remedies chest · ${chest?.leaf ?? 0}/6 woodland leaves · '
            '${chest?.salt ?? 0}/6 shore salts. Staffed camps gather leaves near trees and salts along rivers and coasts. '
            'Clinics draw on the chest when prepared medicine runs out.\n';
      }
      return town.colony.kind(id) == Place.mineDepot ||
              town.colony.kind(id) == Place.mineralWorks &&
                  town.mine.enabled(town)
          ? 'Mine loads created: ${town.mine.loads.values.fold<int>(0, (n, b) => n + b.created)} · delivered: ${town.mine.loads.values.fold<int>(0, (n, b) => n + b.delivered)}. Materials in storage: ${town.stock[TradeGood.materials]}/24. Connected tracks and a present loader are required. Broken connections retain their loads.\n'
          : town.industry.describe(town, id);
    };
    town.colony.onProductiveWork = (id, kind, seconds) {
      _initiativeWork(town, id, kind, seconds);
      if (kind == Place.archive && town.journal.pending != null) {
        town.journal.work(seconds, () {
          if (town.stock[TradeGood.wares]! <= 0) {
            throw StateError('Missing report input.');
          }
          town.stock[TradeGood.wares] = town.stock[TradeGood.wares]! - 1;
        });
        return;
      }
      if (kind == Place.archive && town.conservation.pending != null) {
        town.conservation.work(this, town, seconds);
        return;
      }
      if (commissioning(kind)) {
        final order = town.rooms.pendingFor(kind)!;
        town.rooms.work(seconds, () {
          if (town.stock[TradeGood.materials]! <= 0 ||
              town.stock[TradeGood.wares]! <= 0) {
            throw StateError('Missing furnishing inputs.');
          }
          for (final g in [TradeGood.materials, TradeGood.wares]) {
            town.stock[g] = town.stock[g]! - 1;
          }
        }, workshop: kind);
        if (order.complete && order.kind.startsWith('craft-')) {
          final owner =
              town.colony.people[order.owner]?.name ??
              town.colony.kind(order.owner)?.label ??
              'a local room';
          remember(
            'craft-commission',
            town.siteId,
            '${RoomArt.byId[order.kind]!.label} completed for $owner through actual ${kind.label} work.',
          );
        }
        return;
      }
      if (kind == Place.mineralWorks && town.mine.enabled(town)) {
        town.mine.work(town, id, seconds);
        return;
      }
      if (TownIndustry.processor(kind)) {
        if (kind == Place.washPlace &&
            town.water.spend(town, id, seconds) < seconds - 1e-6) {
          throw StateError('Missing wash water.');
        }
        town.industry.work(
          town,
          id,
          kind,
          seconds,
          grainReserves:
              kind == Place.communityKitchen &&
              hasTechnology(Technology.grainReserves),
        );
        return;
      }
      final good = switch (kind) {
        final place when place.producesProvisions => TradeGood.provisions,
        final place when place.craftsWares => TradeGood.wares,
        Place.lumberCamp ||
        Place.mineralWorks ||
        Place.rangerLodge => TradeGood.materials,
        _ => null,
      };
      if (good == null || seconds <= 0 || town.stock[good]! >= 24) return;
      final duration = good == TradeGood.provisions ? 8 : 12;
      final abundance = kind == Place.lumberCamp
          ? 1 + math.min(12, town.colony.timberCount(id)) / 24
          : 1.0;
      var progress =
          town.productionProgress[good]! +
          (seconds + town.water.support(town, id, kind, seconds)) * abundance;
      while (progress >= duration - 1e-9 && town.stock[good]! < 24) {
        progress = math.max(0, progress - duration);
        town.stock[good] = town.stock[good]! + 1;
        town.produced[good] = town.produced[good]! + 1;
      }
      town.productionProgress[good] = town.stock[good]! >= 24 ? 0 : progress;
    };
    town.colony.regionalMood = () =>
        (town.provisionBenefitUntil > town.colony.clock ? 3 : 0) +
        (projects.contains('network') ? 2 : 0);
  }

  void setSpeed(int value) {
    if (!Rules.simulationSpeeds.contains(value)) {
      throw const FormatException('Invalid regional speed.');
    }
    for (final t in towns.values) {
      t.colony.speed = value;
    }
  }

  void setFreeBuild(bool enabled) {
    for (final town in towns.values) {
      town.colony.session.unlimited = enabled;
    }
    if (enabled) {
      for (final p in [
        EnvironmentPreset.tundra,
        EnvironmentPreset.deepForest,
        EnvironmentPreset.caverns,
      ]) {
        _revealEnvironment(p);
      }
    }
  }

  void update(double elapsed) {
    final first = capital.colony;
    first.remainder += elapsed.clamp(0.0, .05) * first.speed;
    while (first.remainder >= .05 - 1e-9) {
      first.remainder = math.max(0, first.remainder - .05);
      for (final town in towns.values) {
        town.colony.advanceRegionalTick();
        town.mine.tick(town, .05);
      }
      _tradeTick(.05);
      if (clock + 1e-9 >= nextRegionalAt) {
        nextRegionalAt = clock + 1;
        _progress();
        _patronTick();
        _closeExpiredFairs();
        growVillages();
        _reportFrontier();
        _discoveryTick();
        if (almanac.enabled && clock >= _nextAlmanacAt) {
          _nextAlmanacAt = clock + 4;
          collectAlmanac();
        }
      }
    }
    if (first.remainder < 1e-9) first.remainder = 0;
    for (final town in towns.values) {
      town.colony.remainder = first.remainder;
    }
  }

  void remember(String kind, String site, String text) {
    final letterArt = switch (kind) {
      'watershed' => 'initiative-sluice',
      'trade-fair' || 'guild-seat' => 'initiative-oven',
      'field-medicine' => 'initiative-healing-leaf',
      'pilotage' => 'initiative-pilot-boat',
      _ => null,
    };
    if (letterArt != null) {
      almanac.see('initiative:$kind');
      almanac.see('sprite:$letterArt');
    }
    history.add({
      'id': 'regional-${nextFact++}',
      'at': clock,
      'kind': kind,
      'site': site,
      'text': text,
    });
    if (history.length > 120) history.removeAt(0);
  }

  String? discoveryIssue(String id) => _discoveryIssue(id, buyingRegion: false);

  String? _discoveryIssue(String id, {required bool buyingRegion}) {
    if (!geography.sites.any((s) => s.id == id)) {
      return 'Unknown regional site.';
    }
    if (discovered.contains(id)) return 'Already discovered.';
    final startingSite =
        id == 'site-01' || id == 'site-02' || buyingRegion && id == 'site-03';
    if (!(buyingRegion && id == 'site-03') &&
        !geography
            .neighbours(id)
            .any((e) => discovered.contains(e.other(id)))) {
      return 'Discover a connected trail first.';
    }
    if (!freeBuild && capital.stage == DevelopmentStage.hamlet) {
      return 'Reach Village: four people, real work and a staffed Market.';
    }
    if (!freeBuild && !startingSite && towns.length < 2) {
      return 'Found a second settlement to explore farther.';
    }
    if (!freeBuild &&
        !startingSite &&
        !tradeRoutes.values.any((route) => route.deliveries > 0)) {
      return 'Complete an automatic delivery to reveal the farther environments.';
    }
    if (!buyingRegion) {
      final development = localExpansionIssue(capital, explorationImprovements);
      if (development != null) return development;
      if (!freeBuild && capital.colony.session.money < discoveryPrice) {
        return 'Exploration costs ${Rules.coins(discoveryPrice)} coins from the founding town.';
      }
    }
    return null;
  }

  bool discover(String id) {
    if (discoveryIssue(id) != null) return false;
    if (!freeBuild) {
      capital.colony.session.money -= discoveryPrice;
    }
    discovered.add(id);
    remember(
      'discovery',
      id,
      'Discovered ${geography.site(id).environment.label}.',
    );
    return true;
  }

  static const connectedCharterFee = 10000;

  String? get landOfferTown => _landOfferTown;

  String get landOfferReminder {
    final deadline = _landOfferDeadline;
    if (deadline == null) return 'Letters of charter';
    final days = ((deadline - clock) / Rules.day).ceil();
    return days <= 1
        ? 'Letters of charter · last day'
        : 'Letters of charter · $days days left';
  }

  void enableConnectedCharters() {
    if (connectedCharters) return;
    connectedCharters = true;
    if (_landOffer.isNotEmpty) {
      _landOfferTown = activeId;
      _landOfferDeadline = clock + 3 * Rules.day;
      _landOffer = _landOffer
          .where((id) => connectedCharterIssue(id, checkPrice: false) == null)
          .toList();
      if (_landOffer.isEmpty) {
        _landOfferTown = null;
        _landOfferDeadline = null;
      }
    }
  }

  LandDirection? charterDirection(String id, [RegionalTown? town]) {
    town ??= active;
    if (towns.containsKey(id)) {
      final land = surveyedLand;
      return land.group(town.siteId).contains(id)
          ? null
          : land.towards(town.siteId, id, town.colony.world);
    }
    final origin = geography.site(town.siteId), target = geography.site(id);
    final dx = target.x - origin.x, dy = target.y - origin.y;
    final horizontal = dx >= 0 ? LandDirection.east : LandDirection.west;
    final vertical = dy >= 0 ? LandDirection.south : LandDirection.north;
    return [
      if (dx.abs() >= dy.abs()) ...[
        horizontal,
        vertical,
      ] else ...[
        vertical,
        horizontal,
      ],
      ...LandDirection.values,
    ].where((direction) => canSurveyEdge(town!, direction)).firstOrNull;
  }

  bool canSurveyEdge(RegionalTown town, LandDirection direction) =>
      town.colony.world.canExpand(direction) &&
      (!connectedCharters ||
          surveyedLand.canExtend(town.siteId, town.colony.world, direction));

  EnvironmentPreset charterBiome(RegionalSite site) =>
      towns.containsKey(site.id) &&
          !LandParcel.charterBiomes.contains(site.environment)
      ? EnvironmentPreset.plains
      : site.environment;

  String? connectedCharterIssue(String id, {bool checkPrice = true}) {
    if (_landOfferTown != null && _landOfferTown != activeId) {
      return 'Return to ${towns[_landOfferTown]?.name ?? 'the settlement that received the letters'}.';
    }
    if (charterDistricts.containsKey(id) || id == activeId) {
      return 'This land is already settled.';
    }
    final site = geography.site(id);
    if (!LandParcel.charterBiomes.contains(charterBiome(site)) ||
        charterDirection(id) == null) {
      return 'A surface edge is needed for this charter.';
    }
    if (checkPrice &&
        !freeBuild &&
        active.colony.session.money < connectedCharterFee) {
      return 'The surveying fee is ${Rules.coins(connectedCharterFee)} coins.';
    }
    if (active.colony.session.stroke != null) {
      return 'Finish the current construction stroke first.';
    }
    return null;
  }

  LandParcel? districtParcel(String id) {
    final district = charterDistricts[id];
    return district == null
        ? null
        : towns[district.$1]!.colony.world.parcels[district.$2];
  }

  Cell? charterFocus(String id) {
    final parcel = districtParcel(id);
    return parcel == null
        ? null
        : Cell(
            parcel.start + parcel.width ~/ 2,
            parcel.top + parcel.height ~/ 2,
          );
  }

  bool _acceptConnectedCharter(String id) {
    if (_landOfferDeadline != null && clock >= _landOfferDeadline! ||
        connectedCharterIssue(id) != null) {
      return false;
    }
    final site = geography.site(id), town = active;
    final frontierSurvey = towns.containsKey(id);
    final connectedBefore = surveyedLand.group(activeId);
    final index = town.colony.world.parcels.length;
    final direction = charterDirection(id)!;
    final price = freeBuild ? 0 : connectedCharterFee;
    if (!appendAdjoiningParcel(
      town,
      charterBiome(site),
      direction,
      price,
      charter: true,
    )) {
      return false;
    }
    if (!frontierSurvey) {
      charterDistricts[id] = (town.siteId, index);
      discovered.add(id);
      patronBonds[id] = PatronBond.pledged;
      final patron = patronAt(id);
      remember(
        'patron',
        town.siteId,
        '${patron.style} signed ${patron.holding} over to ${town.name}. The promise applies inside the new district. ${patron.promise}',
      );
    }
    for (final neighbour
        in surveyedLand.group(activeId).difference(connectedBefore)) {
      final other = towns[neighbour]!;
      remember(
        'land-unlocked',
        activeId,
        '${town.name} and ${other.name} now share a land frontier.',
      );
      remember(
        'land-unlocked',
        neighbour,
        '${other.name} and ${town.name} now share a land frontier.',
      );
    }
    _lastCharterWork = _combinedWork;
    _nextConnectedOffer = clock + Rules.day;
    _landOffer = const [];
    _landOfferTown = null;
    _landOfferDeadline = null;
    return true;
  }

  bool _issueConnectedOffer() {
    if (hasLandOffer) {
      if (_landOfferDeadline == null || clock < _landOfferDeadline!) {
        return false;
      }
      remember(
        'patron',
        _landOfferTown ?? activeId,
        'The barons withdrew their letters of charter.',
      );
      _landOffer = const [];
      _landOfferTown = null;
      _landOfferDeadline = null;
      _nextConnectedOffer = clock + Rules.day;
      return true;
    }
    if (clock < _nextConnectedOffer ||
        (freeBuild
            ? active.colony.world.cottages.length < 4
            : active.stage == DevelopmentStage.hamlet) ||
        (charterDistricts.isNotEmpty &&
            !freeBuild &&
            _combinedWork < _lastCharterWork + 12000)) {
      return false;
    }
    final prospects = geography.sites.where(
      (site) =>
          site.id != activeId &&
          connectedCharterIssue(site.id, checkPrice: false) == null &&
          (site.id == 'site-03' ||
              discovered.contains(site.id) ||
              geography
                  .neighbours(site.id)
                  .any((e) => discovered.contains(e.other(site.id)))),
    );
    final choices = [
      ...prospects.where((site) => towns.containsKey(site.id)),
      ...prospects.where((site) => !towns.containsKey(site.id)),
    ].take(3).map((site) => site.id).toList();
    if (choices.isEmpty) return false;
    _landOffer = choices;
    _landOfferAnnounced = false;
    _lastLandOfferDelivery = _regionalDeliveries;
    _landOfferTown = activeId;
    _landOfferDeadline = clock + 3 * Rules.day;
    remember(
      'patron',
      activeId,
      'Letters of charter arrived from the neighbouring houses.',
    );
    return true;
  }

  bool issueLandOffer() {
    if (connectedCharters) return _issueConnectedOffer();
    if (hasLandOffer ||
        (freeBuild
            ? capital.colony.world.cottages.length < 4
            : capital.stage == DevelopmentStage.hamlet)) {
      return false;
    }
    final deliveries = _regionalDeliveries;
    if (_lastLandOfferDelivery case final last? when deliveries <= last) {
      return false;
    }
    final prospects = geography.sites.where(
      (site) =>
          !towns.containsKey(site.id) &&
          (site.id == 'site-03' ||
              discovered.contains(site.id) ||
              geography
                  .neighbours(site.id)
                  .any((edge) => discovered.contains(edge.other(site.id)))),
    );
    final choices = prospects
        .where(
          (site) => regionalUnlockIssue(site.id, checkPrice: false) == null,
        )
        .take(3)
        .map((site) => site.id)
        .toList();
    if (choices.isEmpty) return false;
    _landOffer = choices;
    _lastLandOfferDelivery = deliveries;
    _landOfferAnnounced = false;
    return true;
  }

  int get _regionalDeliveries => tradeRoutes.values.fold<int>(
    0,
    (total, route) => total + route.deliveries,
  );

  void announceLandOffer() => _landOfferAnnounced = true;

  String? regionalUnlockIssue(String id, {bool checkPrice = true}) {
    if (!discovered.contains(id)) {
      final issue = _discoveryIssue(id, buyingRegion: true);
      if (issue != null) return issue;
    }
    return _foundingIssue(id, buyingRegion: true, checkPrice: checkPrice);
  }

  RegionalConnection? _uplandTrail(String id) {
    const originId = 'site-00';
    if (id != 'site-03' ||
        geography.path(originId, id, known: {...discovered, id}) != null) {
      return null;
    }
    final origin = geography.site(originId), site = geography.site(id);
    final shaft = origin.environment == EnvironmentPreset.caverns;
    final distance = (origin.x - site.x).abs() + (origin.y - site.y).abs();
    return RegionalConnection(
      'link-0-3',
      originId,
      id,
      shaft ? 35 : 36 + distance ~/ 12,
      shaft ? 'shaft' : 'pass',
    );
  }

  String? foundingIssue(String id) => _foundingIssue(id, buyingRegion: false);

  String? _foundingIssue(
    String id, {
    required bool buyingRegion,
    bool checkPrice = true,
    bool mayChart = false,
  }) {
    if (towns.containsKey(id)) return 'This settlement is already founded.';
    if (!buyingRegion && !mayChart && !discovered.contains(id)) {
      return 'Discover this site first.';
    }
    final trail = buyingRegion ? _uplandTrail(id) : null;
    final approach = trail?.terrain == 'shaft'
        ? trail
        : geography
              .neighbours(id)
              .where((e) => e.terrain == 'shaft' || e.terrain == 'sea')
              .firstOrNull;
    if (approach != null) {
      final issue = connectionReason(approach, charting: buyingRegion);
      if (issue != null) return issue;
    }
    if (!buyingRegion &&
        geography.path(
              'site-00',
              id,
              known: mayChart ? {...discovered, id} : discovered,
            ) ==
            null) {
      return 'A discovered travel connection is required.';
    }
    if (!freeBuild && capital.stage == DevelopmentStage.hamlet) {
      return 'Village development opens outward expansion.';
    }
    if (checkPrice &&
        !freeBuild &&
        capital.colony.session.money < foundingCost) {
      return 'Founding needs 60 coins: 50 move to the new town; 10 prepare the expedition.';
    }
    return null;
  }

  bool found(String id, {String? name}) {
    if (foundingIssue(id) != null) return false;
    return _found(id, name: name);
  }

  bool unlockRegion(String id) {
    if (connectedCharters) {
      return _landOffer.contains(id) && _acceptConnectedCharter(id);
    }
    if (!_landOffer.contains(id) || regionalUnlockIssue(id) != null) {
      return false;
    }
    if (!_found(
      id,
      name: politicsVersion > 0 ? patronAt(id).holding : null,
      chart: !discovered.contains(id),
    )) {
      return false;
    }
    if (politicsVersion > 0) {
      patronBonds[id] = PatronBond.pledged;
      remember(
        'patron',
        id,
        '${patronAt(id).style} entrusted the charter for ${towns[id]!.name} to our settlement.',
      );
    }
    _lastLandOfferDelivery = _regionalDeliveries;
    _landOffer = const [];
    _landOfferAnnounced = false;
    return true;
  }

  bool _found(String id, {String? name, bool chart = false}) {
    final site = geography.site(id);
    final preferred = _name(
      name ??
          (variedNames ? siteName(site) : null) ??
          '${site.environment == EnvironmentPreset.woodlands
              ? 'Alder'
              : site.environment == EnvironmentPreset.river
              ? 'River'
              : 'Wayfarer'} ${towns.length + 1}',
    );
    final title = ResidentIdentity.reserveLabel(
      preferred,
      _settlementNames(exceptTown: id),
    );
    final c = _regionalColony(site);
    c.adaptivePlanning = capital.colony.adaptivePlanning;
    c.households.enabled = capital.colony.households.enabled;
    c.lifeRules = capital.colony.lifeRules;
    if (c.households.enabled) {
      final used = {
        for (final town in towns.values) ...town.colony.livingNames,
      };
      for (final resident in c.people.values) {
        resident.name = c.newResidentName(resident, used);
      }
    }
    c.session.money = foundingAllocation;
    c.session.unlimited = freeBuild;
    if (chart) {
      if (_uplandTrail(id) case final trail?) {
        geography = RegionalGeography(
          geography.seedText,
          geography.sites,
          List.unmodifiable([...geography.connections, trail]),
          version: geography.version,
        );
      }
      discovered.add(id);
      remember('discovery', id, 'Discovered ${site.environment.label}.');
    }
    if (!freeBuild) {
      capital.colony.session.money -= foundingCost;
      capital.foundingSpent += foundingCost;
    }
    final town = RegionalTown(id, title, c);
    towns[id] = town;
    _wireTown(town);
    _seedNativeCommunity(town);
    remember(
      'founding',
      id,
      'Founded $title; 50 coins allocated to its treasury.',
    );
    return true;
  }

  bool visit(String id) {
    if (!towns.containsKey(id)) return false;
    activeId = id;
    return true;
  }

  static String _name(String input) {
    final name = input.trim();
    if (name.isEmpty ||
        name.length > 32 ||
        name.runes.any((r) => r < 32 || r == 127)) {
      throw const FormatException('Use a name of 1–32 printable characters.');
    }
    return name;
  }

  bool rename(String id, String name) {
    final town = towns[id];
    if (town == null) return false;
    final title = _name(name);
    if (_settlementNames(exceptTown: id).contains(title.toLowerCase())) {
      throw const FormatException(
        'That name already belongs to another settlement.',
      );
    }
    town.name = title;
    return true;
  }

  Set<String> _settlementNames({String? exceptTown}) => {
    for (final entry in _regionalNames.sites.entries)
      if (entry.key != exceptTown) entry.value.toLowerCase(),
    for (final id in charterDistricts.keys) patronAt(id).holding.toLowerCase(),
    for (final town in towns.values)
      if (town.siteId != exceptTown) town.name.toLowerCase(),
    for (final find in frontier)
      if (find.localVillage case final village?) village.name.toLowerCase(),
  };

  SaveSnapshot snapshot() => SaveSnapshot(
    towns.values.fold<int>(
      nextFact + discovered.length,
      (n, t) => n + t.colony.session.revision,
    ),
    encode(),
  );
  bool persist(SaveSnapshot snapshot, void Function(String) write) {
    if (snapshot.text != encode()) return false;
    write(snapshot.text);
    return true;
  }

  String encode({bool compactTerrain = false}) => JsonFragment.object({
    'schema': schema,
    'regionalVersion': 1,
    if (constructionVersion > 0) 'constructionVersion': constructionVersion,
    if (almanac.isNotEmpty) 'almanac': almanac.toJson(),
    if (_technologies.isNotEmpty)
      'technologies': [
        for (final node in Technology.values)
          if (_technologies.contains(node)) node.id,
      ],
    if (contentVersion > 0) 'contentVersion': contentVersion,
    if (journeyVersion > 0) 'journeyVersion': journeyVersion,
    if (connectedCharters)
      'connectedCharters': {
        'districts': {
          for (final e in charterDistricts.entries)
            e.key: [e.value.$1, e.value.$2],
        },
        'commissions': charterCommissions.toList(),
        'town': _landOfferTown,
        'deadline': _landOfferDeadline,
        'next': _nextConnectedOffer,
        'work': _lastCharterWork,
        if (towns.length > 1)
          'origins': {
            for (final entry in surveyedLand.origins.entries)
              entry.key: [entry.value.x, entry.value.y],
          },
      },
    if (variedNames) 'variedNames': true,
    if (expandedNames) 'expandedNames': true,
    if (_initiatives.isNotEmpty)
      'initiatives': {
        for (final row in _initiatives.entries) row.key: row.value.toJson(),
      },
    if (_civicOrders.isNotEmpty)
      'civicOrders': {
        for (final row in _civicOrders.entries)
          row.key: [
            for (final order in row.value)
              [order.mandate.name, order.delivered],
          ],
      },
    if (politicsVersion > 0)
      'patrons': {for (final e in patronBonds.entries) e.key: e.value.name},
    'geography': geography.toJson(),
    'active': activeId,
    'discovered': discovered.toList(),
    'towns': JsonFragment.array(
      towns.values.map((town) => town.encoded(compactTerrain: compactTerrain)),
    ),
    'clock': clock,
    'nextRegionalAt': nextRegionalAt,
    'nextFact': nextFact,
    'history': history,
    'projects': projects.toList(),
    'trade': tradeJson(),
    'discoveries': discoveriesJson(),
    if (_lastLandOfferDelivery case final deliveries?)
      'landOffer': {
        'delivery': deliveries,
        'choices': _landOffer,
        'announced': _landOfferAnnounced,
      },
    if (frontier.isNotEmpty) 'frontier': frontierJson(),
  }).text;
  factory SettlementRegion.decode(String text) => decodeCheckpoint(text).region;

  static ({
    SettlementRegion region,
    int schema,
    bool hasDiscoveries,
    bool recovered,
  })
  decodeCheckpoint(String text) {
    final raw = jsonDecode(text);
    if (raw is! Map || raw['schema'] is! int) {
      throw const FormatException('Invalid regional save.');
    }
    var recovered = false;
    final region = raw['schema'] == schema
        ? SettlementRegion._restore(raw, () => recovered = true)
        : SettlementRegion.fromColony(Colony.decode(text));
    return (
      region: region,
      schema: raw['schema'] as int,
      hasDiscoveries: raw['discoveries'] != null,
      recovered: recovered,
    );
  }

  factory SettlementRegion._restore(Map raw, void Function() onRecovery) {
    Never bad() => throw const FormatException('Invalid regional checkpoint.');
    int integer(dynamic n, [int maximum = 1000000000000]) {
      if (n is! int || n < 0 || n > maximum) bad();
      return n;
    }

    double number(dynamic n, [double min = 0, double max = 1e12]) {
      if (n is! num || !n.isFinite || n < min || n > max) bad();
      return n.toDouble();
    }

    if (raw['regionalVersion'] != 1 ||
        raw['towns'] is! List ||
        raw['towns'].isEmpty ||
        raw['towns'].length > 32 ||
        raw['discovered'] is! List ||
        raw['discovered'].length > 32 ||
        raw['history'] is! List ||
        raw['history'].length > 120 ||
        raw['projects'] is! List) {
      bad();
    }
    final geography = RegionalGeography.decode(raw['geography']);
    final known = geography.sites.map((s) => s.id).toSet();
    final discovered = <String>{};
    for (final id in raw['discovered']) {
      if (id is! String || !known.contains(id) || !discovered.add(id)) bad();
    }
    if (!discovered.contains('site-00') ||
        discovered.any(
          (id) => geography.path('site-00', id, known: discovered) == null,
        )) {
      bad();
    }
    final towns = <String, RegionalTown>{};
    final overfilled = <(RegionalTown, TradeGood)>[];
    for (final value in raw['towns']) {
      if (value is! Map ||
          value['site'] is! String ||
          !discovered.contains(value['site']) ||
          towns.containsKey(value['site']) ||
          value['name'] is! String) {
        bad();
      }
      final data = value['colony'];
      if (data is! Map) bad();
      final c = Colony.fromRegion(data, onRecovery: onRecovery);
      final site = geography.site(value['site']);
      if (value['site'] != 'site-00' &&
          (c.world.seed != seedNumber(site.terrainSeed) ||
              c.world.generation?.preset != site.environment)) {
        bad();
      }
      final stage = DevelopmentStage.values.firstWhere(
        (s) => s.name == value['stage'],
        orElse: () => throw const FormatException('Invalid development stage.'),
      );
      final town = RegionalTown(
        value['site'],
        _name(value['name']),
        c,
        stage: stage,
      );
      if (town.name != value['name']) bad();
      if (value['village'] != null) {
        final village = value['village'];
        if (value['site'] == 'site-00' ||
            village is! Map ||
            village['version'] != 1) {
          bad();
        }
        town.selfGrowing = true;
        town.nextGrowthAt = number(
          village['nextGrowthAt'],
          0,
          c.clock + Rules.day + .001,
        );
      }
      for (final (key, target) in [
        ('stock', town.stock),
        ('supplied', town.supplied),
        ('produced', town.produced),
      ]) {
        final map = value[key];
        if (map is! Map || map.length != TradeGood.values.length) bad();
        for (final g in TradeGood.values) {
          target[g] = integer(map[g.name]);
        }
      }
      if (value['productionProgress'] is! Map) bad();
      for (final g in TradeGood.values) {
        town.productionProgress[g] = number(
          value['productionProgress'][g.name],
          0,
          g == TradeGood.provisions ? 8 : 12,
        );
        if (town.stock[g]! > 64 ||
            town.stock[g]! > town.produced[g]! ||
            town.supplied[g]! > RegionalTown.supplyLimit + 3) {
          bad();
        }
        if (town.supplied[g]! > RegionalTown.supplyLimit) {
          overfilled.add((town, g));
        }
      }
      if (value.containsKey('industry')) {
        town.industry.restore(value['industry'], town);
      }
      town.rooms.defaultCells = (id) => InteriorPlan.forTarget(
        InteriorTarget(
          id.startsWith('home-') ? InteriorKind.house : InteriorKind.building,
          id,
        ),
        town.colony,
        defaults: true,
      ).objects.map((o) => o.cell).toList();
      if (value.containsKey('rooms')) {
        town.rooms.restore(
          value['rooms'],
          town.colony.world,
          town.produced[TradeGood.materials]!,
          town.produced[TradeGood.wares]!,
        );
      }
      if (value.containsKey('water')) town.water.restore(value['water'], town);
      if (value.containsKey('mine')) town.mine.restore(value['mine'], town);
      if (value.containsKey('journal')) {
        town.journal.restore(
          value['journal'],
          known,
          geography.connections.map((e) => e.id).toSet(),
          town.siteId,
          c.clock,
          town.produced[TradeGood.wares]!,
        );
      }
      if (value.containsKey('conservation')) {
        town.conservation.restore(value['conservation'], town);
      }
      final roomInputs =
          town.rooms.orders.where((o) => o.reserved).length +
          town.conservation.orders.values.where((o) => o.reserved).length;
      for (final g in TradeGood.values) {
        final used =
            town.industry.batches.values
                .where((b) => TownIndustry.input(b.kind) == g)
                .fold<int>(0, (n, b) => n + b.consumed) +
            (g == TradeGood.materials || g == TradeGood.wares
                ? roomInputs
                : 0) +
            (g == TradeGood.wares
                ? town.journal.reports.values.where((r) => r.reserved).length
                : 0);
        if (used > town.produced[g]!) bad();
      }
      town.chronicle.restore(value['chronicle'], c.clock);
      town.foundingSpent = integer(value['foundingSpent']);
      town.importsSpent = integer(value['importsSpent']);
      town.exportsEarned = integer(value['exportsEarned']);
      town.projectsSpent = integer(value['projectsSpent']);
      town.deliveries = integer(value['deliveries']);
      if (value['landmark'] != null &&
          (value['landmark'] is! String ||
              !RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(value['landmark']))) {
        bad();
      }
      town.landmark = value['landmark'];
      town.provisionBenefitUntil = number(
        value['provisionBenefitUntil'],
        0,
        c.clock + 60.001,
      );
      if (value['camera'] != null) {
        final camera = value['camera'];
        if (camera is! List || camera.length != 3) bad();
        town.camera = [
          number(
            camera[0],
            math.min(-1000, (c.world.left - 16) * 12 - 30).toDouble(),
            10000,
          ),
          number(
            camera[1],
            math.min(-1000, (c.world.top - 16) * 12 - 30).toDouble(),
            10000,
          ),
          number(camera[2], Rules.minCameraZoom, Rules.maxCameraZoom),
        ];
      }
      towns[town.siteId] = town;
    }
    if (!towns.containsKey('site-00') ||
        raw['active'] is! String ||
        !towns.containsKey(raw['active'])) {
      bad();
    }
    final region = SettlementRegion._(
      geography,
      towns,
      discovered,
      raw['active'],
    );
    if (number(raw['clock']) != region.clock ||
        towns.values.any(
          (t) =>
              t.colony.clock != region.clock ||
              t.colony.speed != region.speed ||
              t.colony.session.unlimited != region.freeBuild ||
              t.colony.remainder != region.capital.colony.remainder,
        )) {
      bad();
    }
    region.nextRegionalAt = number(raw['nextRegionalAt']);
    region.nextFact = integer(raw['nextFact']);
    if (region.nextFact < 1) bad();
    final facts = <String>{};
    for (final fact in raw['history']) {
      if (fact is! Map ||
          fact['id'] is! String ||
          !RegExp(r'^regional-[0-9]+$').hasMatch(fact['id']) ||
          !facts.add(fact['id']) ||
          fact['text'] is! String ||
          fact['text'].length > 500 ||
          fact['kind'] is! String ||
          !known.contains(fact['site'])) {
        bad();
      }
      number(fact['at'], 0, region.clock + .001);
      if (int.parse((fact['id'] as String).split('-').last) >=
          region.nextFact) {
        bad();
      }
      region.history.add(Map<String, Object?>.from(fact));
    }
    for (final p in raw['projects']) {
      if (p is! String ||
          !['network', 'landmark', 'resilient'].contains(p) ||
          !region.projects.add(p)) {
        bad();
      }
    }
    region.restoreTrade(raw['trade']);
    for (final town in towns.values) {
      for (final report in town.journal.reports.values) {
        if (int.parse(report.shipment.split('-').last) >= region.nextShipment ||
            !towns.containsKey(report.origin) ||
            !towns.containsKey(report.destination)) {
          bad();
        }
        final shipment = region.shipments[report.shipment];
        if (shipment != null &&
            (shipment.state != ShipmentState.delivered ||
                shipment.origin != report.origin ||
                shipment.destination != report.destination ||
                shipment.good.name != report.good ||
                shipment.quantity != report.quantity ||
                shipment.departed != report.departed ||
                shipment.finished != report.delivered)) {
          bad();
        }
      }
    }

    if (raw.containsKey('journeyVersion')) {
      if (raw['journeyVersion'] is! int || raw['journeyVersion'] != 1) bad();
      region.journeyVersion = 1;
    }
    if (raw.containsKey('contentVersion')) {
      if (raw['contentVersion'] != 1) bad();
      region.contentVersion = 1;
    }
    if (raw['discoveries'] != null) {
      region.restoreDiscoveries(raw['discoveries']);
    } else {
      region.discoveryRng =
          1 + (region.capital.colony.world.seed + 67867967) % 2147483646;
      region.nextDiscoveryAt = region.clock + 3 * Rules.day;
    }
    if (raw.containsKey('constructionVersion')) {
      if (raw['constructionVersion'] is! int ||
          ![1, 2, 3, 4].contains(raw['constructionVersion'])) {
        bad();
      }
      region.constructionVersion = raw['constructionVersion'] as int;
    }
    if (raw.containsKey('technologies')) {
      final ids = raw['technologies'];
      if (ids is! List || ids.length >= Technology.values.length) bad();
      for (final id in ids) {
        final node = Technology.byId[id];
        if (node == null ||
            node == Technology.founding ||
            !region._grantTechnology(node)) {
          bad();
        }
      }
      if (region._technologies.any(
        (node) => !node.requires.every(region.hasTechnology),
      )) {
        bad();
      }
    }
    if (!region.hasTechnology(Technology.grainReserves) &&
        towns.values.any(
          (town) => town.industry.batches.values.any(
            (batch) => batch.crockSealed || batch.crocksOpened > 0,
          ),
        )) {
      bad();
    }
    for (final value in raw['towns'] as List) {
      if (!(value as Map).containsKey('signet')) continue;
      final town = towns[value['site']]!;
      final saved = value['signet'];
      if (saved is! List ||
          saved.length != 2 ||
          saved[1] is! int ||
          saved[1] < 1 ||
          saved[1] > town.colony.day) {
        bad();
      }
      final node = Technology.byId[saved[0]];
      if (saved[0] != null &&
          (node == null ||
              node.signetSprite == null ||
              !region.hasTechnology(node))) {
        bad();
      }
      town._signet = node;
      town._signetDay = saved[1] as int;
    }
    if (raw['frontier'] != null) region.restoreFrontier(raw['frontier']);
    if (raw['connectedCharters'] case final linked?) {
      if (linked is! Map ||
          linked['districts'] is! Map ||
          linked['commissions'] is! List) {
        bad();
      }
      region.connectedCharters = true;
      for (final e in (linked['districts'] as Map).entries) {
        final value = e.value;
        if (e.key is! String ||
            !known.contains(e.key) ||
            towns.containsKey(e.key) ||
            !region.discovered.contains(e.key) ||
            value is! List ||
            value.length != 2 ||
            value[0] is! String ||
            !towns.containsKey(value[0]) ||
            value[1] is! int ||
            value[1] < 0 ||
            value[1] >= towns[value[0]]!.colony.world.parcels.length ||
            towns[value[0]]!.colony.world.parcels[value[1]].biome !=
                geography.site(e.key).environment) {
          bad();
        }
        region.charterDistricts[e.key as String] = (
          value[0] as String,
          value[1] as int,
        );
      }
      for (final id in linked['commissions']) {
        if (id is! String ||
            !region.charterDistricts.containsKey(id) ||
            !region.charterCommissions.add(id)) {
          bad();
        }
      }
      if (linked['town'] != null && !towns.containsKey(linked['town'])) bad();
      region._landOfferTown = linked['town'] as String?;
      region._landOfferDeadline = linked['deadline'] == null
          ? null
          : number(linked['deadline']);
      region._nextConnectedOffer = number(linked['next']);
      region._lastCharterWork = integer(linked['work']);
      if (linked['origins'] case final origins?) {
        final worlds = region._surfaceLand;
        if (origins is! Map || origins.length != worlds.length) bad();
        final rectangles = <math.Rectangle<int>>[];
        for (final id in worlds.keys) {
          final raw = origins[id];
          if (raw is! List ||
              raw.length != 2 ||
              raw.any((v) => v is! int || v.abs() > 4096)) {
            bad();
          }
          final origin = Cell(raw[0] as int, raw[1] as int);
          final bounds = landBounds(worlds[id]!, origin);
          if (rectangles.any(
            (other) => SettlementLand.overlaps(other, bounds),
          )) {
            bad();
          }
          rectangles.add(bounds);
          region._landOrigins[id] = origin;
        }
      }
    }

    if (raw.containsKey('initiatives')) {
      final saved = raw['initiatives'];
      if (saved is! Map || saved.isEmpty || saved.length > towns.length) bad();
      for (final row in saved.entries) {
        if (row.key is! String || !towns.containsKey(row.key)) bad();
        region._initiatives[row.key as String] = TownInitiatives.restore(
          row.value,
        );
      }
    }
    for (final (town, good) in overfilled) {
      if (!region._recoverFairReturn(town, good)) bad();
      onRecovery();
    }
    if (raw.containsKey('civicOrders')) {
      region._restoreCivicOrders(raw['civicOrders']);
    }
    for (final town in towns.values) {
      final destination = town.colony.workforce.agreement?.destination;
      if (destination != null &&
          (destination == town.siteId || !towns.containsKey(destination))) {
        bad();
      }
    }
    if (raw.containsKey('expandedNames')) {
      if (raw['expandedNames'] != true || raw['variedNames'] != true) bad();
      region.expandedNames = true;
    }
    if (raw.containsKey('almanac')) region.almanac.restore(raw['almanac']);
    if (raw.containsKey('variedNames')) {
      if (raw['variedNames'] != true) bad();
      region.variedNames = true;
    }
    if (raw.containsKey('patrons')) {
      final patrons = raw['patrons'];
      if (patrons is! Map ||
          patrons.length >= towns.length + region.charterDistricts.length) {
        bad();
      }
      region.politicsVersion = 1;
      for (final entry in patrons.entries) {
        if (entry.key == region.capital.siteId ||
            !towns.containsKey(entry.key) &&
                !region.charterDistricts.containsKey(entry.key)) {
          bad();
        }
        final bond = PatronBond.values
            .where((b) => b.name == entry.value)
            .firstOrNull;
        if (bond == null) bad();
        region.patronBonds[entry.key as String] = bond;
      }
    }

    if (raw['landOffer'] case final offer?) {
      if (offer is! Map ||
          offer['choices'] is! List ||
          offer['announced'] is! bool) {
        bad();
      }
      final choices = offer['choices'] as List;
      if (choices.length > 3 ||
          choices.toSet().length != choices.length ||
          choices.any(
            (id) =>
                !known.contains(id) ||
                towns.containsKey(id) &&
                    (!region.connectedCharters || region._landOfferTown == id),
          )) {
        bad();
      }
      region._lastLandOfferDelivery = integer(offer['delivery']);
      region._landOffer = List<String>.from(choices);
      region._landOfferAnnounced = offer['announced'];
    }
    for (final town in towns.values) {
      for (final o in town.conservation.orders.values) {
        if (!region.frontier.any(
          (f) =>
              f.id == o.find &&
              f.site == town.siteId &&
              f.claimed &&
              f.kind == FrontierKind.ruins,
        )) {
          bad();
        }
      }
    }
    for (final town in towns.values.where((t) => t.selfGrowing)) {
      if (!region.frontier.any(
        (f) => f.villageSite == town.siteId && f.claimed,
      )) {
        bad();
      }
    }
    region._refreshStudyOffer();
    return region;
  }
}
