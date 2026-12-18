part of 'colony.dart';

enum VisitorRole {
  merchant('Travelling merchant', 'Mira Pack', 'merchant-body-v1'),
  storyteller('Wandering storyteller', 'Orin Reed', 'storyteller-body-v1'),
  guide('Visiting guide', 'Neri Vale', 'guide-body-v1'),
  librarian('Visiting librarian', 'Vela Wick', 'librarian-body-v1'),
  musician('Visiting musician', 'Senn Brass', 'musician-body-v1');

  final String label, personName, body;
  const VisitorRole(this.label, this.personName, this.body);
  bool get hosts => this != merchant;
  bool get supportsEncore => this == storyteller || this == musician;
  bool visits(Place? place) => switch (this) {
    merchant => place == Place.market,
    storyteller =>
      place == Place.green ||
          place == Place.hall ||
          place == Place.commons ||
          place == Place.councilHouse ||
          place == Place.fountainSquare ||
          place == Place.ruinCourt,
    guide => place == Place.gatePlaza,
    librarian => place == Place.readingRoom,
    musician => place == Place.musicHall,
  };
  String get activity => switch (this) {
    merchant => 'Trading with the Market',
    storyteller => 'Telling a story',
    guide => 'Sharing the local trails',
    librarian => 'Holding a public reading',
    musician => 'Playing a concert',
  };
}

class Visit {
  final String id;
  final VisitorRole role;
  final Resident actor;
  final Cell entry;
  final double starts;
  String venue;
  bool leaving = false, completed = false, encore = false;
  double progress = 0, restProgress = 0;
  String? inn;
  bool restAttempted = false, rested = false;
  bool longJourney = false, waitingForDawn = false;
  bool restedJourney = false;
  String? overnightInn;
  String? freight;
  bool get seaFreight => freight != null && venue.startsWith('cargoWharf-');
  double get serviceSeconds => role == VisitorRole.merchant
      ? 6
      : encore
      ? 24
      : 18;
  bool exporting = false;
  final Map<String, double> attendees = {};
  final Set<String> awarded = {};
  Visit(this.id, this.role, this.venue, this.starts, this.entry)
    : actor = Resident(id, entry, Activity.waiting) {
    actor
      ..bodyId = role.body
      ..name = role.personName
      ..palette = switch (role) {
        VisitorRole.merchant || VisitorRole.guide => 2,
        VisitorRole.librarian => 1,
        _ => 3,
      }
      ..trait = role == VisitorRole.merchant ? Trait.brisk : Trait.sociable
      ..arrived = true;
  }
  bool get hosting =>
      role.hosts && !leaving && actor.activity == Activity.socialising;
  String get state => overnightInn != null
      ? actor.moving
            ? 'Walking to the Inn for the night'
            : 'Staying at the Inn until dawn'
      : waitingForDawn
      ? 'Waiting for dawn by the road'
      : freight != null
      ? leaving
            ? 'Regional caravan · leaving by road'
            : actor.activity == Activity.socialising
            ? exporting
                  ? 'Collecting regional cargo'
                  : 'Delivering regional cargo'
            : seaFreight
            ? 'Ship cargo · waiting for Cargo Wharf access'
            : 'Regional caravan · waiting for Market access'
      : inn != null && !rested
      ? actor.activity == Activity.socialising
            ? 'Resting at the Inn'
            : actor.moving
            ? 'Walking to the Inn'
            : 'Waiting for Inn service or access'
      : leaving
      ? actor.route.isNotEmpty
            ? 'Leaving by the road'
            : 'Waiting for a way home'
      : actor.activity == Activity.socialising
      ? role.activity
      : actor.route.isNotEmpty
      ? 'Walking to the venue'
      : 'Waiting for access or space';
}

class VisitMemory {
  final String visit, venue;
  final String? name;
  final VisitorRole role;
  final double at;
  final int reward, attendees;
  VisitMemory(
    this.visit,
    this.role,
    this.venue,
    this.at,
    this.reward,
    this.attendees, {
    this.name,
  });
  Map<String, Object> toJson() => {
    'visit': visit,
    'role': role.name,
    'venue': venue,
    'at': at,
    'reward': reward,
    'attendees': attendees,
    'name': ?name,
  };
}

extension LivingVisitors on Colony {
  String _visitorName(String id, VisitorRole role, {bool expanded = true}) =>
      ResidentIdentity.variedName(
        '${world.seed}:$id:${role.name}',
        expanded: expanded,
      );

