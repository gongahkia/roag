import 'package:flutter_test/flutter_test.dart';
import 'package:roag/ambience.dart';
import 'package:roag/music.dart';
import 'package:roag/street_music.dart';
import 'package:roag/terrain.dart';
import 'package:roag/weather.dart';

void main() {
  const lute = (key: 7, harp: false, level: .8);
  const harp = (key: 9, harp: true, level: .5);

  // a minute of play, asked for every tenth of a second.
  List<(Note, double, double)> play(
    StreetMusic s,
    Busker? Function(double now) who, [
    double from = 0,
    double to = 60,
  ]) => [
    for (var k = 0; from + k * .1 < to; k++)
      ...s.due(from + k * .1, who(from + k * .1)),
  ];

  test('a tune is soft, in key, and comes back round', () {
    for (final h in [false, true]) {
      for (var seed = 0; seed < 40; seed++) {
        final tune = StreetMusic.tune(seed, h);
        expect(tune, isNotEmpty);
        expect(tune.last.beat * 60 / 70 + 2, lessThan(StreetMusic.longest));
        for (final n in tune) {
          expect(n.inst, h ? 'harp' : 'lute');
          expect(n.midi, inInclusiveRange(40, 90));
          expect(n.vel, inInclusiveRange(.1, .7));
        }
        // the second phrase repeats the first.
        List<(double, int)> part(double from) => [
          for (final n in tune)
            if (n.beat >= from && n.beat < from + 8 && n.vel == .7)
              (n.beat - from, n.midi),
        ];
        expect(part(8), part(0));
      }
    }
  });

  test('one musician at a time, with a rest between tunes', () {
    final s = StreetMusic(3);
    final notes = play(s, (now) => now < 12 ? lute : harp);
    expect(notes.map((n) => n.$1.inst).toSet(), {'lute', 'harp'});
    final last = notes.lastWhere((n) => n.$1.inst == 'lute').$2;
    final first = notes.firstWhere((n) => n.$1.inst == 'harp').$2;
    expect(first, greaterThan(last + 1));
    for (final (n, at, _) in notes) {
      expect(n.vel, lessThanOrEqualTo(.7));
      expect(at, greaterThanOrEqualTo(0));
    }
  });

  test('silent with nobody in view, and when the music returns', () {
    final s = StreetMusic(3);
    expect(play(s, (_) => null), isEmpty);
    expect(play(s, (_) => lute, 60, 66), isNotEmpty);
    expect(s.playingAt(66), isTrue);
    s.stop(66);
    expect(s.playingAt(66), isFalse);
    // no room for a whole tune before the next piece: better none.
    expect(StreetMusic(3).due(1, lute, quiet: 5), isEmpty);
    expect(StreetMusic(3).due(1, lute, quiet: 40), isNotEmpty);
    // a tab that slept picks up without a burst of late notes.
    play(s, (_) => lute, 70, 76);
    expect(s.due(500, lute).length, lessThan(6));
  });

  test('jungle birds call on the coast alone, by day and in the dry', () {
    double at(Landscape land, double day, String sky) {
      final t = Terrain(3631164414, landscape: land);
      return ambientMix(
        t,
        left: 0,
        top: 0,
        right: t.width - 1,
        bottom: t.height - 1,
        day: day,
        weather: Weather.named(sky)!,
      )['jungle']!;
    }

    expect(at(Landscape.tropicalCoast, .3, 'clear'), greaterThan(.05));
    expect(at(Landscape.tropicalCoast, .9, 'clear'), lessThan(.05));
    expect(at(Landscape.tropicalCoast, .3, 'rain'), lessThan(.05));
    expect(at(Landscape.temperate, .3, 'clear'), 0);
  });
}
