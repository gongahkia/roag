part of 'region.dart';

extension SeasonalDiscoveries on SettlementRegion {
  bool toolAvailable(Tool tool) {
    // Creative builds everything from the start; no tech tree is required.
    if (freeBuild) return true;
    // Layer 2b: materials are needed from the first build.
    if (capital.colony.lifeRules >= 4 &&
        const [Tool.lumberCamp, Tool.storehouse, Tool.quarry].contains(tool)) {
      return true;
    }
    if (researchOnlyConstruction) {
      final node = constructionResearch(tool);
      return node != null && hasTechnology(node);
    }
    if (freeBuild) return true;
    if (usesKnowledge) {
      if (ConstructionProgression.foundation.contains(tool)) return true;
      if (!usesPaidTechnology &&
          ConstructionProgression.villageTrades.contains(tool) &&
          capital.stage.index >= DevelopmentStage.village.index) {
        return true;
      }
      if (capital.colony.world.generation?.preset ==
              EnvironmentPreset.caverns &&
          ConstructionProgression.cavernFoundation.contains(tool)) {
        return true;
      }
    }
    if (tool == Tool.lumberCamp &&
        charterDistricts.keys.any(
          (id) =>
              (patronBonds[id] == PatronBond.sponsor ||
                  patronBonds[id] == PatronBond.rival) &&
              RegionalPatron.kindFor(districtParcel(id)!.biome) ==
                  CharterKind.woods,
        )) {
      return true;
    }
    final technology = Technology.byTool[tool];
    if (technology != null && hasTechnology(technology)) return true;
    if ([Tool.mineTrack, Tool.mineDepot].contains(tool)) {
      return toolAvailable(Tool.mineralWorks);
    }
    final direct = ConstructionProgression.direct[tool];
    if (direct != null) return discoveries.contains(direct);
    if (technology != null && usesPaidTechnology) return false;
    if (constructionVersion == 0 || progression != ProgressionMode.discovery) {
      return true;
    }
    return !usesKnowledge && ConstructionProgression.starter.contains(tool) ||
        (ConstructionProgression.sources[tool]?.any(discoveries.contains) ??
            false);
  }

  List<Tool> constructionUnlocks(Discovery discovery) =>
      researchOnlyConstruction
      ? const []
      : constructionVersion == 0
      ? [if (discovery.tool != null) discovery.tool!]
      : ConstructionProgression.unlocks(discovery)
            .where(
              (tool) =>
                  !toolAvailable(tool) &&
                  (!usesPaidTechnology ||
                      !Technology.byTool.containsKey(tool) ||
                      ConstructionProgression.direct.containsKey(tool) ||
                      tool == Tool.mineTrack ||
                      tool == Tool.mineDepot),
            )
            .toList();

  bool eligibleDiscovery(Discovery d, {bool existingOffer = false}) {
    if (discoveries.contains(d)) return false;
    final research = d.tool == null ? null : constructionResearch(d.tool!);
    if (researchOnlyConstruction &&
        !existingOffer &&
        research != null &&
        hasTechnology(research)) {
      return false;
    }
    if (!existingOffer &&
        usesKnowledge &&
        capital.stage.index < DevelopmentStage.town.index &&
        ConstructionProgression.townStudies.contains(d)) {
      return false;
    }
    if (d.environment?.newFrontier == true && contentVersion == 0) return false;
    if (!existingOffer && !freeBuild && d.environment != null) {
      final id = NewFrontierContent.environmentSite(d.environment!);
      if (discovered.contains(id)) return false;
    }
    if ([
      Discovery.mineralWorks,
      Discovery.mushroomFarm,
      Discovery.lanternRoad,
    ].contains(d)) {
      return discovered.any(
        (id) =>
            geography.site(id).environment == EnvironmentPreset.caverns ||
            d == Discovery.mineralWorks &&
                geography.site(id).environment == EnvironmentPreset.emberlands,
      );
    }
    return true;
  }

  void enableDiscoveries() {
    if (progression == ProgressionMode.discovery) return;
    progression = ProgressionMode.discovery;
    earlyDiscovery = false;
    nextDiscoveryAt = clock + 3 * Rules.day;
    // Historical development does not queue retrospective milestone rewards.
    if (towns.length >= 2) discoveryMilestones.add('second-town');
    if (projects.contains('network')) discoveryMilestones.add('trade-network');
    remember(
      'progression',
      activeId,
      'Seasonal Discoveries enabled; the first offer arrives in three days. Existing construction remains available.',
    );
  }

