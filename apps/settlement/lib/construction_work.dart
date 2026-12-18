part of 'colony.dart';

enum ConstructionCraft {
  building('Builder'),
  roads('Road builder'),
  clearing('Groundskeeper'),
  masonry('Stoneworker'),
  repairs('Mender'),
  moving('Mover');

  const ConstructionCraft(this.label);
  final String label;

  static ConstructionCraft of(ConstructionIntent intent) {
    if (intent.move) return moving;
    return switch (intent.tool) {
      Tool.repair => repairs,
      Tool.clear || Tool.remove || Tool.plant => clearing,
      Tool.bridge || Tool.mountainCut || Tool.retainedPass => masonry,
      final tool when tool.isRoad => roads,
      _ => building,
    };
  }
}

class ConstructionOrder {
  ConstructionOrder(this.intent, this.duration, this.expectedBuilding);

  final ConstructionIntent intent;
  final double duration;
  final String? expectedBuilding;
  double progress = 0;
  bool collected = false;

  double get fraction => progress / duration;
  ConstructionCraft get craft => ConstructionCraft.of(intent);
  String get label =>
      intent.move ? 'Move ${intent.tool.label}' : intent.tool.label;

  bool covers(Cell cell) =>
      intent.cell == cell ||
      intent.move && intent.from == cell ||
      intent.tool == Tool.bridge &&
          cardinalStroke(intent.from!, intent.cell).contains(cell);

  List<Object?> toJson() => [
    intent.tool.name,
    intent.cell.x,
    intent.cell.y,
    intent.price,
    intent.from?.x,
    intent.from?.y,
    intent.prepare,
    intent.move,
    duration,
    progress,
    expectedBuilding,
    if (intent.move) collected,
  ];
}

class ConstructionBoard {
  static const limit = 512;
  ConstructionBoard(this.colony);

  final Colony colony;
  final orders = <ConstructionOrder>[];
  final _experience = <String, Map<ConstructionCraft, int>>{};
  ConstructionOrder? active;
  Resident? worker, _charterWorker;
  double _nextAssignment = 0;
  Landscape? _projected, _projectedBase;

  LandscapeSession get session => colony.session;
  Landscape get world => session.world;
  Resident? get charterWorker => _charterWorker;

  bool get hasSaveData => orders.isNotEmpty || _experience.isNotEmpty;
  String? roleOf(Resident resident) =>
      identical(worker, resident) ? active?.craft.label : null;
  ConstructionOrder? orderAt(Cell cell) =>
      orders.where((order) => order.covers(cell)).firstOrNull;
  String status(ConstructionOrder order) {
    if (identical(active, order)) {
      return worker?.moving == true
          ? 'The crew is on its way.'
          : 'The crew is working at the site.';
    }
    final issue = siteIssue(world, order.intent);
    if (issue != null) return issue;
    final plan = session.evaluateIntent(order.intent, world);
    if (!plan.valid) return plan.message;
    if (!session.unlimited && session.charge(plan.cost) > order.intent.price) {
      return 'The cost changed. Cancel this plan and place it again.';
    }
    return 'Waiting for an available worker.';
  }

  String? siteIssue(Landscape base, ConstructionIntent intent) {
    final access = _access(base, intent);
    if (access == null || intent.move && _moveSource(base, intent) == null) {
      return 'Plan a connected road beside the work site first.';
    }
    return sitingIssue(base, intent);
  }

  Landscape get projectedWorld {
    if (orders.isEmpty) return world;
    if (identical(_projectedBase, world) && _projected != null) {
      return _projected!;
    }
    var next = world;
    for (final order in orders) {
      final plan = session.evaluateIntent(order.intent, next);
      if (plan.after case final after?) next = after;
    }
    _projectedBase = world;
    return _projected = next;
  }

  void begin(Tool tool, Cell start, {bool copying = false}) => session
      .beginStroke(tool, start, copying: copying, planned: projectedWorld);

  bool queueStroke() {
    final stroke = session.stroke;
    session.cancelStroke();
    session.historyError = null;
    if (stroke == null) return false;
    if (!identical(stroke.before, projectedWorld)) {
      session.historyError =
          'The site changed while planning. Try the stroke again.';
      return false;
    }
    return _queue(stroke.intents);
  }

