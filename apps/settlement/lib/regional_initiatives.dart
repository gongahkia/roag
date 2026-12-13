part of 'region.dart';

enum FairMerchant {
  grocer('Provisions merchant', TradeGood.provisions, 450),
  potter('Craft guild', TradeGood.wares, 750),
  mason('Builder’s company', TradeGood.materials, 550);

  const FairMerchant(this.label, this.good, this.sale);
  final String label;
  final TradeGood good;
  final int sale;
}

class TownInitiatives {
  String cistern = '', guildSeat = '', pilotWharf = '', reliefCistern = '';
  bool storeWater = false;
  int waterUntil = 0, fairSeason = -1, fairStock = 0, fairSales = 0;
  int fairImports = 0;
  FairMerchant? merchant;
  int leaf = 0, salt = 0, pilotWatch = 0;
  double herbs = 0, seamanship = 0, guildWork = 0;
  int guildDay = 0;
  bool successor = false, masterLost = false;

  List<Object?> toJson() => [
    cistern,
    storeWater,
    waterUntil,
    fairSeason,
    fairStock,
    fairSales,
    merchant?.name,
    leaf,
    salt,
    pilotWatch,
    herbs,
    seamanship,
    guildSeat,
    guildWork,
    guildDay,
    successor,
    pilotWharf,
    fairImports,
    reliefCistern,
    masterLost,
  ];

  factory TownInitiatives.restore(Object? raw) {
    Never bad() => throw const FormatException('Invalid town initiatives.');
    if (raw is! List || raw.length != 20) bad();
    int count(int i, int max, {int min = 0}) {
      final v = raw[i];
      if (v is! int || v < min || v > max) bad();
      return v;
    }

    double work(int i, int max) {
      final v = raw[i];
      if (v is! num || !v.isFinite || v < 0 || v > max) bad();
      return v.toDouble();
    }

    String place(int i) {
      final v = raw[i];
      if (v is! String ||
          (v.isNotEmpty && !RegExp(r'^[a-zA-Z]+-[0-9]{1,12}$').hasMatch(v))) {
        bad();
      }
      return v;
    }

    if (raw[1] is! bool || raw[15] is! bool || raw[19] is! bool) bad();
    final merchant = FairMerchant.values
        .where((m) => m.name == raw[6])
        .firstOrNull;
    if (raw[6] != null && merchant == null) bad();
    final s = TownInitiatives()
      ..cistern = place(0)
      ..storeWater = raw[1] as bool
      ..waterUntil = count(2, 10000000)
      ..fairSeason = count(3, 10000000, min: -1)
      ..fairStock = count(4, 6)
      ..fairSales = count(5, 6)
      ..merchant = merchant
      ..leaf = count(7, 6)
      ..salt = count(8, 6)
      ..pilotWatch = count(9, 10000000)
      ..herbs = work(10, 12)
      ..seamanship = work(11, 36)
      ..guildSeat = place(12)
      ..guildWork = work(13, 60)
      ..guildDay = count(14, 10000000)
      ..successor = raw[15] as bool
      ..pilotWharf = place(16)
      ..fairImports = count(17, 3)
      ..reliefCistern = place(18)
      ..masterLost = raw[19] as bool;
    if (s.fairStock + s.fairSales > 3 ||
        s.fairImports > s.fairStock ||
        (s.merchant == null) != (s.fairSeason == -1) ||
        (s.merchant == null && (s.fairStock != 0 || s.fairSales != 0))) {
      bad();
    }
    return s;
  }
  TownInitiatives();
}

extension RegionalInitiatives on SettlementRegion {
  TownInitiatives? initiatives(String town) => _initiatives[town];
  TownInitiatives _initiative(RegionalTown town) =>
      _initiatives.putIfAbsent(town.siteId, TownInitiatives.new);

  bool _initiativeTech(Technology tech) => freeBuild || hasTechnology(tech);

  Iterable<MapEntry<String, Cell>> sluices(RegionalTown town) => town.colony
      .places(Place.cistern)
      .where((p) => town.water.ready(town, p.key));

