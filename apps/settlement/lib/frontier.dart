part of 'region.dart';

enum FrontierKind { ruins, treasure, village }

enum FrontierResolution { explore, supplies, stewardship }

// only new discoveries receive themes; legacy marker art and rewards are retained.
enum RuinTheme {
  colonnade('Lost colonnade', 'civic-column', Tool.ancientColumn),
  gate('Forgotten ceremonial gate', 'civic-gate', Tool.ceremonialGate),
  buriedArchive('Buried archive', 'civic-hatch', Tool.archive),
  starChapel('Abandoned star chapel', 'civic-star-chapel', Tool.starShrine);

  final String label, sprite;
  final Tool tool;
  const RuinTheme(this.label, this.sprite, this.tool);
}

enum ExpeditionTerrain {
  woodland(
    'Woodland',
    'Woodcutters uncovered something while clearing the trees.',
  ),
  mountain(
    'Mountain',
    'The survey crew saw something on the far side of the ridge.',
  ),
  coast('Coastal', 'Sailors came back with a report from the coast.'),
  river('Riverside', 'The crossing crew spotted something on the new bank.'),
  marsh(
    'Marsh',
    'The crew found something above the waterline while opening the marsh.',
  ),
  cavern(
    'Cavern',
    'Lantern light revealed signs of earlier travellers in the rock.',
  ),
  drylands(
    'Drylands',
    'The road crew spotted traces of an old stop beyond the dry flats.',
  ),
  upland(
    'Upland',
    'Road builders found traces of settlement beyond the high ground.',
  );

  const ExpeditionTerrain(this.label, this.report);
  final String label, report;

  String discoveryName(FrontierKind kind) => switch ((this, kind)) {
    (woodland, FrontierKind.treasure) => 'Woodcutter’s cache',
    (mountain, FrontierKind.treasure) => 'Climber’s cairn',
    (coast, FrontierKind.treasure) => 'Castaway’s chest',
    (river, FrontierKind.treasure) => 'Ferryman’s strongbox',
    (marsh, FrontierKind.treasure) => 'Reedbank hoard',
    (cavern, FrontierKind.treasure) => 'Lamplighter’s cache',
    (drylands, FrontierKind.treasure) => 'Caravan’s buried chest',
    (upland, FrontierKind.treasure) => 'Shepherd’s cache',
    (_, FrontierKind.village) => '$label homesteads',
    (_, FrontierKind.ruins) => '$label ruins',
  };
}

class FrontierFind {
  final String site;
  final int parcel;
  final Cell cell;
  final FrontierKind kind;
  double? claimedAt;
  double? reportedAt;
  bool reportRead = false;
  bool keptSupplies = false;
  String? villageSite;
  LocalVillage? localVillage;
  RuinTheme? ruinTheme;
  final ExpeditionTerrain? expedition;
  final Cell? expeditionOrigin;
  FrontierFind(
    this.site,
    this.parcel,
    this.cell,
    this.kind, {
    this.expedition,
    this.expeditionOrigin,
  });
  String get id {
    final source = expeditionOrigin;
    return source == null
        ? '$site/$parcel/${kind.name}'
        : '$site/expedition/${source.x}/${source.y}';
  }

  bool get claimed => claimedAt != null;
  TradeGood? get supplyReward => switch (kind) {
    FrontierKind.ruins => TradeGood.materials,
    FrontierKind.treasure => TradeGood.provisions,
    FrontierKind.village => null,
  };

  Cell get focusCell => localVillage?.root ?? cell;
  Cell? roadApproach(Landscape world) {
    if (!world.contains(focusCell)) return null;
    final roads = world.arrivalPaths;
    if (roads.contains(focusCell)) return focusCell;
    if (localVillage != null) return null;
    return cell.neighbours.where(roads.contains).firstOrNull;
  }

  bool visibleIn(Landscape world) {
    if (localVillage != null) return false;
    if (!world.contains(cell) || claimed && kind == FrontierKind.treasure) {
      return false;
    }
    final lot = world.at(cell);
    return lot.buildingId == null &&
        lot.scenery == Scenery.none &&
        lot.terrain.buildable;
  }

  String get sprite =>
      ruinTheme?.sprite ??
      switch (kind) {
        FrontierKind.ruins => 'ruin-column',
        FrontierKind.treasure => 'interior-chest',
        FrontierKind.village => 'town-silhouette',
      };
  String get label =>
      localVillage?.name ??
      expedition?.discoveryName(kind) ??
      ruinTheme?.label ??
      switch (kind) {
        FrontierKind.ruins => 'Ancient ruins',
        FrontierKind.treasure => 'Hidden treasure',
        FrontierKind.village => 'Wayside village',
      };

