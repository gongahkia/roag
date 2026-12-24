import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'music.dart';
import 'sound.dart';

Sound create() => _WebSound();

const _clips = [
  'birds', 'night', 'rain', 'wind', 'river', 'shore', // ambience
  'build', 'remove', 'path', // effects
];
const _loops = {'birds', 'night', 'rain', 'wind', 'river'};
// Safari, and every browser on an iPhone, can't decode Ogg Vorbis.
final _format = web.window.navigator.vendor.startsWith('Apple') ? 'm4a' : 'ogg';

class _Loop {
  _Loop(this.gain);
  final web.GainNode gain;
  double target = 0;
}

class _WebSound implements Sound {
  web.AudioContext? _ctx;
  web.GainNode? _master, _sounds, _songs;
  double _musicVolume = 1, _soundVolume = 1;
  @override
  double get musicVolume => _musicVolume;
  @override
  set musicVolume(double value) {
    _musicVolume = value;
    _songs?.gain.setTargetAtTime(value, time, .03);
  }

  @override
  double get soundVolume => _soundVolume;
  @override
  set soundVolume(double value) {
    _soundVolume = value;
    _sounds?.gain.setTargetAtTime(value, time, .03);
  }

  final _buffers = <String, web.AudioBuffer>{};
  final _loopNodes = <String, _Loop>{};
  final _wanted = <String, double>{}; // gains asked for before loading
  bool _muted = false;
  final _random = math.Random();

  @override
  bool get muted => _muted;
  @override
  set muted(bool value) {
    _muted = value;
    final ctx = _ctx, master = _master;
    if (ctx == null || master == null) return;
    master.gain.setTargetAtTime(value ? 0 : 1, ctx.currentTime, .15);
  }

  @override
  void start() {
    prepare();
    final ctx = _ctx!;
    // an iPhone also reports 'interrupted', after a call or before a tap.
    if (ctx.state != 'running') ctx.resume();
  }

  @override
  void prepare() {
    if (_ctx != null) return;
    final ctx = web.AudioContext();
    _ctx = ctx;
    final master = ctx.createGain()..connect(ctx.destination);
    master.gain.value = _muted ? 0 : 1;
    _master = master;
    _sounds = ctx.createGain()..connect(master);
    _songs = ctx.createGain()..connect(master);
    _sounds!.gain.value = _soundVolume;
    _songs!.gain.value = _musicVolume;
    _music(ctx, _songs!);
    for (final name in _clips) {
      _load(ctx, name);
    }
  }

  Future<void> _load(web.AudioContext ctx, String name) async {
    try {
      final response = await web.window
          .fetch('audio/$name.$_format'.toJS)
          .toDart;
      if (!response.ok) return;
      final bytes = await response.arrayBuffer().toDart;
      final buffer = await ctx.decodeAudioData(bytes).toDart;
      _buffers[name] = buffer;
      if (_loops.contains(name)) _startLoop(ctx, name, buffer);
    } catch (_) {
      // missing or undecodable clips just stay silent.
    }
  }

  void _startLoop(web.AudioContext ctx, String name, web.AudioBuffer buffer) {
    final gain = ctx.createGain()..connect(_sounds!);
    gain.gain.value = 0;
    final source = ctx.createBufferSource()
      ..buffer = buffer
      ..loop = true
      ..connect(gain);
    // random start so beds never line up the same way twice.
    source.start(0, _random.nextDouble() * buffer.duration);
    _loopNodes[name] = _Loop(gain);
    loop(name, _wanted[name] ?? 0);
  }

  @override
  void loop(String name, double gain) {
    _wanted[name] = gain;
    final node = _loopNodes[name], ctx = _ctx;
    if (node == null || ctx == null) return;
    if ((node.target - gain).abs() < .005) return;
    node.target = gain;
    node.gain.gain.setTargetAtTime(
      gain,
      ctx.currentTime,
      node.gain.gain.value == 0 ? 2 : 1.5,
    );
  }