  Iterable<RegionalTown> downstream(RegionalTown town) => geography
      .neighbours(town.siteId)
      .where((e) => e.terrain == 'crossing')
      .map((e) => towns[e.other(town.siteId)])
      .whereType<RegionalTown>()
      .where(
        (other) =>
            geography.site(other.siteId).y > geography.site(town.siteId).y,
      );

  bool setSluice(RegionalTown town, String id, {RegionalTown? releaseTo}) {
    if (!_initiativeTech(Technology.floodSurvey) ||
        !town.water.ready(town, id)) {
      return false;
    }
    final prior = initiatives(town.siteId);
    if (releaseTo == null && prior?.cistern == id && prior!.storeWater) {
      return false;
    }
    final target = releaseTo ?? town;
    if (releaseTo != null) {
      final batch = town.industry.batches[id];
      if ((releaseTo != town && !downstream(town).contains(releaseTo)) ||
          (batch?.portions ?? 0) < 1 ||
          (initiatives(target.siteId)?.waterUntil ?? 0) > target.colony.day) {
        return false;
      }
      batch!.portions--;
      batch.served++;
    }
    final s = _initiative(town);
    s.cistern = id;
    s.storeWater = releaseTo == null;
    if (releaseTo != null) {
      _initiative(target)
        ..waterUntil = target.colony.day + 2
        ..reliefCistern = releaseTo == town ? id : '';
    }
    remember(
      'watershed',
      town.siteId,
      releaseTo == null
          ? '${patronAt(town.siteId).style} heard that ${town.name} is storing water against a dry spell.'
          : '${patronAt(target.siteId).style} welcomed the headwater release. ${releaseTo == town ? 'The nearby low ground' : target.name} has two days of flood relief.',
    );
    if (releaseTo != null && releaseTo != town) {
      remember(
        'watershed',
        target.siteId,
        '${town.name} drew down its cistern before the rains. Farms along our banks have room for high water.',
      );
    }
    return true;
  }

  double _initiativeFlood(RegionalTown town, Cell cell) {
    final s = initiatives(town.siteId);
    if (s == null || s.waterUntil <= town.colony.day) return 1;
    if (s.reliefCistern.isEmpty) return .7;
    final source = town.colony.world.places[s.reliefCistern];
    return source != null &&
            cell.y >= source.y &&
            (source.x - cell.x).abs() + (source.y - cell.y).abs() <= 8
        ? .7
        : 1;
  }

  bool _storedWaterNear(RegionalTown town, Cell cell) {
    final s = initiatives(town.siteId);
    if (s == null ||
        !s.storeWater ||
        !town.water.ready(town, s.cistern) ||
        (town.industry.portions(s.cistern) <= 0 &&
            (town.water.credits[s.cistern] ?? 0) <= 0)) {
      return false;
    }
    final cistern = town.colony.world.places[s.cistern]!;
    return (cistern.x - cell.x).abs() + (cistern.y - cell.y).abs() <= 5;
  }

  int fairSeason(RegionalTown town) =>
      town.colony.climate.calendar.relativeDay(town.colony.clock) ~/
      town.colony.climate.calendar.daysPerSeason;
  bool fairOpen(RegionalTown town) {
    final s = initiatives(town.siteId);
    return s != null && s.fairSeason == fairSeason(town) && s.fairStock > 0;
  }

  bool canBookFair(RegionalTown town) {
    final fair = initiatives(town.siteId);
    return _initiativeTech(Technology.festivalCharter) &&
        market(town) != null &&
        (fair == null ||
            fair.fairSeason < fairSeason(town) && fair.fairStock == 0);
  }

  int fairAvailable(RegionalTown town, FairMerchant merchant) =>
      town.stock[merchant.good]! + town.supplied[merchant.good]!;

  bool bookFair(RegionalTown town, FairMerchant merchant) {
    if (!canBookFair(town) || fairAvailable(town, merchant) < 3) return false;
    final s = _initiative(town);
    final good = merchant.good;
    final local = math.min(3, town.stock[good]!);
    final imports = 3 - local;
    town.stock[good] = town.stock[good]! - local;
    town.supplied[good] = town.supplied[good]! - imports;
    s
      ..merchant = merchant
      ..fairSeason = fairSeason(town)
      ..fairStock = 3
      ..fairImports = imports
      ..fairSales = 0;
    remember(
      'trade-fair',
      town.siteId,
      '${merchant.label} set up a seasonal fair with three crates of ${merchant.good.label}. Sales require a staffed Market and visiting customers.',
    );
    return true;
  }

