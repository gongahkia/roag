import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/rules.dart';

import 'support/scaling_fixture.dart' show scalingTown;
import 'colony_test.dart' show advance, ordinaryClimate, paint;
import 'goal08_test.dart' show town, until;

SettlementRegion readyMerchant() {
  final c = ordinaryClimate(scalingTown(Rules.adaptivePlanningPopulation));
  final sites = c.world.cells
      .where((p) => !c.world.occupied(p) && c.world.access(p) != null)
      .take(3)
      .toList();
  paint(c, Tool.market, sites[0]);
  paint(c, Tool.workshop, sites[1]);
  paint(c, Tool.hall, sites[2]);
  c.nextVisitorAt = 18;
  final r = SettlementRegion.fromColony(c)..setSpeed(1);
  for (int i = 0; i < 3000 && c.visitorEarned == 0; i++) {
    r.update(.05);
  }
  expect(c.visitorEarned, 2000);
  return r;
}

void main() {
  test(
    'a paid merchant waits for a departure plan with the service clock stopped',
    () {
      final r = readyMerchant(), c = r.capital.colony;
      final v = c.visits.values.singleWhere(
        (v) => v.role == VisitorRole.merchant,
      );
      expect(c.planning.any((q) => q.id == v.id), isTrue);
      expect(v.completed, isTrue);
      for (var i = 0; i < 7; i++) {
        final save = r.encode(compactTerrain: true);
        expect(
          SettlementRegion.decode(save).encode(compactTerrain: true),
          save,
        );
        expect(v.progress, closeTo(6, 1e-8));
        expect(c.visitorEarned, 2000);
        expect(c.guestCompletions['merchant'], 1);
        r.update(.05);
      }
      expect(v.actor.activity, Activity.returning);
    },
  );

  test('older completed merchant timers need matching evidence and resume without another payment', () {
    final r = readyMerchant(), c = r.capital.colony;
    final v = c.visits.values.singleWhere(
      (v) => v.role == VisitorRole.merchant,
    );
    for (var i = 0; i < 7; i++) {
      r.update(.05);
    }
    final raw = jsonDecode(r.encode());
    final data = raw['towns'][0]['colony']['colony']['visitors'];
    final row = (data['active'] as List).singleWhere((p) => p['id'] == v.id);
    row['progress'] = 6.1;
    final checkpoint = SettlementRegion.decodeCheckpoint(jsonEncode(raw));
    expect(checkpoint.recovered, isTrue);
    final copy = checkpoint.region, restored = copy.capital.colony;
    expect(restored.visits[v.id]!.progress, 6);
    expect(SettlementRegion.decodeCheckpoint(copy.encode()).recovered, isFalse);
    for (var i = 0; i < 1000 && restored.visits.containsKey(v.id); i++) {
      copy.update(.05);
    }
    expect(restored.visits.containsKey(v.id), isFalse);
    expect(restored.visitorEarned, 2000);
    expect(restored.visitHistory.where((h) => h.visit == v.id), hasLength(1));
    row['progress'] = 19;
    expect(
      () => SettlementRegion.decode(jsonEncode(raw)),
      throwsFormatException,
    );
    row['progress'] = 6.1;
    row['leaving'] = false;
    expect(
      () => SettlementRegion.decode(jsonEncode(raw)),
      throwsFormatException,
    );
    row['leaving'] = true;
    final receipt = (data['history'] as List).singleWhere(
      (h) => h['visit'] == v.id,
    );
    receipt['venue'] = 'market-999';
    expect(
      () => SettlementRegion.decode(jsonEncode(raw)),
      throwsFormatException,
    );
    receipt['venue'] = v.venue;
    receipt['at'] = c.clock;
    expect(
      () => SettlementRegion.decode(jsonEncode(raw)),
      throwsFormatException,
    );
    data['history'] = [];
    expect(
      () => SettlementRegion.decode(jsonEncode(raw)),
      throwsFormatException,
    );
  });

  test(
    'the final Inn tick saves a rested visitor at the Inn before walking home',
    () {
      final c = town();
      c.visitorCooldown[VisitorRole.merchant] = 1e9;
      paint(c, Tool.inn, const Cell(10, 16));
      until(c, () => c.visits.values.any((v) => v.rested));
      final v = c.visits.values.firstWhere((v) => v.rested);
      expect(v.actor.cell, c.placeAccess(v.inn));
      final copy = Colony.decode(c.encode());
      expect(copy.encode(), c.encode());
      final legacy = jsonDecode(c.encode());
      final actor = (legacy['colony']['visitors']['active'] as List)
          .singleWhere((row) => row['id'] == v.id)['actor'];
      actor['activity'] = 'socialising';
      expect(Colony.decode(jsonEncode(legacy)).encode(), c.encode());
      (legacy['colony']['planning'] as List).removeWhere(
        (q) => q['id'] == v.id,
      );
      expect(() => Colony.decode(jsonEncode(legacy)), throwsFormatException);
      final count = c.session.condition(v.inn!).uses;
      advance(c, 20);
      advance(copy, 20);
      expect(copy.encode(), c.encode());
      expect(c.session.condition(v.inn!).uses, count);
    },
  );

  test('a paid guest behind a broken road keeps their record while later visits roll off', () {
    final c = town();
    until(c, () => c.visitorEarned > 0);
    final guest = c.visits.values.firstWhere(
      (v) => v.role == VisitorRole.merchant,
    );
    paint(c, Tool.remove, const Cell(7, 15));
    paint(c, Tool.green, const Cell(1, 14));
    advance(c, 30 * Rules.day);
    expect(c.visits, contains(guest.id));
    expect(c.visitHistory, hasLength(24));
    expect(c.guestCompletions['storyteller'], greaterThanOrEqualTo(24));
    expect(c.visitHistory.any((h) => h.visit == guest.id), isTrue);
    final lastOut = c.visitHistory.firstWhere((h) => h.visit != guest.id);
    until(c, () => !c.visitHistory.contains(lastOut), 12000);
    final copy = Colony.decode(c.encode());
    expect(copy.encode(), c.encode());
    // Recreate the rolling list from before active visitors were retained.
    final legacy = jsonDecode(c.encode());
    final visits = legacy['colony']['visitors'];
    final history = visits['history'] as List;
    history.removeWhere((row) => row['visit'] == guest.id);
    expect(() => Colony.decode(jsonEncode(legacy)), throwsFormatException);
    history.insert(0, lastOut.toJson());
    final old = Colony.decode(jsonEncode(legacy));
    expect(old.visitHistory, hasLength(24));
    expect(old.guestCompletions, c.guestCompletions);
    expect(Colony.decode(old.encode()).encode(), old.encode());
    visits['completions']['merchant'] = 0;
    expect(() => Colony.decode(jsonEncode(legacy)), throwsFormatException);
    paint(old, Tool.path, const Cell(7, 15));
    until(old, () => !old.visits.containsKey(guest.id));
    expect(old.visitorEarned, 2000);
    paint(copy, Tool.path, const Cell(7, 15));
    until(copy, () => !copy.visits.containsKey(guest.id));
    expect(copy.visitorEarned, 2000);
  }, timeout: const Timeout(Duration(seconds: 90)));
}