  @override
  void play(String name, {double gain = 1, double rate = 1}) {
    final ctx = _ctx, buffer = _buffers[name];
    if (ctx == null || _muted) return;
    final now = ctx.currentTime;
    if (name == 'jungle') return _call(now, gain, rate);
    if (name == 'build') {
      // a short wooden resonance also gives feedback while the clip loads.
      final body = _gain(_sounds!);
      body.gain
        ..setValueAtTime(0, now)
        ..linearRampToValueAtTime(.14 * gain, now + .006)
        ..exponentialRampToValueAtTime(.0001, now + .18);
      final knock = _osc('sine', 260 * rate, body);
      knock.frequency.exponentialRampToValueAtTime(170 * rate, now + .08);
      knock
        ..start(now)
        ..stop(now + .19);
    }
    if (buffer == null) return;
    final g = _gain(_sounds!);
    g.gain.value = name == 'shore' ? gain * (now / 4).clamp(0, 1) : gain;
    final source = ctx.createBufferSource()..buffer = buffer;
    if (name == 'build') {
      final wood = ctx.createBiquadFilter()
        ..type = 'lowpass'
        ..connect(g);
      wood.frequency.value = 1300 + _random.nextDouble() * 1000;
      wood.Q.value = .5;
      source.connect(wood);
    } else {
      source.connect(g);
    }
    source.playbackRate.value = rate;
    source.start();
  }

  @override
  void hit(String name, double at, {double gain = 1, double rate = 1}) {
    final ctx = _ctx, out = _sounds;
    if (ctx == null || out == null || _muted) return;
    // a puff of noise through a filter: up fast, then dying away.
    void puff(
      String type,
      double hz,
      double level,
      double rise,
      double fall, {
      double q = .7,
      double? to,
    }) {
      final amp = _gain(out);
      amp.gain
        ..setValueAtTime(0, at)
        ..linearRampToValueAtTime(level * gain, at + rise)
        ..setTargetAtTime(0, at + rise, fall);
      final band = ctx.createBiquadFilter()
        ..type = type
        ..connect(amp);
      band.Q.value = q;
      band.frequency.setValueAtTime(hz * rate, at);
      if (to != null) {
        band.frequency.exponentialRampToValueAtTime(
          to * rate,
          at + rise + fall,
        );
      }
      ctx.createBufferSource()
        ..buffer = _noise
        ..loop = true
        ..connect(band)
        ..start(at, _random.nextDouble())
        ..stop(at + rise + fall * 6);
    }

    void drop(double from, double to, double level, double fall, double when) {
      final amp = _gain(out);
      amp.gain
        ..setValueAtTime(0, when)
        ..linearRampToValueAtTime(level * gain, when + .004)
        ..setTargetAtTime(0, when + .005, fall);
      final o = _osc('sine', from * rate, amp);
      o.frequency
        ..setValueAtTime(from * rate, when)
        ..exponentialRampToValueAtTime(to * rate, when + fall);
      o
        ..start(when)
        ..stop(when + fall * 7);
    }

    switch (name) {
      case 'drum': // a palm on a low skin
        drop(128, 92, .17, .13, at);
        puff('lowpass', 700, .03, .003, .02);
      case 'drumhi': // fingers on a smaller one
        drop(236, 188, .085, .07, at);
        puff('bandpass', 1400, .025, .002, .014);
      case 'ember': // the fire's low breath
        puff('lowpass', 420, .03, .5, .4);
      case 'crackle':
        puff('bandpass', 2300, .3, .001, .008, q: 1.4);
      case 'splash': // the pole goes in, and a few drops follow
        puff('bandpass', 900, .16, .05, .14, to: 420);
        for (var k = 0; k < 3; k++) {
          final hz = 620 + _random.nextDouble() * 500;
          drop(hz, hz * 1.5, .024, .03, at + .16 + k * .09);
        }
    }
  }

