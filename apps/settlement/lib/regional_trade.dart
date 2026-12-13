part of 'region.dart';

enum ShipmentState {
  loading,
  transit,
  unloading,
  delivered,
  returned,
  cancelled,
  lost,
}

class RegionalTradeRoute {
  final String id, a, b, payer;
  final int paid;
  bool enabled = true;
  int deliveries = 0, value = 0, cursor = 0;
  double nextAt = 0;
  RegionalTradeRoute(this.id, this.a, this.b, this.payer, this.paid);
  Map<String, Object> toJson() => {
    'id': id,
    'a': a,
    'b': b,
    'payer': payer,
    'paid': paid,
    'enabled': enabled,
    'deliveries': deliveries,
    'value': value,
    'cursor': cursor,
    'nextAt': nextAt,
  };
}

class RegionalShipment {
  final String id, route, origin, destination;
  final TradeGood good;
  final int quantity, price;
  final double created;
  final String originMarket;
  String destinationMarket;
  ShipmentState state = ShipmentState.loading;
  bool collected = false, returning = false;
  String node, reason = 'Collecting at the origin Market';
  List<String> path = [];
  int leg = 0;
  double progress = 0, blockedSince = -1, finished = -1, departed = -1;
  RegionalShipment(
    this.id,
    this.route,
    this.origin,
    this.destination,
    this.good,
    this.quantity,
    this.price,
    this.created,
    this.originMarket,
    this.destinationMarket,
  ) : node = origin;
  bool get terminal => [
    ShipmentState.delivered,
    ShipmentState.returned,
    ShipmentState.cancelled,
    ShipmentState.lost,
  ].contains(state);
  bool get maritime => originMarket.startsWith('cargoWharf-');
  String get target => returning ? origin : destination;
  Map<String, Object> toJson() => {
    'id': id,
    'route': route,
    'origin': origin,
    'destination': destination,
    'good': good.name,
    'quantity': quantity,
    'price': price,
    'created': created,
    'originMarket': originMarket,
    'destinationMarket': destinationMarket,
    'state': state.name,
    'collected': collected,
    'returning': returning,
    'node': node,
    'reason': reason,
    'path': path,
    'leg': leg,
    'progress': progress,
    'blockedSince': blockedSince,
    'finished': finished,
    'departed': departed,
  };
}

extension RegionalCommerce on SettlementRegion {
  static const offshoreSite = 'site-13';

  String? harbour(RegionalTown town, {bool staffed = false}) {
    final colony = town.colony;
    return colony
        .places(Place.cargoWharf)
        .where(
          (dock) =>
              colony.placeAccess(dock.key) != null &&
              colony.workSourceAvailable(dock.key) &&
              (!staffed || colony.staffed(dock.key)),
        )
        .firstOrNull
        ?.key;
  }

  String? chartHarbourIssue(String origin) {
    final town = towns[origin];
    if (town == null ||
        ![
          EnvironmentPreset.saltCoast,
          EnvironmentPreset.tidalIsles,
        ].contains(geography.site(origin).environment)) {
      return 'An established Salt Coast or Tidal Isles settlement is needed.';
    }
    if (geography.sites.any((site) => site.id == offshoreSite)) {
      return 'The offshore harbour is already charted.';
    }
    if (harbour(town) == null) {
      return 'Build a connected Cargo Wharf with a clear route to sea.';
    }
    return null;
  }

  bool chartHarbour(String origin) {
    if (chartHarbourIssue(origin) != null) return false;
    final seed = seedNumber(geography.seedText);
    final x = List.generate(
      41,
      (n) => 930 - n,
    ).firstWhere((x) => !geography.sites.any((s) => s.x == x && s.y == 35));
    final port = RegionalSite(
      offshoreSite,
      x,
      35,
      EnvironmentPreset.saltCoast,
      '${1 + (seed + 14 * 104729 + 906883) % 2147483646}',
    );
    final from = int.parse(origin.split('-').last);
    geography = RegionalGeography(
      geography.seedText,
      List.unmodifiable([...geography.sites, port]),
      List.unmodifiable([
        ...geography.connections,
        RegionalConnection('link-$from-13', origin, port.id, 75, 'sea'),
      ]),
      version: geography.version,
    );
    discovered.add(port.id);
    remember(
      'harbour-charted',
      port.id,
      'Charted the offshore harbour from ${towns[origin]!.name}.',
    );
    return true;
  }

  RegionalConnection? seaLane(String a, String b) => geography
      .neighbours(a)
      .where((edge) => edge.terrain == 'sea' && edge.other(a) == b)
      .firstOrNull;

