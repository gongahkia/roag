part of 'colony.dart';

class GateState {
  final Cell root, entrance;
  bool closed;
  GateState(this.root, this.entrance, this.closed);
  List<Object> toJson() => [root.x, root.y, entrance.x, entrance.y, closed];
}

extension FrontierGates on Colony {
  Set<Cell> gateClosures(Landscape target) => {
    for (final e in gates.entries)
      if (e.value.closed &&
          target.places[e.key] == e.value.root &&
          target.contains(e.value.entrance) &&
          target.at(e.value.entrance).path &&
          [
            Place.frontierGate,
            Place.wideFrontierGate,
          ].contains(target.at(e.value.root).place))
        e.value.entrance,
  };
  void applyRoadClosures(Landscape target, Set<Cell> hazards) {
    target.closeRoads(
      gates.isEmpty ? hazards : {...hazards, ...gateClosures(target)},
    );
  }

  Set<Cell> hazardClosures(Landscape target) =>
      incident != null &&
          [
            IncidentKind.flood,
            IncidentKind.coldSnap,
            IncidentKind.caveObstruction,
          ].contains(incident!.kind) &&
          ['flooding', 'disrupted'].contains(incident!.state)
      ? incidentClosures(incident!, target)
      : <Cell>{};
  String? gateIssue(String id) {
    final root = world.places[id];
    if (root == null ||
        ![Place.frontierGate, Place.wideFrontierGate].contains(kind(id))) {
      return 'Inspect a present frontier gate.';
    }
    final old = gates[id];
    if (old?.closed == true) return null;
    if (session.stroke != null) return 'Finish construction first.';
    if (gates.length >= 512 && old == null) {
      return 'The recorded gate limit is reached.';
    }
    if (!session.condition(id).usable) return 'Repair the gate first.';
    final entry = Cell(root.x + 1, root.y);
    if (!world.contains(entry) ||
        !world.at(entry).path ||
        world.at(entry).bridge != null ||
        world.at(entry).terrain != Terrain.ground ||
        entry == world.arrival ||
        world.villageRoots.contains(entry)) {
      return 'Restore the ordinary dry approach on the right.';
    }
    if (actors.any((r) => r.cell == entry || r.route.contains(entry))) {
      return 'Wait for travellers to clear this approach and their planned routes.';
    }
    if (world.places.entries.any(
      (e) =>
          [
            Place.ferryLanding,
            Place.cargoWharf,
            Place.fishingWharf,
          ].contains(world.at(e.value).place) &&
          e.value.neighbours.contains(entry),
    )) {
      return 'Keep waterfront approaches open.';
    }
    final candidate = world.withCounter(world.nextCottageId);
    candidate.closeRoads({...world.closures, entry});
    for (final cell in [...world.cottages.values, ...world.places.values]) {
      if (boundaryPlaces.contains(world.at(cell).place)) continue;
      if (world.access(cell) != null && candidate.access(cell) == null) {
        return 'Provide an alternate connected road before closing this gate.';
      }
    }
    for (final r in actors) {
      if (world.roadCell(r.cell) &&
          world.activePaths.contains(r.cell) &&
          !candidate.activePaths.contains(r.cell)) {
        return 'Keep a connected return road for every traveller.';
      }
    }
    return null;
  }

  bool toggleGate(String id) {
    if (gateIssue(id) != null) return false;
    final root = world.places[id]!, current = gates[id];
    if (current?.closed == true) {
      current!.closed = false;
    } else {
      gates[id] = GateState(root, Cell(root.x + 1, root.y), true);
    }
    session.world = world.withCounter(world.nextCottageId);
    reconcile(session.world);
    remember(
      'frontier-gate',
      gates[id]!.closed
          ? 'Frontier gate closed; alternate roads remain available.'
          : 'Frontier gate opened.',
      root,
    );
    return true;
  }

  void restoreGates(dynamic raw) {
    Never bad() =>
        throw const FormatException('Invalid frontier gate checkpoint.');
    if (raw is! Map ||
        raw.length != 2 ||
        raw['version'] != 1 ||
        raw['states'] is! Map ||
        raw['states'].length > 512) {
      bad();
    }
    for (final e in (raw['states'] as Map).entries) {
      final v = e.value;
      if (e.key is! String ||
          !RegExp(r'^(frontierGate|wideFrontierGate)-[1-9][0-9]*$')
              .hasMatch(e.key) ||
          v is! List ||
          v.length != 5 ||
          v[4] is! bool ||
          v.take(4).any((n) => n is! int || n < -256 || n > 256) ||
          v[2] != v[0] + 1 ||
          v[3] != v[1]) {
        bad();
      }
      if (int.parse(e.key.split('-').last) >= world.nextCottageId) bad();
      gates[e.key] = GateState(Cell(v[0], v[1]), Cell(v[2], v[3]), v[4]);
    }
  }
}
