import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roag_settlement/almanac_dialog.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/resident_identity.dart';
import 'package:roag_settlement/technology.dart';
import 'package:roag_settlement/world_creation.dart';

import 'goal11_trade_test.dart' show commerceFixture, runUntil, cash, minted;
import 'technology_test.dart' show learn;

void main() {
  test('almanac records sightings once and validates saved data', () {
    final r = commerceFixture();
    r.almanac.enabled = true;
    r.collectAlmanac();
    expect(r.almanac.knows('terrain:ground'), true);
    expect(r.almanac.knows('road:dirt'), true);
    expect(r.almanac.knows('people:human'), true);
    expect(r.almanac.knows('fauna:hippo'), false);
    r.capital.colony.natureObserved.add('hippo');
    r.collectAlmanac();
    r.capital.colony.natureObserved.clear();
    expect(r.almanac.knows('fauna:hippo'), true);
    final saved = r.encode();
    expect(SettlementRegion.decode(saved).encode(), saved);
    final map = jsonDecode(saved) as Map<String, dynamic>;
    for (final invalid in [
      ['terrain:ground', 'terrain:ground'],
      ['../../missing'],
      [7],
    ]) {
      map['almanac'] = invalid;
      expect(
        () => SettlementRegion.decode(jsonEncode(map)),
        throwsFormatException,
      );
    }
  });

  testWidgets('almanac search follows researched items and recorded sightings', (
    tester,
  ) async {
    final r = const WorldDraft(
      '202',
      EnvironmentPreset.plains,
      PlayMode.creative,
    ).createRegion(paidTechnology: true);
    r.almanac.enabled = true;
    r.collectAlmanac();
    await tester.pumpWidget(MaterialApp(home: AlmanacDialog(r, {})));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Loom Weight');
    await tester.pump();
    expect(find.text('No matching entries.'), findsOneWidget);
    learn(r, Technology.loomWeight);
    await tester.pump(const Duration(seconds: 2));
    expect(
      find.descendant(
        of: find.byType(ListTile),
        matching: find.text('Loom Weight'),
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'hippo');
    await tester.pump();
    // Creative already lists the Hippo Sanctuary; the animal needs a sighting.
    expect(
      find.descendant(of: find.byType(ListTile), matching: find.text('Hippo')),
      findsNothing,
    );
    r.almanac.see('fauna:hippo');
    await tester.pump(const Duration(seconds: 2));
    expect(
      find.descendant(of: find.byType(ListTile), matching: find.text('Hippo')),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    int rows() => tester
        .widget<ListView>(find.byType(ListView))
        .childrenDelegate
        .estimatedChildCount!;
    final discoveredRows = rows();
    tester
        .widget<FilterChip>(
          find.widgetWithText(FilterChip, 'Show undiscovered'),
        )
        .onSelected!(true);
    await tester.pump();
    expect(rows() - discoveredRows, inInclusiveRange(1, 7));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('every individual sprite has two reader-facing Almanac fields', () {
    final frames =
        jsonDecode(File('assets/almanac.json').readAsStringSync()) as Map;
    final manifest =
        jsonDecode(File('assets/manifest.json').readAsStringSync()) as Map;
    expect(frames.keys, unorderedEquals((manifest['frames'] as Map).keys));
    final internal = RegExp(
      r'urizen-onebit|\br\d+-c\d+\b|\bv\d+\b',
      caseSensitive: false,
    );
    for (final frame in frames.entries) {
      final copy = frame.value['almanac'] as List;
      expect(copy, hasLength(2), reason: frame.key);
      expect(copy.every((text) => text is String && text.isNotEmpty), isTrue);
      expect(copy.join(' '), isNot(matches(internal)), reason: frame.key);
    }
    expect(
      frames['person-longhair-v1-teal']['almanac'][0],
      'Long-haired villager in river blue',
    );
    expect(frames['food-r17-c011']['almanac'][0], 'Blueberry cluster');
  });

  test('sprite index includes every bundled individual sprite', () {
    final manifest =
        jsonDecode(File('assets/manifest.json').readAsStringSync()) as Map;
    final frames = (manifest['frames'] as Map).values
        .map((f) => f['file'])
        .toSet();
    final textures = Directory('assets/images')
        .listSync()
        .where(
          (file) =>
              file.path.endsWith('.png') && !file.path.endsWith('-atlas.png'),
        )
        .map((file) => file.path.substring('assets/'.length))
        .toSet();
    expect(frames, containsAll(textures));
  });

  test('trading posts are available through patrons without consuming a district charter', () {
    final r =
        const WorldDraft(
            '202',
            EnvironmentPreset.plains,
            PlayMode.survival,
          ).createRegion(paidTechnology: true, livingTowns: true)
          ..enableConnectedCharters();
    expect(r.tradePostSites, isEmpty);
    r.capital.stage = DevelopmentStage.town;
    final site = r.tradePostSites.first;
    final before = r.capital.colony.session.money;
    expect(r.charterTradePost(site.id), true);
    expect(r.discovered, contains(site.id));
    expect(r.charterDistricts, isEmpty);
    expect(
      r.towns[site.id]!.colony.session.money,
      SettlementRegion.foundingAllocation,
    );
    expect(
      r.capital.colony.session.money,
      before - SettlementRegion.foundingCost,
    );
    expect(r.charterTradePost(site.id), false);
    expect(SettlementRegion.decode(r.encode()).encode(), r.encode());
  });

  test('real exports satisfy the patron once with no extra money created', () {
    final r = commerceFixture(), capital = r.capital.siteId;
    final startCash = cash(r), startMint = minted(r);
    expect(r.civicOffers(capital), contains(CivicMandate.grain));
    expect(r.acceptCivicOrder(capital, CivicMandate.grain), true);
    expect(r.acceptCivicOrder(capital, CivicMandate.grain), false);
    runUntil(
      r,
      () => r.shipments.values.any(
        (s) =>
            s.good == TradeGood.provisions &&
            s.origin == capital &&
            s.state == ShipmentState.transit,
      ),
    );
    expect(r.activeCivicOrder(capital)!.delivered, 0);
    final before = r.encode();
    final copy = SettlementRegion.decode(before);
    expect(copy.encode(), before);
    runUntil(r, () => r.civicOrders(capital).single.complete, limit: 1600);
    runUntil(
      copy,
      () => copy.civicOrders(capital).single.complete,
      limit: 1600,
    );
    expect(r.encode(), copy.encode());
    expect(
      r.history.where((e) => e['kind'] == 'civic-order-complete'),
      hasLength(1),
    );
    expect(r.capital.colony.productionBonus!(Place.garden), 1.1);
    expect(cash(r) - startCash, minted(r) - startMint);
  });

  test('expanded name pools are deterministic and old patron naming stays readable', () {
    final names = List.generate(
      1000,
      (i) => ResidentIdentity.variedName('demo:home-$i'),
    );
    expect(names.toSet().length, greaterThan(940));
    expect(names.every(ResidentIdentity.validName), true);
    expect(
      names,
      List.generate(1000, (i) => ResidentIdentity.variedName('demo:home-$i')),
    );
    final old = const WorldDraft(
      '203',
      EnvironmentPreset.plains,
      PlayMode.survival,
    ).createRegion();
    old.variedNames = true;
    final fresh = const WorldDraft(
      '203',
      EnvironmentPreset.plains,
      PlayMode.survival,
    ).createRegion(livingTowns: true);
    expect(fresh.capital.name, isNot(old.capital.name));
    final site = fresh.geography.sites[1];
    expect(fresh.patronAt(site.id).style, isNot(old.patronAt(site.id).style));
    expect(
      SettlementRegion.decode(old.encode()).patronAt(site.id).style,
      old.patronAt(site.id).style,
    );
    expect(
      SettlementRegion.decode(fresh.encode()).patronAt(site.id).style,
      fresh.patronAt(site.id).style,
    );
  });
}
