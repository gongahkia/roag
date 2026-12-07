import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;

SettlementRegion start([PlayMode mode = PlayMode.survival]) => WorldDraft(
  '202',
  EnvironmentPreset.plains,
  mode,
).createRegion(guidedConstruction: true, ecologicalTerrain: true);

void main() {
  test(
    'Village issues three choices once, even if the player cannot afford them',
    () {
      final region = start();
      final before = region.encode();
      expect(region.issueLandOffer(), isFalse);
      expect(region.unlockRegion('site-01'), isFalse);
      expect(region.encode(), before);
      region.capital.stage = DevelopmentStage.village;
      region.capital.colony.session.money = 0;
      expect(region.issueLandOffer(), isTrue);
      expect(region.offeredRegions.map((site) => site.id), [
        'site-01',
        'site-02',
        'site-03',
      ]);
      expect(region.unannouncedLandOffer, isTrue);
      region.announceLandOffer();
      final saved = region.encode();
      final restored = SettlementRegion.decode(saved);
      expect(restored.hasLandOffer, isTrue);
      expect(restored.unannouncedLandOffer, isFalse);
      expect(restored.issueLandOffer(), isFalse);
      expect(restored.encode(), saved);
    },
  );

  test(
    'buying the third option charges once and persists a separate linked town',
    () {
      final region = start();
      final capital = region.capital;
      capital.stage = DevelopmentStage.village;
      capital.colony.session.money = SettlementRegion.foundingCost - 1;
      expect(region.issueLandOffer(), isTrue);
      final refused = region.encode();
      expect(region.unlockRegion('site-03'), isFalse);
      expect(region.encode(), refused);

      capital.colony.session.money++;
      final originalWorld = capital.colony.world;
      expect(region.unlockRegion('site-03'), isTrue);
      expect(region.unlockRegion('site-03'), isFalse);
      expect(region.hasLandOffer, isFalse);
      expect(region.issueLandOffer(), isFalse);
      expect(capital.colony.session.money, 0);
      expect(capital.foundingSpent, SettlementRegion.foundingCost);
      expect(capital.colony.world, same(originalWorld));
      final newTown = region.towns['site-03']!;
      expect(newTown.colony.session.money, SettlementRegion.foundingAllocation);
      expect(
        newTown.colony.world.generation!.preset,
        EnvironmentPreset.pineUplands,
      );
      expect(
        region.geography.path('site-00', 'site-03', known: region.discovered),
        ['link-0-3'],
      );
      expect(
        SettlementRegion.decode(region.encode()).encode(),
        region.encode(),
      );
    },
  );

  test('a subsequent charter needs a new completed regional delivery', () {
    final region = start();
    region.capital.stage = DevelopmentStage.village;
    expect(region.issueLandOffer(), isTrue);
    expect(region.unlockRegion('site-01'), isTrue);
    expect(region.issueLandOffer(), isFalse);
    final route = RegionalTradeRoute(
      'trade-site-00-site-01',
      'site-00',
      'site-01',
      'site-00',
      0,
    );
    region.tradeRoutes[route.id] = route;
    expect(region.issueLandOffer(), isFalse);
    route.deliveries++;
    expect(region.issueLandOffer(), isTrue);
    expect(
      region.offeredRegions.map((site) => site.id),
      isNot(contains('site-01')),
    );
  });

  test(
    'Creative unlocks for free and keeps previously charted sites available',
    () {
      final region = start(PlayMode.creative);
      final money = region.capital.colony.session.money;
      expect(region.issueLandOffer(), isFalse);
      for (var x = 2; x <= 5; x++) {
        paint(region.capital.colony, Tool.cottage, Cell(x, 14));
      }
      expect(region.discover('site-01'), isTrue);
      expect(region.issueLandOffer(), isTrue);
      expect(region.offeredRegions.map((site) => site.id), contains('site-01'));
      expect(region.unlockRegion('site-01'), isTrue);
      expect(region.capital.colony.session.money, money);
      expect(region.towns['site-01']!.colony.session.unlimited, isTrue);
      expect(
        region.offeredRegions.map((site) => site.id),
        isNot(contains('site-01')),
      );
    },
  );
}
