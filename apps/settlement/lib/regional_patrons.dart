part of 'region.dart';

enum CharterKind { woods, river, pass }

enum PatronBond { pledged, invited, sponsor, rival }

class RegionalPatron {
  final String name, title, house, body;
  final int palette;
  final CharterKind kind;
  final String? districtName;

  const RegionalPatron(
    this.name,
    this.title,
    this.house,
    this.body,
    this.palette,
    this.kind, {
    this.districtName,
  });
  String get style => '$title $name of $house';
  String get holding =>
      districtName ??
      '${house.split(' ').first} ${switch (kind) {
        CharterKind.woods => 'Wood',
        CharterKind.river => 'Crossing',
        CharterKind.pass => 'Pass',
      }}';
  String get invitation {
    final lines = switch (kind) {
      CharterKind.woods => const [
        'There’s room for your roofs between the trees. Keep a grove for the people who live there, and I’ll remember it.',
        'My father sold every tree he could. If you settle here, leave a few standing where the children can find shade.',
        'Take the clearing. I ask that the woods have a place in the town you build.',
      ],
      CharterKind.river => const [
        'My wagons have stood on that bank long enough. Give them a crossing and I’ll send them through your town.',
        'I have grain on one bank and buyers on the other. A bridge would do more for us than a dozen fine letters.',
        'You can make a home at the river bend. Find a way across and the merchants will follow you there.',
      ],
      CharterKind.pass => const [
        'The pass is yours to settle. Keep a trained watch there, and we’ll see what can be made of the old road.',
        'I can give you the high road. Get someone trained to keep watch, and I’ll know who to trust with that pass.',
        'I’ve ridden over those hills at dusk. Put a watch on the old road and the valley will hear of it.',
      ],
    };
    return '“${lines[ResidentIdentity.hash(style, 827) % lines.length]}”';
  }

  String get thanks => switch (kind) {
    CharterKind.woods => '“I hear there’s still shade by the Park. My escorts can take your wagons through the pass.”',
    CharterKind.river => '“The wagons made the crossing. I can spare escorts to keep them moving on the roads around your town.”',
    CharterKind.pass => '“Your watch held. Let my escorts ride with those who take the high road.”',
  };

  String get rivalPitch => ResidentIdentity.hash(style, 251).isEven
      ? '“We’ve seen your wagons on the road. Let our houses share relay horses.”'
      : '“A tired horse makes a long road. My house has fresh ones at the waystations, if you’ll deal with us.”';

  String get promise => switch (kind) {
    CharterKind.woods => 'Keep three trees near a connected Park.',
    CharterKind.river => 'Open a complete bridge between both banks.',
    CharterKind.pass => 'Train someone to keep watch over the settlement.',
  };
  String get sprite => Appearance.sprite(body, palette);

  static CharterKind kindFor(EnvironmentPreset biome) {
    if (biome.hasRiver ||
        biome == EnvironmentPreset.saltCoast ||
        biome == EnvironmentPreset.tidalIsles) {
      return CharterKind.river;
    }
    return switch (biome) {
      EnvironmentPreset.woodlands ||
      EnvironmentPreset.deepForest ||
      EnvironmentPreset.honeywoodGlades => CharterKind.woods,
      _ => CharterKind.pass,
    };
  }

  factory RegionalPatron.forSite(
    String seed,
    RegionalSite site, {
    bool rival = false,
    bool varied = false,
    bool expanded = false,
  }) {
    final hash = ResidentIdentity.hash(
      '${site.id}:${site.terrainSeed}',
      seedNumber(seed) + (rival ? 2831 : 753),
    );
    final kind = kindFor(site.environment);
    final legacyName =
        const [
          'Avel',
          'Branwen',
          'Cerin',
          'Dara',
          'Eldric',
          'Fenna',
          'Garran',
          'Hester',
          'Iven',
          'Jessa',
          'Kerr',
          'Linnet',
          'Maren',
          'Oren',
          'Sable',
          'Torren',
        ][((int.parse(site.id.substring(5)) + seedNumber(seed)) +
                (rival ? 7 : 0)) %
            16];
    final legacyHouse = const [
      'Alder Hall',
      'Black Ford',
      'Crow Ridge',
      'Dunwick',
      'Elderbank',
      'Fox Vale',
      'Greywater',
      'High Tor',
      'Iron Beck',
      'Juniper Hold',
      'Long Fen',
      'Moss Gate',
      'Northmere',
      'Owl’s Rest',
      'Red Cairn',
      'Stonecross',
    ][(hash ~/ 16) % 16];
    final establishedTitle = rival
        ? 'Envoy'
        : switch (kind) {
            CharterKind.woods => 'Baron',
            CharterKind.river => 'Lord',
            CharterKind.pass => 'Warlord',
          };
    final title = expanded && !rival
        ? (switch (kind) {
            CharterKind.woods => const ['Baron', 'Lady', 'Forest Warden'],
            CharterKind.river => const ['Lord', 'River Baron', 'Tide Reeve'],
            CharterKind.pass => const ['Warlord', 'March Warden', 'High Baron'],
          })[hash % 3]
        : establishedTitle;
    final body = rival
        ? 'wayfarer-body-v1'
        : switch (kind) {
            CharterKind.woods => 'librarian-body-v1',
            CharterKind.river => 'bellkin-body-v1',
            CharterKind.pass => 'ironbound-body-v1',
          };
    final key = '$seed:${site.id}:${rival ? "rival" : "patron"}';
    return RegionalPatron(
      varied ? ResidentIdentity.givenName(key, expanded: expanded) : legacyName,
      title,
      varied
          ? ResidentIdentity.landName(key, const [
              'Hall',
              'Hold',
              'Court',
              'Keep',
              'Manor',
              'Vale',
              'Gate',
              'House',
            ], expanded: expanded)
          : legacyHouse,
      body,
      (hash ~/ 256) % 4,
      kind,
    );
  }
}

