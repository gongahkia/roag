import 'rng.dart';
import 'terrain.dart';
import 'town.dart';

part 'complexes.dart';

enum Neighbourhood { rural, centre, coast }

enum Roof { ridge, gable, dormer, hip, garden }

/// One tile of a house. Shared roofs use their north-west cell for the palette.
class House {
  House._(
    this.origin,
    this.column,
    this.row,
    this.span,
    this.deep,
    this.terraced,
    this.area,
    this.roof,
    this.colour,
  );

  final int origin, column, row, colour;
  final int span;
  bool get wide => span > 1;
  final bool deep, terraced;
  final Neighbourhood area;
  final Roof roof;

  factory House.at(Town town, int x, int y, int height) {
    final terrain = town.terrain, lift = town.lift(x, y);
    bool same(int u, int v) =>
        town.heightAt(u, v) == height && town.lift(u, v) == lift;

    // A pair shares a roof. Longer rows have individual alternating fronts.
    final west = same(x - 1, y), east = same(x + 1, y);
    final terraced =
        west && east || west && same(x - 2, y) || east && same(x + 2, y);
    final wide = !terraced && (west || east);
    final left = wide && west ? x - 1 : x, right = wide ? left + 1 : left;
    bool matchingRow(int v) =>
        same(left, v) &&
        same(right, v) &&
        !same(left - 1, v) &&
        !same(right + 1, v);
    final north = !terraced && matchingRow(y - 1);
    final south = !terraced && matchingRow(y + 1);
    final deep = north != south && !matchingRow(y + (north ? -2 : 2));
    final top = deep && north ? y - 1 : y;
    final origin = terrain.index(left, top);
    final area = _neighbourhood(town, left, top);
    final palette = switch (area) {
      Neighbourhood.coast => const [3, 1, 3, 2, 1, 0],
      Neighbourhood.centre => const [1, 4, 0, 1, 4, 3],
      Neighbourhood.rural => const [0, 5, 2, 0, 5, 4],
    };
    final colour = palette[hash(terrain.seed, origin, 4) % palette.length];

    // A step down to an exposed roof makes a planted terrace.
    final step =
        !deep &&
        !terraced &&
        (town.heightAt(left - 1, y) > height ||
            town.heightAt(right + 1, y) > height ||
            town.heightAt(left, y - 1) > height ||
            town.heightAt(right, y - 1) > height);
    final roof = switch ((wide, deep)) {
      (true, true) => Roof.hip,
      _ when step => Roof.garden,
      (_, true) || (true, _) => Roof.ridge,
      _ when terraced => x.isEven ? Roof.gable : Roof.dormer,
      _ => const [
        Roof.ridge,
        Roof.gable,
        Roof.dormer,
      ][hash(terrain.seed, origin, 6) % 3],
    };
    return House._(
      origin,
      x - left,
      y - top,
      wide ? 2 : 1,
      deep,
      terraced,
      area,
      roof,
      colour,
    );
  }
}

Neighbourhood _neighbourhood(Town town, int x, int y) {
  final t = town.terrain;
  var density = 0;
  for (var v = y - 2; v <= y + 2; v++) {
    for (var u = x - 2; u <= x + 2; u++) {
      if (!t.inside(u, v)) continue;
      final g = t.at(u, v);
      if (g == Ground.shallows || g == Ground.deep || g == Ground.beach) {
        return Neighbourhood.coast;
      }
      if (town.heightAt(u, v) > 0) density++;
    }
  }
  return density >= 6 ? Neighbourhood.centre : Neighbourhood.rural;
}