  String get surveySummary => switch (kind) {
    FrontierKind.ruins => 'Study the old stonework or salvage loose stone.',
    FrontierKind.treasure =>
      'Open the cache for coins or bring provisions home.',
    FrontierKind.village when localVillage?.managed == false =>
      'Meet the residents or take charge of future building.',
    FrontierKind.village when localVillage != null =>
      'Meet the residents of a nearby village.',
    FrontierKind.village => 'Follow the report to reveal a nearby village.',
  };

  Map<String, Object?> toJson() => {
    'site': site,
    'parcel': parcel,
    'cell': [cell.x, cell.y],
    'kind': kind.name,
    if (expedition case final terrain?) 'expedition': terrain.name,
    if (expeditionOrigin case final origin?) 'origin': [origin.x, origin.y],
    if (ruinTheme != null) 'ruinTheme': ruinTheme!.name,
    if (claimedAt != null) 'claimedAt': claimedAt,
    if (keptSupplies) 'keptSupplies': true,
    if (reportedAt != null) 'reportedAt': reportedAt,
    if (reportRead) 'reportRead': true,
    if (villageSite != null) 'village': villageSite,
    if (localVillage != null) 'local': localVillage!.toJson(),
  };
}

LandParcel _findArea(Landscape world, int parcel) => parcel >= 0
    ? world.parcels[parcel]
    : LandParcel.area(
        0,
        0,
        world.baseWidth,
        world.baseHeight,
        world.generation?.preset ?? EnvironmentPreset.plains,
        LandDirection.east,
      );

bool _nearExpedition(Cell a, Cell b, int range) =>
    (a.x - b.x).abs() + (a.y - b.y).abs() <= range;

extension FrontierExploration on SettlementRegion {
  Iterable<FrontierFind> get localFinds =>
      frontier.where((f) => f.site == activeId);
  Iterable<FrontierFind> get knownLocalFinds => knownFindsAt(activeId);
  Iterable<FrontierFind> knownFindsAt(String townId) => frontier.where(
    (f) =>
        f.site == townId &&
        (!connectedCharters || f.reportedAt != null || f.claimed),
  );
  FrontierFind? get pendingFrontierReport => knownLocalFinds
      .where((f) => f.reportedAt != null && !f.reportRead && !f.claimed)
      .firstOrNull;
  Iterable<FrontierFind> get openFrontierChoices => frontierChoicesAt(activeId);
  Iterable<FrontierFind> frontierChoicesAt(String townId) => frontier.where(
    (f) => f.site == townId && f.reportedAt != null && !f.claimed,
  );

  FrontierFind? frontierAt(Cell cell) => knownLocalFinds
      .where((f) => f.cell == cell || f.focusCell == cell)
      .firstOrNull;

  void _reportFrontier() {
    if (!connectedCharters ||
        frontier.isEmpty ||
        !freeBuild && active.stage == DevelopmentStage.hamlet) {
      return;
    }
    final world = active.colony.world;
    final scan = (activeId, world, world.connectivityRevision, frontier.length);
    if (_lastFrontierScan == scan) return;
    _lastFrontierScan = scan;
    final routes = world.arrivalPaths;
    for (final find in localFinds) {
      if (find.reportedAt != null || find.claimed) continue;
      final cell = find.focusCell;
      const range = SettlementRegion.frontierReportRange;
      if (![
        for (var y = -range; y <= range; y++)
          for (var x = -range + y.abs(); x <= range - y.abs(); x++)
            Cell(cell.x + x, cell.y + y),
      ].any(routes.contains)) {
        continue;
      }
      find.reportedAt = clock;
      frontierReportRevision++;
      remember('frontier-report', find.site, switch (find.kind) {
        FrontierKind.ruins =>
          'The road crew saw old stonework beyond the road. They call it ${find.label}.',
        FrontierKind.treasure =>
          'A surveyor found a buried cache near the new road.',
        FrontierKind.village =>
          'People from ${find.label} sent a greeting when the road crew came near.',
      });
    }
  }

