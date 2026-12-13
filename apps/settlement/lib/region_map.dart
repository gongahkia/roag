import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart' show Sprite, Vector2;
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'region.dart';
import 'model.dart';
import 'biome_art.dart';
import 'district_art.dart';
import 'civic_mandates_dialog.dart' show RegionalLetter;
import 'town_noticeboard.dart' show PendingNoticeBadge;
import 'world_banner.dart';

Rect _noticeBadgeRect(Offset point) =>
    Rect.fromCenter(center: point.translate(0, -27), width: 44, height: 20);

Rect _atlasInterior(Size size) => Rect.fromLTWH(
  size.width * .15,
  size.height * .16,
  size.width * .70,
  size.height * .68,
);

Offset _sitePoint(Offset point, Size size) {
  final interior = _atlasInterior(size);
  return Offset(
    interior.left + point.dx / 1000 * interior.width,
    interior.top + point.dy / 1000 * interior.height,
  );
}

String _placeName(SettlementRegion region, RegionalSite site) =>
    region.towns[site.id]?.name ??
    (region.charterDistricts.containsKey(site.id)
        ? region.charterTitle(site.id)
        : region.siteName(site));

Rect? placeMapLabel(Offset marker, Size label, Rect area, List<Rect> occupied) {
  if (label.width > area.width || label.height > area.height) return null;
  Rect candidate(double x, double y) => Rect.fromLTWH(
    x.clamp(area.left, area.right - label.width),
    y.clamp(area.top, area.bottom - label.height),
    label.width,
    label.height,
  );
  bool vacant(Rect candidate) =>
      !occupied.any((rect) => rect.overlaps(candidate.inflate(3)));
  final left = marker.dx - label.width / 2;
  final top = marker.dy - label.height / 2;
  for (var gap = 22.0; gap <= 66; gap += 22) {
    final choices = [
      candidate(left, marker.dy + gap),
      candidate(left, marker.dy - gap - label.height),
      candidate(marker.dx + gap, top),
      candidate(marker.dx - gap - label.width, top),
      candidate(marker.dx + gap, marker.dy + gap),
      candidate(marker.dx - gap - label.width, marker.dy + gap),
      candidate(marker.dx + gap, marker.dy - gap - label.height),
      candidate(marker.dx - gap - label.width, marker.dy - gap - label.height),
    ];
    for (final choice in choices) {
      if (vacant(choice)) return choice;
    }
  }
  Rect? nearest;
  var distance = double.infinity;
  for (var y = area.top; y < area.bottom; y += 8) {
    for (var x = area.left; x < area.right; x += 8) {
      final choice = candidate(x, y);
      final d = (choice.center - marker).distanceSquared;
      if (d < distance && vacant(choice)) {
        nearest = choice;
        distance = d;
      }
    }
  }
  return nearest;
}

class _MapLocations {
  _MapLocations(SettlementRegion region)
    : points = {
        for (final site in region.geography.sites)
          site.id: Offset(site.x.toDouble(), site.y.toDouble()),
      } {
    if (!region.connectedCharters) return;
    final land = region.surveyedLand;
    final placed = <String>{};
    Offset townCentre(String id) {
      final origin = land.origins[id]!;
      final world = region.towns[id]!.colony.world;
      return Offset(
        origin.x + world.baseWidth / 2,
        origin.y + world.baseHeight / 2,
      );
    }

    for (final id in land.origins.keys) {
      if (placed.contains(id)) continue;
      final group = land.group(id);
      placed.addAll(group);
      if (group.length == 1) continue;
      final locations = group.map(townCentre);
      final bounds = locations
          .map((p) => Rect.fromPoints(p, p))
          .reduce((a, b) => a.expandToInclude(b));
      final scale = math.min(
        4.0,
        850 / math.max(1, math.max(bounds.width, bounds.height)),
      );
      final chartCentre =
          group.map((id) => points[id]!).reduce((a, b) => a + b) /
          group.length.toDouble();
      final dx = bounds.width * scale / 2, dy = bounds.height * scale / 2;
      final centre = Offset(
        chartCentre.dx.clamp(50 + dx, 950 - dx),
        chartCentre.dy.clamp(50 + dy, 950 - dy),
      );
      for (final town in group) {
        points[town] = centre + (townCentre(town) - bounds.center) * scale;
      }
    }
    for (final entry in region.charterDistricts.entries) {
      final parcel = region.districtParcel(entry.key)!;
      final town = entry.value.$1, world = region.towns[town]!.colony.world;
      final delta = Offset(
        parcel.start + parcel.width / 2 - world.baseWidth / 2,
        parcel.top + parcel.height / 2 - world.baseHeight / 2,
      );
      final point = points[town]! + delta * 4;
      points[entry.key] = Offset(
        point.dx.clamp(0, 1000),
        point.dy.clamp(0, 1000),
      );
    }
  }

