import 'dart:math' as math;

import 'package:flame/components.dart' show Sprite, Vector2;
import 'package:material_ui/material_ui.dart';

import 'appearance.dart';
import 'work_appearance.dart';
import 'build_art.dart';
import 'colony.dart';
import 'interior.dart';
import 'mine_art.dart';
import 'housing_appearance.dart';
import 'model.dart';
import 'room_layout.dart';
import 'room_editor.dart';
import 'field_journal_view.dart';
import 'residents.dart';

class InteriorView extends StatelessWidget {
  final InteriorTarget target;
  final Colony colony;
  final Map<String, Sprite> art;
  final VoidCallback onExit;
  final VoidCallback? onChanged;
  final VoidCallback? onLocateResident;
  final void Function(int) onSpeed;
  const InteriorView({
    super.key,
    required this.target,
    required this.colony,
    required this.art,
    required this.onExit,
    this.onChanged,
    this.onLocateResident,
    required this.onSpeed,
  });

  @override
  Widget build(BuildContext context) {
    final plan = InteriorPlan.forTarget(target, colony),
        home = target.kind == InteriorKind.house,
        building = target.kind == InteriorKind.building,
        ferry = target.kind == InteriorKind.ferryDeck;
    final cell = target.location(colony);
    final lot = cell == null ? null : colony.world.at(cell);
    final resident = target.occupant(colony);
    final title = home
        ? '${lot == null ? 'House' : buildingTool(lot)!.label} interior'
        : building
        ? '${plan.place == Place.garden ? 'Farm work shed' : plan.place?.label ?? 'Building'} interior'
        : ferry
        ? 'Passenger ferry deck'
        : 'Cargo ship deck';
    final marker = home
        ? 'cottage${lot?.cottage ?? 0}'
        : building
        ? lot == null
              ? 'workshop'
              : lot.place == Place.festivalGarden
              ? BuildArt.festivalFrame(colony.season)
              : lot.place == Place.windmill
              ? BuildArt.windmillFrame(colony.world, cell!)
              : BuildArt.frameFor(buildingTool(lot)!)
        : ferry
        ? 'ferry-hull'
        : 'sailing-ship';
    final houseColour = home
        ? HousingAppearance.colour(colony.world.seed, target.id)
        : BuildArt.exteriors[plan.place]?.$2 ?? const Color(0xffb69969);
    final status = home || building || ferry
        ? target.activity(colony)
        : '${colony.workers(target.id)} working at the wharf';
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: home
          ? 'House interior'
          : building
          ? 'Building interior'
          : 'Ship deck interior',
      child: ColoredBox(
        color: const Color(0xff182522),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
              child: Row(
                children: [
                  Tooltip(
                    message: 'Click again to return',
                    excludeFromSemantics: true,
                    child: TextButton(
                      onPressed: onExit,
                      child: Image.asset(
                        'assets/images/$marker.png',
                        width: 36,
                        height: 36,
                        fit: BoxFit.contain,
                        semanticLabel: 'Click again to return',
                        filterQuality: FilterQuality.none,
                        color: houseColour,
                        colorBlendMode: BlendMode.srcIn,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 18,
                            color: Color(0xffead39b),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(status, style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: colony.speed == 0
                        ? 'Resume simulation'
                        : 'Pause simulation',
                    onPressed: () => onSpeed(colony.speed == 0 ? 1 : 0),
                    icon: Icon(
                      colony.speed == 0 ? Icons.play_arrow : Icons.pause,
                      size: 18,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Back to town',
                    onPressed: onExit,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            if (home)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 4,
                ),
                child: Wrap(
                  spacing: 16,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (resident != null)
                      Image.asset(
                        'assets/images/${Appearance.sprite(resident.bodyId, resident.palette)}.png',
                        semanticLabel: 'Resident portrait: ${resident.name}',
                        width: 36,
                        height: 36,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.none,
                      ),
                    Text(
                      target.whereabouts(colony),
                      style: const TextStyle(fontSize: 11),
                    ),
                    if (resident != null &&
                        resident.arrived &&
                        onLocateResident != null)
                      TextButton(
                        onPressed: onLocateResident,
                        child: const Text('Find resident'),
                      ),
                  ],
                ),
              ),
            if (colony.journal != null &&
                [Place.readingRoom, Place.archive].contains(plan.place))
              TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => FieldJournalView(
                    journal: colony.journal!,
                    siteName: colony.regionalSiteName,
                    onChanged: onChanged ?? () {},
                  ),
                ),
                child: const Text('Field journal'),
              ),
            if (colony.rooms != null &&
                RoomArt.editable(colony.world, target.id))
              TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => RoomEditor(
                    colony: colony,
                    target: target,
                    art: art,
                    wallColour: houseColour,
                    onChanged: onChanged ?? () {},
                  ),
                ),
                child: const Text('Furnish room'),
              ),
            if (building)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 4,
                ),
                child: Text(
                  '${colony.session.conditions[target.id]?.label ?? 'Operational'} · ${colony.placeAccess(target.id) == null ? 'Needs a connected road' : 'Connected'} · Productive work: ${(colony.session.conditions[target.id]?.productive ?? 0).toStringAsFixed(1)}s\n'
                  '${colony.industryDescription?.call(target.id) ?? ''}'
                  '${[Place.foragingCamp, Place.rangerLodge].contains(colony.kind(target.id)) ? colony.habitatDetails(target.id) : ''}'
                  '${target.attendees(colony).isEmpty ? 'No one is inside right now; assigned workers must physically arrive.' : target.attendees(colony).map((person) => '${person.name} · ${person.activity.label}').join(' · ')}',
                  style: const TextStyle(fontSize: 11, height: 1.5),
                ),
              ),
            if (building && plan.place == Place.festivalGarden)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 4,
                ),
                child: Text(
                  plan.celebrating
                      ? 'Festival in progress · neighbours have arrived.'
                      : 'Seasonal garden · neighbours gather here in the evening.',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            if (ferry)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 4,
                ),
                child: Text(
                  target.attendees(colony).isEmpty
                      ? 'No passengers aboard.'
                      : target.attendees(colony).map((p) => p.name).join(' · '),
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, viewport) {
                  final zoom = math.min(
                    4,
                    math.max(
                      2,
                      math
                          .min(
                            (viewport.maxWidth - 32) / (plan.width * 12),
                            (viewport.maxHeight - 32) / (plan.height * 12),
                          )
                          .floor(),
                    ),
                  );
                  final width = plan.width * 12.0 * zoom,
                      height = plan.height * 12.0 * zoom;
                  return SingleChildScrollView(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: math.max(viewport.maxWidth, width + 32),
                        height: math.max(viewport.maxHeight, height + 32),
                        child: Center(
                          child: Semantics(
                            button: true,
                            label: 'Click interior to return to town',
                            value: plan.objects
                                .map((object) => object.label)
                                .join(', '),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: onExit,
                              child: SizedBox(
                                width: width,
                                height: height,
                                child: Stack(
                                  children: [
                                    Positioned.fill(
                                      child: RepaintBoundary(
                                        child: CustomPaint(
                                          isComplex: true,
                                          painter: InteriorPainter(
                                            plan,
                                            art,
                                            zoom.toDouble(),
                                            wallColour: home || building
                                                ? houseColour
                                                : null,
                                          ),
                                        ),
                                      ),
                                    ),
                                    for (final (person, cell) in plan.actors(
                                      target,
                                      colony,
                                    ))
                                      Positioned(
                                        left: cell.x * 12.0 * zoom,
                                        top: cell.y * 12.0 * zoom,
                                        width: 12.0 * zoom,
                                        height: 12.0 * zoom,
                                        child: IgnorePointer(
                                          child: Semantics(
                                            image: true,
                                            label: WorkAppearance.label(
                                              person,
                                              colony.world,
                                            ),
                                            child: Image.asset(
                                              'assets/images/${WorkAppearance.sprite(person, colony.world)}.png',
                                              excludeFromSemantics: true,
                                              fit: BoxFit.contain,
                                              filterQuality: FilterQuality.none,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Text(
                'Click the room or its marker · Escape returns to town${colony.speed == 0 ? ' · Paused' : ' · ${colony.speed}×'}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: Color(0xffb9c4ad)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class InteriorPainter extends CustomPainter {
  final InteriorPlan plan;
  final Map<String, Sprite> art;
  final double zoom;
  final Color? wallColour;
  InteriorPainter(this.plan, this.art, this.zoom, {this.wallColour});
  void frame(
    Canvas canvas,
    String name,
    Cell cell,
    Color tint, {
    int turns = 0,
  }) {
    canvas.save();
    canvas.translate(cell.x * 12.0 + 6, cell.y * 12.0 + 6);
    canvas.rotate(turns * math.pi / 2);
    art[name]?.render(
      canvas,
      position: Vector2(-6, -6),
      size: Vector2.all(12),
      overridePaint: Paint()
        ..filterQuality = FilterQuality.none
        ..isAntiAlias = false
        ..colorFilter = ColorFilter.mode(tint, BlendMode.srcIn),
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(zoom);
    final house = !plan.ship;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, plan.width * 12.0, plan.height * 12.0),
      Paint()
        ..color = house ? const Color(0xff182522) : const Color(0xff24434c),
    );
    for (var y = 0; y < plan.height; y++) {
      for (var x = 0; x < plan.width; x++) {
        final cell = Cell(x, y);
        if (!plan.contains(cell)) continue;
        canvas.drawRect(
          Rect.fromLTWH(x * 12.0, y * 12.0, 12, 12),
          Paint()..color = const Color(0xff514638),
        );
        frame(
          canvas,
          [Place.mineralWorks, Place.mineDepot].contains(plan.place)
              ? MineArt.floor(cell)
              : plan.finish('floor') ?? 'interior-floor',
          cell,
          const Color(0xff65523c),
        );
        if (plan.edge(cell)) {
          final side = x == 0 || x == plan.width - 1;
          final window = house && y == 0 && (x == 2 || x == 8);
          final door = house && x == plan.width ~/ 2 && y == plan.height - 1;
          final sprite = window
              ? plan.finish('window') ?? 'interior-window'
              : door
              ? (plan.place == Place.mineDepot
                    ? MineArt.crop(1, 54)
                    : plan.finish('door') ?? 'interior-door')
              : house
              ? ([Place.mineralWorks, Place.mineDepot].contains(plan.place)
                    ? MineArt.wall(cell)
                    : plan.finish('wall') ?? 'interior-wall')
              : 'yard-fence';
          final tint = window
              ? const Color(0xffa7bfc0)
              : door
              ? const Color(0xffdec391)
              : house
              ? wallColour ?? const Color(0xffb69969)
              : const Color(0xffa88a5f);
          frame(canvas, sprite, cell, tint, turns: side ? 1 : 0);
        }
      }
    }
    for (final object in plan.objects) {
      final tint = switch (object.sprite) {
        'reading-hearth' => const Color(0xffdc9a70),
        'room-cooking-fire' => const Color(0xffdc9a70),
        'room-candle' => const Color(0xfff0d599),
        'craft-loom' || 'craft-mannequin' => const Color(0xffd4a4c3),
        'interior-bed' || 'room-double-bed' => const Color(0xff9ebdb6),
        'ship-mast' || 'ship-helm' => const Color(0xffe4cc92),
        'reading-lantern' => const Color(0xfff0d599),
        _ => const Color(0xffc7ad7e),
      };
      frame(canvas, plan.objectSprite(object), object.cell, tint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant InteriorPainter old) =>
      old.plan.studyDisplay != plan.studyDisplay ||
      old.plan.roomRevision != plan.roomRevision ||
      old.plan.owner != plan.owner ||
      old.plan.kind != plan.kind ||
      old.plan.variant != plan.variant ||
      old.plan.place != plan.place ||
      old.plan.serviceStock != plan.serviceStock ||
      old.plan.season != plan.season ||
      old.plan.celebrating != plan.celebrating ||
      old.zoom != zoom ||
      old.wallColour != wallColour ||
      !identical(old.art, art);
}
