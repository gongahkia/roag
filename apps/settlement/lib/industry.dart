part of 'region.dart';

// durable batches are keyed by building identity, including removed/history sites.
class IndustryBatch {
  final Place kind;
  int consumed = 0, completed = 0, served = 0, portions = 0;
  double progress = 0;
  bool crockSealed = false;
  int crocksOpened = 0;
  int ready(Colony colony) =>
      crockSealed && colony.season != Season.winter ? portions - 1 : portions;

  IndustryBatch(this.kind);
  bool get reserved => consumed > completed;
  Map<String, Object> toJson() => {
    'kind': kind.name,
    'consumed': consumed,
    'completed': completed,
    'served': served,
    'portions': portions,
    'progress': progress,
    if (crockSealed || crocksOpened > 0) 'harvest': [crockSealed, crocksOpened],
  };
}

class TownIndustry {
  static const foods = {
    Place.bakehouse,
    Place.communityKitchen,
    Place.foodStall,
  };
  static const crafts = {Place.alchemist, Place.jeweller, Place.tailor};
  static bool processor(Place? kind) => buffered(kind) || crafts.contains(kind);
  static bool buffered(Place? kind) => service(kind) || kind == Place.cistern;
  static bool service(Place? kind) =>
      foods.contains(kind) ||
      kind?.healthService == true ||
      kind == Place.wardrobe ||
      kind == Place.washPlace;
  static TradeGood input(Place kind) =>
      (kind == Place.wardrobe || kind == Place.washPlace)
      ? TradeGood.wares
      : (crafts.contains(kind) || kind == Place.cistern)
      ? TradeGood.materials
      : TradeGood.provisions;
  static double duration(Place kind) => crafts.contains(kind) ? 12 : 8;
  final Map<String, IndustryBatch> batches = {};

  int portions(String id) => batches[id]?.portions ?? 0;
  bool available(RegionalTown town, String id, Place kind) {
    // crafters need room for output. a cook or carer still needs to
    // attend a full counter to serve the waiting portions.
    if (crafts.contains(kind)) return budget(town, id, kind) > 0;
    final batch = batches[id];
    return (batch?.reserved ?? false) ||
        town.stock[input(kind)]! > 0 ||
        (batch?.ready(town.colony) ?? 0) > 0;
  }

  double budget(RegionalTown town, String id, Place kind) {
    final b = batches[id];
    final inputs = town.stock[input(kind)]! + (b?.reserved == true ? 1 : 0);
    final room = crafts.contains(kind)
        ? 24 - town.stock[TradeGood.wares]!
        : 4 - (b?.portions ?? 0);
    return math.max(
      0,
      math.min(inputs, room) * duration(kind) - (b?.progress ?? 0),
    );
  }

