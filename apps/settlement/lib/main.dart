import 'dart:async';
import 'dart:convert';

import 'package:flame/game.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart' hide Text, Tooltip;

import 'coin_text.dart' show Text, Tooltip;

import 'package:flutter/services.dart';

import 'browser.dart' as browser;
import 'model.dart';
import 'colony.dart';
import 'ferry_dialog.dart';
import 'rules.dart';
import 'appearance.dart';
import 'climate.dart' show Season, WeatherKind;
import 'world_banner.dart';
import 'settlement_game.dart';
import 'build_art.dart';
import 'build_shelf.dart';
import 'build_thumbnail.dart';
import 'build_planning.dart';
import 'resident_request.dart';
import 'town_life_dialog.dart';
import 'world_creation.dart';
import 'region.dart';
import 'region_map.dart';
import 'discovery_dialog.dart';
import 'decision_dialogue.dart';
import 'founding_audience.dart';
import 'construction_catalogue.dart';
import 'almanac_dialog.dart';
import 'civic_mandates_dialog.dart';
import 'radial_build_menu.dart';
import 'opening_guide.dart';
import 'opening_guide_widgets.dart';
import 'knowledge_dialog.dart';
import 'technology.dart';
import 'interior.dart';
import 'frontier_dialog.dart';
import 'interior_view.dart';
import 'vessel_presentation.dart';
import 'region_unlock_dialog.dart';
import 'hud_scene_cache.dart';

part 'street_controls.dart';

void main() => runApp(const SettlementApp());

class SettlementApp extends StatelessWidget {
  const SettlementApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'ROAG Settlement',
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xff202a25),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xffdbc68c),
        surface: Color(0xff202a25),
        secondary: Color(0xff9db77c),
      ),
      fontFamily: 'BigBlue',
      textTheme: const TextTheme(
        bodyMedium: TextStyle(fontSize: 12),
        bodySmall: TextStyle(fontSize: 11, color: Color(0xffa4b39d)),
      ),
      tooltipTheme: const TooltipThemeData(
        waitDuration: Duration(milliseconds: 450),
      ),
    ),
    home: const LandscapePage(),
  );
}

class LandscapePage extends StatefulWidget {
  const LandscapePage({super.key});
  @override
  State<LandscapePage> createState() => _LandscapePageState();
}

enum _MapPressKind { build, inspect, pan, secondary }

class _MapPress {
  final int pointer;
  final _MapPressKind kind;
  final Cell tile;
  final Offset origin;
  final Duration startedAt;
  Offset last;
  bool dragged = false, painting = false;
  Tool? heldTool;

  _MapPress(this.pointer, this.kind, this.tile, this.origin, this.startedAt)
    : last = origin;

  bool get movesCamera =>
      kind == _MapPressKind.pan || kind == _MapPressKind.secondary && !painting;
}

class _LandscapePageState extends State<LandscapePage> {
  late SettlementRegion region;
  Timer? charterCelebration, seasonBannerTimer, landBannerTimer, areaArrival;
  Timer? visitCheckpoint;
  String? unlockedLand;
  String? visitedArea, connectedArea;
  int visitNumber = 0, charterNumber = 0;
  late (RegionalTown, Season, int) lastSeason;
  (Season, int)? pendingSeason, seasonBanner;
  String? ambience;
  (RegionalTown, int, int, String?)? lastAudioState;
  bool audioMuted = false;

  void syncAudio() {
    final town = region.active;
    final centre = game.pick(
      Offset(game.canvasSize.x / 2, game.canvasSize.y / 2),
    );
    final world = session.world;
    final biome = world.contains(centre) ? world.biomeAt(centre) : null;
    final incident = colony.incident;
    final bed = switch (colony.weather) {
      _ when biome == EnvironmentPreset.caverns => 'cave',
      WeatherKind.rain => 'rain',
      WeatherKind.wind || WeatherKind.snow => 'wind',
      _
          when incident?.kind == IncidentKind.fire ||
              incident?.kind == IncidentKind.forestFire =>
        'fire',
      _
          when biome == EnvironmentPreset.saltCoast ||
              biome == EnvironmentPreset.tidalIsles ||
              biome == EnvironmentPreset.graniteFjord =>
        'shore',
      _ when biome == EnvironmentPreset.river => 'river',
      _ when colony.season == Season.winter => 'wind',
      _ when colony.timeOfDay >= Rules.nightStart => 'night',
      _ => 'birds',
    };
    if (bed != ambience) {
      ambience = bed;
      browser.sound('ambience/$bed');
    }
    final previous = lastAudioState;
    lastAudioState = (town, town.deliveries, colony.tradeEarned, incident?.id);
    if (previous != null && identical(previous.$1, town)) {
      if (incident != null && incident.id != previous.$4) {
        browser.sound('warning');
      } else if (town.deliveries > previous.$2 ||
          colony.tradeEarned > previous.$3) {
        browser.sound('trade');
      }
    }
  }

  (RegionalTown, Season, int) get currentSeason => (
    region.active,
    colony.season,
    colony.climate.calendar.year(colony.clock),
  );

  void updateSeasonBanner() {
    final now = currentSeason;
    if (lastSeason.$1 != now.$1) {
      seasonBannerTimer?.cancel();
      seasonBanner = pendingSeason = null;
    } else if (lastSeason != now) {
      pendingSeason = (now.$2, now.$3);
    }
    lastSeason = now;
    if (menuOpen ||
        unlockedLand != null ||
        visitedArea != null ||
        connectedArea != null ||
        pendingSeason == null) {
      return;
    }
    seasonBanner = pendingSeason;
    browser.sound('season');
    pendingSeason = null;
    seasonBannerTimer?.cancel();
    seasonBannerTimer = Timer(WorldBanner.duration, () {
      if (mounted) setState(() => seasonBanner = null);
    });
  }

  Colony get colony => region.active.colony;
  LandscapeSession get session => colony.session;
  bool migrationSafe = true, needsMigrationSave = false;
  bool foundingPending = false;
  late final SettlementGame game;
  final focus = FocusNode();
  Tool tool = Tool.cottage;
  Placement? preview;
  String saveStatus = 'Autosave in this browser';
  String notice = '';
  int noticeId = 0;
  bool space = false, menuOpen = false;
  DiscoveryOffer? presentedDiscovery;
  bool discoveryPresentationQueued = false;
  bool brushArmed = false, recordsVisible = false;
  ConstructionOrder? reviewOrder;
  PlannedGroup? lastPlan;

  void changeTools(VoidCallback change) {
    setState(change);
    focus.requestFocus();
  }

