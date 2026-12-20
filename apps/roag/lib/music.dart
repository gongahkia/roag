import 'dart:math' as math;

import 'daylight.dart';
import 'rng.dart';
import 'seasons.dart';
import 'weather.dart';

/// one note or drum hit. [beat] counts from the start of its bar.
class Note {
  const Note(this.inst, this.beat, this.dur, this.midi, this.vel);
  // keys: ep, guitar, vibes, organ; leads: bell, flute, marimba (or a key);
  // bass, upright, pad, kick, snare, hat.
  final String inst;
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
  '6/9': [0, 4, 7, 9, 14],
  'm11': [0, 3, 10, 14, 17],
  'add9': [0, 4, 7, 14],
  '7sus': [0, 5, 7, 10],
};

// one chord per bar, (semitones above the key, shape), four or eight bars,
// in five modes.
const _major = <List<(int, String)>>[
  [(2, 'm9'), (7, 'dom13'), (0, 'maj9'), (9, 'm9')],
  [(5, 'maj7'), (4, 'm7'), (2, 'm9'), (0, 'maj9')],
  [(0, 'maj9'), (0, 'maj9'), (5, 'maj9'), (5, 'maj9')],
  [(0, 'maj7'), (9, 'm9'), (2, 'm9'), (7, 'dom9')],
  [(5, 'maj9'), (7, 'dom13'), (4, 'm7'), (9, 'm9')],
  [(2, 'm9'), (7, 'dom9'), (4, 'm7'), (9, '7b9')],
  [(0, 'maj9'), (4, 'm7'), (9, 'm9'), (5, '6/9')],
  [(5, 'maj9'), (0, 'add9'), (5, 'maj9'), (7, '7sus')],
  [(9, 'm9'), (2, 'm9'), (7, 'dom9'), (0, 'maj9')],
  [(0, 'maj9'), (10, 'dom9'), (5, 'maj9'), (0, 'add9')],
  [
    (0, '6/9'),
    (2, 'm11'),
    (4, 'm7'),
    (5, 'maj9'),
    (0, 'maj9'),
    (9, 'm9'),
    (2, 'm9'),
    (7, '7sus'),
  ],
  [
    (0, 'maj7'),
    (2, 'm9'),
    (4, 'm7'),
    (5, 'maj7'),
    (2, 'm9'),
    (7, 'dom13'),
    (0, 'maj9'),
    (0, '6/9'),
  ],
];
const _minor = <List<(int, String)>>[
  [(0, 'm9'), (5, 'm9'), (10, 'dom13'), (3, 'maj7')],
  [(0, 'm9'), (8, 'maj7'), (2, 'm7b5'), (7, '7b9')],
  [(0, 'm9'), (0, 'm9'), (5, 'm7'), (5, 'm7')],
  [(8, 'maj9'), (10, 'dom9'), (0, 'm9'), (0, 'm9')],
  [(0, 'm7'), (10, 'sus'), (8, 'maj7'), (7, '7b9')],
  [(0, 'm9'), (3, 'maj7'), (8, 'maj9'), (7, '7sus')],
  [(5, 'm9'), (0, 'm9'), (5, 'm9'), (7, '7b9')],
  [(0, 'm9'), (10, 'add9'), (8, '6/9'), (10, 'add9')],
  [(8, 'maj7'), (7, 'm7'), (5, 'm9'), (0, 'm9')],
  [
    (0, 'm11'),
    (10, '7sus'),
    (8, 'maj7'),
    (10, 'dom9'),
    (0, 'm9'),
    (5, 'm9'),
    (3, 'maj9'),
    (7, '7b9'),
  ],
];
const _dorian = <List<(int, String)>>[
  [(0, 'm9'), (5, 'dom9'), (0, 'm9'), (5, 'dom9')],
  [(0, 'm11'), (0, 'm11'), (5, 'dom13'), (5, 'dom13')],
  [(0, 'm9'), (2, 'm7'), (3, 'maj7'), (5, 'dom9')],
  [
    (0, 'm11'),
    (10, '6/9'),
    (5, 'dom9'),
    (0, 'm9'),
    (3, 'maj9'),
    (2, 'm7'),
    (5, '7sus'),
    (5, 'dom9'),
  ],
];
const _lydian = <List<(int, String)>>[
  [(0, 'maj7#11'), (2, 'dom9'), (0, 'maj7#11'), (2, 'dom9')],
  [(0, 'maj9'), (2, 'add9'), (7, 'm9'), (0, 'maj7#11')],
  [
    (0, '6/9'),
    (2, 'dom9'),
    (4, 'm7'),
    (2, 'dom9'),
    (0, 'maj7#11'),
    (11, 'm7'),
    (9, 'm9'),
    (2, 'dom9'),
  ],
];
const _mixolydian = <List<(int, String)>>[
  [(0, 'dom9'), (10, 'maj9'), (5, 'maj9'), (0, 'dom9')],
  [(0, '7sus'), (0, 'dom9'), (10, '6/9'), (5, 'add9')],
  [(0, 'dom13'), (10, 'maj7'), (7, 'm7'), (0, 'dom9')],
];

