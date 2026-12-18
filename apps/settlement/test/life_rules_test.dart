import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/world_creation.dart';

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
    expect(region.capital.colony.lifeRules, 1);
    expect(region.capital.colony.timeLabel, '06:00 · Morning');
    final restored = SettlementRegion.decode(region.encode());
    expect(restored.capital.colony.lifeRules, 1);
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
}
