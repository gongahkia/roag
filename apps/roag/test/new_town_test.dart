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
    expect(find.text('Back'), findsNothing);
    await tester.enterText(find.byType(TextField), '  ');
    tester.view.viewInsets = const FakeViewPadding(bottom: 238);
    await tester.pumpAndSettle();
    final create = find.text('Create Town');
    await tester.ensureVisible(create);
    await tester.tap(create);
    expect(created, isNull);
    await tester.tap(find.text('Random name'));
    await tester.pumpAndSettle();
    final name = tester
        .widget<TextField>(find.byType(TextField))
        .controller!
        .text;
    expect(name.trim(), isNotEmpty);
    await tester.ensureVisible(create);
    await tester.tap(create);
    expect(created, name);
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
          back: () => opened = 1,
        ),
      ),
    );
    await tester.tap(find.text('Back'));
    expect(opened, 1);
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
    await tester.pump();
    await tester.tap(find.text('Create Town'));
    expect(created, 'Alder Wood');
  });
}
