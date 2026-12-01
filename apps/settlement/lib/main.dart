import 'dart:async';
import 'dart:convert';

import 'package:flutter/scheduler.dart';

import 'package:flame/game.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'browser.dart' as browser;
import 'model.dart';
import 'colony.dart';
import 'ferry_dialog.dart';
import 'rules.dart';
import 'appearance.dart';
import 'settlement_game.dart';
import 'build_thumbnail.dart';
import 'build_art.dart';
import 'dialogue.dart';
import 'resident_request.dart';
import 'world_creation.dart';
import 'region.dart';
import 'region_map.dart';
import 'debug_session.dart';
import 'debug_panel.dart';
import 'discovery_dialog.dart';
import 'construction_catalogue.dart';
import 'opening_guide.dart';
import 'opening_guide_widgets.dart';
import 'interior.dart';
import 'frontier_dialog.dart';
import 'interior_view.dart';
import 'vessel_presentation.dart';
import 'land_expansion.dart';
import 'land_expansion_dialog.dart';
import 'hud_scene_cache.dart';

const sudoEnabled = bool.fromEnvironment('SETTLEMENT_SUDO');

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

class _LandscapePageState extends State<LandscapePage> {
  late SettlementRegion region;
  Colony get colony => region.active.colony;
  LandscapeSession get session => colony.session;
  bool migrationSafe = true, needsMigrationSave = false;
  late final SettlementGame game;
  final focus = FocusNode();
  Tool tool = Tool.cottage;
  Placement? preview;
  String saveStatus = 'Autosave in this browser';
  String notice = '';
  int noticeId = 0;
  bool muted = false, space = false, menuOpen = false;
  bool introduction = false;
  bool celebratingLand = false;
  int landCelebrationId = 0;
  int landSpent = 0;
  DiscoveryOffer? presentedDiscovery;
  bool discoveryPresentationQueued = false;
  final catalogueKey = GlobalKey();
  final hudScroll = ScrollController();
  Offset? inspectionStart;
  bool inspectionDragged = false;
  Offset? last;
  int? pointer;
  bool panning = false, reportedInvalid = false;
  Conversation? conversation;
  InteriorTarget? interior, interiorCandidate;
  Colony? interiorColony;
  Cell? contextBuilding;
  Offset? contextAnchor;
  SettlementDebugSession? debugSession;
  List<double>? normalCamera;
  bool preparingTerrain = false,
      terrainLoadStarted = false,
      browserActive = true;
  bool normalMigrationSafe = true;
  String normalSaveStatus = '';

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(hardwareKey);
    region = const WorldDraft(
      '202',
      EnvironmentPreset.plains,
      PlayMode.survival,
      true,
    ).createRegion(guidedConstruction: true, ecologicalTerrain: true);
    try {
      final saved = browser.loadLocal();
      introduction = saved.isEmpty;
      if (saved.isNotEmpty) {
        region = SettlementRegion.decode(saved);
        if (jsonDecode(saved)['discoveries'] == null) {
          try {
            browser.backupDiscoveries(saved);
            needsMigrationSave = true;
          } catch (_) {
            migrationSafe = false;
            notice = 'Could not preserve the pre-discovery save. Export a copy; autosave is paused.';
          }
        }
        if (jsonDecode(saved)['schema'] != SettlementRegion.schema) {
          try {
            final schema = jsonDecode(saved)['schema'] as int;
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
        saveStatus = 'Saved in this browser';
      }
    } catch (_) {
      migrationSafe = false;
      saveStatus = 'Saved landscape could not be opened';
      notice = 'Temporary landscape. Your saved copy is protected; export before leaving.';
    }
    presentedDiscovery = null;
    game = SettlementGame(
      colony,
      (p) {
        if (mounted) setState(() => preview = p);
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
            if (mounted) unawaited(prepareWorld(() => loaded));
          });
        }
      },
      profile: Uri.base.queryParameters['profile'] == '1',
      onState: () {
        if (interior != null &&
            (!identical(interiorColony, colony) || !interior!.exists(colony))) {
          closeInterior();
        }
        if (game.profile) {
          game.measure(
            'metricsEncodeAndBridge',
            () => browser.reportMetrics(jsonEncode(game.metrics)),
          );
        }
        if (mounted) {
          setState(() {});
          queueDiscoveryPresentation();
        }
      },
      onCheckpoint: () {
        if (mounted) unawaited(saveAutomatic());
      },
    );
    game.region = region;
    game.introductionVisible = introduction;
    if (game.profile) {
      SchedulerBinding.instance.addTimingsCallback(recordFrameTimings);
    }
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

  void recordFrameTimings(List<FrameTiming> frames) {
    for (final frame in frames) {
      game.recordTiming('flutterBuild', frame.buildDuration.inMicroseconds);
      game.recordTiming('flutterRaster', frame.rasterDuration.inMicroseconds);
      game.recordTiming('flutterTotal', frame.totalSpan.inMicroseconds);
    }
  }

  bool save() => game.measure('saveTotal', saveProfiled);
  Future<void> saveAutomatic() async {
    if (debugSession != null || !migrationSafe) return;
    final source = region;
    try {
      late Future<bool> written;
      final accepted = game.measure('autosaveSubmit', () {
        final snapshot = region.snapshot();
        return region.persist(
          snapshot,
          (text) => written = browser.saveLocalAsync(text),
        );
      });
      if (!accepted) return;
      if (await written &&
          mounted &&
          identical(source, region) &&
          debugSession == null) {
        setState(() => saveStatus = 'Saved in this browser');
      }
    } catch (_) {
      if (mounted && identical(source, region) && debugSession == null) {
        final firstFailure = saveStatus != 'Not saved · export a copy';
        setState(() => saveStatus = 'Not saved · export a copy');
        if (firstFailure) {
          tell(
            'Browser storage is unavailable or full. Export a portable copy from the menu.',
          );
        }
      }
    }
  }

  bool saveProfiled() {
    if (debugSession != null) {
      saveStatus = 'Sudo copy · normal autosave paused';
      return false;
    }
    try {
      if (!migrationSafe) throw StateError('Original save is protected.');
      final snapshot = game.measure('snapshotEncode', region.snapshot);
      if (!game.measure(
        'validateAndStore',
        () => region.persist(
          snapshot,
          (text) =>
              game.measure('storageBridge', () => browser.saveLocal(text)),
        ),
      )) {
        throw StateError(
          'The region changed before its checkpoint could be written.',
        );
      }
      saveStatus = 'Saved in this browser';
      return true;
    } catch (_) {
      final firstFailure = saveStatus != 'Not saved · export a copy';
      saveStatus = 'Not saved · export a copy';
      if (firstFailure) {
        tell(
          'Browser storage is unavailable or full. Export a portable copy from the menu.',
        );
      }
      return false;
    }
  }

  void openInterior(InteriorTarget target) {
    if (!target.exists(colony)) return;
    if (target.kind == InteriorKind.shipDeck &&
        !vesselPoses(
          colony,
          region,
        ).any((v) => v.sailing && v.dockId == target.id)) {
      tell('The ship is away from the local shore.');
      return;
    }
    cancelGesture();
    game.clearPreview();
    setState(() {
      interior = target;
      interiorColony = colony;
      game.interiorVisible = true;
    });
    focus.requestFocus();
  }

  void closeInterior() {
    if (!mounted || interior == null) return;
    setState(() {
      interior = null;
      interiorColony = null;
      game.interiorVisible = false;
    });
    focus.requestFocus();
  }

  void select(Tool next) {
    if (!region.toolAvailable(next)) {
      tell(
        'Choose a Seasonal Discovery that unlocks ${next.label}. View the construction list on each card.',
      );
      return;
    }
    cancelGesture();
    setState(() {
      tool = next;
      game.tool = next;
      game.inspectMode = false;
      game.clearInspection();
      conversation = null;
      game.dialogueOpen = false;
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

  void pointerDown(PointerDownEvent e) {
    if (menuOpen ||
        interior != null ||
        celebratingLand ||
        pointer != null ||
        !game.canvasReady ||
        !inside(e.localPosition)) {
      return;
    }
    final pan =
        space || e.buttons & (kSecondaryMouseButton | kMiddleMouseButton) != 0;
    if (!pan && e.buttons & kPrimaryMouseButton == 0) return;
    final picked = game.pick(e.localPosition);
    if (!pan && !session.world.contains(picked)) {
      final world = session.world;
      final side = LandDirection.values
          .where(
            (d) =>
                world.canExpand(d) &&
                world
                    .adjoining(d, EnvironmentPreset.plains)
                    .contains(picked.x, picked.y),
          )
          .firstOrNull;
      if (side != null) {
        unawaited(menu('land', landDirection: side));
        return;
      }
    }
    final find = region.frontierAt(picked);
    if (!pan &&
        find != null &&
        find.visibleIn(session.world) &&
        (!find.claimed ||
            find.kind == FrontierKind.village ||
            game.inspectMode) &&
        !HardwareKeyboard.instance.isAltPressed &&
        game.movingFrom == null &&
        (game.inspectMode ||
            tool != Tool.remove && tool != Tool.repair && !tool.isLandscape) &&
        session.world.at(picked).buildingId == null) {
      unawaited(menu('frontier', frontierFind: find));
      return;
    }
    focus.requestFocus();
    final entry =
        !pan &&
            game.movingFrom == null &&
            !HardwareKeyboard.instance.isAltPressed &&
            (game.inspectMode ||
                tool != Tool.remove && tool != Tool.repair && !tool.isLandscape)
        ? game.interiorAt(e.localPosition)
        : null;
    if (entry != null) {
      pointer = e.pointer;
      last = e.localPosition;
      inspectionStart = e.localPosition;
      inspectionDragged = false;
      interiorCandidate = entry;
      return;
    }
    if (!pan &&
        (game.movingFrom != null ||
            game.inspectMode ||
            HardwareKeyboard.instance.isAltPressed)) {
      pointer = e.pointer;
      inspectionStart = e.localPosition;
      inspectionDragged = false;
      last = e.localPosition;
      return;
    }
    pointer = e.pointer;
    last = e.localPosition;
    panning = pan;
    game.cameraGesture = pan;
    final cell = game.pick(e.localPosition);
    if (!space &&
        e.buttons == kSecondaryMouseButton &&
        game.movingFrom == null &&
        session.world.contains(cell) &&
        buildingTool(session.world.at(cell)) != null) {
      contextBuilding = cell;
      contextAnchor = e.position;
    }
    reportedInvalid = false;
    if (!pan) {
      session.beginStroke(tool, game.pick(e.localPosition));
      paintAt(e.localPosition);
    }
  }

  void pointerMove(PointerMoveEvent e) {
    if (pointer != e.pointer || last == null) return;
    if (inspectionStart != null) {
      if ((e.localPosition - inspectionStart!).distance > 5) {
        inspectionDragged = true;
        if (interiorCandidate != null && !game.inspectMode) {
          final start = inspectionStart!;
          interiorCandidate = null;
          inspectionStart = null;
          session.beginStroke(tool, game.pick(start));
          paintAt(e.localPosition);
          last = e.localPosition;
          return;
        }
      }
      if (game.movingFrom != null) game.hover(e.localPosition);
      return;
    }
    if (contextBuilding != null) {
      if ((e.position - contextAnchor!).distance <= 5) return;
      contextBuilding = null;
    }
    if (!inside(e.localPosition)) {
      finishGesture();
      return;
    }
    if (panning) {
      game.pan(e.localPosition - last!);
    } else {
      paintAt(e.localPosition);
    }
    last = e.localPosition;
  }

  void pointerUp(PointerUpEvent e) {
    if (pointer != e.pointer) return;
    if (inspectionStart != null) {
      if (!inspectionDragged &&
          (e.localPosition - inspectionStart!).distance <= 5) {
        if (interiorCandidate != null) {
          final entry = interiorCandidate!;
          interiorCandidate = null;
          inspectionStart = null;
          pointer = null;
          last = null;
          openInterior(entry);
          return;
        }
        if (game.movingFrom != null) {
          commitMove(e.localPosition);
        } else {
          conversation = null;
          game.dialogueOpen = false;
          game.inspect(e.localPosition);
          revealHud();
        }
      }
      interiorCandidate = null;
      inspectionStart = null;
      pointer = null;
      last = null;
      setState(() {});
      return;
    }
    if (contextBuilding != null &&
        (e.position - contextAnchor!).distance <= 5) {
      final cell = contextBuilding!;
      finishGesture();
      contextBuilding = null;
      buildingMenu(cell, e.position);
      return;
    }
    if (!panning && inside(e.localPosition)) paintAt(e.localPosition);
    finishGesture();
  }

  void finishGesture() {
    final stroke = session.stroke;
    pointer = null;
    last = null;
    panning = false;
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
      game.feedback(stroke.changed.last, true, stroke.tool == Tool.remove);
      final saved = save();
      browser.sound(
        stroke.tool == Tool.remove
            ? 'remove'
            : stroke.tool.isRoad
            ? 'path'
            : 'place',
      );
      if (saved) {
        final noun = stroke.tool == Tool.path
            ? 'path cell'
            : stroke.tool == Tool.remove
            ? 'piece'
            : stroke.tool.label.toLowerCase();
        tell(
          '${stroke.changed.length} $noun${stroke.changed.length == 1 ? '' : 's'} ${stroke.tool == Tool.repair
              ? 'repaired'
              : stroke.tool == Tool.remove
              ? 'removed'
              : 'placed'} · ${Rules.coins(stroke.price)} coins',
        );
      }
    } else if (session.historyError != null) {
      tell(session.historyError!);
    } else if (stroke?.firstInvalid != null) {
      browser.sound('invalid');
    }
    if (mounted) setState(() {});
  }

  void cancelGesture({bool cancelMove = true}) {
    interiorCandidate = null;
    inspectionStart = null;
    inspectionDragged = false;
    session.cancelStroke();
    pointer = null;
    last = null;
    panning = false;
    game.cameraGesture = false;
    contextBuilding = null;
    contextAnchor = null;
    if (cancelMove) game.movingFrom = null;
    game.clearPreview();
  }

  void cameraAction(void Function() action) {
    cancelGesture(cancelMove: false);
    action();
    focus.requestFocus();
  }

  void history(bool redo) {
    if (session.stroke != null) {
      cancelGesture();
      return;
    }
    cancelGesture();
    if (redo ? session.redo() : session.undo()) {
      game.reconcile(restored: true);
      final saved = save();
      game.clearPreview();
      browser.sound('undo');
      if (saved) tell(redo ? 'Redone' : 'Undone');
      setState(() {});
    } else if (session.historyError != null) {
      tell(session.historyError!);
    }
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
    if (e.logicalKey == LogicalKeyboardKey.space) {
      if (conversation != null && !focus.hasPrimaryFocus) {
        return KeyEventResult.ignored;
      }
      space = e is! KeyUpEvent;
      return KeyEventResult.handled;
    }
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    final modifier =
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;
    if (modifier && k == LogicalKeyboardKey.keyZ) {
      history(HardwareKeyboard.instance.isShiftPressed);
      return KeyEventResult.handled;
    }
    if (modifier && k == LogicalKeyboardKey.keyY) {
      history(true);
      return KeyEventResult.handled;
    }
    if (modifier) return KeyEventResult.ignored;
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
    } else if (k == LogicalKeyboardKey.keyB) {
      cancelGesture();
      final catalogue = catalogueKey.currentContext;
      if (catalogue != null) {
        Scrollable.ensureVisible(
          catalogue,
          duration: game.reducedMotion
              ? Duration.zero
              : const Duration(milliseconds: 160),
        );
      }
    } else if (k == LogicalKeyboardKey.keyW) {
      menu('region');
    } else if (k == LogicalKeyboardKey.keyI) {
      toggleInspection();
    } else if (k == LogicalKeyboardKey.keyM && game.movableSelection) {
      beginMove(game.inspectedCell!);
    } else if (k == LogicalKeyboardKey.keyT) {
      setSpeed(switch (colony.speed) {
        0 => 1,
        1 => 2,
        2 => 4,
        _ => 0,
      });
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
      cancelGesture();
      game.inspectMode = false;
      game.clearInspection();
      conversation = null;
      game.dialogueOpen = false;
      setState(() {});
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  bool hardwareKey(KeyEvent event) =>
      !preparingTerrain && key(focus, event) == KeyEventResult.handled;

  bool get canPresentDiscovery =>
      interior == null &&
      !menuOpen &&
      !celebratingLand &&
      !introduction &&
      debugSession == null &&
      conversation == null &&
      pointer == null &&
      session.stroke == null &&
      game.movingFrom == null &&
      !game.suspended;

  void queueDiscoveryPresentation() {
    final offer = region.pendingDiscovery;
    if (offer == null ||
        identical(presentedDiscovery, offer) ||
        discoveryPresentationQueued ||
        !canPresentDiscovery) {
      return;
    }
    discoveryPresentationQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      discoveryPresentationQueued = false;
      if (!mounted ||
          !identical(region.pendingDiscovery, offer) ||
          identical(presentedDiscovery, offer) ||
          !canPresentDiscovery ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      unawaited(menu('discoveries', celebrateDiscovery: true));
    });
  }

  Future<void> menu(
    String action, {
    bool celebrateDiscovery = false,
    LandDirection landDirection = LandDirection.east,
    FrontierFind? frontierFind,
  }) async {
    cancelGesture();
    setState(() => menuOpen = true);
    game.clearPreview();
    game.menuVisible = true;
    try {
      if (action == 'guide') {
        final choice = await showDialog<GuideChoice>(
          context: context,
          builder: (_) => OpeningGuideDialog(region),
        );
        if (choice?.tool != null) {
          select(choice!.tool!);
        } else if (choice?.action == 'undo') {
          history(false);
        } else if (choice?.action == 'resume') {
          setSpeed(1);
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
        if (debugSession == null && offer != null && !save()) {
          return;
        }
        game.discoveryVisible = offer != null;
        final choice = await showDialog<String>(
          context: context,
          barrierDismissible: offer == null,
          builder: (_) =>
              DiscoveryDialog(region, celebrate: celebrateDiscovery),
        );
        if (choice != null &&
            offer != null &&
            region.chooseDiscovery(offer.milestone, choice)) {
          save();
          tell(
            'Discovery chosen. ${Discovery.decode(choice).label} is active across this region.',
          );
        }
      } else if (action == 'land') {
        game.discoveryVisible = true;
        final choice = await showDialog<LandSelection>(
          context: context,
          builder: (_) =>
              LandExpansionDialog(region, initialDirection: landDirection),
        );
        final cost = region.freeBuild ? 0 : region.parcelPrice;
        if (choice != null &&
            region.unlockParcel(choice.biome, direction: choice.direction)) {
          landSpent = cost;
          game.reconcile();
          final saved = save();
          game.revealParcel();
          browser.sound('unlock');
          setState(() => celebratingLand = true);
          final token = ++landCelebrationId;
          if (saved) {
            tell(
              region.freeBuild
                  ? '${choice.biome.label} unlocked · Free'
                  : '${choice.biome.label} unlocked · −${Rules.coins(cost)} coins',
            );
          }
          Future<void>.delayed(const Duration(milliseconds: 2500), () {
            if (mounted && token == landCelebrationId) {
              setState(() => celebratingLand = false);
            }
          });
        } else if (choice != null) {
          tell(
            region.expansionIssue(choice.biome, direction: choice.direction) ??
                'The land could not be unlocked.',
          );
        }
      } else if (action == 'society') {
        await showDialog<void>(
          context: context,
          builder: (_) => SocietyDialog(region.active),
        );
      } else if (action == 'sudo' && sudoEnabled) {
        enterDebug();
      } else if (action == 'frontier') {
        final action = await showDialog<FrontierAction>(
          context: context,
          builder: (_) => FrontierDialog(
            region,
            selected: frontierFind,
            art: game.art,
            onChanged: () {
              save();
              setState(() {});
            },
            restore: (find) {
              if (!region.restoreRuin(find)) return false;
              save();
              browser.sound('build');
              setState(() {});
              return true;
            },
            explore: (find) {
              if (!region.exploreFrontier(find)) return false;
              save();
              browser.sound('unlock');
              setState(() {});
              return true;
            },
          ),
        );
        if (action != null) {
          if (action.visit && action.find.villageSite != null) {
            visitTown(action.find.villageSite!);
          } else {
            game.locate(action.find.focusCell);
          }
        }
      } else if (action == 'region') {
        await showDialog<void>(
          context: context,
          builder: (_) => RegionMapDialog(
            region: region,
            art: game.art,
            changed: () {
              save();
              setState(() {});
            },
            visit: visitTown,
          ),
        );
      } else if (action == 'incidents') {
        await showPreparedness();
      } else if (action == 'stories') {
        await showHistory();
      } else if (action == 'yearwatch') {
        setSpeed(colony.speed == 16 ? 1 : 16);
        tell(
          'Year watch: ${colony.speed}×. Ordinary speed buttons still work.',
        );
      } else if (action == 'climate') {
        await showClimate();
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
                'This import replaces your entire current region, all its towns and undo history. Export your current copy first to keep it.',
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
          introduction = false;
          game.introductionVisible = false;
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
              guidedConstruction: true,
              ecologicalTerrain: true,
            ),
          );
          if (prepared == null || !mounted) return;
          replaceRegion(prepared);
          migrationSafe = true;
          introduction = true;
          game.introductionVisible = true;
          final saved = save();
          game.home();
          if (saved) tell('${draft.preset.label} · seed ${draft.seed}');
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
                'Click or drag, release to commit one stroke. Escape cancels. Undo during a stroke cancels it first.\n\n'
                'Farms have ${Rules.gardenCapacity} work positions: people must reach them and work to earn ${Rules.coins(Rules.workIncomePerSecond)} coins/second each. The settlement grant adds 20 coins per 150-second day. Paths and demolition are free.\n\n'
                'Parks have ${Rules.greenCapacity} visitor spaces for actual social visits and relaxation. Work and leisure improve mood after real activity; newcomers get 75 seconds of grace. Connected, successful neighbourhoods can gather in the evening.\n\n'
                'Landscape: Clear trees/wet ground (1), Plant a tree (1), Bridge a straight bank-to-bank span (3/water cell). Water blocks travel until the whole bridge connects. Clear marsh for buildings; roads can use it slowly. Stone mitigates wet ground and rain.\n\n'
                'New landscape lets you choose Survival or Creative, an environment and a seed. Export before replacing your town. World information shows the mode, terrain rules and a copyable seed.\n\n'
                'Preparedness (B): Firehouse 18 coins / 2 automatic staff; Watchpost 14 / 1 guard; Refuge 10 / 8 temporary shelter spaces. Inn 16 / 1 worker, 4 social spaces. Repair damaged safe buildings for 1–5 coins. Fresh unused repairs can be undone; used work and new damage remain forward.\n\n'
                'Survival gives new towns three days before destructive incidents. Creative runs non-destructive events. Prepare roads, staff and shelter. Inhabitants respond on their own.\n\n'
                'W: regional map, discovery, founding, trade and projects. B: scroll to the sidebar build catalogue. 6 Workshop · 7 Market · 8 Hall · 9 Stone Road · 0 Garden Path.\n\n'
                'I: inspect; Talk opens a short optional conversation. Move (M) relocates an inspected building for free; right-click offers the same shortcut. Escape cancels. Click again to cycle overlapping people. Alt-click: quick inspection. T cycles pause/1×/2×/4×. People follow their routines automatically.\n\n'
                'Right/middle or Space-drag pans. Scroll or +/− zooms. H returns to the lane. Ctrl/⌘ Z undoes; Shift Z redoes. Undo changes construction charges, not earned income or time.\n\n'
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
      if (mounted) {
        setState(() => menuOpen = false);
        game.menuVisible = false;
        game.discoveryVisible = false;
        focus.requestFocus();
      }
    }
  }

  Future<void> showHistory() async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${colony.scenario.label} · settlement history'),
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
                const SizedBox(height: 12),
                const Text(
                  'Objectives are optional, remain completed and never end the town. Peaceful keeps destructive incident goals optional. History records actual outcomes; no repeatable reward claims.',
                ),
                if (colony.stories.isEmpty && colony.incidentHistory.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text('No major memories yet. Keep building.'),
                  ),
                for (final s in colony.stories.reversed)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      'Day ${(s.time / Rules.day).floor() + 1} · ${s.time.toStringAsFixed(1)}s · (${s.cell.x + 1}, ${s.cell.y + 1})\n${s.outcome}',
                    ),
                  ),
                for (final h in colony.incidentHistory.reversed.where(
                  (h) => !colony.stories.any((s) => s.source == h.id),
                ))
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      'Earlier · Day ${(h.ends / Rules.day).floor() + 1}\n${h.kind}: ${h.outcome}; ${h.damage} damage, ${h.responders} arrived responders.',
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
                      : 'This town schedules occasional destructive incidents after an introductory grace period. Pause with Ⅱ while planning.',
                ),
                const SizedBox(height: 12),
                Text(
                  colony.incident?.description ?? 'No active incident. Build connected Firehouses, Watchposts and Refuges through B. Staff train by actually reaching work; no individual commands.',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Fire: gaps stop spread. Floods: coherent bank overflow; Stone Roads and complete bridges stay open, ordinary roads close temporarily. Wildlife and brigands: guards within 10 weighted road steps must arrive. Caravan: real Inn service or spare Refuge space. Repair after danger passes.',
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

  void replaceRegion(SettlementRegion next) {
    cancelGesture();
    final revision = colony.navigation.revision;
    for (final town in next.towns.values) {
      town.colony.rebaseNavigation(revision);
    }
    region = next;
    presentedDiscovery = null;
    debugSession?.region = next;
    game.region = region;
    game.introductionVisible = introduction;
    game.colony = colony;
    game.resetPresentation();
    conversation = null;
    revealHud();
  }

  void enterDebug() {
    if (!sudoEnabled) return;
    if (debugSession != null) return;
    save();
    final debug = SettlementDebugSession(region);
    normalCamera = [
      game.camera.viewfinder.position.x,
      game.camera.viewfinder.position.y,
      game.camera.viewfinder.zoom,
    ];
    normalMigrationSafe = migrationSafe;
    normalSaveStatus = saveStatus;
    debugSession = debug;
    region = debug.region;
    game.region = region;
    game.introductionVisible = introduction;
    game.colony = colony;
    game.debugOverlay = true;
    game.resetPresentation();
    conversation = null;
    saveStatus = 'Sudo copy · normal autosave paused';
    revealHud();
    browser.registerDebug(
      () {
        try {
          return debug.snapshot();
        } catch (e) {
          return jsonEncode({'ok': false, 'error': '$e'});
        }
      },
      (text) {
        try {
          if (!mounted || !identical(debugSession, debug) || menuOpen) {
            throw StateError('Sudo is inactive or a menu is open.');
          }
          final data = jsonDecode(text);
          if (data is! Map<String, dynamic>) {
            throw const FormatException('Command must be an object.');
          }
          final result = runDebug(data);
          return jsonEncode({
            'ok': true,
            'message': result,
            'diagnostics': debug.diagnostics,
          });
        } catch (e) {
          return jsonEncode({'ok': false, 'error': '$e'});
        }
      },
    );
    tell('Sudo copy opened. The normal region is frozen and protected.');
  }

  String runDebug(Map<String, dynamic> data) {
    final debug = debugSession;
    if (debug == null) throw StateError('Open Sudo / Debug first.');
    cancelGesture();
    final message = debug.command(data);
    setState(() {});
    tell(message);
    return message;
  }

  void debugAction(Map<String, dynamic> data) {
    try {
      runDebug(data);
    } catch (e) {
      tell('$e');
    }
    focus.requestFocus();
  }

  void leaveDebug() {
    final debug = debugSession;
    if (debug == null || menuOpen) return;
    cancelGesture();
    debug.close();
    browser.unregisterDebug();
    region = debug.original;
    debugSession = null;
    game.region = region;
    game.introductionVisible = introduction;
    game.colony = colony;
    game.debugOverlay = false;
    game.resetPresentation();
    conversation = null;
    migrationSafe = normalMigrationSafe;
    saveStatus = normalSaveStatus;
    final camera = normalCamera!;
    game.camera.viewfinder.position.setValues(camera[0], camera[1]);
    game.camera.viewfinder.zoom = camera[2];
    revealHud();
    tell('Returned to the normal region. Sudo changes were discarded.');
    setState(() {});
    focus.requestFocus();
  }

  void visitTown(String id) {
    if (id == region.activeId || !region.towns.containsKey(id)) return;
    cancelGesture();
    final camera = game.camera.viewfinder;
    region.active.camera = [camera.position.x, camera.position.y, camera.zoom];
    region.visit(id);
    game.colony = colony;
    game.resetPresentation();
    conversation = null;
    final remembered = region.active.camera;
    if (remembered == null) {
      game.home();
    } else {
      camera.position.setValues(remembered[0], remembered[1]);
      camera.zoom = remembered[2];
    }
    revealHud();
    save();
    setState(() {});
  }

  Future<void> showClimate() async {
    final calendar = colony.climate.calendar;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          '${colony.season.label} ${calendar.seasonDay(colony.clock)} · Year ${calendar.year(colony.clock)}',
        ),
        content: SizedBox(
          width: 370,
          child: Text(
            'Day ${colony.day} · ${colony.phase}\n${colony.weather.label}: ${colony.weather.effect}\n\n${colony.climate.forecast(colony.clock)}\n\n'
            '${calendar.daysPerSeason} days per season · 150 seconds per day. Farm output: Spring +10%, Summer ordinary, Autumn +15%, Winter −20%; Wind −5%, Snow −10%; Good Harvest ×1.25. Combined output is capped at 65–150%. Current Farm multiplier: ${(colony.climate.farmMultiplier(colony.clock, harvest: colony.special?.kind.name == 'harvest' && colony.special!.active(colony.clock)) * 100).round()}%.\n\n'
            'Wet ground and weather use the larger travel penalty, once. Stone Roads stay quick. Winter, Rain and Snow favour covered Halls; Summer favours Parks. Existing trips finish their current segment.\n\n'
            '${colony.habitatSummary}\n${colony.civicSummary}\nConnected habitats and craft facilities attract eight new communities to new homes. Existing residents keep their identities.\n\n'
            'Without habitat or discovery attraction, new homes attract Humans (60%), Imps (20%, Workshop preference) and Djinn (20%, Hall preference), seeded by home identity. Existing residents keep their identities.\n\n'
            'Markets attract merchants. Parks, Community Halls and Fountain Squares attract storytellers. Gate Plazas, Reading Rooms and Music Halls attract their own visiting specialists. Guests need a connected route and space to visit. Completed visits: ${colony.guestCompletions.values.fold<int>(0, (a, b) => a + b)}. Visitor trade: ${Rules.coins(colony.visitorEarned)} coins.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to settlement'),
          ),
        ],
      ),
    );
  }

  void setSpeed(int speed) {
    if (debugSession == null && ![0, 1, 2, 4, 16].contains(speed)) return;
    setState(() => region.setSpeed(speed));
    save();
    focus.requestFocus();
  }

  void toggleInspection() {
    cancelGesture();
    setState(() {
      game.inspectMode = !game.inspectMode;
      if (!game.inspectMode) game.clearInspection();
      conversation = null;
      game.dialogueOpen = false;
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
      conversation = null;
      game.dialogueOpen = false;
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
    save();
    browser.sound('place');
    tell('Building moved · Free · identity and past earnings retained');
  }

  Future<void> buildingMenu(Cell cell, Offset position) async {
    cancelGesture();
    conversation = null;
    game.dialogueOpen = false;
    setState(() => menuOpen = true);
    game.menuVisible = true;
    final label = buildingTool(session.world.at(cell))!.label;
    final action = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(position.dx, position.dy, 1, 1),
        Offset.zero & MediaQuery.sizeOf(context),
      ),
      items: [
        PopupMenuItem(value: 'inspect', child: Text('Inspect $label')),
        PopupMenuItem(value: 'move', child: Text('Move $label · Free')),
      ],
    );
    if (!mounted) return;
    setState(() => menuOpen = false);
    game.menuVisible = false;
    if (action == 'move') {
      beginMove(cell);
    } else if (action == 'inspect') {
      game.inspectBuilding(cell);
      revealHud();
    }
    focus.requestFocus();
  }

  void talk({String? resident, bool civic = false}) {
    final id = resident ?? game.inspectedResident;
    if (id == null ||
        (!colony.people.containsKey(id) && !colony.visits.containsKey(id))) {
      return;
    }
    cancelGesture();
    setState(() {
      conversation = Conversation(
        id,
        node: colony.visits.containsKey(id)
            ? 'visitor'
            : civic
            ? 'civic'
            : 'hello',
        event: civic ? colony.special?.id : null,
      );
      game.dialogueOpen = true;
    });
    revealHud();
  }

  void revealHud() {
    if (hudScroll.hasClients) hudScroll.jumpTo(0);
  }

  void chooseDialogue(String id) {
    if (conversation == null) return;
    final result = Dialogues.choose(colony, conversation!, id);
    setState(() {
      conversation = result.conversation;
      game.dialogueOpen = conversation != null;
      if (conversation == null && id == 'done') {
        game.clearInspection();
        game.inspectMode = false;
      }
    });
    if (result.changed) {
      save();
      browser.sound('place');
    }
    if (result.notice != null) tell(result.notice!);
    focus.requestFocus();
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
    final chat = conversation;
    final person = colony.actor(chat?.resident ?? game.inspectedResident);
    final view = chat == null ? null : Dialogues.view(colony, chat);
    final cell = game.inspectedCell;
    final lot = person == null && cell != null && colony.world.contains(cell)
        ? colony.world.at(cell)
        : null;
    final contents = <(String, String)>[
      ...?BuildArt.contents[lot?.place],
      if (lot?.placeId != null && lot?.placeId == region.active.landmark)
        ('regional-monument', 'Regional monument'),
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
        maxHeight: (game.canvasSize.y - 28).clamp(80, 900),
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
              if (view == null) ...[
                Text(
                  game.inspection ?? '',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xffeadfbd),
                  ),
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
                        InteriorTarget.forBuilding(
                              colony,
                              game.inspectedCell!,
                            ) !=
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
                    if (person == null && game.cottageOccupant != null)
                      TextButton(
                        onPressed: game.inspectCottageOccupant,
                        child: const Text('Inspect resident'),
                      ),
                    if (person != null &&
                        (colony.people.containsKey(person.homeId) ||
                            colony.visits.containsKey(person.homeId)))
                      TextButton(
                        onPressed: () => talk(),
                        child: const Text('Talk'),
                      ),
                    if (person != null &&
                        colony.requests
                            .forResident(person.homeId)
                            .any((r) => r.state == RequestState.accepted))
                      TextButton(
                        onPressed: () => locateConcern(person.homeId),
                        child: const Text('Locate request'),
                      ),
                    if (game.movableSelection)
                      TextButton(
                        onPressed: () => beginMove(game.inspectedCell!),
                        child: const Text('Move building · Free (M)'),
                      ),
                    if (game.inspectedEvent &&
                        colony.civicAvailable(colony.special?.id))
                      TextButton(
                        onPressed: () =>
                            talk(resident: colony.civicHost, civic: true),
                        child: const Text('Discuss Market day'),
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
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        person?.name ?? 'Conversation',
                        style: const TextStyle(color: Color(0xffead39b)),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close conversation',
                      onPressed: () {
                        setState(() {
                          conversation = null;
                          game.dialogueOpen = false;
                        });
                        focus.requestFocus();
                      },
                      icon: const Icon(Icons.close, size: 16),
                    ),
                  ],
                ),
                if (person != null)
                  Text(
                    '${person.trait.label} · ${game.activityLabel(person.activity)}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xffb9c4ad),
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  view.line,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: Color(0xffeadfbd),
                  ),
                ),
                const SizedBox(height: 8),
                for (final (choice, disabled) in view.choices) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: disabled == null
                          ? () => chooseDialogue(choice.id)
                          : null,
                      child: Text(
                        choice.label,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                  if (disabled != null)
                    Text(
                      disabled,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xffc89e82),
                      ),
                    ),
                ],
                Text(
                  colony.speed == 0
                      ? 'Simulation paused by you.'
                      : 'The town keeps living while we talk.',
                  style: const TextStyle(fontSize: 9, color: Color(0xffa4b39d)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget button(
    String label,
    String tip,
    VoidCallback? press, {
    Widget? icon,
  }) => Tooltip(
    message: tip,
    child: TextButton(
      onPressed: press,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[icon, const SizedBox(width: 6)],
          Text(label),
        ],
      ),
    ),
  );

  final Set<String> expandedCatalogueGroups = {}, collapsedCatalogueGroups = {};
  (Tool, bool, int, String, String)? _catalogueInputs;
  Widget? _catalogue;

  bool catalogueGroupOpen(String group) =>
      expandedCatalogueGroups.contains(group) ||
      (!collapsedCatalogueGroups.contains(group) &&
          (region.freeBuild ||
              region.constructionVersion == 0 ||
              group == 'Start here'));

  Widget constructionCatalogue() {
    final inputs = (
      tool,
      session.unlimited,
      game.art.length,
      '${region.freeBuild}:${region.constructionVersion}:${region.progression.name}:${region.discoveries.map((d) => d.id).join(',')}',
      '${expandedCatalogueGroups.join(',')}|${collapsedCatalogueGroups.join(',')}',
    );
    if (inputs != _catalogueInputs) {
      _catalogueInputs = inputs;
      // ordinary clock/treasury updates do not change the construction controls.
      _catalogue = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Construction',
            key: catalogueKey,
            style: const TextStyle(fontSize: 14, color: Color(0xffeadfbd)),
          ),
          const SizedBox(height: 6),
          for (final group in ConstructionCatalogue.available(
            region,
          ).entries) ...[
            TextButton(
              onPressed: () => setState(() {
                if (catalogueGroupOpen(group.key)) {
                  expandedCatalogueGroups.remove(group.key);
                  collapsedCatalogueGroups.add(group.key);
                } else {
                  collapsedCatalogueGroups.remove(group.key);
                  expandedCatalogueGroups.add(group.key);
                }
              }),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${group.key} · ${group.value.length}${catalogueGroupOpen(group.key) ? ' ▾' : ' ▸'}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xffd8c78f),
                  ),
                ),
              ),
            ),
            if (catalogueGroupOpen(group.key))
              for (final t in group.value)
                Semantics(
                  selected: tool == t,
                  child: Material(
                    color: tool == t
                        ? const Color(0xff303e32)
                        : Colors.transparent,
                    child: ListTile(
                      selected: tool == t,
                      selectedTileColor: const Color(0xff303e32),
                      selectedColor: const Color(0xffead39b),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 7,
                      ),
                      leading: BuildThumbnail(t, game.art),
                      title: Text(
                        '${t.index > 9 ? '' : '${t.index == 9 ? 0 : t.index + 1} '}${t.label} · ${session.unlimited
                            ? 'Free'
                            : t == Tool.repair
                            ? '1–5 coins/building'
                            : Rules.cost(t.name) == 0
                            ? 'Free'
                            : '${Rules.coins(Rules.cost(t.name))} coins${t == Tool.bridge ? '/water cell' : ''}'}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          t.purpose,
                          style: const TextStyle(
                            fontSize: 10,
                            height: 1.4,
                            color: Color(0xffb9c4ad),
                          ),
                        ),
                      ),
                      trailing: tool == t
                          ? const Icon(Icons.check, size: 14)
                          : null,
                      onTap: () => select(t),
                    ),
                  ),
                ),
          ],
        ],
      );
    }
    return _catalogue!;
  }

  Widget settlementHud(String hint, int lost) {
    if (!game.profile) return buildHud(hint, lost);
    return game.measure('hudWidgets', () => buildHud(hint, lost));
  }

  Widget buildHud(String hint, int lost) {
    final happiness = colony.happinessMean;
    final mood = happiness >= 70
        ? 'Content'
        : happiness >= 45
        ? 'Settled'
        : 'Uneasy';
    return _settlementHud(hint, lost, happiness, mood);
  }

  Widget _settlementHud(
    String hint,
    int lost,
    int happiness,
    String mood,
  ) => Container(
    decoration: const BoxDecoration(
      color: Color(0xff202a25),
      border: Border(left: BorderSide(color: Color(0xff475441))),
    ),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
          child: Column(
            children: [
              if (debugSession != null)
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'SUDO · DISPOSABLE COPY',
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xffead39b),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: menuOpen ? null : leaveDebug,
                      child: const Text(
                        'Exit Sudo',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                  ],
                ),
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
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
                    ),
                  ),
                  Tooltip(
                    message: 'Regional map (W)',
                    child: Text(
                      region.active.stage.label,
                      style: const TextStyle(
                        fontSize: 9,
                        color: Color(0xffa4b39d),
                      ),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 4,
                children: [
                  TextButton.icon(
                    onPressed: () => menu('discoveries'),
                    icon: const Icon(Icons.auto_awesome, size: 14),
                    label: Text(
                      region.pendingDiscovery == null
                          ? 'Discoveries'
                          : 'New discovery · choose now',
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: celebratingLand ? null : () => menu('land'),
                    icon: const Icon(Icons.open_in_full, size: 14),
                    label: Text(
                      'Expand land',
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                  if (region.localFinds.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => menu('frontier'),
                      icon: const Icon(Icons.explore, size: 14),
                      label: Text(
                        'Frontier finds · ${region.localFinds.where((f) => !f.claimed).length}',
                        style: const TextStyle(fontSize: 10),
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
                    onPressed: () => menu('society'),
                    icon: const Icon(Icons.groups, size: 14),
                    label: const Text(
                      'Community',
                      style: TextStyle(fontSize: 10),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Tooltip(
                    message:
                        'Productive work: ${Rules.coins(colony.workEarned)} coins. Completed Market trade: ${Rules.coins(colony.tradeEarned)} coins. Grant: ${Rules.coins(colony.grantEarned)} coins.${colony.civicSpent == 0 ? '' : ' Civic support: ${Rules.coins(colony.civicSpent)} coins spent.'} Frontier finds: ${Rules.coins(region.frontierCoins(region.activeId))} coins. No maintenance.',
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
                              Text(
                                Rules.coins(session.money),
                                style: const TextStyle(
                                  color: Color(0xffead39b),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Text(
                          'Grant +20/day',
                          style: TextStyle(
                            fontSize: 9,
                            color: Color(0xffa4b39d),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${colony.people.length} people${lost > 0 ? ' · $lost cut off' : ''}',
                        style: const TextStyle(fontSize: 11),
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
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => menu('climate'),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      child: Text(
                        'Day ${colony.day} · ${colony.phase}\n${colony.season.label} · ${colony.weather.label}${colony.speed > 4 ? ' · ${colony.speed}×' : ''}',
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Inspect (I)',
                    onPressed: toggleInspection,
                    icon: const Icon(Icons.info_outline, size: 18),
                  ),
                  IconButton(
                    tooltip: muted ? 'Unmute' : 'Mute',
                    onPressed: () {
                      setState(() => muted = !muted);
                      browser.mute(muted);
                      focus.requestFocus();
                    },
                    icon: Icon(
                      muted
                          ? Icons.volume_off_outlined
                          : Icons.volume_up_outlined,
                      size: 20,
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Landscape menu',
                    onOpened: () {
                      menuOpen = true;
                      game.menuVisible = true;
                      space = false;
                      cancelGesture();
                    },
                    onCanceled: () => setState(() {
                      menuOpen = false;
                      game.menuVisible = false;
                    }),
                    onSelected: menu,
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        enabled: false,
                        child: Text(
                          saveStatus,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'export',
                        child: Text('Export landscape…'),
                      ),
                      const PopupMenuItem(
                        value: 'import',
                        child: Text('Import landscape…'),
                      ),
                      const PopupMenuItem(
                        value: 'new',
                        child: Text('New landscape…'),
                      ),
                      const PopupMenuItem(
                        value: 'incidents',
                        child: Text('Preparedness & incidents'),
                      ),
                      const PopupMenuItem(
                        value: 'stories',
                        child: Text('Scenario & settlement history'),
                      ),
                      const PopupMenuItem(
                        value: 'guide',
                        child: Text('Settlement guide'),
                      ),
                      PopupMenuItem(
                        value: 'communities',
                        enabled: region.journeyVersion == 0,
                        child: Text(
                          region.journeyVersion == 0
                              ? 'Welcome regional communities'
                              : 'Regional communities welcomed',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'world',
                        child: Text('World information & seed'),
                      ),
                      if (sudoEnabled)
                        PopupMenuItem(
                          value: 'sudo',
                          enabled: debugSession == null,
                          child: const Text('Sudo / Debug view'),
                        ),
                      const PopupMenuItem(
                        value: 'climate',
                        child: Text('Calendar & forecast'),
                      ),
                      PopupMenuItem(
                        value: 'yearwatch',
                        child: Text(
                          'Watch a year · ${colony.speed == 16 ? 'Return to 1×' : '16×'}',
                        ),
                      ),
                      const PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'simulation',
                        child: Text(
                          'Simulation detail · ${colony.adaptivePlanning ? 'Adaptive' : 'Full'}',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'help',
                        child: Text('Controls & about'),
                      ),
                    ],
                    icon: const Icon(Icons.more_horiz),
                  ),
                ],
              ),
              Row(
                children: [
                  for (final speed in [0, 1, 2, 4])
                    Tooltip(
                      message: speed == 0
                          ? 'Pause simulation'
                          : '$speed× simulation',
                      child: TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(30, 32),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          foregroundColor: colony.speed == speed
                              ? const Color(0xfff0dba0)
                              : const Color(0xff809078),
                        ),
                        onPressed: () => setSpeed(speed),
                        child: Text(
                          speed == 0 ? 'Ⅱ' : '$speed×',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Zoom out (−)',
                    constraints: const BoxConstraints.tightFor(
                      width: 32,
                      height: 40,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: () => cameraAction(() => game.zoom(-1)),
                    icon: const Icon(Icons.remove, size: 17),
                  ),
                  IconButton(
                    tooltip: 'Return to lane (H)',
                    constraints: const BoxConstraints.tightFor(
                      width: 32,
                      height: 40,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: () => cameraAction(game.home),
                    icon: const Icon(Icons.center_focus_weak, size: 17),
                  ),
                  IconButton(
                    tooltip: 'Zoom in (+)',
                    constraints: const BoxConstraints.tightFor(
                      width: 32,
                      height: 40,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: () => cameraAction(() => game.zoom(1)),
                    icon: const Icon(Icons.add, size: 17),
                  ),
                ],
              ),
              Row(
                children: [
                  button(
                    'Undo',
                    'Undo (Ctrl/⌘ Z)',
                    session.canUndo ? () => history(false) : null,
                    icon: const Icon(Icons.undo, size: 17),
                  ),
                  button(
                    'Redo',
                    'Redo (Ctrl/⌘ Shift Z)',
                    session.canRedo ? () => history(true) : null,
                    icon: const Icon(Icons.redo, size: 17),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xff475441)),
        Expanded(
          child: Scrollbar(
            controller: hudScroll,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: hudScroll,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (debugSession != null) ...[
                    SettlementDebugPanel(
                      session: debugSession!,
                      command: debugAction,
                      overlay: game.debugOverlay,
                      toggleOverlay: () => setState(
                        () => game.debugOverlay = !game.debugOverlay,
                      ),
                    ),
                    const Divider(color: Color(0xff475441)),
                  ],
                  if (game.inspection != null || conversation != null) ...[
                    inspectionPanel(),
                    const Divider(color: Color(0xff475441)),
                  ],
                  Text(
                    game.movingFrom != null
                        ? 'Move building'
                        : game.inspectMode
                        ? 'Inspect'
                        : tool.label,
                    style: const TextStyle(
                      color: Color(0xffead39b),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    hint,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      color: preview?.valid == false
                          ? const Color(0xffdca487)
                          : const Color(0xffb4c3a5),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Drag to build · B finds tools\nSpace + drag to pan · Scroll world to zoom\nClick homes, craft buildings, Inns, Farms or ships to enter',
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.5,
                      color: Color(0xff94a28b),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (region.constructionVersion > 0 &&
                      !region.freeBuild &&
                      colony.world.parcels.isEmpty)
                    OpeningGuidePanel(
                      OpeningGuide.of(region),
                      open: () => menu('guide'),
                    ),
                  constructionCatalogue(),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  final _hudScene = HudSceneCache();
  @override
  Widget build(BuildContext context) {
    game.reducedMotion = MediaQuery.disableAnimationsOf(context);
    final scene = session.view;
    final lost = _hudScene.disconnectedHomes(scene);
    String hint = preview?.message ?? tool.purpose;
    if (session.stroke != null) {
      hint =
          'Release: ${session.stroke!.changed.length} pieces · ${session.stroke!.free ? 'Free' : '${Rules.coins(session.stroke!.price)} / ${Rules.coins(session.stroke!.budget)} coins'} · Escape cancels';
    }
    if (game.movingFrom != null) {
      hint =
          preview?.message ??
          'Move building · Free · choose a connected plot · Escape cancels';
    } else if (game.inspectMode) {
      hint = 'Click a house or sailing ship to enter · click people to inspect · Escape closes.';
    }
    if (preview != null &&
        scene.contains(preview!.cell) &&
        scene.at(preview!.cell).cottage != null) {
      hint = scene.access(preview!.cell) == null
          ? '${buildingTool(scene.at(preview!.cell))!.label} · No access · reconnect a path'
          : hint;
    }
    return Scaffold(
      body: Focus(
        autofocus: true,
        focusNode: focus,
        onFocusChange: (focused) {
          if (!focused) {
            space = false;
            cancelGesture();
          }
        },
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              Expanded(
                child: Semantics(
                  container: true,
                  explicitChildNodes: true,
                  label: 'Settlement world',
                  child: ClipRect(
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
                                      onExit: (event) {
                                        // only physical boundary crossings finish a stroke;
                                        // the activity handler cancels on focus loss.
                                        if (pointer != null &&
                                            !inside(event.localPosition)) {
                                          finishGesture();
                                        } else if (pointer == null) {
                                          game.clearPreview();
                                        }
                                      },
                                      onHover: (e) {
                                        if (!menuOpen) {
                                          game.hover(e.localPosition);
                                        }
                                      },
                                      child: Listener(
                                        onPointerDown: pointerDown,
                                        onPointerMove: pointerMove,
                                        onPointerUp: pointerUp,
                                        onPointerCancel: (_) => cancelGesture(),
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
                                          loadingBuilder: (_) => const Center(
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
                                  if (celebratingLand) ...[
                                    const Positioned.fill(
                                      child: IgnorePointer(
                                        child: CoinCelebration(lane: 100),
                                      ),
                                    ),
                                    Positioned(
                                      left: 20,
                                      bottom: 24,
                                      child: Card(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 8,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                region.freeBuild
                                                    ? 'New land · Free'
                                                    : 'New land · −${Rules.coins(landSpent)} coins',
                                              ),
                                              const SizedBox(width: 12),
                                              TextButton(
                                                onPressed: () {
                                                  game.finishParcelReveal();
                                                  landCelebrationId++;
                                                  setState(
                                                    () =>
                                                        celebratingLand = false,
                                                  );
                                                },
                                                child: const Text(
                                                  'Continue building',
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (colony.visits.isNotEmpty && !introduction)
                                    Positioned(
                                      left: 24,
                                      top:
                                          colony.special?.active(
                                                colony.clock,
                                              ) ==
                                              true
                                          ? 76
                                          : 38,
                                      right: 24,
                                      child: Wrap(
                                        spacing: 6,
                                        children: [
                                          for (final v in colony.visits.values)
                                            TextButton(
                                              onPressed: () {
                                                game.inspectedResident = v.id;
                                                game.inspectedCell = null;
                                                cameraAction(
                                                  () =>
                                                      game.locate(v.actor.cell),
                                                );
                                                setState(() {});
                                                revealHud();
                                              },
                                              child: Text(
                                                '${v.role.label} · ${v.state}',
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                ),
                                              ),
                                            ),
                                        ],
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
                                              colony.incidentHistory.last.ends <
                                          12)
                                    Positioned(
                                      left: 20,
                                      top: 112,
                                      child: SizedBox(
                                        width: 320,
                                        child: Card(
                                          color: const Color(0xee202a25),
                                          child: TextButton(
                                            onPressed: () => menu('incidents'),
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
                                  if (introduction)
                                    Positioned(
                                      top: 36,
                                      left: 16,
                                      child: SizedBox(
                                        width: 302,
                                        child: Card(
                                          color: const Color(0xf0202a25),
                                          child: Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                const Text(
                                                  'A place to begin',
                                                  style: TextStyle(
                                                    color: Color(0xffead39b),
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  region.freeBuild
                                                      ? 'Creative starts when you choose Start building. Every tool is available and construction is free. Open any catalogue category, then click or drag beside paths. Escape cancels an unfinished stroke; Undo reverses construction.'
                                                      : 'The town is paused until you start. Build four Cottages beside the existing path, then add a Farm, Market and Park. The settlement checklist explains work, Village and your first parcel. Construction is charged when you release; Escape cancels and Undo reverses mistakes.',
                                                ),
                                                TextButton(
                                                  onPressed: () => setState(() {
                                                    introduction = false;
                                                    game.introductionVisible =
                                                        false;
                                                  }),
                                                  child: const Text(
                                                    'Start building',
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (colony.special?.active(colony.clock) ==
                                      true)
                                    Positioned(
                                      left: 24,
                                      top: 40,
                                      right: 24,
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Tooltip(
                                          message: colony.special!.effect,
                                          child: TextButton(
                                            onPressed: () {
                                              cancelGesture();
                                              game.clearInspection();
                                              game.inspectedEvent = true;
                                              setState(() {});
                                              revealHud();
                                            },
                                            child: Text(
                                              '${colony.special!.title} · ${(colony.special!.ends - colony.clock).ceil()}s left · ${colony.clock - colony.special!.starts < 5 ? colony.special!.shortEffect : 'inspect'}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Color(0xffe4d29b),
                                                backgroundColor: Color(
                                                  0xdd202a25,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (notice.isNotEmpty)
                                    Positioned(
                                      bottom: 16,
                                      left: 24,
                                      right: 180,
                                      child: IgnorePointer(
                                        child: Text(
                                          notice,
                                          style: const TextStyle(
                                            color: Color(0xfff3d9a0),
                                            fontSize: 12,
                                            backgroundColor: Color(0xee202a25),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (interior != null)
                          Positioned.fill(
                            child: InteriorView(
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
                                if (resident == null || home == null) return;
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
                      ],
                    ),
                  ),
                ),
              ),
              Semantics(
                container: true,
                explicitChildNodes: true,
                label: 'Settlement controls',
                child: SizedBox(
                  width: (constraints.maxWidth * .28)
                      .clamp(300.0, 380.0)
                      .clamp(0.0, constraints.maxWidth * .45),
                  child: ExcludeFocus(
                    excluding: interior != null,
                    child: ExcludeSemantics(
                      excluding: interior != null,
                      child: IgnorePointer(
                        ignoring: interior != null,
                        child: Opacity(
                          opacity: interior == null ? 1 : .4,
                          child: settlementHud(hint, lost),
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
    );
  }

  @override
  void dispose() {
    if (game.profile) {
      SchedulerBinding.instance.removeTimingsCallback(recordFrameTimings);
    }
    debugSession?.close();
    browser.unregisterDebug();
    browser.unwatchActivity();
    HardwareKeyboard.instance.removeHandler(hardwareKey);
    hudScroll.dispose();
    focus.dispose();
    super.dispose();
  }
}