/// the colour of a piece: its chords and the notes of its tunes.
enum Mode {
  major([0, 2, 4, 7, 9], _major),
  lydian([0, 2, 4, 6, 9], _lydian),
  mixolydian([0, 2, 4, 7, 10], _mixolydian),
  minor([0, 3, 5, 7, 10], _minor),
  dorian([0, 2, 3, 7, 9], _dorian);

  const Mode(this.scale, this.pool);
  final List<int> scale; // five notes, for the tunes
  final List<List<(int, String)>> pool;
}

// electric piano rhythms over a bar: (beat, length).
const _comps = <List<(double, double)>>[
  [(0, 1.5), (2.5, 1.5)],
  [(0, 1), (1.5, 1), (3, 1)],
  [(0, 2.5), (3.5, .5)],
  [(.5, 1.5), (2.5, 1)],
  [(0, 3.5)],
];

/// one seeded piece: key, mode, tempo, chords, band, tunes and its form.
class Piece {
  Piece(this.seed, this.index, Mood mood) {
    int h(int k) => hash(seed, index, 3100 + k);
    final r = Rng(h(0));
    minor = hash01(seed, index, 3099) < mood.minor;
    final m = r.nextDouble();
    mode = minor
        ? (m < .35 ? Mode.dorian : Mode.minor)
        : (m < .2
              ? Mode.lydian
              : m < .4
              ? Mode.mixolydian
              : Mode.major);
    tempo = 68 + (6 * (1 - mood.night)).round() + r.nextInt(5); // 68-79 bpm
    swing = .08 + .06 * r.nextDouble();
    key = r.nextInt(12);
    final pool = mode.pool, a = r.nextInt(pool.length);
    // the B section has chords of its own where the mode has more than one.
    final b = (a + 1 + r.nextInt(math.max(1, pool.length - 1))) % pool.length;
    progression = _season(pool[a], mood);
    bridge = _season(pool[b], mood);
    comp = _comps[r.nextInt(_comps.length)];
    pad =
        r.nextDouble() < .3 + .4 * mood.night + .3 * (mood.season == 3 ? 1 : 0);
    // a small band: something to comp, something to sing, a bass.
    final k = r.nextDouble();
    keys = k < .5
        ? 'ep'
        : k < .7
        ? 'guitar'
        : k < .85
        ? 'vibes'
        : 'organ';
    const leads = ['ep', 'bell', 'flute', 'marimba', 'vibes', 'guitar'];
    var lead = mood.season == 0 || mood.season == 3
        ? (r.nextDouble() < .5 ? 'bell' : leads[r.nextInt(leads.length)])
        : leads[r.nextInt(leads.length)];
    if (lead == keys) lead = keys == 'bell' ? 'flute' : 'bell';
    this.lead = lead;
    bass = r.nextDouble() < .6 ? 'bass' : 'upright';
    phrase = r.nextDouble() < .5 ? 2 : 4;
    tuneA = _tune(r, .26);
    tuneB = _tune(r, .34);
    sequence = const [2, 1, -1, 3][r.nextInt(4)];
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
    // now and then the last A lifts a whole step, and stays up to the end.
    if (r.nextDouble() < .2) {
      for (var i = form.length - 1; i > 4; i--) {
        if (form[i] == 'A' && form[i - 1] != 'A') {
          liftFrom = i;
          break;
        }
      }
    }
    _voicings = {
      for (final lift in {0, if (liftFrom < form.length) 2})
        for (final b in [false, true])
          (b, lift): _voice(b ? bridge : progression, (key + lift) % 12),
    };
    voicings = _voicings[(false, 0)]!;
  }

