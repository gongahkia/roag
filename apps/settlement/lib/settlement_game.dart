import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import 'model.dart';
import 'biome_art.dart';
import 'boundary_art.dart';
import 'mine_art.dart';
import 'water_art.dart';
import 'field_journal.dart';
import 'frontier_life_art.dart';
import 'district_art.dart';
import 'caravan_presentation.dart';
import 'residents.dart';
import 'colony.dart';
import 'rules.dart';
import 'reasons.dart';
import 'speech.dart';
import 'appearance.dart';
import 'work_appearance.dart';
import 'resident_presentation.dart';
import 'outdoor_animals.dart';
import 'special_event.dart';
import 'build_art.dart';
import 'terrain_view_cache.dart';
import 'climate.dart';
import 'region.dart';
import 'vessel_presentation.dart';
import 'interior.dart';
import 'profile_timing.dart';
import 'terrain_chunks.dart';
import 'spatial_grid.dart';

class SettlementGame extends FlameGame {
  Colony colony;
  SettlementRegion? region;
  LandscapeSession get session => colony.session;
  final void Function(Placement?) onPreview;
  final void Function()? onReady;
  Colony get residents => colony;
  final void Function()? onState, onCheckpoint;
  SpeechDirector speech = SpeechDirector();
  bool inspectMode = false, reducedMotion = false, menuVisible = false;
  bool cameraGesture = false;
  bool discoveryVisible = false;
  bool introductionVisible = false;
  bool interiorVisible = false;
  double parcelRevealAge = 3;
  bool dialogueOpen = false;
  Cell? movingFrom;
  ResidentPresentation presentation = ResidentPresentation();
  String? inspectedResident;
  Cell? inspectedCell;
  double _stateAge = 0, _saveAge = 0, _lastCheckpointClock = 0;
  bool suspended = false;
  bool debugOverlay = false;
  final bool profile;
  final Map<String, ProfileTiming> timings = {};
  void recordTiming(String name, int us) {
    if (profile) timings.putIfAbsent(name, ProfileTiming.new).record(us);
  }

  T measure<T>(String name, T Function() work) {
    if (!profile) return work();
    final watch = Stopwatch()..start();
    try {
      return work();
    } finally {
      recordTiming(name, watch.elapsedMicroseconds);
    }
  }

  final List<int> modelMicros = [], presentationMicros = [];
  int modelCalls = 0;
  int lifeViewportBuilds = 0;
  int lifeDistrictVisibleProps = 0;
  int worldRenders = 0, coveredRenders = 0;
  int lifeLayoutBuilds = 0, lifeQueryChecks = 0, lifeVisibleProps = 0;
  int objectViewportBuilds = 0,
      objectVisibleCells = 0,
      animalSiteCandidates = 0;
  final terrainView = TerrainViewCache();
  final terrainChunks = TerrainChunks();
  final _actorGrid = SpatialGrid<(Resident, double)>();
  bool _actorGridReady = false;
  int actorIndexScans = 0;
  Iterable<(Resident, double)> visibleActors(Rect view) {
    if (!_actorGridReady) {
      _actorGrid.clear();
      for (final entry in residents.allVisible) {
        _actorGrid.add(entry, Offset(entry.$1.x * 12, entry.$1.y * 12));
        actorIndexScans++;
      }
      _actorGridReady = true;
    }
    return _actorGrid.query(view);
  }

  Iterable<Resident> nearbyActors(Rect view) =>
      visibleActors(view)
          .map((e) => e.$1)
          .where((r) => identical(colony.actor(r.homeId), r));
  Map<String, Object> get metrics => {
    'timings': {for (final e in timings.entries) e.key: e.value.toJson()},
    'modelMicros': modelMicros,
    'presentationMicros': presentationMicros,
    'modelCalls': modelCalls,
    'standingSlotRefreshes': presentation.slotRefreshes,
    'worldRenders': worldRenders,
    'coveredRenders': coveredRenders,
    'lifeLayoutBuilds': lifeLayoutBuilds,
    'lifeViewportBuilds': lifeViewportBuilds,
    'lifeDistrictVisibleProps': lifeDistrictVisibleProps,
    'lifeQueryChecks': lifeQueryChecks,
    'lifeVisibleProps': lifeVisibleProps,
    'objectViewportBuilds': objectViewportBuilds,
    'objectVisibleCells': objectVisibleCells,
    'animalSiteCandidates': animalSiteCandidates,
    'interiorVisible': interiorVisible,
    'introductionVisible': introductionVisible,
    'discoveryVisible': discoveryVisible,
    'cameraGesture': cameraGesture,
    'terrainViewPixelBytes': terrainView.pixelBytes,
    'terrainViewHits': terrainView.hits,
    'terrainViewBuilds': terrainView.builds,
    'actorIndexScans': actorIndexScans,
    'actorQueryChecks': _actorGrid.examined,
    'terrainChunkBuilds': terrainChunks.builds,
    'terrainChunkHits': terrainChunks.hits,
    'terrainChunkPixelBytes': terrainChunks.pixelBytes,
    'preparedTerrainBytes': region?.preparedTerrainBytes ?? 0,
    'hazardTicks': colony.hazardTicks,
    'fireSitesVisited': colony.fireSitesVisited,
    'hazardUsLast': colony.hazardUsLast,
    'hazardUsMax': colony.hazardUsMax,
    'incidentActors': colony.incident?.animal == null ? 0 : 1,
    'routeSearches': colony.routeSearches,
    'population': colony.people.length,
    'clock': colony.clock,
    'cacheHits': colony.navigation.hits,
    'expansions': colony.navigation.expansions,
    'fieldsBuilt': colony.navigation.fieldsBuilt,
    'cacheEvictions': colony.navigation.cacheEvictions,
    'cachedFields': colony.navigation.cachedFields,
    'cachedFieldBytes': colony.navigation.cachedFieldBytes,
    'indexedRoadNodes': colony.navigation.indexedRoadNodes,
    'nodeIndexBytes': colony.navigation.nodeIndexBytes,
    'planningBacklog': colony.planning.length,
    'reducedPlanning': colony.reducedPlanning,
    'planningPasses': colony.planningPasses,
    'planned': colony.planned,
    'discardedPlans': colony.discardedPlans,
    'navigationRevision': colony.navigation.revision,
    if (region != null) ...{
      'towns': region!.towns.length,
      'backgroundPopulation': region!.towns.values
          .where((t) => t.siteId != region!.activeId)
          .fold<int>(0, (n, t) => n + t.colony.people.length),
      'activeModelUs': region!.activeModelUs,
      'backgroundModelUs': region!.backgroundModelUs,
      'tradeUs': region!.tradeUs,
      'regionalSchedulingUs': region!.schedulingUs,
    },
  };
  SettlementGame(
    this.colony,
    this.onPreview, {
    this.onReady,
    this.onState,
    this.onCheckpoint,
    this.profile = false,
  });
  Tool tool = Tool.cottage;
  Placement? preview;
  Offset? _hoverPoint;
  int? _previewBudget;
  final Map<String, Sprite> art = {};
  Image? residentAtlas;
  final List<_Pulse> _pulses = [];
  bool canvasReady = false;
  static const tile = 12.0;

  @override
  Color backgroundColor() => const Color(0xff202a25);

  @override
  Future<void> onLoad() async {
    final names = [
      'firehouse',
      'watchpost',
      'refuge-gate',
      'inn',
      'flame',
      'rabbit',
      'cat',
      'bat',
      'stonefolk',
      'rootkin',
      'mushroom',
      'season-flowers',
      'autumn-leaf',
      'oak-winter',
      'grass0',
      'grass1',
      'dirt',
      'oak',
      'spruce',
      'merchant',
      'vegetables',
      'workshop',
      'market',
      'hall',
      'cottage0',
      'cottage1',
      'resident',
      'clear',
      'water',
      'boulder',
      'atlas-desert',
      'atlas-volcano',
      'bridge-h',
      'bridge-v',
      ...BiomeArt.sprites,
      ...BoundaryArt.sprites,
      ...WaterArt.sprites,
      ...JourneyArt.sprites,
      ...FrontierLifeArt.sprites,
      ...DistrictArt.sprites,
      ...MineArt.sprites,
      ...BuildArt.commonsSprites,
      ...BuildArt.workSprites,
      ...BuildArt.cultureSprites,
      ...BuildArt.civicSprites,
      ...BuildArt.ferrySprites,
      ...BuildArt.coastSprites,
      ...BuildArt.habitatSprites,
      ...BuildArt.badlandsSprites,
      ...InteriorPlan.sprites,
      for (var i = 0; i < 13; i++) 'road$i',
    ];
    final manifest = jsonDecode(
      await rootBundle.loadString('assets/manifest.json'),
    );
    final frames = manifest['runtime_atlas']['frames'] as Map;
    final sheet = await images.load('world-props-atlas.png');
    for (final name in names) {
      final rect = List<int>.from(frames[name] as List);
      art[name] = Sprite(
        sheet,
        srcPosition: Vector2(rect[0].toDouble(), rect[1].toDouble()),
        srcSize: Vector2(rect[2].toDouble(), rect[3].toDouble()),
      );
    }
    residentAtlas = await images.load('culture-actors-atlas.png');
    await world.add(_LandscapeLayer(this));
    camera.viewfinder.zoom = 4;
    home();
    canvasReady = true;
    onReady?.call();
  }

  void home() {
    camera.viewfinder.position = Vector2(
      foundingCameraX(canvasSize.x),
      (session.world.arrival.y + .5) * tile,
    );
    camera.viewfinder.zoom = 4;
    clearPreview();
  }

  static double foundingCameraX(double width) =>
      math.max(5 * tile, (width / 2 - 24) / 4);

