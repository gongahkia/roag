import 'dart:math' as math;

import 'colony.dart';
import 'model.dart';
import 'peoples.dart';
import 'residents.dart';
import 'rules.dart';

class CommunityState {
  int population = 0, labour = 0, employed = 0, productive = 0;
  double housing = 1, services = 0, satisfaction = 50;
  Map<String, Object> toJson() => {
    'population': population,
    'labour': labour,
    'employed': employed,
    'productive': productive,
    'housing': housing,
    'services': services,
    'satisfaction': satisfaction,
  };
}

// One bounded pass every five simulation seconds. Identities, real movement,
// work capacity and income remain owned by Colony; these are community totals,
// never additional workers or visual representatives.
class Society {
  bool initialised = false;
  double nextAt = 0, satisfaction = 50, anxiety = 10, relations = 60;
  double growthPressure = 0, housing = 1, serviceAccess = 0;
  int population = 0, labour = 0, employed = 0, productive = 0;
  int updateUs = 0;
  final Map<PeopleKind, CommunityState> communities = {};
  String get concern => anxiety >= 35
      ? 'People are uneasy. Repair damage, reconnect roads and provide reachable protection and Refuges.'
      : housing < .85
      ? 'Some homes are isolated or damaged. Connect and repair their infrastructure.'
      : labour > 0 && employed / labour < .65
      ? 'Newcomers need opportunities. Add reachable workplaces.'
      : serviceAccess < .65 && population > 0
      ? 'There are too few shared places to relax. Connect Parks, Halls or Commons.'
      : relations < 45
      ? 'Communities have unequal access. Shared facilities and connected jobs help cooperation recover.'
      : 'Shared services and stable connections support confidence. Keep room for newcomers.';

  double output(bool enabled) => !enabled || !initialised
      ? 1
      : (1 +
                ((satisfaction - 50) / 1000).clamp(-.025, .04) -
                (anxiety / 2500).clamp(0, .03) +
                ((relations - 60) / 4000).clamp(-.015, .015))
            .clamp(.95, 1.05);

  void update(Colony colony) {
    if (colony.clock + 1e-9 < nextAt) return;
    final watch = Stopwatch()..start();
    nextAt = colony.clock + 5;
    final groups = <PeopleKind, List<Resident>>{};
    for (final resident in colony.people.values) {
      groups.putIfAbsent(resident.peopleKind, () => []).add(resident);
    }
    final capacity = colony.venues
        .where(
          (p) => colony.staffed(p.key) && colony.placeAccess(p.key) != null,
        )
        .fold<int>(0, (n, p) => n + colony.socialCapacity(p.key));
    var housed = 0, served = 0;
    labour = employed = productive = 0;
    final oldPopulation = population;
    population = colony.people.length;
    growthPressure =
        (growthPressure * .98 +
                math.max(0, population - oldPopulation) /
                    math.max(4, population))
            .clamp(0, 1);
    final accessRates = <double>[];
    for (final entry in groups.entries) {
      final state = communities.putIfAbsent(entry.key, CommunityState.new);
      state.population = entry.value.length;
      state.labour = state.employed = state.productive = 0;
      var homes = 0, social = 0;
      for (final r in entry.value) {
        final connected = colony.connected(r) && colony.homeUsable(r);
        if (connected) homes++;
        if (connected && r.arrived) {
          state.labour++;
          if (r.workId != null &&
              colony.placeAccess(r.workId) != null &&
              colony.workSourceAvailable(r.workId) &&
              colony.world.activePaths.contains(r.cell)) {
            state.employed++;
            if (r.activity == Activity.working &&
                r.cell == colony.placeAccess(r.workId) &&
                r.route.isEmpty &&
                r.safetyRole == null) {
              state.productive++;
            }
          }
          if (colony.clock - r.lastSocial <= Rules.recent) social++;
        }
      }
      state.housing = homes / state.population;
      state.services =
          (social / state.population * .65 +
                  math.min(1, capacity / math.max(1, population)) *
                      state.housing *
                      .35)
              .clamp(0, 1);
      final target =
          20 +
          30 * state.housing +
          20 * state.employed / math.max(1, state.labour) +
          20 * state.services -
          anxiety * .1;
      state.satisfaction +=
          (target.clamp(10, 95) - state.satisfaction) * (5 / 600);
      housed += homes;
      served += social;
      labour += state.labour;
      employed += state.employed;
      productive += state.productive;
      accessRates.add(
        (state.services + state.employed / math.max(1, state.labour)) / 2,
      );
    }
    for (final entry in communities.entries.where(
      (e) => !groups.containsKey(e.key),
    )) {
      entry.value
        ..population = 0
        ..labour = 0
        ..employed = 0
        ..productive = 0
        ..housing = 1
        ..services = 0;
    }
    housing = population == 0 ? 1 : housed / population;
    serviceAccess = population == 0
        ? 0
        : (served / population * .65 +
                  math.min(1, capacity / population) * housing * .35)
              .clamp(0, 1);
    final damaged = colony.world.cottages.keys
        .followedBy(colony.world.places.keys)
        .where((id) => (colony.status(id)?.health ?? 100) < 100)
        .length;
    final recent = colony.incidentHistory
        .where((h) => h.damage > 0 && colony.clock - h.ends < 3 * Rules.day)
        .fold<double>(
          0,
          (n, h) => n + 14 * (1 - (colony.clock - h.ends) / (3 * Rules.day)),
        );
    final protection = colony.people.values.where(colony.ready).length;
    final shelter = colony
        .places(Place.refuge)
        .where((p) => colony.placeAccess(p.key) != null)
        .fold<int>(0, (n, p) => n + colony.shelterCapacity(p.key));
    final activeDanger =
        colony.incident != null &&
        ![
          IncidentKind.caravan,
          IncidentKind.groveCat,
        ].contains(colony.incident!.kind);
    final anxietyTarget =
        (5 +
                (1 - housing) * 28 +
                math.min(30, damaged * 5) +
                math.min(25, recent) +
                (activeDanger ? 28 : 0) +
                growthPressure * 10 -
                math.min(
                  10,
                  protection * 3 + shelter / math.max(1, population) * 4,
                ))
            .clamp(0, 90);
    anxiety += (anxietyTarget - anxiety) * (5 / 90);
    final disparity = accessRates.length < 2
        ? 0.0
        : accessRates.reduce(math.max) - accessRates.reduce(math.min);
    final relationsTarget =
        (45 +
                serviceAccess * 30 +
                housing * 10 -
                disparity * 25 -
                growthPressure * 10 +
                serviceAccess * (colony.communityStewardship?.call() ?? 0))
            .clamp(15, 95);
    relations += (relationsTarget - relations) * (5 / 900);
    final satisfactionTarget =
        (20 +
                housing * 30 +
                employed / math.max(1, labour) * 20 +
                serviceAccess * 20 +
                (colony.regionalMood?.call() ?? 0).clamp(0, 5) -
                anxiety * .1 -
                growthPressure * 5)
            .clamp(10, 95);
    satisfaction += (satisfactionTarget - satisfaction) * (5 / 600);
    initialised = true;
    updateUs = watch.elapsedMicroseconds;
  }

