import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/land_expansion.dart';

import 'goal08_fixture.dart' show add;

void main() {
  test('paid progression distinguishes discovered local villages from founded towns', () {
    final source = Platform.environment['OPENING_SOURCE']!,
        out = Directory(Platform.environment['OPENING_GROWTH_OUT']!)
          ..createSync(recursive: true);
    final r = SettlementRegion.decode(
      File('$source/202-plains-survival-parcel.json').readAsStringSync(),
    );
    r.setSpeed(1);
    final rows = <Object>[];
    void capture(String name) {
      final text = r.encode();
      expect(SettlementRegion.decode(text).encode(), text);
      File('${out.path}/$name.json').writeAsStringSync(text);
      rows.add({
        'name': name,
        'clock': r.clock,
        'population': r.capital.colony.people.length,
        'parcels': r.capital.colony.world.parcels.length,
        'villages': r.localFinds
            .where((f) => f.kind == FrontierKind.village)
            .length,
        'towns': r.towns.length,
        'money': r.capital.colony.session.money,
      });
    }

    capture('parcel-1');
    for (var tick = 0; tick < 18000; tick++) {
      r.update(.05);
      if (r.pendingDiscovery case final offer?) {
        r.chooseDiscovery(offer.milestone, offer.choices.first.id);
      }
      if (r.capital.colony.world.parcels.length < 4 &&
          r.expansionIssue(EnvironmentPreset.woodlands) == null) {
        expect(r.unlockParcel(EnvironmentPreset.woodlands), isTrue);
        capture('parcel-${r.capital.colony.world.parcels.length}');
      }
      if (r.capital.colony.world.parcels.length >= 4) {
        if (!r.discovered.contains('site-01') &&
            r.discoveryIssue('site-01') == null) {
          r.discover('site-01');
        }
        if (r.foundingIssue('site-01') == null) {
          expect(r.found('site-01'), isTrue);
          capture('founded-town');
          final second = r.towns['site-01']!.colony;
          for (var x = 2; x <= 5; x++) {
            add(second, Tool.cottage, Cell(x, 14));
          }
          add(second, Tool.garden, const Cell(6, 14));
          add(second, Tool.market, const Cell(4, 16));
          add(second, Tool.green, const Cell(6, 16));
          for (var i = 0; i < 400; i++) {
            if (r.pendingDiscovery case final offer?) {
              r.chooseDiscovery(offer.milestone, offer.choices.first.id);
            }
            r.update(.05);
          }
          r.visit('site-00');
          expect(second.people.length, 4);
          capture('founded-working-town');
          break;
        }
      }
    }
    expect(r.capital.colony.world.parcels.length, 4);
    expect(r.towns.length, 2);
    File('${out.path}/results.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(rows));
  }, timeout: const Timeout(Duration(minutes: 8)));
}
