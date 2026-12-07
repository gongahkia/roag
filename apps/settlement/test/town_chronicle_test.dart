import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/special_event.dart';
import 'package:roag_settlement/town_chronicle.dart';
import 'package:roag_settlement/town_life_dialog.dart';

import 'colony_test.dart' show village;

void main() {
  test('resident news records actual outcomes and round-trips apart from simulation', () {
    final region = SettlementRegion.fromColony(village());
    final control = SettlementRegion.decode(region.encode());
    control.capital.colony.onTownNews = null;
    expect(
      SettlementRegion.decode(region.encode()).capital.chronicle.entries,
      isEmpty,
    );
    expect(
      region.capital.colony.beginSpecial(SpecialKind.rain, fixture: true),
      isTrue,
    );
    expect(
      control.capital.colony.beginSpecial(SpecialKind.rain, fixture: true),
      isTrue,
    );
    for (var tick = 0; tick < 2400; tick++) {
      region.update(.05);
      control.update(.05);
    }
    final entries = region.capital.chronicle.entries;
    expect(entries.first.text, contains('A shower swept through town'));
    for (final resident in region.capital.colony.people.values) {
      expect(
        entries.where(
          (e) => e.text == '${resident.name} reached their new home.',
        ),
        hasLength(1),
      );
    }
    expect(
      entries.where((e) => e.text.contains('finished a shift')),
      isNotEmpty,
    );
    expect(
      entries.where((e) => e.text.contains('spent time with neighbours')),
      isNotEmpty,
    );
    expect(region.capital.colony.encode(), control.capital.colony.encode());
    final restored = SettlementRegion.decode(region.encode());
    expect(restored.capital.chronicle.entries, orderedEquals(entries));
    expect(restored.encode(), region.encode());
  });

  test('chronicle bounds retained news and rejects invalid checkpoints', () {
    final journal = TownChronicle();
    for (var i = 0; i <= TownChronicle.capacity; i++) {
      journal.add(i.toDouble(), 'Town news $i');
    }
    expect(journal.entries, hasLength(TownChronicle.capacity));
    expect(journal.entries.first.at, 1);
    expect(
      () => TownChronicle().restore(journal.toJson(), 0),
      throwsFormatException,
    );
    expect(
      () => TownChronicle().restore([
        [0, ''],
      ], 1),
      throwsFormatException,
    );
  });

  test('notable entries stay distinct from ordinary news after reload', () {
    final region = SettlementRegion.fromColony(village());
    final town = region.capital;
    town.chronicle.add(0, 'Ida finished a shift at the Farm.');
    expect(
      town.colony.beginSpecial(SpecialKind.harvest, fixture: true),
      isTrue,
    );
    region.remember(
      'regional-interruption',
      town.siteId,
      'Rockfall closed the pass.',
    );
    region.remember(
      'technology-learned',
      town.siteId,
      'The town learned Roadworks.',
    );
    final actual = townNews(region, town);
    expect(actual, hasLength(4));
    expect(
      {for (final entry in actual) entry.text: entry.tone},
      {
        'Ida finished a shift at the Farm.': NewsTone.routine,
        SpecialEvent.newsFor(SpecialKind.harvest): NewsTone.good,
        'Rockfall closed the pass.': NewsTone.warning,
        'The town learned Roadworks.': NewsTone.milestone,
      },
    );
    final restored = SettlementRegion.decode(region.encode());
    expect(townNews(restored, restored.capital), actual);
  });
}
