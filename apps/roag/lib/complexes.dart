part of 'architecture.dart';

enum BuildingForm {
  corner,
  court,
  cloister,
  manor,
  hall,
  terraces,
  castle,
  canal,
}

/// One connected footprint. Empty cells inside it remain ordinary terrain.
class Complex {
  const Complex(this.form, this.left, this.top, this.width, this.depth);
  final BuildingForm form;
  final int left, top, width, depth;
  int get right => left + width - 1;
  int get bottom => top + depth - 1;
}

// start with the existing door and dock group, regardless of placement order.
void joinComplex(
  Town town,
  List<int> members,
  Map<int, House> houses,
  Map<int, Complex> complexes,
) {
  if (members.length < 3) return;
  final t = town.terrain, w = t.width;
  int left = t.width, top = t.height, right = 0, bottom = 0;
  for (final i in members) {
    final x = i % w, y = i ~/ w;
    if (x < left) left = x;
    if (x > right) right = x;
    if (y < top) top = y;
    if (y > bottom) bottom = y;
  }
  final width = right - left + 1, depth = bottom - top + 1;
  if (width < 2 || depth < 2) return;
  final full = members.length == width * depth;
  final height = town.storeys[members.first]!;
  final level = members.every((i) => town.storeys[i] == height);
  if (width > 5 || depth > 5) {
    // split solid blocks into balanced wings without a one-cell remainder.
    if (!full || !level) return;
    int span(int n) => (n / (n / 5).ceil()).ceil();
    for (var y = top; y <= bottom; y += span(bottom - y + 1)) {
      for (var x = left; x <= right; x += span(right - x + 1)) {
        joinComplex(
          town,
          [
            for (var v = y; v < y + span(bottom - y + 1); v++)
              for (var u = x; u < x + span(right - x + 1); u++) t.index(u, v),
          ],
          houses,
          complexes,
        );
      }
    }
    return;
  }

  // an unrelated stack can stand inside a closed court.
  final cells = members.toSet();
  int at(int x, int y) {
    final i = t.index(left + x, top + y);
    return cells.contains(i) ? town.storeys[i]! : 0;
  }

  final east = width - 1, south = depth - 1;
  final xs = List.generate(width, (x) => x),
      ys = List.generate(depth, (y) => y);
  final horizontal = [
    0,
    south,
  ].where((y) => xs.every((x) => at(x, y) > 0)).length;
  final vertical = [0, east].where((x) => ys.every((y) => at(x, y) > 0)).length;
  final count = members.length;
  final ring =
      !full && count == 2 * (east + south) && horizontal + vertical == 4;
  final court =
      !full &&
      horizontal + vertical == 3 &&
      count ==
          (horizontal == 2 ? 2 * width + depth - 2 : 2 * depth + width - 2);
  final corner = count == width + depth - 1 && horizontal == 1 && vertical == 1;
  if (!full && !ring && !court && !corner) return;
  final water =
      members.any((i) => t.ground[i].water) ||
      (ring || court) &&
          ys.any(
            (y) =>
                xs.any((x) => at(x, y) == 0 && t.at(left + x, top + y).water),
          );

  bool stairs({required bool across}) {
    if ((across ? width : depth) < 3) return false;
    final delta = (across ? at(1, 0) : at(0, 1)) - at(0, 0);
    if (delta.abs() != 1) return false;
    for (final y in ys) {
      for (final x in xs) {
        if (at(x, y) != at(0, 0) + delta * (across ? x : y)) return false;
      }
    }
    return true;
  }

  BuildingForm? classify() {
    if (water) return level ? BuildingForm.canal : null;
    if (level) {
      if (corner) return BuildingForm.corner;
      if (court) return BuildingForm.court;
      if (ring) return BuildingForm.cloister;
      if (width == 2 && depth == 2) return null; // original hip roof
      return height >= 3 ? BuildingForm.hall : BuildingForm.manor;
    }
    if (ring || full) {
      var towers = 0;
      for (final i in members) {
        final x = i % w, y = i ~/ w, h = town.storeys[i]!;
        if (h >= 5 && (x == left || x == right) && (y == top || y == bottom)) {
          towers++;
        } else if (h != 3) {
          towers = 0;
          break;
        }
      }
      if (towers >= 2) return BuildingForm.castle;
    }
    if (full && (stairs(across: true) || stairs(across: false))) {
      return BuildingForm.terraces;
    }
    return null;
  }

  final form = classify();
  if (form == null) return;
  final plan = Complex(form, left, top, width, depth);
  final palette = houses[members.reduce((a, b) => a < b ? a : b)]!;
  final high = at(0, 0) > at(east, south) ? at(0, 0) : at(east, south);
  // join equal runs in pairs of rows to reuse the one- and two-deep roof art.
  for (var y = top; y <= bottom; y++) {
    for (var x = left; x <= right;) {
      final i = t.index(x, y), h = town.heightAt(x, y);
      if (!cells.contains(i) || complexes.containsKey(i)) {
        x++;
        continue;
      }
      final lift = town.lift(x, y);
      bool same(int u, int v) =>
          u >= left &&
          u <= right &&
          cells.contains(t.index(u, v)) &&
          town.heightAt(u, v) == h &&
          town.lift(u, v) == lift;
      var end = x + 1;
      while (same(end, y)) {
        end++;
      }
      final planted = form == BuildingForm.terraces && h < high;
      final deep =
          !planted &&
          y < bottom &&
          !same(x - 1, y + 1) &&
          !same(end, y + 1) &&
          List.generate(end - x, (k) => x + k).every((u) => same(u, y + 1));
      for (var row = 0; row < (deep ? 2 : 1); row++) {
        for (var col = 0; col < end - x; col++) {
          final j = i + row * w + col;
          complexes[j] = plan;
          houses[j] = House._(
            i,
            col,
            row,
            end - x,
            deep,
            false,
            palette.area,
            planted ? Roof.garden : Roof.ridge,
            palette.colour,
          );
        }
      }
      x = end;
    }
  }
}
