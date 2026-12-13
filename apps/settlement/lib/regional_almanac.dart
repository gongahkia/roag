part of 'region.dart';

extension RegionalAlmanac on SettlementRegion {
  void collectAlmanac() {
    if (!almanac.enabled) return;
    final book = almanac;
    // Most cells share just a few terrains. Record each on its first tile.
    late final seenTerrain = List<bool>.filled(Terrain.values.length, false);
    book.see('sprite:coin');
    book.see('sprite:grid');
    for (final site in geography.sites) {
      if (discovered.contains(site.id)) {
        book.see('biome:${site.environment.name}');
      }
    }
    for (final kind in discoveries) {
      book.see('discovery:${kind.name}');
    }
    for (final town in towns.values) {
      final c = town.colony, w = c.world;
      book.see('stage:${town.stage.name}');
      book.see('season:${c.season.name}');
      book.see('weather:${c.weather.name}');
      book.see('phase:${c.phase.toLowerCase()}');
      if (w.closures.isNotEmpty) book.see('condition:closed-road');
      if (c.households.homes.values.any(
        (house) => house.mourningUntil > c.day,
      )) {
        book.see('condition:mourning');
      }
      for (final ferry in c.ferries) {
        final state = ferry.returning
            ? 'returning'
            : ferry.underway
            ? 'sailing'
            : ferry.paused
            ? 'paused'
            : ferry.boarding > 0
            ? 'boarding'
            : 'moored';
        book.see('ferry:$state');
      }
      if (c.special case final special?) book.see('event:${special.kind.name}');
      if (c.incident case final incident?) {
        book.see('incident:${incident.kind.name}');
        book.see('incident-state:${incident.state}');
        if (incident.animal case final creature?) {
          book.see('fauna:${creature.bodyId}');
          book.see(
            'sprite:${Appearance.sprite(creature.bodyId, creature.palette)}',
          );
        }
      }
      for (final incident in c.incidentHistory) {
        book.see('incident:${incident.kind}');
      }
      for (final species in c.natureObserved) {
        book.see('fauna:$species');
      }
      for (final person in c.people.values) {
        if (!person.arrived) continue;
        book.see('people:${person.peopleKind.name}');
        book.see('activity:${person.activity.name}');
        book.see('sprite:${Appearance.sprite(person.bodyId, person.palette)}');
        if (person.activity == Activity.working ||
            person.activity == Activity.socialising) {
          book.see('sprite:${WorkAppearance.sprite(person, w)}');
        }
        if (person.problem != Reason.none) {
          book.see('reason:${person.problem.name}');
        }
      }
      for (final visit in c.visits.values) {
        book.see('visitor:${visit.role.name}');
        book.see(
          'sprite:${Appearance.sprite(visit.actor.bodyId, visit.actor.palette)}',
        );
      }
      for (final good in TradeGood.values) {
        if (town.produced[good]! > 0 ||
            town.stock[good]! > 0 ||
            town.supplied[good]! > 0) {
          book.see('good:${good.name}');
        }
      }
      for (final state in c.session.conditions.values) {
        book.see(
          'condition:${state.usable ? (state.health < 100 ? "damaged" : "operational") : "unusable"}',
        );
        if (state.scorched) book.see('condition:scorched');
        if (state.repairs > 0) book.see('condition:repaired');
      }
      if (town._signet case final signet?) book.see('signet:${signet.name}');
      if (!identical(_almanacWorlds[town.siteId], w)) {
        _almanacWorlds[town.siteId] = w;
        for (final tile in w.lots) {
          if (!seenTerrain[tile.terrain.index]) {
            seenTerrain[tile.terrain.index] = true;
            book.see('terrain:${tile.terrain.name}');
          }
          if (tile.path) book.see('road:${tile.road.name}');
          if (tile.bridge != null) book.see('bridge:${tile.bridge!.name}');
          if (tile.scenery != Scenery.none) {
            book.see('scenery:${tile.scenery.name}');
          }
          if (tile.trace != Trace.none) book.see('trace:${tile.trace.name}');
          if (tile.cottage != null) {
            book.see('tool:${Tool.homeTool(tile.cottage!).name}');
          } else if (tile.place case final place?) {
            book.see('place:${place.name}');
          }
        }
        if (w.generation case final generation?) {
          book.see('biome:${generation.preset.name}');
        }
        for (final parcel in w.parcels) {
          book.see('biome:${parcel.biome.name}');
        }
      }
      for (final order in town.rooms.orders.where((o) => o.complete)) {
        book.see('furnishing:${order.kind}');
      }
    }
    for (final ship in shipments.values) {
      book.see('shipment:${ship.state.name}');
      book.see('good:${ship.good.name}');
    }
    for (final find in frontier) {
      if (find.reportedAt != null || find.claimed) {
        book.see('frontier:${find.kind.name}');
        if (find.expedition case final terrain?) {
          book.see('expedition:${terrain.name}');
        }
        book.see('frontier-state:${find.claimed ? "claimed" : "reported"}');
        if (find.kind == FrontierKind.ruins && ruinRestored(find)) {
          book.see('frontier-state:restored');
        }
      }
    }
    for (final bond in patronBonds.values) {
      book.see('patron:${bond.name}');
    }
  }
}
