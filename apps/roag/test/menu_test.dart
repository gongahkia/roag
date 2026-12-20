import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roag/game.dart';
import 'package:roag/menu.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('PixeloidSans')
      ..addFont(rootBundle.load('assets/fonts/PixeloidSans.ttf'));
    await font.load();
  });

  testWidgets('menu controls, help and world selection fit a small screen', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final game = RoagGame(seed: 3929933799);
    int? selected;
    var changes = 0, captures = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: gameTheme,
        home: Material(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Align(
              alignment: Alignment.topRight,
              child: TownMenu(
                game: game,
                recent: const [3929933799, 1, 3384811745],
                names: const {3384811745: 'Willow Brook'},
                open: (seed) => selected = seed,
                changed: () => changes++,
                close: () {},
                screenshot: () => captures++,
              ),
            ),
          ),
        ),
      ),
    );
    Future<void> tap(String text) async {
      // the picture buttons are found by their spoken labels.
      const glyphs = {
        'Back',
        'Close',
        'Save PNG, 2×',
        'Pause',
        'Mute',
        'Controls',
        'New town',
        'Open',
        'Four times speed',
      };
      final target = glyphs.contains(text)
          ? find.bySemanticsLabel(text)
          : find.text(text);
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    expect(
      tester.getSize(find.text('New town / recent towns')).height,
      lessThanOrEqualTo(24),
    );
    expect(
      tester.getCenter(find.bySemanticsLabel('Four times speed')).dy,
      tester.getCenter(find.bySemanticsLabel('Pause')).dy,
    );
    // the picture buttons have no words on them.
    for (final word in [
      'Close',
      'Pause',
      'Mute',
      'Controls',
      'Save PNG · 2×',
    ]) {
      expect(find.text(word), findsNothing);
    }
    expect(find.text('Crystal highlands'), findsOneWidget);
    expect(find.text('Spring, day 1'), findsOneWidget);
    await tap('Save PNG, 2×');
    expect(captures, 1);
    await tap('Pause');
    expect(game.timePaused, isTrue);
    await tap('Four times speed');
    expect(game.timePaused, isFalse);
    expect(game.speedIndex, 3);
    await tap('Mute');
    expect(game.sound.muted, isTrue);
    expect(find.bySemanticsLabel('Unmute'), findsOneWidget);
    expect(changes, 3);
    await tap('Controls');
    expect(find.textContaining('WASD'), findsOneWidget);
    expect(find.text('Back'), findsNothing); // a picture at the top
    await tap('Back');
    expect(find.bySemanticsLabel('Back'), findsNothing);
    await tap('New town / recent towns');
    await tap('Willow Brook');
    expect(selected, 3384811745);
    await tap('New town');
    expect(selected, isNull);
    await tap('1');
    expect(selected, 1);
    await tester.enterText(find.byType(TextField), '123');
    await tester.pump();
    await tap('Open');
    expect(selected, 123);
  });
}