  bool _visitorNameMatches(Object? name, String id, VisitorRole role) {
    if (name is! String || !ResidentIdentity.validName(name)) return false;
    final parts = name.split(' ');
    final surname = int.tryParse(parts.last) != null && parts.length > 1
        ? parts[parts.length - 2]
        : parts.last;
    return [
      _visitorName(id, role),
      _visitorName(id, role, expanded: false),
      role.personName,
    ].any((expected) => expected.split(' ').last == surname);
  }

  void _nameVisitor(Visit visit) {
    if (households.enabled) {
      visit.actor.name = ResidentIdentity.reserveName(
        visit.id,
        _visitorName(visit.id, visit.role),
        {...livingNames, ...?neighbourNames?.call()},
      );
    }
  }

  String? startFreight(
    String shipment,
    String venue, {
    required bool exporting,
    Cell? entry,
  }) {
    if (visits.length >= 4 ||
        ![Place.market, Place.cargoWharf].contains(kind(venue)) ||
        visits.values.any((v) => v.freight == shipment)) {
      return null;
    }
    final visit =
        Visit(
            'visit-${nextVisitId++}',
            VisitorRole.merchant,
            venue,
            clock,
            entry ?? world.arrival,
          )
          ..freight = shipment
          ..exporting = exporting;
    _nameVisitor(visit);
    visit.actor.destination = venue;
    visits[visit.id] = visit;
    plan(visit.actor);
    return visit.id;
  }

  void retireFreight(String shipment) {
    for (final v in visits.values.where((v) => v.freight == shipment)) {
      v.leaving = true;
      if (v.actor.moving) {
        if (v.actor.route.length > 1) {
          v.actor.route.removeRange(1, v.actor.route.length);
        }
        v.actor.replanAfterEdge = true;
      } else {
        plan(v.actor);
      }
    }
  }

  void _freightExit(Visit v) {
    if (visits.remove(v.id) != null) {
      onFreightExit?.call(v.freight!, v.exporting, v.completed);
    }
  }

  void _planFreight(Visit v) {
    final r = v.actor;
    r.replanAfterEdge = false;
    if (!_visitorVenue(v)) v.leaving = true;
    if (v.leaving) {
      r.destination = null;
      if (r.cell == v.entry &&
          world.roadCell(v.entry) &&
          (r.x - r.cell.x - .5).abs() + (r.y - r.cell.y - .5).abs() < .01) {
        _freightExit(v);
        return;
      }
      if (go(r, v.entry, Activity.returning)) return;
    } else {
      r.destination = v.venue;
      final access = placeAccess(v.venue);
      if (access != null && go(r, access, Activity.socialTravel)) return;
    }
    r.route.clear();
    r.activity = Activity.waiting;
    r.timer = Rules.searchInterval;
  }

  bool _visitorVenue(Visit v) => v.seaFreight
      ? kind(v.venue) == Place.cargoWharf
      : v.role.visits(kind(v.venue));

  bool get canReceiveVisitor =>
      (arrivalAvailable?.call() ?? true) &&
      visits.length < 4 &&
      visits.values.where((v) => v.freight == null).length < 2 &&
      phase != 'Night';

  bool hasVisitor(VisitorRole role) =>
      visits.values.any((v) => v.freight == null && v.role == role);

  void _visitorBoundary() {
    if (clock + 1e-9 < nextVisitorAt) return;
    nextVisitorAt = clock + 15;
    if (!canReceiveVisitor) return;
    final options = <(VisitorRole, String)>[];
    for (final role in VisitorRole.values) {
      if ((visitorCooldown[role] ?? 0) > clock || hasVisitor(role)) {
        continue;
      }
      for (final p in venues) {
        final place = kind(p.key);
        final suitable = role.visits(place) && (role.hosts || staffed(p.key));
        final access = placeAccess(p.key);
        if (!suitable || access == null) {
          continue;
        }
        if (route(visitorEntry, access) == null) continue;
        // Covered storytelling and summer Parks receive one extra eligible ticket.
        options.add((role, p.key));
        if (role == VisitorRole.storyteller &&
            (climate.covered(clock) && place == Place.hall ||
                season == Season.summer && place?.eveningGathering == true)) {
          options.add((role, p.key));
        }
        if (role == VisitorRole.merchant && weather == WeatherKind.clear) {
          options.add((role, p.key));
        }
      }
    }
    if (options.isEmpty) return;
    visitorRng = visitorRng * 48271 % 2147483647;
    final chosen = options[visitorRng % options.length];
    final v = Visit(
      'visit-${nextVisitId++}',
      chosen.$1,
      chosen.$2,
      clock,
      visitorEntry,
    );
    _nameVisitor(v);
    visits[v.id] = v;
    visitorCooldown[v.role] =
        clock +
        Rules.day *
            (visitorInterval?.call() ?? 1) *
            ((societyMechanics?.call() ?? false) && society.initialised
                ? (1 +
                          (50 - society.satisfaction) / 500 +
                          society.anxiety / 1000)
                      .clamp(.9, 1.15)
                : 1);
    plan(v.actor);
  }

