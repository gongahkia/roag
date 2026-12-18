part of 'colony.dart';

// Layer 2a food economy (Colony.lifeRules >= 3). Every unit sits in one store or
// in one resident's hands; residents walk it between stores.
extension FoodEconomy on Colony {
  bool get foodEnabled => lifeRules >= 3;
  bool get _foodPenalties => foodEnabled && !session.unlimited;

  String pantryKey(String home) => 'home:$home';
  int stored(String key) => food[key]?.length ?? 0;
  String storeSummary(String key) {
    final units = food[key] ?? const <FoodUnit>[];
    return units.isEmpty ? 'empty' : foodList(units);
  }

  int foodCapacity(String key) => key.startsWith('home:')
      ? FoodRules.pantry
      : key.startsWith('in:')
      ? FoodRules.input
      : kind(key) == Place.granary
      ? FoodRules.granary
      : FoodRules.shelf;

  bool _storeExists(String key) => key.startsWith('home:')
      ? world.cottages.containsKey(key.substring(5))
      : world.places.containsKey(
          key.startsWith('in:') ? key.substring(3) : key,
        );

  int get householdCount =>
      people.values.where((r) => r.active && r.arrived).length;
  int get taxPerDay =>
      householdCount * FoodRules.taxPerHouseholdDay[taxLevel.clamp(0, 3)];

  // oldest first, optionally raw ingredients only.
  List<FoodUnit> _take(String key, int n, {bool rawOnly = false}) {
    final list = food[key];
    final picked = <FoodUnit>[];
    if (list == null) return picked;
    for (var i = 0; i < list.length && picked.length < n;) {
      if (rawOnly && list[i].kind.prepared) {
        i++;
      } else {
        picked.add(list.removeAt(i));
      }
    }
    return picked;
  }

  // deposits what fits; the rest stays carried.
  void _deposit(Resident r, String key) {
    final space = foodCapacity(key) - stored(key);
    if (space <= 0 || r.carry.isEmpty) return;
    final moved = r.carry.take(space).toList();
    r.carry.removeRange(0, moved.length);
    food.putIfAbsent(key, () => []).addAll(moved);
  }

  bool _foodBlocked(String id, Place job) {
    final output = FoodRules.output(job);
    if (output == null) return false;
    if (stored(id) >= FoodRules.shelf) return true;
    if (FoodRules.processor(job) && stored('in:$id') == 0) return true;
    return season == Season.winter &&
        (job == Place.garden || job == Place.apiary);
  }

  void _produceFood(String id, Place job, double amount) {
    final output = FoodRules.output(job);
    if (output == null) return;
    var progress = (foodProgress[id] ?? 0) + amount;
    while (progress >= FoodRules.unitSeconds - 1e-9 &&
        stored(id) < FoodRules.shelf) {
      if (FoodRules.processor(job) && _take('in:$id', 1).isEmpty) break;
      food.putIfAbsent(id, () => []).add(FoodUnit(output));
      progress -= FoodRules.unitSeconds;
    }
    foodProgress[id] = progress.clamp(0.0, FoodRules.unitSeconds);
  }

  // nearest reachable store holding food; granaries and producer shelves only.
  String? _foodSource(
    Cell from, {
    bool rawOnly = false,
    bool shelvesOnly = false,
    bool granariesOnly = false,
    int minimum = 1,
    String? exclude,
  }) {
    String? best;
    var distance = double.infinity;
    for (final e in food.entries) {
      final id = e.key;
      if (id == exclude || id.contains(':')) continue;
      final place = kind(id);
      final granary = place == Place.granary;
      if (!granary && FoodRules.output(place) == null) continue;
      if (shelvesOnly && granary || granariesOnly && !granary) continue;
      final count = rawOnly
          ? e.value.where((u) => !u.kind.prepared).length
          : e.value.length;
      if (count < minimum) continue;
      final access = placeAccess(id);
      if (access == null) continue;
      final d = travelDistance(from, access);
      if (d < distance) {
        distance = d;
        best = id;
      }
    }
    return best;
  }

  String? _granaryWithSpace(Cell from) {
    String? best;
    var distance = double.infinity;
    for (final e in world.places.entries) {
      if (world.at(e.value).place != Place.granary) continue;
      if (stored(e.key) >= FoodRules.granary) continue;
      final access = placeAccess(e.key);
      if (access == null) continue;
      final d = travelDistance(from, access);
      if (d < distance) {
        distance = d;
        best = e.key;
      }
    }
    return best;
  }

  bool _haul(Resident r) {
    final target = r.haulTo;
    if (target != null && !target.startsWith('home:')) {
      final id = target.startsWith('in:') ? target.substring(3) : target;
      final access = placeAccess(id);
      if (access != null) {
        r.destination = id;
        if (go(r, access, Activity.hauling)) return true;
      }
    }
    r.haulTo = pantryKey(r.homeId);
    return goHome(r);
  }

