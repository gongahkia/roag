import 'dart:convert';
import 'dart:math' as math;

import 'json_fragment.dart';
import 'construction_progression.dart';

import 'climate.dart';
import 'colony.dart';
import 'model.dart';
import 'room_layout.dart';
import 'field_journal.dart';
import 'interior.dart';
import 'parcel_fields.dart';
import 'prepared_terrain.dart';
import 'ecological_terrain.dart';
import 'region_geometry.dart';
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
part 'regional_progression.dart';
part 'regional_discoveries.dart';
part 'frontier.dart';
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
  bool selfGrowing = false;
  double nextGrowthAt = 0;
  RegionalTown(
    this.siteId,
    this.name,
    this.colony, {
    this.stage = DevelopmentStage.hamlet,
  });
  List<bool> get villageRequirements => [
    colony.people.length >= 4,
    colony.workEarned >= 3000,
    colony
        .places(Place.market)
        .any((p) => colony.staffed(p.key) && colony.placeAccess(p.key) != null),
  ];
  List<bool> get townRequirements => [
    colony.people.length >= 8,
    colony.people.values.fold<double>(0, (n, r) => n + r.workedSeconds) >= 120,
    [Place.green, Place.hall, Place.wellCourt, Place.fountainSquare].any(
      (place) =>
          colony.places(place).any((p) => colony.placeAccess(p.key) != null),
    ),
    deliveries > 0 || colony.workEarned >= 20000,
  ];
  bool get protected => colony.people.values.any(colony.ready);
  void recognise() {
    if (stage.index < DevelopmentStage.village.index &&
        villageRequirements.every((v) => v)) {
      stage = DevelopmentStage.village;
    }
    if (stage.index < DevelopmentStage.town.index &&
        townRequirements.every((v) => v)) {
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
  JsonFragment encoded() => JsonFragment.object(_json(colony.encoded()));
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
    if (selfGrowing) 'village': {'version': 1, 'nextGrowthAt': nextGrowthAt},
  };
}

// One capital clock orders every town. Only the selected town owns a Flame renderer.
class SettlementRegion {
  static const schema = 7, foundingCost = 60000, foundingAllocation = 50000;
  RegionalGeography geography;
  final Map<String, RegionalTown> towns;
  final Set<String> discovered;
  final Set<String> projects = {};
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