extension RegionalPolitics on SettlementRegion {
  ({Map<String, String> sites, Map<String, RegionalPatron> authorities})
  get _regionalNames {
    final key = (geography, variedNames, expandedNames);
    if (_regionalNameSource != key) {
      final areas = <String>{}, names = <String>{};
      _siteNames.clear();
      _authorityNames.clear();
      void record(String id, RegionalPatron raw, {bool ownsDistrict = false}) {
        _authorityNames[id] = RegionalPatron(
          ResidentIdentity.reserveGiven(id, raw.name, names),
          raw.title,
          ResidentIdentity.reserveLabel(raw.house, areas),
          raw.body,
          raw.palette,
          raw.kind,
          districtName: ownsDistrict
              ? ResidentIdentity.reserveLabel(raw.holding, areas)
              : null,
        );
      }

      for (final site in geography.sites) {
        _siteNames[site.id] = ResidentIdentity.reserveLabel(
          _siteName(site),
          areas,
        );
        for (final rival in [false, true]) {
          record(
            rival ? 'rival:${site.id}' : 'patron:${site.id}',
            RegionalPatron.forSite(
              geography.seedText,
              site,
              rival: rival,
              varied: variedNames,
              expanded: expandedNames,
            ),
            ownsDistrict: !rival,
          );
        }
        for (final mandate in CivicMandate.values) {
          record(
            'mandate:${site.id}:${mandate.name}',
            _civicAuthority(site.id, mandate),
          );
        }
      }
      _regionalNameSource = key;
    }
    return (sites: _siteNames, authorities: _authorityNames);
  }

  RegionalPatron patronAt(String id) =>
      _regionalNames.authorities['patron:$id']!;
  String siteName(RegionalSite site) =>
      _regionalNames.sites[site.id] ?? _siteName(site);

  String _siteName(RegionalSite site) {
    if (site.id == RegionalCommerce.offshoreSite) return 'Offshore harbour';
    if (!variedNames) return site.environment.label;
    final endings = switch (site.environment) {
      EnvironmentPreset.emberlands => const [
        'Caldera',
        'Shelf',
        'Ashfield',
        'Crag',
      ],
      EnvironmentPreset.caverns => const ['Delve', 'Vault', 'Caverns', 'Deep'],
      EnvironmentPreset.saltCoast ||
      EnvironmentPreset.tidalIsles ||
      EnvironmentPreset.graniteFjord => const [
        'Haven',
        'Sound',
        'Inlet',
        'Reach',
      ],
      EnvironmentPreset.paintedBadlands || EnvironmentPreset.sunlands => const [
        'Mesa',
        'Spring',
        'Bluffs',
        'Terrace',
      ],
      _ => switch (RegionalPatron.kindFor(site.environment)) {
        CharterKind.river => const ['Ford', 'Water', 'Banks', 'Bend'],
        CharterKind.woods => const ['Wood', 'Glade', 'Grove', 'Coppice'],
        CharterKind.pass => const ['Rise', 'Vale', 'Heights', 'Ridge'],
      },
    };
    return ResidentIdentity.landName(
      '${geography.seedText}:${site.id}',
      endings,
      expanded: expandedNames,
    );
  }

  RegionalPatron rivalAt(String id) {
    final neighbour = geography
        .neighbours(id)
        .map((e) => e.other(id))
        .where((other) => other != capital.siteId)
        .firstOrNull;
    return _regionalNames.authorities['rival:${neighbour ?? id}']!;
  }

