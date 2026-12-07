import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart' show Sprite;
import 'package:material_ui/material_ui.dart' hide Text;

import 'build_thumbnail.dart';
import 'coin_text.dart' show Text;
import 'discovery_dialog.dart' show CoinCelebration;
import 'model.dart' show Tool;
import 'region.dart';
import 'room_layout.dart';
import 'rules.dart';
import 'technology.dart';
import 'technology_graph_layout.dart';

const _ink = Color(0xff151f1b);
const _paper = Color(0xff1e2b25);
const _line = Color(0xff3d5145);
const _gold = Color(0xffe5cb8c);
const _green = Color(0xffb6d199);
const _muted = Color(0xffa9b8aa);
const _unlearned = Color(0xff849187);

class KnowledgeDialog extends StatefulWidget {
  const KnowledgeDialog(
    this.region,
    this.art,
    this.onResearch, {
    this.onSignetChanged,
    super.key,
  });

  final SettlementRegion region;
  final Map<String, Sprite> art;
  final bool Function(Technology node) onResearch;
  final VoidCallback? onSignetChanged;

  @override
  State<KnowledgeDialog> createState() => _KnowledgeDialogState();
}

class _KnowledgeDialogState extends State<KnowledgeDialog> {
  Technology selected = Technology.founding;
  String? feedback;
  Timer? celebration;
  int celebrationId = 0;

  @override
  void dispose() {
    celebration?.cancel();
    super.dispose();
  }

  void _research() {
    if (!widget.onResearch(selected)) {
      setState(() => feedback = region.technologyIssue(selected));
      return;
    }
    celebration?.cancel();
    setState(() {
      feedback = '${selected.label} learned.';
      celebrationId++;
      celebration = Timer(CoinCelebration.duration, () {
        if (mounted) setState(() => celebration = null);
      });
    });
  }