  // a far-off jungle bird (24a): a falling whistle, a rising trill or a
  // low, slow coo. Made here, so there is nothing more to download.
  void _call(double now, double gain, double rate) {
    void whistle(double at, double from, double to, double len, double level) {
      final amp = _gain(_sounds!);
      amp.gain
        ..setValueAtTime(0, at)
        ..linearRampToValueAtTime(level * gain, at + len * .25)
        ..linearRampToValueAtTime(0, at + len);
      final o = _osc('sine', from * rate, amp);
      o.frequency
        ..setValueAtTime(from * rate, at)
        ..exponentialRampToValueAtTime(to * rate, at + len);
      o
        ..start(at)
        ..stop(at + len + .05);
    }

    switch (_random.nextInt(3)) {
      case 0:
        whistle(now, 2100, 1750, .28, .1);
        whistle(now + .36, 1700, 1250, .5, .1);
      case 1:
        for (var k = 0; k < 6; k++) {
          whistle(now + k * .1, 1500 + k * 110, 1750 + k * 110, .08, .06);
        }
      case _:
        for (var k = 0; k < 3; k++) {
          whistle(now + k * .55, 520, 440, .38, .13);
        }
    }
  }

  // music bus: notes -> low-pass -> (dry + small room) -> soft compressor.
  web.GainNode? _musicIn, _musicOut, _wobble;
  bool _playing = false;
  web.BiquadFilterNode? _filter;
  web.AudioBuffer? _noise;

  web.AudioBuffer _buffer(web.AudioContext ctx, List<Float32List> data) {
    final b = ctx.createBuffer(data.length, data[0].length, ctx.sampleRate);
    for (var c = 0; c < data.length; c++) {
      b.copyToChannel(data[c].toJS, c);
    }
    return b;
  }

  void _music(web.AudioContext ctx, web.GainNode master) {
    final rate = ctx.sampleRate.toInt(), r = math.Random(7);
    final out = ctx.createGain()..connect(master);
    out.gain.value = 0;
    _musicOut = out;
    final squash = ctx.createDynamicsCompressor()..connect(out);
    squash.threshold.value = -20;
    squash.ratio.value = 3;
    final filter = ctx.createBiquadFilter()..type = 'lowpass';
    filter.frequency.value = 2200;
    filter.Q.value = .4;
    final dry = ctx.createGain()..connect(squash);
    dry.gain.value = .85;
    filter.connect(dry);
    // a short room: decaying noise as the impulse.
    final len = (rate * 1.6).round();
    final room = [
      for (var c = 0; c < 2; c++)
        Float32List.fromList([
          for (var i = 0; i < len; i++)
            (r.nextDouble() * 2 - 1) * math.pow(1 - i / len, 3),
        ]),
    ];
    final wet = ctx.createGain()..connect(squash);
    wet.gain.value = .28;
    final verb = ctx.createConvolver()
      ..buffer = _buffer(ctx, room)
      ..connect(wet);
    filter.connect(verb);
    final input = ctx.createGain()..connect(filter);
    _musicIn = input;
    _filter = filter;
    // white noise for drums.
    _noise = _buffer(ctx, [
      Float32List.fromList([
        for (var i = 0; i < rate; i++) r.nextDouble() * 2 - 1,
      ]),
    ]);
    // tape wobble: a slow shared pitch drift on the keys and pads.
    final wobble = ctx.createGain();
    wobble.gain.value = 6; // cents
    ctx.createOscillator()
      ..frequency.value = .33
      ..connect(wobble)
      ..start();
    _wobble = wobble;
  }

  @override
  double get time {
    final ctx = _ctx;
    return ctx == null || ctx.state != 'running' ? -1 : ctx.currentTime;
  }

  @override
  void tone(double brightness, bool playing) {
    final ctx = _ctx, filter = _filter, out = _musicOut;
    if (ctx == null || filter == null || out == null) return;
    final now = ctx.currentTime;
    filter.frequency.setTargetAtTime(900 + 3400 * brightness, now, 2);
    if (_playing != playing) {
      _playing = playing;
      out.gain.setTargetAtTime(playing ? .5 : 0, now, 1.1);
    }
  }