  // A cache could take the room reserved for fair imports in older saves.
  // Only move the documented unsold surplus back into the closed fair.
  bool _recoverFairReturn(RegionalTown town, TradeGood good) {
    final s = initiatives(town.siteId);
    final excess = town.supplied[good]! - RegionalTown.supplyLimit;
    if (s == null ||
        s.merchant?.good != good ||
        s.fairStock != 0 ||
        s.fairSeason >= fairSeason(town) ||
        s.fairSales + excess > 3) {
      return false;
    }
    final calendar = town.colony.climate.calendar;
    int seasonAt(double time) =>
        calendar.relativeDay(time) ~/ calendar.daysPerSeason;
    if (!history.any(
          (entry) =>
              entry['site'] == town.siteId &&
              entry['kind'] == 'trade-fair' &&
              seasonAt((entry['at'] as num).toDouble()) == s.fairSeason + 1,
        ) ||
        !frontier.any(
          (f) =>
              f.site == town.siteId &&
              f.supplyReward == good &&
              (f.keptSupplies || f.kind == FrontierKind.ruins) &&
              f.claimed &&
              seasonAt(f.claimedAt!) == s.fairSeason,
        )) {
      return false;
    }
    town.supplied[good] = RegionalTown.supplyLimit;
    s.fairStock = s.fairImports = excess;
    return true;
  }

  void _closeExpiredFairs() {
    for (final row in _initiatives.entries) {
      final town = towns[row.key]!, s = row.value;
      if (s.fairStock == 0 || s.fairSeason >= fairSeason(town)) continue;
      final good = s.merchant!.good;
      town.stock[good] = town.stock[good]! + s.fairStock - s.fairImports;
      // An old fair can have more crates than free space. Keep the remainder
      // off sale and return it as the Market or town projects draw supplies.
      final returned = math.min(
        s.fairImports,
        RegionalTown.supplyLimit - town.supplied[good]!,
      );
      town.supplied[good] = town.supplied[good]! + returned;
      s.fairImports -= returned;
      s.fairStock = s.fairImports;
      if (s.fairStock > 0) continue;
      remember(
        'trade-fair',
        town.siteId,
        'The travelling fair packed up. Unsold crates went back to the town stores.',
      );
    }
  }

  int _fairSale(RegionalTown town) {
    if (!fairOpen(town)) return 0;
    final s = initiatives(town.siteId)!;
    if (s.fairImports == s.fairStock) s.fairImports--;
    s.fairStock--;
    if (++s.fairSales == 1 || s.fairStock == 0) {
      remember(
        'trade-fair',
        town.siteId,
        s.fairStock == 0
            ? '${s.merchant!.label} sold the last crate from the fair.'
            : '${s.merchant!.label} sold the first crate at the fair.',
      );
    }
    return s.merchant!.sale;
  }

  Iterable<MapEntry<String, Cell>> guildShops(RegionalTown town) =>
      town.colony.world.places.entries.where(
        (p) =>
            town.colony.kind(p.key)?.craftsWares == true &&
            town.colony.placeAccess(p.key) != null,
      );

  bool chooseGuildSeat(RegionalTown town, String id) {
    if (!_initiativeTech(Technology.apprenticeships) ||
        !guildShops(town).any((p) => p.key == id)) {
      return false;
    }
    final s = _initiative(town);
    if (s.guildSeat == id ||
        s.successor && town.colony.world.places.containsKey(s.guildSeat)) {
      return false;
    }
    if (s.guildSeat.isNotEmpty &&
        town.colony.world.places.containsKey(s.guildSeat) &&
        !guildSuccessionDue(town)) {
      return false;
    }
    final succession = guildSuccessionDue(town);
    s
      ..guildSeat = id
      ..guildDay = town.colony.day
      ..guildWork = 0
      ..masterLost = false
      ..successor = succession;
    remember(
      'guild-seat',
      town.siteId,
      succession
          ? 'The guild heard rival petitions and granted the old licence to the ${town.colony.kind(id)!.label}.'
          : 'The guild opened apprenticeships at the ${town.colony.kind(id)!.label}. The master intends to stand down once the trainees have worked a full term.',
    );
    return true;
  }

