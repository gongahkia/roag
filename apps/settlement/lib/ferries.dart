part of 'colony.dart';

class PassengerFerry {
  final String id, a, b;
  final Cell landingA, landingB, roadA, roadB;
  List<Cell> course;
  int side = 0, trips = 0, delivered = 0;
  bool underway = false, paused = false, returning = false;
  double progress = 0, boarding = 0;
  final List<String> passengers = [];
  Landscape? checkedWorld;
  List<Cell>? checkedCourse;
  PassengerFerry(
    this.id,
    this.a,
    this.b,
    this.landingA,
    this.landingB,
    this.roadA,
    this.roadB,
    this.course,
  );
  Cell get fromRoad => side == 0 ? roadA : roadB;
  Cell get toRoad => side == 0 ? roadB : roadA;
  Cell get arrivalRoad => returning ? fromRoad : toRoad;
  List<Cell> get sailingCourse => side == 0 ? course : course.reversed.toList();
  Offset get position {
    final path = sailingCourse;
    final part = progress.clamp(0.0, path.length - 1.0);
    final from = path[part.floor()], to = path[part.ceil()];
    return Offset(
      (from.x + (to.x - from.x) * (part % 1)) * 12,
      (from.y + (to.y - from.y) * (part % 1)) * 12,
    );
  }

  Set<Cell> get occupiedWater {
    final path = sailingCourse;
    return {path[progress.floor()], path[progress.ceil()]};
  }

  Map<String, Object> toJson() => {
    'id': id,
    'a': a,
    'b': b,
    'landingA': [landingA.x, landingA.y],
    'landingB': [landingB.x, landingB.y],
    'roadA': [roadA.x, roadA.y],
    'roadB': [roadB.x, roadB.y],
    'course': [
      for (final c in course) [c.x, c.y],
    ],
    'side': side,
    'trips': trips,
    'delivered': delivered,
    'underway': underway,
    'paused': paused,
    'returning': returning,
    'progress': progress,
    'boarding': boarding,
    'passengers': passengers,
  };
}

extension PassengerFerries on Colony {
  PassengerFerry? ferryById(String? id) =>
      ferries.where((f) => f.id == id).firstOrNull;
  static int distance(Cell a, Cell b) => (a.x - b.x).abs() + (a.y - b.y).abs();
  List<Cell>? waterCourse(Cell start, Cell end) {
    if (!world.navigableWater(start) || !world.navigableWater(end)) return null;
    final previous = <Cell, Cell?>{start: null}, depths = <Cell, int>{start: 0};
    final queue = Queue<Cell>()..add(start);
    while (queue.isNotEmpty && !previous.containsKey(end)) {
      final c = queue.removeFirst();
      if (depths[c]! >= Rules.ferryCourseLimit - 1) continue;
      for (final n in c.neighbours) {
        if (!world.navigableWater(n) || previous.containsKey(n)) continue;
        previous[n] = c;
        depths[n] = depths[c]! + 1;
        queue.add(n);
      }
    }
    if (!previous.containsKey(end)) return null;
    final path = <Cell>[];
    for (Cell? c = end; c != null; c = previous[c]) {
      path.add(c);
    }
    return path.reversed.toList();
  }

  List<Cell>? availableFerryCourse(PassengerFerry f) {
    if (!identical(f.checkedWorld, world)) {
      f.checkedWorld = world;
      f.checkedCourse = waterCourse(f.course.first, f.course.last);
    }
    return f.checkedCourse;
  }

  bool ferryLandingsPresent(PassengerFerry f) =>
      kind(f.a) == Place.ferryLanding &&
      kind(f.b) == Place.ferryLanding &&
      world.places[f.a] == f.landingA &&
      world.places[f.b] == f.landingB &&
      usable(f.a) &&
      usable(f.b) &&
      world.roadCell(f.roadA) &&
      world.roadCell(f.roadB);

