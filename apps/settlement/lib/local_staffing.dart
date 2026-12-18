part of 'colony.dart';

extension LocalStaffing on Colony {
  bool _availableLocally(Resident r, Cell? entrance) {
    if (entrance == null ||
        !r.visible ||
        !r.arrived ||
        r.safetyRole != null ||
        r.sheltered ||
        identical(construction.worker, r) ||
        workforce.agreement?.includes(r) == true ||
        !homeUsable(r)) {
      return false;
    }
    final home = world.cottages[r.homeId];
    final lane = home == null ? null : world.access(home);
    if (lane == null) return false;
    // separate villages can each have active roads without a link between them.
    if (world.villageRoots.isEmpty) return true;
    return travelDistance(lane, entrance).isFinite &&
        (lane == r.cell || travelDistance(r.cell, entrance).isFinite);
  }

  // a second name on the roster may be away, displaced or on a building site.
  bool get hasSpareStaff {
    final seen = <String>{};
    for (final person in people.values) {
      final id = person.workId;
      if (id != null &&
          jobs(id) > 1 &&
          kind(id)?.protective == false &&
          _availableLocally(person, placeAccess(id)) &&
          workSourceAvailable(id) &&
          !seen.add(id)) {
        return true;
      }
    }
    return false;
  }

  bool _startShift(Resident r) {
    final source = r.workId;
    if (source != null && r.workProgress == 0) {
      final next = _vacancyFor(r, source);
      if (next != null) {
        r.workId = next;
        _countsDirty = true;
        r.workIssue = Reason.none;
        onTownNews?.call(
          clock,
          '${r.name} left the ${kind(source)!.label} to take a shift at the ${kind(next)!.label}.',
        );
        return true;
      }
    }
    return (clock - r.lastWork >
                (kind(source) == Place.market ? 6 : Rules.workRetryAfter) ||
            clock - r.lastSocial < climate.socialRepeat(clock)) &&
        _assign(r);
  }

  // cover a vacancy between shifts, even during the old workplace’s cooldown.
  String? _vacancyFor(Resident r, String source) {
    final job = kind(source);
    if (job == null ||
        job.workCapacity < 2 ||
        job.protective ||
        jobs(source) < 2 ||
        _jobs.length >= world.workplaces.length) {
      return null;
    }
    final entrance = placeAccess(source);
    if (!_availableLocally(r, entrance) || !workSourceAvailable(source)) {
      return null;
    }

    var covered = false;
    for (final other in people.values) {
      if (other == r) continue;
      if (other.workId == null && _availableLocally(other, entrance)) {
        return null;
      }
      if (other.workId == source && _availableLocally(other, entrance)) {
        covered = true;
      }
    }
    if (!covered) return null;

    // favour the first Market for Village, then walk distance and a stable ID.
    final needsMarket = !places(Place.market)
        .any((e) => jobs(e.key) > 0 && placeAccess(e.key) != null);
    String? next;
    var market = false;
    var best = double.infinity;
    for (final site in workplaces) {
      final id = site.key;
      if (jobs(id) != 0 || !_shiftMatches(id, false)) continue;
      final priority = needsMarket && kind(id) == Place.market;
      if (market && !priority) continue;
      final access = placeAccess(id);
      if (access == null ||
          !workSourceAvailable(id) ||
          construction.orderAt(site.value) != null) {
        continue;
      }
      final walk = travelDistance(r.cell, access);
      if (!walk.isFinite) continue;
      if (priority && !market ||
          walk < best ||
          walk == best && next != null && id.compareTo(next) < 0) {
        next = id;
        market = priority;
        best = walk;
      }
    }
    return next;
  }
}