  static double _hz(int midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();

  web.OscillatorNode _osc(String type, double hz, web.AudioNode to) {
    final o = _ctx!.createOscillator()
      ..type = type
      ..connect(to);
    o.frequency.value = hz;
    return o;
  }

  web.GainNode _gain(JSObject to) => _ctx!.createGain()..connect(to);

  @override
  void note(Note n, double at, double seconds) {
    final ctx = _ctx, input = _musicIn;
    if (ctx == null || input == null || _muted) return;
    final dur = seconds, v = n.vel;
    switch (n.inst) {
      case 'ep' || 'bell':
        // soft FM: a sine pushed by another sine whose push dies away.
        final hz = _hz(n.midi), bell = n.inst == 'bell';
        final amp = _gain(input);
        amp.gain
          ..setValueAtTime(0, at)
          ..linearRampToValueAtTime(v * (bell ? .1 : .085), at + .006)
          ..setTargetAtTime(v * (bell ? .015 : .03), at + .01, bell ? .5 : .9)
          ..setTargetAtTime(0, at + dur, .15);
        final carrier = _osc('sine', hz, amp);
        _wobble!.connect(carrier.detune);
        final depth = _gain(carrier.frequency);
        depth.gain
          ..setValueAtTime(hz * (bell ? 2.2 : 1.1) * (.6 + v), at)
          ..setTargetAtTime(hz * .15, at, bell ? .25 : .4);
        final mod = _osc('sine', hz * (bell ? 3.5 : 1), depth);
        final end = at + dur + 1;
        for (final o in [carrier, mod]) {
          o
            ..start(at)
            ..stop(end);
        }
      case 'marimba':
        // a quick wooden FM knock.
        final hz = _hz(n.midi), amp = _gain(input);
        amp.gain
          ..setValueAtTime(0, at)
          ..linearRampToValueAtTime(v * .11, at + .003)
          ..setTargetAtTime(0, at + .004, .16);
        final carrier = _osc('sine', hz, amp);
        final depth = _gain(carrier.frequency);
        depth.gain
          ..setValueAtTime(hz * 1.4, at)
          ..setTargetAtTime(0, at, .04);
        final mod = _osc('sine', hz * 4, depth);
        for (final o in [carrier, mod]) {
          o
            ..start(at)
            ..stop(at + 1);
        }
      case 'vibes':
        // two sines with a slow tremolo and a long ring.
        final hz = _hz(n.midi), amp = _gain(input);
        amp.gain
          ..setValueAtTime(0, at)
          ..linearRampToValueAtTime(v * .07, at + .005)
          ..setTargetAtTime(v * .02, at + .01, 1.1)
          ..setTargetAtTime(0, at + dur, .4);
        final trem = _gain(amp)..gain.value = .8;
        final lfo = _gain(trem.gain)..gain.value = .2;
        final wave = _osc('sine', 4.6, lfo);
        final body = _osc('sine', hz, trem);
        final ring = _gain(trem)..gain.value = .18;
        final over = _osc('sine', hz * 4, ring);
        for (final o in [wave, body, over]) {
          o
            ..start(at)
            ..stop(at + dur + 2);
        }
      case 'guitar':
        // a nylon pluck: bright at first, mellowing as it rings.
        final hz = _hz(n.midi), amp = _gain(input);
        amp.gain
          ..setValueAtTime(0, at)
          ..linearRampToValueAtTime(v * .075, at + .004)
          ..setTargetAtTime(0, at + .005, .55)
          ..setTargetAtTime(0, at + dur, .12);
        final tone = ctx.createBiquadFilter()
          ..type = 'lowpass'
          ..connect(amp);
        tone.Q.value = .7;
        tone.frequency
          ..setValueAtTime(math.min(6000, hz * 9), at)
          ..setTargetAtTime(hz * 2, at, .18);
        final string = _osc('triangle', hz, tone);
        final edge = _gain(tone)..gain.value = .3;
        final saw = _osc('sawtooth', hz, edge)..detune.value = 4;
        for (final o in [string, saw]) {
          _wobble!.connect(o.detune);
          o
            ..start(at)
            ..stop(at + dur + 1.5);
        }
      case 'lute' || 'harp':
        // street music: a small dry pluck, or a round one with a long ring.
        final harp = n.inst == 'harp';
        final hz = _hz(n.midi), amp = _gain(input);
        amp.gain
          ..setValueAtTime(0, at)
          ..linearRampToValueAtTime(v * (harp ? .085 : .07), at + .004)
          ..setTargetAtTime(0, at + .005, harp ? .8 : .32);
        final string = _osc(harp ? 'sine' : 'triangle', hz, amp);
        final over = _gain(amp);
        over.gain
          ..setValueAtTime(harp ? .3 : .22, at)
          ..setTargetAtTime(0, at, harp ? .3 : .09);
        final edge = _osc('triangle', hz * 2, over);
        for (final o in [string, edge]) {
          o
            ..start(at)
            ..stop(at + (harp ? 4 : 2));
        }
      case 'flute':
        // a breathy sine with a gentle vibrato.
        final hz = _hz(n.midi), amp = _gain(input);
        amp.gain
          ..setValueAtTime(0, at)
          ..linearRampToValueAtTime(v * .055, at + .08)
          ..setTargetAtTime(0, at + dur, .12);
        final body = _osc('sine', hz, amp);
        final shake = _gain(body.frequency)..gain.value = hz * .006;
        final vib = _osc('sine', 5.2, shake);
        final reed = _gain(amp)..gain.value = .15;
        final tri = _osc('triangle', hz, reed);
        final breath = ctx.createBiquadFilter()
          ..type = 'bandpass'
          ..connect(_gain(amp)..gain.value = .12);
        breath.frequency.value = hz * 2;
        ctx.createBufferSource()
          ..buffer = _noise
          ..connect(breath)
          ..start(at, _random.nextDouble() * .5)
          ..stop(at + dur + .3);
        for (final o in [body, vib, tri]) {
          o
            ..start(at)
            ..stop(at + dur + .6);
        }
      case 'organ':
        // three soft drawbars, low-passed, slow to speak.
        final hz = _hz(n.midi), amp = _gain(input);
        amp.gain
          ..setValueAtTime(0, at)
          ..linearRampToValueAtTime(v * .026, at + .04)
          ..setTargetAtTime(0, at + dur, .1);
        final low = ctx.createBiquadFilter()
          ..type = 'lowpass'
          ..connect(amp);
        low.frequency.value = 2400;
        for (final (k, level) in const [(1, 1.0), (2, .5), (3, .25)]) {
          final bar = _gain(low)..gain.value = level;
          final o = _osc('sine', hz * k, bar);
          _wobble!.connect(o.detune);
          o
            ..start(at)
            ..stop(at + dur + .6);
        }
      case 'upright':
        // a plucked double bass: a thump that fades.
        final hz = _hz(n.midi), amp = _gain(input);
        amp.gain
          ..setValueAtTime(0, at)
          ..linearRampToValueAtTime(v * .34, at + .008)
          ..setTargetAtTime(v * .05, at + .01, .3)
          ..setTargetAtTime(0, at + dur * .9, .07);
        final low = ctx.createBiquadFilter()
          ..type = 'lowpass'
          ..connect(amp);
        low.frequency
          ..setValueAtTime(hz * 6, at)
          ..setTargetAtTime(hz * 2.5, at, .08);
        final body = _osc('sine', hz, amp);
        final tri = _osc('triangle', hz, low);
        for (final o in [body, tri]) {
          o
            ..start(at)
            ..stop(at + dur + .6);
        }
      case 'pad':
        final amp = _gain(input);
        amp.gain
          ..setValueAtTime(0, at)
          ..linearRampToValueAtTime(v * .022, at + 1.2)
          ..setTargetAtTime(0, at + dur, .8);
        final low = ctx.createBiquadFilter()
          ..type = 'lowpass'
          ..connect(amp);
        low.frequency.value = 800;
        for (final cents in [-7, 7]) {
          final o = _osc('sawtooth', _hz(n.midi), low);
          o.detune.value = cents;
          _wobble!.connect(o.detune);
          o
            ..start(at)
            ..stop(at + dur + 4);
        }
      case 'bass':
        final amp = _gain(input);
        amp.gain
          ..setValueAtTime(0, at)
          ..linearRampToValueAtTime(v * .3, at + .012)
          ..setTargetAtTime(v * .16, at + .02, .35)
          ..setTargetAtTime(0, at + dur * .9, .07);
        final hz = _hz(n.midi);
        final body = _osc('sine', hz, amp);
        final edge = _gain(amp)..gain.value = .25;
        final tri = _osc('triangle', hz, edge);
        for (final o in [body, tri]) {
          o
            ..start(at)
            ..stop(at + dur + .6);
        }
      case 'kick':
        final amp = _gain(input);
        amp.gain
          ..setValueAtTime(v * .55, at)
          ..exponentialRampToValueAtTime(.001, at + .4);
        final o = _osc('sine', 110, amp);
        o.frequency
          ..setValueAtTime(110, at)
          ..exponentialRampToValueAtTime(42, at + .12);
        o
          ..start(at)
          ..stop(at + .45);
      case 'brush' || 'shaker':
        // a brushed snare sweeps; a shaker is a tiny bright hiss.
        final brush = n.inst == 'brush';
        final amp = _gain(input);
        amp.gain
          ..setValueAtTime(0, at)
          ..linearRampToValueAtTime(v * (brush ? .09 : .035), at + .012)
          ..setTargetAtTime(0, at + .015, brush ? .09 : .025);
        final band = ctx.createBiquadFilter()
          ..type = brush ? 'lowpass' : 'highpass'
          ..connect(amp);
        band.frequency.value = brush ? 3200 : 6500;
        ctx.createBufferSource()
          ..buffer = _noise
          ..connect(band)
          ..start(at, _random.nextDouble() * .5)
          ..stop(at + .4);
      case 'tom' || 'tomhi':
        // a hand drum: a short thump that drops in pitch.
        final hi = n.inst == 'tomhi', hz = hi ? 230.0 : 130.0;
        final amp = _gain(input);
        amp.gain
          ..setValueAtTime(v * (hi ? .22 : .32), at)
          ..setTargetAtTime(0, at, hi ? .07 : .12);
        final o = _osc('sine', hz, amp);
        o.frequency
          ..setValueAtTime(hz, at)
          ..exponentialRampToValueAtTime(hz * .72, at + .1);
        o
          ..start(at)
          ..stop(at + .5);
      case 'snare' || 'hat':
        final snare = n.inst == 'snare';
        final amp = _gain(input);
        amp.gain
          ..setValueAtTime(v * (snare ? .2 : .05), at)
          ..setTargetAtTime(0, at, snare ? .05 : .016);
        final band = ctx.createBiquadFilter()
          ..type = snare ? 'bandpass' : 'highpass'
          ..connect(amp);
        band.frequency.value = snare ? 1800 : 7000;
        band.Q.value = .8;
        ctx.createBufferSource()
          ..buffer = _noise
          ..connect(band)
          ..start(at, _random.nextDouble() * .5)
          ..stop(at + .3);
        if (snare) {
          final body = _gain(input);
          body.gain
            ..setValueAtTime(v * .08, at)
            ..setTargetAtTime(0, at, .035);
          _osc('triangle', 185, body)
            ..start(at)
            ..stop(at + .2);
        }
    }
  }
}
