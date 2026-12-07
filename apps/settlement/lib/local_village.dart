import 'model.dart';
import 'resident_identity.dart';
import 'rules.dart';

class LocalVillage {
  String name;
  final String layout;
  final int orientation;
  final Cell origin, root;
  final List<String> homes;
  final List<Cell> growthPlots;
  double nextGrowthAt;
  bool managed;
  LocalVillage(
    this.name,
    this.layout,
    this.orientation,
    this.origin,
    this.root,
    this.homes,
    this.growthPlots, {
    this.nextGrowthAt = 0,
    this.managed = false,
  });
  bool contains(Cell cell) =>
      cell.x >= origin.x &&
      cell.x < origin.x + 11 &&
      cell.y >= origin.y &&
      cell.y < origin.y + 11;
  Map<String, Object> toJson() => {
    'version': 1,
    'name': name,
    'layout': layout,
    'orientation': orientation,
    'origin': [origin.x, origin.y],
    'root': [root.x, root.y],
    'homes': homes,
    'growthPlots': [
      for (final cell in growthPlots) [cell.x, cell.y],
    ],
    'nextGrowthAt': nextGrowthAt,
    'managed': managed,
  };
  static LocalVillage decode(
    dynamic raw,
    Landscape world,
    LandParcel parcel,
    double clock,
  ) {
    Never bad() => throw const FormatException('Invalid local village.');
    if (raw is! Map ||
        raw['version'] != 1 ||
        raw['name'] is! String ||
        (raw['name'] as String).isEmpty ||
        raw['name'].length > 32 ||
        (raw['name'] as String).runes.any((r) => r < 32 || r == 127) ||
        !VillagePlan.layouts.containsKey(raw['layout']) ||
        raw['orientation'] is! int ||
        raw['orientation'] < 0 ||
        raw['orientation'] > 7 ||
        raw['managed'] is! bool ||
        raw['homes'] is! List ||
        raw['homes'].length < 4 ||
        raw['homes'].length > 6 ||
        raw['homes'].any(
          (id) => id is! String || !RegExp(r'^home-[1-9][0-9]*$').hasMatch(id),
        ) ||
        raw['homes'].toSet().length != raw['homes'].length ||
        raw['growthPlots'] is! List ||
        raw['growthPlots'].length > 2 ||
        raw['nextGrowthAt'] is! num ||
        !raw['nextGrowthAt'].isFinite ||
        raw['nextGrowthAt'] < 0 ||
        raw['nextGrowthAt'] > clock + Rules.day + .001) {
      bad();
    }
    Cell cell(dynamic value) {
      if (value is! List || value.length != 2 || value.any((n) => n is! int)) {
        bad();
      }
      final result = Cell(value[0], value[1]);
      if (!parcel.contains(result.x, result.y)) bad();
      return result;
    }

    if ((raw['homes'] as List).any(
      (id) => int.parse((id as String).substring(5)) >= world.nextCottageId,
    )) {
      bad();
    }
    final origin = cell(raw['origin']), root = cell(raw['root']);
    if (!parcel.contains(origin.x + 10, origin.y + 10) ||
        !world.villageRoots.contains(root)) {
      bad();
    }
    final village = LocalVillage(
      raw['name'],
      raw['layout'],
      raw['orientation'],
      origin,
      root,
      List<String>.from(raw['homes']),
      [for (final value in raw['growthPlots']) cell(value)],
      nextGrowthAt: (raw['nextGrowthAt'] as num).toDouble(),
      managed: raw['managed'],
    );
    if (!village.contains(root) ||
        village.growthPlots.any((c) => !village.contains(c)) ||
        village.growthPlots.toSet().length != village.growthPlots.length) {
      bad();
    }
    return village;
  }
}