  void _planVisitor(Visit v) {
    if (v.overnightInn != null || v.waitingForDawn) return;
    if (v.freight != null) {
      _planFreight(v);
      return;
    }
    final r = v.actor;
    r.replanAfterEdge = false;
    if (!_visitorVenue(v) || clock - v.starts > Rules.day) v.leaving = true;
    if (v.completed && !v.restAttempted) {
      v.restAttempted = true;
      final inns = places(Place.inn)
          .where(
            (p) =>
                jobs(p.key) > 0 &&
                placeAccess(p.key) != null &&
                occupancy(p.key) < capacity(p.key),
          )
          .toList();
      inns.sort(
        (a, b) => travelDistance(
          r.cell,
          placeAccess(a.key)!,
        ).compareTo(travelDistance(r.cell, placeAccess(b.key)!)),
      );
      v.inn = inns
          .where((p) => travelDistance(r.cell, placeAccess(p.key)!).isFinite)
          .firstOrNull
          ?.key;
    }
    if (v.inn != null && !v.rested) {
      final access = placeAccess(v.inn);
      if (clock - v.starts <= Rules.day &&
          kind(v.inn) == Place.inn &&
          jobs(v.inn!) > 0 &&
          access != null) {
        r.destination = v.inn;
        if (go(r, access, Activity.socialTravel)) return;
      }
      v.inn = null;
    }
    if (v.leaving) {
      r.destination = null;
      if (r.cell == v.entry &&
          world.roadCell(v.entry) &&
          (r.x - r.cell.x - .5).abs() + (r.y - r.cell.y - .5).abs() < .01) {
        visits.remove(v.id);
        return;
      }
      if (go(r, v.entry, Activity.returning)) return;
    } else {
      final access = placeAccess(v.venue);
      r.destination = v.venue;
      if (access != null && go(r, access, Activity.socialTravel)) return;
    }
    r.route.clear();
    r.activity = Activity.waiting;
    r.timer = Rules.searchInterval;
  }

  void _visitorReached(Visit v) {
    final r = v.actor;
    if (v.overnightInn != null) {
      r.activity = Activity.waiting;
      return;
    }
    v.longJourney = false;
    v.restedJourney = false;
    if (v.freight != null &&
        v.leaving &&
        r.cell == v.entry &&
        world.roadCell(v.entry)) {
      _freightExit(v);
      return;
    }
    if (v.inn != null && !v.rested) {
      if (placeAccess(v.inn) == r.cell &&
          staffed(v.inn) &&
          occupancy(v.inn!) < capacity(v.inn)) {
        r.activity = Activity.socialising;
        r.destination = v.inn;
        _countsDirty = true;
      } else {
        r.activity = Activity.waiting;
        r.timer = 3;
      }
      return;
    }
    if (v.leaving && r.cell == v.entry && world.roadCell(v.entry)) {
      visits.remove(v.id);
      return;
    }
    if (!v.leaving &&
        _visitorVenue(v) &&
        (v.role != VisitorRole.merchant || staffed(v.venue)) &&
        placeAccess(v.venue) == r.cell &&
        occupancy(v.venue) < capacity(v.venue)) {
      r.activity = Activity.socialising;
      r.say(switch (v.role) {
        VisitorRole.merchant => Reason.visitorTrading,
        VisitorRole.storyteller => Reason.visitorTelling,
        _ => Reason.visitorHosting,
      });
      r.destination = v.venue;
      _countsDirty = true;
    } else {
      r.activity = Activity.waiting;
      r.timer = Rules.searchInterval;
    }
  }

  void _reconcileVisitors() {
    for (final v in visits.values.toList()) {
      final r = v.actor;
      if (v.overnightInn != null &&
          (r.moving ||
              !_openForOvernight(v.overnightInn!) ||
              placeAccess(v.overnightInn) != r.cell)) {
        v.overnightInn = null;
      }
      v.waitingForDawn = false;
      if (r.ferryRide != null) {
        if (kind(v.venue) == null) v.leaving = true;
        if (r.route.length > 1) r.route.removeRange(1, r.route.length);
        r.replanAfterEdge = true;
        continue;
      }
      final currentVenue = v.inn != null && !v.rested ? v.inn : v.venue;
      if (!v.completed && !_visitorVenue(v) ||
          placeAccess(currentVenue) != r.cell &&
              r.activity == Activity.socialising) {
        // A moved venue can be reached again; a removed venue ends the visit.
        if (kind(v.venue) == null) v.leaving = true;
        r.activity = Activity.waiting;
      }
      if (r.route.isNotEmpty) {
        if (world.roadStep(r.cell, r.route.first)) {
          r.route.removeRange(1, r.route.length);
          r.replanAfterEdge = true;
          continue;
        }
        // Retrace only the unfinished part of the removed edge to its near side.
        r.route.clear();
        r.segmentSpeed = 0;
        if (world.roadCell(r.cell)) {
          r.settleTarget = r.cell;
          r.activity = Activity.settling;
        } else {
          r.activity = Activity.waiting;
        }
      }
      if (!r.moving) plan(r);
    }
  }

