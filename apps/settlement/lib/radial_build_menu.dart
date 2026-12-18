import 'dart:math' as math;

import 'package:flame/components.dart' show Sprite;
import 'package:material_ui/material_ui.dart' hide Text, Tooltip;

import 'coin_text.dart' show Text, Tooltip;

import 'build_thumbnail.dart';
import 'goods.dart';
import 'model.dart';
import 'rules.dart';

class RadialBuildLayout {
  static const node = 62.0;
  final Offset anchor, center;
  final double radius;
  final List<Rect> targets;
  final List<Tool?> choices;
  final int pages;

  RadialBuildLayout._(
    this.anchor,
    this.center,
    this.radius,
    this.targets,
    this.choices,
    this.pages,
  );

  factory RadialBuildLayout(
    Size viewport,
    Offset anchor,
    List<Tool> tools,
    int? page,
  ) {
    final quick = tools.take(5).cast<Tool?>().toList();
    final rest = tools.skip(5).toList();
    final expanded = page != null && rest.isNotEmpty;
    final doubleRing = expanded && viewport.shortestSide >= 410;
    final pageSize = doubleRing ? 10 : 5;
    final pages = (rest.length / pageSize).ceil();
    final first = expanded ? math.min(page, pages - 1) * pageSize : 0;
    final outer = rest.skip(first).take(pageSize).toList();
    final choices = <Tool?>[
      if (!expanded || doubleRing) ...quick else ...outer,
      if (rest.isNotEmpty) null,
      if (doubleRing) ...outer,
    ];
    final size = math.min(node, viewport.shortestSide / 3.5);
    final available = (viewport.shortestSide - size) / 2;
    final radius = math.min(
      doubleRing
          ? 154.0
          : expanded
          ? 102.0
          : 88.0,
      available,
    );
    final inset = radius + size / 2;
    final center = Offset(
      anchor.dx.clamp(inset, viewport.width - inset),
      anchor.dy.clamp(inset, viewport.height - inset),
    );
    final innerCount = doubleRing ? quick.length + 1 : choices.length;
    return RadialBuildLayout._(
      anchor,
      center,
      radius,
      [
        for (var i = 0; i < choices.length; i++)
          Rect.fromCenter(
            center:
                center +
                Offset.fromDirection(
                  -math.pi / 2 +
                      (i < innerCount
                              ? i / innerCount
                              : (i - innerCount + .5) / outer.length) *
                          2 *
                          math.pi,
                  doubleRing && i < innerCount ? 79 : radius,
                ),
            width: size,
            height: size,
          ),
      ],
      choices,
      pages,
    );
  }

  int? hit(Offset point) {
    final index = targets.indexWhere((area) => area.contains(point));
    return index < 0 ? null : index;
  }
}

class RadialBuildMenu extends StatelessWidget {
  final RadialBuildLayout layout;
  final Map<String, Sprite> art;
  final int? page, highlighted;
  final bool free;
  final double costScale;
  final double tileSize;
  final ValueChanged<int?> onHover;
  final ValueChanged<int> onSelect, onPage;
  final ValueChanged<Offset> onBackgroundTap;
  final VoidCallback onInspect;

  const RadialBuildMenu({
    required this.layout,
    required this.art,
    required this.page,
    required this.highlighted,
    required this.free,
    this.costScale = 1,
    required this.tileSize,
    required this.onHover,
    required this.onSelect,
    required this.onPage,
    required this.onBackgroundTap,
    required this.onInspect,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: 'Build at this tile',
    child: Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (event) => onBackgroundTap(event.localPosition),
          ),
        ),
        if (highlighted case final index?)
          if (layout.choices[index] case final tool?)
            Positioned.fromRect(
              rect: Rect.fromCenter(
                center: layout.anchor,
                width: tileSize,
                height: tileSize,
              ),
              child: IgnorePointer(
                child: Opacity(
                  opacity: .57,
                  child: BuildThumbnail(tool, art, size: tileSize),
                ),
              ),
            ),
        for (var i = 0; i < layout.choices.length; i++)
          Positioned.fromRect(rect: layout.targets[i], child: _option(i)),
        if (page == null || layout.pages <= 1)
          Positioned.fromRect(
            rect: Rect.fromCenter(center: layout.center, width: 36, height: 36),
            child: Opacity(
              opacity: highlighted == null ? 1 : 0,
              alwaysIncludeSemantics: true,
              child: Material(
                color: const Color(0xff202a25),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Tile details',
                  icon: const Icon(Icons.info_outline, size: 17),
                  padding: EdgeInsets.zero,
                  onPressed: onInspect,
                ),
              ),
            ),
          ),
        if (page != null && layout.pages > 1)
          Positioned(
            left: layout.center.dx - 43,
            top: layout.center.dy - 15,
            width: 86,
            height: 30,
            child: Material(
              borderRadius: BorderRadius.circular(15),
              color: const Color(0xff202a25),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _pageButton(
                    'Previous tools',
                    Icons.chevron_left,
                    page! > 0 ? page! - 1 : null,
                  ),
                  Text(
                    '${page! + 1}/${layout.pages}',
                    style: const TextStyle(fontSize: 9),
                  ),
                  _pageButton(
                    'Next tools',
                    Icons.chevron_right,
                    page! + 1 < layout.pages ? page! + 1 : null,
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  Widget _pageButton(String label, IconData icon, int? target) => IconButton(
    tooltip: label,
    icon: Icon(icon, size: 16),
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 26, height: 28),
    onPressed: target == null ? null : () => onPage(target),
  );

  Widget _option(int index) {
    final tool = layout.choices[index];
    final label = tool?.label ?? (page == null ? '+ More' : 'Back');
    final cost = tool == null
        ? ''
        : free || Rules.cost(tool.name) == 0 && tool != Tool.repair
        ? 'Free'
        : tool == Tool.repair
        ? '1–5 coins'
        : '${Rules.coins((Rules.cost(tool.name) * costScale).round())} coins'
              '${costScale < 1 && MaterialRules.label(MaterialRules.cost(tool)).isNotEmpty ? ' + ${MaterialRules.label(MaterialRules.cost(tool))}' : ''}';
    final active = index == highlighted;
    return MouseRegion(
      onEnter: (_) => onHover(index),
      onExit: (_) => onHover(null),
      child: Semantics(
        button: true,
        identifier: tool == null ? 'radial-more' : 'radial-${tool.name}',
        label: label,
        child: Tooltip(
          message: tool == null ? label : '$label · $cost',
          child: Material(
            color: active ? const Color(0xff475944) : const Color(0xff202a25),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => onSelect(index),
              child: ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (tool != null) BuildThumbnail(tool, art, size: 24),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 8,
                          color: Color(0xffeadfbd),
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
  }
}
