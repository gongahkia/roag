import 'dart:math' as math;
import 'dart:ui';

import 'appearance.dart';
import 'model.dart';
import 'residents.dart';

class ResidentPose {
  final Offset feet;
  final double lift, lean, facing, gesture;
  const ResidentPose(
    this.feet,
    this.lift,
    this.lean,
    this.facing,
    this.gesture,
  );
}

// owns only cosmetic time and bounded slots. never writes to residents or world.
class ResidentPresentation {
  double time = 0;
  int slotRefreshes = 0;
  final List<(String, Cell, bool)> _slotInputs = [];
  final Map<String, (Cell, int)> _standing = {};
  static const slots = [
    Offset(-3, -1.5),
    Offset(0, 1.5),
    Offset(3, -1.5),
    Offset(-3, 1.5),
    Offset(0, -1.5),
    Offset(3, 1.5),
  ];

  // lastShopping is recorded only after a full Market visit. Use the saved
  // simulation clock so pausing or reloading cannot restart the reaction.
  static bool marketBasket(Resident r, double clock) =>
      (r.activity == Activity.returning || r.activity == Activity.home) &&
      r.visible &&
      r.safetyRole == null &&
      r.lastShopping >= 0 &&
      r.lastShopping == r.lastSocial &&
      r.lastShopping > r.lastWork &&
      clock >= r.lastShopping &&
      clock - r.lastShopping < 3;

  static bool sleeping(Resident r, Landscape world) =>
      r.active &&
      r.arrived &&
      !r.moving &&
      r.activity == Activity.resting &&
      world.cottages.containsKey(r.homeId) &&
      !outside(r, world);

  static bool outside(Resident r, Landscape world) {
    if (!r.visible) return false;
    if (r.moving) return true;
    if (r.activity == Activity.sheltering && r.sheltered) return false;
    final home = world.cottages[r.homeId];
    return home == null ||
        (r.activity != Activity.home && r.activity != Activity.resting) ||
        !home.neighbours.contains(r.cell) ||
        !world.roadCell(r.cell);
  }

  void update(double dt, Iterable<Resident> residents) {
    time += dt.clamp(0.0, .1);
    var index = 0, changed = false;
    for (final r in residents) {
      if (!r.visible) continue;
      if (index >= _slotInputs.length) {
        _slotInputs.add((r.homeId, r.cell, r.moving));
        changed = true;
      } else {
        final old = _slotInputs[index];
        // moving cells do not affect standing assignments; pose() reads live positions.
        if (old.$1 != r.homeId ||
            old.$3 != r.moving ||
            (!r.moving && old.$2 != r.cell)) {
          _slotInputs[index] = (r.homeId, r.cell, r.moving);
          changed = true;
        }
      }
      index++;
    }
    if (index < _slotInputs.length) {
      _slotInputs.length = index;
      changed = true;
    }
    if (!changed) return;
    slotRefreshes++;
    final people = residents.where((r) => r.visible).toList();
    final byId = {for (final r in people) r.homeId: r};
    _standing.removeWhere((id, slot) {
      final r = byId[id];
      return r == null || r.moving || r.cell != slot.$1;
    });
    // retained slots do not participate in new-slot ordering.
    people.removeWhere((r) => r.moving || _standing.containsKey(r.homeId));
    people.sort((a, b) => a.homeId.compareTo(b.homeId));
    for (final r in people.where((r) => !r.moving)) {
      if (_standing.containsKey(r.homeId)) continue;
      final used = _standing.values
          .where((s) => s.$1 == r.cell)
          .map((s) => s.$2)
          .toSet();
      final start = Appearance.identityHash(r.homeId) % 6;
      final slot = List.generate(
        6,
        (i) => (start + i) % 6,
      ).firstWhere((i) => !used.contains(i), orElse: () => start);
      _standing[r.homeId] = (r.cell, slot);
    }
  }

  ResidentPose pose(
    Resident r, {
    bool reducedMotion = false,
    bool paused = false,
  }) {
    final hash = Appearance.identityHash(r.homeId);
    final phase = hash % 101 / 101 * math.pi * 2;
    var offset = Offset.zero;
    if (r.route.isNotEmpty) {
      final next = r.route.first, lane = (hash % 3 - 1) * 1.1;
      offset = next.x != r.cell.x ? Offset(0, lane) : Offset(lane, 0);
    } else if (r.activity != Activity.settling) {
      offset = slots[_standing[r.homeId]?.$2 ?? hash % 6];
    }
    // all lanes/standing feet stay inside their road cell, including corners.
    final feet = Offset(r.x * 12, r.y * 12) + offset;
    final motion = !reducedMotion && !paused;
    final t = time + phase;
    var lift = 0.0, lean = 0.0, gesture = 0.0, facing = r.facing;
    final social =
        r.activity == Activity.socialising || r.activity == Activity.gathering;
    if (social) facing = offset.dx > 0 ? -1 : 1;
    if (motion && r.moving) {
      lift = math.sin(time * 15 + phase).abs() * .55;
      lean = math.sin(time * 15 + phase) * .025;
    } else if (motion &&
        (r.activity == Activity.working ||
            r.activity == Activity.constructing &&
                r.constructionTool != null)) {
      gesture = math.max(0, math.sin(t * 5.2));
      lean = gesture * .075;
    } else if (motion && social) {
      gesture = math.max(0, math.sin(t * 2.4) - .5) * 2;
      lean = gesture * .025;
    } else if (motion && r.activity != Activity.resting) {
      // an occasional glance, with still intervals rather than constant bobbing.
      if (t % 11 > 9.8) facing = -facing;
    }
    return ResidentPose(feet, lift, lean, facing, gesture);
  }
}
