import 'dart:math' as math;

import 'celebrations.dart' show Festival;
import 'daylight.dart';
import 'rng.dart';
import 'seasons.dart';
import 'terrain.dart' show Landscape;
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

// waltz comping over three beats: (beat, length).
const _waltz = <List<(double, double)>>[
  [(0, 1), (1, .5), (2, .5)],
  [(0, 2.5)],
  [(1, .75), (2, .75)],
];

/// how the drums play a piece.
enum Groove { lazy, brushes, halfTime, none, waltz }

/// the shape of a piece, from its sections.
enum Form { aaba, abac, through, drift }

// a weighted choice; [bias] multiplies the weights it names.
T _pick<T>(Rng r, Map<T, double> weights, [Map<T, double> bias = const {}]) {
  final w = {
    for (final e in weights.entries) e.key: e.value * (bias[e.key] ?? 1),
  };
  var x = r.nextDouble() * w.values.fold(0.0, (a, b) => a + b);
  for (final e in w.entries) {
    x -= e.value;
    if (x <= 0) return e.key;
  }
  return w.keys.last;
}

/// one seeded piece: key, mode, tempo, chords, band, groove, tunes and form.
/// [after] is the piece before it, which it avoids repeating.
class Piece {
  Piece(
    this.seed,
    this.index,
    Mood mood, {
    this.land = Landscape.temperate,
    Piece? after,
    this.festival,
  }) {
    int h(int k) => hash(seed, index, 3100 + k);
    final r = Rng(h(0));
    final flavour = festival == null ? _flavours[land]! : _festivals[festival]!;
    minor = festival == null
        ? hash01(seed, index, 3099) < mood.minor
        : festival == Festival.bonfire;
    mode = _pick(
      r,
      minor
          ? {Mode.minor: .65, Mode.dorian: .35}
          : {Mode.major: .6, Mode.lydian: .2, Mode.mixolydian: .2},
      flavour.modes,
    );
    form = _pick(r, {
      Form.aaba: .45,
      Form.abac: .25,
      Form.through: .2,
      Form.drift: .1,
    }, flavour.forms);
    groove = form == Form.drift
        ? Groove.none
        : _pick(r, {
            Groove.lazy: .4,
            Groove.brushes: .25,
            Groove.halfTime: .17,
            Groove.none: .1,
            Groove.waltz: .08,
          }, flavour.grooves);
    meter = groove == Groove.waltz ? 3 : 4;
    // 60-86 bpm; a little livelier for a gathering.
    tempo =
        60 +
        (14 * (1 - mood.night)).round() +
        r.nextInt(13) +
        (festival != null ? 10 : 0);
    swing = .08 + .06 * r.nextDouble();
    key = r.nextInt(12);
    // three progressions, all different where the mode allows.
    final pool = mode.pool, a = r.nextInt(pool.length);
    final n = pool.length;
    final b = (a + 1 + r.nextInt(math.max(1, n - 1))) % n;
    var c = (b + 1 + r.nextInt(math.max(1, n - 1))) % n;
    if (c == a && n > 2) c = (c + 1) % n == b ? (c + 2) % n : (c + 1) % n;
    var first = a;
    if (after != null &&
        after.mode == mode &&
        n > 1 &&
        '${pool[a]}' == '${after._base}') {
      first = b; // not the same chords twice in a row
    }
    _base = pool[first];
    progression = _season(pool[first], mood);
    bridge = _season(pool[first == a ? b : a], mood);
    third = _season(pool[c], mood);
    comp = meter == 3
        ? _waltz[r.nextInt(_waltz.length)]
        : form == Form.drift
        ? const [(0.0, 3.5)]
        : _comps[r.nextInt(_comps.length)];
    pad =
        festival == null && form == Form.drift ||
        festival == null &&
            r.nextDouble() <
                .3 +
                    .4 * mood.night +
                    .3 * (mood.season == 3 ? 1 : 0) +
                    flavour.pad;
    // a small band: something to comp, something to sing, a bass.
    var keys = _pick(r, {
      'ep': .5,
      'guitar': .2,
      'vibes': .15,
      'organ': .15,
    }, flavour.keys);
    final seasonal = mood.season == 0 || mood.season == 3 ? 3.0 : 1.0;
    var lead = _pick(r, {
      'ep': 1.0,
      'bell': seasonal,
      'flute': 1.0,
      'marimba': 1.0,
      'vibes': 1.0,
      'guitar': 1.0,
    }, flavour.leads);
    if (lead == keys) lead = keys == 'bell' ? 'flute' : 'bell';
    if (after != null && after.keys == keys && after.lead == lead) {
      lead = lead == 'bell' ? 'marimba' : 'bell'; // a new voice
      if (lead == keys) lead = 'flute';
    }
    this.keys = keys;
    this.lead = lead;
    bass = r.nextDouble() < .6 ? 'bass' : 'upright';
    phrase = r.nextDouble() < .5 ? 2 : 4;
    tuneA = _tune(r, form == Form.drift ? .14 : .26);
    tuneB = _tune(r, .34);
    tuneC = _tune(r, .3);
    sequence = const [2, 1, -1, 3][r.nextInt(4)];
    // 2-5 minutes; an ambient drift stays short; a gathering's tune is about
    // a minute, as long as the evening lasts.
    final seconds = festival != null
        ? 45 + 20 * r.nextDouble()
        : form == Form.drift
        ? 120 + 60 * r.nextDouble()
        : 120 + 180 * r.nextDouble();
    final body = ((seconds / barSeconds - 8) / 8).round().clamp(2, 40) * 8;
    final cycle = switch (form) {
      Form.aaba => const ['A', 'A', 'B', 'A', 'break', 'A', 'B', 'B'],
      Form.abac => const ['A', 'B', 'A', 'C', 'break', 'A', 'B', 'C'],
      Form.through => const ['A', 'B', 'C', 'A', 'B', 'break', 'C', 'A'],
      Form.drift => const ['A', 'B', 'A', 'B'],
    };
    roles = ['intro', 'intro', 'intro', 'intro'];
    drops = [0, 0, 0, 0];
    for (var k = 0; roles.length < 4 + body; k++) {
      final role = cycle[k % cycle.length];
      final len = role == 'break' ? 4 : 8;
      // through-composed pieces let one part sit out a section now and then.
      final drop =
          form == Form.through && role != 'break' && r.nextDouble() < .45
          ? 1 << r.nextInt(3)
          : 0;
      roles.addAll(List.filled(len, role));
      drops.addAll(List.filled(len, drop));
    }
    roles = roles.sublist(0, 4 + body)
      ..addAll(['outro', 'outro', 'outro', 'end']);
    drops = drops.sublist(0, 4 + body)..addAll([0, 0, 0, 0]);
    // now and then the last A lifts a whole step, and stays up to the end.
    if (form != Form.drift && r.nextDouble() < .2) {
      for (var i = roles.length - 1; i > 4; i--) {
        if (roles[i] == 'A' && roles[i - 1] != 'A') {
          liftFrom = i;
          break;
        }
      }
    }
    final sections = [progression, bridge, third];
    _voicings = {
      for (final lift in {0, if (liftFrom < roles.length) 2})
        for (final (k, chords) in sections.indexed)
          (k, lift): _voice(chords, (key + lift) % 12),
    };
    voicings = _voicings[(0, 0)]!;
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
  final Landscape land;
  late final bool minor, pad;
  late final Mode mode;
  late final Form form;
  late final Groove groove;
  late final int tempo, key, phrase, sequence, meter;
  late final double swing; // how late the off-beats fall, in beats
  late final List<(int, String)> progression, bridge, third, _base;
  late final List<List<int>> voicings; // the A section's chords, unlifted
  late final Map<(int, int), List<List<int>>> _voicings;
  late final List<(double, double)> comp;
  late final String keys, lead, bass;
  late final List<(double, double, int)> tuneA, tuneB, tuneC;
  late List<String> roles; // role of each bar
  late List<int> drops; // parts sitting out each bar: 1 drums, 2 bass, 4 keys
  int liftFrom = 1 << 30; // the bar the key lifts from, if it does

  int get bars => roles.length;
  final Festival? festival; // the gathering it was written for, if any
  double get beatSeconds => 60 / tempo;
  double get barSeconds => meter * beatSeconds;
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
    for (var b = 0.0; b < phrase * meter; b += .5) {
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
    final role = roles[bar], out = <Note>[], drop = drops[bar];
    final lift = bar >= liftFrom ? 2 : 0, key = (this.key + lift) % 12;
    final section = switch (role) {
      'B' => 1,
      'C' => 2,
      _ => 0,
    };
    final chords = [progression, bridge, third][section];
    final shapes = _voicings[(section, lift)]!;
    final chord = bar % chords.length;
    int rootOf(int k) => 36 + (key + chords[k % chords.length].$1) % 12;
    final root = rootOf(chord), last = meter - .5;
    double rnd(int k) => hash01(seed, index * 977 + bar, 50 + k);
    final e = mood.energy;
    final sung = role == 'B' || role == 'C';
    if (role == 'end') {
      for (final m in shapes[0]) {
        out.add(Note(keys, .02 * (m % 4), 7, m, .5));
      }
      out.add(Note(bass, 0, 7, rootOf(0), .6));
      return out;
    }
    // comping, rolled a little; a guitar strums, an organ holds.
    final pattern = role == 'break' || role == 'outro' || keys == 'organ'
        ? [(0.0, meter - .5)]
        : comp;
    final roll = keys == 'guitar' ? .045 : .025;
    if (drop & 4 == 0) {
      for (final (beat, len) in pattern) {
        final v = (beat == 0 ? .62 : .5) + .12 * rnd(1);
        final notes = shapes[chord];
        for (var i = 0; i < notes.length; i++) {
          out.add(Note(keys, _at(beat, bar, i) + i * roll, len, notes[i], v));
        }
      }
    }
    // pad holds the chord under breaks, sung sections and quiet pieces.
    if (pad || role == 'break' || (sung && e < .5) || drop & 4 != 0) {
      for (final m in shapes[chord]) {
        out.add(Note('pad', 0, meter * 1.0, m - 12 * (m > 66 ? 1 : 0), .5));
      }
    }
    // bass: root, a fifth or octave later, and a lead-in to the next chord.
    final drift = form == Form.drift && bar % 16 >= 8;
    if ((role == 'A' || sung || (role == 'intro' && bar >= 2)) &&
        drop & 2 == 0 &&
        !drift) {
      out.add(Note(bass, _at(0, bar, 20), 1.5, root, .75));
      final next = rootOf(chord + 1);
      if (rnd(2) < .7 && form != Form.drift) {
        out.add(
          Note(
            bass,
            _at(meter - 1.5, bar, 21),
            1,
            root + (rnd(3) < .5 ? 7 : 12),
            .55,
          ),
        );
      }
      if (rnd(4) < .45 && next != root) {
        out.add(
          Note(bass, _at(last, bar, 22), .5, next + (rnd(5) < .5 ? -1 : 1), .5),
        );
      }
    }
    // the tune: B and C sing theirs whole and develop it phrase by phrase;
    // A hums a few notes of its own in some bars.
    if (sung || (role == 'A' && rnd(6) < .25)) {
      var start = bar;
      while (start > 0 && roles[start - 1] == role) {
        start--;
      }
      final within = bar - start, n = within ~/ phrase;
      final turn = sung ? n % 4 : 0; // 0 as is, 1 moved, 2 varied, 3 answered
      if (turn == 2 && hash01(seed, index * 977 + start + n, 60) < .2) {
        return _drums(out, role, bar, e, rnd, drop); // a rest
      }
      final tune = switch (role) {
        'B' => tuneB,
        'C' => tuneC,
        _ => tuneA,
      };
      final half = (within % phrase) * meter * 1.0;
      final first = tune.first.$3, end = tune.last.$3;
      for (final (k, (beat, len, step)) in tune.indexed) {
        if (beat < half || beat >= half + meter) continue;
        if (role == 'A' && rnd(7 + step) < .5) continue;
        if (turn == 2 && rnd(70 + k) < .35) continue;
        final s = switch (turn) {
          1 => step + sequence,
          3 => k == tune.length - 1 ? (end < 3 ? 0 : 5) : 2 * first - step,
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
    return _drums(out, role, bar, e, rnd, drop);
  }

  // the groove, thinner when the mood is low, with a fill to end a section.
  List<Note> _drums(
    List<Note> out,
    String role,
    int bar,
    double e,
    double Function(int) rnd,
    int drop,
  ) {
    if (role != 'A' && role != 'B' && role != 'C') return out;
    if (groove == Groove.none || drop & 1 != 0) return out;
    void hit(String inst, double beat, int k, double v) =>
        out.add(Note(inst, _at(beat, bar, k), .5, 0, v));
    final hands = land == Landscape.desert; // hand drums for the kick
    final low = hands ? 'tom' : 'kick';
    final fill =
        bar + 1 < bars && roles[bar + 1] != role && rnd(12) < .6 && e >= .3;
    switch (groove) {
      case Groove.waltz:
        hit(low, 0, 40, .75);
        hit(hands ? 'tomhi' : 'brush', 1, 41, .45);
        hit(hands ? 'tomhi' : 'brush', 2, 42, .4);
        if (e > .45) {
          for (var k = 0; k < 6; k++) {
            hit('shaker', k * .5, 46 + k, k.isEven ? .4 : .25);
          }
        }
      case Groove.brushes:
        hit(low, 0, 40, .6);
        hit(low, 2, 43, .5);
        hit('brush', 1, 44, .5);
        hit('brush', 3, 45, .55);
        if (e > .35) {
          for (var k = 0; k < 8; k++) {
            if (rnd(11 + k) < .2) continue;
            hit('shaker', k * .5, 46 + k, k.isEven ? .4 : .25);
          }
        }
      case Groove.halfTime:
        hit(low, 0, 40, .85);
        if (rnd(9) < .5) hit(low, 2.5, 42, .55);
        hit(hands ? 'tomhi' : 'snare', 2, 44, .6);
        if (e > .4) {
          for (var k = 0; k < 4; k++) {
            hit('hat', k * 1.0, 46 + k, k.isEven ? .45 : .3);
          }
        }
      case Groove.lazy || Groove.none:
        if (e < .3) {
          hit(low, 0, 40, .7);
          hit(hands ? 'tomhi' : 'snare', 3, 41, .45);
        } else {
          hit(low, 0, 40, .85);
          if (rnd(9) < .6) hit(low, 1.5, 42, .6);
          if (e > .6 && rnd(10) < .5) hit(low, 2.5, 43, .65);
          hit(hands ? 'tomhi' : 'snare', 1, 44, .6);
          hit(hands ? 'tomhi' : 'snare', 3, 45, .65);
          if (e > .45) {
            for (var k = 0; k < 8; k++) {
              if (rnd(11 + k) < .15) continue;
              hit(
                hands ? 'shaker' : 'hat',
                k * .5,
                46 + k,
                k.isEven ? .5 : .32,
              );
            }
          }
        }
    }
    if (fill) {
      // a short run on the last beat into the next section.
      out.removeWhere((n) => n.beat >= meter - 1 - .05 && n.midi == 0);
      for (var k = 0; k < 3; k++) {
        hit(
          k.isEven ? 'tomhi' : 'tom',
          meter - 1 + k / 3,
          60 + k,
          .45 + .08 * k,
        );
      }
    }
    return out;
  }
}

// what each landscape leans towards; unnamed choices keep their weight.
typedef _Flavour = ({
  Map<Mode, double> modes,
  Map<Form, double> forms,
  Map<Groove, double> grooves,
  Map<String, double> keys,
  Map<String, double> leads,
  double pad,
});

const _flavours = <Landscape, _Flavour>{
  Landscape.temperate: (
    modes: {},
    forms: {},
    grooves: {},
    keys: {'ep': 1.3, 'guitar': 1.5},
    leads: {},
    pad: 0,
  ),
  Landscape.tropicalCoast: (
    modes: {Mode.major: 2, Mode.mixolydian: 1.8},
    forms: {},
    grooves: {Groove.lazy: 1.8, Groove.brushes: 1.4},
    keys: {'guitar': 2.5},
    leads: {'marimba': 2.5, 'flute': 1.5},
    pad: 0,
  ),
  Landscape.mistyMarsh: (
    modes: {Mode.dorian: 2, Mode.lydian: 1.5},
    forms: {Form.drift: 2},
    grooves: {Groove.none: 2, Groove.brushes: 1.6, Groove.lazy: .7},
    keys: {'ep': 2},
    leads: {'flute': 2.5, 'vibes': 1.5},
    pad: .2,
  ),
  Landscape.terracedHills: (
    modes: {Mode.major: 2.5, Mode.lydian: 1.2},
    forms: {},
    grooves: {Groove.brushes: 1.8, Groove.none: 1.4},
    keys: {'guitar': 3},
    leads: {'flute': 2, 'bell': 1.8, 'marimba': 1.5},
    pad: .05,
  ),
  Landscape.volcanicIsland: (
    modes: {Mode.mixolydian: 2, Mode.dorian: 2},
    forms: {},
    grooves: {Groove.halfTime: 2, Groove.lazy: 1.3},
    keys: {'guitar': 2, 'ep': 1.4},
    leads: {'marimba': 3},
    pad: .1,
  ),
  Landscape.autumnWoodland: (
    modes: {Mode.dorian: 2.5},
    forms: {},
    grooves: {Groove.waltz: 2, Groove.brushes: 1.8},
    keys: {'guitar': 2.5},
    leads: {'flute': 2},
    pad: .1,
  ),
  Landscape.tundra: (
    modes: {},
    forms: {Form.drift: 2.5},
    grooves: {Groove.none: 2.5, Groove.brushes: 1.8, Groove.lazy: .6},
    keys: {},
    leads: {'bell': 2, 'vibes': 2},
    pad: .25,
  ),
  Landscape.desert: (
    modes: {Mode.mixolydian: 2.5, Mode.dorian: 2.5},
    forms: {},
    grooves: {Groove.brushes: 1.6, Groove.waltz: 1.5},
    keys: {'guitar': 3},
    leads: {'flute': 2.5, 'guitar': 1.5},
    pad: 0,
  ),
  Landscape.mushroomForest: (
    modes: {Mode.lydian: 3},
    forms: {},
    grooves: {Groove.halfTime: 1.8, Groove.waltz: 1.5},
    keys: {},
    leads: {'marimba': 3},
    pad: 0,
  ),
  Landscape.crystalHighlands: (
    modes: {Mode.lydian: 3},
    forms: {Form.drift: 1.8},
    grooves: {},
    keys: {'vibes': 3},
    leads: {'bell': 2, 'vibes': 1.5},
    pad: .2,
  ),
};

// what each gathering plays: brighter keys and dance grooves, never a drift.
const _festivals = <Festival, _Flavour>{
  Festival.blossomFair: (
    modes: {Mode.major: 3, Mode.lydian: 2},
    forms: {Form.drift: 0},
    grooves: {Groove.waltz: 15, Groove.none: 0},
    keys: {'guitar': 2},
    leads: {'flute': 4},
    pad: 0,
  ),
  Festival.musicNight: (
    modes: {Mode.mixolydian: 2},
    forms: {Form.drift: 0},
    grooves: {Groove.brushes: 3, Groove.lazy: 2, Groove.none: 0},
    keys: {'ep': 2, 'guitar': 2},
    leads: {'vibes': 2, 'guitar': 2},
    pad: 0,
  ),
  Festival.harbourNight: (
    modes: {Mode.major: 2},
    forms: {Form.drift: 0},
    grooves: {Groove.waltz: 15, Groove.none: 0},
    keys: {'organ': 3},
    leads: {'bell': 2, 'flute': 2},
    pad: 0,
  ),
  Festival.harvestFeast: (
    modes: {Mode.major: 2, Mode.mixolydian: 2},
    forms: {Form.drift: 0},
    grooves: {Groove.brushes: 4, Groove.none: 0},
    keys: {'guitar': 4},
    leads: {'flute': 2, 'marimba': 2},
    pad: 0,
  ),
  Festival.bonfire: (
    modes: {Mode.dorian: 4},
    forms: {Form.drift: 0},
    grooves: {Groove.halfTime: 3, Groove.none: 0},
    keys: {'guitar': 3},
    leads: {'marimba': 2, 'guitar': 2},
    pad: 0,
  ),
  Festival.maypole: _reel,
  Festival.pumpkinNight: _reel,
  Festival.pearlNight: _reel,
  Festival.emberDance: _reel,
  Festival.fireflyNight: _glimmer,
  Festival.lanternFeast: _glimmer,
  Festival.frostLights: _glimmer,
  Festival.starNight: _glimmer,
  Festival.sporeNight: _glimmer,
  Festival.singingStones: _glimmer,
};

// the landscapes' own nights (25a): some dance, some only glow.
const _Flavour _reel = (
  modes: {Mode.major: 3, Mode.mixolydian: 1},
  forms: {Form.drift: 0},
  grooves: {Groove.waltz: 12, Groove.none: 0},
  keys: {'guitar': 3},
  leads: {'flute': 3, 'marimba': 2},
  pad: 0,
);
const _Flavour _glimmer = (
  modes: {Mode.lydian: 3, Mode.major: 1},
  forms: {Form.drift: 0},
  grooves: {Groove.brushes: 2, Groove.none: 0},
  keys: {'vibes': 2, 'guitar': 2},
  leads: {'bell': 2, 'flute': 2},
  pad: .1,
);

/// plays pieces with quiet gaps between them, a little ahead of the audio
/// clock. Feed it the clock; it hands back notes with start times and
/// lengths in seconds.
class MusicPlayer {
  MusicPlayer(this.seed, [this.land = Landscape.temperate]);
  final int seed;
  final Landscape land;
  Piece? _last; // the one before, so the next can avoid it
  static const lookahead = .6;
  // seconds of quiet before the first piece; a new town waits longer (20d).
  double firstDelay = 4;

  /// the piece before, whose key street musicians keep to (24a).
  Piece? get last => _last;

  Piece? piece;
  int _index = 0, _bar = 0;
  double _start = 0; // audio time of the current piece's first beat
  double? _nextAt; // when the next piece begins
  double _endedAt = -1e9;
  Festival? _played; // the gathering whose tune has been played

  /// seconds of quiet left before the next piece; none while one plays.
  double quiet(double now) =>
      playingAt(now) ? 0 : math.max(0, (_nextAt ?? now) - now);

  /// true while a piece plays, and a moment after.
  bool playingAt(double now) => piece != null || now - _endedAt < 3;

  /// [festival] is the gathering under way, if any: it gets its own tune
  /// once, straight away. A piece already playing rounds off its phrase and
  /// goes to its ending first.
  List<(Note, double, double)> due(
    double now,
    Mood Function() mood, [
    Festival? Function()? festival,
  ]) {
    _nextAt ??= now + firstDelay;
    final out = <(Note, double, double)>[];
    final fest = festival?.call();
    if (fest == null) _played = null;
    final wanted = fest != null && _played != fest;
    var p = piece;
    if (p != null && wanted && p.festival == null && _bar < p.bars - 4) {
      // at the next phrase, skip ahead to the outro, keeping the beat.
      if (_bar % 4 == 0 && _bar > 0) {
        _start -= (p.bars - 4 - _bar) * p.barSeconds;
        _bar = p.bars - 4;
      }
    }
    if (p == null) {
      // one tune at a time: a gathering's waits for the last one to finish.
      if (wanted ? now < _endedAt - 2 : now < _nextAt!) return out;
      Mood m = mood();
      if (wanted) {
        _played = fest;
        m = Mood(
          energy: math.max(.7, m.energy),
          brightness: math.max(.7, m.brightness),
          minor: 0,
          season: m.season,
          night: m.night,
        );
      }
      p = piece = Piece(
        seed,
        _index,
        m,
        land: land,
        after: _last,
        festival: wanted ? fest : null,
      );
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
      _last = p;
      piece = null;
    }
    return out;
  }
}