  Landscape charterLandscape(RegionalSite site) =>
      _preparedTerrain?.foundingLand(site) ??
      WorldGeneration.create(
        site.terrainSeed,
        site.environment,
        ecological: ecologicalTerrain,
      );

  String? get pendingPatron => patronBonds.entries
      .where((e) => e.value == PatronBond.invited)
      .firstOrNull
      ?.key;

  RegionalTown? charterTown(String id) => towns[charterDistricts[id]?.$1 ?? id];
  String charterTitle(String id) => charterDistricts.containsKey(id)
      ? patronAt(id).holding
      : charterTown(id)!.name;

  String districtCommission(String id) => switch (patronAt(id).kind) {
    CharterKind.woods =>
      '${toolAvailable(Tool.lumberCamp) ? '' : 'Study ${Technology.woodland.label} to build a Lumber Camp. '}'
          'Put a Lumber Camp to work and connect two homes in this district. Forestry earnings will rise by 10%.',
    CharterKind.river => 'Open a staffed Market and a working Farm in the district. Farm and Market earnings will rise by 10%.',
    CharterKind.pass => 'Give the pass a connected Refuge and a Watchpost with a trained guard. Watchpost earnings will rise by 10%, and caravans will wait a minute longer for blocked roads.',
  };

  bool _districtCommissionReady(String id) {
    final town = charterTown(id)!,
        c = town.colony,
        parcel = districtParcel(id)!;
    bool inside(Cell cell) => parcel.contains(cell.x, cell.y);
    bool working(Place kind) => c
        .places(kind)
        .any(
          (p) =>
              inside(p.value) &&
              c.placeAccess(p.key) != null &&
              (c.session.conditions[p.key]?.productive ?? 0) > 0,
        );
    return switch (patronAt(id).kind) {
      CharterKind.woods =>
        working(Place.lumberCamp) &&
            c.world.cottages.values
                    .where(
                      (cell) => inside(cell) && c.world.access(cell) != null,
                    )
                    .length >=
                2,
      CharterKind.river => working(Place.market) && working(Place.garden),
      CharterKind.pass =>
        c
            .places(Place.refuge)
            .any((p) => inside(p.value) && c.placeAccess(p.key) != null),
    };
  }

  double charterOutput(String town, Place place) {
    final kind = switch (place) {
      Place.lumberCamp => CharterKind.woods,
      Place.market || Place.garden => CharterKind.river,
      Place.watchpost => CharterKind.pass,
      _ => null,
    };
    if (kind == null) return 0;
    for (final id in charterCommissions) {
      if (charterDistricts[id]?.$1 == town &&
          RegionalPatron.kindFor(districtParcel(id)!.biome) == kind) {
        return .1;
      }
    }
    return 0;
  }

  bool hasCharterRefuge(String town) => charterCommissions.any(
    (id) =>
        charterDistricts[id]?.$1 == town &&
        patronAt(id).kind == CharterKind.pass,
  );

  bool charterKept(String id) {
    final town = charterTown(id);
    if (town == null) return false;
    final colony = town.colony, world = colony.world;
    final parcel = districtParcel(id);
    bool inside(Cell cell) => parcel == null || parcel.contains(cell.x, cell.y);
    return switch (patronAt(id).kind) {
      CharterKind.woods => colony.places(Place.green).any((p) {
        if (!inside(p.value) || colony.placeAccess(p.key) == null) return false;
        var trees = 0;
        for (var y = p.value.y - 3; y <= p.value.y + 3; y++) {
          for (var x = p.value.x - 3; x <= p.value.x + 3; x++) {
            final cell = Cell(x, y);
            if (world.contains(cell) && world.at(cell).scenery == Scenery.oak) {
              if (++trees >= 3) return true;
            }
          }
        }
        return false;
      }),
      CharterKind.river => world.completeBridgeCells.any(
        (cell) =>
            inside(cell) &&
            (parcel == null || world.activePaths.contains(cell)),
      ),
      CharterKind.pass =>
        parcel == null
            ? town.protected
            : colony.people.values.any((person) {
                final work = world.places[person.workId];
                return work != null && inside(work) && colony.ready(person);
              }),
    };
  }

  RegionalSite? rivalSurvey(String id) => geography
      .neighbours(id)
      .map((edge) => geography.site(edge.other(id)))
      .where(
        (site) =>
            !discovered.contains(site.id) &&
            site.environment != EnvironmentPreset.caverns,
      )
      .firstOrNull;

  bool hasPatronEscort(RegionalConnection edge) =>
      patronBonds[edge.a] == PatronBond.sponsor ||
      patronBonds[edge.b] == PatronBond.sponsor ||
      charterDistricts.entries.any(
        (district) =>
            patronBonds[district.key] == PatronBond.sponsor &&
            edge.contains(district.value.$1),
      );

