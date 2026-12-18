import 'model.dart';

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
