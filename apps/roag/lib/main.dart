import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'browser.dart';
import 'game.dart';
import 'menu.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) BrowserContextMenu.disableContextMenu(); // right click removes
  runApp(
    MaterialApp(
      title: 'ROAG',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'BigBlue',
        colorSchemeSeed: leaf,
      ),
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
  Offset? _panFrom;
  double _pinch = 1; // trackpad scale reported so far in this gesture

  final saves = BrowserSaves();
  late final RoagGame game;
  Timer? _debounce, _periodic;
  late final AppLifecycleListener _life;
  bool _ready = false, _menu = false;

  @override
  void initState() {
    super.initState();
    game = saves.load(
      () {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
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
    );
    _life = AppLifecycleListener(onHide: _save, onInactive: _stop);
  }

  void _stop() {
    _held.clear();
    game.keyPan.setZero();
    _endPointer();
    game.hover = null;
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

  // Space pauses time; - and + step through the speeds.
  static final _timeKeys = {
    LogicalKeyboardKey.space: 0,
    LogicalKeyboardKey.minus: -1,
    LogicalKeyboardKey.numpadSubtract: -1,
    LogicalKeyboardKey.equal: 1,
    LogicalKeyboardKey.add: 1,
    LogicalKeyboardKey.numpadAdd: 1,
  };
  String _toast = '';
  bool _toastOn = false;
  Timer? _toastTimer;

  void _showStatus() {
    _changed();
    _toastTimer?.cancel();
    setState(() {
      _toast = game.status.value;
      _toastOn = true;
    });
    _toastTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _toastOn = false);
    });
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (_menu) {
      if (event.logicalKey != LogicalKeyboardKey.escape) {
        return KeyEventResult.ignored;
      }
      if (event is KeyDownEvent) _toggle();
      return KeyEventResult.handled;
    }
    game.sound.start(); // browsers allow audio only after a gesture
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
        time == 0 ? game.togglePause() : game.changeSpeed(time);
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

  void _endPointer() {
    _panFrom = null;
    game.strokeEnd();
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _life.dispose();
    _periodic?.cancel();
    _debounce?.cancel();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _key,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            // left builds, right removes (hold to paint); middle-drag pans.
            onPointerDown: (e) {
              game.sound.start();
              game.hover = _v(e.localPosition);
              if (e.buttons & kMiddleMouseButton != 0) {
                _panFrom = e.localPosition;
              } else if (e.buttons & kSecondaryMouseButton != 0) {
                game.strokeStart(_v(e.localPosition), raise: false);
              } else if (e.buttons & kPrimaryButton != 0) {
                game.strokeStart(_v(e.localPosition), raise: true);
              }
            },
            onPointerMove: (e) {
              game.hover = _v(e.localPosition);
              final from = _panFrom;
              if (from == null) return game.strokeTo(_v(e.localPosition));
              game.panBy(_v(e.localPosition - from));
              _panFrom = e.localPosition;
            },
            onPointerHover: (e) => game.hover = _v(e.localPosition),
            onPointerUp: (_) => _endPointer(),
            onPointerCancel: (_) => _endPointer(),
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
            child: GameWidget(game: game, autofocus: false),
          ),
          if (_ready) ...[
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
            if (_menu) ...[
              GestureDetector(behavior: HitTestBehavior.opaque, onTap: _toggle),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Align(
                    alignment: Alignment.topRight,
                    child: TownMenu(
                      game: game,
                      recent: saves.recent,
                      changed: _changed,
                      close: _toggle,
                      open: (seed) {
                        if (_save()) saves.open(seed);
                      },
                    ),
                  ),
                ),
              ),
            ],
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