  Map<String, Object> toJson() => {
    'version': 1,
    'nextAt': nextAt,
    'satisfaction': satisfaction,
    'anxiety': anxiety,
    'relations': relations,
    'growthPressure': growthPressure,
    'housing': housing,
    'serviceAccess': serviceAccess,
    'population': population,
    'labour': labour,
    'employed': employed,
    'productive': productive,
    'communities': {
      for (final e in communities.entries) e.key.id: e.value.toJson(),
    },
  };
  factory Society.decode(dynamic raw, double clock) {
    Never bad() => throw const FormatException('Invalid community checkpoint.');
    if (raw is! Map ||
        raw['version'] != 1 ||
        raw['communities'] is! Map ||
        raw['communities'].length > PeopleKind.values.length) {
      bad();
    }
    double number(Map map, String key, double max) {
      final n = map[key];
      if (n is! num || !n.isFinite || n < 0 || n > max) bad();
      return n.toDouble();
    }

    int count(Map map, String key) {
      final n = map[key];
      if (n is! int || n < 0 || n > 100000) bad();
      return n;
    }

    final s = Society()..initialised = true;
    s.nextAt = number(raw, 'nextAt', clock + 5.001);
    s.satisfaction = number(raw, 'satisfaction', 100);
    s.anxiety = number(raw, 'anxiety', 100);
    s.relations = number(raw, 'relations', 100);
    s.growthPressure = number(raw, 'growthPressure', 1);
    s.housing = number(raw, 'housing', 1);
    s.serviceAccess = number(raw, 'serviceAccess', 1);
    s.population = count(raw, 'population');
    s.labour = count(raw, 'labour');
    s.employed = count(raw, 'employed');
    s.productive = count(raw, 'productive');
    for (final e in raw['communities'].entries) {
      final kind = PeopleKind.decode(e.key), value = e.value;
      if (value is! Map) bad();
      final c = CommunityState()
        ..population = count(value, 'population')
        ..labour = count(value, 'labour')
        ..employed = count(value, 'employed')
        ..productive = count(value, 'productive')
        ..housing = number(value, 'housing', 1)
        ..services = number(value, 'services', 1)
        ..satisfaction = number(value, 'satisfaction', 100);
      if (c.productive > c.employed ||
          c.employed > c.labour ||
          c.labour > c.population) {
        bad();
      }
      s.communities[kind] = c;
    }
    for (final (total, get) in <(int, int Function(CommunityState))>[
      (s.population, (c) => c.population),
      (s.labour, (c) => c.labour),
      (s.employed, (c) => c.employed),
      (s.productive, (c) => c.productive),
    ]) {
      if (s.communities.values.fold<int>(0, (n, c) => n + get(c)) != total) {
        bad();
      }
    }
    return s;
  }
  Society();
}
