import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roag_settlement/decision_dialogue.dart';
import 'package:roag_settlement/discovery_dialog.dart';
import 'package:roag_settlement/founding_audience.dart';
import 'package:roag_settlement/region.dart';

import 'region_unlock_test.dart' show start;

const proposals = [
  (
    name: 'Mara',
    sprite: 'person-cap-v1-cream',
    words: 'Let the road run through our orchard.',
  ),
  (
    name: 'Alden',
    sprite: 'person-hood-v1-teal',
    words: 'The ferry can carry your crates.',
  ),
];

void main() {
  testWidgets('the King grants the existing plot with the chosen town name', (
    tester,
  ) async {
    final region = start();
    final plot = region.capital.colony.world;
    final treasury = region.capital.colony.session.money;
    bool? granted;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                granted = await showDialog<bool>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => FoundingAudience(region),
                );
              },
              child: const Text('Meet the King'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Meet the King'));
    await tester.pumpAndSettle();
    expect(find.text('The King'), findsOneWidget);
    final name = find.byType(TextFormField);
    final accept = find.widgetWithText(FilledButton, 'Accept the land');
    final actions = find.byType(DecisionActions);
    expect(tester.getCenter(accept).dx, tester.getCenter(actions).dx);
    final card = find.byWidget(
      tester.widget<Dialog>(find.byType(Dialog)).child!,
    );
    expect(tester.getCenter(card), const Offset(400, 300));
    await tester.enterText(name, ' ');
    await tester.ensureVisible(accept);
    await tester.tap(accept);
    await tester.pumpAndSettle();
    expect(
      find.text('Use a name of 1–32 printable characters.'),
      findsOneWidget,
    );
    expect(granted, isNull);
    await tester.enterText(name, '  Alderbridge  ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(granted, isTrue);
    expect(region.capital.colony.world, same(plot));
    expect(region.capital.colony.session.money, treasury);
    expect(
      SettlementRegion.decode(region.encode()).capital.name,
      'Alderbridge',
    );
  });

  testWidgets('dialogue speaks during reveal and can advance or be skipped', (
    tester,
  ) async {
    final tones = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DecisionVoice(
            play: tones.add,
            child: const DecisionDialogue(proposals),
          ),
        ),
      ),
    );
    expect(find.text('Mara'), findsOneWidget);
    expect(find.text('Show full line'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 170));
    expect(tones, isNotEmpty);
    await tester.tap(find.text('Show full line'));
    await tester.pump();
    await tester.tap(find.text('Next speaker'));
    await tester.pump();
    expect(find.text('Alden'), findsOneWidget);
    expect(find.text('Show full line'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    final count = tones.length;
    await tester.pump(const Duration(seconds: 2));
    expect(tones, hasLength(count));
  });

  testWidgets('reduced motion immediately shows each line and stays silent', (
    tester,
  ) async {
    final tones = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: DecisionVoice(
              play: tones.add,
              child: const DecisionDialogue(proposals),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Show full line'), findsNothing);
    await tester.tap(find.text('Next speaker'));
    await tester.pump();
    expect(find.text('Alden'), findsOneWidget);
    expect(find.text('Show full line'), findsNothing);
    expect(tones, isEmpty);
  });
}
