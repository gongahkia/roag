import 'package:flame/game.dart';
import 'package:flutter/gestures.dart';

import 'game.dart';

class TownControls {
  TownControls(this.game);
  final RoagGame game;
  bool remove = false;
  bool _space = false, _panned = false;
  Offset? _panFrom, _tap;
  final _fingers = <int, Offset>{};
  bool _navigating = false;

  Vector2 _v(Offset o) => Vector2(o.dx, o.dy);

  void spaceDown() {
    _space = true;
    _panned = false;
  }

  bool spaceUp() {
    final pause = _space && !_panned;
    _space = false;
    return pause;
  }

  void reset() {
    _space = false;
    _panFrom = _tap = null;
    _fingers.clear();
    _navigating = false;
    game.strokeEnd();
    game.hover = null;
  }

  void hover(PointerHoverEvent e) {
    if (e.kind != PointerDeviceKind.touch && _fingers.isEmpty) {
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
    if (e.buttons & kMiddleMouseButton != 0 ||
        _space && e.buttons & kPrimaryButton != 0) {
      _panned = _space;
      _panFrom = p;
      game.hover = null;
    } else if (e.buttons & kSecondaryMouseButton != 0) {
      game.strokeStart(_v(p), raise: false);
    } else if (e.buttons & kPrimaryButton != 0) {
      game.strokeStart(_v(p), raise: true);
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
    final from = _panFrom;
    if (from != null) {
      game.panBy(_v(p - from));
      _panFrom = p;
    } else {
      game.hover = _v(p);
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
      _panFrom = null;
    }
    game.strokeEnd();
  }
}
