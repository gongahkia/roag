import 'appearance.dart';
import 'model.dart';

class CraftDesign {
  final String id, label, sprite;
  final Place workshop;
  const CraftDesign(this.id, this.label, this.sprite, this.workshop);
}

abstract final class CraftArt {
  static String crop(int row, int column) =>
      'craft-r${row.toString().padLeft(2, '0')}-c${column.toString().padLeft(3, '0')}';
  static final designs = <CraftDesign>[
    for (var c = 34; c <= 47; c++)
      CraftDesign(
        'vessel-$c',
        'Fantasy vessel ${c - 33}',
        crop(4, c),
        Place.alchemist,
      ),
    for (final (c, label, workshop) in const [
      (0, 'Timber sample', Place.carpenter),
      (1, 'Log display', Place.carpenter),
      (3, 'Weave sample', Place.tailor),
      (4, 'Wrapped textile', Place.tailor),
      (5, 'Metal sample 1', Place.jeweller),
      (6, 'Metal sample 2', Place.jeweller),
      (7, 'Woven swatch', Place.tailor),
    ])
      CraftDesign('material-$c', label, crop(23, c), workshop),
    for (var c = 2; c <= 5; c++)
      CraftDesign(
        'pendant-$c',
        'Pendant ${c - 1}',
        crop(43, c),
        Place.jeweller,
      ),
    for (var c = 11; c <= 14; c++)
      CraftDesign('ring-$c', 'Ring ${c - 10}', crop(43, c), Place.jeweller),
    CraftDesign('ring-44-13', 'Ring 5', crop(44, 13), Place.jeweller),
  ];
  static final byId = {for (final d in designs) d.id: d};
  static final sprites = {for (final d in designs) d.sprite};
  static List<CraftDesign> proposals(
    Landscape world,
    String owner,
    int completed,
  ) {
    final workshops = {
      Place.carpenter,
      for (final cell in world.places.values) world.at(cell).place!,
    };
    final pool = designs.where((d) => workshops.contains(d.workshop)).toList();
    final cell = world.cottages[owner] ?? world.places[owner] ?? world.arrival;
    final biome = world.biomeAt(cell) ?? EnvironmentPreset.plains;
    final preferred = switch (biome) {
      EnvironmentPreset.caverns ||
      EnvironmentPreset.highlands => Place.jeweller,
      EnvironmentPreset.woodlands ||
      EnvironmentPreset.deepForest ||
      EnvironmentPreset.pineUplands => Place.carpenter,
      EnvironmentPreset.wetlands ||
      EnvironmentPreset.river ||
      EnvironmentPreset.saltCoast => Place.tailor,
      _ => Place.alchemist,
    };
    final seed = Appearance.identityHash(
      '${world.seed}:$owner:${biome.name}:craft:$completed',
    );
    var random = 1 + seed % 2147483646;
    for (var i = pool.length - 1; i > 0; i--) {
      random = random * 48271 % 2147483647;
      final j = random % (i + 1), previous = pool[i];
      pool[i] = pool[j];
      pool[j] = previous;
    }
    return [
      ...pool.where((d) => d.workshop == preferred),
      ...pool.where((d) => d.workshop != preferred),
    ].take(3).toList();
  }
}