  bool guildSuccessionDue(RegionalTown town) {
    final s = initiatives(town.siteId);
    return s != null &&
        !s.successor &&
        (s.masterLost ||
            s.guildWork >= 60 && town.colony.day >= s.guildDay + 2) &&
        town.colony.world.places.containsKey(s.guildSeat);
  }

  void _guildBereavement(
    RegionalTown town,
    Resident worker,
    FamilyMember elder,
  ) {
    final s = initiatives(town.siteId);
    if (elder.role != 'elder' ||
        s == null ||
        s.successor ||
        s.masterLost ||
        s.guildSeat != worker.workId ||
        s.guildWork <= 0) {
      return;
    }
    s.masterLost = true;
    remember(
      'guild-seat',
      town.siteId,
      '${elder.name}, an elder of the workshop household, has died. The guild called an early vote on who will carry the licence.',
    );
  }

  bool keepGuildHeir(RegionalTown town) {
    if (!guildSuccessionDue(town)) return false;
    final s = initiatives(town.siteId)!;
    if (!guildShops(town).any((p) => p.key == s.guildSeat)) return false;
    s.successor = true;
    remember(
      'guild-seat',
      town.siteId,
      s.masterLost
          ? 'The guild passed the old licence to an apprentice at the same workshop.'
          : 'The retiring master passed the licence to an apprentice at the same workshop.',
    );
    return true;
  }

  double _guildOutput(RegionalTown town, String? id) {
    final s = initiatives(town.siteId);
    if (s == null ||
        !s.successor ||
        s.guildSeat != id ||
        town.colony.placeAccess(s.guildSeat) == null) {
      return 0;
    }
    return .15;
  }

  bool stationPilots(RegionalTown town, String id) {
    if (!_initiativeTech(Technology.harbourOffice) ||
        town.colony.kind(id) != Place.cargoWharf ||
        town.colony.placeAccess(id) == null ||
        town.colony.workers(id) == 0) {
      return false;
    }
    final s = _initiative(town);
    if (s.pilotWharf == id) return false;
    s
      ..pilotWharf = id
      ..seamanship = 0
      ..pilotWatch = 0;
    remember(
      'pilotage',
      town.siteId,
      'Pilots began training and equipping a rescue crew at the wharf.',
    );
    return true;
  }

  bool armPilotWatch(RegionalTown town) {
    final s = initiatives(town.siteId);
    if (s == null ||
        s.seamanship < 36 ||
        s.pilotWatch > town.colony.day ||
        town.stock[TradeGood.materials]! < 1 ||
        town.colony.kind(s.pilotWharf) != Place.cargoWharf ||
        town.colony.placeAccess(s.pilotWharf) == null) {
      return false;
    }
    town.stock[TradeGood.materials] = town.stock[TradeGood.materials]! - 1;
    s.pilotWatch = town.colony.day + 2;
    remember(
      'pilotage',
      town.siteId,
      'Local pilots provisioned the rescue boat and will stand watch for two days.',
    );
    return true;
  }

  bool pilotReady(RegionalTown town) {
    final s = initiatives(town.siteId);
    return s != null &&
        s.pilotWatch > town.colony.day &&
        town.colony.kind(s.pilotWharf) == Place.cargoWharf &&
        town.colony.placeAccess(s.pilotWharf) != null &&
        town.colony.workers(s.pilotWharf) > 0;
  }

  bool _galePilot(RegionalConnection edge, RegionalShipment ship) {
    if (!ship.maritime || edge.terrain != 'sea') return false;
    if (!ship.returning && ship.progress <= 0) return false;
    final origin = towns[ship.origin]!, target = towns[ship.destination]!;
    final a = origin.colony.incident, b = target.colony.incident;
    final gale =
        a?.kind == IncidentKind.harbourGale ||
        b?.kind == IncidentKind.harbourGale;
    final dangerous =
        a?.kind == IncidentKind.piracy || b?.kind == IncidentKind.piracy;
    if (ship.returning && pilotReady(origin) && harbour(origin) != null) {
      return true;
    }
    return gale && !dangerous && (pilotReady(origin) || pilotReady(target));
  }