  // decision hook: deliver carried food, then keep the home pantry stocked.
  bool _foodPreempt(Resident r) {
    if (!foodEnabled) return false;
    if (r.carry.isNotEmpty) return _haul(r);
    final starving = r.fullness < 15;
    if (!starving && phase == (nightWorker(r) ? 'Day' : 'Night')) return false;
    if (stored(pantryKey(r.homeId)) >= FoodRules.restock) return false;
    if (clock - r.lastFetch < _hour * 2) return false;
    r.lastFetch = clock;
    // granaries first so stored food rotates before it spoils.
    final source =
        _foodSource(r.cell, granariesOnly: true) ?? _foodSource(r.cell);
    if (source == null) return false;
    r.destination = source;
    r.haulTo = pantryKey(r.homeId);
    return go(r, placeAccess(source)!, Activity.fetching);
  }

  // working hook: porters and cooks leave the post to move food.
  bool _foodWork(Resident r, Place job) {
    if ((clock / .05).round() % 20 != 0) return false; // once per second
    final id = r.workId!;
    String? source;
    if (job == Place.granary) {
      if (stored(id) >= FoodRules.granary) return false;
      source = _foodSource(r.cell, shelvesOnly: true, minimum: 2);
      r.haulTo = id;
    } else if (FoodRules.processor(job)) {
      if (stored('in:$id') > 0 || stored(id) >= FoodRules.shelf) return false;
      source = _foodSource(r.cell, rawOnly: true, exclude: id);
      r.haulTo = 'in:$id';
    } else {
      return false;
    }
    if (source == null) {
      r.haulTo = null;
      return false;
    }
    r.destination = source;
    return go(r, placeAccess(source)!, Activity.fetching);
  }

  // shift end: carry the shelf home, or to a granary once the pantry is full.
  bool _shiftHaul(Resident r, Place job) {
    if (!foodEnabled || FoodRules.output(job) == null) return false;
    final pantry = pantryKey(r.homeId);
    final space = FoodRules.pantry - stored(pantry);
    final granary = space >= FoodRules.carry ? null : _granaryWithSpace(r.cell);
    // with no room at home or in a granary the food waits on the shelf.
    final picked = _take(
      r.workId!,
      granary == null ? math.min(FoodRules.carry, space) : FoodRules.carry,
    );
    if (picked.isEmpty) return false;
    r.carry.addAll(picked);
    r.haulTo = granary ?? pantry;
    return _haul(r);
  }

  void _fetched(Resident r) {
    final source = r.destination;
    final key = r.haulTo ?? pantryKey(r.homeId);
    final want = math.max(
      1,
      math.min(FoodRules.carry, foodCapacity(key) - stored(key)),
    );
    if (source != null && placeAccess(source) == r.cell) {
      r.carry.addAll(_take(source, want, rawOnly: key.startsWith('in:')));
    }
    r.destination = null;
    if (r.carry.isNotEmpty) {
      _haul(r);
      return;
    }
    r.haulTo = null;
    _returnOrHome(r, key);
  }

  void _delivered(Resident r) {
    final id = r.destination;
    final key = r.haulTo ?? pantryKey(r.homeId);
    if (id != null && placeAccess(id) == r.cell) _deposit(r, key);
    r.haulTo = null;
    if (r.carry.isNotEmpty) {
      r.haulTo = pantryKey(r.homeId);
      goHome(r);
      return;
    }
    if (id != null && id == r.workId && placeAccess(id) == r.cell) {
      r.activity = Activity.working; // porter or cook resumes the shift
      _countsDirty = true;
      return;
    }
    goHome(r);
  }

  // porters and cooks walk back to their post after an errand.
  void _returnOrHome(Resident r, String key) {
    final work = placeAccess(r.workId);
    if (work != null && (key == r.workId || key == 'in:${r.workId}')) {
      r.destination = r.workId;
      if (go(r, work, Activity.workTravel)) return;
    }
    goHome(r);
  }

  void _eat(Resident r, List<FoodUnit> from) {
    if (from.isEmpty) return;
    var i = from.indexWhere((u) => u.kind.prepared);
    if (i < 0) i = 0;
    final unit = from.removeAt(i);
    r.fullness = math.min(100, r.fullness + unit.kind.fill);
    if (unit.kind.prepared) r.stress = math.max(0, r.stress - 5);
  }

  bool _atHome(Resident r) {
    final home = world.cottages[r.homeId];
    return home != null &&
        r.route.isEmpty &&
        r.cell == world.access(home) &&
        (r.activity == Activity.home || r.activity == Activity.resting);
  }