  List<String>? freightPath(String a, String b, {bool open = true}) {
    final lane = seaLane(a, b);
    if (lane != null) {
      return open && connectionReason(lane) != null ? null : [lane.id];
    }
    return geography.path(
      a,
      b,
      known: discovered,
      closed: {
        if (open) ...closedConnections,
        for (final edge in geography.connections)
          if (edge.terrain == 'sea') edge.id,
      },
    );
  }

  String? _tradeVenue(RegionalTown town, bool maritime) =>
      maritime ? harbour(town, staffed: true) : market(town);

  Cell _freightEntry(
    RegionalTown town,
    List<String> path, {
    bool departing = false,
    String? venue,
  }) {
    if (path.isNotEmpty) {
      final edge = geography.connections.firstWhere(
        (e) => e.id == (departing ? path.first : path.last),
      );
      if (edge.terrain == 'shaft') return const Cell(1, 15);
      if (edge.terrain == 'sea') return town.colony.placeAccess(venue)!;
    }
    return town.colony.world.arrival;
  }

  String? market(RegionalTown town) {
    final c = town.colony;
    return c
        .places(Place.market)
        .where(
          (p) =>
              c.staffed(p.key) &&
              c.placeAccess(p.key) != null &&
              c.route(c.world.arrival, c.placeAccess(p.key)!) != null,
        )
        .map((p) => p.key)
        .firstOrNull;
  }

  WeatherKind weatherAt(String site) =>
      towns[site]?.colony.climate.at(clock) ??
      Climate(
        seedNumber(geography.site(site).terrainSeed),
        calendar: capital.colony.climate.calendar,
        environment: geography.site(site).environment,
      ).at(clock);
  bool causewayApproach(String site) {
    final c = towns[site]?.colony;
    if (c == null) return false;
    final approach = Cell(c.world.arrival.x + 1, c.world.arrival.y);
    return c.world.activePaths.contains(approach) &&
        c.world.at(approach).road == RoadKind.causeway;
  }

  String? connectionReason(RegionalConnection edge, {bool charting = false}) {
    if (!charting &&
        (!discovered.contains(edge.a) || !discovered.contains(edge.b))) {
      return null;
    }
    if (edge.terrain == 'sea') {
      for (final site in [edge.a, edge.b]) {
        final town = towns[site];
        if (town != null && harbour(town) == null) {
          final incident = town.colony.incident;
          if (incident != null &&
              incident.kind.maritimeDisruption &&
              incident.state == 'disrupted') {
            return '${incident.title} interrupted sailings at ${town.name}.';
          }
          return '${town.name} needs a connected Cargo Wharf with an open-sea approach.';
        }
      }
      return null;
    }
    if (edge.terrain == 'shaft') {
      for (final site in [edge.a, edge.b]) {
        final c = towns[site]?.colony;
        if (c != null && !c.world.activePaths.contains(const Cell(1, 15))) {
          return 'The shaft approach in ${towns[site]!.name} is blocked. Reconnect the marked entrance road at (2, 16).';
        }
      }
    }
    if (edge.terrain == 'pass' &&
        weatherAt(edge.a) == WeatherKind.snow &&
        weatherAt(edge.b) == WeatherKind.snow &&
        !(causewayApproach(edge.a) && causewayApproach(edge.b))) {
      return 'Winter snow closes this pass. Connect Causeways beside both town entrances, or wait; caravans may take an open alternate.';
    }
    for (final id in [edge.a, edge.b]) {
      final town = towns[id], incident = town?.colony.incident;
      if (town == null ||
          incident == null ||
          incident.state == 'retreating' ||
          incident.state == 'warning') {
        continue;
      }
      if (incident.kind.isRaid &&
          incident.state == 'grazing' &&
          !(edge.terrain == 'pass' && hasPatronEscort(edge))) {
        return 'Brigands interrupt ${town.name}’s Market approach. A trained Watchpost guard must reach them, or wait for retreat.';
      }
      if (incident.kind.waterFlood && market(town) == null) {
        return '${incident.title} cut ${town.name}’s Market connection. Restore Stone/bridge approaches or wait for recession.';
      }
      if (town.colony.contextualRoadIncident(incident.kind) &&
          town.colony.world.closures.isNotEmpty &&
          market(town) == null) {
        return '${incident.title} cut ${town.name}’s Market approach. Improve the marked roads or wait for reopening.';
      }
    }
    return null;
  }

  Set<String> get closedConnections => {
    for (final edge in geography.connections)
      if (connectionReason(edge) != null) edge.id,
  };