  SettlementRegion get region => widget.region;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final width = math.min(1190.0, screen.width - 16);
    final wide = width >= 1040;
    final treasury = Rules.coins(region.active.colony.session.money);
    final graph = _TechnologyGraph(
      region: region,
      art: widget.art,
      selected: selected,
      onSelect: (node) => setState(() {
        selected = node;
        feedback = null;
      }),
    );
    final details = _details();
    return Dialog(
      backgroundColor: _paper,
      insetPadding: const EdgeInsets.all(8),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: _line),
      ),
      child: SizedBox(
        width: width,
        height: math.min(756.0, screen.height - 16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Tech tree',
                          style: TextStyle(fontSize: 17, color: _gold),
                        ),
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: width * .5),
                        child: Text(
                          region.freeBuild
                              ? 'Creative · No research cost'
                              : '${region.active.name} · $treasury coins',
                          style: const TextStyle(fontSize: 11, color: _gold),
                          textAlign: TextAlign.end,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Back to town',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, size: 20),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: graph),
                            SizedBox(width: 271, child: details),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: graph),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: math.min(234, screen.height * .32),
                              ),
                              child: details,
                            ),
                          ],
                        ),
                ),
                if (region.pendingDiscovery != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.pop(context, 'discoveries'),
                      child: const Text('Read seasonal letters'),
                    ),
                  ),
              ],
            ),
            if (celebration != null)
              IgnorePointer(
                child: Semantics(
                  identifier: 'research-coin-celebration',
                  container: true,
                  label: 'Research completed',
                  child: CoinCelebration(
                    lane: 72,
                    key: ValueKey(celebrationId),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _details() {
    final learned = region.hasTechnology(selected);
    final issue = region.technologyIssue(selected);
    final price = region.technologyPrice(selected) ~/ 1000;
    final tools = region.technologyTools(selected);
    final buildable = tools.where(region.toolAvailable).toList();
    final unlocks = tools.where((tool) => !buildable.contains(tool));
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(
          left: BorderSide(color: _line),
          top: BorderSide(color: _line),
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _ResearchEmblem(selected, widget.art, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    selected.label,
                    style: const TextStyle(
                      fontSize: 15,
                      color: _gold,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            if (selected.requires.isNotEmpty &&
                selected.requires.every(region.hasTechnology))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Follows ${selected.requires.map((node) => node.label).join(' and ')}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: _muted,
                    height: 1.4,
                  ),
                ),
              ),
            if (learned)
              Semantics(
                liveRegion: feedback != null,
                child: Text(
                  feedback ?? 'Learned',
                  style: const TextStyle(fontSize: 11, color: _green),
                ),
              )
            else ...[
              FilledButton(
                key: const ValueKey('purchase-technology'),
                onPressed: issue == null ? _research : null,
                child: Text(
                  price == 0 ? 'Learn' : 'Research · $price coins',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
              if (issue != null)
                Text(
                  issue,
                  style: const TextStyle(
                    fontSize: 10,
                    color: _muted,
                    height: 1.4,
                  ),
                ),
            ],
            if (!learned && feedback != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  feedback!,
                  style: const TextStyle(fontSize: 10, color: _muted),
                ),
              ),
            if (selected.effect.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  selected.effect,
                  style: const TextStyle(fontSize: 11, height: 1.45),
                ),
              ),
            if (learned && selected.signetSprite != null) _signetControls(),
            if (unlocks.isNotEmpty) _tools('Unlocks', unlocks),
            if (buildable.isNotEmpty) _tools('Available to build', buildable),
            if (selected.furnishings.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Furnishing plans',
                style: TextStyle(fontSize: 11, color: _gold),
              ),
              for (final id in selected.furnishings)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${RoomArt.byId[id]!.label} · ${RoomArt.byId[id]!.workshop.label}',
                    style: const TextStyle(fontSize: 10, height: 1.4),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _signetControls() {
    final displayed = region.active.signet;
    final replacing = displayed == selected;
    final target = replacing ? null : selected;
    final issue = region.signetIssue(target);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            displayed == null
                ? 'No signet displayed in ${region.active.name}.'
                : '${region.active.name} displays the ${displayed.label}.',
            style: const TextStyle(fontSize: 10, height: 1.4, color: _green),
          ),
          const SizedBox(height: 6),
          FilledButton(
            onPressed: issue == null
                ? () {
                    if (region.displaySignet(target)) {
                      widget.onSignetChanged?.call();
                      setState(() {});
                    }
                  }
                : null,
            child: Text(replacing ? 'Put away signet' : 'Display in town'),
          ),
          Text(
            issue ??
                (region.freeBuild
                    ? 'One signet per town.'
                    : 'One signet per town. Change once each game day.'),
            style: const TextStyle(fontSize: 10, height: 1.4, color: _muted),
          ),
        ],
      ),
    );
  }

  Widget _tools(String label, Iterable<Tool> tools) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: _gold)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final tool in tools)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  BuildThumbnail(tool, widget.art, size: 18),
                  const SizedBox(width: 4),
                  Text(tool.label, style: const TextStyle(fontSize: 9)),
                ],
              ),
          ],
        ),
      ],
    ),
  );
}

final _layout = TechnologyGraphLayout();
const _branchColors = {
  Technology.homesteads: Color(0xffd89f83),
  Technology.husbandry: Color(0xffa5c98d),
  Technology.roads: Color(0xff8ec7c0),
  Technology.craft: Color(0xffe0bb77),
  Technology.records: Color(0xffc0add9),
};

class _TechnologyGraph extends StatefulWidget {
  const _TechnologyGraph({
    required this.region,
    required this.art,
    required this.selected,
    required this.onSelect,
  });

  final SettlementRegion region;
  final Map<String, Sprite> art;
  final Technology selected;
  final ValueChanged<Technology> onSelect;

  @override
  State<_TechnologyGraph> createState() => _TechnologyGraphState();
}

class _TechnologyGraphState extends State<_TechnologyGraph> {
  final _view = TransformationController();
  bool _positioned = false;

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  double _fit(Size area) => math
      .min(
        (area.width - 16) / _layout.size.width,
        (area.height - 16) / _layout.size.height,
      )
      .clamp(.06, 1.0);

  double _minScale(Size area) => math.min(.23, _fit(area));