  void revealFrontier(LandParcel parcel, {LocalVillage? village}) {
    final world = active.colony.world;
    final candidates =
        [
          for (var y = parcel.top + 2; y < parcel.bottom - 2; y++)
            for (var x = parcel.start + 2; x < parcel.right - 2; x++)
              if (world.at(Cell(x, y)).terrain == Terrain.ground &&
                  !world.occupied(Cell(x, y)) &&
                  world.at(Cell(x, y)).scenery == Scenery.none)
                Cell(x, y),
        ]..sort((a, b) {
          final score = variation(
            world.seed,
            a,
            9349,
          ).compareTo(variation(world.seed, b, 9349));
          return score != 0
              ? score
              : world.indexOf(a).compareTo(world.indexOf(b));
        });
    final used = <Cell>[];
    for (final kind in FrontierKind.values) {
      if (kind == FrontierKind.village && village != null) {
        village.name = ResidentIdentity.reserveLabel(
          village.name,
          _settlementNames(),
        );
        village.nextGrowthAt = clock + Rules.day;
        final find = FrontierFind(
          activeId,
          world.parcels.length - 1,
          village.root,
          kind,
        )..localVillage = village;
        frontier.add(find);
        _arriveLocalVillage(active.colony, village.homes);
        continue;
      }
      final cell = candidates
          .where(
            (c) =>
                used.every((u) => (c.x - u.x).abs() + (c.y - u.y).abs() >= 5),
          )
          .firstOrNull;
      if (cell == null) continue;
      used.add(cell);
      frontier.add(
        FrontierFind(activeId, world.parcels.length - 1, cell, kind)
          ..ruinTheme = kind == FrontierKind.ruins
              ? RuinTheme.values[variation(world.seed, cell, 11213) %
                    RuinTheme.values.length]
              : null,
      );
    }
  }

  String? frontierIssue(
    FrontierFind find, {
    FrontierResolution resolution = FrontierResolution.explore,
  }) {
    if (!frontier.contains(find) || find.site != activeId) {
      return 'Visit the discovery’s town first.';
    }
    if (find.claimed) return 'Already explored; its outcome is saved.';
    if (connectedCharters && find.reportedAt == null) {
      return 'Reach the frontier with a connected road so the surveyors can report what they find.';
    }
    final c = active.colony;
    if (c.session.stroke != null) {
      return 'Finish the current construction first.';
    }
    if (find.roadApproach(c.world) == null) {
      return find.localVillage != null
          ? 'Connect this village’s lanes to your town with a continuous road first.'
          : 'Build or reopen a road from your town to a tile beside this site.';
    }
    return switch (resolution) {
      FrontierResolution.explore => null,
      FrontierResolution.supplies when find.supplyReward == null =>
        'There are no supplies to collect here.',
      FrontierResolution.supplies when frontierSupplyAmount(find) == 0 =>
        'The town stores are full.',
      FrontierResolution.stewardship when find.localVillage?.managed != false =>
        'There is no independent village to manage here.',
      _ => null,
    };
  }

  int frontierCoins(String site) => frontier
      .where((f) => f.site == site && f.claimed && !f.keptSupplies)
      .fold(0, (total, find) => total + frontierReward(find));

  int frontierReward(FrontierFind find) => switch (find.kind) {
    FrontierKind.treasure =>
      (8 +
              variation(towns[find.site]!.colony.world.seed, find.cell, 9371) %
                  11) *
          1000,
    FrontierKind.ruins =>
      (4 +
              variation(towns[find.site]!.colony.world.seed, find.cell, 9377) %
                  6) *
          1000,
    FrontierKind.village => 0,
  };
  int frontierSupplyAmount(FrontierFind find) {
    final good = find.supplyReward;
    return good == null ? 0 : math.min(6, _supplyRoom(towns[find.site]!, good));
  }

  bool exploreFrontier(
    FrontierFind find, {
    FrontierResolution resolution = FrontierResolution.explore,
  }) {
    if (frontierIssue(find, resolution: resolution) != null) return false;
    String? account;
    if (find.kind == FrontierKind.village) {
      if (find.localVillage == null) return _revealLocalVillage(find);
      if (resolution == FrontierResolution.stewardship) {
        find.localVillage!.managed = true;
        account = '${find.label} asked your town to take charge of building.';
      } else {
        account = 'Your town exchanged greetings with ${find.label}.';
      }
    } else if (resolution == FrontierResolution.supplies) {
      final good = find.supplyReward!, amount = frontierSupplyAmount(find);
      active.supplied[good] = active.supplied[good]! + amount;
      find.keptSupplies = true;
      account =
          'The crew brought back $amount ${good.label.toLowerCase()} from ${find.label}.';
    } else {
      active.colony.session.money += frontierReward(find);
      if (find.kind == FrontierKind.ruins) {
        const good = TradeGood.materials;
        active.supplied[good] =
            active.supplied[good]! + math.min(2, _supplyRoom(active, good));
      }
    }
    find.claimedAt = clock;
    remember(
      'frontier',
      find.site,
      account ??
          '${find.label} explored at ${find.cell.x + 1}, ${find.cell.y + 1}.',
    );
    return true;
  }

