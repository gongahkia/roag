part of 'colony.dart';

extension CivicLife on Colony {
  bool researchedArchive(String id) =>
      kind(id) == Place.archive &&
      placeAccess(id) != null &&
      (session.conditions[id]?.productive ?? 0) >= Rules.archiveResearch;
  bool get hasArchiveResearch => places(Place.archive).any(
    (p) =>
        researchedArchive(p.key) &&
        world.pathRoute(world.arrival, placeAccess(p.key)!) != null,
  );

  bool civicSupport(Cell cell, Place type, int range, {bool research = false}) {
    final origin = world.access(cell);
    if (origin == null) return false;
    for (var y = -range; y <= range; y++) {
      for (var x = -range + y.abs(); x <= range - y.abs(); x++) {
        final at = Cell(cell.x + x, cell.y + y);
        if (!world.contains(at)) continue;
        final lot = world.at(at), id = lot.placeId;
        if (lot.place != type || id == null || placeAccess(id) == null) {
          continue;
        }
        final access = placeAccess(id)!;
        if (world.pathRoute(origin, access) != null &&
            (research ? researchedArchive(id) : workers(id) > 0)) {
          return true;
        }
      }
    }
    return false;
  }

  void completeCivicVisit(Resident person) {
    final id = person.destination, cell = world.places[id];
    if (cell == null ||
        kind(id)?.civicVenue != true ||
        person.activity != Activity.socialising ||
        person.socialProgress < Rules.socialDuration ||
        placeAccess(id) != person.cell ||
        !staffed(id)) {
      return;
    }
    person.heritageStrength =
        3 +
        (civicSupport(cell, Place.archive, 6, research: true) ? 2 : 0) +
        (civicSupport(cell, Place.civicPalace, 4) ? 1 : 0);
    person.heritageBenefitUntil = clock + Rules.heritageDuration;
  }

  String civicDetails(String id) {
    final cell = world.places[id], type = kind(id);
    if (cell == null || type?.civicVenue != true) return '';
    return '${type!.coveredLeisure ? 'Covered civic gathering space.' : 'Outdoor heritage gathering space.'}\n'
        '${type == Place.archive ? 'Archive research: ${(session.conditions[id]?.productive ?? 0).floor()}/${Rules.archiveResearch.round()} actual work seconds${researchedArchive(id) ? ' · researched' : ''}.\n' : ''}'
        'Completed civic visits: ${session.conditions[id]?.uses ?? 0}. '
        'After six seconds here, civic fellowship gives +3 mood for 75s. '
        'A researched, connected Archive within six tiles adds +2; an actually working Palace steward within four tiles adds +1. '
        'Current support: ${civicSupport(cell, Place.archive, 6, research: true) ? 'Archive ready' : 'no researched Archive'} · '
        '${civicSupport(cell, Place.civicPalace, 4) ? 'steward at work' : 'no working steward'}.\n';
  }

  String get civicSummary {
    final sites = world.places.keys.where(
      (id) => kind(id)?.civicVenue == true && placeAccess(id) != null,
    );
    return '${sites.length} connected civic sites · ${sites.fold<int>(0, (n, id) => n + (session.conditions[id]?.uses ?? 0))} completed visits at those sites · '
        '${places(Place.archive).where((p) => researchedArchive(p.key)).length} researched Archives.';
  }
}