  bool queueMove(Cell from, Cell to) {
    final tool = buildingTool(world.at(from));
    if (tool == null || orderAt(from) != null || orderAt(to) != null) {
      session.historyError =
          'Finish or cancel the existing work at this site first.';
      return false;
    }
    return _queue([ConstructionIntent(tool, to, 0, from: from, move: true)]);
  }

  bool _queue(Iterable<ConstructionIntent> intents) {
    session.historyError = null;
    var base = projectedWorld, total = 0;
    final added = <ConstructionOrder>[];
    for (final intent in intents) {
      if (orders.length + added.length == limit) {
        session.historyError = 'The construction queue is full.';
        break;
      }
      if (orderAt(intent.cell) != null ||
          intent.move && orderAt(intent.from!) != null) {
        session.historyError =
            'Finish or cancel the existing work on this tile first.';
        continue;
      }
      final check = session.evaluateIntent(intent, base);
      if (!check.valid) {
        session.historyError = check.message;
        continue;
      }
      final siting = siteIssue(base, intent);
      if (siting != null) {
        session.historyError = siting;
        continue;
      }
      if (total + intent.price > session.money) {
        session.historyError =
            'There are not enough coins to reserve this work.';
        break;
      }
      total += intent.price;
      final before = base.at(intent.move ? intent.from! : intent.cell);
      added.add(
        ConstructionOrder(intent, _duration(intent, before), before.buildingId),
      );
      base = check.after!;
    }
    if (added.isEmpty) return false;
    orders.addAll(added);
    _projected = base;
    _projectedBase = world;
    session.money -= total;
    session.revision++;
    return true;
  }

  bool cancelAt(Cell cell) {
    final order = orderAt(cell);
    if (order == null) return false;
    _remove(order, refund: true);
    return true;
  }

  void _remove(ConstructionOrder order, {required bool refund}) {
    if (identical(order, active)) _release();
    orders.remove(order);
    if (refund) session.money += order.intent.price;
    _projected = null;
    session.revision++;
  }

  static String? sitingIssue(Landscape world, ConstructionIntent intent) {
    final place = intent.tool.place;
    if (place != Place.forge &&
        place != Place.alchemist &&
        place != Place.windmill) {
      return null;
    }
    final c = intent.cell;
    int close(bool Function(Lot) matches) {
      var count = 0;
      for (var y = -2; y <= 2; y++) {
        final spread = 2 - y.abs();
        for (var x = -spread; x <= spread; x++) {
          final nearby = Cell(c.x + x, c.y + y);
          if (nearby != c &&
              nearby != intent.from &&
              world.contains(nearby) &&
              matches(world.at(nearby))) {
            count++;
          }
        }
      }
      return count;
    }

    if (place == Place.windmill &&
        close(
              (lot) =>
                  lot.scenery == Scenery.oak || lot.terrain == Terrain.rock,
            ) >=
            5) {
      return 'Give the Windmill open ground so its sails catch the wind.';
    }
    if ((place == Place.forge || place == Place.alchemist) &&
        close((lot) => lot.cottage != null) > 0) {
      return 'Leave at least two tiles of space between this workshop and the nearest home.';
    }
    return null;
  }

  static double _duration(ConstructionIntent intent, Lot old) {
    final work = intent.move
        ? 6.0
        : switch (intent.tool) {
            Tool.path => .9,
            Tool.gardenPath || Tool.stoneRoad || Tool.mineTrack => 1.8,
            Tool.remove => old.buildingId != null ? 3.0 : 1.0,
            Tool.clear => old.scenery == Scenery.oak ? 3.5 : 2.5,
            Tool.plant => 2.0,
            Tool.repair => 2.5 + intent.price / 1500,
            Tool.bridge =>
              3.0 +
                  (intent.cell.x - intent.from!.x).abs() +
                  (intent.cell.y - intent.from!.y).abs(),
            Tool.mountainCut || Tool.retainedPass => 5.5,
            final tool
                when tool.housingVariant != null || tool == Tool.cottage =>
              5.0,
            final tool => 4.0 + math.min(10, Rules.cost(tool.name) / 4000),
          };
    return work + (intent.prepare ? 3.0 : 0.0);
  }

