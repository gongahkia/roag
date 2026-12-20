import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/scheduler.dart';
import 'package:web/web.dart' as web;

import 'game.dart';
import 'save.dart';
import 'terrain.dart';
import 'town_name.dart';
import 'weather.dart';

class BrowserSaves {
  static const _prefix = 'roag.v1.';
  String _key(int seed) => '${_prefix}world.$seed';
  List<int> recent = [];
  final names = <int, String>{};
  bool hint = true;
  String? warning;
  bool _readFailed = false;

  // old or unreadable worlds still occupy their seed.
  String? savedName(int seed) {
    if (_readFailed) return null;
    try {
      final raw = web.window.localStorage.getItem(_key(seed));
      if (raw == null) return null;
      final data = jsonDecode(raw);
      if (data is Map && data['name'] is String) return data['name'] as String;
    } on FormatException {
      // the game reports unreadable saves on open.
    } catch (_) {
      _readFailed = true;
      warning = 'Storage unavailable · changes unsaved';
      return null;
    }
    return 'World $seed';
  }

  RoagGame? load(
    void Function() ready,
    void Function() edit, {
    String? newName,
  }) {
    final params = Uri.base.queryParameters;
    final audio = params['audio'];
    final time = double.tryParse(params['time'] ?? '');
    final start = time != null && time.isFinite && time >= 0 ? time : null;
    final length = double.tryParse(params['daylen'] ?? '');
    final param = int.tryParse(params['seed'] ?? '');
    int? seed = newName == null ? param : townSeed(newName);
    String? saved;
    double music = 1, sound = 1;
    bool muted = false;
    try {
      final storage = web.window.localStorage;
      final raw = storage.getItem('${_prefix}settings');
      if (raw != null) {
        final settings = jsonDecode(raw) as Map;
        recent = List<int>.from(settings['recent']);
        for (final id in recent) {
          final label = savedName(id);
          if (label != null && label != 'World $id') names[id] = label;
        }
        hint = settings['hint'] as bool;
        music = (settings['music'] as num).clamp(0, 1).toDouble();
        sound = (settings['sound'] as num).clamp(0, 1).toDouble();
        muted = settings['muted'] as bool;
      }
      if (!params.containsKey('new')) seed ??= recent.firstOrNull;
      if (seed != null) saved = storage.getItem(_key(seed));
      if (saved == null && param == null && newName == null) seed = null;
    } catch (_) {
      _readFailed = true;
      warning = 'Storage unavailable · changes unsaved';
    }
    Map<String, dynamic>? data;
    Landscape? landscape;
    if (saved != null) {
      try {
        data = jsonDecode(saved) as Map<String, dynamic>;
        landscape = WorldSave.landscapeOf(data);
      } catch (_) {
        data = null;
        _readFailed = true;
        warning = 'Unreadable save · changes unsaved';
      }
    }
    // time overrides are previews and must not age a saved town.
    if (start != null) {
      seed ??= Random().nextInt(1 << 30);
      data = null;
      warning = 'Time preview · changes unsaved';
      _readFailed = true;
    }
    if (seed == null) return null;
    if (newName != null) {
      web.window.history.replaceState(null, '', _url(seed));
    }
    final game = RoagGame(
      seed: seed,
      townName: newName,
      saved: data,
      landscape: landscape,
      onReady: ready,
      onEdit: edit,
      secondsPerDay: length != null && length.isFinite && length > 0
          ? length
          : 150,
      startDay: start ?? .15,
      fixedWeather: Weather.named(params['weather']),
      ambient: audio != 'music',
      music: audio != 'ambient',
    );
    // dev only: per-phase render times and engine frame timings for scripts.
    if (params['profile'] == '1') {
      game.onProfile = (laps) =>
          globalContext.setProperty('roagProfile'.toJS, jsonEncode(laps).toJS);
      final log = <List<double>>[];
      SchedulerBinding.instance.addTimingsCallback((timings) {
        for (final t in timings) {
          log.add([
            t.buildDuration.inMicroseconds / 1000,
            t.rasterDuration.inMicroseconds / 1000,
            t.totalSpan.inMicroseconds / 1000,
          ]);
        }
        if (log.length > 4000) log.removeRange(0, log.length - 4000);
        globalContext.setProperty('roagFrames'.toJS, jsonEncode(log).toJS);
      });
    }
    game.sound
      ..musicVolume = music
      ..soundVolume = sound
      ..muted = audio == null ? muted : audio == 'off';
    return game;
  }

  bool write(RoagGame game) {
    if (_readFailed) return false;
    if (game.saveDamaged) {
      warning = 'Unreadable save · changes unsaved';
      return false;
    }
    try {
      final storage = web.window.localStorage;
      storage.setItem(_key(game.seed), game.snapshot());
      if (game.townName != null) names[game.seed] = game.townName!;
      recent = recentWorlds(
        game.seed,
        List<int>.from(
          jsonDecode(storage.getItem('${_prefix}settings') ?? '{}')['recent'] ??
              [],
        ),
      );
      storage.setItem(
        '${_prefix}settings',
        jsonEncode({
          'recent': recent,
          'hint': hint,
          'music': game.sound.musicVolume,
          'sound': game.sound.soundVolume,
          'muted': game.sound.muted,
        }),
      );
      warning = null;
      return true;
    } catch (_) {
      warning = 'Could not save · check browser storage';
      return false;
    }
  }

  String _url(int? seed) => Uri.base
      .replace(queryParameters: seed == null ? {'new': '1'} : {'seed': '$seed'})
      .toString();

  void open(int? seed) => web.window.location.assign(_url(seed));
}

void revealWorld() {
  final loading = web.document.getElementById('loading');
  loading?.classList.add('ready');
  Future.delayed(const Duration(milliseconds: 550), () => loading?.remove());
}

bool get hasTouch => web.window.navigator.maxTouchPoints > 0;

void downloadPng(String name, Uint8List png) {
  final blob = web.Blob(
    [png.toJS].toJS,
    web.BlobPropertyBag(type: 'image/png'),
  );
  final url = web.URL.createObjectURL(blob);
  try {
    web.HTMLAnchorElement()
      ..href = url
      ..download = name
      ..click();
  } finally {
    // let the browser start reading the blob before releasing it.
    Future.delayed(
      const Duration(seconds: 5),
      () => web.URL.revokeObjectURL(url),
    );
  }
}
