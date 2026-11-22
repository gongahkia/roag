import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/debug_session.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/region.dart';

import '../tool/goal09_fixture.dart' show baseTown;

void main() {
  SettlementRegion fixture() => SettlementRegion.fromColony(baseTown());
  test('Sudo commands and simulation own a disposable deep copy', () {
    final original = fixture(), before = original.encode();
    final d = SettlementDebugSession(original);
    d.command({'action': 'coins', 'amount': 100});
    d.command({'action': 'freeBuild', 'value': true});
    d.command({'action': 'goods', 'good': 'materials', 'amount': 6});
    d.command({'action': 'incident', 'kind': 'fire'});
    expect(d.region.active.colony.incident, isNotNull);
    d.command({'action': 'step', 'ticks': 200});
    expect(d.region.clock, greaterThan(original.clock));
    expect(original.encode(), before);
    expect(
      SettlementRegion.decode(d.region.encode()).encode(),
      d.region.encode(),
    );
    expect(jsonDecode(d.snapshot())['state']['clock'], d.region.clock);
    d.close();
    expect(
      () => d.command({'action': 'coins', 'amount': 100}),
      throwsStateError,
    );
    expect(() => d.snapshot(), throwsStateError);
    expect(original.encode(), before);
  });
  test('20x scales once and agrees with twenty ordinary ticks, including all town clocks', () {
    final r = fixture()..setFreeBuild(true);
    r.discover('site-01');
    r.found('site-01');
    final a = SettlementRegion.decode(r.encode()),
        b = SettlementRegion.decode(r.encode());
    final clock = a.clock;
    a.setSpeed(20);
    a.update(.05);
    b.setSpeed(1);
    for (var i = 0; i < 20; i++) {
      b.update(.05);
    }
    expect(a.clock - clock, closeTo(1, 1e-8));
    expect(a.towns.values.every((t) => t.colony.clock == a.clock), isTrue);
    expect(SettlementRegion.decode(a.encode()).speed, 20);
    a.setSpeed(0);
    b.setSpeed(0);
    expect(a.encode(), b.encode());
  });
  test(
    'bad commands spend no time or currency and snapshots consume no RNG',
    () {
      final d = SettlementDebugSession(fixture()), before = d.region.encode();
      for (final command in <Map<String, dynamic>>[
        {'action': 'speed', 'value': 21},
        {'action': 'speed', 'value': 3},
        {'action': 'step', 'ticks': 201},
        {'action': 'step', 'ticks': -1},
        {'action': 'coins', 'amount': -1},
        {'action': 'goods', 'good': 'fake', 'amount': 2},
        {'action': 'freeBuild', 'value': 'yes'},
        {'action': 'incident', 'kind': 'fake'},
        {'action': 'unknown'},
      ]) {
        expect(() => d.command(command), throwsFormatException);
        expect(d.region.encode(), before);
      }
      for (var i = 0; i < 20; i++) {
        d.snapshot();
      }
      expect(d.region.encode(), before);
    },
  );
  test('test goods cap, are labelled as fixture grants, and cannot overflow the save codec', () {
    final d = SettlementDebugSession(fixture());
    for (var i = 0; i < 10; i++) {
      d.command({'action': 'goods', 'good': 'materials', 'amount': 24});
    }
    expect(d.region.active.stock[TradeGood.materials], 24);
    expect(d.region.active.produced[TradeGood.materials], 24);
    expect(d.region.history.last['kind'], 'debug');
    expect(
      SettlementRegion.decode(d.region.encode()).encode(),
      d.region.encode(),
    );
  });
  test('an ineligible test incident restores consent and leaves the copy unchanged', () {
    final d = SettlementDebugSession(
      SettlementRegion.fromColony(Colony(LandscapeSession(Landscape.create()))),
    );
    final before = d.region.encode();
    expect(
      () => d.command({'action': 'incident', 'kind': 'fire'}),
      throwsStateError,
    );
    expect(d.region.encode(), before);
  });
}