  bool _darkCrossing(Cell from, Cell to) {
    final approach = world.at(from), next = world.at(to);
    final west = Cell(to.x - 1, to.y);
    final gate = world.contains(west) ? world.at(west).place : null;
    // a traveller already on the bridge can finish crossing after nightfall.
    final needsLight = next.bridge != null
        ? approach.bridge == null
        : gate == Place.frontierGate ||
              gate == Place.wideFrontierGate ||
              world.pathNeighbours(to, ferries: false).length > 2;
    return needsLight &&
        next.road != RoadKind.lantern &&
        !roadTravel.lit(world, to);
  }

  bool _openForOvernight(String id) =>
      kind(id) == Place.inn && jobs(id) > 0 && placeAccess(id) != null;

  bool _holdAtNight(Visit v, Cell target) {
    final r = v.actor;
    if (!v.longJourney ||
        v.overnightInn != null ||
        !world.physicalRoadStep(r.cell, target) ||
        !_darkCrossing(r.cell, target)) {
      return false;
    }
    List<Cell>? shortest;
    for (final entry in places(Place.inn)) {
      final id = entry.key, building = entry.value;
      if ((building.x - r.cell.x).abs() + (building.y - r.cell.y).abs() > 9 ||
          !_openForOvernight(id) ||
          occupancy(id) +
                  visits.values
                      .where((guest) => guest.overnightInn == id)
                      .length >=
              capacity(id)) {
        continue;
      }
      final path = route(r.cell, placeAccess(id)!);
      if (path == null ||
          path.length > 9 ||
          path.length >= (shortest?.length ?? 10)) {
        continue;
      }
      var safe = true;
      for (var i = 1; i < path.length; i++) {
        if (!world.physicalRoadStep(path[i - 1], path[i]) ||
            _darkCrossing(path[i - 1], path[i])) {
          safe = false;
          break;
        }
      }
      if (safe) {
        shortest = path;
        v.overnightInn = id;
      }
    }
    if (shortest == null) {
      v.waitingForDawn = true;
    } else {
      r.route
        ..clear()
        ..addAll(shortest.skip(1));
      r.replanAfterEdge = false;
      r.activity = r.route.isEmpty ? Activity.waiting : Activity.socialTravel;
    }
    return true;
  }