  final Map<String, Offset> points;
  Offset at(String id, Size size) => _sitePoint(points[id]!, size);
}

/// Routes use square chart tiles and a seed shared by trade and terrain lines.
List<Offset> chartedTrail(Offset from, Offset to, int seed, double tileSize) {
  Cell cell(Offset p) =>
      Cell((p.dx / tileSize).floor(), (p.dy / tileSize).floor());
  final start = cell(from), end = cell(to);
  final dx = end.x - start.x, dy = end.y - start.y;
  final distance = math.max(dx.abs(), dy.abs());
  final route = <Cell>[start];
  final bend = math.min(4, distance ~/ 6);
  final waypoints = [
    if (bend > 0)
      for (var step = 1; step <= 3; step++)
        Cell(
          start.x +
              (dx * step / 4).round() +
              (dy.abs() > dx.abs()
                  ? variation(seed, Cell(step, 1), 7326) % (2 * bend + 1) - bend
                  : 0),
          start.y +
              (dy * step / 4).round() +
              (dx.abs() >= dy.abs()
                  ? variation(seed, Cell(step, 1), 7326) % (2 * bend + 1) - bend
                  : 0),
        ),
    end,
  ];
  for (final target in waypoints) {
    final origin = route.last;
    while (route.last != target) {
      final at = route.last;
      final x = target.x - at.x, y = target.y - at.y;
      final xError = (x * (target.y - origin.y)).abs();
      final yError = (y * (target.x - origin.x)).abs();
      final across =
          y == 0 ||
          x != 0 &&
              (xError > yError ||
                  xError == yError && variation(seed, at, 7327).isEven);
      route.add(across ? Cell(at.x + x.sign, at.y) : Cell(at.x, at.y + y.sign));
    }
  }
  return [
    for (final c in route) Offset((c.x + .5) * tileSize, (c.y + .5) * tileSize),
  ];
}

class RegionMapDialog extends StatelessWidget {
  final SettlementRegion region;
  final Map<String, Sprite> art;
  final void Function(String) visit;
  final bool showWorldFiles, showProjects;
  final RegionalSite? revealedSite;