  String? ferryConnectionIssue(String? a, String? b) {
    if (session.stroke != null) return 'Finish construction first.';
    if (a == null || b == null || a == b) {
      return 'Choose two different Ferry Landings.';
    }
    if (ferries.length >= Rules.ferryLimit) {
      return 'This town supports up to eight ferry connections.';
    }
    if (kind(a) != Place.ferryLanding || kind(b) != Place.ferryLanding) {
      return 'Both landings must still exist.';
    }
    if (ferries.any((f) => [f.a, f.b].contains(a) || [f.a, f.b].contains(b))) {
      return 'Each landing serves one ferry. Remove its idle connection before changing destinations.';
    }
    final ca = world.places[a]!, cb = world.places[b]!;
    final ra = world.localAccess(ca),
        rb = world.localAccess(cb),
        wa = world.berth(ca),
        wb = world.berth(cb);
    if (ra == null || rb == null || wa == null || wb == null) {
      return 'Each landing needs a local road and a clear water berth.';
    }
    if (distance(ra, rb) <= 1 || wa == wb) {
      return 'Choose distinct banks and berths.';
    }
    if (ferries.any(
      (f) =>
          [f.roadA, f.roadB].contains(ra) ||
          [f.roadA, f.roadB].contains(rb) ||
          [f.course.first, f.course.last].contains(wa) ||
          [f.course.first, f.course.last].contains(wb),
    )) {
      return 'These approaches or berths already serve another ferry.';
    }
    if (waterCourse(wa, wb) == null) {
      return 'Connect the berths through unbridged water, within 128 water steps.';
    }
    return null;
  }

  bool connectFerry(String a, String b) {
    if (ferryConnectionIssue(a, b) != null) return false;
    final ca = world.places[a]!, cb = world.places[b]!;
    ferries.add(
      PassengerFerry(
        'ferry-${nextFerryId++}',
        a,
        b,
        ca,
        cb,
        world.localAccess(ca)!,
        world.localAccess(cb)!,
        waterCourse(world.berth(ca)!, world.berth(cb)!)!,
      ),
    );
    syncFerryGraph(world);
    reconcile(world);
    session.revision++;
    return true;
  }

  bool setFerryPaused(String id, bool paused) {
    final f = ferryById(id);
    if (f == null || f.paused == paused) return false;
    f.paused = paused;
    session.revision++;
    return true;
  }

  bool returnFerry(String id) {
    final f = ferryById(id);
    if (f == null || !f.underway || f.returning) return false;
    f.returning = true;
    f.paused = true;
    session.revision++;
    return true;
  }

  bool removeFerry(String id) {
    final f = ferryById(id);
    if (f == null || f.underway || f.passengers.isNotEmpty) return false;
    ferries.remove(f);
    syncFerryGraph(world);
    reconcile(world);
    session.revision++;
    return true;
  }

  bool syncFerryGraph(Landscape scene) {
    scene.waterOccupied = ferries.isEmpty
        ? null
        : (cell) => ferries.any((f) => f.occupiedWater.contains(cell));
    final links = <Cell, (Cell, double)>{};
    for (final f in ferries) {
      if (scene.places[f.a] != f.landingA ||
          scene.places[f.b] != f.landingB ||
          !scene.roadCell(f.roadA) ||
          !scene.roadCell(f.roadB) ||
          !usable(f.a) ||
          !usable(f.b)) {
        continue;
      }
      // a configured connection remains routable while its boat/crew is delayed;
      // physical boarding and delivery, not graph access, complete a journey.
      final cost =
          Rules.walkSpeed *
          (Rules.ferryBoarding + (f.course.length - 1) / Rules.ferrySpeed);
      links[f.roadA] = (f.roadB, cost);
      links[f.roadB] = (f.roadA, cost);
    }
    final changed = scene.setFerryLinks(links);
    if (changed && identical(scene, world)) {
      navigation.invalidate(
        world,
        raining: raining,
        weatherCost: weather.travel,
        marshCost: marshTravel,
      );
    }
    return changed;
  }

