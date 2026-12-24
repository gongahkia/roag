import 'dart:math' as math;

import 'residents.dart';
import 'rng.dart';

/// a pastime in view: which, how long it has gone on, how loud from here.
typedef Earshot = ({int key, Share kind, double age, double level});

/// one soft sound, at a time on the audio clock.
typedef Hit = ({String clip, double at, double gain, double rate});

/// the quiet sounds of a few pastimes (31): hand drums, a cooking fire and a
/// punt pole. They follow the pastime's own clock, so what is heard matches
/// what is drawn. Feed it every frame.
class PastimeSound {
  static const audible = {Share.drums, Share.soup, Share.chestnuts, Share.punt};
  static const lookahead = .2;

  /// drum beats a second, and pole strokes; pastime_art.dart draws by these.
  static const beats = 2.4, stroke = 1.6;

  int? _who;
  double _anchor = 0; // audio time when the pastime began
  double _done = 0; // everything up to this age has been played

  /// [drums] is how far hand drums may be heard: 0 under any music.
  List<Hit> due(double now, Earshot? o, {double drums = 1}) {
    if (o == null || now < 0) {
      _who = null;
      return const [];
    }
    final offset = now - o.age;
    if (_who != o.key) {
      _who = o.key;
      _anchor = offset;
      _done = o.age;
    } else if ((offset - _anchor).abs() > .1) {
      _anchor = offset; // paused, or the tab slept
    } else {
      _anchor += (offset - _anchor) * .05; // evens out uneven frames
    }
    final to = o.age + lookahead;
    if (to <= _done) return const [];
    final out = <Hit>[];
    void add(String clip, double age, double gain, [double rate = 1]) {
      final g = gain * o.level;
      if (g <= .01) return;
      out.add((
        clip: clip,
        at: math.max(now, _anchor + age),
        gain: g,
        rate: rate,
      ));
    }

    // every whole step of [every] seconds that has just come due.
    void steps(double every, double from, void Function(int k, double age) f) {
      for (var k = ((_done - from) / every).ceil(); ; k++) {
        final age = from + k * every;
        if (age >= to) break;
        if (k >= 0 && age >= _done) f(k, age);
      }
    }

    switch (o.kind) {
      case Share.drums:
        const low = [1.0, .22, .5, .3, .8, .2, .55, .3];
        const high = [.25, .5, .2, .6, .25, .45, .35, .7];
        final soft = drums * math.min(1.0, o.age / 3);
        steps(1 / beats, 0, (k, age) {
          // every fourth bar turns round, so it doesn't sit in one loop.
          final turn = k ~/ 8 % 4 == 3 && k % 8 > 4 ? 1.35 : 1.0;
          final sway = .85 + hash(o.key, k, 981) % 30 / 100;
          add('drum', age, low[k % 8] * soft * sway, .97 + k % 3 * .02);
          add('drumhi', age + .5 / beats, high[k % 8] * soft * sway * turn);
        });
      case Share.soup || Share.chestnuts:
        steps(
          .5,
          0,
          (k, age) => add(
            'ember',
            age,
            .6 + hash(o.key, k, 984) % 40 / 100,
            .9 + k % 3 * .1,
          ),
        );
        steps(.11, 0, (k, age) {
          final h = hash(o.key, k, 982);
          if (h % 100 >= 42) return;
          final loud = h % 11 == 0 ? 1.0 : .25 + (h >> 8) % 40 / 100;
          add(
            'crackle',
            age + (h >> 4) % 9 / 100,
            loud,
            .7 + (h >> 6) % 8 / 10,
          );
        });
      case Share.punt:
        // as the pole goes in; it is still while people board.
        steps(math.pi * 2 / stroke, math.pi / 2 / stroke, (k, age) {
          if (age < 2.6) return;
          add(
            'splash',
            age,
            .8 + hash(o.key, k, 983) % 20 / 100,
            .9 + k % 3 * .1,
          );
        });
      default:
    }
    _done = to;
    return out;
  }
}