  static Cell? _access(Landscape base, ConstructionIntent intent) {
    final roads = base.activePaths;
    Cell? beside(Cell c) => c.neighbours.where(roads.contains).firstOrNull;
    if (intent.tool == Tool.bridge) {
      final from = intent.from!;
      if (roads.contains(from)) return from;
      if (roads.contains(intent.cell)) return intent.cell;
      return beside(from) ?? beside(intent.cell);
    }
    final c = intent.cell;
    if (intent.tool != Tool.remove && roads.contains(c)) return c;
    return beside(c);
  }

  static Cell? _moveSource(Landscape base, ConstructionIntent intent) =>
      intent.from!.neighbours.where(base.activePaths.contains).firstOrNull;

  Cell? _workAccess(ConstructionOrder job) => job.intent.move && !job.collected
      ? _moveSource(world, job.intent)
      : _access(world, job.intent);

  void tick(double dt) {
    if (orders.isEmpty) return;
    final job = active, person = worker;
    if (job == null || person == null) {
      if (colony.clock >= _nextAssignment) {
        _nextAssignment = colony.clock + .5;
        _assign();
      }
      return;
    }
    if (!person.active ||
        person.safetyRole != null ||
        (!identical(person, _charterWorker) &&
            !colony.people.containsKey(person.homeId))) {
      _release();
      return;
    }
    if (person == _charterWorker && person.moving) {
      colony.advanceTravel(person, dt);
    }
    if (person.moving) return;
    final access = _workAccess(job);
    if (access == null ||
        person.cell != access ||
        !world.roadCell(person.cell)) {
      _release();
      return;
    }
    person.activity = Activity.constructing;
    if (job.intent.move && !job.collected) {
      final destination = _access(world, job.intent);
      if (destination == null ||
          colony.route(person.cell, destination) == null) {
        _release();
        return;
      }
      job.collected = true;
      colony.go(person, destination, Activity.constructionTravel);
      return;
    }
    if (session.stroke != null && job.progress >= job.duration - dt) return;

    final practice = _experience[person.homeId]?[job.craft] ?? 0;
    final weatherRate = colony.raining ? .85 : 1.0;
    final trade = colony.kind(person.workId);
    final trained = switch (job.craft) {
      ConstructionCraft.roads || ConstructionCraft.masonry =>
        trade == Place.surveyCamp || trade == Place.mineralWorks,
      ConstructionCraft.clearing =>
        trade == Place.lumberCamp || trade == Place.rangerLodge,
      ConstructionCraft.moving =>
        trade == Place.loadingYard || trade == Place.market,
      _ => trade == Place.workshop || trade == Place.carpenter,
    };
    job.progress = math.min(
      job.duration,
      job.progress +
          dt *
              weatherRate *
              (1 + (trained ? .25 : 0) + practice * .05) *
              (1 + (colony.regionalConstructionHelp?.call() ?? 0)),
    );
    if (job.progress >= job.duration - 1e-9 && session.stroke == null) {
      _finish(job, person);
    }
  }

