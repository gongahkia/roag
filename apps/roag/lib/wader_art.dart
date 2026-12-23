part of 'game.dart';

/// animals the pack does not have, drawn in code: the marsh's herons and
/// frogs, the hills' cranes and the island's fire salamanders (25d-25f).
extension on RoagGame {
  bool _drawWader(ui.Canvas canvas, Visitor v, double x, double y) {
    void bar(double dx, double dy, double w, double h, int rgb) => _bar(
      canvas,
      v.facing > 0 ? x + dx : x - dx - w,
      y + dy,
      w,
      h,
      rgb,
      v.alpha,
    );
    const ink = 0xff2a2830;
    switch (v.sprite) {
      case 'heron' || 'crane':
        final crane = v.sprite == 'crane';
        // it dips its beak now and then; these look left, like the pack's.
        final dip = (clock * .23 + x * .07) % 1 > .86;
        final body = v.tint, wing = crane ? ink : 0xff5f7288;
        bar(-4, -1, 8, 1, 0x33000000);
        bar(-1, -5, 1, 5, crane ? ink : 0xff8a7a50);
        bar(2, -5, 1, 5, crane ? ink : 0xff8a7a50);
        bar(-3, -9, 8, 5, ink);
        bar(-2, -8, 6, 3, body);
        bar(1, -8, 4, 2, wing);
        bar(4, -6, 2, 1, wing);
        if (dip) {
          bar(-5, -8, 3, 2, ink);
          bar(-5, -7, 2, 4, body);
          bar(-6, -4, 2, 2, crane ? 0xffd8402c : body);
          bar(-7, -2, 1, 2, 0xffe0a83c);
        } else {
          bar(-4, -15, 3, 8, ink);
          bar(-3, -14, 1, 7, body);
          bar(-5, -16, 4, 3, ink);
          bar(-4, -15, 2, 1, crane ? 0xffd8402c : body);
          bar(-8, -14, 3, 1, 0xffe0a83c);
          if (!crane) bar(-2, -15, 2, 1, ink);
        }
        return true;
      case 'frog':
        bar(-3, 0, 6, 1, 0x33000000);
        bar(-3, -3, 6, 3, 0xff24361f);
        bar(-2, -4, 5, 3, v.tint);
        bar(1, -5, 1, 1, v.tint);
        bar(2, -4, 1, 1, ink);
        bar(-3, -1, 2, 1, v.tint);
        if (v.wings) bar(3, -3, 2, 2, 0xffe8e8b0);
        return true;
      case 'salamander':
        final turn = (clock * 2 + x * .1).floor().isEven ? 0.0 : 1.0;
        bar(-6, 0, 12, 1, 0x33000000);
        bar(-6, -4, 5, 4, ink);
        bar(-5, -3, 3, 2, v.tint);
        bar(-5, -3, 1, 1, 0xfffff0c0);
        bar(-2, -3, 6, 3, ink);
        bar(-1, -3, 1, 2, v.tint);
        bar(2, -3, 1, 2, v.tint);
        bar(4, -2 - turn, 3, 1, ink);
        bar(6, -3 - turn, 2, 1, v.tint);
        bar(-2 + turn, 0, 1, 1, ink);
        bar(3 - turn, 0, 1, 1, ink);
        return true;
    }
    return false;
  }
}