  bool profile = false;
  int activeModelUs = 0, backgroundModelUs = 0, tradeUs = 0, schedulingUs = 0;
  ProgressionMode progression = ProgressionMode.legacy;
  int constructionVersion = 0;
  int contentVersion = 0;
  int journeyVersion = 0;
  final Set<Discovery> discoveries = {};
  final List<FrontierFind> frontier = [];
  final Set<String> discoveryMilestones = {};
  DiscoveryOffer? pendingDiscovery;
  int discoveryRng = 1;
  double nextDiscoveryAt = 0;
  bool earlyDiscovery = false;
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
    final town = RegionalTown('site-00', _name(name), colony)..recognise();
    final region = SettlementRegion._(
      g,
      {'site-00': town},
      {'site-00'},
      'site-00',
    );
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
  void _wireTown(RegionalTown town) {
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
    town.colony.productionBonus = (place) =>
        1 +
        (place == Place.garden && discoveries.contains(Discovery.harvest) ||
                place.craftsWares && discoveries.contains(Discovery.craft)
            ? .15
            : 0);
    town.colony.damageMultiplier = () =>
        discoveries.contains(Discovery.preparedness) ? .8 : 1;
    town.colony.visitorInterval = () =>
        discoveries.contains(Discovery.hospitality) ? .8 : 1;
    town.colony.communityStewardship = () =>
        discoveries.contains(Discovery.stewardship) ? 6 : 0;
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
    town.colony.servicePortions = town.industry.portions;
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
      return town.colony.kind(id) == Place.mineDepot ||
              town.colony.kind(id) == Place.mineralWorks &&
                  town.mine.enabled(town)
          ? 'Mine loads created: ${town.mine.loads.values.fold<int>(0, (n, b) => n + b.created)} · delivered: ${town.mine.loads.values.fold<int>(0, (n, b) => n + b.delivered)}. Materials in storage: ${town.stock[TradeGood.materials]}/24. Connected tracks and a present loader are required. Broken connections retain their loads.\n'
          : town.industry.describe(town, id);
    };
    town.colony.onProductiveWork = (id, kind, seconds) {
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
        town.industry.work(town, id, kind, seconds);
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
        final watch = profile ? (Stopwatch()..start()) : null;
        town.colony.advanceRegionalTick();
        town.mine.tick(town, .05);
        if (watch != null) {
          if (town.siteId == activeId) {
            activeModelUs += watch.elapsedMicroseconds;
          } else {
            backgroundModelUs += watch.elapsedMicroseconds;
          }
        }
      }
      final watch = profile ? (Stopwatch()..start()) : null;
      _tradeTick(.05);
      if (watch != null) {
        tradeUs += watch.elapsedMicroseconds;
        watch.reset();
      }
      if (clock + 1e-9 >= nextRegionalAt) {
        nextRegionalAt = clock + 1;
        _progress();
        growVillages();
        _discoveryTick();
      }
      if (watch != null) schedulingUs += watch.elapsedMicroseconds;
    }
    if (first.remainder < 1e-9) first.remainder = 0;
    for (final town in towns.values) {
      town.colony.remainder = first.remainder;
    }
  }

  void remember(String kind, String site, String text) {
    history.add({
      'id': 'regional-${nextFact++}',
      'at': clock,
      'kind': kind,
      'site': site,
      'text': text,
    });
    if (history.length > 120) history.removeAt(0);
  }

  String? discoveryIssue(String id) {
    if (!geography.sites.any((s) => s.id == id)) {
      return 'Unknown regional site.';
    }
    if (discovered.contains(id)) return 'Already discovered.';
    if (!geography
        .neighbours(id)
        .any((e) => discovered.contains(e.other(id)))) {
      return 'Discover a connected trail first.';
    }
    if (!freeBuild && capital.stage == DevelopmentStage.hamlet) {
      return 'Reach Village: four people, real work and a staffed Market.';
    }
    if (!freeBuild &&
        !['site-01', 'site-02'].contains(id) &&
        towns.length < 2) {
      return 'Found a second settlement to explore farther.';
    }
    if (!freeBuild &&
        !['site-01', 'site-02'].contains(id) &&
        !tradeRoutes.values.any((route) => route.deliveries > 0)) {
      return 'Complete an automatic delivery to reveal the farther environments.';
    }
    final development = localExpansionIssue(capital, explorationImprovements);
    if (development != null) return development;
    if (!freeBuild && capital.colony.session.money < discoveryPrice) {
      return 'Exploration costs ${Rules.coins(discoveryPrice)} coins from the founding town.';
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

  String? foundingIssue(String id) {
    if (towns.containsKey(id)) return 'This settlement is already founded.';
    if (!discovered.contains(id)) return 'Discover this site first.';
    final approach = geography
        .neighbours(id)
        .where((e) => e.terrain == 'shaft' || e.terrain == 'sea')
        .firstOrNull;
    if (approach != null && connectionReason(approach) != null) {
      return connectionReason(approach);
    }
    if (geography.path('site-00', id, known: discovered) == null) {
      return 'A discovered travel connection is required.';
    }
    if (!freeBuild && capital.stage == DevelopmentStage.hamlet) {
      return 'Village development opens outward expansion.';
    }
    if (!freeBuild && capital.colony.session.money < foundingCost) {
      return 'Founding needs 60 coins: 50 move to the new town; 10 prepare the expedition.';
    }
    return null;
  }

  bool found(String id, {String? name}) {
    if (foundingIssue(id) != null) return false;
    final site = geography.site(id);
    final title = _name(
      name ??
          '${site.environment == EnvironmentPreset.woodlands
              ? 'Alder'
              : site.environment == EnvironmentPreset.river
              ? 'River'
              : 'Wayfarer'} ${towns.length + 1}',
    );
    final c = _regionalColony(site);
    c.adaptivePlanning = capital.colony.adaptivePlanning;
    c.session.money = foundingAllocation;
    c.session.unlimited = freeBuild;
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
    town.name = _name(name);
    return true;
  }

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

  String encode() => JsonFragment.object({
    'schema': schema,
    'regionalVersion': 1,
    if (constructionVersion > 0) 'constructionVersion': constructionVersion,
    if (contentVersion > 0) 'contentVersion': contentVersion,
    if (journeyVersion > 0) 'journeyVersion': journeyVersion,
    'geography': geography.toJson(),
    'active': activeId,
    'discovered': discovered.toList(),
    'towns': JsonFragment.array(towns.values.map((t) => t.encoded())),
    'clock': clock,
    'nextRegionalAt': nextRegionalAt,
    'nextFact': nextFact,
    'history': history,
    'projects': projects.toList(),
    'trade': tradeJson(),
    'discoveries': discoveriesJson(),
    if (frontier.isNotEmpty) 'frontier': frontierJson(),
  }).text;
  factory SettlementRegion.decode(String text) {
    final raw = jsonDecode(text);
    if (raw is! Map) throw const FormatException('Invalid regional save.');
    if (raw['schema'] != schema) {
      return SettlementRegion.fromColony(Colony.decode(text));
    }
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
    for (final value in raw['towns']) {
      if (value is! Map ||
          value['site'] is! String ||
          !discovered.contains(value['site']) ||
          towns.containsKey(value['site']) ||
          value['name'] is! String) {
        bad();
      }
      final c = Colony.decode(jsonEncode(value['colony']));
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
            town.supplied[g]! > 32) {
          bad();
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
          number(camera[2], 2, 6),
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
          raw['constructionVersion'] != 1) {
        bad();
      }
      region.constructionVersion = 1;
    }
    if (raw['frontier'] != null) region.restoreFrontier(raw['frontier']);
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
    return region;
  }
}
