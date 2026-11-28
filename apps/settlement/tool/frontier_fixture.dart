// disposable authored saves for real browser input checks; no private profile is read.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/land_expansion.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/colony_test.dart' show ordinaryClimate, paint;
import '../test/frontier_test.dart' show roadToFind;
import '../test/local_development_fixture.dart';

void main() {
  test('write disposable frontier visual fixtures', () {
    final out = Directory(
      Platform.environment['FRONTIER_OUT'] ?? '/tmp/roag-frontier-visual',
    )..createSync(recursive: true);
    final fixtures = <String, Object>{};
    for (final mode in PlayMode.values) {
      final r = WorldDraft(
        '202',
        EnvironmentPreset.plains,
        mode,
      ).createRegion();
      final c = ordinaryClimate(r.capital.colony);
      c.session.money = 500000;
      developLocally(r, force: true);
      paint(c, Tool.cottage, const Cell(2, 14));
      r.setSpeed(1);
      for (var i = 0; i < 1200; i++) {
        r.update(.05);
      }
      r.setSpeed(0);
      if (r.pendingDiscovery != null) {
        fixtures['choice'] = r.encode();
        final offer = r.pendingDiscovery!;
        expect(
          r.chooseDiscovery(offer.milestone, offer.choices.first.id),
          isTrue,
        );
      }
      expect(
        r.capital.stage.index,
        greaterThanOrEqualTo(DevelopmentStage.village.index),
      );
      fixtures['base-${mode.label}'] = r.encode();
      expect(r.unlockParcel(EnvironmentPreset.plains), isTrue);
      fixtures['unconnected-${mode.label}'] = r.encode();
      for (final find in r.frontier) {
        roadToFind(r, find);
      }
      fixtures['connected-${mode.label}'] = r.encode();
      final village = r.frontier.singleWhere(
        (f) => f.kind == FrontierKind.village,
      );
      expect(r.exploreFrontier(village), isTrue);
      final initialHomes = village.localVillage!.homes.length;
      r.setSpeed(1);
      for (var i = 0; i < 3020; i++) {
        r.update(.05);
      }
      r.setSpeed(0);
      expect(
        village.localVillage!.homes.length,
        initialHomes < 6 ? initialHomes + 1 : 6,
      );
      fixtures['grown-${mode.label}'] = r.encode();
    }
    (File('${out.path}/fixtures.json')).writeAsStringSync(jsonEncode(fixtures));
  });
}
