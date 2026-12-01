import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/parcel_fields.dart';
import 'package:roag_settlement/prepared_terrain.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';
import 'package:roag_settlement/world_generation.dart';

void main() {
  test('preparation yields without revealing, founding, ticking or enlarging saves', () async {
    final region = const WorldDraft(
      '202',
      EnvironmentPreset.plains,
    ).createRegion();
    final before = region.encode(), progress = <double>[];
    var yielded = false;
    final queued = Future<void>.delayed(Duration.zero, () => yielded = true);
    await region.prepareTerrain(progress: progress.add);
    await queued;
    expect(yielded, isTrue);
    expect(progress.last, 1);
    expect(progress, orderedEquals(progress.toList()..sort()));
    expect(
      region.preparedTerrainBytes,
      lessThanOrEqualTo(13 * ParcelFields.width * ParcelFields.height * 2),
    );
    expect(region.preparedTerrainBytes, greaterThan(0));
    expect(region.encode(), before);
    final restored = SettlementRegion.decode(before);
    expect(restored.preparedTerrainBytes, 0);
    await restored.prepareTerrain();
    expect(restored.encode(), before);
  });

  test(
    'every prepared site matches generation and gives towns independent caches',
    () async {
      final region = const WorldDraft(
        '17',
        EnvironmentPreset.plains,
      ).createRegion();
      final plan = await PreparedTerrain.generate(region.geography);
      for (final site in region.geography.sites) {
        final a = plan.foundingLand(site)!;
        expect(
          a.encode(),
          WorldGeneration.create(site.terrainSeed, site.environment).encode(),
        );
        a.closeRoads({a.arrival});
        expect(plan.foundingLand(site)!.closures, isEmpty);
      }
    },
  );

  test('prepared choices preserve seams, village identities, history and future terrain', () async {
    final prepared = const WorldDraft(
      '202',
      EnvironmentPreset.plains,
      PlayMode.creative,
    ).createRegion();
    final plain = SettlementRegion.decode(prepared.encode());
    await prepared.prepareTerrain();
    for (final direction in LandDirection.values) {
      final world = prepared.active.colony.world;
      for (final biome in LandParcel.biomes) {
        final a = ParcelTerrain.generate(world, biome, direction: direction);
        final b = ParcelTerrain.generate(
          world,
          biome,
          direction: direction,
          fields: prepared.preparedFields(world),
        );
        expect(
          jsonEncode(b.map((p) => p.toJson()).toList()),
          jsonEncode(a.map((p) => p.toJson()).toList()),
        );
      }
      expect(
        prepared.unlockParcel(EnvironmentPreset.wetlands, direction: direction),
        isTrue,
      );
      expect(
        plain.unlockParcel(EnvironmentPreset.wetlands, direction: direction),
        isTrue,
      );
      expect(prepared.encode(), plain.encode());
    }
    for (var i = 0; i < 100; i++) {
      prepared.update(.05);
      plain.update(.05);
    }
    expect(prepared.encode(), plain.encode());
  });
  testWidgets('preparation dialog can finish and return its region', (
    tester,
  ) async {
    final region = const WorldDraft(
      '202',
      EnvironmentPreset.plains,
    ).createRegion();
    await tester.runAsync(() => region.prepareTerrain());
    SettlementRegion? result;
    final progress = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showDialog<SettlementRegion>(
                context: context,
                builder: (_) => WorldPreparationDialog(
                  create: () => region,
                  browserOverlay: true,
                  onProgress: progress.add,
                ),
              );
            },
            child: const Text('Prepare'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Prepare'));
    await tester.pumpAndSettle();
    expect(result, same(region));
    expect(progress.first, 0);
    expect(progress.last, 1);
    expect(find.text('Preparing world'), findsNothing);
  });

  testWidgets('preparation failure leaves a return path', (tester) async {
    var failed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<SettlementRegion>(
              context: context,
              builder: (_) => WorldPreparationDialog(
                create: () => throw StateError('fixture'),
                browserOverlay: true,
                onFailure: () => failed = true,
              ),
            ),
            child: const Text('Prepare'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Prepare'));
    await tester.pumpAndSettle();
    expect(find.text('Return to settlement'), findsOneWidget);
    expect(failed, isTrue);
    await tester.tap(find.text('Return to settlement'));
    await tester.pumpAndSettle();
    expect(find.text('Preparing world'), findsNothing);
  });
}