  bool divertFreight(RegionalTown town, RegionalShipment ship) {
    if (!_canDivert(town, ship)) return false;
    ship.returning = true;
    if (ship.progress > 1e-9) {
      final edge = geography.connections.firstWhere(
        (e) => e.id == ship.path[ship.leg],
      );
      ship.node = edge.other(ship.node);
      ship.path = [edge.id];
      ship.leg = 0;
      ship.progress = edge.seconds - ship.progress;
    } else {
      ship.path = [];
      ship.leg = 0;
      _routeFromNode(ship);
    }
    ship.blockedSince = -1;
    ship.reason = 'Pilot signalled a return to the sheltered origin wharf';
    remember(
      'pilotage',
      town.siteId,
      'The pilot boat turned the shipment back. Payment and cargo are settled when it unloads at home.',
    );
    return true;
  }

  bool _canDivert(RegionalTown town, RegionalShipment ship) {
    if (!pilotReady(town) ||
        !ship.maritime ||
        ship.origin != town.siteId ||
        ship.returning ||
        ship.state != ShipmentState.transit ||
        ship.blockedSince < 0 ||
        harbour(town, staffed: true) == null) {
      return false;
    }
    return ship.leg < ship.path.length
        ? geography.connections
              .firstWhere((e) => e.id == ship.path[ship.leg])
              .contains(town.siteId)
        : ship.node == town.siteId || seaLane(ship.node, town.siteId) != null;
  }

  Iterable<RegionalShipment> diversions(RegionalTown town) =>
      shipments.values.where((s) => _canDivert(town, s));

  void _initiativeWork(
    RegionalTown town,
    String id,
    Place place,
    double seconds,
  ) {
    var s = initiatives(town.siteId);
    if (place == Place.foragingCamp && _initiativeTech(Technology.midwifery)) {
      final cell = town.colony.world.places[id]!;
      final coastal =
          town.colony.world.generation?.preset.hasRiver == true ||
          const [
            EnvironmentPreset.saltCoast,
            EnvironmentPreset.tidalIsles,
            EnvironmentPreset.graniteFjord,
          ].contains(town.colony.world.generation?.preset);
      final salt = coastal && nearbyWater(town.colony.world, cell, 3) > 0;
      final leaf =
          town.colony.timberCount(id) >= 3 &&
          town.colony.season != Season.winter;
      if ((salt || leaf) && (salt ? s?.salt ?? 0 : s?.leaf ?? 0) < 6) {
        s ??= _initiative(town);
        s.herbs += seconds;
        if (s.herbs >= 12) {
          s.herbs = 0;
          if (salt) {
            s.salt++;
          } else {
            s.leaf++;
          }
          almanac.see(
            'sprite:${salt ? "initiative-care-case" : "initiative-healing-leaf"}',
          );
          remember(
            'field-medicine',
            town.siteId,
            '${salt ? "Shore salts" : "Woodland leaves"} reached the town remedies chest.',
          );
        }
      }
    }
    if (s == null) return;
    if (id == s.guildSeat &&
        place.craftsWares &&
        !s.successor &&
        s.guildWork < 60) {
      s.guildWork = math.min(60, s.guildWork + seconds);
      if (s.guildWork == 60) {
        remember(
          'guild-seat',
          town.siteId,
          'The apprentices finished their work term. The master will hear succession petitions after two days in office.',
        );
      }
    }
    if (id == s.pilotWharf && place == Place.cargoWharf && s.seamanship < 36) {
      s.seamanship = math.min(36, s.seamanship + seconds);
      if (s.seamanship == 36) {
        remember(
          'pilotage',
          town.siteId,
          'The pilot crew is trained and can provision a rescue watch.',
        );
      }
    }
  }

  bool _useRemedy(RegionalTown town, String id) {
    if (town.industry.treat(id)) return true;
    final s = initiatives(town.siteId);
    if (s == null) return false;
    if (town.colony.kind(id) == Place.fieldClinic && s.salt > 0) {
      s.salt--;
    } else if (s.leaf > 0) {
      s.leaf--;
    } else {
      return false;
    }
    remember(
      'field-medicine',
      town.siteId,
      'A health worker used a remedy from the chest to contain household sickness.',
    );
    return true;
  }
}
