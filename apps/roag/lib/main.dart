import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'browser.dart';
import 'controls.dart';
import 'game.dart';
import 'menu.dart';
import 'new_town.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) BrowserContextMenu.disableContextMenu(); // right click removes
  runApp(
    MaterialApp(
      title: 'ROAG',
      debugShowCheckedModeBanner: false,
      theme: gameTheme,
      home: const Material(color: pine, child: RoagApp()),
    ),
  );
}

class RoagApp extends StatefulWidget {
  const RoagApp({super.key});
  @override
  State<RoagApp> createState() => _RoagAppState();
}

class _RoagAppState extends State<RoagApp> {
  final _focus = FocusNode();
  final _held = <LogicalKeyboardKey>{};
  late final TownControls controls = TownControls(game);
  bool _touch = hasTouch, _capturing = false;
  double _pinch = 1; // trackpad scale reported so far in this gesture

  final saves = BrowserSaves();
  late final RoagGame game;
  Timer? _debounce, _periodic;
  late final AppLifecycleListener _life;
  bool _ready = false, _menu = false, _naming = false;

  @override
  void initState() {
    super.initState();
    _start();
    _life = AppLifecycleListener(onHide: _save, onInactive: _stop);
  }

  void _start([String? name]) {
    final next = saves.load(
      () {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          game.sound.prepare(); // while the loading screen still shows
          setState(() => _ready = true);
          _save();
          revealWorld();
          _periodic = Timer.periodic(
            const Duration(seconds: 30),
            (_) => _save(),
          );
        });
      },
      () {
        if (saves.hint) setState(() => saves.hint = false);
        _changed();
      },
      newName: name,
    );
    _naming = next == null;
    if (next == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => revealWorld());
      return;
    }
    game = next;
    if (name != null) game.sound.start();
  }

  void _stop() {
    if (_naming) return;
    _held.clear();
    game.keyPan.setZero();
    controls.reset();
  }

  void _changed() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), _save);
  }

  bool _save() {
    if (!_ready) return false;
    final before = saves.warning;
    final ok = saves.write(game);
    if (before != saves.warning) setState(() {});
    return ok;
  }

  void _toggle() {
    game.sound.start();
    _stop();
    setState(() => _menu = !_menu);
    if (!_menu) _focus.requestFocus();
  }

  static final _directions = {
    LogicalKeyboardKey.arrowLeft: (-1.0, 0.0),
    LogicalKeyboardKey.keyA: (-1.0, 0.0),
    LogicalKeyboardKey.arrowRight: (1.0, 0.0),
    LogicalKeyboardKey.keyD: (1.0, 0.0),
    LogicalKeyboardKey.arrowUp: (0.0, -1.0),
    LogicalKeyboardKey.keyW: (0.0, -1.0),
    LogicalKeyboardKey.arrowDown: (0.0, 1.0),
    LogicalKeyboardKey.keyS: (0.0, 1.0),
  };

  static final _timeKeys = {
    LogicalKeyboardKey.minus: -1,
    LogicalKeyboardKey.numpadSubtract: -1,
    LogicalKeyboardKey.equal: 1,
    LogicalKeyboardKey.add: 1,
    LogicalKeyboardKey.numpadAdd: 1,
  };
  String _toast = '';
  bool _toastOn = false;
  Timer? _toastTimer;

  Future<void> _capture() async {
    if (!_ready || _capturing) return;
    _capturing = true;
    try {
      downloadPng(game.screenshotName, await game.screenshot());
    } catch (error) {
      debugPrint('Screenshot failed: $error');
      if (mounted) _showStatus('Could not create screenshot');
    } finally {
      _capturing = false;
    }
  }

  void _showStatus([String? message]) {
    if (message == null) _changed();
    _toastTimer?.cancel();
    setState(() {
      _toast = message ?? game.status.value;
      _toastOn = true;
    });
    _toastTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _toastOn = false);
    });
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (!_ready) return KeyEventResult.ignored;
    if (_menu) {
      if (event.logicalKey != LogicalKeyboardKey.escape) {
        return KeyEventResult.ignored;
      }
      if (event is KeyDownEvent) _toggle();
      return KeyEventResult.handled;
    }
    game.sound.start(); // browsers allow audio only after a gesture
    final keys = HardwareKeyboard.instance;
    final command = keys.isControlPressed || keys.isMetaPressed;
    final z = event.logicalKey == LogicalKeyboardKey.keyZ;
    if (command && (z || event.logicalKey == LogicalKeyboardKey.keyY)) {
      if (event is! KeyUpEvent) {
        z && !keys.isShiftPressed ? game.undo() : game.redo();
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyP) {
      if (command || keys.isAltPressed) {
        return KeyEventResult.ignored;
      }
      if (event is KeyDownEvent) _capture();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) controls.spaceDown();
      if (event is KeyUpEvent && controls.spaceUp()) {
        game.togglePause();
        _showStatus();
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyM) {
      if (event is KeyDownEvent) {
        game.toggleMute();
        _showStatus();
      }
      return KeyEventResult.handled;
    }
    final time = _timeKeys[event.logicalKey];
    if (time != null) {
      if (event is KeyDownEvent) {
        game.changeSpeed(time);
        _showStatus();
      }
      return KeyEventResult.handled;
    }
    if (!_directions.containsKey(event.logicalKey)) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) _held.add(event.logicalKey);
    if (event is KeyUpEvent) _held.remove(event.logicalKey);
    var x = 0.0, y = 0.0;
    for (final k in _held) {
      x += _directions[k]!.$1;
      y += _directions[k]!.$2;
    }
    game.keyPan.setValues(x.clamp(-1, 1), y.clamp(-1, 1));
    return KeyEventResult.handled;
  }

  Vector2 _v(Offset o) => Vector2(o.dx, o.dy);

  Widget _mode(String label, bool remove) {
    final active = controls.remove == remove;
    return Semantics(
      selected: active,
      child: TextButton(
        style: TextButton.styleFrom(
          backgroundColor: active ? leaf : pine,
          foregroundColor: active ? pine : cream,
          shape: const RoundedRectangleBorder(),
        ),
        onPressed: () {
          game.sound.start();
          setState(() => controls.remove = remove);
          _focus.requestFocus();
        },
        child: Text(label),
      ),
    );
  }

  // touch undo and redo, dimmed when there is nothing to step to.
  Widget _history(String label, bool enabled, bool Function() step) =>
      TextButton(
        style: TextButton.styleFrom(
          backgroundColor: pine,
          foregroundColor: cream,
          disabledForegroundColor: cream.withValues(alpha: .35),
          shape: const RoundedRectangleBorder(),
        ),
        onPressed: enabled
            ? () {
                game.sound.start();
                step();
                _focus.requestFocus();
              }
            : null,
        child: Text(label),
      );

  @override
  void dispose() {
    _toastTimer?.cancel();
    _life.dispose();
    _periodic?.cancel();
    _debounce?.cancel();
    _focus.dispose();
    super.dispose();
  }

  Duration _motion(int ms) =>
      Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : ms);

  // naming a town fades into it rather than cutting.
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: _motion(400),
    child: _naming
        ? NewTown(
            key: const ValueKey('naming'),
            savedName: saves.savedName,
            create: (name) => setState(() => _start(name)),
            reopen: saves.open,
          )
        : KeyedSubtree(key: const ValueKey('town'), child: _play()),
  );

  Widget _play() => Directionality(
    textDirection: TextDirection.ltr,
    child: Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _key,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            onPointerDown: (e) {
              game.sound.start();
              if (!_touch && e.kind == PointerDeviceKind.touch) {
                setState(() => _touch = true);
              }
              controls.down(e);
            },
            onPointerMove: controls.move,
            onPointerHover: controls.hover,
            onPointerUp: controls.end,
            onPointerCancel: controls.end,
            onPointerSignal: (e) {
              if (e is PointerScrollEvent) {
                final k = math.pow(1.0015, -e.scrollDelta.dy).toDouble();
                game.zoomAt(_v(e.localPosition), k);
              }
            },
            // trackpads: two-finger drag pans, pinch zooms.
            onPointerPanZoomStart: (_) => _pinch = 1,
            onPointerPanZoomUpdate: (e) {
              game.panBy(_v(e.panDelta));
              if (e.scale != _pinch) {
                game.zoomAt(_v(e.localPosition), e.scale / _pinch);
                _pinch = e.scale;
              }
            },
            child: ValueListenableBuilder(
              valueListenable: controls.cursor,
              builder: (context, cursor, child) =>
                  MouseRegion(cursor: cursor, child: child),
              child: GameWidget(game: game, autofocus: false),
            ),
          ),
          if (!_ready)
            ColoredBox(
              color: pine,
              child: Center(
                child: Text(
                  'Growing ${game.townName ?? 'a landscape'}...',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: cream),
                ),
              ),
            ),
          if (_ready) ...[
            if (!_menu && _touch)
              Positioned(
                left: 12,
                top: 12,
                right: 100, // clear of the Menu button
                child: Align(
                  alignment: Alignment.topLeft,
                  child: DecoratedBox(
                    decoration: frame,
                    child: ValueListenableBuilder(
                      valueListenable: game.history,
                      // narrow phones get undo and redo on a second line.
                      builder: (_, can, _) => Wrap(
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _mode('Build', false),
                              _mode('Remove', true),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _history('Undo', can.$1, game.undo),
                              _history('Redo', can.$2, game.redo),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (!_menu)
              Positioned(
                right: 12,
                top: 12,
                child: DecoratedBox(
                  decoration: frame,
                  child: TextButton(
                    onPressed: _toggle,
                    child: const Text('Menu', style: TextStyle(color: cream)),
                  ),
                ),
              ),
            if (_menu)
              GestureDetector(behavior: HitTestBehavior.opaque, onTap: _toggle),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Align(
                  alignment: Alignment.topRight,
                  // the panel slides down from the Menu button as it fades in.
                  child: AnimatedSwitcher(
                    duration: _motion(180),
                    reverseDuration: _motion(140),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, t) => FadeTransition(
                      opacity: t,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, -.02),
                          end: Offset.zero,
                        ).animate(t),
                        child: child,
                      ),
                    ),
                    child: !_menu
                        ? const SizedBox.shrink()
                        : TownMenu(
                            game: game,
                            recent: saves.recent,
                            names: saves.names,
                            changed: _changed,
                            close: _toggle,
                            screenshot: () {
                              _toggle();
                              _capture();
                            },
                            open: (seed) {
                              if (_save()) saves.open(seed);
                            },
                          ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 14,
              child: IgnorePointer(
                child: Center(
                  child: AnimatedOpacity(
                    opacity:
                        saves.warning != null ||
                            !_menu && (_toastOn || saves.hint)
                        ? 1
                        : 0,
                    duration: const Duration(milliseconds: 350),
                    child: ColoredBox(
                      color: const Color(0xdd223e37),
                      child: Padding(
                        padding: const EdgeInsets.all(9),
                        child: Text(
                          saves.warning ??
                              (_toastOn
                                  ? _toast
                                  : _touch
                                  ? 'Tap to build · two fingers to pan or pinch'
                                  : 'Click to build · right click to remove'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: cream),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
