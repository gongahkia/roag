part of 'colony.dart';

enum WorkforceAssignment {
  roadCrew(
    'Road crew',
    'Construction proceeds 40% faster while both workers are on loan.',
  ),
  harvestCrew(
    'Harvest crew',
    'Farms and kitchens produce 30% more while both workers are on loan.',
  );

  const WorkforceAssignment(this.label, this.benefit);
  final String label, benefit;
}

class WorkforceAgreement {
  const WorkforceAgreement(
    this.assignment,
    this.destination,
    this.until,
    this.members,
  );
  final WorkforceAssignment assignment;
  final String destination;
  final double until;
  final List<String> members;
  bool includes(Resident r) => members.contains(r.homeId);
}

class WorkforceDispatch {
  WorkforceDispatch(this.colony);

  final Colony colony;
  WorkforceAgreement? agreement;
  double nextOffer = 0;

  int get present =>
      agreement?.members
          .where((id) => colony.people[id]?.activity == Activity.awayOnDuty)
          .length ??
      0;
  bool get hasSaveData => agreement != null || nextOffer > colony.clock;

  Iterable<Resident> volunteers() sync* {
    for (final r in colony.people.values) {
      if (r.arrived &&
          !r.moving &&
          r.ferryRide == null &&
          r.safetyRole == null &&
          !identical(colony.construction.worker, r) &&
          r.activity != Activity.awayOnDuty &&
          colony.world.arrivalPaths.contains(r.cell) &&
          colony.route(r.cell, colony.world.arrival) != null) {
        yield r;
      }
    }
  }

  bool accept(WorkforceAssignment assignment, String destination) {
    if (agreement != null || nextOffer > colony.clock) return false;
    final crew = volunteers().take(2).toList();
    if (crew.length < 2) return false;
    agreement = WorkforceAgreement(assignment, destination, colony.clock + 60, [
      for (final person in crew) person.homeId,
    ]);
    nextOffer = colony.clock + Rules.day * 2;
    for (final person in crew) {
      person.destination = null;
      colony.go(person, colony.world.arrival, Activity.regionalDutyTravel);
    }
    return true;
  }

  void decline() {
    if (agreement == null) nextOffer = colony.clock + Rules.day;
  }

  void replan(Resident r) {
    r.replanAfterEdge = false;
    if (agreement?.includes(r) == true &&
        colony.go(r, colony.world.arrival, Activity.regionalDutyTravel)) {
      return;
    }
    colony.goHome(r);
  }

  void tick() {
    final current = agreement;
    if (current == null) return;
    if (colony.clock < current.until &&
        current.members.any((id) => colony.people.containsKey(id))) {
      return;
    }
    agreement = null;
    for (final id in current.members) {
      final r = colony.people[id];
      if (r == null || r.safetyRole != null) continue;
      if (r.route.isNotEmpty) {
        r.route.removeRange(1, r.route.length);
        r.replanAfterEdge = true;
        r.activity = Activity.returning;
      } else {
        colony.goHome(r);
      }
    }
    colony.onTownNews?.call(
      colony.clock,
      'The regional work crew finished its assignment.',
    );
  }

  Map<String, Object?> toJson() => {
    'next': nextOffer,
    if (agreement case final current?)
      'agreement': [
        current.assignment.name,
        current.destination,
        current.until,
        current.members,
      ],
  };

  void restore(Object? data) {
    Never bad() => throw const FormatException('Invalid workforce agreement.');
    final away = colony.people.values.where(
      (r) =>
          r.activity == Activity.regionalDutyTravel ||
          r.activity == Activity.awayOnDuty,
    );
    if (data == null) {
      if (away.isNotEmpty) bad();
      return;
    }
    if (data is! Map) bad();
    final next = data['next'];
    if (next is! num ||
        !next.isFinite ||
        next < 0 ||
        next > colony.clock + 2 * Rules.day) {
      bad();
    }
    nextOffer = next.toDouble();
    final row = data['agreement'];
    if (row == null) {
      if (away.isNotEmpty) bad();
      return;
    }
    if (row is! List || row.length != 4) bad();
    final type = WorkforceAssignment.values
        .where((type) => type.name == row[0])
        .firstOrNull;
    final destination = row[1], until = row[2], members = row[3];
    if (type == null ||
        destination is! String ||
        destination.length > 80 ||
        until is! num ||
        !until.isFinite ||
        until <= colony.clock ||
        until > colony.clock + 60.001 ||
        members is! List ||
        members.length != 2 ||
        members.toSet().length != 2 ||
        members.any((id) => id is! String || id.length > 80) ||
        away.any(
          (person) =>
              !members.contains(person.homeId) ||
              person.safetyRole != null ||
              person.activity == Activity.awayOnDuty && person.moving,
        )) {
      bad();
    }
    agreement = WorkforceAgreement(
      type,
      destination,
      until.toDouble(),
      members.cast<String>(),
    );
  }
}
