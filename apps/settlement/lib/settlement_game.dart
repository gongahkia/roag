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
import 'technology.dart';
import 'reasons.dart';
import 'speech.dart';
import 'appearance.dart';
import 'actor_atlas.dart';
import 'work_appearance.dart';
import 'resident_presentation.dart';
import 'outdoor_animals.dart';
import 'wilderness_motion.dart';
import 'special_event.dart';
import 'build_art.dart';
import 'build_planning.dart';
import 'almanac_records.dart';
import 'terrain_view_cache.dart';
import 'canopy_rows.dart';
import 'climate.dart';
import 'region.dart';
import 'vessel_presentation.dart';
import 'interior.dart';
import 'terrain_chunks.dart';
import 'spatial_grid.dart';
import 'regional_viewport.dart';

class _LandPan {
  static const duration = 1.5;
  final Vector2 origin, destination;
  final double startZoom, endZoom;
  final String? town;
  final List<Vector2> crossings;
  double elapsed = 0;
  _LandPan(
    this.origin,
    this.destination,
    this.startZoom,
    this.endZoom, {
    this.town,
    this.crossings = const [],
  });

  late final _points = [origin, ...crossings, destination];
  late final _lengths = [
    for (var i = 1; i < _points.length; i++)
      _points[i].distanceTo(_points[i - 1]),
  ];
  late final _length = _lengths.fold<double>(
    0,
    (total, length) => total + length,
  );

  Vector2 position(double progress) {
    if (crossings.isEmpty) return origin + (destination - origin) * progress;
    var remaining = progress * _length;
    for (var i = 0; i < _lengths.length; i++) {
      final length = _lengths[i];
      if (length > 0 && remaining < length) {
        return _points[i] +
            (_points[i + 1] - _points[i]) * (remaining / length);
      }
      remaining -= length;
    }
    return destination;
  }
}

class SettlementGame extends FlameGame {
  Colony colony;
  SettlementRegion? region;
  LandscapeSession get session => colony.session;
  final void Function(Placement?) onPreview;
  final void Function()? onReady;
  Colony get residents => colony;
  final void Function()? onState, onCheckpoint;
  final void Function(String, Offset)? onEnterTown;
  late SpeechDirector speech = _newSpeech();
  SpeechDirector _newSpeech() =>
      SpeechDirector(seed: colony.world.seed ^ (colony.clock * 20).round());
  bool inspectMode = false, reducedMotion = false, menuVisible = false;
  bool _modalBackdropVisible = false, _capturingBackdrop = false;
  Image? _modalBackdrop;
  int _backdropRevision = 0;
  bool cameraGesture = false;
  _LandPan? _landPan;
  RegionalViewport? _regionalViewport;
  String? _viewportTown;
  RegionalViewport? get regionalViewport {
    final current = region;
    if (current == null ||
        !current.connectedCharters ||
        current.towns.length < 2) {
      return null;
    }
    final land = current.surveyedLand;
    if (identical(_regionalViewport?.land, land) &&
        _regionalViewport!.bounds.containsKey(current.activeId)) {
      return _regionalViewport;
    }
    if (identical(_viewportLand, land) && _viewportTown == current.activeId) {
      return null;
    }
    _viewportTown = current.activeId;
    _viewportLand = land;
    final group = land.group(current.activeId);
    _regionalViewport = group.length > 1 ? RegionalViewport(land, group) : null;
    return _regionalViewport;
  }

  Object? _viewportLand;

  bool get travellingBetweenTowns => _landPan?.town != null;
  bool discoveryVisible = false;
  bool playerPaused = false;
  BuildSelection? selection;
  bool interiorVisible = false;
  Cell? movingFrom;
  ResidentPresentation presentation = ResidentPresentation();
  String? inspectedResident, following;
  Cell? inspectedCell;
  double _stateAge = 0, _saveAge = 0, _lastCheckpointClock = 0;
  bool suspended = false;
  final terrainView = TerrainViewCache();
  final terrainChunks = TerrainChunks();
  final _actorGrid = SpatialGrid<(Resident, double)>();
  bool _actorGridReady = false;
  Iterable<(Resident, double)> visibleActors(Rect view) {
    if (!_actorGridReady) {
      _actorGrid.clear();
      for (final entry in residents.allVisible) {
        _actorGrid.add(entry, Offset(entry.$1.x * 12, entry.$1.y * 12));
      }
      _actorGridReady = true;
    }
    return _actorGrid.query(view);
  }