  bool ruinRestored(FrontierFind find) =>
      find.ruinTheme != null &&
      towns[find.site]!.colony.world.at(find.cell).place ==
          find.ruinTheme!.tool.place;

  String? ruinRestorationIssue(FrontierFind find) {
    if (!frontier.contains(find) ||
        find.site != activeId ||
        find.ruinTheme == null) {
      return 'Visit this themed discovery first.';
    }
    if (!find.claimed) {
      return 'Explore the ruins first; exploration rewards are collected once.';
    }
    if (ruinRestored(find)) return 'This site is already restored.';
    if (active.colony.construction.orderAt(find.cell) != null) {
      return 'The builders have this site on their work list.';
    }
    if (active.conservation.orders.containsKey(find.id)) {
      return 'Conservation was chosen for this site; its paid work and record are retained.';
    }
    final c = active.colony;
    if (c.session.stroke != null) {
      return 'Finish the current construction first.';
    }
    if (find.ruinTheme == RuinTheme.buriedArchive &&
        !active.colony.hasArchiveResearch) {
      return 'Interpret the records first: connect an Archive and complete 30 seconds of actual archivist work.';
    }
    final preview = c.session.preview(find.ruinTheme!.tool, find.cell);
    if (!preview.valid) return preview.message;
    if (!freeBuild && c.session.money < preview.cost) {
      return 'Restoration needs ${Rules.coins(preview.cost)} coins.';
    }
    return null;
  }

  bool restoreRuin(FrontierFind find) {
    if (ruinRestorationIssue(find) != null) return false;
    final c = active.colony;
    c.session.beginStroke(find.ruinTheme!.tool, find.cell);
    if (!c.session.finishStroke()) return false;
    c.reconcile(c.session.world);
    takeVillageControl(edited: [find.cell]);
    remember(
      'ruin-restored',
      activeId,
      '${find.label} restored as ${find.ruinTheme!.tool.label}. Exploration rewards remain collected.',
    );
    return true;
  }

  Colony _regionalColony(RegionalSite site) {
    final c =
        Colony(
            LandscapeSession(charterLandscape(site)),
            nativeFrontier: site.environment.newFrontier,
          )
          ..clock = clock
          ..remainder = capital.colony.remainder
          ..speed = speed
          ..incidentMode = capital.colony.incidentMode;
    c.climate = Climate(
      c.world.seed,
      calendar: capital.colony.climate.calendar,
      environment: site.environment,
    );
    c.nextIncidentAt = clock + 3 * Rules.day;
    c.nextSpecialAt = clock + 12;
    c.nextVisitorAt = clock + 18;
    return c;
  }

  bool _villageBuild(Colony c, Tool tool, Cell cell) {
    if (c.session.stroke != null || !c.session.preview(tool, cell).valid) {
      return false;
    }
    c.session.beginStroke(tool, cell);
    if (!c.session.finishStroke()) return false;
    c.reconcile(c.session.world);
    return true;
  }

  void _arriveLocalVillage(Colony c, Iterable<String> homes) {
    for (final id in homes) {
      final resident = c.people[id], home = c.world.cottages[id];
      if (resident == null || home == null || resident.arrived) continue;
      final access = c.world.access(home);
      if (access == null) continue;
      resident
        ..arrived = true
        ..cell = access
        ..x = access.x + .5
        ..y = access.y + .5
        ..activity = Activity.home
        ..route.clear();
    }
  }

  bool _revealLocalVillage(FrontierFind find) {
    final c = active.colony,
        world = c.world,
        parcel = _findArea(world, find.parcel);
    final plan = VillagePlan.generate(
      world,
      parcel,
      const [],
      existing: true,
      variedNames: c.households.enabled,
      avoid: {for (final f in localFinds.where((f) => f != find)) f.cell},
    );
    if (plan == null ||
        !c.session.installCommunity(
          world,
          plan.patch,
          plan.counter,
          roots: [plan.village.root],
        )) {
      return false;
    }
    c.reconcile(c.session.world);
    final village = plan.village;
    village.name = ResidentIdentity.reserveLabel(
      village.name,
      _settlementNames(),
    );
    find.localVillage = village..nextGrowthAt = clock + Rules.day;
    _arriveLocalVillage(c, plan.village.homes);
    remember(
      'village-revealed',
      activeId,
      '${plan.village.name} revealed on the local map. Connect its lanes to your town.',
    );
    return true;
  }

