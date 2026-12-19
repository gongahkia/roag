import 'dart:convert';
import 'dart:js_interop';
import 'dart:math';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'game.dart';
import 'save.dart';
import 'weather.dart';

class BrowserSaves {
  static const _prefix = 'roag.v1.';
  String _key(int seed) => '${_prefix}world.$seed';
  List<int> recent = [];
  bool hint = true;
  String? warning;
  bool _readFailed = false;

  RoagGame load(void Function() ready, void Function() edit) {
    final params = Uri.base.queryParameters;
    final audio = params['audio'];
    final time = double.tryParse(params['time'] ?? '');
    final start = time != null && time.isFinite && time >= 0 ? time : null;
    final length = double.tryParse(params['daylen'] ?? '');
    final param = int.tryParse(params['seed'] ?? '');
    var seed = param ?? Random().nextInt(1 << 30);
    String? saved;
    double music = 1, sound = 1;
    bool muted = false;
    try {
      final storage = web.window.localStorage;
      final raw = storage.getItem('${_prefix}settings');
      if (raw != null) {
        final settings = jsonDecode(raw) as Map;
        recent = List<int>.from(settings['recent']);
        hint = settings['hint'] as bool;
        music = (settings['music'] as num).clamp(0, 1).toDouble();
        sound = (settings['sound'] as num).clamp(0, 1).toDouble();
        muted = settings['muted'] as bool;
      }
      seed = param ?? recent.firstOrNull ?? seed;
      saved = storage.getItem(_key(seed));
    } catch (_) {
      _readFailed = true;
      warning = 'Storage unavailable · changes unsaved';
    }
    // time overrides are previews and must not age a saved town.
    if (start != null) {
      saved = null;
      warning = 'Time preview · changes unsaved';
      _readFailed = true;
    }
    final game = RoagGame(
      seed: seed,
      saved: saved,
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

  void open(int? seed) {
    if (seed == null) {
      final random = Random();
      do {
        seed = random.nextInt(1 << 30);
      } while (web.window.localStorage.getItem(_key(seed)) != null);
    }
    web.window.location.assign(
      Uri.base.replace(queryParameters: {'seed': '$seed'}).toString(),
    );
  }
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
