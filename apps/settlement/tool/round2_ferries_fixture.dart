// disposable authored waterways; boarding and work checkpoints use real simulation.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/colony_test.dart' show paint;
import '../test/ferry_fixture.dart';
import '../test/round2_habitats_test.dart' show until;

void main() {
  test(
    'write disposable ferry construction, voyage and coastline fixtures',
    () {
      final out = Directory(
        Platform.environment['FERRY_OUT'] ?? '/tmp/roag-round2-ferries',
      )..createSync(recursive: true);
      final data = <String, Object>{};
      for (final mode in PlayMode.values) {
        final build = ferryTown(mode, connected: false, houses: false),
            bc = build.active.colony;
        paint(bc, Tool.remove, const Cell(5, 14));
        paint(bc, Tool.remove, const Cell(10, 14));
        paint(bc, Tool.remove, const Cell(10, 15));
        bc.session.money = 1000000;
        data['build-${mode.label}'] = build.encode();
        final r = ferryTown(mode), c = r.active.colony, f = c.ferries.single;
        until(r, () => f.passengers.length == 2 && f.progress > .3);
        data['sailing-${mode.label}'] = r.encode();
        data['boat-${mode.label}'] = [f.position.dx / 12, f.position.dy / 12];
        data['riders-${mode.label}'] = f.passengers
            .map((id) => c.actor(id)!.name)
            .toList();
        final blocked = SettlementRegion.decode(r.encode()),
            b = blocked.active.colony;
        paint(b, Tool.remove, b.ferries.single.toRoad);
        data['blocked-${mode.label}'] = blocked.encode();
        until(
          r,
          () =>
              f.delivered > 0 &&
              c
                  .places(Place.garden)
                  .any(
                    (p) => (c.session.conditions[p.key]?.productive ?? 0) > 0,
                  ),
        );
        data['working-${mode.label}'] = r.encode();
        final coast = WorldDraft(
          '202',
          EnvironmentPreset.saltCoast,
          mode,
        ).createRegion()..setSpeed(0);
        final cc = coast.active.colony, old = cc.world;
        final ground = <Cell>{
          for (var y = 0; y < old.height; y++)
            for (var x = 0; x < 3; x++) Cell(x, y),
        };
        const masks = [1, 2, 3, 4, 6, 8, 9, 12];
        for (var i = 0; i < masks.length; i++) {
          final x = 6 + (i % 4) * 4, y = 11 + (i ~/ 4) * 6, m = masks[i];
          if (m & 1 != 0) ground.add(Cell(x, y - 1));
          if (m & 2 != 0) ground.add(Cell(x + 1, y));
          if (m & 4 != 0) ground.add(Cell(x, y + 1));
          if (m & 8 != 0) ground.add(Cell(x - 1, y));
        }
        cc.session.world = Landscape(
          old.seed,
          old.width,
          old.height,
          [
            for (final cell in old.cells)
              Lot(
                terrain: ground.contains(cell) ? Terrain.ground : Terrain.water,
                path: cell.x < 3 && cell.y == 15,
              ),
          ],
          generation: const GenerationInfo(
            '202',
            EnvironmentPreset.saltCoast,
            0,
          ),
        );
        cc.reconcile(cc.session.world);
        expect(cc.world.oceanWater.contains(const Cell(6, 11)), isTrue);
        expect(
          SettlementRegion.decode(coast.encode()).encode(),
          coast.encode(),
        );
        data['coast-${mode.label}'] = coast.encode();
      }
      File('${out.path}/fixtures.json').writeAsStringSync(jsonEncode(data));
    },
  );
}
