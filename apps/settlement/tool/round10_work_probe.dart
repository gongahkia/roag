import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/region.dart';

void main() {
  test('both-mode authored furnishing fixtures finish through real work', () {
    final out = Platform.environment['ROUND10_OUT']!, results = <Object>[];
    for (final mode in ['survival', 'creative']) {
      final r = SettlementRegion.decode(
        File('$out/$mode.json').readAsStringSync(),
      )..setSpeed(1);
      var captured = false;
      for (
        var tick = 0;
        tick < 16000 && r.active.rooms.orders.any((o) => !o.complete);
        tick++
      ) {
        if (r.pendingDiscovery case final offer?) {
          r.chooseDiscovery(offer.milestone, offer.choices.first.id);
        }
        r.update(.05);
        if (!captured &&
            r.active.rooms.orders.where((o) => o.complete).length == 3 &&
            r.active.rooms.orders.any((o) => !o.complete && o.progress >= 8)) {
          r.setSpeed(0);
          File('$out/$mode-ready.json').writeAsStringSync(r.encode());
          r.setSpeed(1);
          captured = true;
        }
      }
      expect(captured, isTrue);
      final result = {
        'mode': mode,
        'clock': r.clock,
        'orders': r.active.rooms.orders.map((o) => o.toJson()).toList(),
        'stock': r.active.stock.map((k, v) => MapEntry(k.name, v)),
      };
      results.add(result);
      File('$out/work-probe.json').writeAsStringSync(jsonEncode(results));
      expect(
        r.active.rooms.orders.every((o) => o.complete),
        isTrue,
        reason: jsonEncode(result),
      );
    }
  });
}
