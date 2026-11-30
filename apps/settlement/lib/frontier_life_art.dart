import 'appearance.dart';
import 'district_art.dart';
import 'model.dart';
import 'region.dart';

// assembled native crops are presentation only; roads, services and rewards stay authoritative.
abstract final class FrontierLifeArt {
  static String crop(int r, int c) =>
      'life-r${r.toString().padLeft(2, '0')}-c${c.toString().padLeft(3, '0')}';
  static final tent = <Cell, String>{
    for (var i = 0; i < 8; i++)
      const [
        Cell(0, 0),
        Cell(1, 0),
        Cell(2, 0),
        Cell(0, 1),
        Cell(2, 1),
        Cell(0, 2),
        Cell(1, 2),
        Cell(2, 2),
      ][i]: crop(
        21,
        43 + i,
      ),
  };
  static final vines = <Cell, String>{
    for (var y = 0; y < 3; y++)
      for (var x = 0; x < 2; x++) Cell(x, y): crop(8 + y, 23 + x),
  };
  static final dining = [
    for (final c in [3, 4, 6, 8, 9, 10, 11, 12, 14, 15, 17]) crop(21, c),
  ];
  static final signs = [crop(20, 26), crop(20, 27)];
  static final labels = <String, String>{
    for (var i = 0; i < dining.length; i++)
      dining[i]: const [
        'Travel bottle',
        'Serving spoon',
        'Camp place setting',
        'Serving tray',
        'Red travel bottle',
        'Stemmed cup',
        'Camp bowl',
        'Spouted kettle',
        'Round kettle',
        'Ceremonial goblet',
        'Cooking pot',
      ][i],
    signs[0]: 'Caravan waymarker',
    signs[1]: 'Camp waymarker',
    crop(22, 28): 'Raised camp bowl',
    crop(22, 29): 'Pedestal dish',
    crop(22, 30): 'Camp cooking stand',
  };
  static const landmarkNames = [
    'Timber column',
    'Fluted column',
    'Arched tower',
    'Domed tower',
    'Battlement tower',
  ];
  static final fixtures = [for (var c = 28; c <= 30; c++) crop(22, c)];
  static final masonry = <Cell, String>{
    for (var y = 0; y < 3; y++)
      for (var x = 0; x < 3; x++) Cell(x, y): crop(2 + y, 22 + x),
  };
  static Map<Cell, String> landmark(int variant) => {
    for (var y = 0; y < 3; y++) Cell(0, y): crop(1 + y, 46 + variant % 5),
  };
  static final sprites = {
    ...tent.values,
    ...vines.values,
    ...dining,
    ...signs,
    ...fixtures,
    ...masonry.values,
    for (var i = 0; i < 5; i++) ...landmark(i).values,
    for (var c = 12; c <= 14; c++) crop(15, c),
  };
  static Map<Cell, String> survey(FrontierKind kind, int seed, String id) {
    if (kind == FrontierKind.ruins) {
      return {
        ...masonry,
        for (final e in landmark(
          Appearance.identityHash('$seed:$id') % 5,
        ).entries)
          Cell(e.key.x + 4, e.key.y): e.value,
      };
    }
    if (kind == FrontierKind.village) {
      return {
        ...vines,
        for (var i = 0; i < 3; i++) Cell(4, i): crop(15, 12 + i),
      };
    }
    return {
      ...tent,
      for (var i = 0; i < dining.length; i++)
        Cell(4 + i % 3, i ~/ 3): dining[i],
      for (var i = 0; i < 2; i++) Cell(i, 4): signs[i],
      for (var i = 0; i < 3; i++) Cell(i, 5): fixtures[i],
    };
  }

  static Map<Cell, String> world(Landscape w, Iterable<FrontierFind> finds) {
    final result = <Cell, String>{}, reserved = <Cell>{};
    bool clear(Cell c) =>
        w.contains(c) &&
        w.at(c).terrain.buildable &&
        w.at(c).buildingId == null &&
        w.at(c).scenery == Scenery.none &&
        !w.at(c).path &&
        !reserved.contains(c);
    bool place(Map<Cell, String> shape, Cell origin) {
      final shifted = {
        for (final e in shape.entries)
          Cell(origin.x + e.key.x, origin.y + e.key.y): e.value,
      };
      final xs = shifted.keys.map((c) => c.x).toList()..sort(),
          ys = shifted.keys.map((c) => c.y).toList()..sort();
      final footprint = {
        for (var y = ys.first; y <= ys.last; y++)
          for (var x = xs.first; x <= xs.last; x++) Cell(x, y),
      };
      if (footprint.every(clear)) {
        result.addAll(shifted);
        reserved.addAll(footprint);
        return true;
      }
      return false;
    }

    for (final find in finds) {
      if (find.kind == FrontierKind.ruins) {
        place(
          landmark(Appearance.identityHash('${w.seed}:${find.id}') % 5),
          Cell(find.cell.x + 1, find.cell.y - 2),
        );
        place(masonry, Cell(find.cell.x - 3, find.cell.y - 3));
      } else if (find.kind == FrontierKind.treasure) {
        place(tent, Cell(find.cell.x + 2, find.cell.y - 2));
        place({
          const Cell(0, 0): signs[find.parcel % 2],
        }, Cell(find.cell.x - 1, find.cell.y));
      }
    }
    for (final e in w.places.entries) {
      final c = e.value, p = w.at(c).place;
      if (p == Place.inn) {
        place(tent, Cell(c.x + 1, c.y - 3));
        place({
          const Cell(0, 0): signs[Appearance.identityHash(e.key) % 2],
        }, Cell(c.x - 1, c.y));
      }
      if (p == Place.reedGarden ||
          p == Place.shadeGrove ||
          p == Place.wetlandSanctuary) {
        place(vines, Cell(c.x + 1, c.y - 3));
      }
    }
    for (final (shape, origins) in DistrictArt.placements(w, finds)) {
      for (final origin in origins) {
        if (place(shape, origin)) break;
      }
    }
    return result;
  }
}