  double edgeWeather(RegionalConnection edge) =>
      math.max(weatherAt(edge.a).travel, weatherAt(edge.b).travel) *
      (discoveries.contains(Discovery.routes) ? .8 : 1) *
      (_technologies.contains(Technology.roads) ? .9 : 1) *
      (switch (edge.terrain) {
        'sea' || 'crossing' when hasTechnology(Technology.harbourOffice) => .85,
        'pass' when hasTechnology(Technology.frontierLifelines) => .85,
        _ => 1,
      }) *
      patronTravel(edge) *
      _civicTravel(edge) *
      (hasTechnology(Technology.regionalCartography) &&
              (edge.terrain == 'pass' || edge.terrain == 'shaft')
          ? .9
          : 1) *
      (edge.terrain == 'sea' &&
              (towns[edge.a]?.signet == Technology.pilotTally ||
                  towns[edge.b]?.signet == Technology.pilotTally)
          ? .85
          : 1);
  double? journey(String a, String b) {
    final route = freightPath(a, b);
    if (route == null) return null;
    return route.fold<double>(0, (n, id) {
      final edge = geography.connections.firstWhere((e) => e.id == id);
      return n + edge.seconds * edgeWeather(edge);
    });
  }

  String? connectionIssue(String a, String b, {bool checkPrice = true}) {
    if (a == b || !towns.containsKey(a) || !towns.containsKey(b)) {
      return 'Choose two different founded settlements.';
    }
    if (freightPath(a, b, open: false) == null) {
      return 'Discover a land route or a direct sea lane between these towns.';
    }
    final pair = [a, b]..sort();
    if (tradeRoutes.length >= 128) {
      return 'The region’s trade register is full.';
    }
    if (tradeRoutes.containsKey('trade-${pair[0]}-${pair[1]}')) {
      return 'This trading relationship already exists.';
    }
    if (checkPrice && !freeBuild && capital.colony.session.money < 3000) {
      return 'Establishing a relationship costs 3 coins from the founding treasury.';
    }
    return null;
  }

  bool connectTrade(String a, String b, {bool sponsored = false}) {
    if (connectionIssue(a, b, checkPrice: !sponsored) != null) return false;
    final pair = [a, b]..sort(),
        id = 'trade-${pair[0]}-${pair[1]}',
        paid = freeBuild || sponsored ? 0 : 3000;
    capital.colony.session.money -= paid;
    tradeRoutes[id] = RegionalTradeRoute(
      id,
      pair[0],
      pair[1],
      capital.siteId,
      paid,
    )..nextAt = clock;
    remember(
      'trade-route',
      a,
      sponsored
          ? 'Caravans began trading between ${towns[a]!.name} and ${towns[b]!.name}.'
          : 'Automatic trade established with ${towns[b]!.name}.',
    );
    return true;
  }

  void enableTrade(String id, bool enabled) {
    final route = tradeRoutes[id];
    if (route == null || route.enabled == enabled) return;
    route.enabled = enabled;
    if (!enabled) {
      for (final s
          in shipments.values
              .where(
                (s) =>
                    s.route == id &&
                    s.state == ShipmentState.loading &&
                    !s.collected,
              )
              .toList()) {
        _refund(s, ShipmentState.cancelled, restore: true);
      }
    }
  }

  String tradeStatus(RegionalTradeRoute route) {
    final moving = shipments.values
        .where((s) => s.route == route.id && !s.terminal)
        .firstOrNull;
    if (moving != null) return '${moving.good.label} · ${moving.reason}';
    if (!route.enabled) return 'Paused · existing journeys finish normally';
    if (journey(route.a, route.b) == null) {
      return 'Waiting for an open regional connection';
    }
    final maritime = seaLane(route.a, route.b) != null;
    if (_tradeVenue(towns[route.a]!, maritime) == null ||
        _tradeVenue(towns[route.b]!, maritime) == null) {
      return maritime
          ? 'Needs staffed Cargo Wharves at both harbours'
          : 'Needs staffed, arrival-connected Markets in both towns';
    }
    return 'Ready · automatically exchanges surplus for needed supply';
  }

  int _incoming(RegionalTown town, TradeGood good) => shipments.values
      .where(
        (s) =>
            !s.terminal &&
            !s.returning &&
            s.destination == town.siteId &&
            s.good == good,
      )
      .fold<int>(0, (n, s) => n + s.quantity);

  int _supplyRoom(RegionalTown town, TradeGood good) {
    final fair = initiatives(town.siteId);
    final reserved = fair?.merchant?.good == good ? fair!.fairImports : 0;
    return math.max(
      0,
      RegionalTown.supplyLimit -
          town.supplied[good]! -
          reserved -
          _incoming(town, good),
    );
  }