  const RegionMapDialog({
    super.key,
    required this.region,
    required this.art,
    required this.visit,
    this.showWorldFiles = false,
    this.showProjects = false,
    this.revealedSite,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(12),
      child: SizedBox(
        width: math.min(1120, size.width - 24),
        height: math.min(800, size.height - 24),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
              child: Row(
                children: [
                  const Expanded(child: Text('Regional map')),
                  if (showProjects)
                    TextButton(
                      onPressed: () =>
                          Navigator.pop(context, 'regional-projects'),
                      child: const Text('Projects'),
                    ),
                  IconButton(
                    tooltip: 'Back to settlement',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(child: _map(context)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Regional seed · ${region.geography.seedText}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Clipboard.setData(
                      ClipboardData(text: region.geography.seedText),
                    ),
                    child: const Text('Copy seed'),
                  ),
                  if (showWorldFiles)
                    TextButton(
                      onPressed: () => Navigator.pop(context, 'files'),
                      child: const Text('World files'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _map(BuildContext context) {
    final site = revealedSite;
    final map = RegionalMap(
      region: region,
      art: art,
      selected: site?.id ?? region.activeId,
      onSelect: (id) {
        Navigator.pop(context);
        visit(id);
      },
    );
    if (site == null) return map;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return ClipRect(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final places = _MapLocations(region);
          final from = places.at(region.activeId, size);
          final to = places.at(site.id, size);
          return Stack(
            fit: StackFit.expand,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: reduced ? Duration.zero : WorldBanner.duration,
                child: RepaintBoundary(child: map),
                builder: (context, progress, child) {
                  final travel = Curves.easeInOut.transform(
                    (progress / .62).clamp(0, 1),
                  );
                  final scale =
                      1 +
                      .62 *
                          (1 -
                              Curves.easeOut.transform(
                                ((progress - .64) / .36).clamp(0, 1),
                              ));
                  final target = Offset.lerp(from, to, travel)!;
                  final center = size.center(Offset.zero);
                  final limit = center * (scale - 1);
                  final desired = (center - target) * scale;
                  return Transform.translate(
                    offset: Offset(
                      desired.dx.clamp(-limit.dx, limit.dx),
                      desired.dy.clamp(-limit.dy, limit.dy),
                    ),
                    child: Transform.scale(scale: scale, child: child),
                  );
                },
              ),
              _AtlasUnlockBanner(region.siteName(site)),
            ],
          );
        },
      ),
    );
  }
}

class _AtlasUnlockBanner extends StatefulWidget {
  const _AtlasUnlockBanner(this.name);
  final String name;
  @override
  State<_AtlasUnlockBanner> createState() => _AtlasUnlockBannerState();
}

class _AtlasUnlockBannerState extends State<_AtlasUnlockBanner> {
  Timer? timer;
  @override
  void initState() {
    super.initState();
    timer = Timer(WorldBanner.duration, () => setState(() => timer = null));
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      timer == null ? const SizedBox.shrink() : WorldBanner.land(widget.name);
}

class RegionalMap extends StatelessWidget {
  final SettlementRegion region;
  final Map<String, Sprite> art;
  final String selected;
  final void Function(String) onSelect;
  const RegionalMap({
    super.key,
    required this.region,
    required this.art,
    required this.selected,
    required this.onSelect,
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final size = Size(c.maxWidth, c.maxHeight);
      final locations = _MapLocations(region);
      final pending = {
        for (final town in region.towns.values)
          town.siteId: RegionalLetter.pendingInbox(region, town),
      };
      return Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _RegionalPainter(
                region,
                art,
                selected,
                locations,
                pending,
              ),
            ),
          ),
          for (final site in region.geography.sites.where(
            (s) =>
                region.towns.containsKey(s.id) ||
                region.charterDistricts.containsKey(s.id),
          ))
            Positioned(
              left: locations.at(site.id, size).dx - 22,
              top: locations.at(site.id, size).dy - 22,
              width: 44,
              height: 44,
              child: Semantics(
                identifier: 'regional-${site.id}',
                button: true,
                selected: site.id == selected,
                label: _placeName(region, site),
                hint: (pending[site.id] ?? 0) > 0
                    ? '${pending[site.id]} pending'
                    : null,
                child: Tooltip(
                  excludeFromSemantics: true,
                  message: _placeName(region, site),
                  child: InkWell(
                    onTap: () => onSelect(site.id),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          for (final entry in pending.entries)
            if (entry.value > 0)
              Positioned.fromRect(
                rect: _noticeBadgeRect(locations.at(entry.key, size)),
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: Center(child: PendingNoticeBadge(entry.value)),
                  ),
                ),
              ),
          const Positioned(
            left: 12,
            top: 12,
            child: Text(
              'Select a town or district to visit',
              style: TextStyle(fontSize: 10, color: Color(0xffa4b39d)),
            ),
          ),
        ],
      );
    },
  );
}

class _RegionalPainter extends CustomPainter {
  final SettlementRegion region;
  final Map<String, Sprite> art;
  final String selected;
  final _MapLocations locations;
  final Map<String, int> pending;
  _RegionalPainter(
    this.region,
    this.art,
    this.selected,
    this.locations,
    this.pending,
  );
  Offset at(RegionalSite site, Size size) => locations.at(site.id, size);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size, doAntiAlias: false);
    drawAtlas(canvas, size);
    // coarse illustrations describe known sites, never their unseen concrete lots.
    for (final site in region.geography.sites.where(
      (s) => region.discovered.contains(s.id),
    )) {
      final centre = at(site, size);
      for (var dy = -2; dy <= 2; dy++) {
        for (var dx = -3; dx <= 3; dx++) {
          if (dx.abs() + dy.abs() > 4 ||
              dx == 0 && dy == 0 ||
              variation(
                        seedNumber(region.geography.seedText),
                        Cell(site.x + dx, site.y + dy),
                        7103,
                      ) %
                      3 ==
                  0) {
            continue;
          }
          final frame = BiomeArt.overview(
            site.environment,
            variation(
              seedNumber(region.geography.seedText),
              Cell(site.x + dx, site.y + dy),
              7104,
            ),
          );
          art[frame]?.render(
            canvas,
            position: Vector2(centre.dx + dx * 18 - 8, centre.dy + dy * 18 - 8),
            size: Vector2.all(12),
            overridePaint: Paint()
              ..filterQuality = FilterQuality.none
              ..colorFilter = ColorFilter.mode(
                frame == 'water'
                    ? const Color(0x8862878b)
                    : const Color(0x886b8660),
                BlendMode.srcIn,
              ),
          );
        }
      }
    }
    final tile = (math.min(size.width, size.height) / 130)
        .floorToDouble()
        .clamp(3.0, 6.0);
    final seed = seedNumber(region.geography.seedText);
    final paths = <(String, String), List<Offset>>{};
    List<Offset> trail(String a, String b) {
      final (from, to) = a.compareTo(b) <= 0 ? (a, b) : (b, a);
      return paths.putIfAbsent((from, to), () {
        final aPoint = locations.points[from]!, bPoint = locations.points[to]!;
        return chartedTrail(
          locations.at(from, size),
          locations.at(to, size),
          variation(
            seed,
            Cell(
              aPoint.dx.round() + bPoint.dy.round(),
              aPoint.dy.round() + bPoint.dx.round(),
            ),
            7325,
          ),
          tile,
        );
      });
    }

    final routePaint = Paint()..isAntiAlias = false;
    void route(String a, String b, Color color, double width) {
      routePaint.color = color;
      for (final point in trail(a, b)) {
        canvas.drawRect(
          Rect.fromCenter(center: point, width: width, height: width),
          routePaint,
        );
      }
    }

    final closed = region.closedConnections;
    for (final edge in region.geography.connections.where(
      (e) => region.discovered.contains(e.a) && region.discovered.contains(e.b),
    )) {
      route(
        edge.a,
        edge.b,
        closed.contains(edge.id)
            ? const Color(0xffbb826c)
            : edge.terrain == 'sea'
            ? const Color(0xff75b5bd)
            : const Color(0xff738262),
        tile,
      );
    }
    for (final district in region.charterDistricts.entries) {
      route(district.value.$1, district.key, const Color(0xffd7be81), tile);
    }
    if (region.connectedCharters) {
      for (final entry in region.surveyedLand.neighbours.entries) {
        for (final other in entry.value.where(
          (id) => entry.key.compareTo(id) < 0,
        )) {
          route(entry.key, other, const Color(0xffa9cf8c), tile);
        }
      }
    }
    for (final trade in region.tradeRoutes.values.where((r) => r.enabled)) {
      final path = region.freightPath(trade.a, trade.b, open: false);
      if (path == null) continue;
      var current = trade.a;
      for (final id in path) {
        final edge = region.geography.connections.firstWhere((e) => e.id == id),
            next = edge.other(current);
        route(current, next, const Color(0xffdbc18b), tile / 2);
        current = next;
      }
    }
    for (final site in region.geography.sites.where(
      (s) => region.discovered.contains(s.id),
    )) {
      final point = at(site, size),
          town = region.towns[site.id],
          district = region.charterDistricts.containsKey(site.id);
      canvas.drawRect(
        Rect.fromCenter(center: point, width: 30, height: 30),
        Paint()
          ..color = site.id == selected
              ? const Color(0xff536448)
              : const Color(0xff2a3e30),
      );
      if (site.id == selected) {
        canvas.drawRect(
          Rect.fromCenter(center: point, width: 32, height: 32),
          Paint()
            ..color = const Color(0xffe0c78b)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..isAntiAlias = false,
        );
      }
      final frame = district
          ? 'town-silhouette'
          : town != null
          ? region.journeyVersion > 0 &&
                    (site.environment == EnvironmentPreset.wetlands ||
                        site.environment == EnvironmentPreset.highlands)
                ? DistrictArt.overview[region.geography.sites.indexOf(site) %
                      DistrictArt.overview.length]
                : town.stage.index >= DevelopmentStage.town.index
                ? 'town-silhouette'
                : 'cottage0'
          : switch (site.environment) {
              EnvironmentPreset.sunlands => 'atlas-desert',
              EnvironmentPreset.emberlands => 'atlas-volcano',
              EnvironmentPreset.tidalIsles => 'water',
              EnvironmentPreset.pineUplands ||
              EnvironmentPreset.tundra => 'spruce',
              EnvironmentPreset.woodlands ||
              EnvironmentPreset.deepForest => 'oak',
              EnvironmentPreset.caverns ||
              EnvironmentPreset.highlands ||
              EnvironmentPreset.frontier => 'boulder',
              EnvironmentPreset.saltCoast ||
              EnvironmentPreset.river ||
              EnvironmentPreset.wetlands => 'water',
              _ => 'vegetables',
            };
      art[frame]?.render(
        canvas,
        position: Vector2(point.dx - 12, point.dy - 12),
        size: Vector2.all(24),
        overridePaint: Paint()
          ..filterQuality = FilterQuality.none
          ..colorFilter = ColorFilter.mode(
            town != null ? const Color(0xffd4ba85) : const Color(0xff94b287),
            BlendMode.srcIn,
          ),
      );
    }
    for (final s in region.shipments.values.where((s) => !s.terminal)) {
      var point = at(region.geography.site(s.node), size);
      if (s.state == ShipmentState.transit && s.leg < s.path.length) {
        final edge = region.geography.connections.firstWhere(
          (e) => e.id == s.path[s.leg],
        );
        final next = edge.other(s.node);
        final trailPoints = trail(s.node, next);
        final progress = (s.progress / edge.seconds).clamp(0.0, 1.0);
        final offset =
            (s.node.compareTo(next) <= 0 ? progress : 1 - progress) *
            (trailPoints.length - 1);
        point = Offset.lerp(
          trailPoints[offset.floor()],
          trailPoints[offset.ceil()],
          offset % 1,
        )!;
      }
      art[s.maritime ? 'sailing-ship' : 'merchant']?.render(
        canvas,
        position: Vector2(point.dx - 6, point.dy - 15),
        size: Vector2.all(12),
        overridePaint: Paint()
          ..filterQuality = FilterQuality.none
          ..colorFilter = const ColorFilter.mode(
            Color(0xffefda9e),
            BlendMode.srcIn,
          ),
      );
    }
    drawNames(canvas, size);
    canvas.restore();
  }

  void drawNames(Canvas canvas, Size size) {
    final sites = region.geography.sites
        .where((site) => region.discovered.contains(site.id))
        .toList();
    int priority(RegionalSite site) => site.id == selected
        ? 0
        : region.towns.containsKey(site.id)
        ? 1
        : region.charterDistricts.containsKey(site.id)
        ? 2
        : 3;
    sites.sort((a, b) {
      final result = priority(a).compareTo(priority(b));
      return result == 0 ? a.id.compareTo(b.id) : result;
    });
    final occupied = [
      for (final site in sites)
        Rect.fromCenter(center: at(site, size), width: 34, height: 34),
      for (final site in sites)
        if ((pending[site.id] ?? 0) > 0) _noticeBadgeRect(at(site, size)),
    ];
    final area = Rect.fromLTRB(6, 28, size.width - 6, size.height - 6);
    final plaques = <(Rect, Offset, TextPainter, bool)>[];
    for (final site in sites) {
      final active = site.id == selected;
      final text = TextPainter(
        text: TextSpan(
          text: _placeName(region, site),
          style: TextStyle(
            fontFamily: 'BigBlue',
            fontSize: active
                ? 12
                : size.width < 420
                ? 10
                : 11,
            height: 1.25,
            color: active ? const Color(0xfff5dba1) : const Color(0xfff0efdd),
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: math.min(220, size.width * .47));
      final point = at(site, size);
      final plaque = placeMapLabel(
        point,
        Size(text.width + 10, text.height + 6),
        area,
        occupied,
      );
      if (plaque == null) {
        text.dispose();
        continue;
      }
      occupied.add(plaque);
      plaques.add((plaque, point, text, active));
    }
    final leader = Paint()
      ..color = const Color(0xffa9b7a0)
      ..strokeWidth = 1;
    for (final (rect, point, _, _) in plaques) {
      final edge = Offset(
        point.dx.clamp(rect.left, rect.right),
        point.dy.clamp(rect.top, rect.bottom),
      );
      final length = (edge - point).distance;
      if (length > 28) {
        canvas.drawLine(point + (edge - point) * (18 / length), edge, leader);
      }
    }
    final background = Paint();
    for (final (rect, _, text, active) in plaques) {
      background.color = active
          ? const Color(0xff333627)
          : const Color(0xf21a2620);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        background,
      );
      text.paint(
        canvas,
        Offset((rect.left + 5).roundToDouble(), (rect.top + 3).roundToDouble()),
      );
      text.dispose();
    }
  }

  void drawAtlas(Canvas canvas, Size size) {
    const columns = 66, rows = 48;
    final w = size.width / columns, h = size.height / rows;
    final interior = _atlasInterior(size);
    final seed = seedNumber(region.geography.seedText);
    final sites = region.geography.sites
        .where(
          (s) =>
              s.environment != EnvironmentPreset.caverns &&
              s.id != RegionalCommerce.offshoreSite,
        )
        .toList();
    final paint = Paint()..isAntiAlias = false;
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < columns; x++) {
        final u = ((x + .5) * w - interior.left) * 1000 / interior.width;
        final v = ((y + .5) * h - interior.top) * 1000 / interior.height;
        RegionalSite? nearest;
        var distance = double.infinity;
        for (final site in sites) {
          final point = locations.points[site.id]!;
          final dx = point.dx - u, dy = point.dy - v;
          final d = dx * dx + dy * dy;
          if (d < distance) {
            distance = d;
            nearest = site;
          }
        }
        final edgeNoise =
            (math.sin(u / 71 + seed % 17) + math.sin(v / 53 + seed % 23)) *
            3800;
        final sea = distance + edgeNoise > 30000;
        final colour = sea
            ? const Color(0xff203949)
            : switch (nearest?.environment) {
                EnvironmentPreset.woodlands ||
                EnvironmentPreset.deepForest => const Color(0xff3e5946),
                EnvironmentPreset.highlands ||
                EnvironmentPreset.pineUplands ||
                EnvironmentPreset.frontier => const Color(0xff5a5f53),
                EnvironmentPreset.river ||
                EnvironmentPreset.wetlands => const Color(0xff446159),
                EnvironmentPreset.saltCoast ||
                EnvironmentPreset.tidalIsles => const Color(0xff6f6b4e),
                EnvironmentPreset.sunlands ||
                EnvironmentPreset.paintedBadlands => const Color(0xff7b644b),
                _ => const Color(0xff4c6348),
              };
        final shade = variation(seed, Cell(x, y), 7101) % 9;
        paint.color = Color.lerp(colour, const Color(0xffa29d78), shade / 130)!;
        canvas.drawRect(
          Rect.fromLTRB(
            (x * w).floorToDouble(),
            (y * h).floorToDouble(),
            ((x + 1) * w).floorToDouble(),
            ((y + 1) * h).floorToDouble(),
          ),
          paint,
        );
        if (!sea && nearest != null && shade == 2) {
          final sprite = BiomeArt.overview(
            nearest.environment,
            variation(seed, Cell(x, y), 7107),
          );
          art[sprite]?.render(
            canvas,
            position: Vector2(x * w, y * h),
            size: Vector2.all(math.min(w, h)),
            overridePaint: Paint()
              ..filterQuality = FilterQuality.none
              ..colorFilter = const ColorFilter.mode(
                Color(0x6447533e),
                BlendMode.srcIn,
              ),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RegionalPainter old) =>
      !identical(old.region, region) ||
      !identical(old.art, art) ||
      !mapEquals(old.pending, pending) ||
      old.selected != selected;
}
