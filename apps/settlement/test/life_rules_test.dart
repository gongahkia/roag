import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/world_creation.dart';

import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/goods.dart';

import 'colony_test.dart' show advance, paint, village;

void main() {
  test('the 24-hour cycle maps the 150s day onto clock hours from 06:00', () {
    const c = DayCycle.hours24;
    expect(c.labelAt(0), '06:00 · Morning');
    expect(c.labelAt(18.75), '09:00 · Day');
    expect(c.labelAt(75), '18:00 · Evening');
    expect(c.labelAt(100), '22:00 · Night');
    expect(c.labelAt(137.5), '04:00 · Night');
    expect(c.dayWork(3.125) && !c.dayWork(75), isTrue);
    expect(c.nightWork(87.5) && !c.nightWork(146.875), isTrue);
    // legacy worlds keep the original phases and show no clock.
    expect(DayCycle.legacy.labelAt(100), 'Evening');
    expect(DayCycle.legacy.labelAt(130), 'Night');
  });

  test('new worlds opt into life rules and keep them through a save', () {
    SettlementRegion create(bool life) => const WorldDraft(
      '202',
      EnvironmentPreset.plains,
    ).createRegion(lifeRules: life);
    expect(create(false).capital.colony.lifeRules, 0);
    final region = create(true);
    expect(region.capital.colony.lifeRules, Rules.lifeRulesVersion);
    expect(region.capital.colony.timeLabel, '06:00 · Morning');
    final restored = SettlementRegion.decode(region.encode());
    expect(restored.capital.colony.lifeRules, Rules.lifeRulesVersion);
  });

  test('night-shift workplaces are staffed only at night, others by day', () {
    final c = village(green: false)..lifeRules = 1;
    paint(c, Tool.path, const Cell(13, 15), const Cell(16, 15));
    paint(c, Tool.inn, const Cell(14, 14));
    expect(
      c.world.places.values.any((p) => c.world.at(p).place == Place.inn),
      isTrue,
    );
    var innShifts = 0, gardenShifts = 0;
    for (var tick = 0; tick < (3 * Rules.day / .05).round(); tick++) {
      c.update(.05);
      final t = c.timeOfDay;
      for (final r in c.people.values) {
        if (r.activity != Activity.working) continue;
        final place = c.kind(r.workId);
        if (place == Place.inn) {
          innShifts++;
          // mid-afternoon belongs to day workers only.
          expect(t < 30 || t > 70, isTrue, reason: 'inn staffed at $t');
        } else if (place == Place.garden) {
          gardenShifts++;
          expect(t < 105 || t > 140, isTrue, reason: 'garden staffed at $t');
        }
      }
    }
    expect(innShifts, greaterThan(0));
    expect(gardenShifts, greaterThan(0));
  });

  test('removing a road that would cut off a home is refused', () {
    final c = village(green: false);
    advance(c, 20);
    final r = c.people.values.firstWhere((r) => r.arrived);
    final door = c.world.access(c.world.cottages[r.homeId]!)!;
    // legacy worlds keep the old warning-only behaviour.
    expect(c.session.preview(Tool.remove, door).valid, isTrue);
    c.lifeRules = 1;
    final refused = c.session.preview(Tool.remove, door);
    expect(refused.valid, isFalse);
    expect(refused.message, startsWith('Blocked'));
    c.session.beginStroke(Tool.remove, door);
    expect(c.session.finishStroke(), isFalse);
    expect(c.world.at(door).path, isTrue);
    // an unused dead end can still be removed.
    paint(c, Tool.path, const Cell(12, 16), const Cell(12, 18));
    expect(c.session.preview(Tool.remove, const Cell(12, 18)).valid, isTrue);
  });

  group('Layer 1 vitals', () {
    test('legacy worlds never simulate vitals', () {
      final c = village()..lifeRules = 1;
      advance(c, Rules.day);
      expect(c.people.values.every((r) => r.energy == 100), isTrue);
    });

    test('activities change vitals, which survive a save exactly', () {
      final c = village()..lifeRules = 2;
      advance(c, Rules.day / 2); // 18:00, before the night's rest
      final people = c.people.values.where((r) => r.arrived).toList();
      expect(people.any((r) => r.energy < 100), isTrue);
      final restored = Colony.decode(c.encode());
      for (final r in people) {
        final s = restored.people[r.homeId]!;
        expect([s.energy, s.stress, s.health], [r.energy, r.stress, r.health]);
      }
      expect(c.vitalSummary(people.first), matches(r'^\w+ · \w+ · \w+$'));
    });

    test('in Survival an exhausted resident rests and earns nothing', () {
      final c = village()..lifeRules = 2;
      advance(c, 20);
      final r = c.people.values.firstWhere((r) => r.arrived);
      r.energy = 5;
      expect(c.vitalOutput(r), lessThan(1));
      expect(c.contributions(r)['Exhausted'], -10);
      final earned = r.earned;
      advance(c, 12);
      expect(r.activity, isNot(Activity.working));
      expect(r.earned, earned);
      advance(c, 40);
      expect(r.energy, greaterThan(5));
    });

    test('Creative shows states but never penalises', () {
      final c = village()..lifeRules = 2;
      c.session.unlimited = true;
      advance(c, 20);
      final r = c.people.values.firstWhere((r) => r.arrived)..energy = 5;
      expect(c.vitalOutput(r), 1);
      expect(c.vitalSpeed(r), 1);
      expect(c.contributions(r).containsKey('Exhausted'), isFalse);
      expect(c.vitalSummary(r), startsWith('Exhausted'));
    });
  });

  group('Layer 2a food', () {
    test('older life rules keep coin-paying farms and no food', () {
      final c = village()..lifeRules = 2;
      advance(c, Rules.day / 2);
      expect(c.food, isEmpty);
      expect(c.workEarned, greaterThan(0));
    });

    test('farms fill pantries instead of paying coins; saves are exact', () {
      final c = village()..lifeRules = 3;
      paint(c, Tool.granary, const Cell(11, 14));
      advance(c, Rules.day);
      final farm = c.places(Place.garden).single.key;
      final granary = c.places(Place.granary).single.key;
      final total =
          c.food.values.fold(0, (n, v) => n + v.length) +
          c.people.values.fold(0, (n, r) => n + r.carry.length);
      expect(total, greaterThan(0));
      expect(c.stored(granary), greaterThan(0), reason: 'the porter hauls');
      expect(c.foodProgress.containsKey(farm), isTrue);
      expect(c.workEarned, greaterThan(0), reason: 'the porter is paid');
      final people = c.people.values.where((r) => r.arrived).toList();
      expect(people.every((r) => r.fullness > 35), isTrue);
      expect(people.first.earned, 0, reason: 'farm work pays no coins');
      final restored = Colony.decode(c.encode());
      expect(restored.encode(), c.encode());
      for (final r in people) {
        expect(restored.people[r.homeId]!.fullness, r.fullness);
      }
      expect(c.vitalSummary(people.first), matches(r'· (Fed|Peckish)$'));
    });

    test('food spoils, granaries slow it and honey keeps', () {
      final c = village()..lifeRules = 3;
      paint(c, Tool.granary, const Cell(11, 14));
      advance(c, 1);
      final granary = c.places(Place.granary).single.key;
      c.food.clear();
      c.food['home:nowhere'] = [FoodUnit(Food.fish)];
      final pantry = c.pantryKey(c.people.keys.first);
      c.food[pantry] = [FoodUnit(Food.fish, 1), FoodUnit(Food.honey)];
      final kept = FoodUnit(Food.fish, 1);
      c.food[granary] = [kept];
      c.food['in:$granary'] = [FoodUnit(Food.milk, 1)]; // untouched store
      for (final r in c.people.values) {
        r
          ..fullness = 100
          ..lastFetch = c.clock; // no pantry runs during the check
      }
      advance(c, Rules.day / 24 * 1.5); // 90 game minutes
      expect(c.food.containsKey('home:nowhere'), isFalse);
      expect(c.food[pantry]!.map((u) => u.kind), [Food.honey]);
      expect(c.food[granary], contains(kept));
      expect(kept.fresh, closeTo(.5, .02), reason: 'a third of the pace');
      expect(c.foodSpoiled, greaterThanOrEqualTo(1));
      expect(c.food.containsKey('in:$granary'), isFalse);
    });

    test('hunger and taxes cost mood in Survival but not in Creative', () {
      final c = village()..lifeRules = 3;
      advance(c, 20);
      final r = c.people.values.firstWhere((r) => r.arrived)..fullness = 10;
      expect(c.vitalOutput(r), lessThan(1));
      expect(c.contributions(r)['Starving'], -10);
      expect(c.contributions(r)['Household tax'], -1);
      c.taxLevel = 3;
      expect(c.contributions(r)['Household tax'], -8);
      final taxed = c.taxEarned;
      advance(c, 10);
      expect(c.taxEarned, greaterThan(taxed));
      c.session.unlimited = true;
      expect(c.vitalOutput(r), 1);
      expect(c.contributions(r).containsKey('Starving'), isFalse);
      expect(c.vitalSummary(r), endsWith('Starving'));
    });
  });
}
