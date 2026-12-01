import 'dart:math' as math;

import 'model.dart';
import 'frontier_generation.dart';
import 'ecological_terrain.dart';

// all arithmetic stays below JavaScript's exact-integer limit. No render/event RNG.
class _Stream {
  int state;
  _Stream(int seed, int domain) : state = 1 + (seed + domain) % 2147483646;
  int next(int limit) {
    state = state * 48271 % 2147483647;
    return state % limit;
  }
}

abstract final class WorldGeneration {
  static Landscape create(
    String input,
    EnvironmentPreset preset, {
    bool ecological = false,
  }) {
    final original = _original(input, preset);
    return ecological ? EcologicalTerrain.starting(original) : original;
  }

  static Landscape _original(String input, EnvironmentPreset preset) {
    if (preset.hasLandscapeVariant) return _surfaceVariant(input, preset);
    if (preset.newFrontier) return FrontierGeneration.create(input, preset).$1;
    if (preset.index >= EnvironmentPreset.tundra.index) {
      return _exotic(input, preset);
    }
    if (preset.index >= EnvironmentPreset.wetlands.index) {
      return _challenging(input, preset);
    }
    return _base(input, preset);
  }

  static Landscape _surfaceVariant(String input, EnvironmentPreset preset) {
    const width = 40, height = 30;
    final text = canonicalSeed(input), seed = seedNumber(text);
    final geometry = _Stream(seed, 196613 * (preset.index + 1));
    final Terrain Function(Cell) shape = switch (preset) {
      EnvironmentPreset.chalkHollows => _chalkHollows(geometry),
      EnvironmentPreset.braidedRiver => _braidedRiver(geometry, height),
      EnvironmentPreset.heatherMoor => _heatherMoor(geometry, width),
      EnvironmentPreset.paintedBadlands => _paintedBadlands(geometry),
      EnvironmentPreset.graniteFjord => _graniteFjord(geometry, height),
      EnvironmentPreset.honeywoodGlades => _honeywoodGlades(geometry),
      _ => throw ArgumentError.value(preset, 'preset', 'Unknown surface shape'),
    };
    final groves = [
      Cell(7 + geometry.next(3), 7 + geometry.next(2)),
      Cell(5 + geometry.next(2), 23 + geometry.next(2)),
      Cell(34 + geometry.next(3), 25 + geometry.next(2)),
    ];
    final lots = <Lot>[];
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final c = Cell(x, y);
        final starter = x <= 10 && y >= 11 && y <= 19;
        var terrain = starter ? Terrain.ground : shape(c);
        if (!starter &&
            terrain == Terrain.ground &&
            preset != EnvironmentPreset.honeywoodGlades &&
            groves.any((g) => (c.x - g.x).abs() + (c.y - g.y).abs() <= 2)) {
          terrain = Terrain.forest;
        }
        lots.add(
          Lot(
            grass: variation(seed, c, 1247) % 2,
            terrain: terrain,
            path: x <= 7 && y == 15,
            scenery: terrain == Terrain.forest ? Scenery.oak : Scenery.none,
          ),
        );
      }
    }
    return Landscape(
      seed,
      width,
      height,
      lots,
      generation: GenerationInfo(
        text,
        preset,
        geometry.next(4),
        version: preset.index >= EnvironmentPreset.paintedBadlands.index
            ? 8
            : 7,
      ),
    );
  }

  static Terrain Function(Cell) _paintedBadlands(_Stream geometry) {
    final west = 18 + geometry.next(2), east = 22 + geometry.next(2);
    final toe = 21 + geometry.next(3);
    final northSpur = 5 + geometry.next(3), southSpur = 19 + geometry.next(2);
    final spring = Cell(29 + geometry.next(4), 14 + geometry.next(3));
    final springRadius = 2 + geometry.next(2);
    return (c) {
      final dx = c.x - spring.x, dy = c.y - spring.y;
      final distance = dx * dx + dy * dy;
      if (distance <= springRadius * springRadius) return Terrain.water;
      if (distance <= springRadius * springRadius + 5 && dy >= 0) {
        return Terrain.marsh;
      }
      if (c.x >= west + (c.y ~/ 4 % 2) &&
          c.x <= east &&
          c.y <= toe &&
          (c.y < 13 || c.y > 15)) {
        return Terrain.rock;
      }
      if ((c.y >= northSpur &&
              c.y <= northSpur + 1 &&
              c.x >= 12 &&
              c.x <= east) ||
          (c.y >= southSpur &&
              c.y <= southSpur + 1 &&
              c.x >= east &&
              c.x <= 33)) {
        return Terrain.rock;
      }
      return Terrain.ground;
    };
  }

  static Terrain Function(Cell) _graniteFjord(_Stream geometry, int height) {
    final head = 23 + geometry.next(3);
    final west = 18 + geometry.next(2), east = 24 + geometry.next(2);
    final berthRow = 14 + geometry.next(3);
    final banks = [
      for (var y = 0; y <= head; y++)
        (
          west + (y > head - 3 ? 1 : y ~/ 4 % 2),
          east - (y > head - 3 ? 1 : y ~/ 5 % 2),
        ),
    ];
    final ledge = List.generate(height, (_) => geometry.next(3));
    return (c) {
      if (c.y > head) return Terrain.ground;
      final (left, right) = banks[c.y];
      if (c.x >= left && c.x <= right) return Terrain.water;
      if ((c.y - berthRow).abs() <= 1) return Terrain.ground;
      final shore = c.x < left ? left - c.x : c.x - right;
      if (shore <= 1 + ledge[c.y] && (c.y < 10 || c.y > 18)) {
        return Terrain.rock;
      }
      return Terrain.ground;
    };
  }

  static Terrain Function(Cell) _honeywoodGlades(_Stream geometry) {
    final first = 13 + geometry.next(3), second = 25 + geometry.next(3);
    final northGap = 5 + geometry.next(4), southGap = 22 + geometry.next(4);
    final firstWidth = 3 + geometry.next(2), secondWidth = 3 + geometry.next(2);
    return (c) {
      final edge = c.y ~/ 4 % 2;
      if (c.x >= first + edge &&
          c.x < first + firstWidth + edge &&
          (c.y - northGap).abs() > 1) {
        return Terrain.forest;
      }
      if (c.x >= second - edge &&
          c.x < second + secondWidth - edge &&
          (c.y - southGap).abs() > 1) {
        return Terrain.forest;
      }
      return Terrain.ground;
    };
  }

  static Terrain Function(Cell) _chalkHollows(_Stream geometry) {
    final pools = [
      (Cell(15 + geometry.next(4), 6 + geometry.next(3)), 2 + geometry.next(2)),
      (Cell(23 + geometry.next(4), 21 + geometry.next(3)), 3),
      (Cell(32 + geometry.next(3), 7 + geometry.next(4)), 2 + geometry.next(2)),
    ];
    return (cell) {
      for (final (center, radius) in pools) {
        final dx = cell.x - center.x, dy = cell.y - center.y;
        final distance = dx * dx + dy * dy;
        if (distance <= radius * radius) return Terrain.water;
        // the southwest banks stay open for roads and building lots.
        if (distance <= (radius + 2) * (radius + 2) && (dy < -1 || dx > 1)) {
          return Terrain.rock;
        }
      }
      return Terrain.ground;
    };
  }

  static Terrain Function(Cell) _braidedRiver(_Stream geometry, int height) {
    final fork = 2 + geometry.next(3), join = height - 3 - geometry.next(3);
    final spread = 8 + geometry.next(4), west = <int>[], east = <int>[];
    var center = 14 + geometry.next(4);
    var previousSeparation = 0;
    for (var y = 0; y < height; y++) {
      final separation = math.min(y - fork, join - y).clamp(0, spread);
      // a channel can shift only one column per row and remain connected.
      if (y % 3 == 0 &&
          (y < 14 || y > 16) &&
          separation == previousSeparation) {
        center = (center + geometry.next(3) - 1).clamp(13, 19);
      }
      west.add(center);
      east.add(center + separation);
      previousSeparation = separation;
    }
    return (c) {
      final left = c.x - west[c.y], right = c.x - east[c.y];
      if (left == 0 || left == 1 || right == 0 || right == 1) {
        return Terrain.water;
      }
      // the mid-map crossing gives both spans aligned dry landing tiles.
      if (c.y < 14 || c.y > 16) {
        if (left == -1 || left == 2 || right == -1 || right == 2) {
          return Terrain.marsh;
        }
      }
      return Terrain.ground;
    };
  }

  static Terrain Function(Cell) _heatherMoor(_Stream geometry, int width) {
    final ridge = <int>[];
    var y = 15;
    for (var x = 0; x < width; x++) {
      if (x >= 11 && x % 3 == 0) y = (y + geometry.next(3) - 1).clamp(12, 18);
      ridge.add(y);
    }
    final bogs = [
      Cell(5 + geometry.next(3), 4 + geometry.next(3)),
      Cell(18 + geometry.next(4), 5 + geometry.next(4)),
      Cell(33 + geometry.next(3), 6 + geometry.next(3)),
      Cell(15 + geometry.next(4), 23 + geometry.next(3)),
      Cell(29 + geometry.next(4), 24 + geometry.next(3)),
    ];
    final tors = [
      Cell(13 + geometry.next(4), 10),
      Cell(24 + geometry.next(5), 19),
      Cell(35 + geometry.next(3), 10),
    ];
    return (c) {
      if ((c.y - ridge[c.x]).abs() <= 2) return Terrain.ground;
      if (tors.any((t) => (c.x - t.x).abs() + (c.y - t.y).abs() <= 1)) {
        return Terrain.rock;
      }
      for (final b in bogs) {
        final dx = c.x - b.x, dy = c.y - b.y;
        if (dx * dx + 2 * dy * dy <= 40) return Terrain.marsh;
      }
      return Terrain.ground;
    };
  }

  static Landscape _exotic(String input, EnvironmentPreset preset) {
    final base = _base(input, preset),
        random = _Stream(seedNumber(input), 982451653);
    final lots = base.lots.toList();
    if (preset == EnvironmentPreset.caverns) {
      final centers = <Cell>[
        const Cell(5, 15),
        Cell(18 + random.next(3), 6 + random.next(3)),
        Cell(30 + random.next(3), 20 + random.next(3)),
        Cell(32 + random.next(3), 6 + random.next(3)),
      ];
      final floors = <Cell>{};
      for (var i = 0; i < centers.length; i++) {
        final center = centers[i];
        for (final c in base.cells) {
          final dx = c.x - center.x, dy = c.y - center.y;
          if (dx * dx * 36 + dy * dy * 64 <= 64 * 36) floors.add(c);
        }
        if (i > 0) {
          var at = centers[i - 1];
          final goal = centers[i];
          while (at != goal) {
            floors.add(at);
            floors.add(Cell(at.x, at.y + 1));
            at = at.x != goal.x && (at.y == goal.y || random.next(2) == 0)
                ? Cell(at.x + (goal.x - at.x).sign, at.y)
                : Cell(at.x, at.y + (goal.y - at.y).sign);
          }
        }
      }
      for (final c in base.cells) {
        final starter = c.x <= 10 && c.y >= 11 && c.y <= 19;
        final open = starter || floors.contains(c);
        lots[c.y * base.width + c.x] = Lot(
          grass: base.at(c).grass,
          terrain: open ? Terrain.ground : Terrain.rock,
          path: c.x <= 7 && c.y == 15,
        );
      }
    } else if (preset == EnvironmentPreset.tundra) {
      for (final c in base.cells) {
        if (c.y < 8 && c.x > 10) {
          final ridge =
              variation(base.seed, Cell(c.x ~/ 3, c.y ~/ 3), 113) % 5 == 0;
          lots[c.y * base.width + c.x] = Lot(
            grass: base.at(c).grass,
            terrain: ridge ? Terrain.rock : Terrain.marsh,
          );
        }
      }
    } else {
      // A winding forest trail is clearable in broad strokes; existing starter
      // lots remain open. Standing growth is a genuine forestry catchment.
      var y = 15;
      for (var x = 11; x < 40; x++) {
        if (x % 3 == 0) y = (y + random.next(3) - 1).clamp(12, 19);
        for (var dy = -1; dy <= 1; dy++) {
          lots[(y + dy) * base.width + x] = Lot(
            grass: base.at(Cell(x, y + dy)).grass,
          );
        }
      }
    }
    return Landscape(
      base.seed,
      base.width,
      base.height,
      lots,
      generation: GenerationInfo(
        canonicalSeed(input),
        preset,
        base.generation!.environmentVariant,
        version: 5,
      ),
    );
  }

  static Landscape _base(String input, EnvironmentPreset preset) {
    final text = canonicalSeed(input), seed = seedNumber(text);
    final scenery = _Stream(seed, 104729), environment = _Stream(seed, 130363);
    final geometry = _Stream(seed, 32452843);
    const width = 40, height = 30;
    // independent coarse grids avoid the translated/repeating patterns of a
    // linear coordinate hash; integer interpolation keeps VM/web agreement.
    List<int> grid(int domain) {
      final random = _Stream(seed, domain);
      return List.generate(9 * 7, (_) => random.next(100));
    }

    final forests = grid(3001), wetlands = grid(7001), rocks = grid(11003);
    int field(int x, int y, List<int> values) {
      const scale = 5;
      final gx = x ~/ scale, gy = y ~/ scale, fx = x % scale, fy = y % scale;
      int sample(int a, int b) => values[b * 9 + a];
      return (sample(gx, gy) * (scale - fx) * (scale - fy) +
              sample(gx + 1, gy) * fx * (scale - fy) +
              sample(gx, gy + 1) * (scale - fx) * fy +
              sample(gx + 1, gy + 1) * fx * fy) ~/
          (scale * scale);
    }

    final river = <int>[], widths = <int>[];
    var center = 19 + geometry.next(3), channel = 2 + geometry.next(2);
    for (var y = 0; y < height; y++) {
      if (y % 4 == 0) {
        center = (center + geometry.next(3) - 1).clamp(17, 23);
        channel = 2 + geometry.next(2);
      }
      river.add(center);
      widths.add(channel);
    }
    final lots = <Lot>[], forestCandidates = <Cell>[];
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        var terrain = Terrain.ground;
        if (field(x, y, wetlands) < preset.wetThreshold) {
          terrain = Terrain.marsh;
        }
        if (field(x, y, rocks) < preset.rockThreshold) terrain = Terrain.rock;
        if (preset.hasRiver) {
          final left = river[y], right = left + widths[y] - 1;
          if (x >= left && x <= right) {
            terrain = Terrain.water;
          } else if (x >= left - 1 && x <= right + 1) {
            terrain = Terrain.marsh;
          }
          // a clear, affordable starter approach and useful far-bank bridgehead.
          if (y >= 14 &&
              y <= 16 &&
              terrain != Terrain.water &&
              x <= right + 3) {
            terrain = Terrain.ground;
          }
        }
        if (x <= 10 && y >= 11 && y <= 19) terrain = Terrain.ground;
        final starter = x <= 10 && y >= 11 && y <= 19;
        final approach =
            preset.hasRiver &&
            y >= 14 &&
            y <= 16 &&
            x <= river[y] + widths[y] + 2;
        if (terrain == Terrain.ground && !starter && !approach) {
          forestCandidates.add(Cell(x, y));
        }
        final path = x <= 7 && y == 15;
        final decoration = scenery.next(37);
        lots.add(
          Lot(
            grass: (variation(seed, Cell(x, y), 1) ~/ 37) % 2,
            terrain: terrain,
            path: path,
            scenery: terrain == Terrain.forest
                ? Scenery.oak
                : terrain == Terrain.ground && !path && decoration == 0
                ? Scenery.vegetables
                : Scenery.none,
          ),
        );
      }
    }
    forestCandidates.sort((a, b) {
      final order = field(
        a.x,
        a.y,
        forests,
      ).compareTo(field(b.x, b.y, forests));
      return order != 0
          ? order
          : variation(seed, a, 261).compareTo(variation(seed, b, 261));
    });
    // preset coverage bounds keep beginner maps open and woodland maps forested.
    for (final c in forestCandidates.take(
      forestCandidates.length * preset.forestPercent ~/ 100,
    )) {
      final index = c.y * width + c.x;
      lots[index] = Lot(
        grass: lots[index].grass,
        terrain: Terrain.forest,
        scenery: Scenery.oak,
      );
    }
    return Landscape(
      seed,
      width,
      height,
      lots,
      generation: GenerationInfo(text, preset, environment.next(4), version: 2),
    );
  }

  static Landscape _challenging(String input, EnvironmentPreset preset) {
    // retain v2 fields and stream domains. Additional channels/ridges use their
    // own stream; bounded corridors are generation rules, never live repairs.
    final base = _base(input, preset);
    final geometry = _Stream(base.seed, 49979687);
    final lots = base.lots.toList();
    final ridge = 15 + geometry.next(3), pass = 5 + geometry.next(5);
    final tributary = 5 + geometry.next(3);
    for (final c in base.cells) {
      final old = base.at(c);
      var terrain = old.terrain == Terrain.forest
          ? Terrain.ground
          : old.terrain;
      if (preset == EnvironmentPreset.saltCoast) {
        final shore = 6 + variation(base.seed, Cell(c.x ~/ 5, 0), 2309) % 3;
        final inlet = 22 + geometry.state % 3;
        if (c.y < shore || (c.x - inlet).abs() <= 1 && c.y < 23) {
          terrain = Terrain.water;
        } else if (c.y <= shore + 2 || (c.x - inlet).abs() == 2 && c.y < 24) {
          terrain = Terrain.marsh;
        }
      } else if (preset == EnvironmentPreset.wetlands) {
        if ((c.y - tributary).abs() <= 1 && c.x >= 12 ||
            (c.y - 24).abs() <= 1 && c.x >= 12) {
          terrain = Terrain.water;
        } else if (terrain == Terrain.ground &&
            variation(base.seed, Cell(c.x ~/ 3, c.y ~/ 3), 881) % 100 <
                preset.wetThreshold) {
          terrain = Terrain.marsh;
        }
      } else {
        // coherent two-cell ridges with two true traversable passes.
        if ((c.x == ridge || c.x == ridge + 1) &&
            (c.y - pass).abs() > 1 &&
            (c.y - 15).abs() > 1) {
          terrain = Terrain.rock;
        }
        if (preset == EnvironmentPreset.frontier &&
            c.x > 27 &&
            c.y % 9 <= 1 &&
            c.y != 15) {
          terrain = Terrain.rock;
        }
      }
      // Preserve the known affordable opening, plus a second dry corridor. All
      // six presets retain the original 11x9 clearing and eight arrival roads.
      if (c.x <= 10 && c.y >= 11 && c.y <= 19 ||
          (c.y - 15).abs() <= 1 &&
              (preset == EnvironmentPreset.saltCoast
                  ? terrain != Terrain.water
                  : old.terrain != Terrain.water)) {
        terrain = Terrain.ground;
      }
      lots[c.y * base.width + c.x] = Lot(
        grass: old.grass,
        terrain: terrain,
        path: old.path,
        scenery: terrain == Terrain.forest ? Scenery.oak : Scenery.none,
      );
    }
    // Validate usable land before vegetation. Extreme fields receive one bounded
    // dry corridor expansion, nearest the protected lane first. No live repair.
    var open = lots.where((l) => l.terrain == Terrain.ground).length;
    final recovery =
        base.cells
            .where(
              (c) =>
                  lots[c.y * base.width + c.x].terrain != Terrain.water &&
                  !(c.x >= ridge &&
                      c.x <= ridge + 1 &&
                      (c.y - pass).abs() > 1 &&
                      (c.y - 15).abs() > 1),
            )
            .toList()
          ..sort((a, b) {
            final d = (a.y - 15).abs().compareTo((b.y - 15).abs());
            return d != 0
                ? d
                : (a.y * base.width + a.x).compareTo(b.y * base.width + b.x);
          });
    for (final c in recovery) {
      if (open >= 450) break;
      final i = c.y * base.width + c.x;
      if (lots[i].terrain != Terrain.ground) {
        lots[i] = Lot(grass: lots[i].grass, terrain: Terrain.ground);
        open++;
      }
    }
    if (open < 450) throw StateError('Invalid constrained starting landscape.');
    final eligible = base.cells
        .where(
          (c) =>
              lots[c.y * base.width + c.x].terrain == Terrain.ground &&
              !(c.x <= 10 && c.y >= 11 && c.y <= 19) &&
              (c.y - 15).abs() > 1,
        )
        .toList();
    eligible.sort((a, b) {
      final av = variation(base.seed, Cell(a.x ~/ 3, a.y ~/ 3), 983),
          bv = variation(base.seed, Cell(b.x ~/ 3, b.y ~/ 3), 983);
      final order = av.compareTo(bv);
      return order != 0
          ? order
          : (a.y * base.width + a.x).compareTo(b.y * base.width + b.x);
    });
    final forestCount = eligible.length * preset.forestPercent ~/ 100;
    for (final c in eligible.take(forestCount < 72 ? 72 : forestCount)) {
      lots[c.y * base.width + c.x] = Lot(
        grass: base.at(c).grass,
        terrain: Terrain.forest,
        scenery: Scenery.oak,
      );
    }
    return Landscape(
      base.seed,
      base.width,
      base.height,
      lots,
      generation: GenerationInfo(
        canonicalSeed(input),
        preset,
        base.generation!.environmentVariant,
        version: preset.index >= EnvironmentPreset.pineUplands.index ? 4 : 3,
      ),
    );
  }
}
