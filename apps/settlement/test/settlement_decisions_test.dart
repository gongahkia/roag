import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/technology.dart';

import 'colony_test.dart' show paint;
import 'goal11_trade_test.dart' show commerceFixture, runUntil;
import 'technology_test.dart' show learn, start;

void main() {
  test(
    'paying for a pending study removes just that grant without rerolling',
    () {
      final r = start();
      r.capital.stage = DevelopmentStage.village;
      learn(r, Technology.commons);
      r.discoveryMilestones.add('first');
      r.pendingDiscovery = DiscoveryOffer('first', r.clock, [
        Discovery.commons,
        Discovery.harvest,
      ]);
      final rng = r.discoveryRng;
      final before = r.treasury;
      expect(r.researchTechnology(Technology.councilCharter), isTrue);
      expect(r.researchTechnology(Technology.councilCharter), isFalse);
      expect(r.treasury, before - Technology.councilCharter.cost);
      final copy = SettlementRegion.decode(r.encode());
      expect(copy.pendingDiscovery!.choices, [Discovery.harvest]);
      expect(copy.discoveryRng, rng);
      expect(copy.chooseDiscovery('first', Discovery.commons.id), isFalse);
      expect(copy.chooseDiscovery('first', Discovery.harvest.id), isTrue);
      expect(copy.chooseDiscovery('first', Discovery.harvest.id), isFalse);
      expect(
        copy.active.colony.productionBonus!(Place.garden),
        closeTo(1.15, 1e-9),
      );
    },
  );

  test(
    'upgrading a stale single-choice letter leaves a usable opportunity',
    () {
      final r = start();
      r.capital.stage = DevelopmentStage.village;
      learn(r, Technology.councilCharter);
      r.discoveryMilestones.add('first');
      r.pendingDiscovery = DiscoveryOffer('first', 0, [Discovery.commons]);
      final copy = SettlementRegion.decode(r.encode())
        ..enableResearchConstruction();
      final choices = copy.pendingDiscovery!.choices;
      expect(choices, isNot(contains(Discovery.commons)));
      expect(choices, isNotEmpty);
      expect(copy.chooseDiscovery('first', choices.first.id), isTrue);
      expect(SettlementRegion.decode(copy.encode()).encode(), copy.encode());
    },
  );

  test('loaned residents keep their homes but leave the local labour pool until they return', () {
    final r = commerceFixture();
    final sender = r.capital, receiver = r.towns['site-01']!;
    paint(receiver.colony, Tool.garden, const Cell(4, 16));
    final c = sender.colony;
    runUntil(
      r,
      () =>
          r.workforceOffer(sender) != null &&
          c.workforce.volunteers().take(2).length == 2,
    );
    final request = r.workforceOffer(sender)!;
    expect(
      r.acceptWorkforce(sender, receiver.siteId, request.assignment),
      isTrue,
    );
    expect(
      r.acceptWorkforce(sender, receiver.siteId, request.assignment),
      isFalse,
    );
    runUntil(r, () => c.workforce.present == 2);
    final copy = SettlementRegion.decode(r.encode());
    final town = copy.capital.colony;
    final next = town.society.nextAt;
    runUntil(copy, () => town.society.nextAt > next);
    expect(town.society.labour, town.people.length - 2);
    expect(town.society.population, town.people.length);
    runUntil(copy, () => town.workforce.agreement == null);
    final returned = town.society.nextAt;
    runUntil(copy, () => town.society.nextAt > returned);
    expect(town.society.labour, town.people.length);
  });
}