  void work(
    RegionalTown town,
    String id,
    Place kind,
    double seconds, {
    bool grainReserves = false,
  }) {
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
        if (crafts.contains(kind)) {
          town.stock[TradeGood.wares] = town.stock[TradeGood.wares]! + 1;
          town.produced[TradeGood.wares] = town.produced[TradeGood.wares]! + 1;
        } else {
          b.portions++;
          if (kind == Place.communityKitchen &&
              grainReserves &&
              town.colony.season == Season.autumn &&
              !b.crockSealed &&
              b.portions >= 2) {
            b.crockSealed = true;
            town.chronicle.add(
              town.colony.clock,
              'The cook sealed a Harvest Crock. One shelf is set aside for two winter guests.',
            );
          }
        }
      }
    }
  }

  void serve(Colony colony, String id, Resident person) {
    final b = batches[id];
    if (b == null ||
        b.ready(colony) <= 0 ||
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
    person.socialProgress = 0;
    if (b.crockSealed && colony.season == Season.winter) {
      // opening the crock serves this diner and leaves the second helping on the shelf.
      b.crockSealed = false;
      b.crocksOpened++;
    } else {
      b.portions--;
    }
    b.served++;
    if (b.kind.healthService ||
        b.kind == Place.wardrobe ||
        b.kind == Place.washPlace) {
      person.careBenefitUntil = colony.clock + Rules.serviceBenefitDuration;
    } else {
      person.mealBenefitUntil = colony.clock + Rules.serviceBenefitDuration;
    }
  }

  bool treat(String id) {
    final b = batches[id];
    if (b == null || !b.kind.healthService || b.portions <= 0) return false;
    b.portions--;
    b.served++;
    return true;
  }

  String describe(RegionalTown town, String id) {
    final kind = town.colony.kind(id);
    if ([Place.foragingCamp, Place.rangerLodge].contains(kind)) {
      return 'Town Provisions: ${town.stock[TradeGood.provisions]}/24 · Town Materials: ${town.stock[TradeGood.materials]}/24. Goods and income require actual work.\n';
    }
    if (!processor(kind)) return '';
    final b = batches[id];
    if (crafts.contains(kind)) {
      return 'Materials: ${town.stock[TradeGood.materials]} · Wares: ${town.stock[TradeGood.wares]}/24 · '
          'Completed batches: ${b?.completed ?? 0} · Input units used: ${b?.consumed ?? 0}. '
          'One Material becomes one Ware after twelve productive seconds; a full store holds work.\n';
    }
    if (kind == Place.cistern) {
      return 'Materials: ${town.stock[TradeGood.materials]} · Ready maintenance: ${b?.portions ?? 0}/4 · Used charges: ${b?.served ?? 0}. Each charge supports twenty productive seconds through a staffed straight line.\n';
    }
    final harvest = b?.crockSealed != true
        ? ''
        : town.colony.season == Season.winter
        ? 'Harvest Crock ready for two winter guests. '
        : 'One shelf holds a Harvest Crock for winter. ';
    final label = kind == Place.washPlace
        ? 'Wash visits'
        : kind == Place.wardrobe
        ? 'Wardrobe fittings'
        : kind?.healthService == true
        ? 'Care visits'
        : 'Completed meals';
    return '${input(kind!) == TradeGood.wares ? 'Wares' : 'Provisions'}: ${town.stock[input(kind)]} · Prepared servings: ${b?.ready(town.colony) ?? 0}/4 · '
        '$label: ${b?.served ?? 0} · Input units used: ${b?.consumed ?? 0}. '
        '${harvest}Service requires a present worker and an actual six-second visit.\n';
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
    var crafted = 0;
    for (final entry in (raw['batches'] as Map).entries) {
      final d = entry.value;
      if (entry.key is! String ||
          entry.key.length > 64 ||
          d is! Map ||
          d.length != (d.containsKey('harvest') ? 7 : 6)) {
        bad();
      }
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
      if (d.containsKey('harvest')) {
        final harvest = d['harvest'];
        if (kind != Place.communityKitchen ||
            harvest is! List ||
            harvest.length != 2 ||
            harvest[0] is! bool ||
            harvest[1] is! int) {
          bad();
        }
        b.crockSealed = harvest[0];
        b.crocksOpened = harvest[1];
        if (b.crocksOpened < 0 ||
            b.crocksOpened > b.served ||
            b.crocksOpened + (b.crockSealed ? 1 : 0) >= b.completed ||
            (b.crockSealed && b.portions == 0) ||
            (!b.crockSealed && b.crocksOpened == 0)) {
          bad();
        }
      }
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
          (buffered(kind)
              ? b.served + b.portions != b.completed + b.crocksOpened
              : b.served != 0 || b.portions != 0) ||
          b.reserved != (b.progress > 0)) {
        bad();
      }
      if (crafts.contains(kind)) crafted += b.completed;
      consumed[input(kind)] = consumed[input(kind)]! + b.consumed;
      batches[entry.key] = b;
    }
    if (crafted > town.produced[TradeGood.wares]!) bad();
    for (final g in TradeGood.values) {
      if (consumed[g]! > town.produced[g]!) bad();
    }
  }
}
