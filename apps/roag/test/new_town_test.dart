import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roag/menu.dart';
import 'package:roag/new_town.dart';
import 'package:roag/town_name.dart';

void main() {
  test('town seeds ignore case and runs of whitespace', () {
    expect(townSeed('Willow Brook'), 3384811745);
    expect(townSeed('  wILLOW   BROOK '), 3384811745);
    expect(townSeed('Willowbrook'), isNot(3384811745));
  });

  testWidgets('first play and a suggested name on a small screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 480);
    addTearDown(tester.view.reset);
    String? created;
    await tester.pumpWidget(
      MaterialApp(
        theme: gameTheme,
        home: NewTown(
          savedName: (_) => null,
          create: (name) => created = name,
          reopen: (_) => fail('unexpected reopen'),
        ),
      ),
    );
    // no Back, no Create Town: one button beside the name does both jobs.
    expect(find.text('Back'), findsNothing);
    expect(find.text('Create Town'), findsNothing);
    expect(find.text('Random name'), findsNothing);
    await tester.enterText(find.byType(TextField), '  ');
    tester.view.viewInsets = const FakeViewPadding(bottom: 238);
    await tester.pumpAndSettle();
    final button = find.byType(NameButton);
    // only spaces: still the die, which rolls a name after it tumbles.
    expect(find.bySemanticsLabel('Random name'), findsOneWidget);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump(const Duration(milliseconds: 200));
    expect(created, isNull);
    await tester.pumpAndSettle();
    final name = tester
        .widget<TextField>(find.byType(TextField))
        .controller!
        .text;
    expect(name.trim(), isNotEmpty);
    // with a name, it is the send arrow.
    expect(find.bySemanticsLabel('Create town'), findsOneWidget);
    await tester.tap(button);
    expect(created, name);
    // clearing the field turns it back into the die.
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Random name'), findsOneWidget);
  });

  testWidgets('duplicate offers reopening or choosing a different name', (
    tester,
  ) async {
    int? opened;
    String? created;
    await tester.pumpWidget(
      MaterialApp(
        theme: gameTheme,
        home: NewTown(
          savedName: (seed) => seed == 3384811745 ? 'Willow Brook' : null,
          create: (name) => created = name,
          reopen: (seed) => opened = seed,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), ' willow    Brook ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Willow Brook'), findsOneWidget);
    expect(created, isNull);
    await tester.tap(find.text('Reopen Town'));
    expect(opened, 3384811745);
    await tester.tap(find.text('Choose another name'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  Alder   Wood  ');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(NameButton));
    expect(created, 'Alder Wood');
  });
}