  Cell? radialTile;
  Offset? radialPoint;
  List<Tool> radialTools = const [];
  int? radialPage, radialHighlight;
  final Map<String, int> buildUsage = {};
  final hudScroll = ScrollController();
  final chronicleSearch = FocusNode();
  static const _buildHold = Duration(milliseconds: 250);
  static const _dragSlop = 6.0;
  _MapPress? mapPress;
  final holdCursor = ValueNotifier<Offset?>(null);
  bool reportedInvalid = false;
  InteriorTarget? interior;
  Colony? interiorColony;
  bool followingInterior = false;
  bool preparingTerrain = false,
      terrainLoadStarted = false,
      browserActive = true;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(hardwareKey);
    region =
        const WorldDraft(
          '202',
          EnvironmentPreset.plains,
          PlayMode.survival,
          true,
        ).createRegion(
          paidTechnology: true,
          ecologicalTerrain: true,
          livingTowns: true,
        );
    try {
      final saved = browser.loadLocal();
      foundingPending = saved.isEmpty;
      if (saved.isNotEmpty) {
        final checkpoint = SettlementRegion.decodeCheckpoint(saved);
        region = checkpoint.region;
        if (checkpoint.recovered) {
          try {
            browser.backupRecovery();
            needsMigrationSave = true;
          } catch (_) {
            migrationSafe = false;
            notice = 'Your town reopened. Autosave is paused to protect the original. Export a copy from World files.';
          }
        }
        if (!checkpoint.hasDiscoveries) {
          try {
            browser.backupDiscoveries(saved);
            needsMigrationSave = true;
          } catch (_) {
            migrationSafe = false;
            notice = 'Could not preserve the pre-discovery save. Export a copy; autosave is paused.';
          }
        }
        final schema = checkpoint.schema;
        if (schema != SettlementRegion.schema) {
          try {
            if (schema < 3) browser.backupLegacy(saved);
            if (schema < 4) browser.backupLiving(saved);
            if (schema < 5) browser.backupIncidents(saved);
            if (schema < 6) browser.backupStories(saved);
            browser.backupRegion(saved);
            needsMigrationSave = true;
          } catch (_) {
            migrationSafe = false;
            notice = 'Could not preserve the old save backup. Export a copy; autosave is paused.';
          }
        }
        saveStatus = migrationSafe
            ? 'Saved in this browser'
            : 'Not saved · export a copy';
      }
    } catch (_) {
      migrationSafe = false;
      saveStatus = 'Saved landscape could not be opened';
      notice = 'Temporary landscape. Your saved copy is protected; export before leaving.';
    }
    if (foundingPending || ![1, 2, 4].contains(region.speed)) {
      region.setSpeed(2);
    }
    region.politicsVersion = 1;
    region.enableConnectedCharters();
    region.enableHouseholdLife();
    region.enableResearchConstruction();
    region.almanac.enabled = true;
    presentedDiscovery = null;
    try {
      final usage = jsonDecode(browser.buildUsage());
      if (usage is Map) {
        for (final tool in Tool.values) {
          final count = usage[tool.name];
          if (count is int && count > 0 && count <= 1000000000) {
            buildUsage[tool.name] = count;
          }
        }
      }
    } catch (_) {
      // construction stays available if preferences cannot be read.
    }
    lastSeason = currentSeason;
    game = SettlementGame(
      colony,
      (p) {
        if (mounted && (session.stroke != null || game.movingFrom != null)) {
          setState(() => preview = p);
        } else {
          preview = p;
        }
      },
      onReady: () {
        if (needsMigrationSave && migrationSafe) {
          save();
          needsMigrationSave = false;
        }
        if (!terrainLoadStarted && mounted) {
          terrainLoadStarted = true;
          final loaded = region;
          preparingTerrain = true;
          game.suspended = true;
          game.pauseEngine();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) unawaited(openInitialWorld(loaded));
          });
        }
      },
      onState: () {
        if (interior != null &&
            (!identical(interiorColony, colony) || !interior!.exists(colony))) {
          closeInterior();
        }
        if (mounted) {
          if (reviewOrder != null &&
              !colony.construction.orders.contains(reviewOrder)) {
            reviewOrder = null;
          }
          if (lastPlan != null && lastPlan!.remaining.isEmpty) lastPlan = null;
          syncFollowInterior();
          setState(updateSeasonBanner);
          syncAudio();
          if (foundingPending) return;
          final offerChanged = region.issueLandOffer();
          final announced = region.unannouncedLandOffer && canPresentDiscovery;
          if (announced) region.announceLandOffer();
          if (offerChanged || announced) save();
          queueDiscoveryPresentation();
        }
      },
      onCheckpoint: () {
        if (mounted) unawaited(saveAutomatic());
      },
      onEnterTown: (id, centre) => visitTown(id, cameraCentre: centre),
    );
    game.region = region;
    game.discoveryVisible = foundingPending;
    browser.watchActivity((active) {
      browserActive = active;
      game.suspended = !active || preparingTerrain;
      if (!active && mounted) {
        space = false;
        cancelGesture();
        if (game.canvasReady && migrationSafe) save();
      }
    });
  }

  Future<void> openInitialWorld(SettlementRegion loaded) async {
    await prepareWorld(() => loaded);
    if (mounted && foundingPending) await holdFoundingAudience();
  }

  Future<void> holdFoundingAudience() async {
    game.discoveryVisible = true;
    await showDecision<bool>(
      (_) => FoundingAudience(region),
      dismissible: false,
    );
    if (!mounted) return;
    setState(() => foundingPending = false);
    game.discoveryVisible = false;
    save();
    focus.requestFocus();
  }

  Future<SettlementRegion?> prepareWorld(
    SettlementRegion Function() create,
  ) async {
    preparingTerrain = true;
    game.suspended = true;
    // the opaque browser loader owns drawing until preparation finishes.
    game.pauseEngine();
    browser.showLoading();
    try {
      return await showDialog<SettlementRegion>(
        context: context,
        barrierDismissible: false,
        animationStyle: AnimationStyle.noAnimation,
        builder: (_) => WorldPreparationDialog(
          create: create,
          browserOverlay: true,
          onProgress: (value) => browser.loadingProgress(value),
          onFailure: () => browser.hideLoading(),
        ),
      );
    } finally {
      preparingTerrain = false;
      game.suspended = !browserActive;
      if (mounted) game.resumeEngine();
      browser.hideLoading();
    }
  }

  void tell(String text) {
    setState(() {
      notice = text;
      noticeId++;
    });
    final id = noticeId;
    Future<void>.delayed(const Duration(seconds: 3), () {
      if (mounted && noticeId == id) setState(() => notice = '');
    });
  }

  Future<void> saveAutomatic() async {
    if (!migrationSafe || foundingPending) return;
    final source = region;
    try {
      final written = await browser.saveLocalAsync(
        source.encode(compactTerrain: true),
      );
      if (written &&
          mounted &&
          identical(source, region) &&
          saveStatus != 'Saved in this browser') {
        setState(() => saveStatus = 'Saved in this browser');
      }
    } catch (_) {
      if (mounted && identical(source, region)) {
        final firstFailure = saveStatus != 'Not saved · export a copy';
        setState(() => saveStatus = 'Not saved · export a copy');
        if (firstFailure) {
          tell(
            'Browser storage is unavailable or full. Export a portable copy from World files in the regional map.',
          );
        }
      }
    }
  }

  bool save() {
    visitCheckpoint?.cancel();
    if (foundingPending) return false;
    try {
      if (!migrationSafe) throw StateError('Original save is protected.');
      browser.saveLocal(region.encode(compactTerrain: true));
      saveStatus = 'Saved in this browser';
      return true;
    } catch (_) {
      final firstFailure = saveStatus != 'Not saved · export a copy';
      saveStatus = 'Not saved · export a copy';
      if (firstFailure) {
        tell(
          'Browser storage is unavailable or full. Export a portable copy from World files in the regional map.',
        );
      }
      return false;
    }
  }

  void openInterior(InteriorTarget target, {bool tracking = false}) {
    if (!target.exists(colony)) return;
    if (target.kind == InteriorKind.shipDeck &&
        !vesselPoses(
          colony,
          region,
        ).any((v) => v.sailing && v.dockId == target.id)) {
      tell('The ship is away from the local shore.');
      return;
    }
    region.almanac.see('interior:${target.kind.name}');
    if (!tracking) {
      game.following = null;
      switch (target.kind) {
        case InteriorKind.house:
          browser.sound('door');
        case InteriorKind.shipDeck || InteriorKind.ferryDeck:
          browser.sound('deck');
        case InteriorKind.building:
          break;
      }
    }
    cancelGesture();
    game.clearPreview();
    setState(() {
      interior = target;
      followingInterior = tracking;
      interiorColony = colony;
      game.interiorVisible = true;
    });
    focus.requestFocus();
  }

  void closeInterior({bool stopFollowing = true}) {
    if (!mounted || interior == null) return;
    if (stopFollowing) game.following = null;
    setState(() {
      interior = null;
      followingInterior = false;
      interiorColony = null;
      game.interiorVisible = false;
    });
    focus.requestFocus();
  }

  void syncFollowInterior() {
    final id = game.following;
    if (id == null) {
      if (followingInterior) closeInterior(stopFollowing: false);
      return;
    }
    final person = colony.actor(id);
    final target = person == null
        ? null
        : InteriorTarget.forResident(colony, person);
    if (target == null) {
      if (interior != null) closeInterior(stopFollowing: false);
    } else if (target.id != interior?.id || target.kind != interior?.kind) {
      openInterior(target, tracking: true);
    }
  }

  String lockedToolMessage(Tool tool) {
    final technology = Technology.byTool[tool];
    if (technology != null && region.usesPaidTechnology) {
      return 'Research ${technology.label} in the tech tree to build ${tool.label}.';
    }
    return 'Look for ${tool.label} in the tech tree or a seasonal letter.';
  }

  void select(Tool next) {
    if (!region.toolAvailable(next)) {
      tell(lockedToolMessage(next));
      return;
    }
    cancelGesture();
    setState(() {
      tool = next;
      game.tool = next;
      brushArmed = true;
      game.following = null;
      recordsVisible = false;
      game.inspectMode = false;
      game.clearInspection();
    });
    game.clearPreview();
    focus.requestFocus();
  }

  bool inside(Offset p) =>
      p.dx >= 0 &&
      p.dy >= 0 &&
      p.dx < game.canvasSize.x &&
      p.dy < game.canvasSize.y;

  void paintAt(Offset position) {
    final stroke = session.stroke;
    if (stroke == null) return;
    stroke.paintTo(game.pick(position));
    if (!reportedInvalid &&
        stroke.firstInvalid != null &&
        stroke.tool != Tool.bridge) {
      reportedInvalid = true;
      game.invalid(stroke.firstInvalid!.cell, stroke.firstInvalid!.message);
    }
    game.clearPreview();
    game.hover(position);
    setState(() {});
  }

  RadialBuildLayout get radialLayout => RadialBuildLayout(
    Size(game.canvasSize.x, game.canvasSize.y),
    game.tileCenter(radialTile!),
    radialTools,
    radialPage,
  );

  void openRadial(Cell cell, {Offset? point}) {
    reviewOrder = null;
    game.clearPreview();
    game.highlightedTile = cell;
    final choices = ConstructionCatalogue.ranked(region, buildUsage);
    final lot = session.world.at(cell);
    final naturalTool = lot.clearable
        ? Tool.clear
        : lot.terrain == Terrain.rock
        ? Tool.mountainCut
        : null;
    if (naturalTool != null &&
        !session.world.occupied(cell) &&
        choices.remove(naturalTool)) {
      choices.remove(Tool.remove);
      choices.insert(0, naturalTool);
    }
    setState(() {
      radialTile = cell;
      radialPoint = point ?? game.tileCenter(cell);
      radialTools = choices;
      radialPage = radialHighlight = null;
    });
  }

  void closeRadial() {
    if (radialTile == null) return;
    setState(() {
      radialTile = null;
      radialPoint = null;
    });
    game.highlightedTile = null;
    focus.requestFocus();
  }

  void chooseRadial(int index) {
    if (radialTile case final cell?) {
      final choice = radialLayout.choices[index];
      if (choice == null) {
        setState(() {
          radialPage = radialPage == null ? 0 : null;
          radialHighlight = null;
        });
        return;
      }
      closeRadial();
      if (!session.world.contains(cell) || !region.toolAvailable(choice)) {
        return;
      }
      if (choice == Tool.bridge) {
        select(choice);
        tell('Drag across the water from one bank to the other.');
        return;
      }
      brushArmed = false;
      placeOnce(choice, cell);
    }
  }

  void placeOnce(Tool choice, Cell cell) {
    session.beginStroke(choice, cell);
    if (session.stroke?.firstInvalid case final problem?) {
      game.invalid(problem.cell, problem.message);
      tell(problem.message);
    }
    finishGesture();
  }

  bool openFrontierAt(Cell cell) {
    final find = region.frontierAt(cell);
    if (find == null ||
        find.localVillage == null && !find.visibleIn(session.world) ||
        (find.claimed &&
            find.kind != FrontierKind.village &&
            !game.inspectMode) ||
        session.world.at(cell).buildingId != null) {
      return false;
    }
    unawaited(menu('frontier', frontierFind: find));
    return true;
  }

  void inspectTile(Cell cell, Offset position, {bool preferBuilding = false}) {
    if (game.movingFrom != null) {
      commitMove(position);
    } else if (HardwareKeyboard.instance.isAltPressed) {
      game.inspect(position);
      revealHud();
    } else if (!openFrontierAt(cell)) {
      if (preferBuilding && buildingTool(session.world.at(cell)) != null) {
        game.inspectBuilding(cell);
        game.inspectMode = false;
      } else if (game.interiorAt(position) case final target?) {
        openInterior(target);
      } else {
        game.inspect(position);
      }
      revealHud();
    }
  }

  void pointerDown(PointerDownEvent e) {
    if (menuOpen ||
        interior != null ||
        recordsVisible ||
        mapPress != null ||
        !game.canvasReady ||
        !inside(e.localPosition)) {
      return;
    }
    final kind = switch (e.buttons) {
      kMiddleMouseButton => _MapPressKind.pan,
      kSecondaryMouseButton =>
        space ? _MapPressKind.pan : _MapPressKind.secondary,
      kPrimaryMouseButton =>
        space
            ? _MapPressKind.pan
            : game.movingFrom != null ||
                  game.inspectMode ||
                  HardwareKeyboard.instance.isAltPressed
            ? _MapPressKind.inspect
            : _MapPressKind.build,
      _ => null,
    };
    if (kind == null) return;
    final cameraPress =
        kind == _MapPressKind.pan || kind == _MapPressKind.secondary;
    if (radialTile != null && !cameraPress) return;
    if (!cameraPress) game.enterTownAtScreen(e.localPosition);
    final cell = game.pick(e.localPosition);
    if (!cameraPress && !session.world.contains(cell)) return;
    if (radialTile != null) closeRadial();
    if (reviewOrder != null) setState(() => reviewOrder = null);
    focus.requestFocus();
    final press = _MapPress(
      e.pointer,
      kind,
      cell,
      e.localPosition,
      e.timeStamp,
    );
    if (kind == _MapPressKind.secondary &&
        game.selection == null &&
        game.hasLandAt(e.localPosition)) {
      press.heldTool = Tool.clear;
    } else if (kind == _MapPressKind.build &&
        session.world.contains(cell) &&
        session.world.occupied(cell) &&
        !brushArmed) {
      final lot = session.world.at(cell);
      final source = copyTileTool(lot);
      if (source != null && region.toolAvailable(source)) {
        press.heldTool = source;
      }
    }
    mapPress = press;
    holdCursor.value = press.heldTool == null ? null : press.origin;
    reportedInvalid = false;
    if (!cameraPress) game.highlightedTile = cell;
  }

  void updateMapPress(_MapPress press, Offset position, Duration now) {
    if (press.last == position) return;
    if (game.selection != null && press.kind == _MapPressKind.build) {
      if (!press.dragged && (position - press.origin).distance <= _dragSlop) {
        return;
      }
      final start = press.dragged ? game.pick(press.last) : press.tile;
      final target = game.pick(position);
      if (!press.dragged || start != target) {
        press.dragged = press.painting = true;
        updateSelection(start, target);
      }
      press.last = position;
      return;
    }
    if (!press.dragged) {
      if ((position - press.origin).distance <= _dragSlop) {
        if (press.heldTool != null) holdCursor.value = position;
        return;
      }
      press.dragged = true;
      final brush = press.kind == _MapPressKind.build && brushArmed;
      final heldTool = press.heldTool;
      if (brush || (heldTool != null && now - press.startedAt >= _buildHold)) {
        press.painting = true;
        game.following = null;
        var tile = press.tile;
        if (press.kind == _MapPressKind.secondary) {
          game.enterTownAtScreen(press.origin);
          tile = game.pick(press.origin);
        }
        session.beginStroke(
          brush ? tool : heldTool!,
          tile,
          copying: !brush && press.kind == _MapPressKind.build,
        );
      }
      if (press.movesCamera) game.cameraGesture = true;
    }
    if (press.movesCamera) {
      game.pan(position - press.last);
    } else if (press.painting && inside(position)) {
      paintAt(position);
    } else if (game.movingFrom != null) {
      game.hover(position);
    }
    holdCursor.value = press.painting && press.heldTool != null
        ? position
        : null;
    press.last = position;
  }

  void pointerMove(PointerMoveEvent e) {
    if (mapPress case final press? when press.pointer == e.pointer) {
      updateMapPress(press, e.localPosition, e.timeStamp);
    }
  }

  void pointerUp(PointerUpEvent e) {
    final press = mapPress;
    if (press == null || press.pointer != e.pointer) return;
    updateMapPress(press, e.localPosition, e.timeStamp);
    if (press.dragged) {
      if (game.selection != null && press.painting) {
        mapPress = null;
        game.clearPreview();
        setState(() {});
        return;
      }
      finishGesture();
      return;
    }
    mapPress = null;
    holdCursor.value = null;
    if (!inside(e.localPosition)) return;
    var tile = press.tile;
    if (press.kind == _MapPressKind.secondary) {
      if (game.selection != null) {
        toggleSelection();
        return;
      }
      game.enterTownAtScreen(press.origin);
      tile = game.pick(press.origin);
    }
    if (!session.world.contains(tile)) return;
    switch (press.kind) {
      case _MapPressKind.build:
        if (game.selection != null) {
          updateSelection(tile, tile, tap: true);
        } else if (colony.construction.orderAt(tile) case final order?) {
          game.clearPreview();
          setState(() => reviewOrder = order);
        } else if (brushArmed && tool != Tool.bridge) {
          placeOnce(tool, tile);
        } else {
          openRadial(press.tile, point: e.localPosition);
        }
      case _MapPressKind.secondary:
        if (session.world.occupied(tile)) {
          placeOnce(Tool.remove, tile);
        } else if (session.world.at(tile).clearable) {
          placeOnce(Tool.clear, tile);
        } else if (session.world.at(tile).terrain == Terrain.rock &&
            session.world.generation?.preset != EnvironmentPreset.caverns) {
          game.invalid(
            tile,
            'Research Mountain Surveying to cut a road through a narrow ridge.',
          );
        }
      case _MapPressKind.inspect:
        inspectTile(press.tile, e.localPosition);
      case _MapPressKind.pan:
        break;
    }
  }

  void finishGesture() {
    final first = colony.construction.orders.length;
    final stroke = session.stroke;
    orderRemovals(stroke);
    mapPress = null;
    holdCursor.value = null;
    game.cameraGesture = false;
    final committed = session.finishStroke();
    game.clearPreview();
    if (committed && stroke != null) {
      region.takeVillageControl(
        edited: stroke.changed,
        localBuildingEdit: stroke.changed.any(
          (cell) =>
              stroke.before.at(cell).buildingId != null ||
              session.world.at(cell).buildingId != null,
        ),
      );
      game.reconcile();
      region.discoverFromConstruction(stroke);
      game.constructionFeedback(
        stroke.changed,
        removed: stroke.tool == Tool.remove || stroke.tool == Tool.clear,
      );
      final news = switch (stroke.tool) {
        Tool.clear => 'A patch of land was cleared.',
        Tool.remove => 'Part of the settlement was taken down.',
        Tool.repair => 'The builders made repairs around town.',
        _ when stroke.tool.isRoad =>
          'The town laid more ${stroke.tool.label.toLowerCase()}.',
        _ => 'The builders put in ${stroke.tool.label.toLowerCase()}.',
      };
      region.active.chronicle.add(colony.clock, news);
      final name = stroke.tool.name;
      final count = buildUsage[name] ?? 0;
      buildUsage[name] = (count + 1).clamp(1, 1000000000);
      try {
        browser.saveBuildUsage(jsonEncode(buildUsage));
      } catch (_) {
        // the current session still remembers frequently used tools.
      }
      final saved = save();
      browser.sound(switch (stroke.tool) {
        Tool.remove => 'remove',
        Tool.clear => 'clear',
        Tool.bridge => 'bridge',
        Tool.repair => 'repair',
        _
            when stroke.changed.any(
              (cell) => session.world.at(cell).road.mountainPass,
            ) =>
          'cut',
        _ when stroke.tool.isRoad => 'path',
        _ => 'build',
      });
      if (saved) {
        final noun = stroke.tool == Tool.path
            ? 'path cell'
            : stroke.tool == Tool.remove
            ? 'piece'
            : stroke.tool == Tool.clear
            ? 'tile'
            : stroke.tool.label.toLowerCase();
        tell(
          '${stroke.changed.length} $noun${stroke.changed.length == 1 ? '' : 's'} ${stroke.tool == Tool.repair
              ? 'repaired'
              : stroke.tool == Tool.remove
              ? 'removed'
              : stroke.tool == Tool.clear
              ? 'cleared'
              : 'placed'} · ${Rules.coins(stroke.price)} coins',
        );
      }
    } else if (session.historyError != null) {
      tell(session.historyError!);
    } else if (stroke?.firstInvalid case final invalid?) {
      tell(invalid.message);
      browser.sound('invalid');
    }
    if (stroke != null) rememberOrders(first);
    if (mounted) setState(() {});
  }

  void cancelGesture({bool cancelMove = true, bool clearSelection = true}) {
    if (clearSelection) game.selection = null;
    reviewOrder = null;
    radialTile = null;
    radialPoint = null;
    game.highlightedTile = null;
    session.cancelStroke();
    mapPress = null;
    holdCursor.value = null;
    game.cameraGesture = false;
    if (cancelMove) game.movingFrom = null;
    game.clearPreview();
  }

  void cameraAction(void Function() action) {
    cancelGesture(cancelMove: false, clearSelection: false);
    action();
    focus.requestFocus();
  }

  KeyEventResult key(FocusNode node, KeyEvent e) {
    if (interior != null) {
      if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.escape) {
        closeInterior();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (menuOpen) return KeyEventResult.ignored;
    if (chronicleSearch.hasFocus) {
      if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.escape) {
        focus.requestFocus();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.escape) {
      if (recordsVisible) {
        showRecords(false);
        return KeyEventResult.handled;
      }
      if (reviewOrder != null || game.selection != null || mapPress != null) {
        changeTools(cancelGesture);
        return KeyEventResult.handled;
      }
    }
    if (e.logicalKey == LogicalKeyboardKey.space) {
      space = e is! KeyUpEvent;
      return KeyEventResult.handled;
    }
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    final modifier =
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;
    if (modifier) {
      if (k == LogicalKeyboardKey.keyZ &&
          lastPlan != null &&
          game.selection == null &&
          mapPress == null &&
          !recordsVisible) {
        undoPlans();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (game.selection?.stroke.changed.isNotEmpty == true) {
      if (k == LogicalKeyboardKey.enter ||
          k == LogicalKeyboardKey.numpadEnter) {
        if (mapPress == null) confirmSelection();
        return KeyEventResult.handled;
      }
      if (!{
        LogicalKeyboardKey.arrowLeft,
        LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.arrowUp,
        LogicalKeyboardKey.arrowDown,
        LogicalKeyboardKey.minus,
        LogicalKeyboardKey.equal,
        LogicalKeyboardKey.numpadAdd,
        LogicalKeyboardKey.numpadSubtract,
        LogicalKeyboardKey.keyT,
      }.contains(k)) {
        return KeyEventResult.ignored;
      }
    }
    if (k == LogicalKeyboardKey.digit1 || k == LogicalKeyboardKey.keyC) {
      select(Tool.cottage);
    } else if (k == LogicalKeyboardKey.digit2 || k == LogicalKeyboardKey.keyP) {
      select(Tool.path);
    } else if (k == LogicalKeyboardKey.digit3 || k == LogicalKeyboardKey.keyR) {
      select(Tool.remove);
    } else if (k == LogicalKeyboardKey.digit4 || k == LogicalKeyboardKey.keyG) {
      select(Tool.garden);
    } else if (k == LogicalKeyboardKey.digit5 || k == LogicalKeyboardKey.keyV) {
      select(Tool.green);
    } else if (k == LogicalKeyboardKey.digit6) {
      select(Tool.workshop);
    } else if (k == LogicalKeyboardKey.digit7) {
      select(Tool.market);
    } else if (k == LogicalKeyboardKey.digit8) {
      select(Tool.hall);
    } else if (k == LogicalKeyboardKey.digit9) {
      select(Tool.stoneRoad);
    } else if (k == LogicalKeyboardKey.digit0) {
      select(Tool.gardenPath);
    } else if (k == LogicalKeyboardKey.keyB && game.canvasReady) {
      final cell =
          game.highlightedTile ??
          game.pick(Offset(game.canvasSize.x / 2, game.canvasSize.y / 2));
      cancelGesture();
      brushArmed = false;
      openRadial(session.world.contains(cell) ? cell : session.world.arrival);
    } else if (k == LogicalKeyboardKey.keyW) {
      menu('region');
    } else if (k == LogicalKeyboardKey.keyI) {
      toggleInspection();
    } else if (k == LogicalKeyboardKey.keyM && game.movableSelection) {
      beginMove(game.inspectedCell!);
    } else if (k == LogicalKeyboardKey.keyT) {
      setSpeed(colony.speed == 4 ? 2 : 4);
    } else if (k == LogicalKeyboardKey.home || k == LogicalKeyboardKey.keyH) {
      cameraAction(() => game.home());
    } else if (k == LogicalKeyboardKey.equal ||
        k == LogicalKeyboardKey.numpadAdd) {
      cameraAction(() => game.zoom(1));
    } else if (k == LogicalKeyboardKey.minus ||
        k == LogicalKeyboardKey.numpadSubtract) {
      cameraAction(() => game.zoom(-1));
    } else if (k == LogicalKeyboardKey.arrowLeft) {
      cameraAction(() => game.pan(const Offset(48, 0)));
    } else if (k == LogicalKeyboardKey.arrowRight) {
      cameraAction(() => game.pan(const Offset(-48, 0)));
    } else if (k == LogicalKeyboardKey.arrowUp) {
      cameraAction(() => game.pan(const Offset(0, 48)));
    } else if (k == LogicalKeyboardKey.arrowDown) {
      cameraAction(() => game.pan(const Offset(0, -48)));
    } else if (k == LogicalKeyboardKey.escape) {
      game.following = null;
      game.clampCamera();
      cancelGesture();
      brushArmed = false;
      game.inspectMode = false;
      game.clearInspection();
      setState(() {});
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  bool hardwareKey(KeyEvent event) =>
      browserActive &&
      !preparingTerrain &&
      !foundingPending &&
      key(focus, event) == KeyEventResult.handled;

  bool get canPresentDiscovery =>
      !recordsVisible &&
      !game.playerPaused &&
      game.selection == null &&
      reviewOrder == null &&
      interior == null &&
      !menuOpen &&
      game.following == null &&
      !chronicleSearch.hasFocus &&
      mapPress == null &&
      seasonBanner == null &&
      unlockedLand == null &&
      visitedArea == null &&
      connectedArea == null &&
      charterCelebration == null &&
      session.stroke == null &&
      radialTile == null &&
      game.movingFrom == null &&
      !game.travellingBetweenTowns &&
      !game.suspended;

  void queueDiscoveryPresentation() {
    final discovery = region.pendingDiscovery;
    final newDiscovery =
        discovery != null && !identical(presentedDiscovery, discovery);
    if (discoveryPresentationQueued ||
        saveStatus == 'Not saved · export a copy' ||
        !canPresentDiscovery ||
        (!newDiscovery &&
            region.pendingPatron == null &&
            region.pendingFrontierReport == null)) {
      return;
    }
    discoveryPresentationQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      discoveryPresentationQueued = false;
      if (!mounted ||
          saveStatus == 'Not saved · export a copy' ||
          !canPresentDiscovery ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final offer = region.pendingDiscovery;
      if (offer != null && !identical(presentedDiscovery, offer)) {
        unawaited(menu('discoveries', celebrateDiscovery: true));
      } else if (region.pendingPatron != null) {
        unawaited(menu('patron'));
      } else if (region.pendingFrontierReport case final find?) {
        unawaited(menu('frontier', frontierFind: find));
      }
    });
  }

  Future<T?> showDecision<T>(
    WidgetBuilder builder, {
    bool dismissible = true,
  }) async {
    game.showModalBackdrop(true);
    try {
      return await showDialog<T>(
        context: context,
        barrierColor: const Color(0xa90b1612),
        barrierDismissible: dismissible,
        builder: (context) => DecisionVoice(
          play: (tone) => browser.sound('speech/$tone'),
          child: builder(context),
        ),
      );
    } finally {
      game.showModalBackdrop(false);
    }
  }

  void setMenuOpen(bool open) {
    if (open) cancelGesture();
    setState(() => menuOpen = open);
    game.menuVisible = open;
    if (!open) {
      game.discoveryVisible = false;
      focus.requestFocus();
    }
  }

  // the board lists a snapshot of time-limited offers for the current town.
  void noticeboardChanged(bool open) {
    if (!mounted) return;
    setMenuOpen(open);
    game.discoveryVisible = open;
    game.showModalBackdrop(open);
  }

  Future<void> menu(
    String action, {
    bool celebrateDiscovery = false,
    FrontierFind? frontierFind,
    String? hallId,
  }) async {
    recordsVisible = false;
    setMenuOpen(true);
    try {
      if (action == 'almanac') {
        browser.sound('almanac');
        region.collectAlmanac();
        game.showModalBackdrop(true);
        try {
          await showDialog<void>(
            context: context,
            builder: (_) => AlmanacDialog(region, game.art),
          );
        } finally {
          game.showModalBackdrop(false);
        }
        if (mounted) save();
      } else if (RegionalLetter.values
              .where((letter) => letter.action == action)
              .firstOrNull
          case final letter?) {
        browser.sound('letter');
        game.discoveryVisible = true;
        await showDecision<void>(
          (_) => CivicMandatesDialog(
            region,
            letter,
            onChanged: () => save(),
            onVisitPost: visitMapLocation,
          ),
        );
      } else if (action == 'knowledge') {
        browser.sound('tech');
        game.discoveryVisible = true;
        final next = await showDialog<String>(
          context: context,
          builder: (_) => KnowledgeDialog(region, game.art, (node) {
            if (!region.researchTechnology(node)) return false;
            save();
            browser.sound('unlock');
            return true;
          }, onSignetChanged: () => save()),
        );
        if (next != null && mounted) await menu(next);
      } else if (action == 'files') {
        final next = await showDialog<String>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('World files'),
            content: Text(saveStatus),
            actions: [
              TextButton(
                onPressed: () {
                  audioMuted = !audioMuted;
                  browser.mute(audioMuted);
                  Navigator.pop(context);
                },
                child: Text(audioMuted ? 'Enable sound' : 'Mute sound'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, 'export'),
                child: const Text('Export'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, 'import'),
                child: const Text('Import'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, 'new'),
                child: const Text('New landscape'),
              ),
            ],
          ),
        );
        if (next != null && mounted) await menu(next);
      } else if (action == 'guide') {
        game.discoveryVisible = true;
        final choice = await showDialog<GuideChoice>(
          context: context,
          builder: (_) => OpeningGuideDialog(region),
        );
        if (!mounted) return;
        if (choice?.tool != null) {
          select(choice!.tool!);
        } else if (choice?.action == 'resume') {
          setSpeed(2);
        } else if (choice?.action != null) {
          await menu(choice!.action!);
        }
      } else if (action == 'communities') {
        if (region.welcomeJourneyCommunities()) {
          save();
          tell(
            'New regional communities can arrive through connected habitats. Existing residents keep their identities.',
          );
        }
      } else if (action == 'simulation') {
        final adaptive = !colony.adaptivePlanning;
        for (final town in region.towns.values) {
          town.colony.adaptivePlanning = adaptive;
        }
        save();
        tell(
          adaptive
              ? 'Adaptive detail: routine decisions are less frequent in towns with 150+ residents. Full detail returns during emergencies or when many people are waiting.'
              : 'Full detail: residents make routine decisions at the original frequency.',
        );
      } else if (action == 'ferries') {
        final id = await showDialog<String>(
          context: context,
          builder: (_) => FerryDialog(
            colony,
            changed: () {
              save();
              setState(() {});
            },
          ),
        );
        if (id != null) {
          openInterior(InteriorTarget(InteriorKind.ferryDeck, id));
        }
      } else if (action == 'discoveries') {
        final offer = region.pendingDiscovery;
        presentedDiscovery = offer;
        // make the exact offer durable before the player can inspect its choices.
        if (offer != null && !save()) {
          return;
        }
        game.discoveryVisible = offer != null;
        final choice = offer == null
            ? await showDialog<String>(
                context: context,
                builder: (_) => DiscoveryDialog(region),
              )
            : await showDecision<String>(
                (_) => DiscoveryDialog(region, celebrate: celebrateDiscovery),
                dismissible: false,
              );
        final previouslyCharted = region.discovered.toSet();
        if (choice != null &&
            offer != null &&
            region.chooseDiscovery(offer.milestone, choice)) {
          save();
          final discovery = Discovery.decode(choice);
          final site = region.geography.sites
              .where(
                (site) =>
                    site.environment == discovery.environment &&
                    region.discovered.contains(site.id) &&
                    !previouslyCharted.contains(site.id),
              )
              .firstOrNull;
          if (site != null && mounted) {
            await showDialog<void>(
              context: context,
              builder: (_) => RegionMapDialog(
                region: region,
                art: game.art,
                visit: visitMapLocation,
                revealedSite: site,
              ),
            );
          }
        }
      } else if (action == 'society') {
        await showDialog<void>(
          context: context,
          builder: (_) => SocietyDialog(region.active),
        );
      } else if (action == 'frontier' && frontierFind != null) {
        if (frontierFind.reportedAt != null && !frontierFind.reportRead) {
          frontierFind.reportRead = true;
          save();
        }
        if (!frontierFind.claimed) {
          game.discoveryVisible = true;
          final choice = await showDecision<FrontierChoiceResult>(
            (_) => FrontierChoiceDialog(
              region,
              frontierFind,
              art: game.art,
              choose: (resolution) {
                if (!region.exploreFrontier(
                  frontierFind,
                  resolution: resolution,
                )) {
                  return false;
                }
                save();
                browser.sound(
                  frontierFind.kind == FrontierKind.treasure
                      ? 'find'
                      : 'unlock',
                );
                setState(() {});
                return true;
              },
            ),
          );
          game.discoveryVisible = false;
          if (!mounted || choice == null) return;
          if (choice == FrontierChoiceResult.locate ||
              frontierFind.kind == FrontierKind.village) {
            game.panToLand(frontierFind.focusCell, keepZoom: true);
            return;
          }
          if (frontierFind.kind != FrontierKind.ruins) return;
        }
        if (frontierFind.localVillage != null) {
          game.panToLand(frontierFind.focusCell, keepZoom: true);
          return;
        }
        final action = await showDialog<FrontierAction>(
          context: context,
          builder: (_) => FrontierDialog(
            region,
            find: frontierFind,
            art: game.art,
            onChanged: () {
              save();
              setState(() {});
            },
            restore: (find) {
              if (!region.restoreRuin(find)) return false;
              save();
              browser.sound('repair');
              setState(() {});
              return true;
            },
          ),
        );
        if (action != null) {
          if (action.visit && action.find.villageSite != null) {
            visitMapLocation(action.find.villageSite!);
          } else {
            game.panToLand(action.find.focusCell, keepZoom: true);
          }
        }
      } else if (action == 'land-offer' && region.hasLandOffer) {
        browser.sound('letter');
        if (region.landOfferTown case final town?) visitTown(town);
        region.announceLandOffer();
        save();
        game.discoveryVisible = true;
        final site = await showDecision<String>(
          (_) => RegionUnlockDialog(region, game.art),
        );
        if (site != null && mounted) {
          final before = region.surveyedLand.group(region.activeId);
          final survey =
              region.connectedCharters && region.towns.containsKey(site);
          if (region.unlockRegion(site)) {
            final joined = region.surveyedLand
                .group(region.activeId)
                .difference(before);
            final name = survey
                ? region.towns[site]!.name
                : region.charterTitle(site);
            final parcel = survey
                ? session.world.parcel
                : region.districtParcel(site);
            if (joined.isNotEmpty) {
              final neighbours = joined
                  .map((id) => region.towns[id]!.name)
                  .join(' · ');
              showUnlockedLand('Connected to $neighbours', connection: true);
            } else {
              showUnlockedLand(survey ? 'New land toward $name' : name);
            }
            if (parcel != null) {
              final focus = Cell(
                parcel.start + parcel.width ~/ 2,
                parcel.top + parcel.height ~/ 2,
              );
              game.panToLand(focus);
            } else {
              visitMapLocation(site);
            }
            save();
            browser.sound('charter');
            charterCelebration?.cancel();
            charterNumber++;
            charterCelebration = Timer(CoinCelebration.duration, () {
              if (mounted) setState(() => charterCelebration = null);
            });
          } else {
            tell(
              (region.connectedCharters
                      ? region.connectedCharterIssue(site)
                      : region.regionalUnlockIssue(site)) ??
                  'The offer changed.',
            );
          }
        }
      } else if (action == 'patron' && region.pendingPatron != null) {
        final site = region.pendingPatron!;
        if (!save()) return;
        game.discoveryVisible = true;
        final terms = await showDecision<PatronBond>(
          (_) => PatronPactDialog(region, site),
          dismissible: false,
        );
        if (terms != null && mounted && region.choosePatron(site, terms)) {
          save();
        }
      } else if (action == 'region') {
        browser.sound('map');
        final next = await showDialog<String>(
          context: context,
          builder: (_) => RegionMapDialog(
            region: region,
            art: game.art,
            visit: visitMapLocation,
            showWorldFiles: true,
            showProjects:
                region.towns.length > 1 ||
                region.active.stage.index >= DevelopmentStage.town.index ||
                region.freeBuild,
          ),
        );
        if (next != null && mounted) await menu(next);
      } else if (action == 'rename-town') {
        await renameCurrentTown();
      } else if (action == 'regional-projects') {
        game.discoveryVisible = true;
        await showRegionalProjects(hallId);
      } else if (action == 'incidents') {
        await showPreparedness();
      } else if (action == 'people') {
        browser.sound('people');
        game.showModalBackdrop(true);
        final String? id;
        try {
          id = await showDialog<String>(
            context: context,
            builder: (_) =>
                TownLifeDialog(region: region, atlas: game.residentAtlas),
          );
        } finally {
          game.showModalBackdrop(false);
        }
        if (id != null && mounted) {
          browser.sound('follow');
          game.following = id;
          game.centerOnFollower();
          syncFollowInterior();
        }
      } else if (action == 'stories') {
        await showHistory();
      } else if (action == 'export') {
        browser.exportFile(region.snapshot().text);
        tell('Exported a portable landscape copy.');
      } else if (action == 'import') {
        final text = await browser.importFile();
        if (text.isNotEmpty && mounted) {
          final imported = SettlementRegion.decode(text);
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Replace the active settlement?'),
              content: const Text(
                'This import replaces your entire current region, including all its towns. Export your current copy first to keep it.',
              ),
              actions: [
                TextButton(
                  onPressed: () => browser.exportFile(region.snapshot().text),
                  child: const Text('Export current copy'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Keep current settlement'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Replace settlement'),
                ),
              ],
            ),
          );
          if (confirmed != true || !mounted) return;
          replaceRegion(imported);
          migrationSafe = true;
          final saved = save();
          game.home();
          if (saved) tell('Landscape imported.');
        }
      } else if (action == 'new') {
        final draft = await showDialog<WorldDraft>(
          context: context,
          builder: (_) => WorldCreationDialog(
            available: [
              for (final p in EnvironmentPreset.values)
                if (p.index < EnvironmentPreset.pineUplands.index ||
                    p.newFrontier ||
                    p.hasLandscapeVariant ||
                    region.discoveries.any((d) => d.environment == p) ||
                    !region.freeBuild &&
                        region.discovered.any(
                          (id) => region.geography.site(id).environment == p,
                        ))
                  p,
            ],
            exportCurrent: () => browser.exportFile(region.snapshot().text),
          ),
        );
        if (draft != null && mounted) {
          final prepared = await prepareWorld(
            () => draft.createRegion(
              paidTechnology: true,
              ecologicalTerrain: true,
              livingTowns: true,
            ),
          );
          if (prepared == null || !mounted) return;
          foundingPending = true;
          replaceRegion(prepared..setSpeed(2));
          migrationSafe = true;
          game.home();
          await holdFoundingAudience();
        }
      } else if (action == 'world') {
        final info = session.world.generation;
        final seed = info?.seedText ?? session.world.seed.toString();
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(info?.preset.label ?? 'Existing settlement'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Mode · ${PlayMode.of(region).label}'),
                  SelectableText('Seed: $seed'),
                  Text(
                    info == null
                        ? 'Legacy landscape · original authored layout preserved.'
                        : 'Generation v${info.version} · 40 × 30 cells · concrete land saved.',
                  ),
                  const SizedBox(height: 12),
                  for (final t in Terrain.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('${t.label}: ${t.instruction}'),
                    ),
                  const Text(
                    'Wet paths cost 1.5× travel time (2× after prolonged Wetlands rain); weather uses the larger penalty once. Stone stays 18% quicker and withstands bank floods. Complete bridges stay above floods; protect their approaches. Clear costs 1; Plant 1; Bridge 3 per water cell.',
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: seed));
                  tell('Seed copied.');
                },
                child: const Text('Copy seed'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Back to settlement'),
              ),
            ],
          ),
        );
      } else if (action == 'help') {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('A small place, shaped by you'),
            content: SingleChildScrollView(
              child: Text(
                '1 Cottage (5 coins) · 2 Path · 3 Remove · 4/G Farm (8) · 5/V Park (6)\n'
                'Pick a plan on the shelf, then click a tile or drag a row. Select lets you mark separate sites before confirming. Tap a plan to cancel it. Undo recalls unfinished work from your last stroke. Done puts the tool away.\n\n'
                'Left-click for the build menu. Hold left-click on a placed tile until the circle fills, then drag to copy it. Woodland clears as you build. Hold right-click until the circle fills, then drag to clear woodland or wet ground. A quick right-drag pans. Right-click a tile to clear or remove it. Release to commit, or press Escape to cancel.\n\n'
                'Farms have ${Rules.gardenCapacity} work positions: people must reach them and work to earn ${Rules.coins(Rules.workIncomePerSecond)} coins/second each. The settlement grant adds 20 coins per 150-second day. Paths and demolition are free.\n\n'
                'Parks have ${Rules.greenCapacity} visitor spaces for actual social visits and relaxation. Work and leisure improve mood after real activity; newcomers get 75 seconds of grace. Connected, successful neighbourhoods can gather in the evening.\n\n'
                'Landscape: Clear trees/wet ground (1), Plant a tree (1), Bridge a straight bank-to-bank span (3/water cell). Water blocks travel until the whole bridge connects. Clear marsh for buildings; roads can use it slowly. Stone mitigates wet ground and rain.\n\n'
                'New landscape lets you choose Survival or Creative, an environment and a seed. Export before replacing your town. World information shows the mode, terrain rules and a copyable seed.\n\n'
                'Preparedness (B): Firehouse 18 coins / 2 automatic staff; Watchpost 14 / 1 guard; Refuge 10 / 8 temporary shelter spaces. Inn 16 / 1 worker, 4 social spaces. Repair damaged safe buildings for 1–5 coins.\n\n'
                'Survival gives new towns three days before destructive incidents. Creative runs non-destructive events. Prepare roads, staff and shelter. Inhabitants respond on their own.\n\n'
                'W: regional map, discovery, founding, trade and projects. B opens the radial build menu. 6 Workshop · 7 Market · 8 Hall · 9 Stone Road · 0 Garden Path.\n\n'
                'I toggles inspection. Townsfolk lists the people who live here. Chronicle records their news. Use Tile details in the radial menu to inspect a building. Move (M) relocates an inspected building for free. Escape cancels. Click again to cycle overlapping people. Alt-click: quick inspection. T switches between 2× and 4×. People follow their routines automatically.\n\n'
                'Middle-drag or Space-drag pans. Scroll or +/− zooms. H returns to the lane.\n\n'
                'Automatic checkpoints belong to this browser and origin. Export is portable. Old saves are backed up before migration. No ROAG dungeon storage is used.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Back to the landscape'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      tell(
        action == 'import'
            ? 'Import refused. The current landscape is unchanged. ${e is FormatException ? e.message : 'The file could not be read.'}'
            : 'Could not export this landscape.',
      );
    } finally {
      if (mounted) setMenuOpen(false);
    }
  }

  Future<void> showHistory() async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(colony.scenario.label),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(colony.scenario.description),
                for (var i = 0; i < colony.scenario.objectives.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${colony.scenarioCompleted.contains(i) ? '✓' : '○'} ${colony.scenario.objectives[i]}',
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to building'),
          ),
        ],
      ),
    );
  }

  Future<void> renameCurrentTown() async {
    final town = region.active;
    var name = town.name;
    final confirmed = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Name this settlement'),
        content: TextFormField(
          initialValue: name,
          maxLength: 32,
          decoration: const InputDecoration(labelText: 'Settlement name'),
          onChanged: (value) => name = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, name),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
    if (confirmed == null || !mounted) return;
    try {
      if (region.rename(town.siteId, confirmed)) save();
    } on FormatException catch (error) {
      tell(error.message);
    }
  }

  Future<void> showRegionalProjects(String? hallId) async {
    final town = region.active, site = town.siteId;
    final hall = town.colony.world.places[hallId];
    final offers = [
      for (final entry in RegionalProgression.projectNames.entries)
        if (hallId == null || entry.key == 'landmark')
          (
            entry.key,
            entry.value,
            region.projectIssue(entry.key, site, hallId: hallId),
          ),
    ];
    final chosen = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(hallId == null ? 'Regional projects' : 'Wayfarer Monument'),
        scrollable: true,
        content: SizedBox(
          width: 440,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                hall == null
                    ? town.name
                    : '${town.name} · Hall ${hall.x + 1}, ${hall.y + 1}',
              ),
              Text(
                '${region.goodsAvailable(town, TradeGood.materials)} Materials · '
                '${region.goodsAvailable(town, TradeGood.wares)} Crafted Wares'
                "${region.freeBuild ? '' : ' · ${Rules.coins(town.colony.session.money)} coins'}",
              ),
              for (final (id, name, issue) in offers) ...[
                const Divider(height: 24),
                if (hallId == null)
                  Text(name, style: const TextStyle(color: Color(0xffe8d096))),
                if (region.projects.contains(id))
                  const Text('Completed')
                else ...[
                  Text(region.projectRules(id)),
                  if (id == 'landmark' && hallId == null)
                    const Text(
                      'Select a Community Hall on the street, then Tile details and Wayfarer Monument.',
                      style: TextStyle(color: Color(0xffb8b894)),
                    )
                  else ...[
                    if (issue != null)
                      Text(
                        issue,
                        style: const TextStyle(color: Color(0xffb8b894)),
                      ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: issue == null
                          ? () => Navigator.pop(context, id)
                          : null,
                      child: Text(
                        hallId == null
                            ? 'Complete $name'
                            : 'Raise at this Hall',
                      ),
                    ),
                  ],
                ],
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (chosen == null || !mounted) return;
    if (region.completeProject(chosen, site, hallId: hallId)) {
      save();
    } else {
      tell('Conditions changed while the offer was open.');
    }
  }

  Future<void> showPreparedness() async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Preparedness & incidents'),
        content: SizedBox(
          width: 430,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  colony.incidentMode == IncidentMode.peaceful
                      ? 'This town schedules non-destructive events. An incident already underway continues.'
                      : 'As the town grows, local weather, terrain and town conditions can bring trouble.',
                ),
                const SizedBox(height: 12),
                Text(
                  colony.incident?.description ?? 'No active incident. Staff your Firehouses, Watchposts and Apothecaries, and keep Refuges connected.',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Firebreaks limit woodland fires. Stone approaches stay open in floods. Apothecaries need provisions to prepare care. Watchposts and shared gathering places help settle unrest. Repair damage after the danger passes.',
                ),
                for (final h in colony.incidentHistory.reversed.take(6))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${h.kind} · ${h.outcome} · ${h.damage} damage · ${h.responders} arrived · ${h.sheltered} sheltered',
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to building'),
          ),
        ],
      ),
    );
  }

  void replaceColony(Colony next) =>
      replaceRegion(SettlementRegion.fromColony(next));

  void showUnlockedLand(String name, {bool connection = false}) {
    if (seasonBanner != null) pendingSeason = seasonBanner;
    seasonBannerTimer?.cancel();
    seasonBanner = null;
    visitedArea = null;
    unlockedLand = connection ? null : name;
    connectedArea = connection ? name : null;
    landBannerTimer?.cancel();
    landBannerTimer = Timer(WorldBanner.duration, () {
      if (mounted) setState(() => unlockedLand = connectedArea = null);
    });
  }

  void replaceRegion(SettlementRegion next) {
    cancelGesture();
    game.playerPaused = false;
    lastPlan = null;
    recordsVisible = false;
    visitCheckpoint?.cancel();
    final revision = colony.navigation.revision;
    for (final town in next.towns.values) {
      town.colony.rebaseNavigation(revision);
    }
    if (![1, 2, 4].contains(next.speed)) next.setSpeed(2);
    next.politicsVersion = 1;
    next.enableConnectedCharters();
    next.enableHouseholdLife();
    next.enableResearchConstruction();
    next.almanac.enabled = true;
    charterCelebration?.cancel();
    charterCelebration = null;
    landBannerTimer?.cancel();
    areaArrival?.cancel();
    unlockedLand = visitedArea = connectedArea = null;
    region = next;
    updateSeasonBanner();
    brushArmed = false;
    presentedDiscovery = null;
    game.region = region;
    game.colony = colony;
    game.resetPresentation();
    revealHud();
  }

  void visitMapLocation(String id) {
    final district = region.charterDistricts[id];
    final town = region.towns[district?.$1 ?? id];
    if (town == null) return;
    final cell = region.charterFocus(id);
    areaArrival?.cancel();
    if (seasonBanner != null) pendingSeason = seasonBanner;
    seasonBannerTimer?.cancel();
    landBannerTimer?.cancel();
    setState(() {
      seasonBanner = null;
      unlockedLand = connectedArea = null;
      visitedArea = district == null ? town.name : region.charterTitle(id);
      visitNumber++;
    });
    landBannerTimer = Timer(WorldBanner.duration, () {
      if (mounted) setState(() => visitedArea = null);
    });
    if (game.panToRegionalTown(town.siteId, cell: cell)) return;
    void arrive() {
      visitTown(town.siteId);
      if (cell != null) game.locate(cell);
    }

    if (game.reducedMotion) {
      arrive();
    } else {
      areaArrival = Timer(const Duration(milliseconds: 540), arrive);
    }
  }

  void visitTown(String id, {Offset? cameraCentre}) {
    if (id == region.activeId || !region.towns.containsKey(id)) return;
    final panning = game.cameraGesture;
    lastPlan = null;
    reviewOrder = null;
    if (cameraCentre == null) cancelGesture();
    final camera = game.camera.viewfinder;
    game.rememberLocalCamera();
    region.visit(id);
    updateSeasonBanner();
    game.colony = colony;
    game.resetPresentation();
    final remembered = region.active.camera;
    if (cameraCentre != null) {
      camera.position = Vector2(cameraCentre.dx, cameraCentre.dy);
      game.cameraGesture = panning;
    } else if (remembered == null) {
      game.home();
    } else {
      camera.position = Vector2(remembered[0], remembered[1]);
      camera.zoom = remembered[2];
      game.clampCamera();
    }
    revealHud();
    if (panning) {
      scheduleVisitCheckpoint();
    } else {
      save();
    }
    setState(() {});
  }

  void scheduleVisitCheckpoint() {
    visitCheckpoint?.cancel();
    visitCheckpoint = Timer(const Duration(milliseconds: 260), () {
      if (game.cameraGesture) {
        scheduleVisitCheckpoint();
      } else {
        unawaited(saveAutomatic());
      }
    });
  }

  void setSpeed(int speed) {
    if (![1, 2, 4].contains(speed)) return;
    setState(() => region.setSpeed(speed));
    save();
    focus.requestFocus();
  }

  void toggleInspection() {
    recordsVisible = false;
    cancelGesture();
    setState(() {
      brushArmed = false;
      game.inspectMode = !game.inspectMode;
      if (!game.inspectMode) game.clearInspection();
    });
    revealHud();
    focus.requestFocus();
  }

  void beginMove(Cell from) {
    if (!session.world.contains(from) ||
        buildingTool(session.world.at(from)) == null) {
      return;
    }
    cancelGesture();
    setState(() {
      game.movingFrom = from;
      game.inspectMode = false;
      game.clearInspection();
    });
    revealHud();
    focus.requestFocus();
  }

  void commitMove(Offset point) {
    final from = game.movingFrom;
    if (from == null) return;
    final plan = evaluateMove(session.world, from, game.pick(point));
    if (!session.relocate(plan)) {
      game.invalid(plan.cell, plan.message);
      tell(plan.message);
      return;
    }
    region.takeVillageControl(edited: [from, plan.cell]);
    game.movingFrom = null;
    game.clearPreview();
    game.reconcile();
    game.feedback(plan.cell, true, false);
    region.active.chronicle.add(
      colony.clock,
      'A building was moved to a new site.',
    );
    save();
    browser.sound('build');
    tell('Building moved · Free · identity and past earnings retained');
  }

  void revealHud() {
    if (hudScroll.hasClients) hudScroll.jumpTo(0);
  }

  void locateConcern(String resident) {
    final r = colony.people[resident];
    if (r == null) return;
    final workConcern = colony.requests
        .forResident(resident)
        .any(
          (q) => q.state == RequestState.accepted && q.need == Need.workAccess,
        );
    final target = workConcern
        ? colony.world.places[r.workId] ?? colony.world.cottages[resident]
        : colony.world.cottages[resident];
    if (target != null) cameraAction(() => game.locate(target));
  }

  Widget inspectionPanel() {
    final person = colony.actor(game.inspectedResident);
    final cell = game.inspectedCell;
    final lot = person == null && cell != null && colony.world.contains(cell)
        ? colony.world.at(cell)
        : null;
    final contents = <(String, String)>[
      ...?BuildArt.contents[lot?.place],
      if (lot?.placeId != null && lot?.placeId == region.active.landmark)
        ('regional-monument', 'Wayfarer Monument'),
      if (person != null)
        ...switch (colony.visits[person.homeId]?.role) {
          VisitorRole.merchant => const [('visitor-bag', 'Travelling pack')],
          VisitorRole.storyteller => const [
            ('visitor-torch', 'Story circle torch'),
          ],
          _ => const <(String, String)>[],
        },
    ];
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: (game.canvasSize.y * .47).clamp(140, 480),
      ),
      child: Container(
        color: const Color(0xf5202a25),
        padding: const EdgeInsets.all(12),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (person != null)
                Image.asset(
                  'assets/images/${Appearance.sprite(person.bodyId, person.palette)}.png',
                  width: 36,
                  height: 36,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.none,
                ),
              Text(
                game.inspection ?? '',
                style: const TextStyle(fontSize: 11, color: Color(0xffeadfbd)),
              ),
              if (contents.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text(
                  'Contents',
                  style: TextStyle(fontSize: 11, color: Color(0xffd8c78f)),
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    for (final (sprite, label) in contents)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/images/$sprite.png',
                            width: 24,
                            height: 24,
                            filterQuality: FilterQuality.none,
                            color: const Color(0xffddd0ab),
                            colorBlendMode: BlendMode.srcIn,
                          ),
                          const SizedBox(width: 4),
                          Text(label, style: const TextStyle(fontSize: 10)),
                        ],
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  if (person == null &&
                      game.inspectedCell != null &&
                      InteriorTarget.forBuilding(colony, game.inspectedCell!) !=
                          null)
                    TextButton(
                      onPressed: () => openInterior(
                        InteriorTarget.forBuilding(
                          colony,
                          game.inspectedCell!,
                        )!,
                      ),
                      child: Text(
                        colony.world.at(game.inspectedCell!).place ==
                                Place.cargoWharf
                            ? 'Open ship deck'
                            : 'Open interior',
                      ),
                    ),
                  if (person == null &&
                      lot != null &&
                      [
                        Place.frontierGate,
                        Place.wideFrontierGate,
                      ].contains(lot.place))
                    TextButton(
                      onPressed: () {
                        final id = lot.placeId!, issue = colony.gateIssue(id);
                        if (issue != null) {
                          tell(issue);
                          return;
                        }
                        if (colony.toggleGate(id)) {
                          browser.sound('gate');
                          save();
                          setState(() {});
                        }
                      },
                      child: Text(
                        colony.gates[lot.placeId]?.closed == true
                            ? 'Open frontier gate'
                            : 'Close frontier gate',
                      ),
                    ),
                  if (lot?.place == Place.hall &&
                      !region.projects.contains('landmark'))
                    TextButton(
                      onPressed: () =>
                          menu('regional-projects', hallId: lot!.placeId),
                      child: const Text('Wayfarer Monument'),
                    ),
                  if (person == null && game.cottageOccupant != null)
                    TextButton(
                      onPressed: game.inspectCottageOccupant,
                      child: const Text('Inspect resident'),
                    ),
                  if (person != null &&
                      colony.requests
                          .forResident(person.homeId)
                          .any((r) => r.state == RequestState.accepted))
                    TextButton(
                      onPressed: () => locateConcern(person.homeId),
                      child: const Text('Locate request'),
                    ),
                  if ((lot == null ? null : copyTileTool(lot))
                      case final Tool source when region.toolAvailable(source))
                    TextButton(
                      onPressed: () => select(source),
                      child: Text('Copy ${source.label}'),
                    ),
                  if (game.movableSelection)
                    TextButton(
                      onPressed: () => beginMove(game.inspectedCell!),
                      child: const Text('Move building · Free (M)'),
                    ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        game.clearInspection();
                        game.inspectMode = false;
                      });
                      focus.requestFocus();
                    },
                    child: const Text('Close'),
                  ),
                ],
              ),
              const Text(
                'Escape closes · I toggles inspect mode',
                style: TextStyle(fontSize: 10, color: Color(0xffa4b39d)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  TownChroniclePanel townChronicle(Widget header) => TownChroniclePanel(
    town: region.active,
    region: region,
    controller: hudScroll,
    searchFocus: chronicleSearch,
    onNoticeboardChanged: noticeboardChanged,
    landOffer: region.hasLandOffer ? () => menu('land-offer') : null,
    letters: {
      for (final letter in RegionalLetter.values)
        if (letter.notice(region) case final notice?)
          letter.label: (
            open: () => menu(letter.action),
            pending: notice.pending,
            sprite: letter.sprite,
            summary: notice.summary,
          ),
    },
    frontierChoices: region.openFrontierChoices.toList(growable: false),
    readFrontier: (find) => menu('frontier', frontierFind: find),
    header: header,
  );

  Widget settlementHud(String? hint, int lost) {
    final happiness = colony.happinessMean;
    final mood = happiness >= 70
        ? 'Content'
        : happiness >= 45
        ? 'Settled'
        : 'Uneasy';
    return _settlementHud(hint, lost, happiness, mood);
  }

  Widget _settlementHud(String? hint, int lost, int happiness, String mood) {
    final board = colony.construction;
    final project = board.active ?? board.orders.firstOrNull;
    final population = colony.householdPopulation;
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xff202a25),
        border: Border(left: BorderSide(color: Color(0xff475441))),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (_, bounds) {
                    final button = TextButton.icon(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 28),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      onPressed: () => menu('region'),
                      icon: const Icon(Icons.public, size: 16),
                      label: Text(
                        'Region · ${region.active.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11),
                      ),
                    );
                    final stage = Tooltip(
                      message: 'Regional map (W)',
                      child: Text(
                        region.active.stage.label,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xffbdd1b3),
                        ),
                      ),
                    );
                    if (bounds.maxWidth < 200) {
                      return Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [button, stage],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: button),
                        stage,
                      ],
                    );
                  },
                ),
                Wrap(
                  spacing: 4,
                  children: [
                    TextButton.icon(
                      onPressed: () => menu('knowledge'),
                      icon: const Icon(Icons.account_tree_outlined, size: 14),
                      label: const Text(
                        'Tech tree',
                        style: TextStyle(fontSize: 10),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => menu('almanac'),
                      icon: const SizedBox.square(
                        dimension: 16,
                        child: CustomPaint(painter: _AlmanacBookIcon()),
                      ),
                      label: const Text(
                        'Almanac',
                        style: TextStyle(fontSize: 10),
                      ),
                    ),
                    if (colony.places(Place.ferryLanding).isNotEmpty ||
                        colony.ferries.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => menu('ferries'),
                        icon: const Icon(Icons.directions_boat, size: 14),
                        label: const Text(
                          'Ferries',
                          style: TextStyle(fontSize: 10),
                        ),
                      ),
                    TextButton.icon(
                      onPressed: () => menu('people'),
                      icon: const Icon(Icons.groups, size: 14),
                      label: const Text(
                        'Townsfolk',
                        style: TextStyle(fontSize: 10),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Tooltip(
                      message:
                          'Productive work · ${Rules.coins(colony.workEarned)} coins\n'
                          'Market visits · ${Rules.coins(colony.tradeEarned)} coins\n'
                          'Visiting merchants · ${Rules.coins(colony.visitorEarned)} coins\n'
                          'Grants · ${Rules.coins(colony.grantEarned)} coins\n'
                          'Frontier finds · ${Rules.coins(region.frontierCoins(region.activeId))} coins\n'
                          "${colony.civicSpent == 0 ? '' : 'Civic support · −${Rules.coins(colony.civicSpent)} coins\n'}"
                          "${colony.visitorSpent == 0 ? '' : 'Encores · −${Rules.coins(colony.visitorSpent)} coins\n'}"
                          'No maintenance costs.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            label:
                                'Treasury: ${Rules.coins(session.money)} coins',
                            excludeSemantics: true,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Image.asset(
                                  'assets/images/coin.png',
                                  width: 16,
                                  height: 16,
                                  filterQuality: FilterQuality.none,
                                  color: const Color(0xffead39b),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      Rules.coins(session.money),
                                      style: const TextStyle(
                                        color: Color(0xffead39b),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Text(
                            'Grant +20 coins/day',
                            style: TextStyle(
                              fontSize: 9,
                              color: Color(0xffa4b39d),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Tooltip(
                          message:
                              'Home residents · ${colony.people.length}\n'
                              'Family members · ${population - colony.people.length}\n'
                              'Each home can send one worker.\n'
                              'For another, place a Cottage beside a connected road.',
                          child: Text(
                            '$population ${population == 1 ? 'person' : 'people'}${lost > 0 ? ' · $lost cut off' : ''}',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Tooltip(
                          message: 'Base 50 · recent work +15 · leisure +15 · gathering +10. Persistent connection −20; missed work/leisure −10 each after grace. I inspects actual causes.',
                          child: Text(
                            '$mood $happiness',
                            style: const TextStyle(
                              color: Color(0xffbcd7ac),
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final speed in [1, 2, 4])
                          Tooltip(
                            message: '$speed× simulation',
                            child: TextButton(
                              style: TextButton.styleFrom(
                                minimumSize: const Size(36, 32),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                backgroundColor: colony.speed == speed
                                    ? const Color(0xff46543a)
                                    : null,
                                foregroundColor: const Color(0xffeed396),
                              ),
                              onPressed: () => setSpeed(speed),
                              child: Text(
                                '$speed×',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (project != null)
                      Tooltip(
                        message: 'Right-click a plan to cancel it and reclaim the reserved coins.',
                        child: Text(
                          '${board.orders.length} · ${project.label} ${(project.fraction * 100).floor()}%',
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xffedd49d),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xff475441)),
          Expanded(
            child: townChronicle(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (game.following case final id?)
                    TextButton(
                      onPressed: () {
                        game.following = null;
                        game.clampCamera();
                        setState(() {});
                      },
                      child: Text(
                        'Stop following ${colony.actor(id)?.name ?? 'resident'}',
                      ),
                    ),
                  if (game.inspection != null) ...[
                    inspectionPanel(),
                    const Divider(color: Color(0xff475441)),
                  ],
                  if (hint != null) ...[
                    Text(hint, style: const TextStyle(fontSize: 11)),
                    const SizedBox(height: 8),
                  ],
                  if (brushArmed) ...[
                    Text(
                      '${(session.stroke?.tool ?? tool).label} brush',
                      style: const TextStyle(
                        fontSize: 10,
                        height: 1.5,
                        color: Color(0xff94a28b),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (region.constructionVersion > 0 &&
                      !region.freeBuild &&
                      region.towns.length == 1 &&
                      (region.charterDistricts.isEmpty ||
                          region.active.stage == DevelopmentStage.village))
                    OpeningGuidePanel(
                      OpeningGuide.of(region),
                      open: () => menu('guide'),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget withSeasonBanner(Widget scene) => Stack(
    fit: StackFit.expand,
    children: [
      scene,
      if (visitedArea case final name?)
        WorldBanner.visit(name, key: ValueKey(visitNumber))
      else if (connectedArea case final message?)
        WorldBanner.connection(message, key: ValueKey(message))
      else if (unlockedLand case final name?)
        WorldBanner.land(name, key: ValueKey(name))
      else if (seasonBanner case final season?)
        WorldBanner.season(season.$1, season.$2, key: ValueKey(season)),
    ],
  );

  final _hudScene = HudSceneCache();
  @override
  Widget build(BuildContext context) {
    game.reducedMotion = MediaQuery.disableAnimationsOf(context);
    final lost = recordsVisible
        ? _hudScene.disconnectedHomes(session.world)
        : 0;
    return Scaffold(
      body: withSeasonBanner(
        Focus(
          autofocus: true,
          focusNode: focus,
          onFocusChange: (focused) {
            if (!focused) {
              space = false;
              cancelGesture();
            }
          },
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              children: [
                Positioned.fill(
                  child: Semantics(
                    container: true,
                    explicitChildNodes: true,
                    label: 'Settlement world',
                    child: ClipRect(
                      child: Listener(
                        onPointerDown: (event) {
                          if (radialTile != null) pointerDown(event);
                        },
                        onPointerMove: pointerMove,
                        onPointerUp: pointerUp,
                        onPointerCancel: (event) {
                          if (mapPress?.pointer == event.pointer) {
                            setState(cancelGesture);
                          }
                        },
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: ExcludeFocus(
                                excluding: interior != null,
                                child: ExcludeSemantics(
                                  excluding: interior != null,
                                  child: Stack(
                                    children: [
                                      Positioned.fill(
                                        child: MouseRegion(
                                          onExit: (_) {
                                            if (mapPress == null &&
                                                radialTile == null) {
                                              game.highlightedTile = null;
                                              game.clearPreview();
                                            }
                                          },
                                          onHover: (e) {
                                            if (!menuOpen &&
                                                radialTile == null &&
                                                game.canvasReady) {
                                              final cell = game.pick(
                                                e.localPosition,
                                              );
                                              game.highlightedTile =
                                                  session.world.contains(cell)
                                                  ? cell
                                                  : null;
                                              if (brushArmed ||
                                                  game.movingFrom != null) {
                                                game.hover(e.localPosition);
                                              }
                                            }
                                          },
                                          child: Listener(
                                            onPointerDown: pointerDown,
                                            onPointerSignal: (e) {
                                              if (e is PointerScrollEvent &&
                                                  !menuOpen) {
                                                GestureBinding
                                                    .instance
                                                    .pointerSignalResolver
                                                    .register(e, (event) {
                                                      cameraAction(
                                                        () => game.zoom(
                                                          e.scrollDelta.dy < 0
                                                              ? 1
                                                              : -1,
                                                          e.localPosition,
                                                        ),
                                                      );
                                                    });
                                              }
                                            },
                                            child: GameWidget(
                                              game: game,
                                              autofocus: false,
                                              loadingBuilder: (_) =>
                                                  const Center(
                                                    child: Text(
                                                      'Opening the landscape…',
                                                    ),
                                                  ),
                                              errorBuilder: (_, error) {
                                                browser.hideLoading();
                                                return Center(
                                                  child: Text(
                                                    'Could not open the landscape. Reload to try again.\n$error',
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (colony.incident != null)
                                        Positioned(
                                          left: 20,
                                          top: 112,
                                          child: SizedBox(
                                            width: 320,
                                            child: Card(
                                              color: const Color(0xee202a25),
                                              child: TextButton(
                                                onPressed: () {
                                                  final c = colony.buildingCell(
                                                    colony.incident!.target,
                                                  );
                                                  if (c != null) {
                                                    game.locate(c);
                                                    game.inspectBuilding(c);
                                                  }
                                                  menu('incidents');
                                                },
                                                child: Text(
                                                  '${colony.incident!.title} · ${colony.incident!.phaseLabel} · locate / details',
                                                  style: const TextStyle(
                                                    color: Color(0xffe3b586),
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      if (colony.incident == null &&
                                          colony.incidentHistory.isNotEmpty &&
                                          colony.clock -
                                                  colony
                                                      .incidentHistory
                                                      .last
                                                      .ends <
                                              12)
                                        Positioned(
                                          left: 20,
                                          top: 112,
                                          child: SizedBox(
                                            width: 320,
                                            child: Card(
                                              color: const Color(0xee202a25),
                                              child: TextButton(
                                                onPressed: () =>
                                                    menu('incidents'),
                                                child: Text(
                                                  '${colony.incidentHistory.last.kind}: ${colony.incidentHistory.last.outcome} · ${colony.incidentHistory.last.damage} damage · inspect recovery',
                                                  style: const TextStyle(
                                                    color: Color(0xffd4c795),
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: IgnorePointer(
                                child: ValueListenableBuilder<Offset?>(
                                  valueListenable: holdCursor,
                                  builder: (_, position, _) => position == null
                                      ? const SizedBox.shrink()
                                      : Stack(
                                          children: [
                                            Positioned(
                                              left: position.dx + 13,
                                              top: position.dy + 12,
                                              child: TweenAnimationBuilder<double>(
                                                key: ObjectKey(mapPress),
                                                duration: _buildHold,
                                                tween: Tween(begin: 0, end: 1),
                                                builder: (_, value, _) =>
                                                    SizedBox.square(
                                                      dimension: 17,
                                                      child:
                                                          CircularProgressIndicator(
                                                            value: value,
                                                            strokeWidth: 2.5,
                                                            backgroundColor:
                                                                const Color(
                                                                  0xff34443b,
                                                                ),
                                                            color: Color.lerp(
                                                              const Color(
                                                                0xffecd399,
                                                              ),
                                                              const Color(
                                                                0xffd2e5b0,
                                                              ),
                                                              value,
                                                            ),
                                                          ),
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                            if (radialTile != null)
                              Positioned.fill(
                                child: RadialBuildMenu(
                                  layout: radialLayout,
                                  art: game.art,
                                  page: radialPage,
                                  highlighted: radialHighlight,
                                  free: session.unlimited,
                                  tileSize:
                                      SettlementGame.tile *
                                      game.camera.viewfinder.zoom,
                                  onHover: (index) {
                                    if (radialHighlight != index) {
                                      setState(() => radialHighlight = index);
                                    }
                                  },
                                  onBackgroundTap: (point) {
                                    final cell = game.pick(point);
                                    if (cell == radialTile ||
                                        !session.world.contains(cell)) {
                                      closeRadial();
                                    } else {
                                      openRadial(cell, point: point);
                                    }
                                  },
                                  onInspect: () {
                                    final cell = radialTile!,
                                        point = radialPoint!;
                                    closeRadial();
                                    inspectTile(
                                      cell,
                                      point,
                                      preferBuilding: true,
                                    );
                                  },
                                  onSelect: chooseRadial,
                                  onPage: (page) => setState(() {
                                    radialPage = page;
                                    radialHighlight = null;
                                  }),
                                ),
                              ),
                            if (interior != null)
                              Positioned.fill(
                                child: InteriorView(
                                  book: region.almanac,
                                  target: interior!,
                                  colony: colony,
                                  art: game.art,
                                  onExit: closeInterior,
                                  onChanged: () {
                                    setState(() {});
                                    save();
                                  },
                                  onLocateResident: () {
                                    final target = interior!;
                                    final resident = target.occupant(colony);
                                    final home = target.location(colony);
                                    if (resident == null || home == null) {
                                      return;
                                    }
                                    closeInterior();
                                    game.inspectBuilding(home);
                                    game.inspectCottageOccupant();
                                    final ferry = colony.ferryById(
                                      resident.ferryRide,
                                    );
                                    game.locate(
                                      ferry == null
                                          ? resident.cell
                                          : Cell(
                                              (ferry.position.dx / 12).floor(),
                                              (ferry.position.dy / 12).floor(),
                                            ),
                                    );
                                  },
                                  onSpeed: setSpeed,
                                ),
                              ),
                            if (charterCelebration != null)
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: Semantics(
                                    identifier: 'charter-coin-celebration',
                                    label: connectedArea != null
                                        ? 'Settlements connected'
                                        : 'Land charter accepted',
                                    child: CoinCelebration(
                                      key: ValueKey(charterNumber),
                                      lane: 76,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (interior == null && radialTile == null && game.canvasReady)
                  Positioned.fill(
                    child: Semantics(
                      container: true,
                      explicitChildNodes: true,
                      label: 'Settlement controls',
                      child: streetControls(lost),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    visitCheckpoint?.cancel();
    charterCelebration?.cancel();
    seasonBannerTimer?.cancel();
    landBannerTimer?.cancel();
    areaArrival?.cancel();
    browser.unwatchActivity();
    HardwareKeyboard.instance.removeHandler(hardwareKey);
    holdCursor.dispose();
    hudScroll.dispose();
    chronicleSearch.dispose();
    focus.dispose();
    super.dispose();
  }
}

class _AlmanacBookIcon extends CustomPainter {
  const _AlmanacBookIcon();

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = const Color(0xffe8d096);
    canvas.save();
    canvas.scale(size.width / 16, size.height / 16);
    canvas.drawPath(
      Path()
        ..moveTo(1, 3)
        ..lineTo(5, 3)
        ..lineTo(8, 5)
        ..lineTo(11, 3)
        ..lineTo(15, 3)
        ..lineTo(15, 12)
        ..lineTo(11, 12)
        ..lineTo(8, 14)
        ..lineTo(5, 12)
        ..lineTo(1, 12)
        ..close(),
      ink,
    );
    ink.color = const Color(0xff202b24);
    canvas.drawRect(const Rect.fromLTWH(7, 5, 2, 7), ink);
    canvas.drawRect(const Rect.fromLTWH(3, 6, 3, 1), ink);
    canvas.drawRect(const Rect.fromLTWH(10, 6, 3, 1), ink);
    canvas.drawRect(const Rect.fromLTWH(3, 8, 3, 1), ink);
    canvas.drawRect(const Rect.fromLTWH(10, 8, 3, 1), ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AlmanacBookIcon oldDelegate) => false;
}