  void _discoveryTick() {
    if (progression != ProgressionMode.discovery ||
        pendingDiscovery != null ||
        freeBuild) {
      return;
    }
    String? milestone;
    if (!discoveryMilestones.contains('first')) {
      if (usesKnowledge
          ? capital.stage.index >= DevelopmentStage.village.index
          : clock + 1e-9 >= nextDiscoveryAt ||
                earlyDiscovery &&
                    capital.stage.index >= DevelopmentStage.village.index) {
        milestone = 'first';
      }
    } else if (usesKnowledge &&
        !discoveryMilestones.contains('town-council') &&
        capital.stage.index >= DevelopmentStage.town.index) {
      milestone = 'town-council';
    } else if (usesKnowledge &&
        !discoveryMilestones.contains('first-charter') &&
        charterDistricts.isNotEmpty) {
      milestone = 'first-charter';
    } else if (!discoveryMilestones.contains('second-town') &&
        towns.length >= 2) {
      milestone = 'second-town';
    } else if (!discoveryMilestones.contains('trade-network') &&
        projects.contains('network')) {
      milestone = 'trade-network';
    } else if (clock + 1e-9 >= nextDiscoveryAt) {
      milestone =
          'season-${discoveryMilestones.where((m) => m.startsWith('season-')).length + 1}';
    }
    if (milestone == null || discoveryMilestones.length >= 32) return;
    final eligible = Discovery.values.where(eligibleDiscovery).toList();
    if (eligible.isEmpty) {
      nextDiscoveryAt =
          clock + 2 * capital.colony.climate.calendar.daysPerSeason * Rules.day;
      return;
    }
    final choices = <Discovery>[];
    while (choices.length < 3 && eligible.isNotEmpty) {
      discoveryRng = discoveryRng * 48271 % 2147483647;
      choices.add(eligible.removeAt(discoveryRng % eligible.length));
    }
    pendingDiscovery = DiscoveryOffer(milestone, clock, choices);
    discoveryMilestones.add(milestone);
    earlyDiscovery = false;
    remember('discovery-offer', activeId, 'A new discovery has arrived.');
  }

  bool chooseDiscovery(String milestone, String id) {
    final offer = pendingDiscovery;
    if (offer == null || offer.milestone != milestone) return false;
    final choice = offer.choices.where((d) => d.id == id).firstOrNull;
    if (choice == null || !eligibleDiscovery(choice, existingOffer: true)) {
      return false;
    }
    discoveries.add(choice);
    if (choice.environment != null) _revealEnvironment(choice.environment!);
    pendingDiscovery = null;
    nextDiscoveryAt =
        clock + 2 * capital.colony.climate.calendar.daysPerSeason * Rules.day;
    remember(
      'discovery-chosen',
      activeId,
      '${choice.label}: ${discoveryDescription(choice)}',
    );
    return true;
  }

  void _revealEnvironment(EnvironmentPreset environment) {
    final index = environment.newFrontier
        ? 14 + environment.index - EnvironmentPreset.sunlands.index
        : environment.index - EnvironmentPreset.tundra.index + 10;
    final id = 'site-$index';
    // keep shaft anchors on standard surface terrain without reshaping legacy towns.
    final parent =
        geography.site('site-00').environment == EnvironmentPreset.caverns ||
            environment == EnvironmentPreset.caverns &&
                capital.colony.world.baseHeight != 30
        ? 1
        : 0;
    if (parent == 1) discovered.add('site-01');
    if (!geography.sites.any((s) => s.id == id)) {
      final seed = seedNumber(geography.seedText);
      final site = RegionalSite(
        id,
        environment.newFrontier
            ? 170 + (index - 14) * 280
            : 75 + (index - 10) * 220,
        environment.newFrontier ? 940 : 75,
        environment,
        '${1 + (seed + (index + 1) * 104729 + 906883) % 2147483646}',
      );
      geography = RegionalGeography(
        geography.seedText,
        List.unmodifiable([...geography.sites, site]),
        List.unmodifiable([
          ...geography.connections,
          RegionalConnection(
            'link-$parent-$index',
            'site-0$parent',
            id,
            environment == EnvironmentPreset.caverns ? 35 : 60,
            environment == EnvironmentPreset.caverns
                ? 'shaft'
                : environment == EnvironmentPreset.tundra
                ? 'pass'
                : environment == EnvironmentPreset.emberlands
                ? 'pass'
                : environment == EnvironmentPreset.tidalIsles
                ? 'crossing'
                : environment == EnvironmentPreset.sunlands
                ? 'road'
                : 'forest',
          ),
        ]),
        version: geography.version,
      );
    }
    discovered.add(id);
  }

