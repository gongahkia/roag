import 'dart:math' as math;

import 'music.dart';
import 'rng.dart';

/// someone playing in view: who, on what, and how loud from here (0..1).
typedef Busker = ({int key, bool harp, double level});

/// the lute or harp of one street musician (24a). It is only heard in the
/// quiet between pieces, so it never plays over the music, and it keeps the
/// key of the piece before. Feed it the audio clock like [MusicPlayer].
class StreetMusic {
  StreetMusic(this.seed);
  final int seed;

  static const lookahead = .6, rest = 9.0; // seconds between tunes
  static const longest = 30.0; // seconds a tune may take, with its last ring
  int? _who; // who the tune belongs to
  int _tune = 0, _next = 0; // tunes begun; the next note of this one
  double _start = 0, _end = -1e9;
  var _notes = <Note>[];
  double _beat = .75; // seconds

  /// true while a tune sounds, and as its last note rings.
  bool playingAt(double now) => _who != null && now < _end + 2;

  /// the music is back, or nobody plays in view: no more notes.
  void stop(double now) {
    if (_who == null) return;
    _who = null;
    _end = math.min(_end, now);
  }

  /// [quiet] is how long the music rests: a tune only starts if it can end.
  List<(Note, double, double)> due(
    double now,
    Busker? who, {
    Piece? last,
    double quiet = double.infinity,
  }) {
    if (who == null) {
      stop(now);
      return const [];
    }
    if (_who != who.key || _next >= _notes.length) {
      // a tune ends before anyone else takes over, then there is a rest.
      if (now < _end + (_who == who.key ? rest : 3)) return const [];
      if (quiet < longest) return const [];
      _who = who.key;
      _notes = tune(hash(seed, who.key, _tune++), who.harp, last);
      _next = 0;
      _start = now + .15;
      _beat = 60 / (70 + hash(seed, who.key) % 14);
      _end = _start + _notes.last.beat * _beat;
    }
    final out = <(Note, double, double)>[];
    while (_next < _notes.length) {
      final n = _notes[_next];
      final at = _start + n.beat * _beat;
      if (at > now + lookahead) break;
      _next++;
      if (at < now - .05) continue; // the tab slept: skip what was missed
      final vel = n.vel * who.level;
      out.add((
        Note(n.inst, n.beat, n.dur, n.midi, vel),
        math.max(at, now),
        n.dur * _beat,
      ));
    }
    return out;
  }

  /// a small tune in four phrases, the first coming back round: A A B A.
  static List<Note> tune(int seed, bool harp, [Piece? last]) {
    final r = Rng(seed);
    final scale = last?.mode.scale ?? Mode.major.scale;
    final key = last?.key ?? 7;
    final root = 50 + (key - 2) % 12; // 50 to 61
    int pitch(int step) => root + 12 + scale[step % 5] + 12 * (step ~/ 5);
    List<(double, double, int)> phrase(int from) {
      final out = <(double, double, int)>[];
      var step = from, beat = 0.0;
      while (beat < 6) {
        final long = r.nextDouble() < .35
            ? 1.5
            : (r.nextDouble() < .5 ? 1.0 : .5);
        out.add((beat, long, step));
        beat += long;
        step = (step + r.nextInt(5) - 2).clamp(0, 6);
      }
      return out..add((6, 2, 0)); // comes home, and breathes
    }

    final a = phrase(2 + r.nextInt(2)), b = phrase(4 + r.nextInt(2));
    final inst = harp ? 'harp' : 'lute';
    final out = <Note>[];
    for (final (k, tune) in [a, a, b, a].indexed) {
      final at = k * 8.0;
      for (final (beat, dur, step) in tune) {
        out.add(Note(inst, at + beat, dur + .5, pitch(step), .7));
      }
      if (harp) {
        // a slow broken chord underneath.
        for (final (j, step) in const [0, 2, 3].indexed) {
          for (final bar in const [0.0, 4.0]) {
            final low =
                root + scale[bar == 0 || k != 2 ? step : (step + 1) % 5];
            out.add(Note(inst, at + bar + j * .5, 3, low, .38));
          }
        }
      } else {
        out
          ..add(Note(inst, at, 3, root, .45))
          ..add(Note(inst, at + 4, 3, root + (k == 2 ? 5 : 7) - 12, .4));
      }
    }
    return out..sort((x, y) => x.beat.compareTo(y.beat));
  }
}