  void _assign() {
    for (final job in orders) {
      final access = _workAccess(job);
      if (access == null) continue;
      if (!_expected(job)) {
        _remove(job, refund: true);
        colony.onTownNews?.call(
          colony.clock,
          '${job.label} was cancelled after the site changed. The coins were returned.',
        );
        return;
      }
      final plan = session.evaluateIntent(job.intent, world);
      if (!plan.valid ||
          (!session.unlimited &&
              session.charge(plan.cost) > job.intent.price) ||
          siteIssue(world, job.intent) != null ||
          (job.intent.move &&
              !job.collected &&
              colony.route(access, _access(world, job.intent)!) == null)) {
        continue;
      }
      final people = colony.people.values
          .where(
            (r) =>
                r.arrived &&
                r.safetyRole == null &&
                colony.workforce.agreement?.includes(r) != true &&
                !r.moving &&
                world.roadCell(r.cell),
          )
          .toList();
      int distance(Resident resident) =>
          (resident.cell.x - access.x).abs() +
          (resident.cell.y - access.y).abs() -
          (_experience[resident.homeId]?[job.craft] ?? 0);
      people.sort((a, b) {
        final order = distance(a).compareTo(distance(b));
        return order != 0 ? order : a.homeId.compareTo(b.homeId);
      });
      if (!colony.people.values.any((r) => r.arrived && colony.connected(r))) {
        people.add(
          Resident('charter-builder', world.arrival, Activity.waiting)
            ..bodyId = 'plain-v1'
            ..name = 'Charter builder'
            ..arrived = true,
        );
      }
      for (final person in people) {
        if (colony.route(person.cell, access) == null) continue;
        active = job;
        worker = person;
        if (person.homeId == 'charter-builder') _charterWorker = person;
        person
          ..destination = null
          ..constructionTool = job.intent.tool;
        colony.go(person, access, Activity.constructionTravel);
        return;
      }
    }
  }

  bool _expected(ConstructionOrder job) =>
      world
          .at(job.intent.move ? job.intent.from! : job.intent.cell)
          .buildingId ==
      job.expectedBuilding;

  void replan(Resident person) {
    final job = active;
    if (!identical(person, worker) || job == null) {
      person.constructionTool = null;
      colony.goHome(person);
      return;
    }
    final access = _workAccess(job);
    person.replanAfterEdge = false;
    if (access == null ||
        !colony.go(person, access, Activity.constructionTravel)) {
      _release();
    }
  }

  void _release() {
    final person = worker;
    worker = null;
    active = null;
    _charterWorker = null;
    if (person == null) return;
    person.constructionTool = null;
    if (person.homeId == 'charter-builder' ||
        !person.active ||
        person.safetyRole != null) {
      return;
    }
    if (person.moving && person.route.isNotEmpty) {
      person.route.removeRange(1, person.route.length);
      person.replanAfterEdge = true;
      person.activity = Activity.returning;
    } else {
      colony.goHome(person);
    }
  }

  void _finish(ConstructionOrder job, Resident person) {
    final plan = session.evaluateIntent(job.intent, world);
    if (!_expected(job) ||
        !plan.valid ||
        (!session.unlimited && session.charge(plan.cost) > job.intent.price) ||
        siteIssue(world, job.intent) != null ||
        !session.completeIntent(job.intent, plan)) {
      _release();
      return;
    }
    if (person.homeId != 'charter-builder') {
      final skills = _experience.putIfAbsent(person.homeId, () => {});
      skills.update(job.craft, (n) => math.min(8, n + 1), ifAbsent: () => 1);
    }
    final before = colony.world, after = session.world;
    final changed = job.intent.move
        ? [job.intent.from!, job.intent.cell]
        : job.intent.tool == Tool.bridge
        ? cardinalStroke(job.intent.from!, job.intent.cell)
              .where((cell) => !identical(before.at(cell), after.at(cell)))
              .toList()
        : [job.intent.cell];
    final projected =
        identical(job, orders.first) && identical(_projectedBase, before)
        ? _projected
        : null;
    _remove(job, refund: false);
    _projected = projected;
    _projectedBase = after;
    if (!identical(before, after)) colony.reconcile(after);
    colony.onConstructionFinished?.call(job.intent, before, changed);
  }

  Map<String, Object?> toJson() => {
    'orders': orders.map((job) => job.toJson()).toList(),
    if (active != null) 'active': orders.indexOf(active!),
    if (worker != null) 'worker': worker!.homeId,
    if (_charterWorker case final r?)
      'charter': [
        r.cell.x,
        r.cell.y,
        r.x,
        r.y,
        r.segmentSpeed,
        for (final cell in r.route) [cell.x, cell.y],
      ],
    if (_experience.isNotEmpty)
      'experience': {
        for (final entry in _experience.entries)
          if (colony.people.containsKey(entry.key))
            entry.key: {
              for (final skill in entry.value.entries)
                skill.key.name: skill.value,
            },
      },
    if (_nextAssignment > colony.clock) 'next': _nextAssignment,
  };