  List<Resident> ferryQueue(PassengerFerry f, {bool other = false}) {
    final from = other ? f.toRoad : f.fromRoad,
        to = other ? f.fromRoad : f.toRoad;
    return actors
        .where(
          (r) =>
              r.active &&
              r.ferryRide == null &&
              r.cell == from &&
              r.route.firstOrNull == to &&
              (r.x - from.x - .5).abs() + (r.y - from.y - .5).abs() < .001,
        )
        .toList()
      ..sort((a, b) => a.homeId.compareTo(b.homeId));
  }

  bool get ferryWeatherHold =>
      weather == WeatherKind.wind || weather == WeatherKind.snow;
  bool ferryStaffed(PassengerFerry f) => workers(f.a) > 0 || workers(f.b) > 0;
  String ferryStatus(PassengerFerry f) {
    if (f.underway) {
      final arrived = f.returning
          ? f.progress <= 0
          : f.progress >= f.course.length - 1;
      if (arrived && !world.roadCell(f.arrivalRoad)) {
        return 'Holding aboard · restore the landing road';
      }
      final path = f.sailingCourse;
      final next = f.returning ? f.progress.ceil() - 1 : f.progress.floor() + 1;
      if (!arrived &&
          next >= 0 &&
          next < path.length &&
          !world.navigableWater(path[next])) {
        return 'Waterway blocked · passengers remain aboard';
      }
      if (f.returning) return 'Returning safely · departures paused';
      return f.passengers.isEmpty
          ? 'Repositioning to collect passengers'
          : 'Sailing · ${f.passengers.length}/2 passengers';
    }
    if (!ferryLandingsPresent(f)) {
      return 'Restore the original landings and their road approaches';
    }
    if (f.paused) return 'Departures paused';
    if (ferryWeatherHold) return 'Wind or snow · departures held';
    if (availableFerryCourse(f) == null) {
      return 'Waterway blocked · clear the channel';
    }
    if (!ferryStaffed(f)) return 'Waiting for an actual dockkeeper';
    return f.boarding > 0
        ? 'Boarding · ${ferryQueue(f).length} waiting'
        : 'Moored · ${ferryQueue(f).length + ferryQueue(f, other: true).length} waiting';
  }

  void updateFerries(double dt) {
    if (ferries.isEmpty) return;
    pruneFerryPassengers();
    if (syncFerryGraph(world)) reconcile(world);
    for (final f in ferries) {
      if (f.underway) {
        final path = f.sailingCourse;
        var travel = dt * Rules.ferrySpeed;
        while (travel > 1e-9 &&
            (f.returning ? f.progress > 0 : f.progress < path.length - 1)) {
          final next = f.returning
              ? f.progress.ceil() - 1
              : f.progress.floor() + 1;
          if (!world.navigableWater(path[next]) ||
              !world.navigableWater(path[f.progress.floor()])) {
            break;
          }
          final step = math.min(travel, (next - f.progress).abs());
          f.progress += f.returning ? -step : step;
          travel -= step;
        }
        final arrived = f.returning
            ? f.progress <= 0
            : f.progress >= path.length - 1;
        if (arrived && world.roadCell(f.arrivalRoad)) {
          for (final id in f.passengers) {
            final r = actor(id);
            if (r == null) continue;
            r.ferryRide = null;
            r.cell = f.arrivalRoad;
            r.x = f.arrivalRoad.x + .5;
            r.y = f.arrivalRoad.y + .5;
            r.route.clear();
            r.segmentSpeed = 0;
            r.segmentGarden = false;
            r.replanAfterEdge = false;
            plan(r);
          }
          f.delivered = math.min(
            1000000000,
            f.delivered + (f.returning ? 0 : f.passengers.length),
          );
          if (!f.returning && f.passengers.isNotEmpty) {
            onPassengerCrossing?.call(f.arrivalRoad);
          }
          f.passengers.clear();
          if (!f.returning) f.side = 1 - f.side;
          f.returning = false;
          f.underway = false;
          f.progress = 0;
          f.boarding = 0;
          f.trips = math.min(1000000000, f.trips + 1);
          _countsDirty = true;
        }
        continue;
      }
      if (f.paused ||
          !ferryLandingsPresent(f) ||
          !ferryStaffed(f) ||
          ferryWeatherHold) {
        f.boarding = 0;
        continue;
      }
      final path = availableFerryCourse(f);
      if (path == null) {
        f.boarding = 0;
        continue;
      }
      final waiting = ferryQueue(f), other = ferryQueue(f, other: true);
      if (waiting.isEmpty && other.isEmpty) {
        f.boarding = 0;
        continue;
      }
      if (waiting.isNotEmpty) {
        f.boarding += dt;
        if (f.boarding + 1e-9 < Rules.ferryBoarding) continue;
        final priority = (ferryWorkPriority?.call() ?? false)
            ? waiting
                  .where((r) => r.activity == Activity.workTravel)
                  .firstOrNull
            : null;
        final boarding = priority == null
            ? waiting
            : [priority, ...waiting.where((r) => r != priority)];
        for (final r in boarding.take(Rules.ferryCapacity)) {
          r.ferryRide = f.id;
          r.segmentSpeed = 0;
          r.segmentGarden = false;
          f.passengers.add(r.homeId);
        }
      }
      f.course = path;
      f.underway = true;
      f.progress = 0;
      f.boarding = 0;
      _countsDirty = true;
    }
  }