  // season colour: wintry chords hang, summer ones stretch.
  static List<(int, String)> _season(List<(int, String)> chords, Mood mood) => [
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

  final int seed, index;
  late final bool minor, pad;
  late final Mode mode;
  late final int tempo, key, phrase, sequence;
  late final double swing; // how late the off-beats fall, in beats
  late final List<(int, String)> progression, bridge;
  late final List<List<int>> voicings; // the A section's chords, unlifted
  late final Map<(bool, int), List<List<int>>> _voicings;
  late final List<(double, double)> comp;
  late final String keys, lead, bass;
  late final List<(double, double, int)> tuneA, tuneB; // beat, length, step
  late List<String> form; // role of each bar
  int liftFrom = 1 << 30; // the bar the key lifts from, if it does

  int get bars => form.length;
  double get beatSeconds => 60 / tempo;
  double get barSeconds => 4 * beatSeconds;
  double get seconds => bars * barSeconds;

  // rootless close voicings, each led smoothly from the last.
  static List<List<int>> _voice(List<(int, String)> chords, int key) {
    var centre = 63.0;
    final out = <List<int>>[];
    for (final (deg, shape) in chords) {
      final ivs = _shapes[shape]!;
      final tones = ivs.length > 4 ? ivs.sublist(1) : ivs;
      final notes = <int>[];
      for (final iv in tones) {
        final pc = (key + deg + iv) % 12;
        var m = pc + 12 * ((centre - pc) / 12).round();
        while (notes.contains(m)) {
          m += 12;
        }
        notes.add(m.clamp(52, 79));
      }
      notes.sort();
      centre = .5 * centre + .5 * notes.reduce((a, b) => a + b) / notes.length;
      out.add(notes);
    }
    return out;
  }

  // a phrase of [phrase] bars, as steps on the mode's five-note scale.
  List<(double, double, int)> _tune(Rng r, double density) {
    final out = <(double, double, int)>[];
    var step = 3 + r.nextInt(4);
    for (var b = 0.0; b < phrase * 4; b += .5) {
      if (r.nextDouble() > density) continue;
      step = (step + r.nextInt(5) - 2).clamp(0, 7);
      out.add((b, .5 + r.nextInt(3) * .5, step));
    }
    if (out.isEmpty) out.add((0, 1.5, 5));
    return out;
  }

  int _scale(int step, int key) {
    final s = mode.scale;
    return 57 + (key - 9) % 12 + s[step % 5] + 12 * (step ~/ 5); // 57-90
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
    final lift = bar >= liftFrom ? 2 : 0, key = (this.key + lift) % 12;
    final b = role == 'B', chords = b ? bridge : progression;
    final shapes = _voicings[(b, lift)]!;
    final chord = bar % chords.length;
    int rootOf(int k) => 36 + (key + chords[k % chords.length].$1) % 12;
    final root = rootOf(chord);
    double rnd(int k) => hash01(seed, index * 977 + bar, 50 + k);
    final e = mood.energy;
    if (role == 'end') {
      for (final m in shapes[0]) {
        out.add(Note(keys, .02 * (m % 4), 7, m, .5));
      }
      out.add(Note(bass, 0, 7, rootOf(0), .6));
      return out;
    }
    // comping, rolled a little; a guitar strums, an organ holds.
    final pattern = role == 'break' || role == 'outro' || keys == 'organ'
        ? const [(0.0, 3.5)]
        : comp;
    final roll = keys == 'guitar' ? .045 : .025;
    for (final (beat, len) in pattern) {
      final v = (beat == 0 ? .62 : .5) + .12 * rnd(1);
      final notes = shapes[chord];
      for (var i = 0; i < notes.length; i++) {
        out.add(Note(keys, _at(beat, bar, i) + i * roll, len, notes[i], v));
      }
    }
    // pad holds the chord under breaks, B sections and quiet pieces.
    if (pad || role == 'break' || (b && e < .5)) {
      for (final m in shapes[chord]) {
        out.add(Note('pad', 0, 4, m - 12 * (m > 66 ? 1 : 0), .5));
      }
    }
    // bass: root, a fifth or octave later, and a lead-in to the next chord.
    if (role == 'A' || b || (role == 'intro' && bar >= 2)) {
      out.add(Note(bass, _at(0, bar, 20), 1.5, root, .75));
      final next = rootOf(chord + 1);
      if (rnd(2) < .7) {
        out.add(
          Note(bass, _at(2.5, bar, 21), 1, root + (rnd(3) < .5 ? 7 : 12), .55),
        );
      }
      if (rnd(4) < .45 && next != root) {
        out.add(
          Note(bass, _at(3.5, bar, 22), .5, next + (rnd(5) < .5 ? -1 : 1), .5),
        );
      }
    }
    // the tune: B sings it whole and develops it phrase by phrase; A hums a
    // few notes of its own in some bars.
    if (b || (role == 'A' && rnd(6) < .25)) {
      var start = bar;
      while (start > 0 && form[start - 1] == role) {
        start--;
      }
      final within = bar - start, n = within ~/ phrase;
      final turn = b ? n % 4 : 0; // 0 as is, 1 moved, 2 varied, 3 answered
      if (turn == 2 && hash01(seed, index * 977 + start + n, 60) < .2) {
        return _drums(out, role, bar, e, rnd); // a rest
      }
      final tune = b ? tuneB : tuneA;
      final half = (within % phrase) * 4.0;
      final first = tune.first.$3, last = tune.last.$3;
      for (final (k, (beat, len, step)) in tune.indexed) {
        if (beat < half || beat >= half + 4) continue;
        if (role == 'A' && rnd(7 + step) < .5) continue;
        if (turn == 2 && rnd(70 + k) < .35) continue;
        final s = switch (turn) {
          1 => step + sequence,
          3 => k == tune.length - 1 ? (last < 3 ? 0 : 5) : 2 * first - step,
          _ => step,
        }.clamp(0, 9);
        out.add(
          Note(
            lead,
            _at(beat - half, bar, 30 + k),
            len,
            _scale(s, key),
            .55 + .15 * rnd(8),
          ),
        );
      }
    }
    return _drums(out, role, bar, e, rnd);
  }

  // drums: lazy kick and snare, swung hats; sparse when the mood is low.
  List<Note> _drums(
    List<Note> out,
    String role,
    int bar,
    double e,
    double Function(int) rnd,
  ) {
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