  int demand(RegionalTown town, TradeGood good) {
    final target = good == TradeGood.materials
        ? (town.landmark == null ? 8 : 2)
        : 6;
    final missing = target - town.stock[good]! - town.supplied[good]!;
    return missing <= 0 ? 0 : math.max(0, missing - _incoming(town, good));
  }

  void _dispatch(RegionalTradeRoute route) {
    if (!route.enabled ||
        shipments.values.any((s) => s.route == route.id && !s.terminal)) {
      return;
    }
    final maritime = seaLane(route.a, route.b) != null;
    final directions = [(route.a, route.b), (route.b, route.a)];
    final priorities = <int>[
      for (final (side, pair) in directions.indexed)
        if (activeCivicOrder(pair.$1) case final order?
            when order.mandate != CivicMandate.harbour || maritime)
          side * TradeGood.values.length + order.mandate.good.index,
    ];
    for (final slot in [
      ...priorities,
      for (var offset = 0; offset < 6; offset++)
        if (!priorities.contains((route.cursor + offset) % 6))
          (route.cursor + offset) % 6,
    ]) {
      final (from, to) = directions[slot ~/ 3];
      final good = TradeGood.values[slot % 3];
      final source = towns[from]!, destination = towns[to]!;
      if (source.stock[good]! <= 2 ||
          source.colony.visits.length >= 4 ||
          destination.colony.people.length < 2) {
        continue;
      }
      final quantity = math.min(
        3,
        math.min(
          source.stock[good]! - 2,
          math.min(
            demand(destination, good),
            destination.colony.session.money ~/ 1000,
          ),
        ),
      );
      if (quantity <= 0) continue;
      // both directions need the same two venues and an open connection.
      final originMarket = _tradeVenue(source, maritime),
          destinationMarket = _tradeVenue(destination, maritime);
      if (originMarket == null || destinationMarket == null) return;
      final localPath = freightPath(from, to);
      if (localPath == null) return;
      final id = 'shipment-${nextShipment++}';
      final ship = RegionalShipment(
        id,
        route.id,
        from,
        to,
        good,
        quantity,
        quantity * 1000,
        clock,
        originMarket,
        destinationMarket,
      );
      if (source.colony.startFreight(
            id,
            originMarket,
            exporting: true,
            entry: _freightEntry(
              source,
              localPath,
              departing: true,
              venue: originMarket,
            ),
          ) ==
          null) {
        continue;
      }
      source.stock[good] = source.stock[good]! - quantity;
      destination.colony.session.money -= ship.price;
      shipments[id] = ship;
      route.cursor = (slot + 1) % 6;
      remember(
        'dispatch',
        from,
        '${good.label} reserved for ${destination.name}; collecting at the ${maritime ? 'Cargo Wharf' : 'Market'}.',
      );
      return;
    }
  }

  void _freightServed(String id, bool exporting) {
    final s = shipments[id];
    if (s == null || s.terminal) return;
    final owner = towns[exporting ? s.origin : s.target]!;
    final visit = owner.colony.visits.values
        .where((v) => v.freight == id && v.exporting == exporting)
        .firstOrNull;
    if (visit == null ||
        !visit.completed ||
        visit.progress < 2 - 1e-9 ||
        visit.actor.moving ||
        owner.colony.placeAccess(visit.venue) != visit.actor.cell ||
        !owner.colony.staffed(visit.venue)) {
      return;
    }
    if (exporting && s.state == ShipmentState.loading) {
      s.collected = true;
      s.reason = s.maritime
          ? 'Collected · preparing to sail'
          : 'Collected · walking to the departure road';
      return;
    }
    if (!exporting && s.state == ShipmentState.unloading) {
      if (s.returning) {
        _refund(s, ShipmentState.returned, restore: true);
        return;
      }
      final source = towns[s.origin]!,
          destination = towns[s.destination]!,
          route = tradeRoutes[s.route]!;
      if (destination.supplied[s.good]! + s.quantity >
          RegionalTown.supplyLimit) {
        // Older checkpoints could fill the store after dispatch. Leave
        // unserved so the normal trip home returns the cargo and escrow.
        visit.completed = false;
        return;
      }
      destination.supplied[s.good] = destination.supplied[s.good]! + s.quantity;
      source.colony.session.money += s.price;
      source.exportsEarned += s.price;
      destination.importsSpent += s.price;
      destination.deliveries++;
      route.deliveries++;
      route.value += s.price;
      s.state = ShipmentState.delivered;
      s.finished = clock;
      _creditCivicOrder(s);
      for (final town in [source, destination]) {
        town.journal.record(
          FieldReport(
            s.id,
            s.origin,
            s.destination,
            s.good.name,
            s.quantity,
            s.departed,
            s.finished,
            List.unmodifiable(s.path),
          ),
        );
      }
      if (s.maritime) {
        if (source.colony.world.places[s.originMarket] case final harbour?) {
          recordExpedition(
            source,
            harbour,
            ExpeditionTerrain.coast,
            guaranteed: true,
          );
        }
        if (destination.colony.world.places[s.destinationMarket]
            case final harbour?) {
          recordExpedition(
            destination,
            harbour,
            ExpeditionTerrain.coast,
            guaranteed: true,
          );
        }
      }
      s.reason =
          'Delivered at the staffed ${s.maritime ? 'Cargo Wharf' : 'Market'}';
      remember(
        'delivery',
        s.destination,
        '${s.quantity} ${s.good.label} arrived from ${source.name}; ${Rules.coins(s.price)} coins paid once.',
      );
    }
  }

