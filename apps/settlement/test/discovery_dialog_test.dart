import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roag_settlement/discovery_dialog.dart';
import 'package:roag_settlement/region.dart';

import 'goal12_discovery_test.dart' show discoveryRegion;

const cardChoices = [
  Discovery.causeway,
  Discovery.stonefolk,
  Discovery.hospitality,
];

void main() {
  testWidgets(
    'three discovery cards share a row and choose the displayed offer',
    (tester) async {
      tester.view.physicalSize = const Size(1024, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final region = discoveryRegion();
      region.pendingDiscovery = DiscoveryOffer('first', 0, cardChoices);
      String? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  selected = await showDialog<String>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => DiscoveryDialog(region, celebrate: true),
                  );
                },
                child: const Text('Open offer'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open offer'));
      await tester.pumpAndSettle();
      final choose = find.widgetWithText(FilledButton, 'Choose');
      expect(choose, findsNWidgets(3));
      final positions = [
        for (var i = 0; i < 3; i++) tester.getCenter(choose.at(i)),
      ];
      expect(positions.map((p) => p.dy).toSet(), hasLength(1));
      expect(
        positions.map((p) => p.dx),
        orderedEquals(positions.map((p) => p.dx).toList()..sort()),
      );
      for (final d in cardChoices) {
        expect(find.text(d.description), findsOneWidget);
        final icon = find.image(AssetImage('assets/images/${d.icon}.png'));
        expect(icon, findsOneWidget);
        expect(tester.widget<Image>(icon).fit, BoxFit.contain);
      }
      expect(find.text('Choose later'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(choose, findsNWidgets(3));
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(choose, findsNWidgets(3));
      await tester.tap(choose.at(1));
      await tester.pumpAndSettle();
      expect(selected, Discovery.stonefolk.id);
    },
  );

  testWidgets('a small screen can scroll sideways to the last card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final region = discoveryRegion();
    region.pendingDiscovery = DiscoveryOffer('first', 0, cardChoices);
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: DiscoveryDialog(region))),
    );
    await tester.pumpAndSettle();
    final scrollingCards = find.byWidgetPredicate(
      (widget) =>
          widget is SingleChildScrollView &&
          widget.scrollDirection == Axis.horizontal,
    );
    expect(find.text('Scroll sideways to see every card.'), findsOneWidget);
    final lastChoice = find.widgetWithText(FilledButton, 'Choose').last;
    final scrollable = tester.state<ScrollableState>(
      find
          .descendant(of: scrollingCards, matching: find.byType(Scrollable))
          .first,
    );
    expect(lastChoice.hitTestable(), findsNothing);
    await tester.drag(scrollingCards, const Offset(-420, 0));
    await tester.pumpAndSettle();
    expect(scrollable.position.pixels, scrollable.position.maxScrollExtent);
    await tester.ensureVisible(lastChoice);
    await tester.pumpAndSettle();
    expect(lastChoice.hitTestable(), findsOneWidget);
  });
}