class VillagePlan {
  final LocalVillage village;
  final Map<Cell, Lot> patch;
  final int counter;
  VillagePlan(this.village, this.patch, this.counter);
  static const layouts = <String, List<List<Cell>>>{
    'Meandering lane': [
      [Cell(1, 6), Cell(4, 6), Cell(4, 3), Cell(8, 3), Cell(8, 8)],
    ],
    'Crescent green': [
      [
        Cell(2, 2),
        Cell(2, 6),
        Cell(3, 6),
        Cell(3, 8),
        Cell(7, 8),
        Cell(7, 6),
        Cell(8, 6),
        Cell(8, 2),
      ],
    ],
    'Forked lanes': [
      [Cell(2, 5), Cell(8, 5)],
      [Cell(5, 5), Cell(5, 2)],
      [Cell(5, 5), Cell(6, 5), Cell(6, 8)],
    ],
    'Courtyard loop': [
      [
        Cell(3, 3),
        Cell(7, 3),
        Cell(7, 6),
        Cell(6, 6),
        Cell(6, 8),
        Cell(3, 8),
        Cell(3, 3),
      ],
    ],
    'Staggered lane': [
      [Cell(2, 2), Cell(2, 5), Cell(4, 5), Cell(4, 8), Cell(8, 8)],
    ],
    'Offset crossroads': [
      [Cell(1, 5), Cell(4, 5), Cell(4, 2), Cell(7, 2), Cell(7, 7), Cell(9, 7)],
    ],
    'Twin greens': [
      [Cell(2, 3), Cell(5, 3), Cell(5, 5), Cell(8, 5), Cell(8, 8)],
    ],
    'Crooked ribbon': [
      [Cell(2, 1), Cell(2, 4), Cell(4, 4), Cell(4, 6), Cell(7, 6), Cell(7, 9)],
    ],
  };
  static int hash(int seed, Cell cell, int salt) =>
      (variation(seed, cell, salt) * 48271) % 2147483647;
  static Cell transform(Cell cell, int orientation) {
    var x = orientation >= 4 ? 10 - cell.x : cell.x, y = cell.y;
    for (var i = 0; i < orientation % 4; i++) {
      final old = x;
      x = 10 - y;
      y = old;
    }
    return Cell(x, y);
  }

  static Set<Cell> roads(String layout, int orientation) {
    final result = <Cell>{};
    for (final lane in layouts[layout]!) {
      for (var i = 1; i < lane.length; i++) {
        var x = lane[i - 1].x, y = lane[i - 1].y;
        result.add(transform(Cell(x, y), orientation));
        while (x != lane[i].x || y != lane[i].y) {
          x += (lane[i].x - x).sign;
          y += (lane[i].y - y).sign;
          result.add(transform(Cell(x, y), orientation));
        }
      }
    }
    return result;
  }

