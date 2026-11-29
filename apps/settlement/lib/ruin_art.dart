import 'appearance.dart';
import 'model.dart';

abstract final class RuinArt {
  static const coordinates = <(int, int)>[
    (0, 0),
    (0, 1),
    (0, 2),
    (0, 3),
    (0, 4),
    (0, 5),
    (0, 6),
    (0, 7),
    (0, 8),
    (0, 9),
    (0, 10),
    (0, 24),
    (2, 0),
    (2, 1),
    (2, 2),
    (2, 3),
    (2, 4),
    (2, 5),
    (2, 6),
    (2, 7),
    (3, 7),
    (3, 8),
    (3, 9),
    (3, 10),
    (3, 11),
    (3, 12),
    (3, 13),
    (39, 5),
    (39, 7),
    (39, 8),
  ];
  static final sprites = [
    for (final (r, c) in coordinates)
      'ruin-r${r.toString().padLeft(2, '0')}-c${c.toString().padLeft(3, '0')}',
  ];
  static const names = [
    'Broken stair court',
    'Buried stone chamber',
    'Fragmented passage',
    'Collapsed block hall',
    'Brick sanctuary',
    'Remembrance garden',
  ];
  static int variant(int seed, String find) =>
      Appearance.identityHash('$seed:$find:ruins') % 6;
  // these are authored five-piece assemblies, not inferred autotile masks.
  static Map<Cell, String> pieces(int seed, String find) => {
    for (var i = 0; i < 5; i++)
      [
        const Cell(1, 1),
        const Cell(2, 1),
        const Cell(4, 1),
        const Cell(1, 3),
        const Cell(4, 3),
      ][i]: sprites[variant(seed, find) * 5 + i],
  };
}
