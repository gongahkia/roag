import 'package:flutter_test/flutter_test.dart';
import 'package:roag/music.dart';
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

  test('pieces are seeded, 3-5 minutes, 68-80 bpm, notes in range', () {
    for (var seed = 1; seed < 30; seed++) {
      final p = Piece(seed, seed % 4, seed.isEven ? day : night);
      expect(p.tempo, inInclusiveRange(68, 80));
      expect(p.seconds, inInclusiveRange(150, 330));
      expect(p.form.first, 'intro');
      expect(p.form.last, 'end');
      final again = Piece(seed, seed % 4, seed.isEven ? day : night);
      for (var b = 0; b < p.bars; b++) {
        final notes = p.bar(b, day);
        expect(again.bar(b, day).length, notes.length);
        for (final n in notes) {
          expect(n.beat, inInclusiveRange(0, 4.2), reason: n.inst);
          expect(n.vel, inInclusiveRange(0, 1));
          final (lo, hi) = switch (n.inst) {
            'bass' => (34, 60),
            'ep' || 'pad' => (40, 80),
            'bell' => (55, 90),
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

  test('drums thin out when the mood is low', () {
    final p = Piece(5, 0, day);
    final bar = p.form.indexOf('A');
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
    expect(times.first, closeTo(MusicPlayer.firstDelay, .5));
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
}
