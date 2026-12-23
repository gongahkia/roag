import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show MouseCursor, SystemMouseCursors;
import 'package:flutter/services.dart'
    show HardwareKeyboard, LogicalKeyboardKey;

import 'game.dart';

class TownControls {
  TownControls(this.game);
  final RoagGame game;
  bool remove = false;
  bool _space = false, _panned = false;
  Offset? _panFrom, _tap, _mouse;
  Offset? _slip; // where a click began, until it moves enough to be a drag
  bool _dragging = false;
  bool _pressed = false; // the primary mouse button is down
  /// a hand while Space is held, a closed hand while dragging the view.
  final cursor = ValueNotifier<MouseCursor>(MouseCursor.defer);

  // Space counts as held if this widget saw it go down, or if the keyboard
  // says so (the key press may have gone to another element).
  bool get _spaceHeld =>
      _space ||
      HardwareKeyboard.instance.isLogicalKeyPressed(LogicalKeyboardKey.space);

  void _cursor() => cursor.value = _panFrom != null
      ? SystemMouseCursors.grabbing
      : _space
      ? SystemMouseCursors.grab
      : MouseCursor.defer;
  final _fingers = <int, Offset>{};
  bool _navigating = false;

  Vector2 _v(Offset o) => Vector2(o.dx, o.dy);

  void spaceDown() {
    if (_space) return; // a held key repeats
    _space = true;
    _panned = false;
    // Space pressed mid-drag: the drag becomes a pan from here on.
    final at = _mouse;
    if (_pressed && _panFrom == null && at != null) {
      game.strokeEnd();
      _panFrom = at;
      _panned = true;
      game.hover = null;
    }
    _cursor();
  }

  bool spaceUp() {
    final pause = _space && !_panned;
    _space = false;
    _cursor();
    return pause;
  }

  void reset() {
    _space = false;
    _panFrom = _tap = _slip = null;
    _pressed = _dragging = false;
    _fingers.clear();
    _cursor();
    _navigating = false;
    game.strokeEnd();
    game.hover = null;
  }

  void hover(PointerHoverEvent e) {
    if (e.kind != PointerDeviceKind.touch && _fingers.isEmpty) {
      _mouse = e.localPosition;
      game.hover = _v(e.localPosition);
    }
  }

  void down(PointerDownEvent e) {
    final p = e.localPosition;
    if (e.kind == PointerDeviceKind.touch) {
      game.hover = null;
      _fingers[e.pointer] = p;
      if (_fingers.length == 1) {
        // defer the first edit until we know this isn't a pinch.
        _tap = p;
      } else {
        _tap = null;
        _navigating = true;
        game.strokeEnd();
      }
      return;
    }
    game.hover = _v(p);
    _mouse = p;
    _pressed = e.buttons & kPrimaryButton != 0;
    final space = _spaceHeld;
    if (e.buttons & kMiddleMouseButton != 0 || space && _pressed) {
      _panned = space;
      _panFrom = p;
      game.hover = null;
      _cursor();
    } else if (e.buttons & (kPrimaryButton | kSecondaryMouseButton) != 0) {
      // Control-click is a right click on a Mac, but browsers report it as a
      // left one. Remove mode shows on touchscreen laptops too.
      final erase =
          remove ||
          e.buttons & kSecondaryMouseButton != 0 ||
          HardwareKeyboard.instance.isControlPressed;
      _slip = p;
      game.strokeStart(_v(p), raise: !erase);
    }
  }

  /// the wheel zooms. On a trackpad two fingers pan and a pinch zooms: browsers
  /// send both as wheel events.
  void signal(PointerSignalEvent e) {
    if (e is PointerScaleEvent) {
      game.zoomAt(_v(e.localPosition), e.scale);
    } else if (e is PointerScrollEvent) {
      if (e.kind == PointerDeviceKind.trackpad &&
          !HardwareKeyboard.instance.isControlPressed) {
        // fingers that slip during a click don't move the view.
        if (_slip == null) game.panBy(_v(-e.scrollDelta));
      } else {
        final k = math.pow(1.0015, -e.scrollDelta.dy).toDouble();
        game.zoomAt(_v(e.localPosition), k);
      }
    }
  }

  void move(PointerMoveEvent e) {
    final p = e.localPosition;
    if (e.kind == PointerDeviceKind.touch) {
      final old = _fingers[e.pointer];
      if (old == null) return;
      _fingers[e.pointer] = p;
      if (_navigating) {
        if (_fingers.length == 2) {
          final other = _fingers.entries
              .firstWhere((f) => f.key != e.pointer)
              .value;
          final distance = (old - other).distance;
          game.pinch(
            _v((old + other) / 2),
            _v((p + other) / 2),
            distance == 0 ? 1 : (p - other).distance / distance,
          );
        }
        return;
      }
      final start = _tap;
      if (start != null) {
        if ((p - start).distance < 8) return;
        _tap = null;
        game.strokeStart(_v(start), raise: !remove);
      }
      game.strokeTo(_v(p));
      return;
    }
    _mouse = p;
    final from = _panFrom;
    if (from != null) {
      game.panBy(_v(p - from));
      _panFrom = p;
    } else {
      game.hover = _v(p);
      // a trackpad click often slides a little; that isn't a drag yet.
      final slip = _slip;
      if (slip != null && !_dragging && (p - slip).distance < 5) return;
      _dragging = true;
      game.strokeTo(_v(p));
    }
  }

  void end(PointerEvent e) {
    if (e.kind == PointerDeviceKind.touch) {
      if (_fingers.remove(e.pointer) == null) return;
      // keep the remaining finger out of edit mode until all fingers lift.
      if (_fingers.isNotEmpty) return;
      if (_tap != null && e is PointerUpEvent) {
        game.strokeStart(_v(_tap!), raise: !remove);
      }
      _tap = null;
      _navigating = false;
    } else {
      _panFrom = _slip = null;
      _pressed = _dragging = false;
      _cursor();
    }
    game.strokeEnd();
  }
}
