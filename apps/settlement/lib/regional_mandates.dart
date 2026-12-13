part of 'region.dart';

enum CivicMandate {
  grain(
    'Granary Steward',
    TradeGood.provisions,
    6,
    'Farm and Community Kitchen work earns 10% more after fulfilling the order.',
  ),
  harbour(
    'Harbour Baron',
    TradeGood.provisions,
    4,
    'Supply four Provisions by sea. Completed commissions speed regional dock service.',
  ),
  stone(
    'Baron of the Quarries',
    TradeGood.materials,
    6,
    'Lumber Camps and Mineral Works gain 10% of base work output after completing the order.',
  ),
  post(
    'March Warden',
    TradeGood.materials,
    4,
    'Completing the commission makes open land routes touching this town 10% faster.',
  ),
  cloth(
    'Guild Matron',
    TradeGood.wares,
    6,
    'Tailors and Weavers gain 10% of base work output after completing the order.',
  ),
  weights(
    'Master of Weights',
    TradeGood.wares,
    4,
    'Completing the commission speeds local freight collection and unloading by 10%.',
  );

  const CivicMandate(this.title, this.good, this.quantity, this.benefit);
  final String title, benefit;
  final TradeGood good;
  final int quantity;

  String get description =>
      'Export $quantity ${good.label} from this town. $benefit';
}

class CivicOrder {
  CivicOrder(this.mandate, this.delivered);
  final CivicMandate mandate;
  int delivered;
  bool get complete => delivered >= mandate.quantity;
}

extension RegionalMandates on SettlementRegion {
  ({RegionalTown town, WorkforceAssignment assignment})? workforceOffer(
    RegionalTown sender,
  ) {
    final colony = sender.colony;
    if (colony.day < 3 ||
        colony.people.length < 6 ||
        colony.workforce.agreement != null ||
        colony.workforce.nextOffer > colony.clock) {
      return null;
    }
    RegionalTown? harvest;
    for (final destination in towns.values) {
      if (destination == sender ||
          !destination.colony.world.roadCell(
            destination.colony.world.arrival,
          ) ||
          freightPath(sender.siteId, destination.siteId) == null) {
        continue;
      }
      if (destination.colony.construction.orders.isNotEmpty) {
        return (town: destination, assignment: WorkforceAssignment.roadCrew);
      }
      if (destination.colony.world.workplaces.any((entry) {
        final place = destination.colony.kind(entry.key);
        return (place?.producesProvisions == true ||
                place == Place.communityKitchen) &&
            destination.colony.placeAccess(entry.key) != null;
      })) {
        harvest ??= destination;
      }
    }
    return harvest == null
        ? null
        : (town: harvest, assignment: WorkforceAssignment.harvestCrew);
  }

  bool acceptWorkforce(
    RegionalTown sender,
    String destination,
    WorkforceAssignment assignment,
  ) {
    final offer = workforceOffer(sender);
    if (offer?.town.siteId != destination ||
        offer?.assignment != assignment ||
        !sender.colony.workforce.accept(assignment, destination)) {
      return false;
    }
    sender.chronicle.add(
      clock,
      'Two residents volunteered to help ${offer!.town.name}.',
    );
    offer.town.chronicle.add(
      clock,
      '${sender.name} is sending a ${assignment.label.toLowerCase()}.',
    );
    return true;
  }

  int _loanedWorkers(String destination, WorkforceAssignment assignment) {
    var count = 0;
    for (final source in towns.values) {
      final dispatch = source.colony.workforce;
      final agreement = dispatch.agreement;
      if (agreement?.destination == destination &&
          agreement?.assignment == assignment) {
        count += dispatch.present;
      }
    }
    return count;
  }

  String? tradePostIssue(
    String id, {
    bool checkPrice = true,
    RegionalTown? from,
  }) {
    if (!geography.sites.any((s) => s.id == id)) return 'Unknown location.';
    if (charterDistricts.containsKey(id)) {
      return 'This district already has a charter.';
    }
    if (!freeBuild &&
        (from ?? active).stage.index < DevelopmentStage.town.index) {
      return 'Reach Town to petition for a trading post.';
    }
    return _foundingIssue(
      id,
      buyingRegion: false,
      checkPrice: checkPrice,
      mayChart: true,
    );
  }

