import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';
import 'package:roag_settlement/opening_guide.dart';
import 'package:roag_settlement/opening_guide_widgets.dart';
import 'package:roag_settlement/settlement_game.dart';

import 'colony_test.dart' show paint;

void main() {
  test('narrow founding views show the first cottage plots at the existing 4x zoom', () {
    for (final width in [330.0, 414.0, 500.0, 922.0]) {
      final centre = SettlementGame.foundingCameraX(width);
      for (final x in [2, 3, 4, 5]) {
        final screen = width / 2 + ((x + .5) * 12 - centre) * 4;
        expect(screen, inInclusiveRange(0, width));
      }
    }
  });
  SettlementRegion fresh([PlayMode mode = PlayMode.survival]) => WorldDraft(
    '202',
    EnvironmentPreset.plains,
    mode,
    true,
  ).createRegion(guidedConstruction: true);
  test(
    'guide follows homes, road cuts, Undo and recovery without mutating a save',
    () {
      final r = fresh(), c = r.capital.colony, initial = r.encode();
      expect(OpeningGuide.of(r).choice.tool, Tool.cottage);
      expect(r.encode(), initial);
      paint(c, Tool.cottage, const Cell(2, 14));
      paint(c, Tool.remove, const Cell(2, 15));
      expect(OpeningGuide.of(r).choice.tool, Tool.path);
      expect(c.session.undo(), isTrue);
      c.reconcile(c.session.world);
      c.session.money = 1000;
      expect(OpeningGuide.of(r).choice.action, 'undo');
      final poor = fresh();
      poor.capital.colony.session.money = 1000;
      expect(OpeningGuide.of(poor).choice.action, 'resume');
    },
  );
  test('Creative guide has no Survival gate or price requirement', () {
    final r = fresh(PlayMode.creative), text = r.encode();
    expect(OpeningGuide.of(r).title, 'Build freely');
    expect(r.encode(), text);
    expect(Tool.values.every(r.toolAvailable), isTrue);
  });
  testWidgets(
    'checklist gives actionable guidance and returning from it preserves state',
    (tester) async {
      final r = fresh(), before = r.encode();
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      GuideChoice? chosen;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                chosen = await showDialog<GuideChoice>(
                  context: context,
                  builder: (_) => OpeningGuideDialog(r),
                );
              },
              child: const Text('Guide'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Guide'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Four connected homes'), findsOneWidget);
      expect(
        find.textContaining('productive work adds income'),
        findsOneWidget,
      );
      await tester.tap(find.text('Choose Cottage'));
      await tester.pumpAndSettle();
      expect(chosen?.tool, Tool.cottage);
      expect(r.encode(), before);
    },
  );
}