  void takeVillageControl({
    Iterable<Cell> edited = const [],
    bool localBuildingEdit = true,
    RegionalTown? town,
  }) {
    final local = town ?? active;
    if (local.selfGrowing) {
      local.selfGrowing = false;
      remember(
        'village-management',
        local.siteId,
        '${local.name} now follows your construction plans.',
      );
    }
    if (!localBuildingEdit) return;
    for (final find in frontier.where((find) => find.site == local.siteId)) {
      final village = find.localVillage;
      if (village == null || village.managed || !edited.any(village.contains)) {
        continue;
      }
      village.managed = true;
      remember(
        'village-management',
        local.siteId,
        '${village.name} now follows your construction plans.',
      );
    }
  }

  void growVillages() {
    // Villages can grow on the same tick. Reserve names in arrival order,
    // without scanning the entire region again for each new cottage.
    late final names = {
      for (final town in towns.values) ...town.colony.livingNames,
    };
    for (final find in frontier.where((f) => f.localVillage != null)) {
      final village = find.localVillage!, c = towns[find.site]!.colony;
      if (village.managed || clock < village.nextGrowthAt) continue;
      village.nextGrowthAt = clock + Rules.day;
      if (village.homes.length >= 6 ||
          c.incident != null ||
          c.session.stroke != null ||
          village.homes.fold<int>(
                0,
                (total, id) => total + (c.people[id]?.earned ?? 0),
              ) <
              3000) {
        continue;
      }
      for (final cell in village.growthPlots.toList()) {
        final world = c.world, lot = world.at(cell);
        if (world.occupied(cell) ||
            lot.scenery != Scenery.none ||
            !lot.terrain.buildable ||
            world.access(cell) == null) {
          continue;
        }
        final id = 'home-${world.nextCottageId}';
        if (!c.session.installCommunity(
          world,
          {
            cell: Lot(
              grass: lot.grass,
              trace: Trace.pad,
              cottage: const [
                0,
                2,
                5,
                6,
              ][VillagePlan.hash(world.seed, cell, 10103) % 4],
              cottageId: id,
            ),
          },
          world.nextCottageId + 1,
          price: freeBuild ? 0 : Rules.cost('cottage'),
        )) {
          continue;
        }
        c.reconcile(c.session.world, reservedNames: names);
        names.add(c.people[id]!.name);
        village.homes.add(id);
        village.growthPlots.remove(cell);
        _arriveLocalVillage(c, [id]);
        remember(
          'village-growth',
          find.site,
          '${village.name} built a new home on the local map.',
        );
        break;
      }
    }
    for (final town in towns.values.where((t) => t.selfGrowing)) {
      final c = town.colony;
      if (clock < town.nextGrowthAt) continue;
      town.nextGrowthAt = clock + Rules.day;
      if (c.world.cottages.length >= 6 ||
          c.incident != null ||
          c.workEarned < 3000 ||
          c.session.stroke != null) {
        continue;
      }
      for (final x in [6, 7]) {
        if (_villageBuild(c, Tool.cottage, Cell(x, 14))) {
          if (c.world.at(const Cell(3, 16)).buildingId == null) {
            _villageBuild(c, Tool.garden, const Cell(3, 16));
          }
          // generated growth stays outside the player's construction Undo history.
          c.session.replace(c.session.world);
          remember(
            'village-growth',
            town.siteId,
            '${town.name} built a new home with its own funds.',
          );
          break;
        }
      }
    }
  }

