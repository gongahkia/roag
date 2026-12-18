import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import 'sound.dart';

Sound create() => _WebSound();

const _clips = [
  'birds', 'night', 'rain', 'wind', 'river', 'shore', // ambience
  'build', 'remove', 'path', // effects
];
const _loops = {'birds', 'night', 'rain', 'wind', 'river'};

class _Loop {
  _Loop(this.gain);
  final web.GainNode gain;
  double target = 0;
}

class _WebSound implements Sound {
  web.AudioContext? _ctx;
  web.GainNode? _master;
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
    final existing = _ctx;
    if (existing != null) {
      if (existing.state == 'suspended') existing.resume();
      return;
    }
    final ctx = web.AudioContext();
    _ctx = ctx;
    final master = ctx.createGain()..connect(ctx.destination);
    master.gain.value = _muted ? 0 : 1;
    _master = master;
    for (final name in _clips) {
      _load(ctx, name);
    }
  }

  Future<void> _load(web.AudioContext ctx, String name) async {
    try {
      final response = await web.window.fetch('audio/$name.ogg'.toJS).toDart;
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
    final gain = ctx.createGain()..connect(_master!);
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
    node.gain.gain.setTargetAtTime(gain, ctx.currentTime, 1.5);
  }

  @override
  void play(String name, {double gain = 1, double rate = 1}) {
    final ctx = _ctx, buffer = _buffers[name];
    if (ctx == null || buffer == null || _muted) return;
    final g = ctx.createGain()..connect(_master!);
    g.gain.value = gain;
    final source = ctx.createBufferSource()
      ..buffer = buffer
      ..connect(g);
    source.playbackRate.value = rate;
    source.start();
  }
}