  void _updateVisitors(double dt) {
    for (final v in visits.values.toList()) {
      final r = v.actor;
      if (r.ferryRide != null) continue;
      final night = timeOfDay >= cycle.nightStart;
      if (v.waitingForDawn) {
        if (night &&
            r.route.isNotEmpty &&
            world.physicalRoadStep(r.cell, r.route.first) &&
            _darkCrossing(r.cell, r.route.first)) {
          continue;
        }
        v.waitingForDawn = false;
      }
      if (v.overnightInn != null && !r.moving) {
        final lodging = _openForOvernight(v.overnightInn!);
        if (night && lodging) continue;
        v.restedJourney = lodging;
        v.overnightInn = null;
        plan(r);
        continue;
      }
      final wasActive = r.activity == Activity.socialising;
      if (r.moving) {
        if (r.route.length >= Rules.nightJourneyLength) v.longJourney = true;
        advanceTravel(r, dt);
      }
      if (!visits.containsKey(v.id) ||
          r.moving ||
          v.waitingForDawn ||
          v.overnightInn != null) {
        continue;
      }
      if (v.freight != null) {
        if (r.activity == Activity.socialising) {
          if (v.leaving ||
              !_visitorVenue(v) ||
              placeAccess(v.venue) != r.cell ||
              !staffed(v.venue)) {
            r.activity = Activity.waiting;
            r.timer = 0;
            plan(r);
          } else if (wasActive) {
            v.progress = math.min(
              2,
              v.progress + dt * freightServiceRate(v.venue),
            );
            if (v.progress >= 2 - 1e-9 && !v.completed) {
              v.completed = true;
              v.leaving = true;
              session.condition(v.venue).uses++;
              onFreightServed?.call(v.freight!, v.exporting);
              plan(r);
            }
          }
        } else {
          r.timer -= dt;
          if (r.timer <= 0) {
            r.timer = Rules.searchInterval;
            plan(r);
          }
        }
        continue;
      }
      if (r.activity == Activity.socialising) {
        if (v.inn != null && !v.rested) {
          if (placeAccess(v.inn) != r.cell || !staffed(v.inn)) {
            if (placeAccess(v.inn) == null) v.inn = null;
            r.activity = Activity.waiting;
            r.timer = 0;
            plan(r);
            continue;
          }
          if (!wasActive) continue;
          v.restProgress = math.min(6, v.restProgress + dt);
          if (v.restProgress >= 6 - 1e-9) {
            v.rested = true;
            r.activity = Activity.waiting;
            session.condition(v.inn!).uses++;
            visitorCooldown[v.role] = math.max(
              clock + 30,
              (visitorCooldown[v.role] ?? clock) - 30,
            );
            plan(r);
          }
          continue;
        }

        // A departure can wait several ticks for route planning. Service
        // ends when the visit is recorded, even if the guest is still here.
        if (v.completed) {
          plan(r);
          continue;
        }
        if (!_visitorVenue(v) ||
            placeAccess(v.venue) != r.cell ||
            v.role == VisitorRole.merchant && !staffed(v.venue)) {
          r.activity = Activity.waiting;
          r.timer = 0;
          plan(r);
          continue;
        }
        if (!wasActive) continue;
        v.progress += dt;
        if (v.progress + 1e-9 >= v.serviceSeconds) {
          v.completed = true;
          final reward = v.role == VisitorRole.merchant
              ? _earn(2000, visitor: true)
              : 0;
          visitHistory.add(
            VisitMemory(
              v.id,
              v.role,
              v.venue,
              clock,
              reward,
              v.awarded.length,
              name: v.actor.name == v.role.personName ? null : v.actor.name,
            ),
          );
          if (visitHistory.length > 24) {
            // A stranded guest still needs their receipt on reload.
            visitHistory.removeAt(
              visitHistory.indexWhere((h) => !visits.containsKey(h.visit)),
            );
          }
          guestCompletions.update(v.role.name, (n) => n + 1, ifAbsent: () => 1);
          v.leaving = true;
          r.say(Reason.visitorLeaving);
          plan(r);
        }
      } else if (!r.moving) {
        r.timer -= dt;
        if (r.timer <= 0) {
          r.timer = Rules.searchInterval;
          plan(r);
        }
      }
    }
  }

  void _attendGuest(Resident r, double dt) {
    for (final v in visits.values) {
      if (!v.hosting ||
          r.destination != v.venue ||
          r.cell != v.actor.cell ||
          v.awarded.contains(r.homeId)) {
        continue;
      }
      final attended = (v.attendees[r.homeId] ?? 0) + dt;
      v.attendees[r.homeId] = attended;
      if (attended + 1e-9 >= 4) {
        v.awarded.add(r.homeId);
        r.visitorBenefitUntil = clock + 75;
        r.say(Reason.socialDone);
      }
    }
  }

  bool canEncore(String? id) {
    final v = visits[id];
    return v != null &&
        v.role.supportsEncore &&
        !v.leaving &&
        !v.encore &&
        v.actor.activity == Activity.socialising &&
        session.money >= 2000;
  }

  bool encore(String id) {
    if (!canEncore(id)) return false;
    visits[id]!.encore = true;
    session.money -= 2000;
    visitorSpent += 2000;
    return true;
  }

  String visitorStory(Visit v) {
    if (v.freight != null) {
      if (v.seaFreight) {
        return 'Sea freight ${v.freight} · ${v.state}. A working handler must serve the cargo before it can depart or be counted as delivered.';
      }
      return 'Regional shipment ${v.freight}. ${v.exporting ? 'I collect reserved goods from this staffed Market, then leave by the arrival road.' : 'I have to reach this staffed Market and finish unloading before the goods count as delivered.'} ${freightServiceRate(v.venue) > 1 ? 'The nearby crew is helping handle cargo. ' : ''}${v.state}.';
    }
    if (v.inn != null && !v.rested) {
      return 'Our main visit is complete. I am following the roads to a staffed Inn, then resting six seconds before departure. A completed rest brings my next opportunity 30 seconds closer.';
    }
    final familiar =
        (guestCompletions[v.role.name] ?? 0) > (v.completed ? 1 : 0);
    final returnLine = familiar
        ? 'I remember my earlier visit. It is good to return. '
        : 'This is my first stop here. ';
    if (v.leaving) {
      return '$returnLine${v.completed ? 'Our visit is complete.' : 'The venue is unavailable.'} I will follow the roads back out when there is a safe route.';
    }
    if (v.role == VisitorRole.merchant) {
      return '${returnLine}A working Market brought me here. Six seconds trading with its vendor earns the town 2 coins, once. ${v.state}.';
    }
    final invitation = switch (v.role) {
      VisitorRole.guide =>
        'Meet me at the Gate Plaza to hear about the trails.',
      VisitorRole.librarian => 'Come to the Reading Room for a public reading.',
      VisitorRole.musician => 'I am playing at the Music Hall.',
      _ => 'A communal place makes a good stop for a story.',
    };
    return '$returnLine$invitation Listeners who stay four seconds receive a small mood benefit. ${v.state}.';
  }

