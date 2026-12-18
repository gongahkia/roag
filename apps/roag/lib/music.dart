import 'dart:math' as math;

import 'daylight.dart';
import 'rng.dart';
import 'seasons.dart';
import 'weather.dart';

/// one note or drum hit. [beat] counts from the start of its bar.
class Note {
  const Note(this.inst, this.beat, this.dur, this.midi, this.vel);
  final String inst; // ep, bell, bass, pad, kick, snare, hat
  final double beat, dur; // in beats
  final int midi; // 0 for drums
  final double vel; // 0..1
}

/// what the music should feel like now, from the clock and the sky.
class Mood {
  const Mood({
    required this.energy,
    required this.brightness,
    required this.minor,
    required this.season,
    required this.night,
  });

  factory Mood.at(double day, Weather sky) {
    final light = Daylight(day), s = Seasons(day), f = light.f;
    // brightest late morning, softest deep at night.
    final daytime = f < .1
        ? f / .1 * .6
        : f < .65
        ? .6 + .4 * math.sin(math.pi * (f - .1) / .55)
        : f < .8
        ? .6 * (1 - (f - .65) / .15)
        : 0.0;
    final damp = 1 - .35 * sky.fog - .25 * sky.rain - .15 * s.winter;
    return Mood(
      energy: ((.25 + .65 * daytime) * damp).clamp(0.0, 1.0),
      brightness: ((.3 + .65 * daytime) * (1 - .3 * sky.rain - .2 * sky.fog))
          .clamp(0.0, 1.0),
      minor:
          (.2 +
                  .35 * s.autumn +
                  .3 * s.winter +
                  .3 * light.night +
                  .2 * sky.rain)
              .clamp(0.0, .9),
      season: s.index,
      night: light.night,
    );
  }

  final double energy, brightness; // 0..1
  final double minor; // chance a new piece is in a minor key
  final int season; // 0 spring .. 3 winter
  final double night; // 0..1
}

// chord shapes as semitones above the root.
const _shapes = <String, List<int>>{
  'maj7': [0, 4, 7, 11],
  'maj9': [0, 4, 7, 11, 14],
  'maj7#11': [0, 4, 11, 14, 18],
  'm7': [0, 3, 7, 10],
  'm9': [0, 3, 7, 10, 14],
  'dom9': [0, 4, 7, 10, 14],
  'dom13': [0, 4, 10, 14, 21],
  'm7b5': [0, 3, 6, 10],
  '7b9': [0, 4, 7, 10, 13],
  'sus': [0, 5, 7, 10, 14],
};

// one chord per bar: (semitones above the key, shape).
const _major = <List<(int, String)>>[
  [(2, 'm9'), (7, 'dom13'), (0, 'maj9'), (9, 'm9')],
  [(5, 'maj7'), (4, 'm7'), (2, 'm9'), (0, 'maj9')],
  [(0, 'maj9'), (0, 'maj9'), (5, 'maj9'), (5, 'maj9')],
  [(0, 'maj7'), (9, 'm9'), (2, 'm9'), (7, 'dom9')],
  [(5, 'maj9'), (7, 'dom13'), (4, 'm7'), (9, 'm9')],
  [(2, 'm9'), (7, 'dom9'), (4, 'm7'), (9, '7b9')],
];
const _minor = <List<(int, String)>>[
  [(0, 'm9'), (5, 'm9'), (10, 'dom13'), (3, 'maj7')],
  [(0, 'm9'), (8, 'maj7'), (2, 'm7b5'), (7, '7b9')],
  [(0, 'm9'), (0, 'm9'), (5, 'm7'), (5, 'm7')],
  [(8, 'maj9'), (10, 'dom9'), (0, 'm9'), (0, 'm9')],
  [(0, 'm7'), (10, 'sus'), (8, 'maj7'), (7, '7b9')],
];

// electric piano rhythms over a bar: (beat, length).
const _comps = <List<(double, double)>>[
  [(0, 1.5), (2.5, 1.5)],
  [(0, 1), (1.5, 1), (3, 1)],
  [(0, 2.5), (3.5, .5)],
  [(.5, 1.5), (2.5, 1)],
  [(0, 3.5)],
];