  void restore(Object? data) {
    if (data == null) return;
    Never bad() =>
        throw const FormatException('Invalid construction checkpoint.');
    Cell cell(Object? x, Object? y) {
      if (x is! int || y is! int || !world.contains(Cell(x, y))) bad();
      return Cell(x, y);
    }

    double value(Object? n, double lower, double upper) {
      if (n is! num || !n.isFinite || n < lower || n > upper) bad();
      return n.toDouble();
    }

    if (data is! Map || data['orders'] is! List) bad();
    final rows = data['orders'] as List;
    if (rows.length > limit) bad();
    for (final row in rows) {
      if (row is! List ||
          (row.length != 11 && row.length != 12) ||
          row[3] is! int ||
          row[3] < 0 ||
          row[3] > 100000 ||
          row[6] is! bool ||
          row[7] is! bool ||
          (row[10] != null && (row[10] is! String || row[10].length > 80))) {
        bad();
      }
      final tool = Tool.values.where((tool) => tool.name == row[0]).firstOrNull;
      final move = row[7] as bool;
      if (tool == null) bad();
      if (row.length == 12 && (!move || row[11] is! bool)) bad();
      final from = move || tool == Tool.bridge ? cell(row[4], row[5]) : null;
      final target = cell(row[1], row[2]);
      if (from == target ||
          tool == Tool.bridge &&
              (from!.x != target.x && from.y != target.y ||
                  (from.x - target.x).abs() + (from.y - target.y).abs() > 7)) {
        bad();
      }
      final duration = value(row[8], .1, 40);
      orders.add(
        ConstructionOrder(
            ConstructionIntent(
              tool,
              target,
              row[3],
              from: from,
              prepare: row[6],
              move: move,
            ),
            duration,
            row[10] as String?,
          )
          ..progress = value(row[9], 0, duration)
          ..collected = row.length == 12 && row[11] as bool,
      );
    }
    if (data['next'] != null) {
      _nextAssignment = value(data['next'], 0, colony.clock + .51);
    }
    if (data['experience'] case final Map skills) {
      for (final entry in skills.entries) {
        if (entry.value is! Map || !colony.people.containsKey(entry.key)) bad();
        final levels = <ConstructionCraft, int>{};
        for (final skill in (entry.value as Map).entries) {
          final craft = ConstructionCraft.values
              .where((c) => c.name == skill.key)
              .firstOrNull;
          if (craft == null ||
              skill.value is! int ||
              skill.value < 1 ||
              skill.value > 8) {
            bad();
          }
          levels[craft] = skill.value;
        }
        _experience[entry.key as String] = levels;
      }
    }
    if (data['active'] == null) {
      if (data['worker'] != null || data['charter'] != null) bad();
      return;
    }
    final index = data['active'], id = data['worker'];
    if (index is! int || index < 0 || index >= orders.length || id is! String) {
      bad();
    }
    active = orders[index];
    if (id == 'charter-builder') {
      final row = data['charter'];
      if (row is! List ||
          row.length < 5 ||
          row.length > world.lots.length + 5) {
        bad();
      }
      final from = cell(row[0], row[1]);
      final person = Resident(id, from, Activity.constructing)
        ..bodyId = 'plain-v1'
        ..name = 'Charter builder'
        ..arrived = true
        ..x = value(row[2], from.x - .5, from.x + 1.5)
        ..y = value(row[3], from.y - .5, from.y + 1.5)
        ..segmentSpeed = value(row[4], 0, 20);
      var previous = from;
      for (final edge in row.skip(5)) {
        if (edge is! List || edge.length != 2) bad();
        final next = cell(edge[0], edge[1]);
        if (!world.roadStep(previous, next)) bad();
        person.route.add(next);
        previous = next;
      }
      if (person.moving) person.activity = Activity.constructionTravel;
      _charterWorker = worker = person;
    } else {
      worker = colony.people[id];
      if (worker == null ||
          ![
            Activity.constructing,
            Activity.constructionTravel,
            Activity.settling,
          ].contains(worker!.activity)) {
        bad();
      }
    }
    worker!.constructionTool = active!.intent.tool;
  }
}