  Iterable<Resident> nearbyActors(Rect view) =>
      visibleActors(view)
          .map((e) => e.$1)
          .where((r) => identical(colony.actor(r.homeId), r));
  SettlementGame(
    this.colony,
    this.onPreview, {
    this.onReady,
    this.onState,
    this.onCheckpoint,
    this.onEnterTown,
  });
  Tool tool = Tool.cottage;
  Placement? preview;
  Offset? _hoverPoint;
  int? _previewBudget;
  final Map<String, Sprite> art = {};
  final AlmanacArtScope _almanacArt = AlmanacArtScope();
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
      'winter-grain',
      'winter-crock',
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
      art[name] = AlmanacSprite(
        sheet,
        _almanacArt,
        name,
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
    _landPan = null;
    following = null;
    camera.viewfinder.position = Vector2(
      foundingCameraX(canvasSize.x),
      (session.world.arrival.y + .5) * tile,
    );
    camera.viewfinder.zoom = 4;
    clampCamera();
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

  Cell? highlightedTile;

  Offset tileCenter(Cell cell) {
    final p = camera.localToGlobal(
      Vector2((cell.x + .5) * tile, (cell.y + .5) * tile),
    );
    return Offset(p.x, p.y);
  }

  void hover(Offset point) {
    if (!canvasReady) return;
    if (inspectMode && session.stroke == null) return;
    final tool = session.stroke?.tool ?? this.tool;
    _hoverPoint = point;
    final c = pick(point);
    final draft = selection?.stroke;
    if (draft?.changed.contains(c) == true ||
        session.stroke?.changed.contains(c) == true ||
        tool == Tool.bridge && session.stroke?.source != null) {
      clearPreview();
      return;
    }
    final planned =
        draft?.staged ??
        session.stroke?.staged ??
        colony.construction.projectedWorld;
    final budget = session.stroke == null
        ? session.money - (draft?.price ?? 0)
        : tool == Tool.bridge
        ? session.stroke!.budget
        : session.stroke!.budget - session.stroke!.price;
    if (preview?.cell == c &&
        identical(preview?.before, planned) &&
        _previewBudget == budget &&
        tool != Tool.repair &&
        movingFrom == null) {
      return;
    }
    _previewBudget = budget;
    preview = movingFrom == null
        ? tool == Tool.bridge && session.stroke?.bridgeStart != null
              ? evaluateBridge(
                  session.stroke!.before,
                  session.stroke!.bridgeStart!,
                  c,
                )
              : evaluate(
                  planned,
                  tool,
                  c,
                  conditions: session.conditions,
                  unsafe: session.unsafeBuilding,
                  available: session.available,
                  mountainCrew: session.mountainCrew,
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
    if (movingFrom == null && session.stroke == null && preview!.valid) {
      if (colony.construction.siteIssue(planned, ConstructionIntent(tool, c, 0))
          case final issue?) {
        preview = Placement(planned, null, c, issue);
      }
    }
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

  void pan(Offset delta) {
    _landPan = null;
    following = null;
    rememberLocalCamera();
    camera.viewfinder.position -=
        Vector2(delta.dx, delta.dy) / camera.viewfinder.zoom;
    clampCamera();
    highlightedTile = null;
    clearPreview();
    enterTownAt(camera.viewfinder.position);
  }

  void rememberLocalCamera() {
    final current = region;
    final view = camera.viewfinder, position = view.position;
    if (current != null &&
        landscapeBounds(session.world)
            .contains(Offset(position.x, position.y))) {
      current.active.camera = [position.x, position.y, view.zoom];
    }
  }

  void enterTownAt(Vector2 point) {
    final current = region;
    final layout = regionalViewport;
    if (current == null || layout == null) return;
    final origin = layout.origins[current.activeId]!;
    final destination = layout.townAt(origin + Offset(point.x, point.y));
    if (destination == null || destination == current.activeId) return;
    _enterTown(destination, layout);
  }

  bool hasLandAt(Offset point) {
    final local = camera.globalToLocal(Vector2(point.dx, point.dy));
    final position = Offset(local.x, local.y);
    if (landscapeBounds(session.world).contains(position)) return true;
    final layout = regionalViewport;
    return layout != null &&
        layout.townAt(position + layout.origins[region!.activeId]!) != null;
  }

  void enterTownAtScreen(Offset point) =>
      enterTownAt(camera.globalToLocal(Vector2(point.dx, point.dy)));

  void _enterTown(String id, RegionalViewport layout) {
    final current = region!;
    final p = camera.viewfinder.position;
    onEnterTown?.call(
      id,
      Offset(p.x, p.y) +
          layout.origins[current.activeId]! -
          layout.origins[id]!,
    );
  }

  void clampCamera() {
    final world = session.world;
    final view = camera.viewfinder;
    final layout = regionalViewport;
    view.zoom = view.zoom.clamp(Rules.minCameraZoom, Rules.maxCameraZoom);
    if (following != null) {
      centerOnFollower();
      if (following != null) return;
    }
    double center(double value, double start, double end, double pixels) {
      final half = pixels / (2 * view.zoom);
      final min = start + half, max = end - half;
      return min >= max ? (start + end) / 2 : value.clamp(min, max);
    }

    final p = camera.viewfinder.position;
    final area = layout == null
        ? landscapeBounds(world)
        : layout.extent.shift(-layout.origins[region!.activeId]!);
    var point = Offset(
      center(p.x, area.left, area.right, canvasSize.x),
      center(p.y, area.top, area.bottom, canvasSize.y),
    );
    if (layout != null) {
      final origin = layout.origins[region!.activeId]!;
      point = layout.nearestLand(point + origin) - origin;
    }
    view.position = Vector2(point.dx, point.dy);
  }

  double _lastWidth = 0;

  @override
  void onGameResize(Vector2 size) {
    final oldWidth = _lastWidth;
    _lastWidth = size.x;
    super.onGameResize(size);
    if (oldWidth != size.x) _clearBubbleText();
    _clearModalBackdrop();
    if (!canvasReady) return;
    // keep the founding road in sight when the sidebar changes width.
    final view = camera.viewfinder;
    final left = landscapeBounds(session.world).left;
    if (oldWidth > 0 &&
        following == null &&
        regionalViewport == null &&
        (view.position.x - oldWidth / (2 * view.zoom) - left).abs() < .001) {
      view.position = Vector2(left + size.x / (2 * view.zoom), view.position.y);
    }
    clampCamera();
  }

  void showModalBackdrop(bool visible) {
    _modalBackdropVisible = visible;
    _clearModalBackdrop();
  }

  void _clearModalBackdrop() {
    _backdropRevision++;
    _modalBackdrop?.dispose();
    _modalBackdrop = null;
    _capturingBackdrop = false;
  }

  void zoom(int direction, [Offset? anchor]) {
    _landPan = null;
    rememberLocalCamera();
    final p = anchor ?? Offset(size.x / 2, size.y / 2);
    final before = camera.globalToLocal(Vector2(p.dx, p.dy));
    camera.viewfinder.zoom = (camera.viewfinder.zoom + direction).clamp(
      Rules.minCameraZoom,
      Rules.maxCameraZoom,
    );
    final after = camera.globalToLocal(Vector2(p.dx, p.dy));
    camera.viewfinder.position += before - after;
    clampCamera();
    highlightedTile = null;
    clearPreview();
    enterTownAt(camera.viewfinder.position);
  }

  void feedback(Cell c, bool valid, bool removed) {
    _pulses.add(_Pulse(c, valid, removed));
    if (_pulses.length > 24) _pulses.removeAt(0);
  }

  void constructionFeedback(Set<Cell> cells, {required bool removed}) {
    final interval = (cells.length / 24).ceil();
    var index = 0;
    for (final cell in cells) {
      if (index++ % interval == 0) feedback(cell, true, removed);
    }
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
    if (!suspended && canvasReady) {
      if (_landPan != null) {
        if (cameraGesture || following != null) {
          _landPan = null;
        } else {
          _advanceLandPan(dt);
        }
      }
      final previousDay = colony.day;
      if (!discoveryVisible && !playerPaused) {
        if (region == null) {
          residents.update(dt);
        } else {
          region!.update(dt);
        }
      }
      _stateAge += dt.clamp(0.0, .1);
      _saveAge += dt.clamp(0.0, .1);
      final view = camera.visibleWorldRect.inflate(24);
      presentation.update(dt, nearbyActors(view).where(residentOutside));
      if (following != null) centerOnFollower();
      updateSpeech(dt);
      if (_stateAge >= .25 || colony.day != previousDay) {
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
    _pulses.removeWhere((p) => p.age > .45);
  }

  void resetPresentation() {
    selection = null;
    _landPan = null;
    following = null;
    speech = _newSpeech();
    _actorGridReady = false;
    presentation = ResidentPresentation();
    inspectMode = false;
    cameraGesture = false;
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
    var reason = r.feedback;
    if (reason == Reason.visitorHosting ||
        reason == Reason.visitorTrading ||
        reason == Reason.visitorTelling) {
      final visit = colony.visits[r.homeId];
      if (visit == null ||
          visit.leaving ||
          visit.completed ||
          r.activity != Activity.socialising ||
          r.destination != visit.venue ||
          colony.placeAccess(visit.venue) != r.cell ||
          !colony.staffed(visit.venue)) {
        return Reason.none;
      }
      return reason;
    }
    if (r.safetyRole != null || !colony.people.containsKey(r.homeId)) {
      return reason;
    }

    // routine complaints can outlive the failed search. Keep actual access and
    // safety warnings, and let a fresh event speak before the next search.
    final routine =
        reason == Reason.noWork ||
        reason == Reason.workFull ||
        reason == Reason.marketUnstaffed ||
        reason == Reason.noLeisure;
    if (!reason.problem || routine) {
      if (identical(colony.construction.worker, r)) return Reason.none;
      if (r.message == Reason.workDone && colony.clock - r.lastWork < 6) {
        return r.message;
      }
      if (r.message == Reason.socialDone && colony.clock - r.lastSocial < 6) {
        return r.message;
      }
      if (r.message == Reason.offWork && r.activity == Activity.workTravel) {
        return r.message;
      }
      if (reason == Reason.workDone && r.lastWork >= 0 ||
          reason == Reason.socialDone &&
              r.lastSocial >= 0 &&
              r.messagePlace != null) {
        reason = Reason.none;
      }
      if (routine &&
          (r.activity == Activity.working ||
              r.activity == Activity.workTravel)) {
        return Reason.none;
      }
      if (reason == Reason.marketUnstaffed &&
          (r.activity != Activity.socialWaiting ||
              colony.kind(r.destination) != Place.market ||
              colony.placeAccess(r.destination) != r.cell ||
              colony.staffed(r.destination))) {
        reason = Reason.noLeisure;
      }
    }
    if (reason == Reason.none && colony.society.initialised && r.arrived) {
      if (colony.society.anxiety >= 35) return Reason.communityAnxiety;
      if (colony.society.serviceAccess < .4 &&
          colony.clock - r.bornAt > Rules.grace) {
        return Reason.communityServices;
      }
      if (colony.society.relations >= 75 &&
          (r.activity == Activity.socialising ||
              r.activity == Activity.gathering)) {
        return Reason.communityCooperation;
      }
    }
    return reason == Reason.noWork &&
            colony.workplaces.isNotEmpty &&
            colony.workplaces.every((p) => colony.world.access(p.value) == null)
        ? Reason.farmsCut
        : reason;
  }

  Offset? _inspectionPoint;
  int nearbyPeople = 0;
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

  void centerOnFollower() {
    final person = colony.actor(following);
    if (person == null || !person.active) {
      following = null;
      return;
    }
    final position = actorPosition(person);
    camera.viewfinder.position = Vector2(position.dx, position.dy);
  }

  void panToLand(Cell cell, {bool keepZoom = false}) {
    following = null;
    final view = camera.viewfinder;
    final from = view.position.clone(), startZoom = view.zoom;
    if (!keepZoom) view.zoom = math.max(4.0, view.zoom);
    locate(cell);
    if (reducedMotion) return;
    final to = view.position.clone(), endZoom = view.zoom;
    if (from == to && startZoom == endZoom) return;
    view.position = from;
    view.zoom = startZoom;
    _landPan = _LandPan(from, to, startZoom, endZoom);
  }

  bool panToRegionalTown(String id, {Cell? cell}) {
    final current = region;
    final layout = regionalViewport;
    if (current == null || !current.towns.containsKey(id)) return false;
    if (id == current.activeId) {
      panToLand(cell ?? session.world.arrival);
      return true;
    }
    if (layout == null || !layout.bounds.containsKey(id)) {
      _landPan = null;
      return false;
    }
    rememberLocalCamera();
    following = null;
    clearPreview();
    highlightedTile = null;
    final town = current.towns[id]!;
    final remembered = town.camera;
    final destination = cell != null
        ? Offset((cell.x + .5) * tile, (cell.y + .5) * tile)
        : remembered == null
        ? Offset(
            foundingCameraX(canvasSize.x),
            (town.colony.world.arrival.y + .5) * tile,
          )
        : Offset(remembered[0], remembered[1]);
    final target =
        destination + layout.origins[id]! - layout.origins[current.activeId]!;
    final origin = layout.origins[current.activeId]!;
    final view = camera.viewfinder;
    _landPan = _LandPan(
      view.position.clone(),
      Vector2(target.dx, target.dy),
      view.zoom,
      remembered?[2] ?? math.max(4.0, view.zoom),
      town: id,
      crossings: [
        for (final crossing in layout.crossings(current.activeId, id))
          Vector2(crossing.dx - origin.dx, crossing.dy - origin.dy),
      ],
    );
    if (reducedMotion) _advanceLandPan(0);
    return true;
  }

  void _advanceLandPan(double dt) {
    final pan = _landPan!;
    pan.elapsed += dt.clamp(0.0, .1);
    final progress = reducedMotion
        ? 1.0
        : (pan.elapsed / _LandPan.duration).clamp(0.0, 1.0);
    final eased = progress * progress * (3 - 2 * progress);
    camera.viewfinder
      ..position = pan.position(eased)
      ..zoom = lerpDouble(pan.startZoom, pan.endZoom, eased)!;
    clampCamera();
    if (progress == 1) {
      _landPan = null;
      if (pan.town case final id?) {
        if (regionalViewport case final layout?) _enterTown(id, layout);
      }
    }
  }

  void locate(Cell c) {
    _landPan = null;
    following = null;
    camera.viewfinder.position = Vector2((c.x + .5) * 12, (c.y + .5) * 12);
    clampCamera();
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
    inspectedCell = pick(point);
    onState?.call();
  }

  void clearInspection() {
    inspectedResident = null;
    inspectedCell = null;
    _inspectionPoint = null;
    nearbyPeople = 0;
  }

  String? get inspection {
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
      return '${r.name} · ${r.peopleKind.label}\n${r.peopleKind.effect}\n${Appearance.description(r.bodyId, r.palette)}\n${r.trait.label}: ${r.trait.effect}\n${activityLabel(r.activity)}\n${colony.vitalsEnabled ? 'Condition: ${colony.vitalSummary(r)}\n' : ''}Home: Cottage ${home == null ? 'removed' : 'at ${home.x + 1}, ${home.y + 1}'}. Work: ${work == null ? 'seeking work' : '${colony.kind(r.workId)!.label} at ${work.x + 1}, ${work.y + 1}'}.\nHome: ${colony.status(r.homeId)?.label ?? 'Operational'} · Work: ${r.workId == null
          ? 'none'
          : colony.usable(r.workId)
          ? colony.status(r.workId)?.label ?? 'Operational'
          : 'Unavailable'}\n${r.safetyRole == null ? '' : 'Safety: ${r.safetyRole} · destination ${r.destination ?? 'safe road'}.\n'}$detail\nHappiness ${colony.happiness(r)} · base 50\nCommunity confidence ${colony.society.satisfaction.round()} · anxiety ${colony.society.anxiety.round()}\n${colony.society.concern}${mood.isEmpty ? '' : '\n$mood'}${requests.isEmpty ? '' : '\n$requests'}${nearbyPeople > 1 ? '\nClick again to cycle $nearbyPeople nearby people.' : ''}';
    }
    final c = inspectedCell;
    if (c == null || !session.world.contains(c)) return null;
    if (colony.construction.orderAt(c) case final order?) {
      return '${order.label} · ${(order.fraction * 100).floor()}% complete\n'
          '${colony.construction.status(order)} Right-click to cancel and return the reserved coins.';
    }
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
          ? '${place.workCapacity} work position${place.workCapacity == 1 ? '' : 's'}\n${colony.workers(id)} working · ${colony.jobs(id)} assigned. Base income · ${place.income / 1000} coin/second per actual worker.${place == Place.garden && colony.special?.kind == SpecialKind.harvest && colony.special!.active(colony.clock) ? ' Good harvest: ${Rules.exactCoins((place.income * 1.25).round())}/second.' : ''}\n'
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
              ? 'Connected Cargo Wharves on the Salt Coast or Tidal Isles automatically chart the offshore harbour. Sea trade needs a staffed Cargo Wharf at each port.\n'
              : 'The sea approach is blocked. Clear an unbridged path to the open sea.\n',
        Place.ruinCourt =>
          'Residents gather around the remains of the old column.\n',
        Place.roadLantern => '${Tool.roadLantern.purpose}\n',
        Place.inn => 'With a worker assigned, overnight guests leave at dawn and travel 10% faster for the rest of that leg.\n',
        _ => '',
      };
      return '${place.label} · $condition\n${colony.industryDescription?.call(id) ?? ''}${colony.habitatDetails(id)}${colony.civicDetails(id)}${colony.ferryDetails(id)}${preparednessInfo(id)}$work$farm$visits$trade$regional$animals${place.coveredLeisure ? 'Covered; preferred in rain.\n' : ''}${place.workCapacity > 0 ? 'Seeking reachable work · ${colony.people.values.where((r) => r.workIssue != Reason.none).length}\n' : ''}${access == null ? 'Restore a path to the arrival lane.' : 'Residents follow their routines automatically.'}';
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
        final incident = colony.incident;
        return '${incident?.title ?? 'Obstruction'} · road temporarily closed\n'
            '${incident?.kind.regionalDescription ?? 'Residents reroute or wait. Raised roads and complete bridges stay open in floods.'}';
      }
      final worn = colony.roadTravel.worn(c);
      final title = lot.road == RoadKind.dirt
          ? worn
                ? 'Well-trodden path'
                : 'Dirt path'
          : lot.road == RoadKind.stone
          ? 'Stone Road'
          : lot.road == RoadKind.mountainCut
          ? 'Mountain Cut'
          : lot.road == RoadKind.retainedPass
          ? 'Retained Pass'
          : lot.road == RoadKind.causeway
          ? 'Causeway'
          : lot.road == RoadKind.lantern
          ? 'Lantern Road'
          : 'Garden Path';
      final speed = lot.road == RoadKind.mountainCut
          ? 'Steep road exposed to rockfall and avalanches. Retain the cut to keep it open.'
          : lot.road == RoadKind.retainedPass
          ? 'Reinforced road. Retaining walls keep mountain debris off the lane.'
          : lot.road == RoadKind.causeway
          ? 'Raised approach: ordinary pace in all weather and on wet ground; remains open in floods.'
          : lot.road == RoadKind.lantern
          ? '35% quicker cavern travel; supports loose-stone passages and deters cavern wildlife.'
          : lot.road == RoadKind.stone
          ? '18% quicker travel; unaffected by wet ground or weather.'
          : worn
          ? '10% quicker in dry weather from repeated use. Rain still slows travel.'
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
      return '${staff.where(colony.ready).length}/${type!.workCapacity} trained on-call · ${staff.where((r) => r.safetyRole != null).length} responding.\n${type == Place.firehouse ? 'Up to four firefighters respond after reaching the fire.' : 'One guard responds per disturbance within 10 weighted road steps.'}\n';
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
  final Map<String, TextPainter> _bubbleText = {};
  bool get overviewDetail => camera.viewfinder.zoom <= 2;
  bool showSpeech(Resident r, Reason reason, {bool hasTopic = false}) =>
      (reason != Reason.none || hasTopic) &&
      (!overviewDetail || reason.problem || inspectedResident == r.homeId);
  TextPainter bubbleText(String line) => _bubbleText.putIfAbsent(
    line,
    () =>
        TextPainter(
          text: TextSpan(
            text: line,
            style: const TextStyle(
              fontFamily: 'BigBlue',
              fontSize: 11,
              height: 1.2,
              color: Color(0xff26392c),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(
          maxWidth: math.min(178.0, math.max(1.0, size.x.floorToDouble() - 30)),
        ),
  );

  TextPainter? _mapLabel;

  // temporary placement feedback takes priority over the gathering caption.
  ({TextPainter text, Rect bounds})? layoutMapLabel() {
    final event = colony.event;
    final cell =
        _notice?.cell ??
        (event != null && event.state != 'ended'
            ? colony.world.places[event.green]
            : null);
    if (cell == null || size.x <= 24 || size.y <= 12) return null;
    final side = tile * camera.viewfinder.zoom;
    final lot = Rect.fromCenter(
      center: tileCenter(cell),
      width: side,
      height: side,
    );
    if (!(Offset.zero & Size(size.x, size.y)).overlaps(lot)) return null;

    final line =
        _notice?.text ??
        (event?.state == 'active'
            ? 'Evening gathering'
            : 'Gathering · neighbours arriving');
    final label = _mapLabel ??= TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      textWidthBasis: TextWidthBasis.longestLine,
    );
    if (label.plainText != line) {
      label.text = TextSpan(
        text: line,
        style: const TextStyle(
          fontFamily: 'BigBlue',
          fontSize: 11,
          height: 1.2,
          color: Color(0xfff1d78e),
        ),
      );
    }
    label.layout(maxWidth: math.min(size.x - 24, 280));
    final w = label.width.ceilToDouble() + 12;
    final h = label.height.ceilToDouble() + 6;
    if (w > size.x - 12 || h > size.y - 12) return null;
    final x = (lot.center.dx - w / 2).clamp(6.0, size.x - w - 6);
    final above = lot.top - h - 6;
    final y = above >= 6 ? above : math.min(lot.bottom + 6, size.y - h - 6);
    return (
      text: label,
      bounds: Rect.fromLTWH(x.floorToDouble(), y.floorToDouble(), w, h),
    );
  }

  @override
  void onRemove() {
    _mapLabel?.dispose();
    _mapLabel = null;
    _clearBubbleText();
    super.onRemove();
  }

  void _clearBubbleText() {
    for (final text in _bubbleText.values) {
      text.dispose();
    }
    _bubbleText.clear();
  }

  // finish an utterance over the doorway when the speaker steps indoors.
  Offset? speechAnchor(Resident r) {
    if (residentOutside(r)) return actorPosition(r).translate(0, -12);
    if (!r.visible ||
        r.activity != Activity.home ||
        !speech.finishing(r.homeId)) {
      return null;
    }
    final home = colony.world.cottages[r.homeId];
    return home == null ? null : Offset((home.x + .5) * tile, home.y * tile);
  }

  void updateSpeech(double dt) {
    final candidates = <BubbleCandidate>[];
    if (!menuVisible) {
      // leave the speaker and the shopfront on the far side of the lane clear.
      final zoom = camera.viewfinder.zoom;
      final gap = 7 * zoom + 6;
      for (final r in nearbyActors(camera.visibleWorldRect.inflate(24))) {
        final position = speechAnchor(r);
        if (position == null) continue;
        final reason = speechReason(r);
        final topic = speechTopic(colony, r, reason);
        if (!showSpeech(
          r,
          reason,
          hasTopic: topic != null || speech.finishing(r.homeId),
        )) {
          continue;
        }
        final p = camera.localToGlobal(Vector2(position.dx, position.dy));
        if (p.x < 0 || p.y < 0 || p.x > size.x || p.y > size.y) continue;
        final text = bubbleText(speech.lineFor(r.homeId, reason, topic: topic)),
            w = text.width.ceilToDouble() + 14,
            h = text.height.ceilToDouble() + 12;
        final x = (p.x - w / 2)
            .clamp(8.0, math.max(8.0, size.x - w - 8))
            .toDouble();
        final options =
            [
                  Rect.fromLTWH(x, p.y - h - gap, w, h),
                  Rect.fromLTWH(p.x + gap, p.y - h / 2, w, h),
                  Rect.fromLTWH(p.x - w - gap, p.y - h / 2, w, h),
                  Rect.fromLTWH(x, p.y + tile * zoom + 6, w, h),
                  Rect.fromLTWH(x, p.y - h - 6, w, h),
                ]
                .where(
                  (b) =>
                      b.left >= 8 &&
                      b.top >= 8 &&
                      b.right <= size.x - 8 &&
                      b.bottom <= size.y - 8,
                )
                .toList();
        candidates.add(
          BubbleCandidate(r, options, displayReason: reason, topic: topic),
        );
      }
    }
    speech.update(
      dt,
      candidates,
      avoid: [
        const Rect.fromLTWH(16, 12, 700, 80),
        if (layoutMapLabel() case final label?) label.bounds.inflate(4),
        // matches the existing top-right read-only inspector, with safe padding.
        if (inspection != null) Rect.fromLTWH(size.x - 332, 0, 332, size.y),
      ],
    );
  }

  final Paint _backdropPaint = Paint()..filterQuality = FilterQuality.none;

  @override
  void render(Canvas canvas) {
    if (_modalBackdrop case final backdrop?) {
      canvas.drawImageRect(
        backdrop,
        Rect.fromLTWH(
          0,
          0,
          backdrop.width.toDouble(),
          backdrop.height.toDouble(),
        ),
        Rect.fromLTWH(0, 0, size.x, size.y),
        _backdropPaint,
      );
      return;
    }
    // the opaque room covers this canvas; the engine still advances every town.
    if (interiorVisible) {
      if (terrainView.pixelBytes > 0) terrainView.clear();
      return;
    }
    final capture =
        _modalBackdropVisible &&
        !_capturingBackdrop &&
        canvasReady &&
        size.x > 0 &&
        size.y > 0;
    final recorder = capture ? PictureRecorder() : null;
    final scale = capture
        ? math.min(1.0, 2000 / math.max(size.x, size.y))
        : 1.0;
    final target = recorder == null ? canvas : (Canvas(recorder)..scale(scale));
    final book = region?.almanac;
    try {
      if (book?.enabled == true &&
          session.stroke == null &&
          selection == null) {
        _almanacArt.active = book;
      }
      super.render(target);
    } finally {
      _almanacArt.active = null;
    }
    renderOverlays(target);
    if (recorder != null) {
      _storeBackdrop(canvas, recorder.endRecording(), scale);
    }
  }

  void _storeBackdrop(Canvas canvas, Picture picture, double scale) {
    _capturingBackdrop = true;
    final revision = _backdropRevision;
    canvas.save();
    canvas.scale(1 / scale);
    canvas.drawPicture(picture);
    canvas.restore();
    picture
        .toImage((size.x * scale).ceil(), (size.y * scale).ceil())
        .then<void>(
          (image) {
            if (_modalBackdropVisible && revision == _backdropRevision) {
              _modalBackdrop = image;
            } else {
              image.dispose();
            }
          },
          onError: (Object error, StackTrace stack) {
            // keep rendering the live world if the renderer cannot make a snapshot.
          },
        )
        .whenComplete(picture.dispose);
  }

  static const _glowFrame = Rect.fromLTWH(0, 0, 64, 64);
  static final _glowInk = Paint()..filterQuality = FilterQuality.low;
  static final _roadGlow = _makeRoadGlow();

  static Image _makeRoadGlow() {
    final recorder = PictureRecorder();
    Canvas(recorder).drawRect(
      _glowFrame,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x78ffd18a), Color(0x30ffbb69), Color(0x00ffbb69)],
          stops: [0, .36, 1],
        ).createShader(_glowFrame),
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(64, 64);
    picture.dispose();
    return image;
  }

  void _renderRoadLights(Canvas canvas) {
    const radius = (Rules.roadLanternRadius + .25) * 12;
    final area = camera.visibleWorldRect.inflate(radius);
    final layout = regionalViewport;
    const limit = 32;
    final transforms = <RSTransform>[];
    final zoom = camera.viewfinder.zoom;
    final origin = camera.localToGlobal(Vector2.zero());
    void draw(Colony town, Offset offset) {
      if (transforms.length == limit ||
          town.world.placesByKind[Place.roadLantern]?.isNotEmpty != true) {
        return;
      }
      for (final cell in town.roadTravel.lanternsIn(
        town.world,
        area.shift(-offset),
      )) {
        transforms.add(
          RSTransform(
            radius * 2 * zoom / _glowFrame.width,
            0,
            origin.x + ((cell.x + .5) * 12 + offset.dx - radius) * zoom,
            origin.y + ((cell.y + .5) * 12 + offset.dy - radius) * zoom,
          ),
        );
        if (transforms.length == limit) return;
      }
    }

    draw(colony, Offset.zero);
    if (layout != null && transforms.length < limit) {
      final active = region!.activeId;
      final townOrigin = layout.origins[active]!;
      final regionalArea = area.shift(townOrigin);
      for (final entry in layout.bounds.entries) {
        if (entry.key == active || !entry.value.overlaps(regionalArea)) {
          continue;
        }
        draw(
          region!.towns[entry.key]!.colony,
          layout.origins[entry.key]! - townOrigin,
        );
        if (transforms.length == limit) break;
      }
    }
    if (transforms.isEmpty) return;
    canvas.drawAtlas(
      _roadGlow,
      transforms,
      List.filled(transforms.length, _glowFrame),
      null,
      null,
      null,
      _glowInk,
    );
  }

  void renderOverlays(Canvas canvas) {
    if (!canvasReady) return;
    if (highlightedTile case final cell?) {
      final side = tile * camera.viewfinder.zoom;
      canvas.drawRect(
        Rect.fromCenter(
          center: tileCenter(cell),
          width: side,
          height: side,
        ).deflate(1),
        Paint()
          ..color = const Color(0xc8ead39b)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    final hour = colony.timeOfDay;
    final shade = math
        .min((hour - colony.cycle.nightStart + 10) / 10, (Rules.day - hour) / 8)
        .clamp(0.0, 1.0);
    if (shade > 0) {
      canvas.drawRect(
        Offset.zero & Size(size.x, size.y),
        Paint()..color = const Color(0xff111c39).withValues(alpha: .25 * shade),
      );
    }
    if (colony.phase == 'Night') {
      _renderRoadLights(canvas);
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
    for (final bubble in speech.visible) {
      final r = colony.actor(bubble.residentId);
      final anchor = r == null ? null : speechAnchor(r);
      if (anchor == null) continue;
      final point = camera.localToGlobal(Vector2(anchor.dx, anchor.dy));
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
      final text = bubbleText(bubble.text);
      text.paint(canvas, bubble.bounds.topLeft + const Offset(7, 6));
    }
    if (layoutMapLabel() case final label?) {
      canvas.drawRect(label.bounds, Paint()..color = const Color(0xee202a25));
      label.text.paint(canvas, label.bounds.topLeft + const Offset(6, 3));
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
  final _meadowGrid = SpatialGrid<Cell>();
  final _canopies = CanopyRows();
  final _regionalChunks = <String, TerrainChunks>{};
  SettlementRegion? _cachedRegion;
  List<Cell> _visibleMeadow = const [];
  Picture? _meadowPicture;
  double? _windTime;
  int _windCanopies = 0;
  Rect? _objectView;
  List<Cell> _visibleObjects = const [], _animalSites = const [];
  void updateObjectView(Landscape scene, Rect visible) {
    if (_objectView == visible) return;
    _objectView = visible;
    _visibleObjects = _objectGrid.query(visible.inflate(24)).toList();
    _visibleMeadow = _meadowGrid.query(visible).toList();
    _meadowPicture?.dispose();
    _meadowPicture = null;
    // the animal pass only needs places. Activities still resolve each frame.
    _animalSites = [
      for (final cell in _visibleObjects)
        if (scene.at(cell).placeId != null) cell,
    ];
  }

  static const green = Color(0xff658052), gold = Color(0xffd9c58d);

  late final drawings = BuildArt(game.art);

  void frame(
    Canvas canvas,
    String name,
    Cell c,
    Color tint, {
    double opacity = 1,
  }) => drawings.frame(canvas, name, c, tint, opacity: opacity);
  final _plantPaint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;
  Color? _plantTint;

  void plant(Canvas canvas, String name, Cell cell, Color tint) {
    final sprite = game.art[name];
    if (sprite == null) return;
    if (_plantTint != tint) {
      _plantTint = tint;
      _plantPaint.colorFilter = ColorFilter.mode(tint, BlendMode.srcIn);
    }
    final source = sprite.src;
    final x = cell.x * 12.0, y = cell.y * 12.0;
    final time = _windTime;
    var lean = 0;
    if (time != null && _windCanopies > 0 && (cell.x + 2 * cell.y) % 3 == 0) {
      _windCanopies--;
      lean = (1.8 * math.sin(time * 4 + cell.x * .41 + cell.y * .33)).round();
    }
    if (lean == 0) {
      canvas.drawImageRect(
        sprite.image,
        source,
        Rect.fromLTWH(x, y, 12, 12),
        _plantPaint,
      );
      return;
    }
    // bend the canopy in whole pixels while keeping the stem rooted.
    for (var band = 0; band < 3; band++) {
      final shift = band == 0
          ? lean
          : band == 1
          ? lean.sign
          : 0;
      final top = band * 4;
      canvas.drawImageRect(
        sprite.image,
        Rect.fromLTWH(
          source.left,
          source.top + top * source.height / 12,
          source.width,
          source.height / 3,
        ),
        Rect.fromLTWH(x + shift, y + top, 12, 4),
        _plantPaint,
      );
    }
  }

  final _wilderness = WildernessMotion();
  final _ripplePaint = Paint()..isAntiAlias = false;

  void drawWaterMotion(Canvas canvas) {
    if (game.reducedMotion || game.colony.speed == 0) return;
    final tick = (game.presentation.time * 7).floor();
    for (final ripple in _wilderness.visibleWater) {
      final (
        cell: cell,
        direction: direction,
        phase: phase,
        lane: lane,
        sea: sea,
      ) = ripple;
      final step = (tick + phase) % 18;
      if (step < 3 || step > 14) continue;
      final offset = (step - 3) ~/ 2;
      final x = cell.x * 12.0, y = cell.y * 12.0;
      _ripplePaint.color = sea
          ? const Color(0x8393c4c7)
          : const Color(0x8a8cbabd);
      if (direction == null) {
        final width = step % 6 + 1.0;
        canvas.drawRect(
          Rect.fromLTWH(x + 6 - width / 2, y + lane, width, 1),
          _ripplePaint,
        );
      } else if (direction.y != 0) {
        final along = direction.y > 0 ? 2 + offset : 9 - offset;
        canvas.drawRect(Rect.fromLTWH(x + lane, y + along, 3, 1), _ripplePaint);
      } else {
        final along = direction.x > 0 ? 2 + offset : 9 - offset;
        canvas.drawRect(Rect.fromLTWH(x + along, y + lane, 1, 3), _ripplePaint);
      }
    }
  }

  void drawMeadow(Canvas canvas) {
    const tint = Color(0xff9f9f5a);
    if (_visibleMeadow.isEmpty) return;
    if (_meadowPicture == null) {
      final recorder = PictureRecorder(), layer = Canvas(recorder);
      for (final cell in _visibleMeadow) {
        frame(layer, 'vegetables', cell, tint);
      }
      _meadowPicture = recorder.endRecording();
    }
    canvas.drawPicture(_meadowPicture!);
  }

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
  final _propPaint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;
  void _workProp(Canvas canvas, String sprite, double x, double y, Color tint) {
    game.art[sprite]?.render(
      canvas,
      position: Vector2(x, y),
      size: Vector2.all(6),
      overridePaint: _propPaint
        ..colorFilter = ColorFilter.mode(tint, BlendMode.srcIn),
    );
  }

  void place(Canvas canvas, Landscape scene, Cell c, {double opacity = 1}) {
    final lot = scene.at(c), id = lot.placeId;
    final active =
        opacity == 1 && id != null && game.colony.placeAccess(id) != null;
    final tended = active ? game.colony.tended[id] : null;
    final age = tended == null ? null : game.colony.clock - tended;
    drawings.place(
      canvas,
      scene,
      c,
      opacity: opacity,
      harvestAge: age,
      working:
          active && lot.place!.workCapacity > 0 && game.colony.workers(id) > 0,
      gatheringActive:
          game.colony.event?.green == scene.at(c).placeId &&
          game.colony.event?.state == 'active',
    );
    if (age != null &&
        age >= 0 &&
        age < 3 &&
        !game.overviewDetail &&
        (lot.place == Place.garden || lot.place == Place.mushroomFarm)) {
      final step = game.reducedMotion ? 2 : (age * 2).floor();
      final x = c.x * 12.0 + step, y = c.y * 12.0 + 6;
      canvas.drawRect(Rect.fromLTWH(x, y + 1, 6, 5), _cartShade);
      _workProp(canvas, 'plot-wheelbarrow', x, y, const Color(0xffffdf91));
    }
  }

  final _cartShade = Paint()..color = const Color(0xff4c402e);
  final _wicker = Paint()..isAntiAlias = false;

  void _basket(Canvas canvas, double x, double y, {double alpha = 1}) {
    _wicker.color = const Color(0xff442d24).withValues(alpha: alpha);
    canvas.drawRect(Rect.fromLTWH(x + .5, y + 2.5, 6, 3), _wicker);
    canvas.drawRect(Rect.fromLTWH(x + 1.5, y + 5.5, 4, 1), _wicker);
    _workProp(
      canvas,
      'room-basket',
      x,
      y,
      const Color(0xffffc770).withValues(alpha: alpha),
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
    game._almanacArt.active?.see('fauna:${pose.animal.species}');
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

  void drawLandscape(
    Canvas canvas,
    Landscape scene, {
    Rect? visible,
    bool outline = true,
  }) {
    final bounds = Rect.fromLTWH(
      scene.left * 12.0,
      scene.top * 12.0,
      scene.width * 12.0,
      scene.height * 12.0,
    );
    if (outline) {
      canvas.drawRect(
        bounds.inflate(2),
        Paint()..color = const Color(0xff56634a),
      );
    }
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
    final arrival = scene.arrival;
    canvas.drawRect(
      Rect.fromLTWH(-4, arrival.y * 12 + 4, 2, 4),
      Paint()..color = gold,
    );
  }

  void drawLandscapeCells(
    Canvas canvas,
    Landscape scene,
    Iterable<Cell> cells, {
    TerrainChunks? chunks,
  }) {
    for (final c in cells) {
      final l = scene.at(c), x = c.x * 12.0, y = c.y * 12.0;
      drawGround(canvas, scene, c, l.terrain, chunks: chunks);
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
      if (l.scenery == Scenery.vegetables && l.path) {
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

  void drawGround(
    Canvas canvas,
    Landscape scene,
    Cell cell,
    Terrain terrain, {
    TerrainChunks? chunks,
  }) => drawings.ground(
    canvas,
    scene,
    cell,
    transition: (chunks ?? game.terrainChunks).biomeTransitions.at(
      cell,
      terrain,
    ),
  );

  void drawRegionalLandscape(
    Canvas canvas,
    RegionalViewport layout,
    Rect view,
  ) {
    final region = game.region!, active = region.activeId;
    if (!identical(_cachedRegion, region)) {
      clearRegionalChunks();
      _cachedRegion = region;
    }
    final origin = layout.origins[active]!;
    final visible = view.shift(origin);
    if (layout.bounds[active]!.intersect(visible) == visible) {
      return;
    }
    final drawn = <String>{};
    for (final entry in layout.bounds.entries) {
      if (entry.key == active || !entry.value.overlaps(visible)) continue;
      final town = region.towns[entry.key]!;
      final scene = town.colony.world;
      final offset = layout.origins[entry.key]! - origin;
      final area = view.shift(-offset).intersect(landscapeBounds(scene));
      final chunks = _regionalChunks.remove(entry.key) ?? TerrainChunks();
      _regionalChunks[entry.key] = chunks;
      drawn.add(entry.key);
      canvas.save();
      canvas.translate(offset.dx, offset.dy);
      drawings.season = town.colony.season;
      final tint = switch (town.colony.season) {
        Season.autumn => const Color(0xffad874f),
        Season.winter => const Color(0xffa9b7af),
        _ => green,
      };
      void paint(Canvas layer, Iterable<Cell> cells) {
        drawLandscapeCells(layer, scene, cells, chunks: chunks);
        for (final c in cells) {
          final lot = scene.at(c);
          if (lot.scenery == Scenery.oak) {
            frame(layer, canopySprite(scene, c, town.colony.season), c, tint);
          }
          if (lot.cottage case final variant?) {
            cottage(layer, scene, c, variant, bodyOnly: true);
          }
          if (lot.place != null) drawings.place(layer, scene, c);
        }
      }

      const ground = Color(0xff2e4032);
      if (!chunks.draw(
        canvas,
        scene,
        town.colony.season,
        visible: area,
        background: ground,
        paintCells: paint,
      )) {
        canvas.drawRect(area, Paint()..color = ground);
        paint(canvas, [
          for (
            var y = (area.top / 12).floor();
            y < (area.bottom / 12).ceil();
            y++
          )
            for (
              var x = (area.left / 12).floor();
              x < (area.right / 12).ceil();
              x++
            )
              Cell(x, y),
        ]);
      }
      // a project changes without a terrain revision, so draw it above the cache.
      if (town.landmark case final id?) {
        final hall = scene.places[id];
        if (hall != null && scene.at(hall).place == Place.hall) {
          drawings.monument(
            canvas,
            hall,
            connected: town.colony.placeAccess(id) != null,
          );
        }
      }
      drawWornPaths(canvas, town.colony, scene, area);
      drawFinds(canvas, scene, area, region.knownFindsAt(town.siteId));
      drawConstruction(canvas, town.colony, area);
      canvas.restore();
    }
    var retainedBytes = _regionalChunks.values.fold<int>(
      0,
      (bytes, chunks) => bytes + chunks.pixelBytes,
    );
    // Retain recently viewed towns across camera movements, within one terrain cache budget.
    for (final id in _regionalChunks.keys.toList()) {
      if (retainedBytes <= TerrainChunks.byteLimit) break;
      if (drawn.contains(id)) continue;
      final chunks = _regionalChunks.remove(id)!;
      retainedBytes -= chunks.pixelBytes;
      chunks.clear();
    }
  }

  void clearRegionalChunks() {
    _cachedRegion = null;
    _wornGeometry.clear();
    for (final chunks in _regionalChunks.values) {
      chunks.clear();
    }
    _regionalChunks.clear();
  }

  String canopySprite(Landscape scene, Cell c, Season season) =>
      switch (scene.biomeAt(c)) {
        EnvironmentPreset.sunlands ||
        EnvironmentPreset.tidalIsles => 'habitat-palm-a',
        EnvironmentPreset.pineUplands || EnvironmentPreset.tundra => 'spruce',
        _ => season == Season.winter ? 'oak-winter' : 'oak',
      };

  static final _wornColor = Paint()..color = const Color(0xaa866744);
  static final _planOutline = Paint()
    ..color = const Color(0xb7ead39b)
    ..style = PaintingStyle.stroke
    ..strokeWidth = .5;
  static final _planTrack = Paint()..color = const Color(0xe51d2721);
  static final _planFill = Paint()..color = const Color(0xffe6cc8e);

  void drawFinds(
    Canvas canvas,
    Landscape scene,
    Rect visible,
    Iterable<FrontierFind> finds,
  ) {
    for (final find in finds) {
      final rect = Rect.fromLTWH(
        find.cell.x * 12.0,
        find.cell.y * 12.0,
        12,
        12,
      );
      if (!visible.overlaps(rect)) continue;
      if (find.roadApproach(scene) case final road?
          when road != find.cell &&
              find.localVillage == null &&
              !scene.occupied(find.cell) &&
              scene.at(find.cell).terrain.buildable &&
              scene.at(find.cell).scenery == Scenery.none) {
        final from = Offset(road.x * 12 + 6, road.y * 12 + 6);
        final to = Offset.lerp(from, rect.center, .8)!;
        final ground = switch (scene.at(road).road) {
          RoadKind.stone => const Color(0xffa3b2ad),
          RoadKind.gardenPath => const Color(0xff8f9f65),
          _ => const Color(0xffbba47d),
        };
        canvas.drawLine(
          from,
          to,
          Paint()
            ..color = ground
            ..strokeWidth = 4,
        );
      }
      if (!find.visibleIn(scene)) continue;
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
  }

  void drawConstruction(Canvas canvas, Colony colony, Rect view) {
    for (final order in colony.construction.orders) {
      final cell = order.intent.cell;
      final tile = Rect.fromLTWH(cell.x * 12.0, cell.y * 12.0, 12, 12);
      if (!view.overlaps(tile)) continue;
      final tool = order.intent.tool;
      if (tool.place != null || tool.housingVariant != null) {
        drawings.frame(
          canvas,
          BuildArt.frameFor(tool),
          cell,
          const Color(0xffe6cc8e),
          opacity: .39,
        );
      }
      canvas.drawRect(tile.deflate(1), _planOutline);
      final track = Rect.fromLTWH(tile.left + 1, tile.bottom - 2, 10, 1.5);
      canvas.drawRect(track, _planTrack);
      if (order.progress > 0) {
        canvas.drawRect(
          Rect.fromLTWH(
            track.left,
            track.top,
            track.width * order.fraction,
            track.height,
          ),
          _planFill,
        );
      }
    }
  }

  final _wornGeometry = <Colony, (Landscape, Rect, int, Path)>{};

  void drawWornPaths(Canvas canvas, Colony colony, Landscape scene, Rect view) {
    if (!colony.roadTravel.hasWear) return;
    final revision = colony.roadTravel.wearRevision;
    final cached = _wornGeometry[colony];
    if (cached != null &&
        identical(cached.$1, scene) &&
        cached.$2 == view &&
        cached.$3 == revision) {
      canvas.drawPath(cached.$4, _wornColor);
      return;
    }
    final cells = colony.roadTravel.wornIn(view.inflate(6)).iterator;
    final traces = Path()..fillType = PathFillType.nonZero;
    while (cells.moveNext()) {
      final cell = cells.current;
      if (!scene.contains(cell)) continue;
      final lot = scene.at(cell);
      if (!lot.path || lot.bridge != null || lot.road != RoadKind.dirt) {
        continue;
      }
      final x = cell.x * 12.0, y = cell.y * 12.0;
      final mask = scene.roadMask(cell);
      traces.addRect(Rect.fromLTWH(x + 5, y + 5, 2, 2));
      if (mask & 1 != 0) traces.addRect(Rect.fromLTWH(x + 5, y + 1, 1, 4));
      if (mask & 2 != 0) traces.addRect(Rect.fromLTWH(x + 7, y + 6, 4, 1));
      if (mask & 4 != 0) traces.addRect(Rect.fromLTWH(x + 6, y + 7, 1, 4));
      if (mask & 8 != 0) traces.addRect(Rect.fromLTWH(x + 1, y + 5, 4, 1));
    }
    _wornGeometry[colony] = (scene, view, revision, traces);
    canvas.drawPath(traces, _wornColor);
  }

  void drawProposal(Canvas canvas, Landscape next, Cell c, Tool tool) {
    final x = c.x * 12.0, y = c.y * 12.0;
    if (tool == Tool.clear || tool == Tool.plant) {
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

  @override
  void render(Canvas canvas) {
    final stroke = game.session.stroke ?? game.selection?.stroke;
    // Residents keep using the existing street under the translucent plans.
    final scene = game.session.world;
    final view = game.camera.visibleWorldRect;
    final regionalLayout = game.regionalViewport;
    if (regionalLayout case final layout?) {
      drawRegionalLandscape(canvas, layout, view);
      if (!landscapeBounds(scene).inflate(14).overlaps(view)) return;
    } else if (_regionalChunks.isNotEmpty) {
      clearRegionalChunks();
    }
    drawings.season = game.colony.season;
    if (!identical(scene, _cachedScene)) {
      _cachedScene = scene;
      _objectView = null;
      _objectGrid.clear();
      _meadowGrid.clear();
      for (final c in scene.cells) {
        final lot = scene.at(c);
        if (lot.cottage != null ||
            lot.place != null ||
            lot.scenery == Scenery.oak) {
          _objectGrid.add(c, Offset(c.x * 12.0, c.y * 12.0));
        }
        if (lot.scenery == Scenery.vegetables && !lot.path) {
          _meadowGrid.add(c, Offset(c.x * 12.0, c.y * 12.0));
        }
      }
    }
    final imageBounds = Rect.fromLTWH(
      scene.left * 12.0 - 6,
      scene.top * 12.0 - 6,
      scene.width * 12.0 + 12,
      scene.height * 12.0 + 12,
    );
    final outline = regionalLayout == null;
    void terrain(Canvas layer, Rect area) =>
        drawLandscape(layer, scene, visible: area, outline: outline);
    final ratio = PlatformDispatcher.instance.views.first.devicePixelRatio;
    final pixelScale = game.camera.viewfinder.zoom * ratio;
    final scale = pixelScale.round();
    // gestures keep the original terrain path, without raster builds or cached sampling.
    if (game.cameraGesture ||
        game._landPan != null ||
        (pixelScale - scale).abs() > 1e-6 ||
        !game.terrainView.drawScene(
          canvas,
          (scene, game.colony.season, scene.connectivityRevision, outline),
          imageBounds,
          game.camera.visibleWorldRect,
          scale,
          allowBuild: stroke == null,
          paint: terrain,
        )) {
      terrain(canvas, game.camera.visibleWorldRect);
    }
    drawWornPaths(canvas, game.colony, scene, view);
    final visible = view.inflate(14);
    final stillOverview = game.overviewDetail && _objectView == visible;
    updateObjectView(scene, visible);
    _canopies.prepare(_visibleObjects, game.colony.season);
    _wilderness.update(game.session.world, visible);
    drawWaterMotion(canvas);
    // only a fixed sample of nearby canopies needs to bend to read as gusts.
    _windCanopies = 48;
    _windTime =
        game.colony.weather == WeatherKind.wind &&
            !game.reducedMotion &&
            game.camera.viewfinder.zoom >= 4
        ? (game.presentation.time * 10).floor() / 10
        : null;
    drawMeadow(canvas);
    if (game.region?.journeyVersion == 1) {
      if (!identical(_lifeWorld, scene) ||
          _lifeReportRevision != game.region!.frontierReportRevision) {
        _lifeWorld = scene;
        _lifeReportRevision = game.region!.frontierReportRevision;
        _lifeView = null;
        _lifeGrid.clear();
        for (final e in FrontierLifeArt.world(
          scene,
          game.region!.knownLocalFinds,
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
        for (final (cell, name) in _lifeGrid.query(visible)) {
          final sprite = game.art[name];
          if (sprite == null) continue;
          sprite.render(
            layer,
            position: Vector2(cell.x * 12.0, cell.y * 12.0),
            size: Vector2.all(12),
          );
        }
        _lifePicture = recorder.endRecording();
      }
      if (_lifePicture case final picture?) canvas.drawPicture(picture);
    }
    if (game.region?.journeyVersion != 1 && _lifeWorld != null) {
      _lifeWorld = null;
      _lifeView = null;
      _lifePicture?.dispose();
      _lifePicture = null;
      _lifeGrid.clear();
    }
    if (game.region case final region?) {
      drawFinds(canvas, scene, visible, region.knownLocalFinds);
    }
    drawVessels(canvas, visible);
    drawConstruction(canvas, game.colony, visible);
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
    final hazard = game.colony.incident;
    if (hazard != null &&
        (hazard.kind.waterFlood || hazard.kind.roadObstruction)) {
      for (final c in hazard.flood) {
        final rect = Rect.fromLTWH(c.x * 12.0 + .5, c.y * 12.0 + .5, 11, 11);
        if (!visible.overlaps(rect)) continue;
        final elevated =
            scene.at(c).path &&
            hazard.state != 'warning' &&
            !game.colony.world.closures.contains(c);
        canvas.drawRect(
          rect,
          Paint()
            ..style = elevated ? PaintingStyle.stroke : PaintingStyle.fill
            ..strokeWidth = .5
            ..color = Color(
              hazard.kind.roadObstruction &&
                      hazard.kind != IncidentKind.coldSnap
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
    final still = game.reducedMotion || game.colony.speed == 0;
    final animals = [
      ...outdoorAnimals(scene, visible),
      ..._wilderness.visibleAnimals
          .map((route) => route.pose(game.presentation.time, still: still))
          .where((pose) => visible.contains(pose.feet)),
    ]..sort((a, b) => a.feet.dy.compareTo(b.feet.dy));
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

    final season = game.colony.season;
    final treeTint = switch (season) {
      Season.autumn => const Color(0xffad874f),
      Season.winter => const Color(0xffa9b7af),
      _ => green,
    };
    void tree(Canvas layer, Cell cell) =>
        plant(layer, canopySprite(scene, cell, season), cell, treeTint);
    for (var i = 0; i < _visibleObjects.length; i++) {
      final c = _visibleObjects[i];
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
      } else if (stillOverview) {
        i = _canopies.draw(canvas, scene, i, tree);
      } else {
        tree(canvas, c);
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
        if (!visible.overlaps(rect)) continue;
        if (!removed) drawProposal(canvas, stroke.staged, c, stroke.tool);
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
      if (plan.valid && game.session.stroke == null) {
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
        drawProposal(canvas, next, c, game.tool);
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
      final x = p.cell.x * 12.0, y = p.cell.y * 12.0;
      final bounds = Rect.fromLTWH(x, y, 12, 12);
      if (!visible.overlaps(bounds.inflate(3))) continue;
      final a = (1 - p.age / .45).clamp(0.0, 1.0);
      final color = p.valid ? gold : const Color(0xffee9873);
      final age = game.reducedMotion ? 0.0 : p.age;
      final paint = Paint()
        ..color = color.withValues(alpha: a)
        ..isAntiAlias = false;
      canvas.drawRect(
        bounds.deflate(1).inflate(age * (p.removed ? 7 : 3)),
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = .7,
      );
      if (p.valid && !game.reducedMotion) {
        paint.style = PaintingStyle.fill;
        for (var i = 0; i < 4; i++) {
          final angle = i * math.pi / 2 + .6;
          final r = 3.5 + age * 10;
          canvas.drawRect(
            Rect.fromLTWH(
              x + 6 + math.cos(angle) * r,
              y + 6 + math.sin(angle) * r,
              1.1,
              1.1,
            ),
            paint,
          );
        }
      }
    }
    drawSleep(canvas, visible);
  }

  final _sill = Paint()..color = const Color(0xffdbba88);
  final _foliage = Paint()..color = const Color(0xffa9b982);
  final _litWindow = Paint()..color = const Color(0xffffd077);
  final _awning = Paint()..color = const Color(0xffc4ab7b);
  final _trim = Paint()..color = const Color(0xffa1b27d);

  void buildingHistory(Canvas canvas, Cell c, Lot lot) {
    final id = lot.buildingId;
    if (id == null) return;
    final state = game.colony.status(id), x = c.x * 12.0, y = c.y * 12.0;
    if (lot.place == Place.hall && game.region?.active.landmark == id) {
      drawings.monument(
        canvas,
        c,
        connected: game.colony.placeAccess(id) != null,
      );
    }
    if (lot.place == Place.communityKitchen && game.region != null) {
      final region = game.region!;
      final batch = region.active.industry.batches[id];
      if (batch != null &&
          (batch.crockSealed ||
              batch.reserved &&
                  game.colony.season == Season.autumn &&
                  region.hasTechnology(Technology.grainReserves))) {
        canvas.drawRect(
          Rect.fromLTWH(x + 5, y + 5, 8, 8),
          Paint()..color = const Color(0xff263829),
        );
        game.art[batch.crockSealed ? 'winter-crock' : 'winter-grain']?.render(
          canvas,
          position: Vector2(x + 6, y + 6),
          size: Vector2.all(6),
          overridePaint: Paint()
            ..filterQuality = FilterQuality.none
            ..isAntiAlias = false
            ..colorFilter = const ColorFilter.mode(
              Color(0xfff1cd75),
              BlendMode.srcIn,
            ),
        );
      }
    }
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
    if (lot.cottage != null) {
      final resident = game.colony.people[id];
      if (game.colony.timeOfDay >= game.colony.cycle.nightStart &&
          resident?.activity == Activity.resting) {
        canvas.drawRect(Rect.fromLTWH(x + 7, y + 7, 2, 2), _litWindow);
      } else if (!game.overviewDetail &&
          resident?.activity == Activity.home &&
          ResidentPresentation.marketBasket(resident!, game.colony.clock)) {
        _basket(canvas, x + 5, y + 5);
      }
    }
    if (state?.developed == true) {
      if (lot.cottage != null) {
        for (final dx in const [1.0, 9.0]) {
          canvas.drawRect(Rect.fromLTWH(x + dx, y + 9, 2, 1), _sill);
          canvas.drawRect(Rect.fromLTWH(x + dx, y + 8, 1, 1), _foliage);
        }
      } else {
        canvas.drawRect(Rect.fromLTWH(x + 1, y + 10, 3, 1), _awning);
        canvas.drawRect(Rect.fromLTWH(x + 2, y + 9, 1, 1), _trim);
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
  int? _lifeReportRevision;
  Rect? _lifeView;
  Picture? _lifePicture;

  final _lifeGrid = SpatialGrid<(Cell, String)>();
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
      final color = alpha == 1
          ? const Color(0xffffffff)
          : Color.fromRGBO(255, 255, 255, alpha);
      transforms.add(
        RSTransform(scale, 0, feet.dx - 26 * scale / 2, feet.dy - .4),
      );
      rects.add(const Rect.fromLTWH(0, 208, 26, 7));
      colors.add(color);
      final work = WorkAppearance.index(r, game.colony.world);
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
      rects.add(
        ActorAtlas.frame(
          r.bodyId,
          r.palette,
          workPose: work,
          mirrored: pose.facing < 0,
        ),
      );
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
    if (!game.overviewDetail &&
        r.activity == Activity.returning &&
        ResidentPresentation.marketBasket(r, game.colony.clock)) {
      _basket(
        canvas,
        position.dx + (pose.facing < 0 ? -7 : 1),
        position.dy - pose.lift - 7,
        alpha: alpha,
      );
    }
    if (r.activity == Activity.constructing &&
        pose.gesture > .55 &&
        identical(game.colony.construction.worker, r)) {
      final site = game.colony.construction.active!.intent.cell;
      final strike = Offset.lerp(
        position,
        Offset(site.x * 12 + 6, site.y * 12 + 6),
        .45,
      )!;
      final lift = (pose.gesture * 4).round();
      final dust = Paint()
        ..color = gold.withValues(alpha: alpha)
        ..isAntiAlias = false;
      canvas.drawRect(
        Rect.fromLTWH(strike.dx - 1, strike.dy - lift, 1, 1),
        dust,
      );
      canvas.drawRect(
        Rect.fromLTWH(strike.dx + 1, strike.dy - lift + 2, 1, 1),
        dust,
      );
    }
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
    _meadowPicture?.dispose();
    _canopies.clear();
    clearRegionalChunks();
    game.terrainChunks.clear();
    game.terrainView.clear();
    super.onRemove();
  }
}
