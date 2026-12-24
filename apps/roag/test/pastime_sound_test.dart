import 'package:flutter_test/flutter_test.dart';
import 'package:roag/pastime_sound.dart';
import 'package:roag/residents.dart';

void main() {
  // plays a pastime for a while at 60 frames a second.
  List<Hit> play(
    Share kind, {
    double seconds = 20,
    double drums = 1,
    double level = 1,
    bool Function(double)? paused,
  }) {
    final s = PastimeSound(), out = <Hit>[];
    var age = .01;
    for (var now = 5.0; now < 5 + seconds; now += 1 / 60) {
      if (!(paused?.call(now) ?? false)) age += 1 / 60;
      final o = (key: 7, kind: kind, age: age, level: level);
      final hits = s.due(now, o, drums: drums);
      for (final h in hits) {
        expect(h.at, greaterThanOrEqualTo(now));
        expect(h.at, lessThan(now + .6));
        expect(h.gain, inInclusiveRange(0, 1.6));
      }
      out.addAll(hits);
    }
    return out;
  }

  test('drums keep an even beat', () {
    final low = [
      for (final h in play(Share.drums))
        if (h.clip == 'drum') h.at,
    ];
    expect(low.length, inInclusiveRange(44, 49));
    for (var k = 1; k < low.length; k++) {
      expect(low[k] - low[k - 1], closeTo(1 / PastimeSound.beats, .01));
    }
  });

  test('drums are silent under music, and softer from further off', () {
    expect(play(Share.drums, drums: 0), isEmpty);
    double loudest(double level) => play(
      Share.drums,
      level: level,
    ).map((h) => h.gain).reduce((a, b) => a > b ? a : b);
    expect(loudest(.4), lessThan(loudest(1) * .5));
  });

  test('a fire crackles unevenly, over a soft breath', () {
    for (final kind in [Share.soup, Share.chestnuts]) {
      final hits = play(kind);
      final pops = hits.where((h) => h.clip == 'crackle').length;
      expect(pops, inInclusiveRange(40, 120));
      expect(hits.where((h) => h.clip == 'ember').length, closeTo(40, 2));
    }
  });

  test('a punt pole splashes once a stroke, after boarding', () {
    final hits = play(Share.punt);
    expect(hits.map((h) => h.clip).toSet(), {'splash'});
    expect(hits.length, inInclusiveRange(4, 5));
    expect(hits.first.at, greaterThan(5 + 2.5));
  });

  test('nothing plays while paused, and nothing piles up after', () {
    bool paused(double now) => now > 10 && now < 15;
    final hits = play(Share.drums, paused: paused);
    expect(hits.where((h) => h.at > 10.7 && h.at < 15), isEmpty);
    final low = [
      for (final h in hits)
        if (h.clip == 'drum') h.at,
    ];
    for (var k = 1; k < low.length; k++) {
      expect(low[k] - low[k - 1], greaterThan(.25));
    }
  });

  test('other pastimes and none make no sound', () {
    expect(play(Share.kites), isEmpty);
    expect(PastimeSound().due(3, null), isEmpty);
  });
}
