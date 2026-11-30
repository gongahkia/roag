import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';

import '../tool/scaling_fixture.dart';

void ticks(Colony c, int n) {
  c.speed = 1;
  for (var i = 0; i < n; i++) {
    c.update(.05);
  }
}

void main() {
  test(
    'adaptive planning starts at 150 and queued safety work stays immediate',
    () {
      expect(scalingTown(149).reducedPlanning, isFalse);
      final c = scalingTown(150);
      expect(c.reducedPlanning, isTrue);
      for (final r in c.people.values) {
        r.timer = 1e6;
      }
      final r = c.people.values.first;
      r.safetyRole = 'fire';
      c.plan(r);
      ticks(c, 1);
      expect(c.planningPasses, 1);
    },
  );
  test('large-town routine planning uses fixed simulation-time cohorts', () {
    final c = scalingTown(500);
    for (final r in c.people.values) {
      r.timer = 1e6;
    }
    ticks(c, 50);
    expect(c.planningPasses, 10);
    c.adaptivePlanning = false;
    ticks(c, 50);
    expect(c.planningPasses, 60);
    final small = scalingTown(85);
    ticks(small, 50);
    expect(small.planningPasses, 50);
  });

  for (final creative in [false, true]) {
    for (final adaptive in [false, true]) {
      test(
        '500 residents resume deterministically: creative=$creative adaptive=$adaptive',
        () {
          final c = scalingTown(500)..adaptivePlanning = adaptive;
          c.session.unlimited = creative;
          final identities = {
            for (final r in c.records) r.homeId: [r.name, r.bodyId, r.palette],
          };
          ticks(c, 107);
          final save = c.encode();
          final restored = Colony.decode(save);
          expect(restored.encode(), save);
          expect(restored.adaptivePlanning, adaptive);
          for (var i = 0; i < 400; i++) {
            ticks(c, 1);
            ticks(restored, 1);
          }
          expect(restored.encode(), c.encode());
          expect({
            for (final r in c.records) r.homeId: [r.name, r.bodyId, r.palette],
          }, identities);
          expect(
            c.session.money,
            200000 +
                c.grantEarned +
                c.workEarned +
                c.tradeEarned +
                c.visitorEarned -
                c.civicSpent -
                c.visitorSpent -
                c.incidentSpent,
          );
        },
      );
    }
  }
  test('detail codec rejects invalid settings', () {
    final data = jsonDecode(scalingTown(85).encode());
    data['colony']['adaptivePlanning'] = 'false';
    expect(() => Colony.decode(jsonEncode(data)), throwsFormatException);
  });
}
