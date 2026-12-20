import 'package:material_ui/material_ui.dart';

import 'menu.dart' show cream, leaf, pine;

/// the menu's small pictures, drawn on a 12-pixel grid at the UI's 2x scale,
/// like the die beside the town name.
enum Glyph {
  back,
  close,
  sound,
  mute,
  keys,
  pause,
  play,
  camera,
  plus,
  go,
  half, // speeds: a hollow arrow, then one, two and three arrows
  normal,
  twice,
  fourTimes,
}

/// a square button showing a [Glyph], styled like the menu's word buttons;
/// [label] is read out by screen readers.
class GlyphButton extends StatelessWidget {
  const GlyphButton(
    this.glyph,
    this.label,
    this.onPressed, {
    super.key,
    this.selected = false,
  });
  final Glyph glyph;
  final String label;
  final VoidCallback? onPressed; // null: greyed out
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    selected: selected,
    excludeSemantics: true,
    child: TextButton(
      style: TextButton.styleFrom(
        backgroundColor: selected ? leaf : null,
        minimumSize: const Size(42, 40),
        padding: const EdgeInsets.symmetric(horizontal: 5),
        shape: const RoundedRectangleBorder(),
      ),
      onPressed: onPressed,
      child: SizedBox(
        width: 24,
        height: 24,
        child: CustomPaint(
          painter: GlyphPainter(
            glyph,
            selected
                ? pine
                : onPressed == null
                ? cream.withValues(alpha: .35)
                : cream,
          ),
        ),
      ),
    ),
  );
}

class GlyphPainter extends CustomPainter {
  GlyphPainter(this.glyph, this.color, {this.hole = pine});
  final Glyph glyph;
  final Color color, hole; // hole: the colour cut out of solid shapes

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2 - 12, size.height / 2 - 12);
    canvas.scale(2);
    final ink = Paint()
      ..isAntiAlias = false
      ..color = color;
    void px(num x, num y, [num w = 1, num h = 1]) => canvas.drawRect(
      Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
      ink,
    );
    void speaker() {
      px(1, 4, 2, 4);
      px(3, 3, 1, 6);
      px(4, 2, 1, 8);
    }

    switch (glyph) {
      case Glyph.back:
        // an arrow pointing left.
        px(4, 5, 6, 2);
        for (var i = 0; i < 4; i++) {
          px(5 - i, 2 + i, 1, 8 - 2 * i);
        }
      case Glyph.half:
        for (var i = 0; i < 5; i++) {
          px(3 + i, 1 + i, 1, 1);
          px(3 + i, 10 - i, 1, 1);
        }
        px(3, 1, 1, 10);
      case Glyph.normal:
        for (var i = 0; i < 5; i++) {
          px(3 + i, 1 + i, 1, 10 - 2 * i);
        }
      case Glyph.twice:
        for (final x in [1, 6]) {
          for (var i = 0; i < 4; i++) {
            px(x + i, 2 + i, 1, 8 - 2 * i);
          }
        }
      case Glyph.fourTimes:
        for (final x in [0, 4, 8]) {
          for (var i = 0; i < 3; i++) {
            px(x + i, 3 + i, 1, 6 - 2 * i);
          }
        }
      case Glyph.plus:
        px(5, 2, 2, 8);
        px(2, 5, 8, 2);
      case Glyph.go:
        // an arrow pointing right, like the one beside the town name.
        px(2, 5, 6, 2);
        for (var i = 0; i < 4; i++) {
          px(6 + i, 2 + i, 1, 8 - 2 * i);
        }
      case Glyph.close:
        for (var i = 0; i < 8; i++) {
          px(2 + i, 2 + i, 1, 1);
          px(2 + i, 9 - i, 1, 1);
          if (i < 7) {
            px(3 + i, 2 + i, 1, 1);
            px(3 + i, 9 - i, 1, 1);
          }
        }
      case Glyph.sound:
        speaker();
        px(6, 5, 1, 2);
        px(7, 4, 1, 1);
        px(7, 7, 1, 1);
        px(8, 2, 1, 1);
        px(9, 3, 1, 6);
        px(8, 9, 1, 1);
      case Glyph.mute:
        speaker();
        for (var i = 0; i < 4; i++) {
          px(6 + i, 4 + i, 1, 1);
          px(6 + i, 7 - i, 1, 1);
        }
      case Glyph.keys:
        px(1, 3, 10, 1);
        px(1, 8, 10, 1);
        px(0, 4, 1, 4);
        px(11, 4, 1, 4);
        for (final x in [2, 4, 6, 8]) {
          px(x, 4, 1, 1);
        }
        px(3, 6, 5, 1);
        px(9, 6, 1, 1);
      case Glyph.pause:
        px(3, 2, 2, 8);
        px(7, 2, 2, 8);
      case Glyph.play:
        for (var i = 0; i < 5; i++) {
          px(3 + i, 1 + i, 1, 10 - 2 * i);
        }
      case Glyph.camera:
        px(4, 2, 4, 1);
        px(1, 3, 10, 7);
        ink.color = hole;
        px(4, 4, 4, 4);
        px(9, 4, 1, 1);
        ink.color = color;
        px(5, 5, 2, 2);
    }
  }

  @override
  bool shouldRepaint(GlyphPainter old) =>
      glyph != old.glyph || color != old.color || hole != old.hole;
}