  void _freightExit(String id, bool exporting, bool served) {
    final s = shipments[id];
    if (s == null || s.terminal) return;
    if (exporting && s.state == ShipmentState.loading) {
      if (!served || !s.collected) {
        _refund(s, ShipmentState.cancelled, restore: true);
        return;
      }
      s.state = ShipmentState.transit;
      s.departed = clock;
      s.node = s.origin;
      s.reason = s.maritime
          ? 'Sailing between harbours'
          : 'Travelling between settlements';
      _routeFromNode(s);
    } else if (!exporting && s.state == ShipmentState.unloading && !served) {
      s.node = s.target;
      s.returning = true;
      s.state = ShipmentState.transit;
      s.path = [];
      s.leg = 0;
      s.progress = 0;
      s.blockedSince = -1;
      s.reason = s.maritime
          ? 'Sailing home with undelivered cargo'
          : 'Returning undelivered cargo along the regional roads';
      _routeFromNode(s);
    }
  }

  void _refund(
    RegionalShipment s,
    ShipmentState finalState, {
    required bool restore,
  }) {
    if (s.terminal) return;
    if (restore) {
      final source = towns[s.origin]!;
      source.stock[s.good] = source.stock[s.good]! + s.quantity;
    }
    towns[s.destination]!.colony.session.money += s.price;
    s.state = finalState;
    s.finished = clock;
    s.reason = finalState == ShipmentState.returned
        ? 'Cargo returned to the origin ${s.maritime ? 'Cargo Wharf' : 'Market'}'
        : finalState == ShipmentState.cancelled
        ? 'Reservation cancelled; goods and escrow restored'
        : 'Cargo lost after a prolonged Standard-mode interruption; buyer escrow refunded';
    for (final town in towns.values) {
      town.colony.retireFreight(s.id);
    }
    remember('shipment-${finalState.name}', s.destination, s.reason);
  }

  void _routeFromNode(RegionalShipment s) {
    final route = s.maritime && s.node == s.target
        ? <String>[]
        : freightPath(s.node, s.target);
    if (route != null) {
      s.path = route;
      s.leg = 0;
      s.progress = 0;
    }
  }

  void _blocked(RegionalShipment s, String reason) {
    s.reason = reason;
    if (s.blockedSince < 0) s.blockedSince = clock;
    if (clock - s.blockedSince >=
            (projects.contains('resilient') ||
                    hasCharterRefuge(s.origin) ||
                    hasCharterRefuge(s.destination)
                ? 240
                : 180) &&
        (towns[s.origin]!.colony.incidentMode == IncidentMode.standard ||
            towns[s.destination]!.colony.incidentMode ==
                IncidentMode.standard)) {
      _refund(s, ShipmentState.lost, restore: !s.collected);
    }
  }

