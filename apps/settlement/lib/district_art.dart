import 'appearance.dart';
import 'model.dart';
import 'region.dart';

// native district art has no simulation clock, collision or economic state.
abstract final class DistrictArt {
  static String crop(int r, int c) =>
      'district-r${r.toString().padLeft(2, '0')}-c${c.toString().padLeft(3, '0')}';
  static const labels = <String, String>{
    'district-r33-c007': 'Joined roof facade',
    'district-r33-c008': 'Open gable facade',
    'district-r33-c009': 'Low gabled facade',
    'district-r33-c010': 'Stepped roof facade',
    'district-r33-c011': 'Chimney-like upper segment',
    'district-r33-c012': 'Sloping roof segment',
    'district-r33-c018': 'Small raised facade A',
    'district-r33-c019': 'Small raised facade B',
    'district-r33-c020': 'Small raised facade C',
    'district-r01-c013': 'Arched timber doorway A',
    'district-r01-c014': 'Arched timber doorway B',
    'district-r01-c015': 'Double timber doorway',
    'district-r01-c016': 'Panelled timber doorway',
    'district-r01-c017': 'Open timber frame',
    'district-r03-c015': 'Red barred panel',
    'district-r03-c019': 'Dark masonry panel B',
    'district-r03-c020': 'Dark masonry panel C',
    'district-r04-c005': 'Wide timber boards A',
    'district-r04-c006': 'Wide timber boards B',
    'district-r04-c007': 'Wide timber boards C',
    'district-r38-c000': 'Scattered long bones',
    'district-r38-c001': 'Skull fragment',
    'district-r38-c002': 'Small skeletal remains',
    'district-r38-c003': 'Animal-like skeletal remains',
    'district-r38-c004': 'Stacked bone mound',
    'district-r38-c005': 'Long bone fragment',
    'district-r38-c006': 'Curved skeletal fragment',
    'district-r38-c007': 'Broad skull-like fragment',
    'district-r38-c008': 'Small rib-like fragment',
    'district-r38-c009': 'Diagonal bone fragment',
    'district-r39-c000': 'Upper-left web corner',
    'district-r39-c001': 'Upper-right web corner',
    'district-r39-c002': 'Lower-left web corner',
    'district-r39-c003': 'Lower-right web corner',
    'district-r39-c004': 'Web crossing',
    'district-r40-c001': 'Panelled hatch',
    'district-r40-c003': 'Gridded hatch',
    'district-r40-c005': 'Heavy hatch panel',
    'district-r05-c012': 'Dark patterned floor',
    'district-r06-c001': 'Dotted floor',
    'district-r48-c000': 'Horizontal linked span A',
    'district-r48-c001': 'Horizontal chain',
    'district-r48-c002': 'Horizontal linked span B',
    'district-r48-c003': 'Hanging linked span A',
    'district-r48-c004': 'Vertical chain',
    'district-r48-c005': 'Hanging linked span B',
    'district-r48-c006': 'Loose link',
    'district-r48-c008': 'Vertical rope',
    'district-r25-c027': 'Handled bucket-like vessel',
    'district-r25-c040': 'Open metal-like loop',
    'district-r25-c041': 'Curved hook-like fitting',
    'district-r23-c026': 'Handled ornamental vessel',
    'district-r23-c027': 'Paired hanging fixture',
    'district-r23-c028': 'Pale key-like fitting',
    'district-r35-c005': 'Long rail-backed bench',
    'district-r35-c006': 'Low backed bench',
    'district-r35-c015': 'Raised worktable',
    'district-r35-c021': 'Low worktop',
    'district-r29-c009': 'Wide round vessel',
    'district-r29-c010': 'Open round vessel',
  };
  static final sprites = labels.keys.toSet();
  static final overview = [
    for (final c in [7, 8, 9, 10, 11, 12, 18, 19, 20]) crop(33, c),
  ];
  static final horizontalChain = {
    for (var x = 0; x < 3; x++) Cell(x, 0): crop(48, x),
  };
  static final verticalChain = {
    for (var y = 0; y < 3; y++) Cell(0, y): crop(48, 3 + y),
  };
  static final web = {
    const Cell(0, 0): crop(39, 0),
    const Cell(2, 0): crop(39, 1),
    const Cell(0, 2): crop(39, 2),
    const Cell(2, 2): crop(39, 3),
    const Cell(1, 1): crop(39, 4),
  };
  static Map<Cell, String> timber(int variant) => {
    const Cell(0, 0): crop(3, [15, 19, 20][variant % 3]),
    const Cell(1, 0): crop(1, 13 + variant % 5),
    const Cell(2, 0): crop(3, [15, 19, 20][(variant + 1) % 3]),
    for (var x = 0; x < 3; x++) Cell(x, 1): crop(4, 5 + x),
  };
  static Map<Cell, String> survey(FrontierKind kind) {
    final pieces = labels.keys
        .where(
          (s) => switch (kind) {
            FrontierKind.village =>
              s.startsWith('district-r33-') ||
                  s.startsWith('district-r01-') ||
                  s.startsWith('district-r03-') ||
                  s.startsWith('district-r04-'),
            FrontierKind.ruins =>
              s.startsWith('district-r38-') ||
                  s.startsWith('district-r39-') ||
                  s.startsWith('district-r40-') ||
                  s == crop(5, 12) ||
                  s == crop(6, 1),
            FrontierKind.treasure =>
              s.startsWith('district-r48-') ||
                  s.startsWith('district-r25-') ||
                  s.startsWith('district-r23-') ||
                  s.startsWith('district-r35-') ||
                  s.startsWith('district-r29-'),
          },
        )
        .toList();
    return {
      for (var i = 0; i < pieces.length; i++) Cell(i % 5, i ~/ 5): pieces[i],
    };
  }

  static Iterable<(Map<Cell, String>, List<Cell>)> placements(
    Landscape w,
    Iterable<FrontierFind> finds,
  ) sync* {
    for (final f in finds) {
      final v = Appearance.identityHash('${w.seed}:${f.id}');
      if (f.kind == FrontierKind.village) {
        yield (
          timber(v),
          [
            Cell(f.cell.x - 4, f.cell.y + 1),
            Cell(f.cell.x - 4, f.cell.y - 3),
            Cell(f.cell.x - 1, f.cell.y + 3),
            Cell(f.cell.x + 2, f.cell.y + 1),
          ],
        );
      } else if (f.kind == FrontierKind.ruins) {
        yield (
          {
            const Cell(0, 0): crop(38, v % 10),
            const Cell(1, 0): crop(40, [1, 3, 5][v % 3]),
          },
          [Cell(f.cell.x + 2, f.cell.y + 1)],
        );
        if (w.generation?.preset == EnvironmentPreset.caverns) {
          yield (web, [Cell(f.cell.x - 4, f.cell.y + 1)]);
        }
      }
    }
    for (final entry in w.places.entries) {
      final c = entry.value, p = w.at(c).place;
      if ((p == Place.ferryLanding || p == Place.cargoWharf) &&
          w.access(c) != null) {
        yield (horizontalChain, [Cell(c.x - 1, c.y - 2)]);
        yield (
          {
            const Cell(0, 0): crop(35, 15),
            const Cell(1, 0): crop(25, 27),
            const Cell(2, 0): crop(29, 9),
          },
          [Cell(c.x + 1, c.y + 1)],
        );
      }
    }
  }
}
