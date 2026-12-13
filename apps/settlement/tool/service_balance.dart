// Four days on the same disposable street. Only the buildings, occupants,
// walking distance, season and weather change between trials.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/colony_test.dart' show paint;
import '../test/habitat_fixture.dart';

enum Street { kitchen, park, hall, apothecary, both, farm, mixed }

Map<String, int> trial(
  Season season,
  WeatherKind weather,
  Street street,
  int homes,
  int offset,
) {
  final r = habitatTown(PlayMode.survival, populated: false)..setSpeed(1);
  final town = r.capital, c = town.colony;
  c.climate = Climate(
    c.world.seed,
    calendar: Calendar(initialSeason: season),
    fixedWeather: weather,
  );

  final farm = street == Street.farm || street == Street.mixed;
  final counters = <String>{};
  void counter(Tool kind, int x) {
    final site = Cell(x + offset, 16);
    paint(c, kind, site);
    counters.add(c.world.at(site).placeId!);
  }

  counter(
    street == Street.apothecary ? Tool.apothecary : Tool.communityKitchen,
    2,
  );
  if (street == Street.both || street == Street.mixed) {
    counter(Tool.apothecary, 3);
  }
  if (street != Street.kitchen && street != Street.both) {
    paint(c, street == Street.hall ? Tool.hall : Tool.green, const Cell(2, 13));
  }
  if (street == Street.mixed) paint(c, Tool.market, const Cell(6, 16));
  if (farm) paint(c, Tool.garden, const Cell(4, 16));
  paint(c, Tool.cottage, const Cell(2, 14), Cell(1 + homes, 14));
  const food = TradeGood.provisions;
  town.stock[food] = town.produced[food] = farm ? 0 : 24;

  final serve = c.onServiceVisit!, customers = <String>{};
  var meals = 0, care = 0, early = 0, waits = 0;
  double? first;
  c.onServiceVisit = (site, person) {
    final batch = town.industry.batches[site], before = batch?.served;
    final expiry = batch?.kind.healthService == true
        ? person.careBenefitUntil
        : person.mealBenefitUntil;
    serve(site, person);
    if (batch == null || batch.served == before) return;
    first ??= r.clock;
    customers.add(person.homeId);
    if (expiry > c.clock) early++;
    if (batch.kind.healthService) {
      care++;
    } else {
      meals++;
    }
  };

  final last = <String, Activity>{};
  const step = .05;
  for (var i = 0; i < 4 * Rules.day / step; i++) {
    r.update(step);
    if (r.pendingDiscovery case final d?) {
      expect(r.chooseDiscovery(d.milestone, d.choices.first.id), isTrue);
    }
    for (final p in c.people.values) {
      if (p.activity == Activity.socialWaiting &&
          last[p.homeId] != p.activity &&
          counters.contains(p.destination)) {
        waits++;
      }
      last[p.homeId] = p.activity;
    }
  }

  final save = r.encode(compactTerrain: true);
  expect(SettlementRegion.decode(save).encode(compactTerrain: true), save);
  final batches = town.industry.batches.values;
  final spent = batches.fold<int>(0, (n, b) => n + b.consumed);
  expect(town.stock[food]! + spent, town.produced[food]);
  expect(meals + care, batches.fold<int>(0, (n, b) => n + b.served));
  for (final b in batches) {
    expect(b.completed + b.crocksOpened, b.portions + b.served);
  }
  return {
    'meals': meals,
    'care': care,
    'reached': customers.length,
    'earlyRefresh': early,
    'waiting': waits,
    'first': first?.round() ?? 0,
    'spent': spent,
    'work': c.workEarned,
    'mood': c.happinessMean,
  };
}

void main() {
  test('seasonal service and supply balance', () {
    final destination = Platform.environment['SETTLEMENT_BALANCE_OUT'];
    if (destination == null || destination.trim().isEmpty) {
      throw StateError('Set SETTLEMENT_BALANCE_OUT to a disposable directory.');
    }
    final out = Directory(destination)..createSync(recursive: true);
    final rows = <String, Map<String, int>>{};
    for (final (season, weather) in [
      (Season.summer, WeatherKind.clear),
      (Season.spring, WeatherKind.rain),
      (Season.autumn, WeatherKind.clear),
      (Season.winter, WeatherKind.snow),
    ]) {
      for (final street in Street.values) {
        // Test the full chain with eight homes. At the middle distance the
        // kitchen would occupy the Farm lot.
        for (final (homes, offset) in [(3, 0), (6, 2), (8, 6)]) {
          if (street == Street.mixed && homes != 8 ||
              street == Street.farm && homes == 6) {
            continue;
          }
          rows['${season.name}-${street.name}-$homes'] = trial(
            season,
            weather,
            street,
            homes,
            offset,
          );
        }
      }
    }
    expect(rows, hasLength(72));
    File('${out.path}/service-balance.json')
        .writeAsStringSync(jsonEncode(rows));
    int sum(String field) => rows.values.fold(0, (n, v) => n + v[field]!);
    stdout.writeln(
      '${rows.length} towns · ${sum('meals')} meals · ${sum('care')} treatments · '
      '${rows.values.where((v) => v['reached'] == 0).length} unserved towns · '
      '${sum('earlyRefresh')} early repeats · ${sum('waiting')} waits',
    );
  }, timeout: const Timeout(Duration(minutes: 4)));
}