  void _frame(Size area, {required bool overview}) {
    final scale = overview
        ? _fit(area)
        : (area.shortestSide / 520).clamp(.58, .90);
    final start = area.center(Offset.zero) - _layout.hub * scale;
    _view.value = Matrix4.identity()
      ..translateByDouble(start.dx, start.dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  void _zoom(Size area, double factor) {
    final old = _view.value.entry(0, 0);
    final scale = (old * factor).clamp(_minScale(area), 1.5);
    final centre = area.center(Offset.zero);
    final anchor = _view.toScene(centre);
    double clamp(double offset, double available, double content) {
      final span = content * scale;
      return span <= available
          ? (available - span) / 2
          : offset.clamp(available - span, 0.0);
    }

    _view.value = Matrix4.identity()
      ..translateByDouble(
        clamp(centre.dx - anchor.dx * scale, area.width, _layout.size.width),
        clamp(centre.dy - anchor.dy * scale, area.height, _layout.size.height),
        0,
        1,
      )
      ..scaleByDouble(scale, scale, 1, 1);
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: _ink,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        if (!_positioned) {
          _positioned = true;
          _frame(area, overview: false);
        }
        return Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                transformationController: _view,
                constrained: false,
                minScale: _minScale(area),
                maxScale: 1.5,
                boundaryMargin: const EdgeInsets.all(72),
                child: SizedBox.fromSize(
                  size: _layout.size,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: _Branches({
                              for (final node in Technology.values)
                                if (widget.region.hasTechnology(node)) node,
                            }, widget.selected),
                          ),
                        ),
                      ),
                      for (final node in Technology.values)
                        Positioned.fromRect(
                          rect: _layout.rects[node]!,
                          child: _TechnologyNode(
                            node: node,
                            art: widget.art,
                            learned: widget.region.hasTechnology(node),
                            issue: widget.region.technologyIssue(node),
                            selected: widget.selected == node,
                            undiscovered:
                                !widget.region.hasTechnology(node) &&
                                widget.region.technologyPrerequisite(node) !=
                                    null,
                            price: widget.region.technologyPrice(node) ~/ 1000,
                            onTap: () => widget.onSelect(node),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 8,
              bottom: 8,
              child: Material(
                color: _paper,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: const BorderSide(color: _line),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Zoom out',
                      onPressed: () => _zoom(area, .8),
                      icon: const Icon(Icons.remove, size: 17),
                    ),
                    IconButton(
                      tooltip: 'Center on Founding',
                      onPressed: () => _frame(area, overview: false),
                      icon: const Icon(Icons.center_focus_strong, size: 17),
                    ),
                    IconButton(
                      tooltip: 'Fit tech tree',
                      onPressed: () => _frame(area, overview: true),
                      icon: const Icon(Icons.fit_screen, size: 17),
                    ),
                    IconButton(
                      tooltip: 'Zoom in',
                      onPressed: () => _zoom(area, 1.25),
                      icon: const Icon(Icons.add, size: 17),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _ResearchEmblem extends StatelessWidget {
  const _ResearchEmblem(this.node, this.art, {required this.size});
  final Technology node;
  final Map<String, Sprite> art;
  final double size;

  @override
  Widget build(BuildContext context) => switch (node.signetSprite) {
    final sprite? => Image.asset(
      'assets/images/$sprite.png',
      width: size,
      height: size,
      filterQuality: FilterQuality.none,
      excludeFromSemantics: true,
    ),
    null => BuildThumbnail(node.emblem, art, size: size),
  };
}

class _TechnologyNode extends StatelessWidget {
  const _TechnologyNode({
    required this.node,
    required this.art,
    required this.learned,
    required this.issue,
    required this.selected,
    required this.undiscovered,
    required this.price,
    required this.onTap,
  });

  final Technology node;
  final Map<String, Sprite> art;
  final bool learned, selected, undiscovered;
  final int price;
  final String? issue;
  final VoidCallback onTap;

  String get _label {
    final label = node.label;
    if (label.length < 13) return label;
    final spaces = RegExp(' ').allMatches(label);
    if (spaces.isEmpty) return label;
    final middle = label.length / 2;
    final split = spaces
        .map((match) => match.start)
        .reduce((a, b) => (a - middle).abs() <= (b - middle).abs() ? a : b);
    return label.replaceRange(split, split + 1, '\n');
  }

  @override
  Widget build(BuildContext context) {
    final accent = learned
        ? _green
        : undiscovered
        ? _unlearned
        : issue == null
        ? _gold
        : _muted;
    final branch = _branchColors[_layout.roots[node]] ?? _gold;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(
        node == Technology.founding ? 17 : 10,
      ),
      side: BorderSide(
        color: selected
            ? _gold
            : learned || issue == null
            ? accent
            : _line,
        width: selected ? 2 : 1,
      ),
    );
    return Semantics(
      identifier: node.id,
      button: true,
      selected: selected,
      child: Material(
        color: learned
            ? const Color(0xff304330)
            : issue == null
            ? Color.lerp(_ink, branch, .16)
            : undiscovered
            ? const Color(0xff18241e)
            : _paper,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Opacity(
                      opacity: undiscovered ? .38 : 1,
                      child: Container(
                        width: 33,
                        height: 33,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _ink,
                          border: Border.all(
                            color: branch.withValues(alpha: .85),
                          ),
                        ),
                        child: _ResearchEmblem(node, art, size: 24),
                      ),
                    ),
                    if (learned || issue != null)
                      Positioned(
                        right: -3,
                        bottom: -2,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            color: _ink,
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Icon(
                              learned ? Icons.check : Icons.lock_outline,
                              size: 10,
                              color: accent,
                              semanticLabel: learned ? 'Learned' : 'Locked',
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _label,
                          semanticsLabel: node.label,
                          style: TextStyle(
                            fontSize: 11,
                            color: accent,
                            height: 1.15,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (!learned)
                        Text(
                          price == 0
                              ? (issue == null ? 'Ready' : 'Locked')
                              : '$price coins',
                          style: TextStyle(fontSize: 9, color: accent),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Branches extends CustomPainter {
  const _Branches(this.learned, this.selected);

  final Set<Technology> learned;
  final Technology selected;

  static Offset edge(Rect rect, Offset toward) {
    final direction = toward - rect.center;
    final dx = direction.dx.abs() / (rect.width / 2);
    final dy = direction.dy.abs() / (rect.height / 2);
    return rect.center + direction / math.max(dx, dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.stroke;
    paint.color = const Color(0xff23302a);
    paint.strokeWidth = 1;
    for (var ring = 1; ring <= 6; ring++) {
      canvas.drawCircle(_layout.hub, ring * 180.0, paint);
    }
    paint.strokeCap = StrokeCap.round;
    for (final node in Technology.values) {
      final inBox = _layout.rects[node]!;
      for (final parent in node.requires) {
        final outBox = _layout.rects[parent]!;
        final start = edge(outBox, inBox.center);
        final end = edge(inBox, outBox.center);
        final primary = parent == node.requires.first;
        final focused = node == selected || parent == selected;
        final branch = _branchColors[_layout.roots[node]] ?? _green;
        final inherited = learned.contains(parent);
        paint.color = primary
            ? branch.withValues(alpha: focused || inherited ? .92 : .54)
            : _muted.withValues(alpha: focused ? .74 : .15);
        paint.strokeWidth = focused
            ? 2.5
            : primary
            ? 1.8
            : 1.3;
        final delta = end - start;
        final arrive = (inBox.center - _layout.hub).direction;
        final leave = parent == Technology.founding
            ? arrive
            : (outBox.center - _layout.hub).direction;
        final control = delta.distance * .36;
        final a = primary
            ? start + Offset.fromDirection(leave, control)
            : start + delta * .31;
        final b = primary
            ? end - Offset.fromDirection(arrive, control)
            : end - delta * .31;
        final path = Path()
          ..moveTo(start.dx, start.dy)
          ..cubicTo(a.dx, a.dy, b.dx, b.dy, end.dx, end.dy);
        if (primary) {
          canvas.drawPath(path, paint);
        } else {
          for (final metric in path.computeMetrics()) {
            for (var step = 0.0; step < metric.length; step += 11) {
              canvas.drawPath(
                metric.extractPath(step, math.min(step + 5, metric.length)),
                paint,
              );
            }
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_Branches old) =>
      old.selected != selected ||
      old.learned.length != learned.length ||
      !learned.containsAll(old.learned);
}