  Map<String, Object> frontierJson() => {
    'version': frontier.any((f) => f.expedition != null)
        ? 5
        : frontier.any((f) => f.parcel == -1)
        ? 4
        : frontier.any((f) => f.ruinTheme != null)
        ? 3
        : frontier.any((f) => f.localVillage != null)
        ? 2
        : 1,
    'finds': frontier.map((f) => f.toJson()).toList(),
  };
  void restoreFrontier(dynamic raw) {
    Never bad() => throw const FormatException('Invalid frontier discoveries.');
    if (raw is! Map ||
        ![1, 2, 3, 4, 5].contains(raw['version']) ||
        raw['finds'] is! List ||
        raw['finds'].length > 960) {
      bad();
    }
    final ids = <String>{}, cells = <String>{}, households = <String>{};
    for (final value in raw['finds']) {
      if (value is! Map ||
          value['site'] is! String ||
          !towns.containsKey(value['site']) ||
          value['parcel'] is! int ||
          value['cell'] is! List ||
          value['cell'].length != 2 ||
          value['cell'].any((v) => v is! int)) {
        bad();
      }
      final world = towns[value['site']]!.colony.world,
          index = value['parcel'] as int;
      final native =
          index == -1 &&
          raw['version'] >= 4 &&
          world.generation?.preset.newFrontier == true &&
          value['kind'] == 'village' &&
          value['local'] != null;
      ExpeditionTerrain? expedition;
      Cell? origin;
      if (value.containsKey('expedition') || value.containsKey('origin')) {
        expedition = ExpeditionTerrain.values
            .where((e) => e.name == value['expedition'])
            .firstOrNull;
        final source = value['origin'];
        if (raw['version'] != 5 ||
            expedition == null ||
            source is! List ||
            source.length != 2 ||
            source[0] is! int ||
            source[1] is! int) {
          bad();
        }
        origin = Cell(source[0], source[1]);
        if (!world.contains(origin) || value['reportedAt'] == null) bad();
      }
      if (index >= world.parcels.length ||
          index < -1 ||
          index == -1 && !native && expedition == null) {
        bad();
      }
      final area = _findArea(world, index);
      final cell = Cell(value['cell'][0], value['cell'][1]);
      if (!area.contains(cell.x, cell.y)) bad();
      final kind = FrontierKind.values
          .where((k) => k.name == value['kind'])
          .firstOrNull;
      if (kind == null) bad();
      final find = FrontierFind(
        value['site'],
        index,
        cell,
        kind,
        expedition: expedition,
        expeditionOrigin: origin,
      );
      if (origin != null && !_nearExpedition(cell, origin, 9)) bad();
      if (!ids.add(find.id) || !cells.add('${find.site}/${cell.x}/${cell.y}')) {
        bad();
      }
      if (value.containsKey('ruinTheme')) {
        if (raw['version'] < 3 ||
            kind != FrontierKind.ruins ||
            value['ruinTheme'] is! String) {
          bad();
        }
        final theme = RuinTheme.values
            .where((t) => t.name == value['ruinTheme'])
            .firstOrNull;
        if (theme == null) bad();
        find.ruinTheme = theme;
      }
      final at = value['claimedAt'];
      if (at != null &&
          (at is! num || !at.isFinite || at < 0 || at > clock + .001)) {
        bad();
      }
      find.claimedAt = (at as num?)?.toDouble();
      if (value.containsKey('keptSupplies')) {
        if (value['keptSupplies'] != true ||
            at == null ||
            kind == FrontierKind.village) {
          bad();
        }
        find.keptSupplies = true;
      }
      final report = value['reportedAt'];
      if (report != null &&
          (report is! num ||
              !report.isFinite ||
              report < 0 ||
              report > clock + .001 ||
              at is num && report > at + .001)) {
        bad();
      }
      if (value.containsKey('reportRead') &&
          (value['reportRead'] != true || report == null)) {
        bad();
      }
      find.reportedAt = (report as num?)?.toDouble();
      find.reportRead = value['reportRead'] == true;
      final village = value['village'];
      if (village != null &&
          (kind != FrontierKind.village ||
              at == null ||
              village is! String ||
              !towns.containsKey(village))) {
        bad();
      }
      if (value['local'] != null) {
        if (raw['version'] < 2 ||
            kind != FrontierKind.village ||
            village != null) {
          bad();
        }
        find.localVillage = LocalVillage.decode(
          value['local'],
          world,
          area,
          clock,
        );
        for (final id in find.localVillage!.homes) {
          if (!households.add('${find.site}/$id')) bad();
        }
      }
      if (kind == FrontierKind.village &&
          at != null &&
          village == null &&
          find.localVillage == null) {
        bad();
      }
      if (village != null &&
          !geography
              .neighbours(find.site)
              .any(
                (e) =>
                    e.other(find.site) == village &&
                    e.terrain != 'shaft' &&
                    e.terrain != 'sea',
              )) {
        bad();
      }
      find.villageSite = village;
      frontier.add(find);
    }
  }
}
