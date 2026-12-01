import 'dart:async';

import 'package:flame/components.dart' show Sprite;
import 'package:material_ui/material_ui.dart';

import 'colony.dart';
import 'model.dart';
import 'interior.dart';
import 'interior_view.dart';
import 'room_layout.dart';

class RoomEditor extends StatefulWidget {
  final Colony colony;
  final InteriorTarget target;
  final Map<String, Sprite> art;
  final VoidCallback onChanged;
  final Color? wallColour;
  const RoomEditor({
    super.key,
    required this.colony,
    required this.target,
    required this.art,
    required this.onChanged,
    this.wallColour,
  });
  @override
  State<RoomEditor> createState() => _RoomEditorState();
}

class _RoomEditorState extends State<RoomEditor> {
  static String designLabel(FurnishingKind k) =>
      k.id.startsWith('craft-') ? '${k.label} · ${k.workshop.label}' : k.label;
  static final designItems = [
    for (final k in RoomArt.kinds)
      DropdownMenuItem(value: k.id, child: Text(designLabel(k))),
  ];
  String kind = 'long-table', notice = '', last = '';
  String? item;
  Timer? timer;
  RoomFurnishings get store => widget.colony.rooms!;
  String get owner => widget.target.id;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final p = store.pending,
          now = '${store.revision}:${p?.id}:${p?.progress.toStringAsFixed(1)}';
      if (now != last && mounted) {
        setState(() => last = now);
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void edit(bool Function() action) {
    final okay = action();
    setState(
      () => notice = okay ? 'Room updated.' : 'Cannot place there. Keep actor slots, doorway and furniture clear.',
    );
    if (okay) widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final ready = store.orders
            .where((o) => o.owner == owner && o.complete)
            .toList(),
        layout = store.layouts[owner],
        plan = InteriorPlan.forTarget(widget.target, widget.colony);
    return AlertDialog(
      title: const Text('Furnish room'),
      content: SizedBox(
        width: 760,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Commission: one Material + one Ware, then twelve productive ${RoomArt.byId[kind]!.workshop.label} seconds. Display items give no additional mood bonus.',
              ),
              ExpansionTile(
                title: const Text('Local craft proposals'),
                subtitle: const Text(
                  'Seeded household proposals · completed work brings new proposals',
                ),
                children: [
                  for (final proposal in store.proposals(
                    widget.colony.world,
                    owner,
                  ))
                    ListTile(
                      title: Text(proposal.label),
                      subtitle: Text(
                        'Made by ${proposal.workshop.label} · one Material + one Ware',
                      ),
                      trailing: TextButton(
                        onPressed:
                            store.orders.any(
                              (o) =>
                                  o.owner == owner &&
                                  o.kind == proposal.id &&
                                  !o.complete,
                            )
                            ? null
                            : () => edit(
                                () => store.requestCraft(
                                  widget.colony.world,
                                  owner,
                                  proposal.id,
                                ),
                              ),
                        child: Text('Request ${proposal.label}'),
                      ),
                    ),
                ],
              ),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DropdownButton<String>(
                    value: kind,
                    items: designItems,
                    menuWidth: (MediaQuery.sizeOf(context).width - 80).clamp(
                      240.0,
                      560.0,
                    ),
                    // hidden catalogue labels must not participate in every closed-button layout.
                    selectedItemBuilder: (context) => [
                      for (final k in RoomArt.kinds)
                        if (k.id == kind)
                          SizedBox(
                            width: (MediaQuery.sizeOf(context).width - 140)
                                .clamp(160.0, 360.0),
                            child: Text(
                              designLabel(k),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          )
                        else
                          const SizedBox.shrink(),
                    ],
                    onChanged: (v) => setState(() => kind = v!),
                  ),
                  TextButton(
                    onPressed: () => edit(
                      () => store.commission(widget.colony.world, owner, kind),
                    ),
                    child: const Text('Commission furnishing'),
                  ),
                ],
              ),
              Text(
                '${store.orders.where((o) => !o.complete).length} town commissions waiting · ${store.pending == null ? 'No pending work' : '${RoomArt.byId[store.pending!.kind]!.label}: ${store.pending!.progress.toStringAsFixed(1)}/12s at ${RoomArt.byId[store.pending!.kind]!.workshop.label}'}',
              ),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (ready.isNotEmpty)
                    DropdownButton<String>(
                      hint: const Text('Choose completed furnishing'),
                      value: ready.any((o) => o.id == item) ? item : null,
                      items: [
                        for (final o in ready)
                          DropdownMenuItem(
                            value: o.id,
                            child: Text(
                              '${RoomArt.byId[o.kind]!.label} #${o.id.split('-').last}',
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() => item = v),
                    ),
                  TextButton(
                    onPressed: () => edit(
                      () => store.emptyRoom(
                        widget.colony.world,
                        owner,
                        !(layout?.empty ?? false),
                      ),
                    ),
                    child: Text(
                      layout?.empty == true
                          ? 'Restore default furniture'
                          : 'Use empty layout',
                    ),
                  ),
                  TextButton(
                    onPressed: store.undoStack.isEmpty
                        ? null
                        : () => edit(store.undo),
                    child: const Text('Undo room edit'),
                  ),
                  TextButton(
                    onPressed: store.redoStack.isEmpty
                        ? null
                        : () => edit(store.redo),
                    child: const Text('Redo room edit'),
                  ),
                  if (item != null)
                    TextButton(
                      onPressed: () => edit(
                        () => store.remove(widget.colony.world, owner, item!),
                      ),
                      child: const Text('Store selected furnishing'),
                    ),
                  if (item != null &&
                      RoomArt.byId[store.order(item!)!.kind]!.finish != null)
                    TextButton(
                      onPressed: () => edit(
                        () => store.place(
                          widget.colony.world,
                          owner,
                          item!,
                          const Cell(1, 1),
                        ),
                      ),
                      child: const Text('Install selected finish'),
                    ),
                ],
              ),
              Text(
                notice.isEmpty
                    ? 'Select a completed item, then click a clear cell to place or move it. Shaded cells reserve residents and the entrance.'
                    : notice,
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: 528,
                  height: 432,
                  child: RepaintBoundary(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            isComplex: true,
                            painter: InteriorPainter(
                              plan,
                              widget.art,
                              4,
                              wallColour: widget.wallColour,
                            ),
                          ),
                        ),
                        for (var y = 0; y < 9; y++)
                          for (var x = 0; x < 11; x++)
                            Positioned(
                              left: x * 48.0,
                              top: y * 48.0,
                              width: 48,
                              height: 48,
                              child: Semantics(
                                button: true,
                                label: 'Room cell $x, $y',
                                child: GestureDetector(
                                  onTap: () => item == null
                                      ? setState(
                                          () => notice = 'Choose a completed furnishing first.',
                                        )
                                      : edit(
                                          () => store.place(
                                            widget.colony.world,
                                            owner,
                                            item!,
                                            Cell(x, y),
                                          ),
                                        ),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: RoomArt.inside(Cell(x, y))
                                          ? null
                                          : const Color(0x553d6b75),
                                      border: Border.all(
                                        color: const Color(0x227aa895),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done furnishing'),
        ),
      ],
    );
  }
}