  Map<String, Object> visitorsJson() => {
    'version': 1,
    'rng': visitorRng,
    'nextId': nextVisitId,
    'nextAt': nextVisitorAt,
    'earned': visitorEarned,
    'spent': visitorSpent,
    'cooldowns': {for (final e in visitorCooldown.entries) e.key.name: e.value},
    'completions': guestCompletions,
    'history': visitHistory.map((h) => h.toJson()).toList(),
    'active': [
      for (final v in visits.values)
        {
          'id': v.id,
          'role': v.role.name,
          'venue': v.venue,
          'starts': v.starts,
          if (v.entry != world.arrival) 'entry': [v.entry.x, v.entry.y],
          'leaving': v.leaving,
          'completed': v.completed,
          'encore': v.encore,
          'progress': v.progress,
          if (v.freight != null) 'freight': v.freight,
          if (v.freight != null) 'exporting': v.exporting,
          if (v.longJourney) 'longJourney': true,
          if (v.waitingForDawn) 'waitingForDawn': true,
          if (v.restedJourney) 'restedJourney': true,
          if (v.overnightInn != null) 'overnightInn': v.overnightInn,
          'inn': v.inn,
          'restAttempted': v.restAttempted,
          'rested': v.rested,
          'restProgress': v.restProgress,
          'attendees': v.attendees,
          'awarded': v.awarded.toList(),
          'actor': _personJson(v.actor),
        },
    ],
  };