  Iterable<RegionalSite> get tradePostSites => tradePostSitesFrom(active);
  Iterable<RegionalSite> tradePostSitesFrom(RegionalTown town) =>
      geography.sites.where(
        (site) =>
            !towns.containsKey(site.id) &&
            tradePostIssue(site.id, checkPrice: false, from: town) == null,
      );

  bool charterTradePost(String id) {
    if (tradePostIssue(id) != null) return false;
    final origin = activeId;
    if (!_found(id, chart: !discovered.contains(id))) return false;
    politicsVersion = 1;
    patronBonds[id] = PatronBond.pledged;
    if (_landOffer.contains(id)) {
      _landOffer = _landOffer.where((site) => site != id).toList();
      if (_landOffer.isEmpty) {
        _landOfferTown = null;
        _landOfferDeadline = null;
      }
    }
    remember(
      'civic-order',
      origin,
      '${patronAt(id).style} chartered a trading post at ${towns[id]!.name}. Connect and staff its trade venue for shipments to begin.',
    );
    return true;
  }

  Iterable<CivicOrder> civicOrders(String town) =>
      _civicOrders[town] ?? const <CivicOrder>[];

  CivicOrder? activeCivicOrder(String town) =>
      civicOrders(town).where((o) => !o.complete).firstOrNull;

  bool hasCivicMandate(CivicMandate mandate) => _civicOrders.values.any(
    (orders) => orders.any((o) => o.mandate == mandate),
  );

  bool _hasStandingOrder(String town, CivicMandate mandate) =>
      civicOrders(town).any((o) => o.mandate == mandate && o.complete);

  List<CivicMandate> civicOffers(String town) {
    final t = towns[town];
    if (t == null ||
        !freeBuild && t.stage.index < DevelopmentStage.town.index ||
        activeCivicOrder(town) != null) {
      return const [];
    }
    final eligible = CivicMandate.values
        .where(
          (m) =>
              !civicOrders(town).any((o) => o.mandate == m) &&
              (m != CivicMandate.harbour || harbour(t) != null),
        )
        .toList();
    final seed = ResidentIdentity.hash('${geography.seedText}:$town', 1499);
    return [
      for (final good in TradeGood.values)
        if (eligible.where((m) => m.good == good).toList() case final options
            when options.isNotEmpty)
          options[seed % options.length],
    ];
  }

  RegionalPatron civicAuthority(String town, CivicMandate mandate) =>
      _regionalNames.authorities['mandate:$town:${mandate.name}']!;

  RegionalPatron _civicAuthority(String town, CivicMandate mandate) {
    final key = '${geography.seedText}:$town:${mandate.name}';
    return RegionalPatron(
      ResidentIdentity.givenName(key),
      mandate.title,
      ResidentIdentity.landName(key, const [
        'Hall',
        'Manor',
        'Court',
        'Keep',
        'House',
        'Tor',
        'Reach',
        'Gate',
      ]),
      switch (mandate.good) {
        TradeGood.provisions => 'bellkin-body-v1',
        TradeGood.materials => 'ironbound-body-v1',
        TradeGood.wares => 'librarian-body-v1',
      },
      ResidentIdentity.hash(key, 877) % 4,
      switch (mandate.good) {
        TradeGood.provisions => CharterKind.river,
        TradeGood.materials => CharterKind.pass,
        TradeGood.wares => CharterKind.woods,
      },
    );
  }

  String mandateLetter(String town, CivicMandate mandate) {
    final place = towns[town]!;
    final incident = place.colony.incident;
    return switch (mandate) {
      CivicMandate.grain when incident?.kind.harvestDisruption == true => '“The fields took a beating. Share what you can spare once your own stores recover. My kitchens will pay on delivery.”',
      CivicMandate.grain => '“I’m laying in stores for the lean months. Send grain in separate loads if you must. Our cooks are used to waiting.”',
      CivicMandate.harbour => '“My dockmaster wagered you wouldn’t get a boat through. Send provisions by sea and I’ll pay your hands to teach ours.”',
      CivicMandate.stone => '“The yard is short of material, and I’ve already paid the masons. Deliver sound stock and I’ll put your name on the next quarry contract.”',
      CivicMandate.post => '“Outlying wayhouses are overdue for repairs. Send materials on whatever route still holds. I’ll open the relay stables in return.”',
      CivicMandate.cloth => '“Two guilds want the next commission. Bring your finished wares to market and let the buyers decide whose work they trust.”',
      CivicMandate.weights => '“My scales have no patience for promises. Complete the deliveries and the customs office will stop holding your wagons over extra checks.”',
    };
  }

