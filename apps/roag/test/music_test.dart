import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:roag/celebrations.dart';
import 'package:roag/music.dart';
import 'package:roag/terrain.dart';
import 'package:roag/weather.dart';

void main() {
  final clear = Weather.named('clear')!, rain = Weather.named('rain')!;
  final day = Mood.at(.35, clear), night = Mood.at(.9, clear);

  test('the mood follows the clock and the sky', () {
    expect(day.energy, greaterThan(night.energy));
    expect(day.brightness, greaterThan(night.brightness));
    expect(Mood.at(.35, rain).brightness, lessThan(day.brightness));
    expect(night.minor, greaterThan(day.minor));
    expect(Mood.at(17.4, clear).season, 3);
  });

  test('pieces are seeded, 2-5 minutes, 60-86 bpm, notes in range', () {
    for (var seed = 1; seed < 80; seed++) {
      final p = Piece(seed, seed % 4, seed.isEven ? day : night);
      expect(p.tempo, inInclusiveRange(60, 86));
      expect(p.seconds, inInclusiveRange(95, 330));
      expect(p.roles.first, 'intro');
      expect(p.roles.last, 'end');
      final again = Piece(seed, seed % 4, seed.isEven ? day : night);
      for (var b = 0; b < p.bars; b++) {
        final notes = p.bar(b, day);
        expect(again.bar(b, day).length, notes.length);
        for (final n in notes) {
          expect(n.beat, inInclusiveRange(0, p.meter + .2), reason: n.inst);
          expect(n.vel, inInclusiveRange(0, 1));
          final (lo, hi) = switch (n.inst) {
            'bass' || 'upright' => (34, 60),
            'pad' => (40, 80),
            'ep' || 'guitar' || 'vibes' || 'organ' => (40, 90),
            'bell' || 'flute' || 'marimba' => (55, 90),
            _ => (0, 0),
          };
          expect(n.midi, inInclusiveRange(lo, hi), reason: n.inst);
        }
      }
    }
    final a = Piece(1, 0, day), b = Piece(2, 0, day);
    expect(
      [a.key, a.tempo, a.progression] == [b.key, b.tempo, b.progression],
      isFalse,
    );
  });

  test('pieces vary in mode, band, chords and tunes', () {
    final modes = <Mode>{}, keys = <String>{}, leads = <String>{};
    final basses = <String>{}, progressions = <String>{};
    var bridges = 0, lifts = 0, eights = 0;
    for (var i = 0; i < 400; i++) {
      final p = Piece(7, i, i.isEven ? day : night);
      modes.add(p.mode);
      keys.add(p.keys);
      leads.add(p.lead);
      basses.add(p.bass);
      progressions.add('${p.mode} ${p.progression}');
      expect(p.keys, isNot(p.lead));
      if ('${p.bridge}' != '${p.progression}') bridges++;
      if (p.progression.length == 8) eights++;
      if (p.liftFrom < p.bars) {
        lifts++;
        expect(p.roles[p.liftFrom], 'A');
      }
    }
    expect(modes, Mode.values.toSet());
    expect(keys, {'ep', 'guitar', 'vibes', 'organ'});
    expect(leads, containsAll(['bell', 'flute', 'marimba']));
    expect(basses, {'bass', 'upright'});
    expect(progressions.length, greaterThan(25));
    expect(bridges, greaterThan(380));
    expect(eights, greaterThan(20));
    expect(lifts, inInclusiveRange(40, 130));
  });

  test('a lifted piece moves its last A up a whole step', () {
    final p = [for (var i = 0; i < 200; i++) Piece(11, i, day)]
        .firstWhere((p) => p.liftFrom < p.bars);
    int low(int bar) =>
        p.bar(bar, day).where((n) => n.inst == p.bass).map((n) => n.midi).first;
    final a = p.roles.indexOf('A');
    // the same chord of the progression, before and after the lift.
    final after = p.liftFrom + (a - p.liftFrom) % p.progression.length;
    final before = a;
    expect((low(after) - low(before)) % 12, 2);
  });

  test('grooves, forms and landscapes change the pieces', () {
    Map<Object, int> count(Landscape land, Object Function(Piece) of) {
      final out = <Object, int>{};
      for (var i = 0; i < 300; i++) {
        final k = of(Piece(21, i, i.isEven ? day : night, land: land));
        out[k] = (out[k] ?? 0) + 1;
      }
      return out;
    }

    final grooves = count(Landscape.temperate, (p) => p.groove);
    expect(grooves.keys.toSet(), Groove.values.toSet());
    expect(
      count(Landscape.temperate, (p) => p.form).keys.toSet(),
      Form.values.toSet(),
    );
    int share(Landscape land, Object Function(Piece) of, Object what) =>
        count(land, of)[what] ?? 0;
    expect(
      share(Landscape.mushroomForest, (p) => p.lead, 'marimba'),
      greaterThan(share(Landscape.temperate, (p) => p.lead, 'marimba') * 1.5),
    );
    expect(
      share(Landscape.tundra, (p) => p.groove, Groove.none),
      greaterThan(share(Landscape.temperate, (p) => p.groove, Groove.none)),
    );
    expect(
      share(Landscape.desert, (p) => p.keys, 'guitar'),
      greaterThan(share(Landscape.temperate, (p) => p.keys, 'guitar')),
    );
    // desert drums are hand drums; waltzes have three beats.
    final desert = [
      for (var i = 0; i < 200; i++) Piece(3, i, day, land: Landscape.desert),
    ];
    final insts = {
      for (final p in desert)
        for (var b = 0; b < p.bars; b++)
          for (final n in p.bar(b, day)) n.inst,
    };
    expect(insts, contains('tom'));
    expect(insts, isNot(contains('kick')));
    final waltz = desert.firstWhere((p) => p.groove == Groove.waltz);
    expect(waltz.meter, 3);
    expect(waltz.barSeconds, closeTo(3 * waltz.beatSeconds, 1e-9));
    final drift = [for (var i = 0; i < 300; i++) Piece(4, i, day)]
        .firstWhere((p) => p.form == Form.drift);
    expect(drift.groove, Groove.none);
    expect(drift.seconds, lessThan(200));
  });

  test('a piece avoids the chords and band of the one before', () {
    for (var i = 1; i < 300; i++) {
      final before = Piece(5, i - 1, day), p = Piece(5, i, day, after: before);
      expect('${p.keys}/${p.lead}' == '${before.keys}/${before.lead}', isFalse);
      if (p.mode == before.mode && p.mode.pool.length > 1) {
        expect('${p.progression}' == '${before.progression}', isFalse);
      }
    }
  });

  test('drums thin out when the mood is low', () {
    final p = Piece(5, 0, day);
    final bar = p.roles.indexOf('A');
    int hits(Mood m) => p.bar(bar, m).where((n) => n.midi == 0).length;
    expect(hits(day), greaterThan(hits(night)));
    expect(p.bar(0, day).where((n) => n.midi == 0), isEmpty); // intro
  });

  test('the player plays a piece, then leaves a 1-3 minute gap', () {
    final player = MusicPlayer(9);
    final times = <double>[];
    for (var t = 0.0; t < 900; t += .05) {
      for (final (_, at, len) in player.due(t, () => day)) {
        expect(at, greaterThanOrEqualTo(t));
        expect(at, lessThan(t + 5)); // within the next bar or so
        expect(len, greaterThan(0));
        times.add(at);
      }
    }
    times.sort();
    expect(times.first, closeTo(4, .5));
    final gaps = [
      for (var i = 1; i < times.length; i++)
        if (times[i] - times[i - 1] > 20) times[i] - times[i - 1],
    ];
    expect(gaps, isNotEmpty);
    for (final g in gaps) {
      expect(g, inInclusiveRange(60, 195)); // 1-3 minutes plus the tail
    }
  });

  test('the player picks up again after falling behind', () {
    final player = MusicPlayer(3);
    player.due(0, () => day);
    player.due(5, () => day);
    final late = player.due(60, () => day); // the tab was hidden
    expect(late, isNotEmpty);
    for (final (_, at, _) in late) {
      expect(at, greaterThanOrEqualTo(60));
    }
  });

  test('each gathering gets a lively tune of its own', () {
    for (final f in Festival.values) {
      for (var i = 0; i < 6; i++) {
        final p = Piece(5, i, night, festival: f);
        expect(p.festival, f);
        expect(p.form, isNot(Form.drift));
        expect(p.groove, isNot(Groove.none));
        expect(p.seconds, lessThan(110)); // about the length of the evening
        expect(p.minor, f == Festival.bonfire);
      }
    }
    final waltzes = [
      for (var i = 0; i < 12; i++)
        Piece(5, i, night, festival: Festival.blossomFair).groove,
    ].where((g) => g == Groove.waltz);
    expect(waltzes.length, greaterThanOrEqualTo(6)); // mostly waltzes
  });

  test('a gathering\'s tune follows the last piece, never over it', () {
    final player = MusicPlayer(9);
    Festival? now;
    final notes = <(double, bool)>[]; // (start, from a gathering's tune)
    for (var t = 0.0; t < 400; t += .05) {
      if (t >= 30 && t < 200) now = Festival.harvestFeast;
      if (t >= 200) now = null;
      for (final (_, at, len) in player.due(t, () => day, () => now)) {
        notes.add((at, player.piece?.festival != null));
        expect(len, greaterThan(0));
      }
    }
    final ordinary = [
      for (final (a, f) in notes)
        if (!f) a,
    ]..sort();
    final festive = [
      for (final (a, f) in notes)
        if (f) a,
    ]..sort();
    expect(festive, isNotEmpty);
    // the first piece rounds off and ends before the gathering's begins.
    final before = ordinary.where((a) => a < festive.first);
    expect(before.last, lessThan(festive.first));
    expect(festive.first, lessThan(30 + 50)); // it doesn't wait for a gap
    // played once: no second gathering tune during the same evening.
    final spans = <double>[];
    for (var i = 1; i < festive.length; i++) {
      if (festive[i] - festive[i - 1] > 20) spans.add(festive[i]);
    }
    expect(spans, isEmpty);
  });

  test('a new town waits longer before its first tune', () {
    final player = MusicPlayer(7)..firstDelay = 45;
    final mood = Mood.at(1.3, Weather(7, 1.3));
    var first = double.infinity;
    for (var t = 0.0; t < 120 && first.isInfinite; t += .25) {
      for (final (_, at, _) in player.due(t, () => mood)) {
        first = math.min(first, at);
      }
    }
    expect(first, closeTo(45, .5));
  });
}