  void restoreVisitors(
    dynamic d, {
    required Set<String> interruptedAtStop,
    void Function()? onRecovery,
  }) {
    Never bad() => throw const FormatException('Invalid visitor checkpoint.');
    double numAt(Map m, String k, double lo, double hi) {
      final n = m[k];
      if (n is! num || !n.isFinite || n < lo || n > hi) bad();
      return n.toDouble();
    }

    int intAt(Map m, String k, int lo, int hi) {
      final n = m[k];
      if (n is! int || n < lo || n > hi) bad();
      return n;
    }

    bool flag(Map m, String k) {
      final v = m[k];
      if (v is! bool) bad();
      return v;
    }

    String id(dynamic v) {
      if (v is! String || !RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(v)) bad();
      return v;
    }

    VisitorRole role(dynamic v) =>
        VisitorRole.values.firstWhere((r) => r.name == v, orElse: bad);
    Cell cell(dynamic v) {
      if (v is! List || v.length != 2 || v[0] is! int || v[1] is! int) bad();
      final c = Cell(v[0], v[1]);
      if (!world.contains(c)) bad();
      return c;
    }

    if (d is! Map || d['version'] != 1) bad();
    visitorRng = intAt(d, 'rng', 1, 2147483646);
    nextVisitId = intAt(d, 'nextId', 1, 1000000000);
    nextVisitorAt = numAt(d, 'nextAt', 0, 1e12);
    visitorEarned = intAt(d, 'earned', 0, 1000000000000);
    visitorSpent = intAt(d, 'spent', 0, 1000000000000);
    if (d['cooldowns'] is! Map ||
        d['cooldowns'].length > VisitorRole.values.length ||
        d['completions'] is! Map ||
        d['completions'].length > VisitorRole.values.length) {
      bad();
    }
    for (final e in (d['cooldowns'] as Map).entries) {
      visitorCooldown[role(e.key)] = numAt(d['cooldowns'], e.key, 0, 1e12);
    }
    for (final e in (d['completions'] as Map).entries) {
      role(e.key);
      guestCompletions[e.key] = intAt(d['completions'], e.key, 0, 1000000000);
    }
    final history = d['history'], active = d['active'];
    if (history is! List ||
        history.length > 24 ||
        active is! List ||
        active.length > 4) {
      bad();
    }
    final historyIds = <String>{};
    for (final h in history) {
      if (h is! Map) bad();
      final vid = id(h['visit']);
      final name = h['name'];
      if (!historyIds.add(vid) ||
          name != null && !_visitorNameMatches(name, vid, role(h['role']))) {
        bad();
      }
      visitHistory.add(
        VisitMemory(
          vid,
          role(h['role']),
          id(h['venue']),
          numAt(h, 'at', 0, clock),
          intAt(h, 'reward', 0, 2000),
          intAt(h, 'attendees', 0, 20000),
          name: name as String?,
        ),
      );
    }
    final roles = <VisitorRole>{};
    for (final row in active) {
      if (row is! Map || row['actor'] is! Map) bad();
      final vid = id(row['id']), type = role(row['role']);
      final freight = row['freight'];
      if (freight != null &&
          (freight is! String ||
              !RegExp(r'^shipment-[1-9][0-9]*$').hasMatch(freight) ||
              type != VisitorRole.merchant ||
              row['exporting'] is! bool)) {
        bad();
      }
      final serial = int.tryParse(vid.replaceFirst('visit-', ''));
      if (serial == null ||
          vid != 'visit-$serial' ||
          serial < 1 ||
          serial >= nextVisitId ||
          visits.containsKey(vid) ||
          freight == null && !roles.add(type)) {
        bad();
      }
      final v = Visit(
        vid,
        type,
        id(row['venue']),
        numAt(row, 'starts', 0, clock),
        row['entry'] == null ? world.arrival : cell(row['entry']),
      );
      final sea = freight != null && v.venue.startsWith('cargoWharf-');
      if ((!sea ||
              world.generation?.preset != EnvironmentPreset.saltCoast ||
              !world.at(v.entry).terrain.roadAllowed) &&
          v.entry != world.arrival &&
          (v.entry != const Cell(1, 15) ||
              freight == null &&
                  world.generation?.preset != EnvironmentPreset.caverns)) {
        bad();
      }
      v
        ..freight = freight
        ..exporting = freight == null ? false : flag(row, 'exporting')
        ..leaving = flag(row, 'leaving')
        ..completed = flag(row, 'completed')
        ..encore = flag(row, 'encore')
        ..progress = numAt(
          row,
          'progress',
          0,
          24 + Rules.planningCohortTicks * .05 + 1e-9,
        );
      if (v.progress > 24.05 ||
          type == VisitorRole.merchant && v.progress > 6.05) {
        // Older visitors kept counting service until their departure plan
        // ran. Require a matching completion at the right time and venue.
        final extra = v.progress - v.serviceSeconds;
        if (!v.completed ||
            !v.leaving ||
            v.freight != null ||
            extra > Rules.planningCohortTicks * .05 + 1e-9 ||
            !visitHistory.any(
              (h) =>
                  h.visit == vid &&
                  h.venue == v.venue &&
                  h.role == type &&
                  h.at + 1e-6 >= v.starts + v.serviceSeconds &&
                  h.at + extra <= clock + 1e-6,
            )) {
          bad();
        }
        v.progress = v.serviceSeconds;
        onRecovery?.call();
      }
      if (v.completed && !v.leaving ||
          !v.leaving && kind(v.venue) == null ||
          v.encore && !type.supportsEncore) {
        bad();
      }
      v.inn = row['inn'] == null ? null : id(row['inn']);
      v.longJourney =
          row.containsKey('longJourney') && flag(row, 'longJourney');
      v.waitingForDawn =
          row.containsKey('waitingForDawn') && flag(row, 'waitingForDawn');
      v.restedJourney =
          row.containsKey('restedJourney') && flag(row, 'restedJourney');
      v.overnightInn = row['overnightInn'] == null
          ? null
          : id(row['overnightInn']);
      v.restAttempted = row.containsKey('restAttempted')
          ? flag(row, 'restAttempted')
          : false;
      v.rested = row.containsKey('rested') ? flag(row, 'rested') : false;
      v.restProgress = row.containsKey('restProgress')
          ? numAt(row, 'restProgress', 0, 6)
          : 0;
      if (v.inn != null &&
              (!v.completed ||
                  !v.restAttempted ||
                  !v.rested && kind(v.inn) != Place.inn) ||
          v.rested && v.restProgress < 6 - 1e-6) {
        bad();
      }
      final a = row['actor'] as Map, r = v.actor;
      if (a['id'] != vid ||
          a['bodyId'] != type.body ||
          (a['name'] != type.personName &&
              !_visitorNameMatches(a['name'], vid, type)) ||
          a['active'] != true ||
          a['arrived'] != true ||
          a['workId'] != null) {
        bad();
      }
      r
        ..name = a['name'] as String
        ..cell = cell(a['cell'])
        ..x = numAt(a, 'x', world.left.toDouble(), world.right.toDouble())
        ..y = numAt(a, 'y', world.top.toDouble(), world.bottom.toDouble())
        ..timer = numAt(a, 'timer', -1, 10)
        ..palette = intAt(a, 'palette', 0, 3)
        ..trait = Trait.values.firstWhere(
          (t) => t.name == a['trait'],
          orElse: bad,
        )
        ..gardenDay = intAt(a, 'gardenDay', -1, day)
        ..segmentSpeed = numAt(a, 'segmentSpeed', 0, 20)
        ..segmentGarden = flag(a, 'segmentGarden')
        ..replanAfterEdge = flag(a, 'replan');
      r.activity = Activity.values.firstWhere(
        (s) => s.name == a['activity'],
        orElse: bad,
      );
      if (![
        Activity.waiting,
        Activity.socialTravel,
        Activity.socialising,
        Activity.returning,
        Activity.settling,
      ].contains(r.activity)) {
        bad();
      }
      r.ferryRide = a['ferryRide'] == null ? null : id(a['ferryRide']);
      r.destination = a['destination'] == null ? null : id(a['destination']);
      r.settleTarget = a['settle'] == null ? null : cell(a['settle']);
      final path = a['route'];
      if (path is! List || path.length > world.lots.length) bad();
      var prev = r.cell;
      for (final n in path) {
        final c = cell(n);
        if (!world.roadStep(prev, c) && !ferryStepFor(r.ferryRide, prev, c)) {
          bad();
        }
        r.route.add(c);
        prev = c;
      }
      if (v.freight == null && v.completed != historyIds.contains(vid)) {
        // A road cut could outlast the old rolling history. Require a full
        // later ledger and a counted visit. Never invent a receipt or pay again.
        if (!v.completed ||
            !v.restAttempted ||
            v.progress + 1e-9 < v.serviceSeconds ||
            clock - v.starts < Rules.day ||
            r.activity == Activity.socialising ||
            visitHistory.length != 24 ||
            visitHistory.any((h) => h.at < v.starts + v.serviceSeconds) ||
            (guestCompletions[type.name] ?? 0) <=
                visitHistory.where((h) => h.role == type).length) {
          bad();
        }
      }
      // The last tick of an Inn stay used to point the occupancy check
      // back at the main venue before the guest had left the Inn.
      if (v.rested &&
          v.inn != null &&
          v.freight == null &&
          v.completed &&
          v.leaving &&
          r.activity == Activity.socialising &&
          !r.moving &&
          r.destination == v.inn &&
          kind(v.inn) == Place.inn &&
          placeAccess(v.inn) == r.cell) {
        interruptedAtStop.add(vid);
        r.activity = Activity.waiting;
        onRecovery?.call();
      }
      if ((r.x - r.cell.x - .5).abs() + (r.y - r.cell.y - .5).abs() > 1.02 ||
          v.waitingForDawn &&
              (!v.longJourney || r.route.isEmpty || v.overnightInn != null) ||
          v.overnightInn != null &&
              (!v.longJourney ||
                  kind(v.overnightInn) != Place.inn ||
                  r.activity != Activity.socialTravel &&
                      r.activity != Activity.waiting) ||
          r.activity == Activity.settling && r.settleTarget == null ||
          r.activity == Activity.socialising &&
              (r.moving ||
                  placeAccess(v.inn != null && !v.rested ? v.inn : v.venue) !=
                      r.cell ||
                  (v.inn != null && !v.rested
                      ? kind(v.inn) != Place.inn
                      : !_visitorVenue(v))) ||
          !v.leaving && r.destination != v.venue) {
        bad();
      }
      final attendees = row['attendees'], awards = row['awarded'];
      if (attendees is! Map ||
          attendees.length > 20000 ||
          awards is! List ||
          awards.length > attendees.length ||
          awards.toSet().length != awards.length ||
          type == VisitorRole.merchant && attendees.isNotEmpty) {
        bad();
      }
      for (final e in attendees.entries) {
        if (!records.any((p) => p.homeId == e.key)) bad();
        v.attendees[id(e.key)] = numAt(attendees, e.key, 0, 4.05);
      }
      for (final id in awards) {
        if (!v.attendees.containsKey(id) || v.attendees[id]! < 4 - 1e-6) bad();
        v.awarded.add(id);
      }
      visits[vid] = v;
    }
    if (visits.values.any(
      (v) =>
          v.actor.activity == Activity.socialising &&
          occupancy(v.inn != null && !v.rested ? v.inn! : v.venue) >
              capacity(v.inn != null && !v.rested ? v.inn : v.venue),
    )) {
      bad();
    }
  }
}
