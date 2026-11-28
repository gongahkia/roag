import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show paint;

void main() {
  testWidgets('New World offers two modes and updates its environment list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    WorldDraft? draft;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              draft = await showDialog<WorldDraft>(
                context: context,
                builder: (_) => WorldCreationDialog(exportCurrent: () {}),
              );
            },
            child: const Text('New'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('New'));
    await tester.pumpAndSettle();
    final modes = find.byType(DropdownButton<PlayMode>);
    final environments = find.byType(DropdownButton<EnvironmentPreset>);
    expect(find.byType(DropdownButtonFormField<IncidentMode>), findsNothing);
    expect(find.byType(DropdownButtonFormField<ScenarioKind>), findsNothing);
    expect(
      tester.widget<DropdownButton<PlayMode>>(modes).items!.map((i) => i.value),
      [PlayMode.survival, PlayMode.creative],
    );
    expect(find.text('Survival'), findsOneWidget);
    await tester.tap(modes);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Creative').hitTestable().last);
    await tester.pumpAndSettle();
    await tester.tap(environments);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Underground Caverns').hitTestable().last);
    await tester.pumpAndSettle();
    await tester.tap(modes);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Survival').hitTestable().last);
    await tester.pumpAndSettle();
    expect(find.text('Gentle Plains'), findsOneWidget);
    await tester.tap(modes);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Creative').hitTestable().last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'creative testing');
    await tester.tap(find.text('Create world'));
    await tester.pumpAndSettle();
    expect(draft?.mode, PlayMode.creative);
    expect(draft?.seed, 'creative testing');
  });

  test('fresh modes set costs, unlocks, discoveries and incident consent', () {
    const home = Cell(2, 14);
    for (final mode in PlayMode.values) {
      final region = WorldDraft(
        '202',
        EnvironmentPreset.plains,
        mode,
      ).createRegion();
      final colony = region.capital.colony;
      final creative = mode == PlayMode.creative;
      final money = colony.session.money;
      paint(colony, Tool.cottage, home);

      expect(colony.session.money, creative ? money : money - 5000);
      expect(region.toolAvailable(Tool.commons), creative);
      expect(region.discovered.contains('site-12'), creative);
      expect(
        colony.incidentMode,
        creative ? IncidentMode.peaceful : IncidentMode.standard,
      );
      expect(
        region.progression,
        creative ? ProgressionMode.freeBuild : ProgressionMode.discovery,
      );
      expect(colony.scenario, ScenarioKind.free);
      for (var tick = 0; tick < 9100; tick++) {
        region.update(.05);
      }
      expect(colony.people.values.single.arrived, isTrue);
      expect(region.pendingDiscovery, creative ? isNull : isNotNull);
      final save = region.encode();
      final restored = SettlementRegion.decode(save);
      expect(PlayMode.of(restored), mode);
      expect(restored.encode(), save);
    }
  });

  test(
    'older incident, scenario and creative flag combinations keep their rules',
    () {
      final original = File('test/fixtures/goal09-town.json')
          .readAsStringSync();
      for (final free in [false, true]) {
        final legacy = Colony.decode(original)
          ..incidentMode = free ? IncidentMode.standard : IncidentMode.peaceful
          ..scenario = ScenarioKind.trade;
        legacy.scenarioCompleted.add(0);
        legacy.session.unlimited = free;
        final imported = SettlementRegion.decode(legacy.encode());
        expect(imported.capital.colony.encode(), legacy.encode());
        expect(
          PlayMode.of(imported),
          free ? PlayMode.creative : PlayMode.survival,
        );
        expect(imported.progression, ProgressionMode.legacy);
        expect(imported.capital.colony.scenarioCompleted, {0});
        final save = imported.encode();
        expect(SettlementRegion.decode(save).encode(), save);
      }
    },
  );
}
