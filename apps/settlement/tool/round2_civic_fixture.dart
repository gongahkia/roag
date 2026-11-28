// funded disposable towns; all research, staffing, visits and night attendance are simulated.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/civic_fixture.dart';
import '../test/colony_test.dart' show paint;
import '../test/frontier_test.dart' show roadToFind;
import '../test/round2_habitats_test.dart' show id, until;

void main() {
  test(
    'write real civic work, new housing, charters and restorable ruin fixtures',
    () {
      final out = Directory(
        Platform.environment['CIVIC_OUT'] ?? '/tmp/roag-round2-civic',
      )..createSync(recursive: true);
      final data = <String, Object>{};
      final offer = civicTown(
        PlayMode.survival,
        populated: false,
        charters: false,
      );
      offer.discoveryMilestones.add('first');
      offer.pendingDiscovery = DiscoveryOffer('first', offer.clock, [
        Discovery.archive,
        Discovery.civicPalace,
        Discovery.commons,
      ]);
      data['charter'] = offer.encode();
      for (final mode in PlayMode.values) {
        data['build-${mode.label}'] = civicTown(
          mode,
          populated: false,
        ).encode();
        final r = civicTown(mode), c = r.capital.colony;
        until(
          r,
          () =>
              c.hasArchiveResearch &&
              c.workers(id(c, 6, 16)) > 0 &&
              c.people.values.any(
                (p) =>
                    p.heritageStrength == 6 && p.heritageBenefitUntil > c.clock,
              ),
        );
        data['lively-${mode.label}'] = r.encode();
        final working = SettlementRegion.decode(r.encode());
        until(
          working,
          () =>
              working.active.colony.workers(id(working.active.colony, 4, 16)) >
              0,
        );
        data['archive-work-${mode.label}'] = working.encode();
        data['homes-${mode.label}'] = [
          c.world.at(const Cell(2, 14)).cottageId!,
          c.world.at(const Cell(3, 14)).cottageId!,
        ];
        final ruins = SettlementRegion.decode(r.encode()),
            town = ruins.active.colony;
        ruins.active.stage = DevelopmentStage.village;
        expect(ruins.unlockParcel(EnvironmentPreset.plains), isTrue);
        final find = ruins.frontier.singleWhere(
          (f) => f.kind == FrontierKind.ruins,
        )..ruinTheme = RuinTheme.buriedArchive;
        roadToFind(ruins, find, prepareTerrain: true);
        paint(town, Tool.remove, find.cell);
        expect(ruins.frontierIssue(find), isNull);
        data['ruins-${mode.label}'] = ruins.encode();
        data['ruin-reward-${mode.label}'] = ruins.frontierReward(find);
        data['ruin-cell-${mode.label}'] = [find.cell.x, find.cell.y];
        until(
          r,
          () =>
              c.phase == 'Night' &&
              [
                const Cell(2, 14),
                const Cell(3, 14),
              ].every((cell) => InteriorTarget.at(c, cell)!.occupied(c)),
        );
        data['night-${mode.label}'] = r.encode();
      }
      File('${out.path}/fixtures.json').writeAsStringSync(jsonEncode(data));
    },
  );
}