  void _shipmentTick(RegionalShipment s, double dt, Set<String> closed) {
    if (s.terminal) return;
    if (s.state == ShipmentState.loading) {
      if (!s.collected && clock - s.created > 60) {
        _refund(s, ShipmentState.cancelled, restore: true);
      } else if (s.collected) {
        _blocked(
          s,
          s.maritime
              ? 'Collected cargo is waiting for a clear departure berth'
              : 'Collected cargo is waiting for a legal departure road',
        );
      }
      return;
    }
    if (s.state == ShipmentState.unloading) {
      final town = towns[s.target]!;
      final v = town.colony.visits.values
          .where((v) => v.freight == s.id)
          .firstOrNull;
      if (v == null) {
        _blocked(
          s,
          s.maritime
              ? 'Waiting for the vessel to berth'
              : 'Waiting for a local caravan arrival',
        );
        return;
      }
      if (clock - s.departed > 240 && !s.returning && !v.completed) {
        town.colony.retireFreight(s.id);
      }
      if (v.actor.activity != Activity.socialising && !v.actor.moving) {
        _blocked(
          s,
          s.maritime
              ? 'Waiting for cargo handlers at the wharf'
              : 'Waiting for legal Market access and a present vendor',
        );
      } else {
        s.blockedSince = -1;
        s.reason = s.maritime
            ? 'Unloading at the Cargo Wharf'
            : 'Caravan approaching the destination Market';
      }
      return;
    }
    if (s.path.isEmpty && s.node != s.target) _routeFromNode(s);
    if (s.node == s.target && s.leg >= s.path.length) {
      final town = towns[s.target]!, venue = _tradeVenue(town, s.maritime);
      if (venue == null || town.colony.visits.length >= 4) {
        _blocked(
          s,
          'At the destination · waiting for a staffed, connected ${s.maritime ? 'Cargo Wharf' : 'Market'}',
        );
        return;
      }
      if (town.colony.startFreight(
            s.id,
            venue,
            exporting: false,
            entry: s.maritime
                ? town.colony.placeAccess(venue)
                : _freightEntry(town, s.path),
          ) !=
          null) {
        if (!s.returning) s.destinationMarket = venue;
        s.state = ShipmentState.unloading;
        s.reason = s.maritime
            ? 'Berthed at the Cargo Wharf'
            : 'Arrived at the entry road · walking to the Market';
        s.blockedSince = -1;
      }
      return;
    }
    if (s.leg >= s.path.length) {
      _blocked(
        s,
        'No open discovered route; cargo waits at the last reached site',
      );
      return;
    }
    var edge = geography.connections.firstWhere((e) => e.id == s.path[s.leg]);
    if (closed.contains(edge.id) && !_galePilot(edge, s)) {
      if (s.progress <= 1e-9) {
        _routeFromNode(s);
        if (s.path.isNotEmpty) {
          edge = geography.connections.firstWhere((e) => e.id == s.path[s.leg]);
        }
      }
      if (closed.contains(edge.id) && !_galePilot(edge, s)) {
        final reason =
            connectionReason(edge) ??
            'Waiting for the regional connection to reopen';
        if (politicsVersion > 0 &&
            s.blockedSince < 0 &&
            edge.terrain == 'pass' &&
            reason.startsWith('Brigands')) {
          remember(
            'merchant-warning',
            s.destination,
            'A merchant sent word from the mountain pass. “Bandits on the road. We’ve pulled the wagons back and will wait until it’s safe.”',
          );
        }
        _blocked(s, reason);
        return;
      }
    }
    s.blockedSince = -1;
    s.reason = s.returning
        ? 'Returning cargo through the region'
        : s.maritime
        ? 'Sailing between harbours'
        : 'Travelling through ${edge.terrain}';
    final guided =
        s.maritime &&
        (pilotReady(towns[s.origin]!) || pilotReady(towns[s.destination]!));
    s.progress += dt / (edgeWeather(edge) * (guided ? .85 : 1));
    if (s.progress >= edge.seconds - 1e-9) {
      s.node = edge.other(s.node);
      s.progress = 0;
      s.leg++;
    }
  }

  void _tradeTick(double dt) {
    final closed = closedConnections;
    for (final id in closed.difference(observedClosures)) {
      final edge = geography.connections.firstWhere((e) => e.id == id);
      remember('regional-interruption', edge.a, connectionReason(edge)!);
    }
    for (final id in observedClosures.difference(closed)) {
      final edge = geography.connections.firstWhere((e) => e.id == id);
      remember(
        'regional-recovery',
        edge.a,
        'The ${edge.terrain} connection reopened.',
      );
    }
    observedClosures
      ..clear()
      ..addAll(closed);
    for (final s in shipments.values.toList()) {
      _shipmentTick(s, dt, closed);
    }
    if (clock + 1e-9 >= nextTradeAt) {
      nextTradeAt = clock + 10;
      for (final r in tradeRoutes.values) {
        if (clock + 1e-9 < r.nextAt) continue;
        r.nextAt =
            clock + (hasTechnology(Technology.exchangeLicences) ? 10 : 20);
        _dispatch(r);
      }
      final terminal = shipments.values
          .where(
            (s) =>
                s.terminal &&
                !towns.values.any(
                  (t) => t.colony.visits.values.any((v) => v.freight == s.id),
                ),
          )
          .toList();
      while (shipments.length > 128 && terminal.isNotEmpty) {
        shipments.remove(terminal.removeAt(0).id);
      }
    }
    if (clock + 1e-9 >= nextSupplyAt) {
      nextSupplyAt = clock + 30;
      for (final town in towns.values) {
        if (landmarkStanding(town)) {
          town.colony.nextVisitorAt = math.min(
            town.colony.nextVisitorAt,
            clock + 10,
          );
          for (final role in VisitorRole.values) {
            town.colony.visitorCooldown[role] = math.min(
              town.colony.visitorCooldown[role] ?? clock,
              clock + 30,
            );
          }
        }
        if (town.colony.people.length < 2 || market(town) == null) continue;
        if (town.supplied[TradeGood.provisions]! > 0 &&
            town.provisionBenefitUntil <= clock + 1e-9) {
          town.supplied[TradeGood.provisions] =
              town.supplied[TradeGood.provisions]! - 1;
          town.provisionBenefitUntil = clock + 60;
        }
        if (town.supplied[TradeGood.wares]! > 0) _offerWares(town);
      }
    }
  }