  Map<String, Object?> discoveriesJson() => {
    'version': 1,
    'mode': progression.name,
    'selected': discoveries.map((d) => d.id).toList(),
    'milestones': discoveryMilestones.toList(),
    'pending': pendingDiscovery?.toJson(),
    'rng': discoveryRng,
    'nextAt': nextDiscoveryAt,
    'early': earlyDiscovery,
  };

  void restoreDiscoveries(dynamic raw) {
    Never bad() =>
        throw const FormatException('Invalid Seasonal Discoveries checkpoint.');
    if (raw is! Map ||
        raw['version'] != 1 ||
        raw['selected'] is! List ||
        raw['selected'].length > Discovery.values.length ||
        raw['milestones'] is! List ||
        raw['milestones'].length > 32 ||
        raw['rng'] is! int ||
        raw['rng'] < 1 ||
        raw['rng'] >= 2147483647 ||
        raw['nextAt'] is! num ||
        !raw['nextAt'].isFinite ||
        raw['nextAt'] < 0 ||
        raw['nextAt'] > clock + 3600.001 ||
        raw['early'] is! bool) {
      bad();
    }
    progression = ProgressionMode.values.firstWhere(
      (m) => m.name == raw['mode'],
      orElse: () => throw const FormatException('Invalid progression mode.'),
    );
    for (final id in raw['selected']) {
      if (!discoveries.add(Discovery.decode(id))) bad();
    }
    for (final m in raw['milestones']) {
      if (m is! String ||
          !RegExp(
            r'^(first|town-council|first-charter|second-town|trade-network|season-[1-9][0-9]?|fixture-[1-9][0-9]?)$',
          ).hasMatch(m) ||
          !discoveryMilestones.add(m)) {
        bad();
      }
    }
    final pending = raw['pending'];
    if (pending != null) {
      if (pending is! Map ||
          !discoveryMilestones.contains(pending['milestone']) ||
          pending['at'] is! num ||
          !pending['at'].isFinite ||
          pending['at'] < 0 ||
          pending['at'] > clock + .001 ||
          pending['choices'] is! List) {
        bad();
      }
      final choices = (pending['choices'] as List)
          .map(Discovery.decode)
          .toList();
      if (choices.isEmpty ||
          choices.length > 3 ||
          choices.toSet().length != choices.length ||
          choices.any((d) => !eligibleDiscovery(d, existingOffer: true))) {
        bad();
      }
      pendingDiscovery = DiscoveryOffer(
        pending['milestone'],
        pending['at'].toDouble(),
        choices,
      );
    }
    discoveryRng = raw['rng'];
    nextDiscoveryAt = raw['nextAt'].toDouble();
    earlyDiscovery = raw['early'];
    // Concrete expansion geography is authoritative; never regenerate a save.
    for (final d in discoveries.where((d) => d.environment != null)) {
      final id = NewFrontierContent.environmentSite(d.environment!);
      if (!discovered.contains(id) ||
          geography.site(id).environment != d.environment) {
        bad();
      }
    }
  }
}

extension NewFrontierContent on SettlementRegion {
  static String environmentSite(EnvironmentPreset env) =>
      'site-${env.newFrontier ? 14 + env.index - EnvironmentPreset.sunlands.index : env.index - EnvironmentPreset.tundra.index + 10}';
  void enableFrontiers() {
    if (contentVersion == 1) return;
    final known = Set<String>.of(discovered);
    contentVersion = 1;
    for (final p in EnvironmentPreset.values.where((p) => p.newFrontier)) {
      _revealEnvironment(p);
    }
    if (!freeBuild) {
      discovered.removeWhere(
        (id) =>
            !known.contains(id) && geography.site(id).environment.newFrontier,
      );
    }
    remember(
      'new-frontiers',
      activeId,
      'New frontier expeditions enabled. Existing towns and offers are retained; future seasonal choices can reveal three inhabited environments.',
    );
  }

  void _seedNativeCommunity(RegionalTown town) {
    final w = town.colony.world, p = w.generation?.preset;
    if (p == null || !p.newFrontier) return;
    final village = FrontierGeneration.create(
      w.generation!.seedText,
      p,
      variedNames: variedNames,
    ).$2..nextGrowthAt = clock + Rules.day;
    if (!w.villageRoots.contains(village.root) ||
        village.homes.any((id) => !w.cottages.containsKey(id))) {
      throw StateError('Native community does not match generated terrain.');
    }
    frontier.add(
      FrontierFind(town.siteId, -1, village.root, FrontierKind.village)
        ..localVillage = village,
    );
    for (final r in town.colony.people.values) {
      r.bornAt = clock;
    }
    _arriveLocalVillage(town.colony, village.homes);
  }
}