  bool choosePatron(String id, PatronBond terms) {
    if (patronBonds[id] != PatronBond.invited ||
        (terms != PatronBond.sponsor && terms != PatronBond.rival)) {
      return false;
    }
    patronBonds[id] = terms;
    final patron = terms == PatronBond.sponsor ? patronAt(id) : rivalAt(id);
    remember(
      'patron',
      id,
      terms == PatronBond.sponsor
          ? '${patron.style} sent escorts to help caravans on the roads around ${charterTitle(id)}.'
          : '${patron.style} arranged fresh horses along the region’s trade roads.',
    );
    if (charterDistricts.containsKey(id)) {
      remember(
        'patron',
        charterTown(id)!.siteId,
        '${patronAt(id).style} sent a commission for ${charterTitle(id)}. ${districtCommission(id)}',
      );
    }
    if ((terms == PatronBond.rival ? rivalSurvey(id) : null) case final site?) {
      discovered.add(site.id);
      remember(
        'patron',
        id,
        '${patron.style} marked a new trail to ${site.environment.label} on our map.',
      );
    }
    return true;
  }

  double patronTravel(RegionalConnection edge) {
    if (edge.terrain == 'sea' || edge.terrain == 'shaft') return 1;
    if (hasPatronEscort(edge)) {
      return .8;
    }
    return patronBonds.containsValue(PatronBond.rival) ? .9 : 1;
  }

  Iterable<(String, String)> get tradeCandidates sync* {
    for (final edge in geography.connections) {
      yield (edge.a, edge.b);
    }
    for (final site in patronBonds.keys) {
      yield (capital.siteId, site);
    }
    if (towns.length >= 3) {
      final hubs = towns.keys.where(_hasNetworkTrade).toSet();
      if (hubs.isEmpty) return;
      final nodes = towns.keys.toList();
      for (var i = 0; i < nodes.length - 1; i++) {
        for (final other in nodes.skip(i + 1)) {
          if (hubs.contains(nodes[i]) || hubs.contains(other)) {
            yield (nodes[i], other);
          }
        }
      }
    }
  }

  void _patronTick() {
    if (politicsVersion == 0) return;
    for (final (a, b) in tradeCandidates) {
      final first = towns[a], second = towns[b];
      if (first == null || second == null) continue;
      final routeId = a.compareTo(b) < 0 ? 'trade-$a-$b' : 'trade-$b-$a';
      if (tradeRoutes.containsKey(routeId)) continue;
      final maritime = seaLane(a, b) != null;
      if (_tradeVenue(first, maritime) == null ||
          _tradeVenue(second, maritime) == null) {
        continue;
      }
      if (!freeBuild &&
          !maritime &&
          (first.stage == DevelopmentStage.hamlet ||
              second.stage == DevelopmentStage.hamlet)) {
        continue;
      }
      if (tradeRoutes.length < 128) connectTrade(a, b, sponsored: true);
    }
    for (final entry in patronBonds.entries) {
      final site = entry.key;
      if (entry.value != PatronBond.pledged ||
          !charterDistricts.containsKey(site) &&
              !tradeRoutes.values.any(
                (route) =>
                    route.deliveries > 0 &&
                    (route.a == site || route.b == site),
              ) ||
          !charterKept(site)) {
        continue;
      }
      patronBonds[site] = PatronBond.invited;
      final patron = patronAt(site);
      remember(
        'patron',
        site,
        '${patron.style} heard that ${charterTitle(site)} kept its promise. Two letters arrived with the next caravan.',
      );
    }
    for (final site in charterDistricts.keys) {
      if (charterCommissions.contains(site) ||
          ![PatronBond.sponsor, PatronBond.rival].contains(patronBonds[site]) ||
          !charterKept(site) ||
          !_districtCommissionReady(site)) {
        continue;
      }
      charterCommissions.add(site);
      remember(
        'patron',
        charterTown(site)!.siteId,
        'The commission for ${charterTitle(site)} is complete. ${switch (patronAt(site).kind) {
          CharterKind.woods => 'The foresters have steady orders from the manor.',
          CharterKind.river => 'The market and farms are supplying the lord’s wagons.',
          CharterKind.pass => 'The watch has steady wages, and caravans can take refuge while the high road clears.',
        }}',
      );
    }
    if (!geography.sites.any((s) => s.id == RegionalCommerce.offshoreSite)) {
      for (final town in towns.values) {
        if (chartHarbourIssue(town.siteId) == null) {
          chartHarbour(town.siteId);
          break;
        }
      }
    }
    if (contentVersion == 0 && _regionalDeliveries > 0) enableFrontiers();
  }
}
