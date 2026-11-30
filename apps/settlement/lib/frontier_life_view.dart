import 'package:flame/components.dart' show Sprite, Vector2;
import 'package:material_ui/material_ui.dart';

import 'frontier_life_art.dart';
import 'model.dart';
import 'region.dart';

class FrontierLifeView extends StatelessWidget {
  final FrontierFind find;
  final int seed;
  final Map<String, Sprite> art;
  const FrontierLifeView(this.find, this.seed, this.art, {super.key});
  @override
  Widget build(BuildContext context) {
    final title = switch (find.kind) {
      FrontierKind.treasure => 'Wayfarer encampment',
      FrontierKind.ruins => 'Weathered regional landmark',
      FrontierKind.village => 'Living habitat',
    };
    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 7 / 6,
                child: CustomPaint(
                  painter: _LandscapeSurvey(
                    FrontierLifeArt.survey(find.kind, seed, find.id),
                    art,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(switch (find.kind) {
                FrontierKind.treasure => 'Canvas enclosures, signed routes and shared meals mark a wayfarer stopping place. Connect a road to the cache to collect its reward once. Camp displays can also be commissioned for an Inn or home; they use the existing furnishing work and supplies.',
                FrontierKind.ruins => 'Three-cell columns and towers rise beside weathered masonry. Explore the discovery, then choose restoration or conservation through its existing requirements. Separate fragments do not multiply its reward.',
                FrontierKind.village => 'Vine screens and pale winged visitors gather around connected groves and reed gardens. Regional communities arrive through new homes after their habitat is connected; Common Stewardship welcomes them beyond their home region.',
              }),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back to discoveries'),
        ),
      ],
    );
  }
}

class _LandscapeSurvey extends CustomPainter {
  final Map<Cell, String> pieces;
  final Map<String, Sprite> art;
  _LandscapeSurvey(this.pieces, this.art);
  @override
  void paint(Canvas canvas, Size size) {
    final scale = (size.width / 7 / 12).floorToDouble().clamp(1.0, 8.0),
        cell = 12 * scale;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xff182522),
    );
    for (var y = 0; y < 6; y++) {
      for (var x = 0; x < 7; x++) {
        art['interior-floor']?.render(
          canvas,
          position: Vector2(x * cell, y * cell),
          size: Vector2.all(cell),
        );
      }
    }
    for (final e in pieces.entries) {
      art[e.value]?.render(
        canvas,
        position: Vector2(e.key.x * cell, e.key.y * cell),
        size: Vector2.all(cell),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LandscapeSurvey old) =>
      old.art != art || old.pieces.toString() != pieces.toString();
}
