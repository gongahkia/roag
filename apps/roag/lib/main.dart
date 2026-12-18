import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'game.dart';
import 'weather.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) BrowserContextMenu.disableContextMenu(); // right click removes
  final param = int.tryParse(Uri.base.queryParameters['seed'] ?? '');
  final seed = param ?? math.Random().nextInt(1 << 30);
  // dev aid: ?daylen=SECONDS shortens the day to watch growth quickly.
  final dayLength = double.tryParse(Uri.base.queryParameters['daylen'] ?? '');
  // dev aids: ?time=DAY starts on that day (its fraction is the time of day:
  // 0 dawn, .8 night; days 0-5 spring, 5-10 summer, 10-15 autumn, 15-20
  // winter); ?weather=clear|cloudy|rain|snow|fog fixes the sky.
  final start = double.tryParse(Uri.base.queryParameters['time'] ?? '');
  // dev aid: ?audio=ambient|music|off picks what plays.
  final audio = Uri.base.queryParameters['audio'];
  final game = RoagGame(
    seed: seed,
    secondsPerDay: dayLength ?? 150,
    startDay: start ?? .15,
    fixedWeather: Weather.named(Uri.base.queryParameters['weather']),
    ambient: audio != 'music' && audio != 'off',
    music: audio != 'ambient' && audio != 'off',
  );
  if (audio == 'off') game.sound.muted = true;
  runApp(RoagApp(game: game));
}

class RoagApp extends StatefulWidget {
  const RoagApp({super.key, required this.game});
  final RoagGame game;

  @override
  State<RoagApp> createState() => _RoagAppState();
}

class _RoagAppState extends State<RoagApp> {
  final _focus = FocusNode();
  final _held = <LogicalKeyboardKey>{};
  Offset? _panFrom;
  double _pinch = 1; // trackpad scale reported so far in this gesture

  RoagGame get game => widget.game;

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
      child: Listener(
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
        child: Stack(
          fit: StackFit.expand,
          children: [
            GameWidget(
              game: game,
              loadingBuilder: (_) => const Center(
                child: Text(
                  'Growing a landscape…',
                  style: TextStyle(
                    fontFamily: 'BigBlue',
                    fontSize: 16,
                    color: Color(0xffd8e6c8),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              bottom: 14,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _toastOn ? 1 : 0,
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    _toast,
                    style: const TextStyle(
                      fontFamily: 'BigBlue',
                      fontSize: 16,
                      color: Color(0xfff4eedc),
                      shadows: [
                        Shadow(color: Color(0xaa000000), offset: Offset(1, 1)),
                      ],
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