  void pruneFerryPassengers() {
    if (ferries.isEmpty) return;
    for (final f in ferries) {
      f.passengers.removeWhere((id) {
        final r = actor(id);
        if (r != null && r.active) return false;
        for (final old in records.where((r) => r.homeId == id)) {
          old.ferryRide = null;
        }
        return true;
      });
    }
  }

  bool ferryStepFor(String? id, Cell from, Cell to) {
    final f = ferryById(id);
    return f != null && f.underway && f.fromRoad == from && f.toRoad == to;
  }

  String ferryDetails(String id) {
    if (kind(id) != Place.ferryLanding) return '';
    final f = ferries.where((f) => f.a == id || f.b == id).firstOrNull;
    return f == null
        ? 'Ferry Landing · pair with another landing in Ferries. One actual dockkeeper at either end runs departures.\n'
        : '${ferryStatus(f)}. ${f.delivered} passengers delivered · ${f.trips} voyages. '
              'Two native-scale passengers per voyage. Waiting and sailing grant no work or service.\n';
  }

  String actorTravelLabel(Resident r) => r.ferryRide != null
      ? 'Aboard a passenger ferry'
      : r.route.isNotEmpty && world.ferryCost(r.cell, r.route.first) != null
      ? 'Waiting at a ferry landing'
      : r.activity.label;