  InteriorTarget? interiorAt(Offset point) {
    final p = camera.globalToLocal(Vector2(point.dx, point.dy));
    final ship = vesselPoses(colony, region)
        .where((v) => v.sailing && v.bounds.contains(Offset(p.x, p.y)))
        .firstOrNull;
    if (ship != null) {
      return InteriorTarget(
        ship.ferry ? InteriorKind.ferryDeck : InteriorKind.shipDeck,
        ship.dockId,
      );
    }
    return InteriorTarget.at(colony, pick(point));
  }

  Cell pick(Offset point) {
    final p = camera.globalToLocal(Vector2(point.dx, point.dy));
    return Cell((p.x / tile).floor(), (p.y / tile).floor());
  }

  void hover(Offset point) {
    if (!canvasReady) return;
    if (inspectMode) return;
    _hoverPoint = point;
    final c = pick(point);
    if (session.stroke?.changed.contains(c) == true) {
      clearPreview();
      return;
    }
    final budget = session.stroke == null
        ? session.money
        : tool == Tool.bridge
        ? session.stroke!.budget
        : session.stroke!.budget - session.stroke!.price;
    if (preview?.cell == c &&
        identical(preview?.before, session.view) &&
        _previewBudget == budget &&
        tool != Tool.repair &&
        movingFrom == null) {
      return;
    }
    _previewBudget = budget;
    preview = movingFrom == null
        ? tool == Tool.bridge && session.stroke?.bridgeStart != null
              ? evaluateBridge(session.world, session.stroke!.bridgeStart!, c)
              : evaluate(
                  session.view,
                  tool,
                  c,
                  conditions: session.conditions,
                  unsafe: session.unsafeBuilding,
                )
        : (session.unsafeBuilding?.call(
                session.world.at(movingFrom!).buildingId!,
              ) ??
              false)
        ? Placement(
            session.world,
            null,
            c,
            'The incident is active here. Move this building after it is safe.',
          )
        : evaluateMove(session.world, movingFrom!, c);
    final free = session.stroke?.free ?? session.unlimited;
    final cost = free || movingFrom != null ? 0 : preview!.cost;
    if (preview!.valid && cost > budget) {
      preview = Placement(
        session.view,
        null,
        c,
        session.stroke != null
            ? 'Stroke budget used · release before using new income.'
            : 'Not enough coins · productive work, served Market visits and the daily grant earn more.',
      );
    }
    onPreview(preview);
  }

  void clearPreview() {
    preview = null;
    _hoverPoint = null;
    _previewBudget = null;
    onPreview(null);
  }

  void revealParcel() {
    clearPreview();
    clearInspection();
    camera.viewfinder.zoom = 2;
    camera.viewfinder.position = Vector2(
      (session.world.parcel!.start + session.world.parcel!.width / 2) * tile,
      (session.world.parcel!.top + session.world.parcel!.height / 2) * tile,
    );
    parcelRevealAge = reducedMotion ? 3 : 0;
  }

  void finishParcelReveal() => parcelRevealAge = 3;
  // Furthest tile delay (.55 + .35), followed by its .65-second rise.
  bool get revealingParcel => !reducedMotion && parcelRevealAge < 1.55;

  double parcelRevealDelay(Cell cell, LandParcel area) {
    final depth = switch (area.direction) {
      LandDirection.east => (cell.x - area.start) / area.width,
      LandDirection.west => (area.right - 1 - cell.x) / area.width,
      LandDirection.south => (cell.y - area.top) / area.height,
      LandDirection.north => (area.bottom - 1 - cell.y) / area.height,
    };
    final along = area.direction.horizontal
        ? (cell.y - area.top + .5) / area.height
        : (cell.x - area.start + .5) / area.width;
    return depth * .55 + (along - .5).abs() * .7;
  }

  void pan(Offset delta) {
    camera.viewfinder.position -=
        Vector2(delta.dx, delta.dy) / camera.viewfinder.zoom;
    final p = camera.viewfinder.position;
    p.x = p.x.clamp(
      (session.world.left - 16) * tile - 30,
      (session.world.right + 16) * tile + 30,
    );
    p.y = p.y.clamp(
      (session.world.top - 16) * tile - 30,
      (session.world.bottom + 16) * tile + 30,
    );
    clearPreview();
  }

  void zoom(int direction, [Offset? anchor]) {
    final p = anchor ?? Offset(size.x / 2, size.y / 2);
    final before = camera.globalToLocal(Vector2(p.dx, p.dy));
    camera.viewfinder.zoom = (camera.viewfinder.zoom + direction).clamp(2, 6);
    final after = camera.globalToLocal(Vector2(p.dx, p.dy));
    camera.viewfinder.position += before - after;
    clearPreview();
  }

  void feedback(Cell c, bool valid, bool removed) {
    _pulses.add(_Pulse(c, valid, removed));
  }

  void reconcile({bool restored = false, bool reset = false}) {
    _actorGridReady = false;
    residents.reconcile(session.world, restored: restored, reset: reset);
  }

  _WorldNotice? _notice;
  void invalid(Cell c, String text) => _notice = _WorldNotice(c, text);

  @override
  void update(double dt) {
    _actorGridReady = false;
    super.update(dt);
    if (parcelRevealAge < 3) parcelRevealAge += dt.clamp(0.0, .1);
    if (!suspended && canvasReady) {
      final watch = profile ? (Stopwatch()..start()) : null;
      if (!discoveryVisible && !introductionVisible) {
        if (region == null) {
          residents.update(dt);
        } else {
          region!.profile = profile;
          region!.update(dt);
        }
      }
      if (watch != null) {
        if (!discoveryVisible && !introductionVisible) {
          modelCalls++;
          if (modelMicros.length >= 2048) modelMicros.removeAt(0);
          modelMicros.add(watch.elapsedMicroseconds);
        }
        watch.reset();
      }
      _stateAge += dt.clamp(0.0, .1);
      _saveAge += dt.clamp(0.0, .1);
      final view = camera.visibleWorldRect.inflate(24);
      presentation.update(dt, nearbyActors(view).where(residentOutside));
      if (profile) {
        measure('speech', () => updateSpeech(dt));
      } else {
        updateSpeech(dt);
      }
      if (watch != null) {
        if (presentationMicros.length >= 2048) presentationMicros.removeAt(0);
        presentationMicros.add(watch.elapsedMicroseconds);
        watch.stop();
      }
      if (_stateAge >= .25) {
        _stateAge = 0;
        if (_hoverPoint != null && session.stroke == null && !inspectMode) {
          hover(_hoverPoint!);
        }
        onState?.call();
      }
      if (_saveAge >= 3 && colony.clock != _lastCheckpointClock) {
        _saveAge = 0;
        _lastCheckpointClock = colony.clock;
        onCheckpoint?.call();
      }
    }
    if (_notice != null) {
      _notice!.age += dt.clamp(0.0, .05);
      if (_notice!.age > 1.8) _notice = null;
    }
    for (final p in _pulses) {
      p.age += dt;
    }
    _pulses.removeWhere((p) => p.age > .3);
  }

  void resetPresentation() {
    finishParcelReveal();
    speech = SpeechDirector();
    _actorGridReady = false;
    presentation = ResidentPresentation();
    inspectMode = false;
    cameraGesture = false;
    dialogueOpen = false;
    movingFrom = null;
    _pulses.clear();
    _notice = null;
    clearInspection();
    clearPreview();
    _lastCheckpointClock = colony.clock;
    _saveAge = 0;
  }

  ResidentPose pose(Resident r) => presentation.pose(
    r,
    reducedMotion: reducedMotion,
    paused: colony.speed == 0 || suspended || discoveryVisible,
  );
  Offset actorPosition(Resident r) {
    final ferry = colony.ferryById(r.ferryRide);
    return ferry == null ? pose(r).feet : ferry.position + const Offset(6, 11);
  }

  bool residentOutside(Resident r) =>
      ResidentPresentation.outside(r, session.world);

  Reason speechReason(Resident r) {
    if (colony.people.containsKey(r.homeId) &&
        colony.society.initialised &&
        r.arrived &&
        r.safetyRole == null &&
        !r.feedback.problem) {
      if (colony.society.anxiety >= 35) return Reason.communityAnxiety;
      if (colony.society.serviceAccess < .4 &&
          colony.clock - r.bornAt > Rules.grace) {
        return Reason.communityServices;
      }
      if (colony.society.relations >= 75 &&
          [Activity.socialising, Activity.gathering].contains(r.activity)) {
        return Reason.communityCooperation;
      }
    }
    return r.feedback == Reason.noWork &&
            colony.workplaces.isNotEmpty &&
            colony.workplaces.every((p) => colony.world.access(p.value) == null)
        ? Reason.farmsCut
        : r.feedback;
  }

  Offset? _inspectionPoint;
  int nearbyPeople = 0;
  bool inspectedEvent = false;
  bool get movableSelection =>
      inspectedResident == null &&
      inspectedCell != null &&
      session.world.contains(inspectedCell!) &&
      buildingTool(session.world.at(inspectedCell!)) != null;
  Resident? get cottageOccupant {
    final cell = inspectedCell;
    if (cell == null || !session.world.contains(cell)) return null;
    return colony.people[session.world.at(cell).cottageId];
  }

  void inspectCottageOccupant() {
    final occupant = cottageOccupant;
    if (occupant == null) return;
    inspectedResident = occupant.homeId;
    onState?.call();
  }

  void inspectBuilding(Cell c) {
    clearInspection();
    inspectedCell = c;
    inspectMode = true;
    onState?.call();
  }

  void locate(Cell c) {
    camera.viewfinder.position = Vector2((c.x + .5) * 12, (c.y + .5) * 12);
    clearPreview();
  }

