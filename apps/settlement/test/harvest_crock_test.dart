import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/climate.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/technology.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;
import 'habitat_fixture.dart';
import 'local_village_test.dart' show advanceRegion;
import 'round2_habitats_test.dart' show until;
import 'technology_test.dart' show learn;

const kitchen = Cell(2, 16);

SettlementRegion autumn({bool research = true, int supplies = 2}) {
  final region = habitatTown(PlayMode.creative, populated: false);
  final town = region.capital;
  final colony = town.colony;
  colony.climate = Climate(
    colony.world.seed,
    calendar: const Calendar(initialSeason: Season.autumn, daysPerSeason: 2),
    fixedWeather: WeatherKind.clear,
  );
  if (research) learn(region, Technology.grainReserves);
  paint(colony, Tool.communityKitchen, kitchen);
  town.stock[TradeGood.provisions] = supplies;
  town.produced[TradeGood.provisions] = supplies;
  return region;
}

void addHouseholds(SettlementRegion region) {
  paint(
    region.capital.colony,
    Tool.cottage,
    const Cell(2, 14),
    const Cell(7, 14),
  );
}

void main() {
  test('a staffed kitchen saves only a surplus, after Grain Reserves', () {
    for (final (research, supplies) in [(false, 2), (true, 1), (true, 4)]) {
      final r = autumn(research: research, supplies: supplies);
      advanceRegion(r, 10);
      final t = r.capital;
      expect(t.industry.batches, isEmpty);
      expect(t.stock[TradeGood.provisions], supplies);
      addHouseholds(r);
      until(
        r,
        () => t.industry.batches.values.firstOrNull?.completed == supplies,
      );
      final b = t.industry.batches.values.single;
      expect(b.crockSealed, supplies == 4);
      expect(b.consumed, supplies);
      expect(b.portions + b.served, supplies);
      expect(b.ready(t.colony), b.portions - (b.crockSealed ? 1 : 0));
      expect(t.stock[TradeGood.provisions], 0);
      if (!b.crockSealed) expect(b.toJson(), isNot(contains('harvest')));
      expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
    }
  });

  test('one shelf waits through autumn and serves two real winter visits across reloads', () {
    final r = autumn();
    addHouseholds(r);
    final t = r.capital;
    final id = t.colony.world.at(kitchen).placeId!;
    until(r, () => t.industry.batches[id]?.reserved == true);
    final copy = SettlementRegion.decode(r.encode(compactTerrain: true));
    final town = copy.capital;
    final b = town.industry.batches[id]!;
    until(copy, () => b.crockSealed);
    expect(b.consumed, 2);
    expect(town.industry.describe(town, id), contains('Harvest Crock'));
    until(copy, () => b.served == 1);
    expect(town.colony.season, Season.autumn);
    expect(town.colony.servicePortions!(id), 0);
    expect(town.industry.available(town, id, Place.communityKitchen), isFalse);
    expect(b.portions, 1);
    final winter = SettlementRegion.decode(copy.encode());
    final first = winter.capital.industry.batches[id]!;
    advanceRegion(winter, 300 - winter.clock + 1);
    expect(winter.capital.colony.season, Season.winter);
    expect(first.served, 1);
    expect(winter.capital.colony.servicePortions!(id), 1);
    until(winter, () => first.crocksOpened == 1);
    expect(first.portions, 1);
    expect(first.served, 2);
    final last = SettlementRegion.decode(winter.encode());
    final second = last.capital.industry.batches[id]!;
    until(last, () => second.portions == 0);
    expect(second.served, 3);
    expect(second.crocksOpened, 1);
    expect(second.consumed, 2);
    expect(last.capital.stock[TradeGood.provisions], 0);
    expect(SettlementRegion.decode(last.encode()).encode(), last.encode());
  });

  test(
    'forged, malformed and unresearched reserves fail checkpoint validation',
    () {
      final r = autumn();
      addHouseholds(r);
      until(
        r,
        () =>
            r.capital.industry.batches.values.firstOrNull?.crockSealed == true,
      );
      final checkpoint = r.encode();
      for (final value in [
        null,
        42,
        [true],
        [true, -1],
        [true, 1],
        [false, 0],
        ['yes', 0],
      ]) {
        final raw = jsonDecode(checkpoint);
        raw['towns'][0]['industry']['batches'].values.single['harvest'] = value;
        expect(
          () => SettlementRegion.decode(jsonEncode(raw)),
          throwsFormatException,
        );
      }
      final raw = jsonDecode(checkpoint);
      raw['technologies'].remove(Technology.grainReserves.id);
      expect(
        () => SettlementRegion.decode(jsonEncode(raw)),
        throwsFormatException,
      );
    },
  );
}