  bool acceptCivicOrder(String town, CivicMandate mandate) {
    if (!civicOffers(town).contains(mandate)) return false;
    _civicOrders.putIfAbsent(town, () => []).add(CivicOrder(mandate, 0));
    remember(
      'civic-order',
      town,
      '${civicAuthority(town, mandate).style} commissioned ${mandate.quantity} ${mandate.good.label}.',
    );
    return true;
  }

  bool withdrawCivicOrder(String town) {
    final order = activeCivicOrder(town);
    if (order == null) return false;
    // An accepted partial delivery still belongs to the buyer. Only the commission is withdrawn.
    final orders = _civicOrders[town]!..remove(order);
    if (orders.isEmpty) _civicOrders.remove(town);
    remember(
      'civic-order',
      town,
      '${towns[town]!.name} withdrew from an unfinished commission.',
    );
    return true;
  }

  void _creditCivicOrder(RegionalShipment freight) {
    final order = activeCivicOrder(freight.origin);
    if (order == null ||
        order.mandate.good != freight.good ||
        order.mandate == CivicMandate.harbour && !freight.maritime) {
      return;
    }
    order.delivered = math.min(
      order.mandate.quantity,
      order.delivered + freight.quantity,
    );
    if (order.complete) {
      remember(
        'civic-order-complete',
        freight.origin,
        '${civicAuthority(freight.origin, order.mandate).style} signed off the deliveries. ${order.mandate.benefit}',
      );
    }
  }

  double _civicWork(String town, Place place) {
    final office = switch (place) {
      Place.garden || Place.communityKitchen => CivicMandate.grain,
      Place.mineralWorks || Place.lumberCamp => CivicMandate.stone,
      Place.tailor || Place.weaver => CivicMandate.cloth,
      _ => null,
    };
    return office != null && _hasStandingOrder(town, office) ? .1 : 0;
  }

  double _civicFreight(String town) =>
      _hasStandingOrder(town, CivicMandate.harbour) ||
          _hasStandingOrder(town, CivicMandate.weights)
      ? 1.1
      : 1;

  double _civicTravel(RegionalConnection edge) =>
      edge.terrain != 'sea' &&
          edge.terrain != 'shaft' &&
          (_hasStandingOrder(edge.a, CivicMandate.post) ||
              _hasStandingOrder(edge.b, CivicMandate.post))
      ? .9
      : 1;

  bool _hasNetworkTrade(String town) =>
      hasTechnology(Technology.exchangeLicences) ||
      activeCivicOrder(town) != null;

  void _restoreCivicOrders(Object? raw) {
    Never bad() => throw const FormatException('Invalid regional commission.');
    if (raw is! Map || raw.isEmpty || raw.length > towns.length) bad();
    for (final row in raw.entries) {
      if (row.key is! String ||
          !towns.containsKey(row.key) ||
          row.value is! List ||
          row.value.isEmpty ||
          row.value.length > CivicMandate.values.length) {
        bad();
      }
      final orders = <CivicOrder>[];
      final known = <CivicMandate>{};
      for (final d in row.value) {
        if (d is! List || d.length != 2 || d[1] is! int) bad();
        final mandate = CivicMandate.values
            .where((m) => m.name == d[0])
            .firstOrNull;
        if (mandate == null ||
            !known.add(mandate) ||
            d[1] < 0 ||
            d[1] > mandate.quantity ||
            orders.any((o) => !o.complete)) {
          bad();
        }
        orders.add(CivicOrder(mandate, d[1]));
      }
      _civicOrders[row.key] = orders;
    }
  }
}
