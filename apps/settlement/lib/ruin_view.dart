import 'package:flame/components.dart' show Sprite, Vector2;
import 'package:material_ui/material_ui.dart' hide Text;

import 'coin_text.dart' show Text;

import 'model.dart';
import 'region.dart';
import 'ruin_art.dart';

class RuinView extends StatelessWidget {
  final SettlementRegion region;
  final FrontierFind find;
  final Map<String, Sprite> art;
  final VoidCallback onChanged;
  const RuinView({
    super.key,
    required this.region,
    required this.find,
    required this.art,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) {
    final c = region.active.colony,
        project = region.active.conservation.orders[find.id];
    final issue = region.conservationIssue(find);
    return AlertDialog(
      title: Text(RuinArt.names[RuinArt.variant(c.world.seed, find.id)]),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: 7 / 5,
                child: CustomPaint(
                  painter: _RuinPainter(
                    RuinArt.pieces(c.world.seed, find.id),
                    art,
                  ),
                ),
              ),
              const Text(
                'A survey of surviving fragments. Gaps and stairs mark remains; they do not open another floor.',
              ),
              const SizedBox(height: 12),
              const Text(
                'Conserve the site as a visited Ruin Court:\n• Explore the site and connect its approach\n• Research at a connected Archive for 30 productive seconds\n• Supply one Material and one Ware\n• Complete 24 productive Archive seconds\n• Keep 7 coins available for construction (Creative builds freely)',
              ),
              Text(
                project == null
                    ? issue ?? 'Ready to request conservation.'
                    : project.complete
                    ? 'Conserved. The court uses ordinary visits; fragments add no separate reward.'
                    : '${project.progress.toStringAsFixed(1)}/24 productive seconds · ${project.reserved ? 'inputs reserved' : 'awaiting supplies'}. Work resumes when the Archive and construction site are available.',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Back to discoveries'),
        ),
        FilledButton(
          onPressed: issue == null
              ? () {
                  if (region.conserveRuin(find)) {
                    onChanged();
                    Navigator.pop(context, true);
                  }
                }
              : null,
          child: const Text('Choose conservation'),
        ),
      ],
    );
  }
}

class _RuinPainter extends CustomPainter {
  final Map<Cell, String> pieces;
  final Map<String, Sprite> art;
  _RuinPainter(this.pieces, this.art);
  @override
  void paint(Canvas canvas, Size size) {
    final unit = (size.width / 7 / 12).floorToDouble().clamp(1.0, 8.0),
        cell = unit * 12;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xff182522),
    );
    for (var y = 0; y < 5; y++) {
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
  bool shouldRepaint(covariant _RuinPainter old) =>
      old.art != art || old.pieces.toString() != pieces.toString();
}