  void _arrivedHome(Resident r) {
    if (!foodEnabled) return;
    final pantry = pantryKey(r.homeId);
    if (r.carry.isNotEmpty) {
      final units = r.carry.toList();
      r.carry.clear();
      food.putIfAbsent(pantry, () => []).addAll(units); // pantry cap is soft
      r.haulTo = null;
    }
    if (r.fullness < FoodRules.eatBelow) _eat(r, food[pantry] ?? []);
  }

  void _foodTick() {
    const step = 1 / _hour;
    for (final e in food.entries) {
      final rate = kind(e.key) == Place.granary ? FoodRules.granarySpoil : 1.0;
      final before = e.value.length;
      for (final u in e.value) {
        if (!u.kind.keeps) u.fresh -= step * rate;
      }
      e.value.removeWhere((u) => !u.kind.keeps && u.fresh <= 0);
      foodSpoiled += before - e.value.length;
    }
    food.removeWhere((k, v) => v.isEmpty || !_storeExists(k));
    foodProgress.removeWhere((k, _) => !world.places.containsKey(k));
    familyHunger.removeWhere((k, _) => !people.containsKey(k));
    if (taxLevel > 0) _earn(taxPerDay / Rules.day, tax: true);
    for (final r in people.values) {
      final before = r.carry.length;
      for (final u in r.carry) {
        if (!u.kind.keeps) u.fresh = math.max(0, u.fresh - step);
      }
      r.carry.removeWhere((u) => !u.kind.keeps && u.fresh <= 0);
      foodSpoiled += before - r.carry.length;
      if (!r.active || !r.arrived || r.activity == Activity.pending) continue;
      r.fullness = math.max(0, r.fullness - FoodRules.hungerPerHour * step);
      final pantry = food[pantryKey(r.homeId)];
      if (r.fullness < FoodRules.eatBelow && _atHome(r) && pantry != null) {
        _eat(r, pantry);
      } else if (r.fullness < 15) {
        _eat(r, r.carry); // a starving carrier eats on the way
      }
      final members = familyOf(r.homeId).length;
      if (members == 0) {
        familyHunger.remove(r.homeId);
        continue;
      }
      var owed =
          (familyHunger[r.homeId] ?? 0) +
          members * step / FoodRules.familyHoursPerUnit;
      while (owed >= 1 && pantry != null && pantry.isNotEmpty) {
        pantry.removeAt(0);
        owed -= 1;
      }
      familyHunger[r.homeId] = math.min(owed, 4);
    }
  }

  bool familyHungry(Resident r) => (familyHunger[r.homeId] ?? 0) >= 2;

  String hungerState(Resident r) => r.fullness < 15
      ? 'Starving'
      : r.fullness < 35
      ? 'Hungry'
      : r.fullness < 60
      ? 'Peckish'
      : 'Fed';

  double foodOutputFactor(Resident r) => !_foodPenalties
      ? 1
      : r.fullness < 15
      ? .6
      : r.fullness < 35
      ? .85
      : 1;

  Map<String, Object?> foodJson() => {
    'food': {
      for (final e in food.entries)
        e.key: [for (final u in e.value) u.toJson()],
    },
    if (foodProgress.isNotEmpty) 'foodProgress': foodProgress,
    if (familyHunger.isNotEmpty) 'familyHunger': familyHunger,
    'tax': taxLevel,
    if (taxEarned > 0) 'taxEarned': taxEarned,
    if (foodSpoiled > 0) 'foodSpoiled': foodSpoiled,
  };

  void restoreFood(Map d) {
    final stores = d['food'];
    if (stores != null) {
      if (stores is! Map) throw const FormatException('Invalid food.');
      for (final e in stores.entries) {
        final units = e.value;
        if (e.key is! String || units is! List) {
          throw const FormatException('Invalid food.');
        }
        food[e.key as String] = [for (final u in units) FoodUnit.decode(u)];
      }
    }
    Map<String, double> numbers(Object? v, double max) {
      final out = <String, double>{};
      if (v == null) return out;
      if (v is! Map) throw const FormatException('Invalid food.');
      for (final e in v.entries) {
        final n = e.value;
        if (e.key is! String || n is! num || n < 0 || n > max) {
          throw const FormatException('Invalid food.');
        }
        out[e.key as String] = n.toDouble();
      }
      return out;
    }

    int whole(String key, int max) {
      final n = d[key];
      if (n is! int || n < 0 || n > max) {
        throw const FormatException('Invalid food.');
      }
      return n;
    }

    foodProgress.addAll(numbers(d['foodProgress'], FoodRules.unitSeconds));
    familyHunger.addAll(numbers(d['familyHunger'], 4));
    if (d['tax'] != null) taxLevel = whole('tax', 3);
    if (d['taxEarned'] != null) taxEarned = whole('taxEarned', 1000000000000);
    if (d['foodSpoiled'] != null) {
      foodSpoiled = whole('foodSpoiled', 1000000000);
    }
  }
}