  static VillagePlan? generate(
    Landscape world,
    LandParcel area,
    List<Lot> terrain, {
    bool existing = false,
    Set<Cell> avoid = const {},
    String? layout,
    bool variedNames = false,
  }) {
    final saltCell = Cell(area.start, area.top), seed = world.seed;
    final chosen =
        layout ??
        layouts.keys.elementAt(hash(seed, saltCell, 10037) % layouts.length);
    final orientation = hash(seed, saltCell, 10039) % 8;
    final paths = roads(chosen, orientation);
    final plots =
        <Cell>{for (final path in paths) ...path.neighbours}
            .where(
              (c) =>
                  c.x >= 0 &&
                  c.x < 11 &&
                  c.y >= 0 &&
                  c.y < 11 &&
                  !paths.contains(c),
            )
            .toList()
          ..sort(
            (a, b) => hash(seed, a, 10061).compareTo(hash(seed, b, 10061)),
          );
    final homesCount = 4 + hash(seed, saltCell, 10067) % 3;
    final selected = <Cell>[];
    for (var i = 0; i < 10; i++) {
      plots.sort((a, b) {
        int near(Cell c) => selected
            .where((p) => (p.x - c.x).abs() + (p.y - c.y).abs() <= 1)
            .length;
        final crowd = near(a).compareTo(near(b));
        return crowd != 0
            ? crowd
            : hash(seed, a, 10061).compareTo(hash(seed, b, 10061));
      });
      selected.add(plots.removeAt(0));
    }
    final used = {...paths, ...selected};
    Lot at(Cell c) => existing
        ? world.at(c)
        : terrain[(c.y - area.top) * area.width + c.x - area.start];
    Cell? best;
    var bestScore = 1 << 30;
    for (var y = area.top + 1; y + 11 <= area.bottom - 1; y++) {
      for (var x = area.start + 1; x + 11 <= area.right - 1; x++) {
        var cost = 0, valid = true;
        for (final local in used) {
          final cell = Cell(x + local.x, y + local.y), lot = at(cell);
          if (avoid.contains(cell) ||
              lot.buildingId != null ||
              lot.path ||
              existing && [Terrain.water, Terrain.rock].contains(lot.terrain)) {
            valid = false;
            break;
          }
          cost += switch (lot.terrain) {
            Terrain.water => 70,
            Terrain.rock => 90,
            Terrain.marsh => 3,
            Terrain.forest => 1,
            _ => 0,
          };
        }
        if (!valid) continue;
        final center =
            (x + 5 - (area.start + area.width ~/ 2)).abs() +
            (y + 5 - (area.top + area.height ~/ 2)).abs();
        final score =
            cost * 10000 + center * 30 + hash(seed, Cell(x, y), 10069) % 29;
        if (score < bestScore) {
          bestScore = score;
          best = Cell(x, y);
        }
      }
    }
    if (best == null) return null;
    Cell absolute(Cell cell) => Cell(best!.x + cell.x, best.y + cell.y);
    final rootLocal = paths.toList()
      ..sort((a, b) {
        final degree = paths
            .where((c) => (c.x - a.x).abs() + (c.y - a.y).abs() == 1)
            .length;
        final other = paths
            .where((c) => (c.x - b.x).abs() + (c.y - b.y).abs() == 1)
            .length;
        return degree != other
            ? other.compareTo(degree)
            : ((a.x - 5).abs() + (a.y - 5).abs()).compareTo(
                (b.x - 5).abs() + (b.y - 5).abs(),
              );
      });
    final patch = <Cell, Lot>{};
    for (final cell in paths) {
      final c = absolute(cell);
      patch[c] = Lot(grass: at(c).grass, path: true);
    }
    var counter = world.nextCottageId;
    final homeIds = <String>[];
    for (var i = 0; i < homesCount; i++) {
      final c = absolute(selected[i]), id = 'home-${counter++}';
      homeIds.add(id);
      const variants = [0, 0, 2, 3, 4, 5, 6];
      patch[c] = Lot(
        grass: at(c).grass,
        trace: Trace.pad,
        cottage: variants[hash(seed, c, 10079) % variants.length],
        cottageId: id,
      );
    }
    final services = [
      Place.garden,
      Place.market,
      Place.workshop,
      const [
        Place.green,
        Place.forum,
        Place.chapel,
        Place.domedSanctuary,
        Place.steppedShrine,
        Place.pagoda,
        Place.waysideChapel,
        Place.starShrine,
        Place.memorial,
      ][hash(seed, saltCell, 10111) % 9],
    ];
    for (var i = 0; i < services.length; i++) {
      final cell = absolute(selected[homesCount + i]), kind = services[i];
      patch[cell] = Lot(
        grass: at(cell).grass,
        trace: Trace.pad,
        place: kind,
        placeId: '${kind.name}-${counter++}',
      );
    }
    for (final local in selected.skip(homesCount + 4)) {
      final cell = absolute(local);
      patch[cell] = Lot(grass: at(cell).grass);
    }
    final prefix = switch (area.biome) {
      EnvironmentPreset.tundra => 'Snowbank',
      EnvironmentPreset.wetlands => 'Willow',
      EnvironmentPreset.woodlands => 'Alder',
      _ => 'Meadow',
    };
    const suffix = ['Bend', 'Fold', 'Green', 'Cross', 'Hollow', 'Rise'];
    final name = variedNames
        ? ResidentIdentity.landName('$seed:${saltCell.x}:${saltCell.y}', [
            ...suffix,
            'Brook',
            'Mill',
            'Combe',
            'Well',
            'Heath',
            'Mead',
          ])
        : '$prefix ${suffix[hash(seed, saltCell, 10091) % suffix.length]}';
    return VillagePlan(
      LocalVillage(
        name,
        chosen,
        orientation,
        best,
        absolute(rootLocal.first),
        homeIds,
        [
          for (final c in selected.skip(homesCount + 4).take(6 - homesCount))
            absolute(c),
        ],
      ),
      patch,
      counter,
    );
  }

  void stamp(List<Lot> terrain, LandParcel area) {
    for (final entry in patch.entries) {
      terrain[(entry.key.y - area.top) * area.width +
              entry.key.x -
              area.start] =
          entry.value;
    }
  }
}