  void _offerWares(RegionalTown town) {
    final c = town.colony;
    if (!c.canReceiveVisitor) return;
    final eligible = c.visitorCooldown[VisitorRole.merchant] ?? clock;
    // Spend a crate only to shorten a cooldown or advance an eligible visit.
    final earlierVisit =
        eligible <= clock + 5 &&
        c.nextVisitorAt > clock + 5 &&
        !c.hasVisitor(VisitorRole.merchant);
    if (!earlierVisit && eligible <= clock + 15) return;
    town.supplied[TradeGood.wares] = town.supplied[TradeGood.wares]! - 1;
    c.nextVisitorAt = math.min(c.nextVisitorAt, clock + 5);
    c.visitorCooldown[VisitorRole.merchant] = math.min(eligible, clock + 15);
    remember(
      'merchant-opportunity',
      town.siteId,
      'Delivered Crafted Wares drew a merchant’s interest. Payment follows a visit to a staffed Market.',
    );
  }

  Map<String, Object> tradeJson() => {
    'version': 1,
    'nextShipment': nextShipment,
    'nextTradeAt': nextTradeAt,
    'nextSupplyAt': nextSupplyAt,
    'observedClosures': observedClosures.toList(),
    'routes': tradeRoutes.values.map((r) => r.toJson()).toList(),
    'shipments': shipments.values.map((s) => s.toJson()).toList(),
  };
  void restoreTrade(dynamic raw) {
    Never bad() =>
        throw const FormatException('Invalid regional trade checkpoint.');
    int integer(dynamic n, [int max = 1000000000000]) {
      if (n is! int || n < 0 || n > max) bad();
      return n;
    }

    double number(dynamic n, [double min = 0, double max = 1e12]) {
      if (n is! num || !n.isFinite || n < min || n > max) bad();
      return n.toDouble();
    }

    if (raw is! Map ||
        raw['version'] != 1 ||
        raw['routes'] is! List ||
        raw['routes'].length > 128 ||
        raw['shipments'] is! List ||
        raw['shipments'].length > 256) {
      bad();
    }
    nextShipment = integer(raw['nextShipment']);
    if (nextShipment < 1) bad();
    nextTradeAt = number(raw['nextTradeAt']);
    nextSupplyAt = number(raw['nextSupplyAt']);
    if (raw['observedClosures'] is! List ||
        raw['observedClosures'].length > geography.connections.length) {
      bad();
    }
    for (final id in raw['observedClosures']) {
      if (id is! String ||
          !geography.connections.any((e) => e.id == id) ||
          !observedClosures.add(id)) {
        bad();
      }
    }
    for (final d in raw['routes']) {
      if (d is! Map ||
          d['a'] is! String ||
          d['b'] is! String ||
          !towns.containsKey(d['a']) ||
          !towns.containsKey(d['b']) ||
          (d['a'] as String).compareTo(d['b']) >= 0 ||
          d['id'] != 'trade-${d['a']}-${d['b']}' ||
          tradeRoutes.containsKey(d['id']) ||
          !towns.containsKey(d['payer']) ||
          d['enabled'] is! bool ||
          freightPath(d['a'], d['b'], open: false) == null) {
        bad();
      }
      final route =
          RegionalTradeRoute(
              d['id'],
              d['a'],
              d['b'],
              d['payer'],
              integer(d['paid'], 3000),
            )
            ..enabled = d['enabled']
            ..deliveries = integer(d['deliveries'])
            ..value = integer(d['value'])
            ..cursor = integer(d['cursor'], 5)
            ..nextAt = number(d['nextAt']);
      tradeRoutes[route.id] = route;
    }
    final inFlight = <String>{};
    for (final d in raw['shipments']) {
      if (d is! Map ||
          d['id'] is! String ||
          !RegExp(r'^shipment-[1-9][0-9]*$').hasMatch(d['id']) ||
          int.parse((d['id'] as String).split('-').last) >= nextShipment ||
          shipments.containsKey(d['id']) ||
          !tradeRoutes.containsKey(d['route']) ||
          !towns.containsKey(d['origin']) ||
          !towns.containsKey(d['destination']) ||
          d['origin'] == d['destination'] ||
          d['originMarket'] is! String ||
          d['destinationMarket'] is! String ||
          d['reason'] is! String ||
          d['reason'].length > 250 ||
          d['collected'] is! bool ||
          d['returning'] is! bool ||
          d['path'] is! List ||
          d['path'].length > 32 ||
          (d['path'] as List).any(
            (id) =>
                id is! String || !geography.connections.any((e) => e.id == id),
          ) ||
          !discovered.contains(d['node'])) {
        bad();
      }
      final relation = tradeRoutes[d['route']]!;
      if (![relation.a, relation.b].contains(d['origin']) ||
          ![relation.a, relation.b].contains(d['destination'])) {
        bad();
      }
      final good = TradeGood.values.firstWhere(
        (g) => g.name == d['good'],
        orElse: () => throw const FormatException('Invalid cargo.'),
      );
      final quantity = integer(d['quantity'], 3);
      if (quantity < 1 || d['price'] != quantity * 1000) bad();
      final s = RegionalShipment(
        d['id'],
        d['route'],
        d['origin'],
        d['destination'],
        good,
        quantity,
        d['price'],
        number(d['created'], 0, clock),
        d['originMarket'],
        d['destinationMarket'],
      );
      final maritime = seaLane(relation.a, relation.b) != null;
      if (s.maritime != maritime ||
          s.destinationMarket.startsWith('cargoWharf-') != maritime ||
          (d['path'] as List).any(
            (id) =>
                (geography.connections
                        .firstWhere((edge) => edge.id == id)
                        .terrain ==
                    'sea') !=
                maritime,
          )) {
        bad();
      }
      s.state = ShipmentState.values.firstWhere(
        (v) => v.name == d['state'],
        orElse: () => throw const FormatException('Invalid shipment state.'),
      );
      s
        ..collected = d['collected']
        ..returning = d['returning']
        ..node = d['node']
        ..reason = d['reason']
        ..path = List<String>.from(d['path'])
        ..leg = integer(d['leg'], s.path.length)
        ..progress = number(d['progress'], 0, 600)
        ..blockedSince = number(d['blockedSince'], -1, clock)
        ..finished = number(d['finished'], -1, clock)
        ..departed = number(d['departed'], -1, clock);
      if (s.terminal != (s.finished >= 0) ||
          !s.terminal && !inFlight.add(s.route) ||
          s.state == ShipmentState.loading && s.departed >= 0 ||
          s.departed >= 0 && s.departed < s.created ||
          s.finished >= 0 && s.finished < s.created ||
          [
                ShipmentState.transit,
                ShipmentState.unloading,
                ShipmentState.delivered,
                ShipmentState.returned,
              ].contains(s.state) &&
              !s.collected ||
          s.state == ShipmentState.delivered &&
              (s.departed < 0 || s.returning) ||
          s.state == ShipmentState.returned && !s.returning) {
        bad();
      }
      for (final id in s.path) {
        if (!geography.connections.any((e) => e.id == id)) bad();
      }
      if (s.leg < s.path.length &&
          !geography.connections
              .firstWhere((e) => e.id == s.path[s.leg])
              .contains(s.node)) {
        bad();
      }
      shipments[s.id] = s;
    }
    for (final t in towns.values) {
      final ids = <String>{};
      for (final v in t.colony.visits.values.where((v) => v.freight != null)) {
        final s = shipments[v.freight];
        if (s == null || !ids.add(v.freight!)) bad();
        if (v.seaFreight != s.maritime) bad();
        if (s.terminal && !v.leaving) bad();
        if (v.exporting &&
            (t.siteId != s.origin ||
                s.state != ShipmentState.loading && !s.terminal)) {
          bad();
        }
        if (!v.exporting && t.siteId != s.target) bad();
      }
    }
    for (final s in shipments.values.where((s) => !s.terminal)) {
      final appearances = towns.values
          .expand((t) => t.colony.visits.values)
          .where((v) => v.freight == s.id)
          .toList();
      if (s.state == ShipmentState.transit
          ? appearances.isNotEmpty
          : appearances.length != 1) {
        bad();
      }
    }
  }
}
