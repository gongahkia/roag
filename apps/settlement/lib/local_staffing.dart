part of 'colony.dart';

typedef JobTransfer = ({String homeId, String from, String to});

extension LocalStaffing on Colony {
  bool _vacant(String id) =>
      (kind(id)?.workCapacity ?? 0) > 0 &&
      jobs(id) == 0 &&
      placeAccess(id) != null &&
      construction.orderAt(world.places[id]!) == null &&
      workSourceAvailable(id);

  bool _localWorker(Resident r) =>
      r.active &&
      r.arrived &&
      r.safetyRole == null &&
      !r.sheltered &&
      r.ferryRide == null &&
      !identical(construction.worker, r) &&
      workforce.agreement?.includes(r) != true &&
      connected(r) &&
      homeUsable(r);

  Iterable<Resident> _spareWorkers() sync* {
    final teams = <String, List<Resident>>{};
    for (final person in people.values) {
      final id = person.workId;
      if (id != null &&
          jobs(id) > 1 &&
          kind(id)?.protective == false &&
          _localWorker(person)) {
        (teams[id] ??= []).add(person);
      }
    }
    for (final team in teams.values) {
      if (team.length < 2) continue;
      for (final person in team) {
        if (!person.moving &&
            (person.activity == Activity.working ||
                person.activity == Activity.home ||
                person.activity == Activity.resting)) {
          yield person;
        }
      }
    }
  }

  // keep one local worker at the old site. prefer the shortest walk, then a
  // stable identity so equally close workers don't change after a reload.
  JobTransfer? transferTo(String id) {
    if (!_vacant(id)) return null;
    final target = placeAccess(id)!;
    Resident? best;
    var shortest = double.infinity;
    for (final person in _spareWorkers()) {
      final distance = travelDistance(person.cell, target);
      if (distance < shortest ||
          (distance == shortest &&
              best != null &&
              person.homeId.compareTo(best.homeId) < 0)) {
        best = person;
        shortest = distance;
      }
    }
    return best == null
        ? null
        : (homeId: best.homeId, from: best.workId!, to: id);
  }

  bool transferWorker(JobTransfer offer) {
    final worker = people[offer.homeId];
    if (worker == null ||
        worker.workId != offer.from ||
        !_vacant(offer.to) ||
        !_spareWorkers().contains(worker) ||
        !travelDistance(worker.cell, placeAccess(offer.to)!).isFinite) {
      return false;
    }
    // use the normal trip home and commute. paid time stays with the old site.
    if (worker.activity == Activity.working) goHome(worker);
    worker
      ..workId = offer.to
      ..workProgress = 0
      ..workIssue = Reason.none;
    _countsDirty = true;
    session.revision++;
    onTownNews?.call(
      clock,
      '${worker.name} moved from the ${kind(offer.from)!.label} to the ${kind(offer.to)!.label}.',
    );
    return true;
  }
}