  Map<String, Object> ferriesJson() => {
    'version': 1,
    'nextId': nextFerryId,
    'routes': [for (final f in ferries) f.toJson()],
  };
  void restoreFerries(dynamic raw) {
    if (raw == null) return;
    Never bad() =>
        throw const FormatException('Invalid passenger ferry checkpoint.');
    int integer(dynamic n, int min, int max) {
      if (n is! int || n < min || n > max) bad();
      return n;
    }

    double number(dynamic n, double min, double max) {
      if (n is! num || !n.isFinite || n < min || n > max) bad();
      return n.toDouble();
    }

    Cell cell(dynamic v) {
      if (v is! List || v.length != 2 || v.any((n) => n is! int)) bad();
      final c = Cell(v[0], v[1]);
      if (!world.contains(c)) bad();
      return c;
    }

    if (raw is! Map ||
        raw['version'] != 1 ||
        raw['routes'] is! List ||
        raw['routes'].length > Rules.ferryLimit) {
      bad();
    }
    nextFerryId = integer(raw['nextId'], 1, 1000000000);
    final ids = <String>{},
        landings = <String>{},
        roads = <Cell>{},
        berths = <Cell>{};
    for (final row in raw['routes']) {
      if (row is! Map ||
          row['id'] is! String ||
          !RegExp(r'^ferry-[1-9][0-9]*$').hasMatch(row['id']) ||
          !ids.add(row['id']) ||
          int.parse(row['id'].substring(6)) >= nextFerryId) {
        bad();
      }
      for (final field in ['a', 'b']) {
        final id = row[field];
        if (id is! String ||
            !RegExp(r'^ferryLanding-[1-9][0-9]*$').hasMatch(id) ||
            !landings.add(id) ||
            int.parse(id.substring(13)) >= world.nextCottageId ||
            world.places.containsKey(id) && kind(id) != Place.ferryLanding) {
          bad();
        }
      }
      final a = cell(row['landingA']),
          b = cell(row['landingB']),
          ra = cell(row['roadA']),
          rb = cell(row['roadB']);
      final course = row['course'];
      if (course is! List ||
          course.length < 2 ||
          course.length > Rules.ferryCourseLimit) {
        bad();
      }
      final path = [for (final v in course) cell(v)];
      if (path.toSet().length != path.length ||
          path.any((c) => world.at(c).terrain != Terrain.water) ||
          distance(a, ra) != 1 ||
          distance(b, rb) != 1 ||
          distance(a, path.first) != 1 ||
          distance(b, path.last) != 1 ||
          distance(ra, rb) <= 1 ||
          !roads.add(ra) ||
          !roads.add(rb) ||
          !berths.add(path.first) ||
          !berths.add(path.last)) {
        bad();
      }
      for (var i = 1; i < path.length; i++) {
        if (distance(path[i - 1], path[i]) != 1) bad();
      }
      final f = PassengerFerry(
        row['id'],
        row['a'],
        row['b'],
        a,
        b,
        ra,
        rb,
        path,
      );
      f.side = integer(row['side'], 0, 1);
      f.trips = integer(row['trips'], 0, 1000000000);
      f.delivered = integer(row['delivered'], 0, 1000000000);
      if (row['returning'] is! bool ||
          row['paused'] is! bool ||
          row['underway'] is! bool ||
          row['passengers'] is! List ||
          row['passengers'].length > Rules.ferryCapacity ||
          row['passengers'].any((id) => id is! String) ||
          row['passengers'].toSet().length != row['passengers'].length) {
        bad();
      }
      f.paused = row['paused'];
      f.returning = row['returning'];
      f.underway = row['underway'];
      f.progress = number(row['progress'], 0, path.length - 1.0);
      f.boarding = number(row['boarding'], 0, Rules.ferryBoarding);
      f.passengers.addAll(List<String>.from(row['passengers']));
      if (!f.underway &&
              (f.progress != 0 || f.passengers.isNotEmpty || f.returning) ||
          f.underway && f.boarding != 0) {
        bad();
      }
      ferries.add(f);
    }
    syncFerryGraph(world);
  }

  void validateFerryPassengers() {
    final aboard = <String>{};
    for (final f in ferries) {
      for (final id in f.passengers) {
        final r = actor(id);
        if (!aboard.add(id) ||
            r == null ||
            !r.active ||
            r.ferryRide != f.id ||
            r.cell != f.fromRoad ||
            (r.x - r.cell.x - .5).abs() + (r.y - r.cell.y - .5).abs() > .001 ||
            r.segmentSpeed != 0) {
          throw const FormatException('Invalid ferry passenger.');
        }
      }
    }
    for (final r in [
      ...records,
      ...visits.values.map((v) => v.actor),
      if (incident?.animal != null) incident!.animal!,
    ]) {
      if (r.ferryRide != null && !aboard.contains(r.homeId)) {
        throw const FormatException('Missing ferry manifest.');
      }
    }
  }
}