/// one seeded piece: key, tempo, chords, parts and its form.
class Piece {
  Piece(this.seed, this.index, Mood mood) {
    int h(int k) => hash(seed, index, 3100 + k);
    final r = Rng(h(0));
    minor = hash01(seed, index, 3099) < mood.minor;
    tempo = 68 + (6 * (1 - mood.night)).round() + r.nextInt(5); // 68-79 bpm
    swing = .08 + .06 * r.nextDouble();
    key = r.nextInt(12);
    final pool = minor ? _minor : _major;
    var chords = pool[r.nextInt(pool.length)];
    // season colour: wintry chords hang, summer ones stretch.
    chords = [
      for (final (deg, shape) in chords)
        (
          deg,
          switch ((mood.season, shape)) {
            (3, 'maj9') => 'maj7#11',
            (3, 'dom9' || 'dom13') => 'sus',
            (1, 'dom9') => 'dom13',
            _ => shape,
          },
        ),
    ];
    progression = chords;
    _voice();
    comp = _comps[r.nextInt(_comps.length)];
    pad =
        r.nextDouble() < .3 + .4 * mood.night + .3 * (mood.season == 3 ? 1 : 0);
    lead = mood.season == 0 || mood.season == 3 || r.nextDouble() < .3
        ? 'bell'
        : 'ep';
    _motif(r);
    final seconds = 180 + 120 * r.nextDouble(); // 3-5 minutes
    final body = ((seconds / barSeconds - 8) / 8).round().clamp(2, 40) * 8;
    form = ['intro', 'intro', 'intro', 'intro'];
    const cycle = ['A', 'A', 'B', 'A', 'break', 'A', 'B', 'B'];
    for (var k = 0; form.length < 4 + body; k++) {
      final role = cycle[k % cycle.length];
      form.addAll(List.filled(role == 'break' ? 4 : 8, role));
    }
    form = form.sublist(0, 4 + body)
      ..addAll(['outro', 'outro', 'outro', 'end']);
  }

  final int seed, index;
  late final bool minor, pad;
  late final int tempo, key;
  late final double swing; // how late the off-beats fall, in beats
  late final List<(int, String)> progression;
  late final List<List<int>> voicings; // electric piano notes per chord
  late final List<(double, double)> comp;
  late final String lead;
  late final List<(double, double, int)> motif; // beat in 2 bars, length, step
  late List<String> form; // role of each bar

  int get bars => form.length;
  double get beatSeconds => 60 / tempo;
  double get barSeconds => 4 * beatSeconds;
  double get seconds => bars * barSeconds;

  int _root(int k) => (key + progression[k % progression.length].$1) % 12;

  // rootless close voicings, each led smoothly from the last.
  void _voice() {
    var centre = 63.0;
    voicings = [];
    for (var k = 0; k < progression.length; k++) {
      final shape = _shapes[progression[k].$2]!;
      final tones = shape.length > 4 ? shape.sublist(1) : shape;
      final notes = <int>[];
      for (final iv in tones) {
        final pc = (_root(k) + iv) % 12;
        var m = pc + 12 * ((centre - pc) / 12).round();
        while (notes.contains(m)) {
          m += 12;
        }
        notes.add(m.clamp(52, 79));
      }
      notes.sort();
      centre = .5 * centre + .5 * notes.reduce((a, b) => a + b) / notes.length;
      voicings.add(notes);
    }
  }

  // a short tune over two bars, as steps on the pentatonic scale.
  void _motif(Rng r) {
    final out = <(double, double, int)>[];
    var step = 3 + r.nextInt(4);
    for (var b = 0.0; b < 8; b += .5) {
      if (r.nextDouble() > .32) continue;
      step = (step + r.nextInt(5) - 2).clamp(0, 7);
      out.add((b, .5 + r.nextInt(3) * .5, step));
    }
    if (out.isEmpty) out.add((0, 1.5, 5));
    motif = out;
  }

  int _scale(int step) {
    const major = [0, 2, 4, 7, 9], minor = [0, 3, 5, 7, 10];
    final s = this.minor ? minor : major;
    return 57 + (key - 9) % 12 + s[step % 5] + 12 * (step ~/ 5); // 57-87
  }

  // off-beats fall late; everything drifts a hair.
  double _at(double beat, int bar, int k) {
    final frac = beat - beat.floorToDouble();
    final swung = (frac - .5).abs() < 1e-6 ? beat + swing : beat;
    return math.max(0, swung + (hash01(seed, index * 977 + bar, k) - .5) * .03);
  }

