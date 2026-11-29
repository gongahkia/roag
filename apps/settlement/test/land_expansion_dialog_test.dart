import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/land_expansion_dialog.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'local_development_fixture.dart';

Future<void> open(WidgetTester tester, SettlementRegion region) async {
  tester.view.physicalSize = const Size(1024, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(home: LandExpansionDialog(region)));
  await tester.pumpAndSettle();
}

FilledButton unlock(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byType(FilledButton));

void main() {
  testWidgets(
    'Survival lists simultaneous blockers without changing its save',
    (tester) async {
      final region = const WorldDraft(
        '202',
        EnvironmentPreset.plains,
      ).createRegion();
      final before = region.encode();
      await open(tester, region);
      expect(find.textContaining('Needed · Reach Village'), findsOneWidget);
      expect(find.textContaining('Four residents · 0/4'), findsOneWidget);
      expect(find.textContaining('Earn 3 coins from work'), findsOneWidget);
      expect(
        find.textContaining('A staffed, road-connected Market'),
        findsOneWidget,
      );
      expect(find.textContaining('Connected improved tiles'), findsOneWidget);
      expect(
        find.textContaining('Different improvement types'),
        findsOneWidget,
      );
      expect(find.textContaining('coins from First Hearth'), findsOneWidget);
      expect(unlock(tester).onPressed, isNull);
      await tester.pump(const Duration(seconds: 2));
      expect(region.encode(), before);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'latched Village and exact funds retain the manual purchase boundary',
    (tester) async {
      final region = const WorldDraft(
        '202',
        EnvironmentPreset.plains,
      ).createRegion();
      region.active.stage = DevelopmentStage.village;
      developLocally(region);
      region.active.colony.session.money = region.parcelPrice - 1;
      await open(tester, region);
      expect(find.textContaining('Met · Village reached'), findsOneWidget);
      expect(
        find.textContaining('A staffed, road-connected Market'),
        findsNothing,
      );
      expect(find.textContaining('39.999 available'), findsOneWidget);
      expect(unlock(tester).onPressed, isNull);
      region.active.colony.session.money++;
      final ready = region.encode();
      await tester.pumpWidget(MaterialApp(home: LandExpansionDialog(region)));
      await tester.pumpAndSettle();
      expect(region.expansionIssue(EnvironmentPreset.woodlands), isNull);
      expect(unlock(tester).onPressed, isNotNull);
      expect(region.encode(), ready);
      expect(region.active.colony.world.parcels, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Creative and legacy retain their existing land rules', (
    tester,
  ) async {
    for (final creative in [true, false]) {
      final region = WorldDraft(
        '202',
        EnvironmentPreset.plains,
        creative ? PlayMode.creative : PlayMode.survival,
      ).createRegion();
      if (!creative) {
        region.progression = ProgressionMode.legacy;
        region.active.stage = DevelopmentStage.village;
      }
      final before = region.encode();
      await open(tester, region);
      expect(find.textContaining('Connected improved tiles'), findsNothing);
      expect(find.textContaining('Different improvement types'), findsNothing);
      expect(unlock(tester).onPressed, isNotNull);
      expect(region.encode(), before);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
