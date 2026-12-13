import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roag_settlement/civic_mandates_dialog.dart';
import 'package:roag_settlement/model.dart' show Cell;
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/region_map.dart';
import 'package:roag_settlement/special_event.dart';
import 'package:roag_settlement/town_chronicle.dart';
import 'package:roag_settlement/town_life_dialog.dart';

import 'colony_test.dart' show village;
import 'goal11_trade_test.dart' show commerceFixture;

void main() {
  testWidgets('regional badges show each town’s inbox count above its marker', (
    tester,
  ) async {
    final region = commerceFixture(connect: false);
    final home = region.capital, post = region.towns['site-01']!;
    final baseline = {
      for (final town in [home, post])
        town.siteId: RegionalLetter.pendingInbox(region, town),
    };
    for (final (town, x) in [(home, 4), (home, 5), (post, 7)]) {
      region.frontier.add(
        FrontierFind(town.siteId, -1, Cell(x, 16), FrontierKind.ruins)
          ..reportedAt = 0,
      );
    }
    expect(region.visit(post.siteId), isTrue);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RegionalMap(
            region: region,
            art: const {},
            selected: post.siteId,
            onSelect: (_) {},
          ),
        ),
      ),
    );
    final badges = find.byType(Badge);
    expect(badges, findsNWidgets(2));
    for (final (index, town) in [home, post].indexed) {
      final count = baseline[town.siteId]! + 2 - index;
      final badge = badges.at(index);
      expect(tester.widget<Badge>(badge).textStyle?.fontFamily, 'BigBlue');
      expect(
        find.descendant(of: badge, matching: find.text('$count')),
        findsOneWidget,
      );
      final marker = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.identifier == 'regional-${town.siteId}',
      );
      expect(tester.getCenter(badge).dy, lessThan(tester.getCenter(marker).dy));
      expect(
        tester.getCenter(badge).dx,
        closeTo(tester.getCenter(marker).dx, .01),
      );
    }
  });

  testWidgets('chronicle reuses visible rows and keeps search current', (
    tester,
  ) async {
    final region = SettlementRegion.fromColony(village());
    final town = region.active;
    for (var i = 0; i < TownChronicle.capacity; i++) {
      town.chronicle.add(i.toDouble(), 'Town news $i');
    }
    final scroll = ScrollController();
    final focus = FocusNode();
    addTearDown(scroll.dispose);
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TownChroniclePanel(
            region: region,
            town: town,
            controller: scroll,
            searchFocus: focus,
            header: const SizedBox.shrink(),
          ),
        ),
      ),
    );
    final recent = find.text('Town news 799');
    final row = tester.widget(recent);
    expect(find.text('Town news 1'), findsNothing);
    town.chronicle.add(800, 'The road reopened.');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('The road reopened.'), findsOneWidget);
    expect(tester.widget(recent), same(row));
    await tester.enterText(find.byType(TextField), 'news 147');
    await tester.pump();
    expect(find.text('Town news 147'), findsOneWidget);
    expect(recent, findsNothing);
    town.chronicle.add(801, 'Fresh news 147');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Fresh news 147'), findsOneWidget);
    expect(find.text('Town news 147'), findsOneWidget);
  });

  testWidgets('the Town inbox sits beside the date and opens pinned notices', (
    tester,
  ) async {
    final region = SettlementRegion.fromColony(village());
    final town = region.active..stage = DevelopmentStage.town;
    final report = FrontierFind(
      town.siteId,
      -1,
      const Cell(4, 4),
      FrontierKind.ruins,
    )..reportedAt = 0;
    final second = FrontierFind(
      town.siteId,
      -1,
      const Cell(5, 5),
      FrontierKind.treasure,
    )..reportedAt = 0;
    region.frontier.addAll([report, second]);
    final commission = region.civicOffers(town.siteId).first;
    final scroll = ScrollController();
    final focus = FocusNode();
    FrontierFind? opened;
    var openedCommission = false;
    final changes = <bool>[];
    addTearDown(scroll.dispose);
    addTearDown(focus.dispose);
    Future<void> render({double width = 280}) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: width,
            child: TownChroniclePanel(
              region: region,
              town: town,
              controller: scroll,
              searchFocus: focus,
              onNoticeboardChanged: changes.add,
              header: const SizedBox.shrink(),
              letters: {
                if (RegionalLetter.commissions.notice(region)
                    case final notice?)
                  'Trade commissions': (
                    open: () => openedCommission = true,
                    pending: notice.pending,
                    sprite: RegionalLetter.commissions.sprite,
                    summary: notice.summary,
                  ),
              },
              frontierChoices: region.openFrontierChoices.toList(),
              readFrontier: (find) {
                expect(changes, [true, false]);
                opened = find;
                find.reportRead = true;
              },
            ),
          ),
        ),
      ),
    );

    await render();
    final inbox = find.text('Town inbox');
    final commissions = find.text('Trade commissions');
    final treasure = find.text('Hidden treasure');
    final date = find.text('Day ${town.colony.day} · ${town.colony.phase}');
    expect(inbox, findsOneWidget);
    expect(tester.getCenter(inbox).dy, closeTo(tester.getCenter(date).dy, 1));
    expect(
      tester.getTopLeft(inbox).dx,
      greaterThan(tester.getTopLeft(date).dx),
    );
    expect(find.byType(Badge), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(commissions, findsNothing);
    expect(treasure, findsNothing);
    await render(width: 200);
    expect(
      tester.getTopLeft(inbox).dy,
      greaterThan(tester.getBottomLeft(date).dy),
    );
    expect(tester.getSize(inbox).height, lessThan(20));
    await tester.tap(inbox);
    await tester.pumpAndSettle();
    expect(find.text('Town noticeboard'), findsOneWidget);
    expect(changes, [true]);
    expect(find.byType(PopupMenuItem), findsNothing);
    expect(commissions, findsOneWidget);
    expect(
      find.textContaining('or bring provisions home.', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('5, 5'), findsNothing);
    final good = commission.good.label.toLowerCase();
    expect(
      find.textContaining('Export ${commission.quantity} $good'),
      findsOneWidget,
    );
    await tester.tap(treasure);
    await tester.pumpAndSettle();
    expect(opened, same(second));
    expect(second.reportRead, isTrue);
    expect(find.text('Town noticeboard'), findsNothing);
    expect(treasure, findsNothing);
    expect(find.text('3'), findsOneWidget);

    expect(region.acceptCivicOrder(town.siteId, commission), isTrue);
    region.activeCivicOrder(town.siteId)!.delivered = 2;
    await render();
    expect(find.byType(Badge), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    report.claimedAt = 0;
    await render();
    expect(find.text('2'), findsNothing);
    expect(find.text('1'), findsOneWidget);
    second.claimedAt = 0;
    await render();
    expect(find.byType(Badge), findsNothing);
    await tester.tap(inbox);
    await tester.pumpAndSettle();
    expect(
      find.text('2 of ${commission.quantity} $good delivered.'),
      findsOneWidget,
    );
    await tester.tap(commissions);
    await tester.pumpAndSettle();
    expect(openedCommission, isTrue);
    expect(changes, [true, false, true, false]);

    await tester.tap(inbox);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close noticeboard'));
    await tester.pumpAndSettle();
    expect(changes, [true, false, true, false, true, false]);
    expect(find.text('Town noticeboard'), findsNothing);
  });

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