  /// the notes of bar [bar], shaped by the [mood] now.
  List<Note> bar(int bar, Mood mood) {
    if (bar < 0 || bar >= bars) return const [];
    final role = form[bar], out = <Note>[];
    final chord = bar % progression.length;
    final root = 36 + _root(chord);
    double rnd(int k) => hash01(seed, index * 977 + bar, 50 + k);
    final e = mood.energy;
    if (role == 'end') {
      for (final m in voicings[0]) {
        out.add(Note('ep', .02 * (m % 4), 7, m, .5));
      }
      out.add(Note('bass', 0, 7, 36 + _root(0), .6));
      return out;
    }
    // electric piano comping, rolled a little.
    final pattern = role == 'break' || role == 'outro'
        ? const [(0.0, 3.5)]
        : comp;
    for (final (beat, len) in pattern) {
      final v = (beat == 0 ? .62 : .5) + .12 * rnd(1);
      final notes = voicings[chord];
      for (var i = 0; i < notes.length; i++) {
        out.add(Note('ep', _at(beat, bar, i) + i * .025, len, notes[i], v));
      }
    }
    // pad holds the chord under breaks, B sections and quiet pieces.
    if (pad || role == 'break' || (role == 'B' && e < .5)) {
      for (final m in voicings[chord]) {
        out.add(Note('pad', 0, 4, m - 12 * (m > 66 ? 1 : 0), .5));
      }
    }
    // bass: root, a fifth or octave later, and a lead-in to the next chord.
    final bass = role == 'A' || role == 'B' || (role == 'intro' && bar >= 2);
    if (bass) {
      out.add(Note('bass', _at(0, bar, 20), 1.5, root, .75));
      final next = 36 + _root(chord + 1);
      if (rnd(2) < .7) {
        out.add(
          Note(
            'bass',
            _at(2.5, bar, 21),
            1,
            root + (rnd(3) < .5 ? 7 : 12),
            .55,
          ),
        );
      }
      if (rnd(4) < .45 && next != root) {
        out.add(
          Note(
            'bass',
            _at(3.5, bar, 22),
            .5,
            next + (rnd(5) < .5 ? -1 : 1),
            .5,
          ),
        );
      }
    }
    // the tune in B sections; a few notes of it in some A bars.
    if (role == 'B' || (role == 'A' && rnd(6) < .25)) {
      final half = (bar % 2) * 4.0;
      for (final (b, len, step) in motif) {
        if (b < half || b >= half + 4) continue;
        if (role == 'A' && rnd(7 + step) < .5) continue;
        out.add(
          Note(
            lead,
            _at(b - half, bar, 30 + step),
            len,
            _scale(step),
            .55 + .15 * rnd(8),
          ),
        );
      }
    }
    // drums: lazy kick and snare, swung hats; sparse when the mood is low.
    if (role == 'A' || role == 'B') {
      if (e < .3) {
        out.add(Note('kick', _at(0, bar, 40), .5, 0, .7));
        out.add(Note('snare', _at(3, bar, 41), .5, 0, .45));
      } else {
        out.add(Note('kick', _at(0, bar, 40), .5, 0, .85));
        if (rnd(9) < .6) out.add(Note('kick', _at(1.5, bar, 42), .5, 0, .6));
        if (e > .6 && rnd(10) < .5) {
          out.add(Note('kick', _at(2.5, bar, 43), .5, 0, .65));
        }
        out.add(Note('snare', _at(1, bar, 44), .5, 0, .6));
        out.add(Note('snare', _at(3, bar, 45), .5, 0, .65));
        if (e > .45) {
          for (var k = 0; k < 8; k++) {
            if (rnd(11 + k) < .15) continue;
            out.add(
              Note(
                'hat',
                _at(k * .5, bar, 46 + k),
                .25,
                0,
                k.isEven ? .5 : .32,
              ),
            );
          }
        }
      }
    }
    return out;
  }
}

/// plays pieces with quiet gaps between them, a little ahead of the audio
/// clock. Feed it the clock; it hands back notes with start times and
/// lengths in seconds.
class MusicPlayer {
  MusicPlayer(this.seed);
  final int seed;
  static const lookahead = .6, firstDelay = 4.0;

  Piece? piece;
  int _index = 0, _bar = 0;
  double _start = 0; // audio time of the current piece's first beat
  double? _nextAt; // when the next piece begins
  double _endedAt = -1e9;

  /// true while a piece plays, and a moment after.
  bool playingAt(double now) => piece != null || now - _endedAt < 3;

  List<(Note, double, double)> due(double now, Mood Function() mood) {
    _nextAt ??= now + firstDelay;
    final out = <(Note, double, double)>[];
    var p = piece;
    if (p == null) {
      if (now < _nextAt!) return out;
      p = piece = Piece(seed, _index, mood());
      _start = now + .1;
      _bar = 0;
    }
    while (_bar < p.bars && _start + _bar * p.barSeconds < now + lookahead) {
      var barAt = _start + _bar * p.barSeconds;
      if (barAt < now - .05) {
        _start = now + .1 - _bar * p.barSeconds; // fell behind: pick up anew
        barAt = now + .1;
      }
      final m = mood();
      for (final n in p.bar(_bar, m)) {
        out.add((n, barAt + n.beat * p.beatSeconds, n.dur * p.beatSeconds));
      }
      _bar++;
    }
    if (_bar >= p.bars) {
      _endedAt = _start + p.seconds + 4;
      _nextAt = _endedAt + 60 + 120 * hash01(seed, _index, 3200); // 1-3 min
      _index++;
      piece = null;
    }
    return out;
  }
}