  void inspect(Offset point) {
    final hits = <(String, double)>[];
    for (final r in residents.actors.where(residentOutside)) {
      final p = actorPosition(r),
          screen = camera.localToGlobal(Vector2(p.dx, p.dy - 4));
      final distance = (Offset(screen.x, screen.y) - point).distance;
      if (distance < 24) hits.add((r.homeId, distance));
    }
    hits.sort(
      (a, b) => a.$2 != b.$2 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1),
    );
    final ids = hits.map((h) => h.$1).toList();
    final cycle =
        _inspectionPoint != null &&
        (_inspectionPoint! - point).distance < 8 &&
        ids.contains(inspectedResident);
    inspectedResident = ids.isEmpty
        ? null
        : ids[cycle ? (ids.indexOf(inspectedResident!) + 1) % ids.length : 0];
    nearbyPeople = ids.length;
    _inspectionPoint = point;
    inspectedEvent = false;
    inspectedCell = pick(point);
    onState?.call();
  }

  void clearInspection() {
    inspectedResident = null;
    inspectedCell = null;
    _inspectionPoint = null;
    nearbyPeople = 0;
    inspectedEvent = false;
  }

  String? get inspection {
    if (inspectedEvent && colony.special != null) {
      final e = colony.special!;
      return '${e.title}\n${e.effect}\n${e.civicChoice == null ? '' : 'Town choice: ${e.civicChoice}. ${e.civicAwarded.length} hospitality benefits.\n'}${e.active(colony.clock) ? 'Ends in ${(e.ends - colony.clock).ceil()} seconds.' : 'This event has ended.'}';
    }
    final v = colony.visits[inspectedResident];
    if (v != null) {
      return '${v.actor.name} · ${v.role.label}\n${v.state}\n${colony.visitorStory(v)}\nTemporary guest; no cottage or permanent population slot.';
    }
    if (colony.incident?.animal?.homeId == inspectedResident &&
        inspectedResident != null) {
      final e = colony.incident!;
      return '${e.animal!.name} · ${e.title}\n${e.phaseLabel} · ${e.damage} actual damage.\n${e.description}\nTemporary actor; follows real roads.';
    }
    final r = colony.people[inspectedResident];
    if (r != null) {
      final reason = speechReason(r);
      final detail = reason == Reason.none
          ? (r.route.isNotEmpty
                ? 'Following a valid path. Travel takes time.'
                : 'Following the daily routine automatically.')
          : reason.detail;
      final mood = colony
          .contributions(r)
          .entries
          .where((e) => e.value != 0)
          .map((e) => '${e.key} ${e.value > 0 ? '+' : ''}${e.value}')
          .join(' · ');
      final home = colony.world.cottages[r.homeId],
          work = colony.world.places[r.workId];
      final requests = colony.requests
          .forResident(r.homeId)
          .map((q) => q.status)
          .join('\n');
      return '${r.name} · ${r.peopleKind.label}\n${r.peopleKind.effect}\n${Appearance.description(r.bodyId, r.palette)}\n${r.trait.label}: ${r.trait.effect}\n${activityLabel(r.activity)}\nHome: Cottage ${home == null ? 'removed' : 'at ${home.x + 1}, ${home.y + 1}'}. Work: ${work == null ? 'seeking work' : '${colony.kind(r.workId)!.label} at ${work.x + 1}, ${work.y + 1}'}.\nHome: ${colony.status(r.homeId)?.label ?? 'Operational'} · Work: ${r.workId == null
          ? 'none'
          : colony.usable(r.workId)
          ? colony.status(r.workId)?.label ?? 'Operational'
          : 'Unavailable'}\n${r.safetyRole == null ? '' : 'Safety: ${r.safetyRole} · destination ${r.destination ?? 'safe road'}.\n'}$detail\nHappiness ${colony.happiness(r)} · base 50\nCommunity confidence ${colony.society.satisfaction.round()} · anxiety ${colony.society.anxiety.round()}\n${colony.society.concern}${mood.isEmpty ? '' : '\n$mood'}${requests.isEmpty ? '' : '\n$requests'}${nearbyPeople > 1 ? '\nClick again to cycle $nearbyPeople nearby people.' : ''}';
    }
    final c = inspectedCell;
    if (c == null || !session.world.contains(c)) return null;
    if (c == const Cell(1, 15) &&
        region != null &&
        region!.geography
            .neighbours(region!.activeId)
            .any((e) => e.terrain == 'shaft')) {
      return 'Surface shaft · ${session.world.activePaths.contains(c) ? 'connected' : 'blocked'}\nSurface and cavern anchors: (2, 16). Crossing takes 35 regional seconds before weather and route agreements. Real freight walks both local approaches. Removing this road blocks the connection; restore it to reopen transport.';
    }
    final lot = session.world.at(c), access = session.world.access(c);
    final place = lot.place;
    if (place != null) {
      final id = lot.placeId!;
      final condition = conditionInfo(id);
      final work = place.workCapacity > 0
          ? '${place.workCapacity} work positions\n${colony.workers(id)} working · ${colony.jobs(id)} assigned. Base income: ${Rules.coins(place.income)} coin/second per actual worker.${place == Place.garden && colony.special?.kind == SpecialKind.harvest && colony.special!.active(colony.clock) ? ' Good harvest: ${Rules.exactCoins((place.income * 1.25).round())}/second.' : ''}\n'
          : '';
      final farm = [Place.garden, Place.mushroomFarm].contains(place)
          ? 'Current ${place.label} rate: ${(place.income * (colony.usable(id) ? colony.status(id)?.output ?? 1 : 0) * colony.workMultiplier(id) * (colony.productionBonus?.call(place) ?? 1) * colony.societyOutput / 1000).toStringAsFixed(3)} coin/second per actual worker; ${place == Place.garden ? '${colony.season.label}, ${colony.weather.label}' : 'sheltered underground growing'}.${colony.pollinated(id) ? ' Pollination adds ${(Rules.pollinationBonus * 100).round()}%.' : ''}\n'
          : '';
      final visits = place.visitorCapacity > 0 && place != Place.cargoWharf
          ? '${colony.capacity(id)} current visitor spaces · ${colony.occupancy(id)} visiting. ${Rules.socialDuration.toInt()} seconds of actual leisure improves mood.\n'
          : '';
      final trade = place == Place.market
          ? '${colony.staffed(id) ? 'Vendor present' : 'Waiting for a working vendor'}. Completed service earns ${Rules.exactCoins(Rules.tradeCredit)} coin once per resident/day across all Markets${colony.marketDay ? ' + ${Rules.exactCoins(Rules.marketDayBonus)} Market-day bonus' : ''}. Vendor work pays separately.${colony.freightServiceRate(id) > 1 ? ' A nearby crew is helping to load and unload freight.' : ''}\n'
          : '';
      final regional = place == Place.mineralWorks
          ? 'Actual mineral work beside rock produces regional Materials.\n'
          : place == Place.lumberCamp
          ? '${colony.timberCount(id)} standing woodland cells within 3 steps. Actual forestry produces Materials; without woodland or access it stops.\n'
          : place.producesProvisions
          ? 'Real work also produces regional Provisions.\n'
          : place.craftsWares
          ? 'Real work also produces regional Crafted Wares.\n'
          : '';
      final animals = switch (place) {
        Place.kennel => 'The dog comes out to greet visitors.\n',
        Place.pasture => 'A shared yard for a goat and a pig.\n',
        Place.chickenCoop => 'A sheltered nest with an outdoor run.\n',
        Place.apiary =>
          'A beekeeper actively working here boosts Farms within ${Rules.pollinationRange} tiles in fair spring and summer weather.\n',
        Place.loadingYard =>
          'Handlers use the horse and llama to load and unload regional freight at Markets within ${Rules.loadingYardRange} tiles.\n',
        Place.fountainSquare =>
          'Hosts outdoor gatherings and visiting storytellers.\n',
        Place.gatePlaza =>
          'Attracts Wayfarers and visiting guides while connected.\n',
        Place.readingRoom =>
          'Attracts Lanternfolk and visiting librarians while connected.\n',
        Place.musicHall =>
          'Attracts Bellkin and visiting musicians while connected.\n',
        Place.fishingWharf =>
          colony.workSourceAvailable(id)
              ? 'A skiff works the adjacent water while fishers are on duty.\n'
              : 'Clear a water berth so fishing can resume.\n',
        Place.cargoWharf =>
          colony.workSourceAvailable(id)
              ? 'Open-sea berth. Chart an offshore harbour in the Region map or connect a maritime trade route.\n'
              : 'The sea approach is blocked. Clear an unbridged path to the open sea.\n',
        Place.ruinCourt =>
          'Residents gather around the remains of the old column.\n',
        _ => '',
      };
      return '${place.label} · $condition\n${colony.industryDescription?.call(id) ?? ''}${colony.habitatDetails(id)}${colony.civicDetails(id)}${colony.ferryDetails(id)}${preparednessInfo(id)}$work$farm$visits$trade$regional$animals${place.coveredLeisure ? 'Covered; preferred in rain.\n' : ''}${place.workCapacity > 0 ? '${colony.people.values.where((r) => r.workIssue != Reason.none).length} residents seeking reachable work.\n' : ''}${access == null ? 'Restore a path to the arrival lane.' : 'Residents follow their routines automatically.'}';
    }
    if (lot.cottage != null) {
      return '${buildingTool(lot)!.label} · one resident\n${conditionInfo(lot.cottageId!)}\n${access == null ? 'Disconnected. Restore a path to the arrival lane.' : 'Connected. Inspect its resident for work and leisure needs.'}';
    }
    if (lot.bridge != null) {
      return 'Bridge · ${session.world.activePaths.contains(c) ? 'connected' : 'disconnected'}\n${session.world.roadCell(c) ? 'Complete bank-to-bank crossing. Ordinary path pace; rain slows travel.' : 'Broken crossing. Restore every missing water cell and both land approaches before residents can cross.'}';
    }
    if (session.world.oceanWater.contains(c)) {
      return session.world.reachesSea(c)
          ? 'Coastal water · open to sea\nShips can sail from this connected stretch to the northern sea edge.'
          : 'Coastal water · approach blocked\nA bridge cuts the sailing route to the northern sea edge.';
    }
    if (lot.path) {
      if (session.world.closures.contains(c)) {
        return '${colony.incident?.title ?? 'Obstruction'} · road temporarily closed\nResidents reroute or wait. Stone Roads and Causeways keep this approach open${colony.incident?.kind == IncidentKind.caveObstruction ? '; Lantern Roads also support cavern passages' : ''}. Restore infrastructure or wait for reopening. Underlying terrain is preserved.';
      }
      final title = lot.road == RoadKind.dirt
          ? 'Dirt path'
          : lot.road == RoadKind.stone
          ? 'Stone Road'
          : lot.road == RoadKind.causeway
          ? 'Causeway'
          : lot.road == RoadKind.lantern
          ? 'Lantern Road'
          : 'Garden Path';
      final speed = lot.road == RoadKind.causeway
          ? 'Raised approach: ordinary pace in all weather and on wet ground; remains open in floods.'
          : lot.road == RoadKind.lantern
          ? '35% quicker cavern travel; supports loose-stone passages and deters cavern wildlife.'
          : lot.road == RoadKind.stone
          ? '18% quicker travel; unaffected by wet ground or weather.'
          : lot.terrain == Terrain.marsh
          ? 'Wet ground: ${colony.marshTravel}× travel time; weather uses the larger penalty once. Wetlands reach 2× after prolonged rain.'
          : 'Ordinary pace; rain slows travel.';
      return '$title · ${session.world.activePaths.contains(c) ? 'connected' : 'disconnected'}\n$speed${lot.road == RoadKind.gardenPath ? '\n+3 mood after actual traversal, once per day.' : ''}';
    }
    return '${lot.scenery == Scenery.oak ? 'Woodland' : lot.terrain.label}\n${lot.scenery == Scenery.oak ? 'Clear the tree before building or laying a path.' : lot.terrain.instruction}';
  }

  String conditionInfo(String id) {
    final state = colony.status(id);
    return '${colony.burning(id) ? 'Burning · unsafe to repair' : state?.label ?? 'Operational'}${state != null && state.health < 100 ? ' · Repair ${Rules.exactCoins(state.repairCost)} coins when safe' : ''}${state?.developed == true ? ' · Established by actual use' : ''}${(state?.repairs ?? 0) > 0 ? ' · Repaired ${state!.repairs}×' : ''}';
  }

  String preparednessInfo(String id) {
    final type = colony.kind(id);
    if (type?.protective == true) {
      final staff = colony.people.values.where((r) => r.workId == id);
      return '${staff.where(colony.ready).length}/${type!.workCapacity} trained on-call · ${staff.where((r) => r.safetyRole != null).length} responding.\n${type == Place.firehouse ? 'Two employees; at most four town-wide. Suppression only after actual arrival.' : 'One guard; at most one per disturbance. The threatened workplace must be within 10 weighted road steps.'}\n';
    }
    if (type == Place.refuge) {
      return '${colony.shelterCapacity(id)} temporary shelter spaces · ${colony.people.values.where((r) => r.safetyTarget == id && r.safetyRole == 'evacuating').length} reserved. Residents must reach shelter.\n';
    }
    if (type == Place.inn) {
      return 'One innkeeper; four covered social spaces. Completed guests may rest six seconds, bringing their next visit 30 seconds closer.\n';
    }
    return '';
  }

  String activityLabel(Activity activity) => activity.label;
  final Map<Reason, TextPainter> _bubbleText = {};
  bool get overviewDetail => camera.viewfinder.zoom <= 2;
  bool showSpeech(Resident r, Reason reason) =>
      reason != Reason.none &&
      (!overviewDetail || reason.problem || inspectedResident == r.homeId);
  TextPainter bubbleText(Reason reason) => _bubbleText.putIfAbsent(
    reason,
    () => TextPainter(
      text: TextSpan(
        text: reason.bubble,
        style: const TextStyle(
          fontFamily: 'BigBlue',
          fontSize: 11,
          height: 1.2,
          color: Color(0xff26392c),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 178),
  );

  void updateSpeech(double dt) {
    final candidates = <BubbleCandidate>[];
    if (!menuVisible) {
      for (final r in nearbyActors(
        camera.visibleWorldRect.inflate(24),
      ).where(residentOutside)) {
        final reason = speechReason(r);
        if (!showSpeech(r, reason)) continue;
        final position = actorPosition(r),
            p = camera.localToGlobal(Vector2(position.dx, position.dy - 8));
        if (p.x < 0 || p.y < 0 || p.x > size.x || p.y > size.y) continue;
        final text = bubbleText(reason),
            w = text.width.ceilToDouble() + 14,
            h = text.height.ceilToDouble() + 12;
        final x = (p.x - w / 2)
            .clamp(8.0, math.max(8.0, size.x - w - 8))
            .toDouble();
        final options =
            [
                  Rect.fromLTWH(x, p.y - h - 10, w, h),
                  Rect.fromLTWH(p.x + 14, p.y - h / 2, w, h),
                  Rect.fromLTWH(p.x - w - 14, p.y - h / 2, w, h),
                  Rect.fromLTWH(x, p.y + 40, w, h),
                ]
                .where(
                  (b) =>
                      b.left >= 8 &&
                      b.top >= 8 &&
                      b.right <= size.x - 8 &&
                      b.bottom <= size.y - 8,
                )
                .toList();
        candidates.add(BubbleCandidate(r, options, displayReason: reason));
      }
    }
    speech.update(
      dt,
      candidates,
      avoid: [
        const Rect.fromLTWH(16, 12, 700, 80),
        // matches the existing top-right read-only inspector, with safe padding.
        if (inspection != null || dialogueOpen)
          Rect.fromLTWH(size.x - 332, 0, 332, size.y),
      ],
    );
  }

  @override
  void render(Canvas canvas) {
    // the opaque room covers this canvas; the engine still advances every town.
    if (interiorVisible) {
      if (terrainView.pixelBytes > 0) terrainView.clear();
      if (profile) coveredRenders++;
      return;
    }
    if (profile) worldRenders++;
    final watch = profile ? (Stopwatch()..start()) : null;
    try {
      super.render(canvas);
      renderOverlays(canvas);
    } finally {
      if (watch != null) recordTiming('gamePaint', watch.elapsedMicroseconds);
    }
  }

  void renderOverlays(Canvas canvas) {
    if (!canvasReady) return;
    if (colony.phase == 'Night') {
      canvas.drawRect(
        Offset.zero & Size(size.x, size.y),
        Paint()..color = const Color(0x15131c30),
      );
    }
    if (colony.raining && !reducedMotion && size.x > 0 && size.y > 0) {
      final paint = Paint()
        ..color = const Color(0x456b9caf)
        ..strokeWidth = 1;
      for (var i = 0; i < 45; i++) {
        final x = (i * 131.0 + presentation.time * 25) % size.x;
        final y = (i * 79.0 + presentation.time * 180) % size.y;
        canvas.drawLine(Offset(x, y), Offset(x - 3, y + 7), paint);
      }
    }
    if (!reducedMotion &&
        size.x > 0 &&
        size.y > 0 &&
        [WeatherKind.snow, WeatherKind.wind].contains(colony.weather)) {
      final snow = colony.weather == WeatherKind.snow;
      final paint = Paint()
        ..color = snow ? const Color(0x99dae1d8) : const Color(0x558ea888);
      for (var i = 0; i < (snow ? 35 : 14); i++) {
        final x = (i * 131 + presentation.time * (snow ? 15 : 90)) % size.x;
        final y = (i * 79 + presentation.time * (snow ? 20 : 8)) % size.y;
        canvas.drawRect(Rect.fromLTWH(x, y, snow ? 2 : 9, 1), paint);
      }
    }
    final e = colony.event;
    if (e != null &&
        e.state != 'ended' &&
        colony.world.places.containsKey(e.green)) {
      final c = colony.world.places[e.green]!,
          p = camera.localToGlobal(Vector2((c.x + .5) * 12, c.y * 12));
      final label = TextPainter(
        text: TextSpan(
          text: e.state == 'active'
              ? 'Evening gathering'
              : 'Gathering · neighbours arriving',
          style: const TextStyle(
            fontFamily: 'BigBlue',
            fontSize: 11,
            color: Color(0xfff1d78e),
            backgroundColor: Color(0xdd202a25),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(p.x - label.width / 2, p.y - 18));
    }
    for (final bubble in speech.visible) {
      final r = residents.people[bubble.residentId];
      if (r == null || !residentOutside(r)) continue;
      final actor = actorPosition(r),
          point = camera.localToGlobal(Vector2(actor.dx, actor.dy - 8));
      canvas.drawLine(
        Offset(
          point.x.clamp(bubble.bounds.left + 5, bubble.bounds.right - 5),
          point.y.clamp(bubble.bounds.top + 5, bubble.bounds.bottom - 5),
        ),
        Offset(point.x, point.y),
        Paint()
          ..color = const Color(0xffe2ddbb)
          ..strokeWidth = 1.5,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bubble.bounds, const Radius.circular(5)),
        Paint()..color = const Color(0xf2ece3c4),
      );
      final text = bubbleText(bubble.reason);
      text.paint(canvas, bubble.bounds.topLeft + const Offset(7, 6));
    }
  }
}

class _WorldNotice {
  final Cell cell;
  final String text;
  double age = 0;
  _WorldNotice(this.cell, this.text);
}

class _Pulse {
  final Cell cell;
  final bool valid, removed;
  double age = 0;
  _Pulse(this.cell, this.valid, this.removed);
}

class _LandscapeLayer extends Component {
  final SettlementGame game;
  _LandscapeLayer(this.game);
  Landscape? _cachedScene;
  final _objectGrid = SpatialGrid<Cell>();
  Rect? _objectView;
  List<Cell> _visibleObjects = const [], _animalSites = const [];
  void updateObjectView(Landscape scene, Rect visible) {
    if (_objectView == visible) return;
    _objectView = visible;
    _visibleObjects = _objectGrid.query(visible.inflate(24)).toList();
    // the animal pass only needs places. Activities still resolve each frame.
    _animalSites = [
      for (final cell in _visibleObjects)
        if (scene.at(cell).placeId != null) cell,
    ];
    if (game.profile) {
      game.objectViewportBuilds++;
      game.objectVisibleCells = _visibleObjects.length;
      game.animalSiteCandidates = _animalSites.length;
    }
  }

  final Map<LandDirection, (double, TextPainter)> _expansionLabels = {};
  static const green = Color(0xff658052), gold = Color(0xffd9c58d);

  late final drawings = BuildArt(game.art);
  TextPainter expansionLabel(LandDirection side, double width) {
    final cached = _expansionLabels[side];
    if (cached != null && cached.$1 == width) return cached.$2;
    cached?.$2.dispose();
    final label = TextPainter(
      text: TextSpan(
        text: '${side.label} land\nClick to unlock',
        style: const TextStyle(
          fontFamily: 'BigBlue',
          fontSize: 4,
          color: Color(0xffd2c598),
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width);
    _expansionLabels[side] = (width, label);
    return label;
  }

  void frame(
    Canvas canvas,
    String name,
    Cell c,
    Color tint, {
    double opacity = 1,
  }) => drawings.frame(canvas, name, c, tint, opacity: opacity);
  void road(Canvas canvas, Landscape scene, Cell c, {double opacity = 1}) =>
      drawings.road(canvas, scene, c, opacity: opacity);
  void cottage(
    Canvas canvas,
    Landscape scene,
    Cell c,
    int variant, {
    double opacity = 1,
    bool bodyOnly = false,
    bool groundOnly = false,
  }) => drawings.cottage(
    canvas,
    scene,
    c,
    variant,
    opacity: opacity,
    bodyOnly: bodyOnly,
    groundOnly: groundOnly,
  );
  void place(Canvas canvas, Landscape scene, Cell c, {double opacity = 1}) {
    final lot = scene.at(c), id = lot.placeId;
    final tended = game.colony.tended[id];
    final active =
        opacity == 1 && id != null && game.colony.placeAccess(id) != null;
    drawings.place(
      canvas,
      scene,
      c,
      opacity: opacity,
      harvestAge: tended == null ? null : game.colony.clock - tended,
      working:
          active && lot.place!.workCapacity > 0 && game.colony.workers(id) > 0,
      gatheringActive:
          game.colony.event?.green == scene.at(c).placeId &&
          game.colony.event?.state == 'active',
    );
  }

  Iterable<OutdoorAnimalPose> outdoorAnimals(
    Landscape scene,
    Rect visible,
  ) sync* {
    final colony = game.colony;
    for (final home in _animalSites) {
      final lot = scene.at(home), id = lot.placeId;
      if (id == null ||
          colony.world.places[id] != home ||
          !visible.overlaps(
            Rect.fromLTWH(home.x * 12.0, home.y * 12.0, 12, 12).inflate(24),
          )) {
        continue;
      }
      final animals = [
        ...OutdoorAnimal.forPlace(lot.place),
        ...colony.habitatFauna(id),
      ];
      if (animals.isEmpty) continue;
      final approach = colony.placeAccess(id);
      if (approach == null) continue;
      if (lot.place == Place.apiary &&
          (colony.workers(id) == 0 ||
              (colony.season != Season.spring &&
                  colony.season != Season.summer) ||
              colony.climate.covered(colony.clock))) {
        continue;
      }
      final greeting =
          (lot.place == Place.kennel || lot.place?.natureVenue == true) &&
          colony.occupancy(id) > 0;
      for (final animal in animals) {
        final pose = animal.pose(
          world: colony.world,
          home: home,
          approach: approach,
          id: id,
          clock: colony.clock,
          greeting: greeting,
        );
        if (pose != null && visible.contains(pose.feet)) yield pose;
      }
    }
  }

  void animalSprite(Canvas canvas, OutdoorAnimalPose pose) {
    final feet = pose.feet;
    canvas.drawOval(
      Rect.fromCenter(center: feet, width: 7, height: 1.6),
      Paint()..color = const Color(0x70312f26),
    );
    canvas.save();
    canvas.translate(feet.dx, feet.dy);
    canvas.scale(pose.facing, 1);
    game.art[pose.animal.sprite]?.render(
      canvas,
      position: Vector2(-6, pose.animal == OutdoorAnimal.bee ? -14 : -11),
      size: Vector2.all(12),
      overridePaint: Paint()
        ..filterQuality = FilterQuality.none
        ..isAntiAlias = false
        ..colorFilter = ColorFilter.mode(pose.animal.tint, BlendMode.srcIn),
    );
    canvas.restore();
  }

  void drawSleep(Canvas canvas, Rect visible) {
    final colony = game.colony;
    if (colony.phase != 'Night' || game.overviewDetail) return;
    for (final resident in colony.people.values) {
      if (!ResidentPresentation.sleeping(resident, colony.world)) continue;
      final home = colony.world.cottages[resident.homeId]!;
      if (!visible.overlaps(
        Rect.fromLTWH(home.x * 12.0, home.y * 12.0 - 14, 18, 26),
      )) {
        continue;
      }
      final still = game.reducedMotion || colony.speed == 0;
      for (var i = 0; i < 3; i++) {
        final t = still
            ? (.2 + i * .23)
            : (game.presentation.time / 3 +
                      i / 3 +
                      Appearance.identityHash(resident.homeId) % 13 / 13) %
                  1;
        final fade = still ? .8 : math.sin(t * math.pi);
        final text = TextPainter(
          text: TextSpan(
            text: 'z',
            style: TextStyle(
              fontFamily: 'BigBlue',
              fontSize: 3.5,
              color: const Color(0xffd5e6ed).withValues(alpha: fade),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        text.paint(
          canvas,
          Offset((home.x + .65) * 12 + t * 5, home.y * 12 - 3 - t * 11),
        );
      }
    }
  }

  void drawVessels(Canvas canvas, Rect visible) {
    final town = game.region?.active;
    if (town != null) {
      for (final b in town.mine.loads.values) {
        if (!b.travelling || b.route.isEmpty) continue;
        final i = b.distance.floor(),
            a = b.route[i],
            z = b.route[math.min(i + 1, b.route.length - 1)],
            f = b.distance - i;
        final x = (a.x + (z.x - a.x) * f) * 12.0,
            y = (a.y + (z.y - a.y) * f) * 12.0;
        if (!visible.overlaps(Rect.fromLTWH(x, y, 12, 12))) continue;
        game.art[MineArt.crop(2, a.x == z.x ? 68 : 67)]?.render(
          canvas,
          position: Vector2(x, y),
          size: Vector2.all(12),
          overridePaint: Paint()
            ..filterQuality = FilterQuality.none
            ..colorFilter = ColorFilter.mode(
              b.loaded ? const Color(0xffdbc48e) : const Color(0xff8f9690),
              BlendMode.srcIn,
            ),
        );
      }
    }
    for (final pose in caravanPoses(game.colony, game.region)) {
      if (!visible.overlaps(pose.bounds)) continue;
      game.art[pose.sprite]?.render(
        canvas,
        position: Vector2(pose.position.dx, pose.position.dy),
        size: Vector2.all(12),
        overridePaint: Paint()
          ..filterQuality = FilterQuality.none
          ..isAntiAlias = false
          ..colorFilter = const ColorFilter.mode(
            Color(0xffd3bd87),
            BlendMode.srcIn,
          ),
      );
    }
    for (final vessel in vesselPoses(game.colony, game.region)) {
      if (!visible.overlaps(vessel.bounds)) continue;
      game.art[vessel.sprite]?.render(
        canvas,
        position: Vector2(vessel.position.dx, vessel.position.dy),
        size: Vector2.all(12),
        overridePaint: Paint()
          ..filterQuality = FilterQuality.none
          ..isAntiAlias = false
          ..colorFilter = ColorFilter.mode(
            vessel.sailing ? const Color(0xfff0d799) : const Color(0xffd9bd8a),
            BlendMode.srcIn,
          ),
      );
    }
  }

  void drawLandscape(Canvas canvas, Landscape scene, {Rect? visible}) {
    final builds = game.terrainChunks.builds;
    final watch = game.profile ? (Stopwatch()..start()) : null;
    final bounds = Rect.fromLTWH(
      scene.left * 12.0,
      scene.top * 12.0,
      scene.width * 12.0,
      scene.height * 12.0,
    );
    canvas.drawRect(
      bounds.inflate(2),
      Paint()..color = const Color(0xff56634a),
    );
    canvas.drawRect(bounds, Paint()..color = const Color(0xff2e4032));
    if (!game.terrainChunks.draw(
      canvas,
      scene,
      game.colony.season,
      visible: visible,
      background: const Color(0xff2e4032),
      paintCells: (layer, cells) => drawLandscapeCells(layer, scene, cells),
    )) {
      drawLandscapeCells(canvas, scene, scene.cells);
    }
    if (watch != null && game.terrainChunks.builds != builds) {
      game.recordTiming('sceneBake', watch.elapsedMicroseconds);
    }
    final arrival = scene.arrival;
    canvas.drawRect(
      Rect.fromLTWH(-4, arrival.y * 12 + 4, 2, 4),
      Paint()..color = gold,
    );
  }

  void drawLandscapeCells(
    Canvas canvas,
    Landscape scene,
    Iterable<Cell> cells,
  ) {
    for (final c in cells) {
      final l = scene.at(c), x = c.x * 12.0, y = c.y * 12.0;
      drawGround(canvas, scene, c, l.terrain);
      if (l.trace == Trace.pad) {
        canvas.drawRect(
          Rect.fromLTWH(x + 1, y + 3, 10, 9),
          Paint()..color = const Color(0xff625b40),
        );
        frame(canvas, 'dirt', c, const Color(0xff82734e));
      } else if (l.trace == Trace.scar) {
        canvas.drawRect(
          Rect.fromLTWH(x + 2, y + 5, 8, 2),
          Paint()..color = const Color(0xff6e7050),
        );
        canvas.drawRect(
          Rect.fromLTWH(x + 4, y + 3, 2, 6),
          Paint()..color = const Color(0xff575f42),
        );
      }
      if (l.scenery == Scenery.vegetables) {
        frame(canvas, 'vegetables', c, const Color(0xff9f9f5a));
      }
      if (l.path) road(canvas, scene, c);
    }
    for (final c in cells) {
      final l = scene.at(c);
      if (l.cottage != null) {
        cottage(canvas, scene, c, l.cottage!, groundOnly: true);
      }
    }
  }

  void drawGround(Canvas canvas, Landscape scene, Cell cell, Terrain terrain) {
    drawings.ground(
      canvas,
      scene,
      cell,
      transition: game.terrainChunks.biomeTransitions.at(cell, terrain),
    );
  }

  @override
  void render(Canvas canvas) {
    final stroke = game.session.stroke;
    // removals stay provisional: residents still use the committed roads.
    final scene = stroke?.tool == Tool.remove
        ? game.session.world
        : game.session.view;
    drawings.season = game.colony.season;
    if (!identical(scene, _cachedScene)) {
      _cachedScene = scene;
      _objectView = null;
      _objectGrid.clear();
      for (final c in scene.cells) {
        final lot = scene.at(c);
        if (lot.cottage != null ||
            lot.place != null ||
            lot.scenery == Scenery.oak) {
          _objectGrid.add(c, Offset(c.x * 12.0, c.y * 12.0));
        }
      }
    }
    final parcel = scene.parcel;
    final paint = Paint()
      ..filterQuality = FilterQuality.none
      ..isAntiAlias = false;
    final imageBounds = Rect.fromLTWH(
      scene.left * 12.0 - 6,
      scene.top * 12.0 - 6,
      scene.width * 12.0 + 12,
      scene.height * 12.0 + 12,
    );
    void terrain(Canvas layer, Rect area) =>
        drawLandscape(layer, scene, visible: area);
    if (parcel != null && game.revealingParcel) {
      final revealWatch = game.profile ? (Stopwatch()..start()) : null;
      final revealView = game.camera.visibleWorldRect.inflate(12);
      final area = Rect.fromLTWH(
        parcel.start * 12.0,
        parcel.top * 12.0,
        parcel.width * 12.0,
        parcel.height * 12.0,
      );
      final bounds = Rect.fromLTWH(
        scene.left * 12.0 - 6,
        scene.top * 12.0 - 6,
        scene.width * 12.0 + 12,
        scene.height * 12.0 + 12,
      );
      canvas.save();
      canvas.clipPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRect(bounds),
          Path()..addRect(area),
        ),
      );
      terrain(canvas, revealView);
      canvas.restore();
      canvas.save();
      canvas.clipRect(area);
      canvas.drawRect(area, Paint()..color = const Color(0xff162624));
      final left = math.max(parcel.start, (revealView.left / 12).floor()),
          right = math.min(parcel.right, (revealView.right / 12).ceil()),
          top = math.max(parcel.top, ((revealView.top - 7) / 12).floor()),
          bottom = math.min(parcel.bottom, (revealView.bottom / 12).ceil());
      for (var y = top; y < bottom; y++) {
        for (var x = left; x < right; x++) {
          final cell = Cell(x, y);
          final t =
              ((game.parcelRevealAge - game.parcelRevealDelay(cell, parcel)) /
                      .65)
                  .clamp(0.0, 1.0);
          if (t == 0) continue;
          final rise = 7 * (1 - t) * (1 - t);
          final destination = Rect.fromLTWH(x * 12.0, y * 12.0 + rise, 12, 12);
          if (!revealView.overlaps(destination)) continue;
          if (!game.terrainChunks.drawTile(
            canvas,
            cell,
            destination,
            paint..color = Color.fromRGBO(255, 255, 255, t),
          )) {
            canvas.save();
            canvas.clipRect(destination);
            canvas.saveLayer(destination, paint);
            canvas.translate(0, rise);
            drawLandscapeCells(canvas, scene, [
              for (var dy = y - 1; dy <= y + 1; dy++)
                for (var dx = x - 1; dx <= x + 1; dx++)
                  if (scene.contains(Cell(dx, dy))) Cell(dx, dy),
            ]);
            canvas.restore();
            canvas.restore();
          }
        }
      }
      canvas.restore();
      if (revealWatch != null) {
        game.recordTiming('parcelRevealPaint', revealWatch.elapsedMicroseconds);
      }
    } else {
      final ratio = PlatformDispatcher.instance.views.first.devicePixelRatio;
      final pixelScale = game.camera.viewfinder.zoom * ratio;
      final scale = pixelScale.round();
      // gestures keep the original terrain path, without raster builds or cached sampling.
      if (game.cameraGesture ||
          (pixelScale - scale).abs() > 1e-6 ||
          !game.terrainView.drawScene(
            canvas,
            (scene, game.colony.season, scene.connectivityRevision),
            imageBounds,
            game.camera.visibleWorldRect,
            scale,
            allowBuild: stroke == null,
            paint: terrain,
          )) {
        terrain(canvas, game.camera.visibleWorldRect);
      }
    }
    final visible = game.camera.visibleWorldRect.inflate(14);
    updateObjectView(scene, visible);
    if (scene.generation?.preset != EnvironmentPreset.caverns) {
      for (final side in LandDirection.values.where(scene.canExpand)) {
        final area = scene.adjoining(side, EnvironmentPreset.plains);
        final rect = Rect.fromLTWH(
          area.start * 12.0,
          area.top * 12.0,
          area.width * 12.0,
          area.height * 12.0,
        );
        if (!visible.overlaps(rect)) continue;
        canvas.drawRect(rect, Paint()..color = const Color(0xff172724));
        canvas.drawRect(
          rect.deflate(1),
          Paint()
            ..color = const Color(0xff9b9167)
            ..style = PaintingStyle.stroke
            ..strokeWidth = .5,
        );
        final label = expansionLabel(side, rect.width - 12);
        label.paint(
          canvas,
          rect.center - Offset(label.width / 2, label.height / 2),
        );
      }
    }
    if (game.region?.journeyVersion == 1) {
      if (!identical(_lifeWorld, scene)) {
        _lifeWorld = scene;
        _lifeView = null;
        if (game.profile) game.lifeLayoutBuilds++;
        _lifeGrid.clear();
        for (final e in FrontierLifeArt.world(
          scene,
          game.region!.localFinds,
        ).entries) {
          _lifeGrid.add((
            e.key,
            e.value,
          ), Offset(e.key.x * 12.0, e.key.y * 12.0));
        }
      }
      if (_lifeView != visible) {
        _lifeView = visible;
        _lifePicture?.dispose();
        final recorder = PictureRecorder(), layer = Canvas(recorder);
        _lifeCount = 0;
        _districtCount = 0;
        for (final (cell, name) in _lifeGrid.query(visible)) {
          final sprite = game.art[name];
          if (sprite == null) continue;
          sprite.render(
            layer,
            position: Vector2(cell.x * 12.0, cell.y * 12.0),
            size: Vector2.all(12),
          );
          _lifeCount++;
          if (name.startsWith('district-')) _districtCount++;
        }
        _lifePicture = recorder.endRecording();
        if (game.profile) game.lifeViewportBuilds++;
      }
      if (game.profile) {
        game.lifeVisibleProps = _lifeCount;
        game.lifeDistrictVisibleProps = _districtCount;
      }
      if (_lifePicture case final picture?) canvas.drawPicture(picture);
    }
    if (game.profile) game.lifeQueryChecks = _lifeGrid.examined;
    if (game.region?.journeyVersion != 1 && _lifeWorld != null) {
      _lifeWorld = null;
      _lifeView = null;
      _lifePicture?.dispose();
      _lifePicture = null;
      _lifeCount = 0;
      _lifeGrid.clear();
      if (game.profile) {
        game.lifeVisibleProps = 0;
        game.lifeDistrictVisibleProps = 0;
      }
    }
    for (final find in game.region?.localFinds ?? <FrontierFind>[]) {
      if (!find.visibleIn(scene)) continue;
      final rect = Rect.fromLTWH(
        find.cell.x * 12.0,
        find.cell.y * 12.0,
        12,
        12,
      );
      if (!visible.overlaps(rect)) continue;
      game.art[find.sprite]?.render(
        canvas,
        position: Vector2(rect.left, rect.top),
        size: Vector2.all(12),
        overridePaint: Paint()
          ..filterQuality = FilterQuality.none
          ..isAntiAlias = false
          ..colorFilter = ColorFilter.mode(
            find.kind == FrontierKind.treasure
                ? const Color(0xffe4ca86)
                : const Color(0xffb8b99a),
            BlendMode.srcIn,
          ),
      );
    }
    drawVessels(canvas, visible);
    if (game.region != null &&
        game.region!.geography
            .neighbours(game.region!.activeId)
            .any((e) => e.terrain == 'shaft')) {
      canvas.drawRect(
        const Rect.fromLTWH(13, 181, 10, 10),
        Paint()..color = const Color(0xff242332),
      );
      frame(
        canvas,
        'cave-entrance',
        const Cell(1, 15),
        scene.activePaths.contains(const Cell(1, 15))
            ? const Color(0xffd2bb86)
            : const Color(0xff92756d),
      );
    }
    if (game.debugOverlay) {
      final grid = Paint()
        ..color = const Color(0x407f9176)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .25
        ..isAntiAlias = false;
      for (
        var y = math.max(scene.top, (visible.top / 12).floor());
        y < math.min(scene.bottom, (visible.bottom / 12).ceil());
        y++
      ) {
        for (
          var x = math.max(scene.left, (visible.left / 12).floor());
          x < math.min(scene.right, (visible.right / 12).ceil());
          x++
        ) {
          final cell = Cell(x, y),
              rect = Rect.fromLTWH(x * 12.0, y * 12.0, 12, 12);
          canvas.drawRect(rect, grid);
          if (scene.at(cell).path) {
            canvas.drawRect(
              rect.deflate(.4),
              Paint()
                ..color = scene.activePaths.contains(cell)
                    ? const Color(0x506bbf74)
                    : const Color(0x80dc8065),
            );
          }
        }
      }
      final paint = Paint()
        ..color = const Color(0xcc88c5e0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .5;
      for (final person
          in game.colony.actors
              .where((p) => visible.contains(Offset(p.x * 12, p.y * 12)))
              .take(32)) {
        final path = Path()..moveTo(person.x * 12, person.y * 12);
        for (final c in person.route.take(24)) {
          path.lineTo((c.x + .5) * 12, (c.y + .5) * 12);
        }
        canvas.drawPath(path, paint);
      }
    }
    final hazard = game.colony.incident;
    if (hazard != null &&
        [
          IncidentKind.flood,
          IncidentKind.coldSnap,
          IncidentKind.caveObstruction,
        ].contains(hazard.kind)) {
      for (final c in hazard.flood) {
        final rect = Rect.fromLTWH(c.x * 12.0 + .5, c.y * 12.0 + .5, 11, 11);
        if (!visible.overlaps(rect)) continue;
        final lot = scene.at(c),
            elevated =
                lot.path &&
                (lot.bridge != null ||
                    [RoadKind.stone, RoadKind.causeway].contains(lot.road) ||
                    hazard.kind == IncidentKind.caveObstruction &&
                        lot.road == RoadKind.lantern);
        canvas.drawRect(
          rect,
          Paint()
            ..style = elevated ? PaintingStyle.stroke : PaintingStyle.fill
            ..strokeWidth = .5
            ..color = Color(
              hazard.kind == IncidentKind.caveObstruction
                  ? (hazard.state == 'warning' ? 0x24c6a481 : 0x77b99d87)
                  : hazard.state == 'warning'
                  ? 0x2456b9cf
                  : 0x7756a7c6,
            ),
        );
        canvas.drawLine(
          rect.bottomLeft,
          rect.bottomRight,
          Paint()
            ..color = const Color(0xffa5d0cc)
            ..strokeWidth = .7,
        );
      }
    }
    final people =
        game
            .visibleActors(visible)
            .where(
              (entry) =>
                  (entry.$2 < 1 || game.residentOutside(entry.$1)) &&
                  visible.contains(Offset(entry.$1.x * 12, entry.$1.y * 12)),
            )
            .map((entry) => (entry, game.actorPosition(entry.$1).dy))
            .toList()
          ..sort((a, b) => a.$2.compareTo(b.$2));
    final animals = outdoorAnimals(scene, visible).toList()
      ..sort((a, b) => a.feet.dy.compareTo(b.feet.dy));
    var actor = 0, animal = 0;
    final band = <(Resident, double)>[];
    void actorsThrough(double depth) {
      while (animal < animals.length && animals[animal].feet.dy <= depth) {
        final pose = animals[animal++];
        while (actor < people.length && people[actor].$2 <= pose.feet.dy) {
          band.add(people[actor++].$1);
        }
        peopleBand(canvas, band);
        band.clear();
        animalSprite(canvas, pose);
      }
      while (actor < people.length && people[actor].$2 <= depth) {
        band.add(people[actor++].$1);
      }
      peopleBand(canvas, band);
      band.clear();
    }

    for (final c in _visibleObjects) {
      if (parcel != null &&
          parcel.contains(c.x, c.y) &&
          game.revealingParcel &&
          game.parcelRevealAge < game.parcelRevealDelay(c, parcel) + .65) {
        continue;
      }
      if (!visible.overlaps(
        Rect.fromLTWH(
          c.x * 12.0,
          c.y * 12.0,
          scene.at(c).place == Place.wideFrontierGate ? 24 : 12,
          12,
        ),
      )) {
        continue;
      }
      actorsThrough((c.y + 1) * 12.0);
      final l = scene.at(c);
      if (l.cottage != null) {
        cottage(canvas, scene, c, l.cottage!, bodyOnly: true);
      } else if (l.place != null) {
        place(canvas, scene, c);
      } else {
        frame(
          canvas,
          [
                EnvironmentPreset.sunlands,
                EnvironmentPreset.tidalIsles,
              ].contains(scene.biomeAt(c))
              ? 'habitat-palm-a'
              : [
                  EnvironmentPreset.pineUplands,
                  EnvironmentPreset.tundra,
                ].contains(scene.biomeAt(c))
              ? 'spruce'
              : game.colony.season == Season.winter
              ? 'oak-winter'
              : 'oak',
          c,
          game.colony.season == Season.autumn
              ? const Color(0xffad874f)
              : game.colony.season == Season.winter
              ? const Color(0xffa9b7af)
              : green,
        );
      }
      buildingHistory(canvas, c, l);
    }
    actorsThrough(double.infinity);
    if (stroke != null) {
      if (stroke.tool == Tool.bridge &&
          stroke.bridgeStart != null &&
          game.preview != null) {
        for (final c in cardinalStroke(
          stroke.bridgeStart!,
          game.preview!.cell,
        )) {
          canvas.drawRect(
            Rect.fromLTWH(c.x * 12.0 + 1, c.y * 12.0 + 1, 10, 10),
            Paint()
              ..color =
                  (stroke.firstInvalid == null ? gold : const Color(0xffd39073))
                      .withValues(alpha: .5)
              ..style = PaintingStyle.stroke
              ..strokeWidth = .5,
          );
        }
      }
      for (final c in stroke.changed) {
        final removed = stroke.tool == Tool.remove;
        final rect = Rect.fromLTWH(c.x * 12.0 + .5, c.y * 12.0 + .5, 11, 11);
        canvas.drawRect(
          rect,
          Paint()
            ..color = (removed ? const Color(0xffd39073) : gold).withValues(
              alpha: .13,
            ),
        );
        canvas.drawRect(
          rect,
          Paint()
            ..color = removed ? const Color(0xffd39073) : gold
            ..style = PaintingStyle.stroke
            ..strokeWidth = .4,
        );
        if (removed) {
          canvas.drawLine(
            rect.topLeft,
            rect.bottomRight,
            Paint()
              ..color = const Color(0xffd39073)
              ..strokeWidth = .5,
          );
        }
      }
    }
    final plan = game.preview;
    if (plan != null && scene.contains(plan.cell)) {
      final c = plan.cell, x = c.x * 12.0, y = c.y * 12.0;
      final color = plan.valid ? gold : const Color(0xffe1987b);
      if (plan.valid && stroke == null) {
        final next = plan.after!;
        for (final n in plan.affected) {
          if (n == c) continue;
          final lot = next.at(n);
          canvas.drawRect(
            Rect.fromLTWH(n.x * 12.0, n.y * 12.0, 12, 12),
            Paint()..color = const Color(0xff2e4032),
          );
          drawGround(canvas, next, n, lot.terrain);
          if (lot.path) road(canvas, next, n);
          if (lot.cottage != null) cottage(canvas, next, n, lot.cottage!);
          canvas.drawRect(
            Rect.fromLTWH(n.x * 12.0 + 1, n.y * 12.0 + 1, 10, 10),
            Paint()
              ..color = gold.withValues(alpha: .55)
              ..style = PaintingStyle.stroke
              ..strokeWidth = .35,
          );
        }
        if (game.tool == Tool.clear || game.tool == Tool.plant) {
          canvas.drawRect(
            Rect.fromLTWH(x, y, 12, 12),
            Paint()..color = const Color(0xff2e4032),
          );
          final lot = next.at(c);
          drawGround(canvas, next, c, lot.terrain);
          if (lot.scenery == Scenery.oak) {
            frame(canvas, 'oak', c, green, opacity: .8);
          }
        }
        if (next.at(c).path) road(canvas, next, c, opacity: .8);
        if (next.at(c).place != null) {
          place(canvas, next, c, opacity: .75);
        }
        if (next.at(c).cottage != null) {
          cottage(canvas, next, c, next.at(c).cottage!, opacity: .75);
        }
      }
      if (plan.movingFrom != null) {
        final from = plan.movingFrom!;
        canvas.drawRect(
          Rect.fromLTWH(from.x * 12.0, from.y * 12.0, 12, 12),
          Paint()..color = gold.withValues(alpha: .2),
        );
      }
      canvas.drawRect(
        Rect.fromLTWH(x + .5, y + .5, 11, 11),
        Paint()..color = color.withValues(alpha: .13),
      );
      canvas.drawRect(
        Rect.fromLTWH(x + .5, y + .5, 11, 11),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = .5
          ..isAntiAlias = false,
      );
    }
    for (final p in game._pulses) {
      final a = (1 - p.age / .3).clamp(0.0, 1.0);
      final color = p.valid ? gold : const Color(0xffee9873);
      canvas.drawRect(
        Rect.fromLTWH(
          p.cell.x * 12.0 + 1,
          p.cell.y * 12.0 + 1,
          10,
          10,
        ).inflate(p.age * (p.removed ? 7 : 3)),
        Paint()
          ..color = color.withValues(alpha: a)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .6,
      );
      if (p.valid) {
        for (var i = 0; i < 4; i++) {
          final angle = i * math.pi / 2 + .6;
          final r = p.age * 13;
          canvas.drawRect(
            Rect.fromLTWH(
              p.cell.x * 12 + 6 + math.cos(angle) * r,
              p.cell.y * 12 + 6 + math.sin(angle) * r,
              .8,
              .8,
            ),
            Paint()..color = color.withValues(alpha: a),
          );
        }
      }
    }
    drawSleep(canvas, visible);
    final notice = game._notice;
    if (notice != null) {
      final text = TextPainter(
        text: TextSpan(
          text: notice.text,
          style: const TextStyle(
            fontFamily: 'BigBlue',
            fontSize: 3,
            color: Color(0xfff3d9a0),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 110);
      final origin = Offset(notice.cell.x * 12.0, notice.cell.y * 12.0 - 7);
      canvas.drawRect(
        origin & Size(text.width + 2, text.height + 1),
        Paint()..color = const Color(0xee202a25),
      );
      text.paint(canvas, origin + const Offset(1, 0));
    }
  }

  void buildingHistory(Canvas canvas, Cell c, Lot lot) {
    final id = lot.buildingId;
    if (id == null) return;
    final state = game.colony.status(id), x = c.x * 12.0, y = c.y * 12.0;
    if (state?.scorched == true) {
      canvas.drawRect(
        Rect.fromLTWH(x + 1, y + 10, 10, 2),
        Paint()..color = const Color(0xff393c32),
      );
    }
    if ((state?.health ?? 100) < 100) {
      canvas.drawLine(
        Offset(x + 4, y + 4),
        Offset(x + 7, y + 10),
        Paint()
          ..color = const Color(0xff392f2b)
          ..strokeWidth = 1,
      );
      canvas.drawRect(
        Rect.fromLTWH(x + 9, y + 1, 2, 2),
        Paint()
          ..color = state!.usable
              ? const Color(0xffd9b974)
              : const Color(0xffcc856c),
      );
    }
    if (state?.developed == true) {
      if (lot.cottage != null) {
        for (final dx in [1.0, 9.0]) {
          canvas.drawRect(
            Rect.fromLTWH(x + dx, y + 9, 2, 1),
            Paint()..color = const Color(0xffdbba88),
          );
          canvas.drawRect(
            Rect.fromLTWH(x + dx, y + 8, 1, 1),
            Paint()..color = const Color(0xffa9b982),
          );
        }
      } else {
        canvas.drawRect(
          Rect.fromLTWH(x + 1, y + 10, 3, 1),
          Paint()..color = const Color(0xffc4ab7b),
        );
        canvas.drawRect(
          Rect.fromLTWH(x + 2, y + 9, 1, 1),
          Paint()..color = const Color(0xffa1b27d),
        );
      }
    }
    final site = game.colony.incident?.fires
        .where((f) => f.building == id && f.heat > 0)
        .firstOrNull;
    if (site != null) {
      if (game.colony.incident!.state != 'warning') {
        final shift = game.reducedMotion
            ? 0.0
            : math.sin(game.colony.clock * 7 + c.x) * .5;
        canvas.save();
        canvas.translate(0, shift);
        game.art['flame']?.render(
          canvas,
          position: Vector2(x, y - 4),
          size: Vector2.all(12),
          overridePaint: Paint()
            ..filterQuality = FilterQuality.none
            ..isAntiAlias = false
            ..colorFilter = const ColorFilter.mode(
              Color(0xffffcb79),
              BlendMode.srcIn,
            ),
        );
        canvas.drawRect(
          Rect.fromLTWH(x + 1, y, 10, 11),
          Paint()
            ..color = const Color(0xffdb9c67)
            ..style = PaintingStyle.stroke
            ..strokeWidth = .35,
        );
        canvas.restore();
      }
      final lift = game.reducedMotion ? 0.0 : game.colony.clock % 1 * 3;
      canvas.drawRect(
        Rect.fromLTWH(x + 5, y - 2 - lift, 3, 2),
        Paint()..color = const Color(0xaaafb2a1),
      );
    }
    if (state != null &&
        state.repairedAt >= 0 &&
        game.colony.clock - state.repairedAt < 2) {
      canvas.drawRect(
        Rect.fromLTWH(x, y, 12, 12),
        Paint()
          ..color = gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = .5,
      );
    }
  }

  Landscape? _lifeWorld;
  Rect? _lifeView;
  Picture? _lifePicture;
  int _lifeCount = 0, _districtCount = 0;

  final _lifeGrid = SpatialGrid<(Cell, String)>();
  final _atlasRects = List<Rect>.generate(
    (Appearance.renderBodies.length +
            WorkAppearance.poses.length +
            Appearance.frontierBodies.length +
            Appearance.regionalBodies.length) *
        8,
    (i) => Rect.fromLTWH(
      i % 8 * 52.0,
      (i ~/ 8 + (i >= 32 ? 1 : 0)) * 52.0,
      52,
      52,
    ),
    growable: false,
  );
  final _peoplePaint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;
  void peopleBand(Canvas canvas, List<(Resident, double)> people) {
    final atlas = game.residentAtlas;
    if (people.isEmpty || atlas == null) return;
    const scale = 12 / 48;
    final transforms = <RSTransform>[], rects = <Rect>[], colors = <Color>[];
    for (final (r, alpha) in people) {
      final pose = game.pose(r), feet = pose.feet;
      final resolved = Appearance.resolveBody(r.bodyId);
      final color = alpha == 1
          ? const Color(0xffffffff)
          : Color.fromRGBO(255, 255, 255, alpha);
      transforms.add(
        RSTransform(scale, 0, feet.dx - 26 * scale / 2, feet.dy - .4),
      );
      rects.add(const Rect.fromLTWH(0, 208, 26, 7));
      colors.add(color);
      final work = WorkAppearance.index(r, game.colony.world);
      final body = work == null
          ? Appearance.regionalBodies.contains(resolved)
                ? Appearance.renderBodies.length +
                      WorkAppearance.poses.length +
                      Appearance.frontierBodies.length +
                      Appearance.regionalBodies.indexOf(resolved)
                : Appearance.frontierBodies.contains(resolved)
                ? Appearance.renderBodies.length +
                      WorkAppearance.poses.length +
                      Appearance.frontierBodies.indexOf(resolved)
                : Appearance.renderBodies.indexOf(resolved)
          : Appearance.renderBodies.length + work;
      final index =
          (body * 4 + r.palette.clamp(0, 3)) * 2 + (pose.facing < 0 ? 1 : 0);
      transforms.add(
        RSTransform.fromComponents(
          rotation: -pose.lean * pose.facing,
          scale: scale,
          anchorX: 26,
          anchorY: 50,
          translateX: feet.dx,
          translateY: feet.dy - pose.lift,
        ),
      );
      rects.add(_atlasRects[index]);
      colors.add(color);
    }
    canvas.drawAtlas(
      atlas,
      transforms,
      rects,
      colors,
      BlendMode.modulate,
      null,
      _peoplePaint,
    );
    for (final (r, alpha) in people) {
      personAccents(canvas, r, alpha);
    }
  }

  void personAccents(Canvas canvas, Resident r, double alpha) {
    final pose = game.pose(r), position = pose.feet;
    if (r.safetyRole != null) {
      final target = game.colony.buildingCell(r.safetyTarget);
      canvas.drawCircle(
        position + const Offset(0, -7),
        .9,
        Paint()
          ..color = r.safetyRole == 'fire' ? const Color(0xff93cdd0) : gold,
      );
      if (r.activity == Activity.responding &&
          target != null &&
          r.safetyRole == 'fire') {
        canvas.drawLine(
          position + const Offset(1, -3),
          Offset((target.x + .5) * 12, (target.y + .5) * 12),
          Paint()
            ..color = const Color(0xff93cdd0)
            ..strokeWidth = .6,
        );
      }
    }
    if (r.activity != Activity.working &&
        !(pose.gesture > .25 &&
            [Activity.socialising, Activity.gathering].contains(r.activity)) &&
        r.flash <= 0 &&
        game.inspectedResident != r.homeId) {
      return;
    }
    canvas.save();
    canvas.translate(position.dx, position.dy);
    if (game.inspectedResident == r.homeId) {
      canvas.drawOval(
        const Rect.fromLTWH(-3, -1, 6, 2),
        Paint()
          ..color = gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = .4,
      );
    }
    canvas.translate(0, -pose.lift);
    canvas.scale(pose.facing, 1);
    canvas.skew(pose.lean, 0);
    if (r.activity == Activity.working) {
      if (game.colony.kind(r.workId) == Place.garden &&
          r.workProgress > 0 &&
          game.colony.special?.kind == SpecialKind.harvest &&
          game.colony.special!.active(game.colony.clock)) {
        canvas.drawRect(
          const Rect.fromLTWH(-3, -6, 1, 1),
          Paint()..color = gold,
        );
      }
      if (game.colony.kind(r.workId)?.craftsWares == true) {
        canvas.drawRect(
          Rect.fromLTWH(3, -3 + pose.gesture, 2, .8),
          Paint()..color = const Color(0xffb5c8bf),
        );
      }
      canvas.drawLine(
        Offset(2, -4),
        Offset(4, -1.3 + pose.gesture * 1.2),
        Paint()
          ..color = const Color(0xffd6b97b).withValues(alpha: alpha)
          ..strokeWidth = .7,
      );
    } else if (pose.gesture > .25 &&
        [Activity.socialising, Activity.gathering].contains(r.activity)) {
      canvas.drawRect(
        Rect.fromLTWH(3.4, -5 - pose.gesture, .7, 1.4),
        Paint()..color = const Color(0xffe7bd91).withValues(alpha: alpha),
      );
    }
    canvas.restore();
    final home = game.session.world.cottages[r.homeId];
    if (r.flash > 0 && home != null) {
      canvas.drawRect(
        Rect.fromLTWH(
          home.x * 12.0 + .5,
          home.y * 12.0 + .5,
          11,
          11,
        ).inflate((1 - r.flash) * 2),
        Paint()
          ..color = gold.withValues(alpha: r.flash)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .5,
      );
    }
  }

  @override
  void onRemove() {
    _lifePicture?.dispose();
    game.terrainChunks.clear();
    game.terrainView.clear();
    for (final (_, label) in _expansionLabels.values) {
      label.dispose();
    }
    _expansionLabels.clear();
    super.onRemove();
  }
}
