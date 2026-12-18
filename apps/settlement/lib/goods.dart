import 'model.dart';
import 'rules.dart';

// Layer 2a goods. Food is carried between stores by residents, never pooled.
enum Food { produce, fish, eggs, milk, mushrooms, honey, bread, meal }

extension FoodInfo on Food {
  String get label => switch (this) {
    Food.produce => 'Produce',
    Food.fish => 'Fish',
    Food.eggs => 'Eggs',
    Food.milk => 'Milk',
    Food.mushrooms => 'Mushrooms',
    Food.honey => 'Honey',
    Food.bread => 'Bread',
    Food.meal => 'Meals',
  };
  bool get prepared => this == Food.bread || this == Food.meal;
  // game hours before spoiling; 0 keeps indefinitely.
  double get shelfLife => switch (this) {
    Food.produce => 72,
    Food.fish => 24,
    Food.eggs => 96,
    Food.milk => 36,
    Food.mushrooms => 72,
    Food.honey => 0,
    Food.bread => 48,
    Food.meal => 24,
  };
  bool get keeps => shelfLife == 0;
  double get fill => prepared ? 50 : 35;
}

class FoodUnit {
  final Food kind;
  double fresh; // game hours left before it spoils
  FoodUnit(this.kind, [double? fresh]) : fresh = fresh ?? kind.shelfLife;
  List<Object> toJson() => [kind.name, fresh];
  static FoodUnit decode(Object? v) {
    if (v is! List || v.length != 2 || v[0] is! String || v[1] is! num) {
      throw const FormatException('Invalid food.');
    }
    final kind = Food.values.where((f) => f.name == v[0]).firstOrNull;
    final fresh = (v[1] as num).toDouble();
    if (kind == null || fresh < 0 || fresh > kind.shelfLife) {
      throw const FormatException('Invalid food.');
    }
    return FoodUnit(kind, fresh);
  }
}

abstract final class FoodRules {
  static const shelf = 4, input = 4, pantry = 6, granary = 60, carry = 2;
  static const restock = 2; // pantry level that sends a resident to fetch
  static const unitSeconds = 4.0; // productive work per unit
  static const hungerPerHour = 3.0, eatBelow = 60.0;
  static const familyHoursPerUnit = 16.0; // abstract family members eat less
  static const granarySpoil = 1 / 3;
  static const taxLabels = ['None', 'Low', 'Normal', 'High'];
  static const taxPerHouseholdDay = [0, 300, 700, 1400];
  static const taxMood = [0, -1, -4, -8];
  static const taxStress = [0.0, 0.0, .75, 1.5];

  static Food? output(Place? place) => switch (place) {
    Place.garden => Food.produce,
    Place.fishingWharf => Food.fish,
    Place.chickenCoop => Food.eggs,
    Place.pasture => Food.milk,
    Place.mushroomFarm => Food.mushrooms,
    Place.apiary => Food.honey,
    Place.bakehouse => Food.bread,
    Place.communityKitchen => Food.meal,
    _ => null,
  };
  static bool processor(Place? place) =>
      place == Place.bakehouse || place == Place.communityKitchen;
}

String foodList(Iterable<FoodUnit> units) {
  final counts = <Food, int>{};
  for (final u in units) {
    counts.update(u.kind, (n) => n + 1, ifAbsent: () => 1);
  }
  return [
    for (final f in Food.values)
      if (counts[f] != null) '${counts[f]} ${f.label}',
  ].join(', ');
}

// Layer 2b building materials; they never spoil.
enum BuildMaterial { timber, stone }

extension MaterialInfo on BuildMaterial {
  String get label => this == BuildMaterial.timber ? 'Timber' : 'Stone';
}

abstract final class MaterialRules {
  static const shelf = 4, storehouse = 60, carry = 2;
  static const unitSeconds = 4.0;
  static const starter = {BuildMaterial.timber: 20, BuildMaterial.stone: 8};
  // market imports for towns without woods or rock.
  static const importPrice = {
    BuildMaterial.timber: 1500,
    BuildMaterial.stone: 2500,
  };
  static const importEvery = 6.25; // one unit per market per game hour

  static BuildMaterial? output(Place? place) => switch (place) {
    Place.lumberCamp => BuildMaterial.timber,
    Place.quarry || Place.mineralWorks => BuildMaterial.stone,
    _ => null,
  };

  // (timber, stone) for one construction intent; bridges pass their water tiles.
  static (int, int) cost(Tool tool, {int tiles = 1}) {
    switch (tool) {
      case Tool.repair:
        return (1, 0);
      case Tool.bridge:
        return (0, 2 * tiles);
      case Tool.stoneRoad:
        return (0, 1);
      case Tool.mountainCut || Tool.retainedPass:
        return (0, 3);
      case Tool.clear || Tool.remove || Tool.plant:
        return (0, 0);
      default:
        if (tool.isRoad) return (0, 0);
        final coins = Rules.cost(tool.name);
        if (coins == 0) return (0, 0);
        if (coins <= 10000) return (2, 0);
        if (coins <= 16000) return (4, 1);
        if (coins <= 20000) return (4, 4);
        return (2, 8);
    }
  }

  static String label((int, int) cost) => [
    if (cost.$1 > 0) '${cost.$1} Timber',
    if (cost.$2 > 0) '${cost.$2} Stone',
  ].join(' + ');
}
