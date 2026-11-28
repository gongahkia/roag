part of 'region.dart';

// durable batches are keyed by building identity, including removed/history sites.
class IndustryBatch {
  final Place kind;
  int consumed = 0, completed = 0, served = 0, portions = 0;
  double progress = 0;
  IndustryBatch(this.kind);
  bool get reserved => consumed > completed;
  Map<String, Object> toJson() => {
    'kind': kind.name,
    'consumed': consumed,
    'completed': completed,
    'served': served,
    'portions': portions,
    'progress': progress,
  };
}

class TownIndustry {
  static const foods = {
    Place.bakehouse,
    Place.communityKitchen,
    Place.foodStall,
  };
  static bool processor(Place? kind) => foods.contains(kind);
  static bool service(Place? kind) => foods.contains(kind);
  static TradeGood input(Place kind) => TradeGood.provisions;
  static double duration(Place kind) => 8;
  final Map<String, IndustryBatch> batches = {};

  int portions(String id) => batches[id]?.portions ?? 0;
  bool available(RegionalTown town, String id, Place kind) =>
      (batches[id]?.reserved ?? false) ||
      town.stock[input(kind)]! > 0 ||
      portions(id) > 0;
  double budget(RegionalTown town, String id, Place kind) {
    final b = batches[id];
    final inputs = town.stock[input(kind)]! + (b?.reserved == true ? 1 : 0);
    final room = 4 - (b?.portions ?? 0);
    return math.max(
      0,
      math.min(inputs, room) * duration(kind) - (b?.progress ?? 0),
    );
  }

  void work(RegionalTown town, String id, Place kind, double seconds) {
    if (town.colony.kind(id) != kind ||
        town.colony.workers(id) == 0 ||
        town.colony.placeAccess(id) == null ||
        seconds <= 0 ||
        seconds > budget(town, id, kind) + 1e-6) {
      throw StateError('Invalid supplied-work budget.');
    }
    final b = batches.putIfAbsent(id, () => IndustryBatch(kind));
    var remaining = seconds;
    while (remaining > 1e-9) {
      if (!b.reserved) {
        if (town.stock[input(kind)]! <= 0) {
          throw StateError('Missing batch input.');
        }
        town.stock[input(kind)] = town.stock[input(kind)]! - 1;
        b.consumed++;
      }
      final used = math.min(remaining, duration(kind) - b.progress);
      b.progress += used;
      remaining -= used;
      if (b.progress >= duration(kind) - 1e-9) {
        b.progress = 0;
        b.completed++;
        b.portions++;
      }
    }
  }

  void serve(Colony colony, String id, Resident person) {
    final b = batches[id];
    if (b == null ||
        b.portions <= 0 ||
        !service(b.kind) ||
        !identical(colony.actor(person.homeId), person) ||
        !person.active ||
        !person.arrived ||
        person.moving ||
        person.sheltered ||
        person.activity != Activity.socialising ||
        person.destination != id ||
        person.cell != colony.placeAccess(id) ||
        person.socialProgress < Rules.socialDuration ||
        !colony.staffed(id)) {
      return;
    }
    b.portions--;
    b.served++;
    person.mealBenefitUntil = colony.clock + 75;
  }

  String describe(RegionalTown town, String id) {
    final kind = town.colony.kind(id);
    if (!processor(kind)) return '';
    final b = batches[id];
    return 'Provisions: ${town.stock[input(kind!)]} · Prepared servings: ${b?.portions ?? 0}/4 · '
        'Completed meals: ${b?.served ?? 0} · Input units used: ${b?.consumed ?? 0}. '
        'Meals require a present worker and an actual six-second visit.\n';
  }

  Map<String, Object> toJson() => {
    'version': 1,
    'batches': {for (final e in batches.entries) e.key: e.value.toJson()},
  };
  void restore(dynamic raw, RegionalTown town) {
    Never bad() => throw const FormatException('Invalid industry checkpoint.');
    if (raw is! Map ||
        raw.length != 2 ||
        raw['version'] != 1 ||
        raw['batches'] is! Map ||
        raw['batches'].length > 20000) {
      bad();
    }
    final consumed = <TradeGood, int>{for (final g in TradeGood.values) g: 0};
    for (final entry in (raw['batches'] as Map).entries) {
      final d = entry.value;
      if (entry.key is! String || d is! Map || d.length != 6) bad();
      final kinds = Place.values.where(
        (p) => p.name == d['kind'] && processor(p),
      );
      if (kinds.length != 1) bad();
      final kind = kinds.single,
          m = RegExp('^${kind.name}-([1-9][0-9]*)\$').firstMatch(entry.key);
      if (m == null || int.parse(m[1]!) >= town.colony.world.nextCottageId) {
        bad();
      }
      if (town.colony.world.places.containsKey(entry.key) &&
          town.colony.kind(entry.key) != kind) {
        bad();
      }
      int integer(String key, int max) {
        final n = d[key];
        if (n is! int || n < 0 || n > max) bad();
        return n;
      }

      final b = IndustryBatch(kind)
        ..consumed = integer('consumed', 1000000000)
        ..completed = integer('completed', 1000000000)
        ..served = integer('served', 1000000000)
        ..portions = integer('portions', 4);
      final progress = d['progress'];
      if (progress is! num ||
          !progress.isFinite ||
          progress < 0 ||
          progress >= duration(kind)) {
        bad();
      }
      b.progress = progress.toDouble();
      if (b.consumed < b.completed ||
          b.consumed > b.completed + 1 ||
          b.served + b.portions != b.completed ||
          b.reserved != (b.progress > 0)) {
        bad();
      }
      consumed[input(kind)] = consumed[input(kind)]! + b.consumed;
      batches[entry.key] = b;
    }
    for (final g in TradeGood.values) {
      if (consumed[g]! > town.produced[g]!) bad();
    }
  }
}
