import 'package:material_ui/material_ui.dart';

import 'land_expansion.dart';
import 'model.dart';
import 'region.dart';
import 'rules.dart';
import 'local_development.dart';

class LandSelection {
  final EnvironmentPreset biome;
  final LandDirection direction;
  const LandSelection(this.biome, this.direction);
}

class LandExpansionDialog extends StatefulWidget {
  final SettlementRegion region;
  final LandDirection initialDirection;
  const LandExpansionDialog(
    this.region, {
    this.initialDirection = LandDirection.east,
    super.key,
  });
  @override
  State<LandExpansionDialog> createState() => _LandExpansionDialogState();
}

class _LandExpansionDialogState extends State<LandExpansionDialog> {
  late LandDirection direction = widget.initialDirection;
  EnvironmentPreset biome = EnvironmentPreset.woodlands;

  List<({String label, bool met})> checklist() {
    final region = widget.region, town = region.active;
    final c = town.colony, world = c.world;
    final village = town.stage.index >= DevelopmentStage.village.index;
    final development =
        !region.freeBuild && region.progression == ProgressionMode.discovery
        ? LocalDevelopment.of(town)
        : const LocalDevelopment(0, 0);
    final villageNeeds = village || region.freeBuild
        ? const <bool>[]
        : town.villageRequirements;
    return [
      if (!region.freeBuild) ...[
        (label: village ? 'Village reached' : 'Reach Village', met: village),
        if (!village) ...[
          (
            label: 'Four residents · ${c.people.length}/4',
            met: villageNeeds[0],
          ),
          (
            label:
                'Earn 3 coins from work · ${(c.workEarned / 1000).toStringAsFixed(3)}/3',
            met: villageNeeds[1],
          ),
          (label: 'A staffed, road-connected Market', met: villageNeeds[2]),
        ],
        if (region.progression == ProgressionMode.discovery) ...[
          (
            label:
                'Connected improved tiles · ${development.tiles}/${region.parcelImprovements}',
            met: development.tiles >= region.parcelImprovements,
          ),
          (
            label: 'Different improvement types · ${development.kinds}/3',
            met: development.kinds >= 3,
          ),
        ],
        (
          label:
              '${Rules.coins(region.parcelPrice)} coins from ${town.name} · ${(c.session.money / 1000).toStringAsFixed(3)} available',
          met: c.session.money >= region.parcelPrice,
        ),
      ],
      if (!world.canExpand(direction))
        (
          label:
              'Choose an edge with space; the ${direction.label.toLowerCase()} edge is full.',
          met: false,
        ),
      if (world.generation?.preset == EnvironmentPreset.caverns)
        (
          label: 'Visit a surface settlement to add adjoining land.',
          met: false,
        ),
      if (!region.biomeKnown(biome))
        (
          label:
              'Discover ${biome.label} through Seasonal Discoveries or the Region map.',
          met: false,
        ),
      if (c.session.stroke != null)
        (label: 'Finish the current construction stroke.', met: false),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final region = widget.region, world = region.active.colony.world;
    final requirements = checklist();
    final issue = region.expansionIssue(biome, direction: direction);
    return AlertDialog(
      title: const Text('Unlock adjoining land'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                region.freeBuild
                    ? 'Creative · no development or payment required'
                    : 'Requirements',
                style: const TextStyle(color: Color(0xffead39b)),
              ),
              const SizedBox(height: 8),
              for (final requirement in requirements)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    '${requirement.met ? '✓ Met' : '○ Needed'} · ${requirement.label}',
                    style: TextStyle(
                      color: requirement.met
                          ? const Color(0xffb5c998)
                          : const Color(0xffe7bc97),
                    ),
                  ),
                ),
              if (!region.freeBuild &&
                  region.progression == ProgressionMode.discovery) ...[
                const SizedBox(height: 8),
                const Text(
                  'Types: housing, work, social or safety. Only usable, road-connected buildings count. Upgraded roads add improved tiles; dirt paths do not.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                region.freeBuild ? 'Choose Unlock land to extend this town.' : 'When the requirements are met, choose Unlock land. Payment happens only when you confirm.',
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 112,
                width: double.infinity,
                child: CustomPaint(
                  painter: _ParcelPreview(
                    world,
                    world.adjoining(direction, biome),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text('${direction.label} parcel · 16 tiles deep'),
              const SizedBox(height: 12),
              DropdownButtonFormField<LandDirection>(
                initialValue: direction,
                decoration: const InputDecoration(labelText: 'Direction'),
                items: [
                  for (final side in LandDirection.values)
                    DropdownMenuItem(value: side, child: Text(side.label)),
                ],
                onChanged: (value) => setState(() {
                  direction = value!;
                }),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<EnvironmentPreset>(
                initialValue: biome,
                decoration: const InputDecoration(labelText: 'New land'),
                items: [
                  for (final candidate in LandParcel.biomes)
                    DropdownMenuItem(
                      value: candidate,
                      child: Text(candidate.label),
                    ),
                ],
                onChanged: (value) => setState(() {
                  biome = value!;
                }),
              ),
              const SizedBox(height: 12),
              Text(switch (biome) {
                EnvironmentPreset.woodlands => 'Trees for forestry and clearings for new homes and workplaces.',
                EnvironmentPreset.wetlands =>
                  'Marshes and pools. Plan stone approaches and short bridges.',
                EnvironmentPreset.tundra =>
                  'Cold open ground, wet patches and glacier ridges.',
                _ => 'Open meadow with scattered woodland and room to build.',
              }),
              const SizedBox(height: 10),
              const Text(
                'Extend your existing roads into this land. It shares this town’s residents, services and seasonal weather.',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Keep building'),
        ),
        FilledButton(
          onPressed: issue == null
              ? () => Navigator.pop(context, LandSelection(biome, direction))
              : null,
          child: Text(
            region.freeBuild
                ? 'Unlock land · Free'
                : 'Unlock land · ${Rules.coins(region.parcelPrice)} coins',
          ),
        ),
      ],
    );
  }
}

class _ParcelPreview extends CustomPainter {
  final Landscape world;
  final LandParcel area;
  _ParcelPreview(this.world, this.area);
  @override
  void paint(Canvas canvas, Size size) {
    final left = area.start < world.left ? area.start : world.left,
        top = area.top < world.top ? area.top : world.top;
    final right = area.right > world.right ? area.right : world.right,
        bottom = area.bottom > world.bottom ? area.bottom : world.bottom;
    final scale = (size.width / (right - left)).clamp(
      .1,
      size.height / (bottom - top),
    );
    final offset = Offset(
      (size.width - (right - left) * scale) / 2,
      (size.height - (bottom - top) * scale) / 2,
    );
    for (final cell in world.cells) {
      final lot = world.at(cell);
      final color = lot.cottage != null || lot.place != null
          ? const Color(0xffdfbd80)
          : lot.path
          ? const Color(0xffbba47d)
          : switch (lot.terrain) {
              Terrain.water => const Color(0xff3e6c7b),
              Terrain.marsh => const Color(0xff647d69),
              Terrain.forest => const Color(0xff254e39),
              Terrain.rock => const Color(0xff747d80),
              _ => const Color(0xff425e43),
            };
      canvas.drawRect(
        Rect.fromLTWH(
          (cell.x - left) * scale + offset.dx,
          (cell.y - top) * scale + offset.dy,
          scale,
          scale,
        ),
        Paint()..color = color,
      );
    }
    final parcel = Rect.fromLTWH(
      (area.start - left) * scale + offset.dx,
      (area.top - top) * scale + offset.dy,
      area.width * scale,
      area.height * scale,
    );
    canvas.drawRect(parcel, Paint()..color = const Color(0xff182c2a));
    canvas.drawRect(
      parcel.deflate(1),
      Paint()
        ..color = const Color(0xffdec88f)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final text = TextPainter(
      text: const TextSpan(
        text: 'New\nland',
        style: TextStyle(
          fontSize: 14,
          color: Color(0xffead39b),
          fontFamily: 'BigBlue',
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: parcel.width);
    text.paint(canvas, parcel.center - Offset(text.width / 2, text.height / 2));
  }

  @override
  bool shouldRepaint(covariant _ParcelPreview old) =>
      !identical(old.world, world) || !old.area.sameArea(area);
}
