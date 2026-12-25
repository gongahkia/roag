import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/services.dart' show rootBundle;

import 'ambience.dart';
import 'celebrations.dart';
import 'detail_art.dart';
import 'daylight.dart';
import 'details.dart';
import 'growth.dart';
import 'harbour.dart';
import 'harbour_art.dart';
import 'high_life.dart';
import 'land_life.dart';
import 'landmark_art.dart';
import 'landmarks.dart';
import 'markets.dart';
import 'music.dart';
import 'residents.dart';
import 'rice.dart';
import 'rng.dart';
import 'save.dart';
import 'scene.dart';
import 'seasonal_life.dart';
import 'seasons.dart';
import 'snow.dart';
import 'pastime_sound.dart';
import 'sound.dart';
import 'sprites.dart';
import 'street_music.dart';
import 'terrain.dart';
import 'terrain_image.dart';
import 'town.dart';
import 'transit.dart';
import 'transit_art.dart';
import 'weather.dart';
import 'wild_art.dart';
import 'wild_places.dart';

part 'festival_art.dart';
part 'high_draw.dart';
part 'pastime_art.dart';
part 'transit_draw.dart';
part 'wader_art.dart';

/// The calm builder's world view. Input arrives from the widget layer.
class RoagGame extends Game {
  RoagGame({
    required this.seed,
    this.townName,
    Landscape? landscape,
    this.secondsPerDay = 150,
    double startDay = .15,
    this.fixedWeather,
    this.ambient = true,
    this.music = true,
    this.saved,
    this.onReady,
    this.onEdit,
    Sound? sound,
  }) : landscape = landscape ?? Landscape.forSeed(seed),
       day = startDay,
       sound = sound ?? Sound(),
       _player = MusicPlayer(seed, landscape ?? Landscape.forSeed(seed));

  // audio: ambience beds follow the view; effects follow edits.
  final Sound sound;
  final bool ambient; // dev aid: ?audio=music|off leaves ambience out
  final bool music; // dev aid: ?audio=ambient|off leaves music out
  final MusicPlayer _player;
  double _mixAt = 0, _pathSoundAt = -9, _waveAt = 2, _birdAt = 9, _sfxAt = 0;
  late final _street = StreetMusic(seed);
  Busker? _busker; // the street musician in earshot
  final _pastimeSound = PastimeSound();
  bool _drumming = false; // hand drums are being heard
  int _sfxCount = 0;
  final _random = math.Random();

  final Weather? fixedWeather; // dev aid: ?weather=NAME

  final int seed;
  String? townName;
  final Map<String, dynamic>? saved;
  final Landscape landscape;
  final void Function()? onReady, onEdit;
  bool saveDamaged = false;

  String snapshot() {
    if (_detailsRevision != town.revision) _refresh();
    return WorldSave(
      day,
      speedIndex,
      timePaused,
      {
        for (final e in town.storeys.entries)
          e.key: (e.value, town.builtAt[e.key]!),
      },
      _pathSince,
      _ghosts,
      name: townName,
      landscape: landscape,
      lanes: town.lanes,
    ).encode();
  }

  late final SpriteAtlas atlas;
  late final Terrain terrain;
  late ui.Image ground;
  // the ground is painted a row at a time, outwards from the opening view.
  late final Uint8List _groundPixels;
  late final void Function(int) _paintRow;
  int _above = 0, _below = 0; // next rows to paint; none left at -1 and height
  bool _groundDone = false;
  late final Town town;
  late Details details;
  late Harbour _harbour = Harbour(details);
  late Moments _moments = Moments(details);
  SceneLayers? _scene; // everything settled; re-recorded when that changes
  late Residents residents;
  ui.Picture? _shadows, _lights; // re-recorded as the sun and lights change
  ui.Picture? _trails; // worn trails, re-recorded when a level changes
  var _trailsKey = -1;
  int _sunStep = -1, _shadowsOf = -1; // sun step and town revision they show
  final _shadowRows = <int, (int, ui.Picture)>{};
  int _lookKey = -1; // seasonal look the scene was recorded with
  ui.Image? _snow; // snow and ice layer, re-painted as the level changes
  Uint8List? _snowPixels;
  double _snowLevel = 0, _snowWanted = 0;
  bool _snowBusy = false;
  late final WeatherArt _weatherArt;
  late final _landMoments = LandMoments(seed, landscape);
  // the hills' rice: its marks, their picture, and the fields (27a).
  Uint8List? _riceMarks;
  ui.Image? _rice;
  RiceFields? _fields;
  int _fieldsOf = -1;
  double _lightsAt = -1; // day the lights were last recorded
  bool _sceneDirty = true;
  final _sceneCache = SceneCache(); // unchanged rows carry over
  final _rowPaint = ui.Paint()..filterQuality = ui.FilterQuality.none;
  int _detailsRevision = 0;
  // an edit shows at once. What the town makes of it (paths, gardens,
  // residents) follows once the hand rests, one part a frame, so building
  // never waits for it. A long stroke is caught up with now and then.
  static const _rest = .16, _longest = .6, _overdue = 1.2; // seconds
  final _edited = <int>{}; // cells changed since the layout was made
  double _firstEdit = 0, _lastEdit = -9;
  _Derived? _next;
  double clock = 0; // seconds since load
  double _blown = 0; // extra seconds for sails and clouds on windy days
  // an empty town at load: its first minute is gentler (20d).
  bool _fresh = false;
  int _gentleLeft = 6;
  static const fadeTime = .4;
  final _moving = <int, BlockMotion>{};
  final _born = <int, double>{}; // detail key -> when it appeared
  final _dying = <int, (Detail, double)>{}; // detail -> when it went

  // game time: one day is 2.5 minutes at x1. Growth follows the day.
  final double secondsPerDay;
  static const speeds = [.5, 1.0, 2.0, 4.0];
  double day; // game days; the fraction is the time of day
  int speedIndex = 1;
  bool timePaused = false;
  final status = ValueNotifier<String>(''); // briefly shown on speed changes

  // what is on screen now: layout details plus everything grown by [day].
  var _shown = <int, Detail>{};
  var _items = <Detail>[];
  HighLife? _high; // life on roofs and balconies (33)
  Transit? _transit; // trains, trams and cable cars (34)
  var _alpha = <int, double>{}; // detail key -> opacity, for paths
  double _nextChange = double.infinity;
  final _pathSince = <int, double>{}; // cell -> day it became a path
  final _ghosts = <int, (Detail, double, double)>{}; // unused path cells:
  // detail, the day it went unused, its opacity then

  // a click-and-hold stroke: raising or lowering, on one roof level.
  bool? _raising;
  int _plane = 0;
  final _touched = <int>{};
  Vector2? _last;

  // undo and redo, one stroke a step, for this session only. Each step holds
  // the cells it changed: storeys and build date before, then after.
  static const historyLimit = 100;
  final _undo = <List<_Change>>[], _redo = <List<_Change>>[];
  final _before = <int, (int, double?)>{}; // the stroke so far
  final history = ValueNotifier<(bool, bool)>((false, false));
  final _lostPaths = <int, double>{}; // cell -> day a dropped path began
  bool _restoring = false;
  Vector2? hover; // pointer position on screen, for the target outline

  Vector2 camera = Vector2.zero(); // world pixel at the screen centre
  double zoom = 3, _targetZoom = 3;
  Vector2? _zoomAnchor; // screen point that stays fixed while zooming
  final Vector2 keyPan = Vector2.zero(); // -1..1 per axis from held keys
  Vector2 screen = Vector2.zero();
  static const minZoom = 1.0, maxZoom = 8.0;
  bool _ready = false, _rendered = false;

  @override
  Future<void> onLoad() async {
    atlas = await SpriteAtlas.load();
    terrain = Terrain(seed, landscape: landscape);
    final size = terrainPixels(terrain);
    final masks = parseMasks(
      await rootBundle.loadString('assets/sprites/atlas.json'),
    );
    if (landscape == Landscape.terracedHills) {
      _riceMarks = Uint8List(size.x * size.y * 4);
    }
    final (pixels, paintRow) = terrainRows(terrain, masks, _riceMarks);
    _groundPixels = pixels;
    _paintRow = paintRow;
    final seen = screen.y > 0 ? screen.y / zoom + 48 : size.y;
    _above = size.y ~/ 2;
    _below = _above + 1;
    while (_below - _above < seen && _nextRows()) {}
    ground = await _image(_groundPixels, size.x, size.y);
    if (_riceMarks case final marks?) {
      _rice = await _image(marks, size.x, size.y);
    }
    town = Town(terrain);
    details = Details(town);
    if (saved != null) {
      try {
        final world = WorldSave.fromMap(saved!, town, speeds.length);
        world.restore(town);
        townName = world.name;
        day = world.day;
        speedIndex = world.speed;
        timePaused = world.paused;
        _pathSince.addAll(world.paths);
        _ghosts.addAll(world.fading);
      } catch (_) {
        saveDamaged = true;
      }
    }
    town.now = day;
    _fresh = town.storeys.isEmpty;
    if (_fresh) _player.firstDelay = 45; // let the land be heard first
    residents = Residents(town, secondsPerDay: secondsPerDay);
    _weatherArt = WeatherArt(terrain);
    camera = Vector2(size.x / 2, size.y / 2);
    _ready = true;
    _clamp();
  }

  // paints the next row on each side. Returns whether there was one.
  bool _nextRows() {
    final height = terrain.height * cellPixels;
    if (_above < 0 && _below >= height) return false;
    if (_above >= 0) _paintRow(_above--);
    if (_below < height) _paintRow(_below++);
    return true;
  }

  // paints more of the ground for a few milliseconds a frame, then shows it.
  Future<void> _finishGround() async {
    final watch = Stopwatch()..start();
    while (_nextRows()) {
      if (watch.elapsedMilliseconds >= 4) return;
    }
    _groundDone = true;
    final size = terrainPixels(terrain);
    final whole = await _image(_groundPixels, size.x, size.y);
    if (_riceMarks case final marks?) {
      final rice = await _image(marks, size.x, size.y);
      _rice?.dispose();
      _rice = rice;
      _fields = RiceFields(town, marks);
      _riceMarks = null;
    }
    ground.dispose();
    ground = whole;
  }

  static Future<ui.Image> _image(Uint8List rgba, int w, int h) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(rgba);
    final descriptor = ui.ImageDescriptor.raw(
      buffer,
      width: w,
      height: h,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    final codec = await descriptor.instantiateCodec();
    return (await codec.getNextFrame()).image;
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    screen = size.clone();
    _clamp();
  }

  void panBy(Vector2 screenDelta) {
    camera -= screenDelta / zoom;
    _clamp();
  }

  // keep the world point under the moving midpoint between two fingers.
  void pinch(Vector2 from, Vector2 to, double factor) {
    final anchor = toWorld(from);
    zoom = _targetZoom = (zoom * factor).clamp(minZoom, maxZoom);
    camera += anchor - toWorld(to);
    _clamp();
  }

  void zoomAt(Vector2 screenPoint, double factor) {
    _targetZoom = (_targetZoom * factor).clamp(minZoom, maxZoom);
    _zoomAnchor = screenPoint.clone();
  }

  Vector2 toWorld(Vector2 screenPoint) =>
      camera + (screenPoint - screen / 2) / zoom;

  ({int x, int y, Vector2 from, double at})? _clearing; // the last removal

  void strokeStart(Vector2 screenPoint, {required bool raise}) {
    if (!_ready) return;
    final w = toWorld(screenPoint);
    // clicking on in one place clears a building to the ground: its roof drops
    // away from the pointer, but the clicks stay with it.
    final again = _clearing;
    ({int x, int y})? hit;
    if (!raise &&
        again != null &&
        clock - again.at < 1.5 &&
        w.distanceTo(again.from) * zoom < 12) {
      hit = (x: again.x, y: again.y);
    } else if (town.pick(w.x, w.y) case final p?) {
      hit = (x: p.x, y: p.y);
    }
    if (raise) {
      _clearing = null;
    } else if (hit != null && town.heightAt(hit.x, hit.y) > 0) {
      _clearing = (x: hit.x, y: hit.y, from: w, at: clock);
    }
    _raising = raise;
    _touched.clear();
    _last = w;
    // a stroke starting on a wall must stay on the same row as the first hit.
    _plane = hit == null ? 0 : hit.y - (w.y / cellPixels).floor();
    if (hit != null) _apply(hit.x, hit.y);
  }

  void strokeTo(Vector2 screenPoint) {
    final from = _last;
    if (_raising == null || from == null) return;
    _clearing = null; // a drag, not a click
    final to = toWorld(screenPoint), d = to - from;
    final steps = (d.length / 3).ceil().clamp(1, 400);
    for (var s = 1; s <= steps; s++) {
      final p = from + d * (s / steps);
      final cell = town.cellOnPlane(p.x, p.y, _plane);
      if (cell != null) _apply(cell.x, cell.y);
    }
    _last = to;
  }

  void strokeEnd() {
    _raising = null;
    _last = null;
    if (_before.isEmpty) return;
    final step = [
      for (final e in _before.entries)
        if ((town.storeys[e.key] ?? 0) != e.value.$1)
          (
            cell: e.key,
            before: e.value.$1,
            builtBefore: e.value.$2,
            after: town.storeys[e.key] ?? 0,
            builtAfter: town.builtAt[e.key],
          ),
    ];
    _before.clear();
    if (step.isEmpty) return;
    _undo.add(step);
    if (_undo.length > historyLimit) _undo.removeAt(0);
    _redo.clear();
    history.value = (true, false);
  }

  /// steps back one stroke. Returns whether anything changed.
  bool undo() => _step(_undo, _redo, back: true);

  /// steps forward again. Returns whether anything changed.
  bool redo() => _step(_redo, _undo, back: false);

  bool _step(
    List<List<_Change>> from,
    List<List<_Change>> to, {
    required bool back,
  }) {
    if (!_ready || _raising != null || from.isEmpty) return false;
    final step = from.removeLast();
    to.add(step);
    var sound = 0;
    for (final c in step) {
      final h = back ? c.before : c.after, was = back ? c.after : c.before;
      town.restore(c.cell, h, back ? c.builtBefore : c.builtAfter);
      final x = c.cell % terrain.width, y = c.cell ~/ terrain.width;
      _moving[c.cell] = BlockMotion(x, y, clock, h > was);
      sound = h > was ? h : -1;
    }
    _effect(sound);
    // paths that come back keep the dates they had.
    _restoring = true;
    _refresh();
    _restoring = false;
    history.value = (_undo.isNotEmpty, _redo.isNotEmpty);
    onEdit?.call();
    return true;
  }

  // each cell changes at most once per stroke.
  void _apply(int x, int y) {
    final i = terrain.index(x, y);
    if (!_touched.add(i)) return;
    _before.putIfAbsent(i, () => (town.storeys[i] ?? 0, town.builtAt[i]));
    final changed = _raising! ? town.raise(x, y) : town.lower(x, y);
    if (!changed) return;
    // a new town's first few blocks settle in slowly.
    final gentle = _fresh && _gentleLeft > 0 && _raising!;
    if (gentle) _gentleLeft--;
    _moving[terrain.index(x, y)] = BlockMotion(
      x,
      y,
      clock,
      _raising!,
      duration: gentle ? BlockMotion.gentle : BlockMotion.standard,
    );
    if (_edited.isEmpty) _firstEdit = clock;
    _edited.add(i);
    _lastEdit = clock;
    details.layout.touch(x, y);
    _sceneDirty = true;
    onEdit?.call();
    _effect(_raising! ? town.heightAt(x, y) : -1);
  }

  // a few effects a second at most, so a fast stroke doesn't clatter.
  // [height] is the new storey count when building, -1 when removing.
  void _effect(int height) {
    if (clock - _sfxAt > .25) {
      _sfxAt = clock;
      _sfxCount = 0;
    }
    if (++_sfxCount > 2) return;
    if (height < 0) {
      sound.play('remove', gain: .5, rate: .94 + .12 * _random.nextDouble());
    } else {
      sound.play(
        'build',
        gain: .32 + .1 * _random.nextDouble(),
        rate: (.84 + .24 * _random.nextDouble()) * (1 + .05 * (height - 1)),
      );
    }
  }

  void toggleMute() {
    sound.muted = !sound.muted;
    status.value = sound.muted ? 'Sound off' : 'Sound on';
  }

  Weather get _sky => fixedWeather ?? Weather(seed, day, landscape);

  // schedules the music a little ahead of the audio clock.
  void _playMusic() {
    final now = sound.time;
    if (!music || now < 0) return;
    Mood mood() => Mood.at(day, _sky);
    Festival? fest() => residents.celebrations?.at(day)?.kind;
    for (final (n, at, seconds) in _player.due(now, mood, fest)) {
      sound.note(n, at, seconds);
    }
    // street musicians fill the quiet between pieces, never over one (24a).
    if (_player.playingAt(now)) {
      _street.stop(now);
      return;
    }
    for (final (n, at, seconds) in _street.due(
      now,
      _drumming ? null : _busker,
      last: _player.last,
      quiet: _player.quiet(now),
    )) {
      sound.note(n, at, seconds);
    }
  }

  // the sounds of whatever pastime is nearest the middle of the view (31).
  void _playPastimes() {
    final now = sound.time;
    if (!ambient || now < 0) return;
    final o = _findPastime();
    // drums keep out of the music's way, and fade before a piece begins.
    var drums = 1.0;
    if (music && sound.musicVolume > 0) {
      if (_player.playingAt(now) || _street.playingAt(now)) {
        drums = 0;
      } else {
        drums = (_player.quiet(now) / 4).clamp(0.0, 1.0);
      }
    }
    _drumming = o?.kind == Share.drums && drums > 0;
    for (final h in _pastimeSound.due(now, o, drums: drums)) {
      sound.hit(h.clip, h.at, gain: h.gain, rate: h.rate);
    }
  }

  Earshot? _findPastime() {
    if (zoom < 2) return null; // too far off to hear
    Earshot? best;
    var nearest = 1.0;
    for (final o in residents.tables) {
      if (!PastimeSound.audible.contains(o.kind)) continue;
      if (o.age <= 0 || o.guests.isEmpty) continue;
      final dx = (o.x + o.drift - camera.x).abs() * 2 * zoom / screen.x;
      final dy = (o.y - camera.y).abs() * 2 * zoom / screen.y;
      final away = math.max(dx, dy);
      if (away >= nearest) continue;
      nearest = away;
      best = (
        key: hash(o.cell, o.kind.index),
        kind: o.kind,
        age: o.age,
        level: (1 - .7 * away) * (.55 + .45 * ((zoom - 2) / 3).clamp(0, 1)),
      );
    }
    return best;
  }

  // the musician nearest the middle of the view. Whoever is already playing
  // is kept while in sight, so the tune doesn't jump about.
  Busker? _findBusker(double halfWidth, double halfHeight) {
    if (zoom < 2) return null; // too far off to hear
    Busker? best;
    var nearest = double.infinity;
    for (final p in residents.people) {
      final held = p.holding;
      if (held != 'workshop-lute' && held != 'workshop-harp') continue;
      if (p.doing == Doing.walk || p.doing == Doing.inside || p.alpha < 1) {
        continue;
      }
      final dx = (p.x - camera.x).abs() / halfWidth;
      final dy = (p.y - camera.y).abs() / halfHeight;
      final away = math.max(dx, dy), key = hash(p.home, p.slot);
      if (away > 1) continue;
      final d = key == _busker?.key ? -1.0 : away;
      if (d >= nearest) continue;
      nearest = d;
      best = (
        key: key,
        harp: held == 'workshop-harp',
        level: (1 - .6 * away) * (.55 + .45 * ((zoom - 2) / 3).clamp(0, 1)),
      );
    }
    return best;
  }

  // re-mixes the ambience a few times a second, and spaces out the waves.
  void _mix() {
    if (clock < _mixAt) return;
    _mixAt = clock + .25;
    final sky = _sky;
    final now = sound.time;
    final playing = music && now >= 0 && _player.playingAt(now);
    final half = screen / (2 * zoom * cellPixels);
    _busker = music && now >= 0
        ? _findBusker(half.x * cellPixels, half.y * cellPixels)
        : null;
    final street = !playing && _street.playingAt(now);
    if (music) {
      final mood = Mood.at(day, sky);
      sound.tone(mood.brightness, playing || street);
    }
    if (!ambient) return;
    final cx = camera.x / cellPixels, cy = camera.y / cellPixels;
    final mix = ambientMix(
      terrain,
      left: (cx - half.x).floor(),
      top: (cy - half.y).floor(),
      right: (cx + half.x).ceil(),
      bottom: (cy + half.y).ceil(),
      day: day,
      weather: sky,
      zoom: zoom,
    );
    final duck = playing || street
        ? .7
        : 1.0; // ambience steps back under the music
    // the land fades in over ten seconds; a new town also starts with a
    // soft breeze and birdsong for its first minute, then eases off.
    final rise = math.min(1.0, clock / 10);
    final early = _fresh ? (1 - (clock - 60) / 20).clamp(0.0, 1.0) : 0.0;
    final daylight = 1 - Daylight(day, landscape).night;
    for (final e in mix.entries) {
      if (e.key == 'shore' || e.key == 'jungle') continue;
      var v = e.value;
      if (e.key == 'wind') v = math.max(v, .14 * early);
      if (e.key == 'birds') v = math.max(v, .16 * early * daylight);
      sound.loop(e.key, v * duck * rise);
    }
    final shore = mix['shore'] ?? 0;
    if (clock >= _waveAt) {
      final rnd = math.Random();
      // the coast has a long ocean swell: slower, deeper waves (24a).
      final swell =
          landscape == Landscape.tropicalCoast ||
          landscape == Landscape.volcanicIsland;
      if (shore > .02) {
        sound.play(
          'shore',
          gain: (.15 + .45 * shore) * (swell ? 1.15 : 1) * duck,
          rate: (swell ? .68 : .85) + .2 * rnd.nextDouble(),
        );
      }
      _waveAt = clock + (swell ? 4 : 2.5) + 2.5 * rnd.nextDouble();
    }
    final jungle = mix['jungle'] ?? 0;
    if (clock >= _birdAt) {
      final rnd = math.Random();
      if (jungle > .05) {
        sound.play(
          'jungle',
          gain: (.2 + .3 * jungle) * duck * rise,
          rate: .85 + .35 * rnd.nextDouble(),
        );
      }
      _birdAt = clock + 7 + 12 * rnd.nextDouble();
    }
  }

  void _clamp() {
    if (!_ready) return;
    final w = terrain.width * cellPixels, h = terrain.height * cellPixels;
    final half = screen / (2 * zoom);
    camera.x = w < half.x * 2 ? w / 2 : camera.x.clamp(half.x, w - half.x);
    camera.y = h < half.y * 2 ? h / 2 : camera.y.clamp(half.y, h - half.y);
  }

  void togglePause() {
    timePaused = !timePaused;
    status.value = timePaused ? 'Paused' : _speedLabel;
  }

  void changeSpeed(int by) {
    speedIndex = (speedIndex + by).clamp(0, speeds.length - 1);
    timePaused = false;
    status.value = _speedLabel;
  }

  String get _speedLabel {
    final speed = switch (speeds[speedIndex]) {
      .5 => '×½',
      final v => '×${v.toInt()}',
    };
    return '$speed · ${Seasons(day).label}';
  }

  // snow and ice are painted off the main path, one level at a time.
  Future<void> _paintSnow(double level) async {
    _snowBusy = true;
    final pixels = level <= 0 ? null : paintSnow(terrain, level);
    final image = pixels == null
        ? null
        : await _image(
            pixels,
            terrain.width * snowRes,
            terrain.height * snowRes,
          );
    _snow?.dispose();
    _snow = image;
    _snowPixels = pixels;
    _snowLevel = level;
    _snowBusy = false;
  }

  static const _wearDays = 1.0, _cobbleDays = 3.0, _grassDays = .5;

  // brings the layout up to date when it is time, a part a frame.
  void _follow() {
    if (_detailsRevision == town.revision) return _refresh();
    final waited = _edited.isEmpty ? 0 : clock - _firstEdit;
    if (clock - _lastEdit < _rest && waited < _longest) return;
    if (waited < _overdue) {
      final next = _next;
      if (next == null || next.revision != town.revision) {
        _next = _Derived(town);
        _lap('refresh.details');
        return;
      }
      if (next.growth == null) {
        next.grow(day);
        _lap('refresh.growth');
        return;
      }
    }
    _refresh();
  }

  // re-derives what is shown after edits, or when the day reaches the next
  // change, then notes what came and went so it can pop in or fade out.
  void _refresh() {
    final edited = _detailsRevision != town.revision;
    if (!edited && day < _nextChange) return;
    _runs++;
    _lap('refresh');
    var nextChange = double.infinity;
    double wear(int cell) {
      final age = day - _pathSince[cell]!;
      if (age >= _wearDays) return 1;
      final step = (age / _wearDays * 8).floor();
      nextChange = math.min(nextChange, _pathSince[cell]! + (step + 1) / 8);
      return .35 + .65 * step / 8;
    }

    final ahead = _next?.revision == town.revision ? _next : null;
    _next = null;
    final derived = edited ? ahead ?? _Derived(town) : null;
    if (derived != null) {
      final next = derived.details;
      final w = terrain.width;
      for (final d in details.items) {
        final cell = d.y * w + d.x;
        if (d.kind != Kind.path || next.paths.containsKey(cell)) continue;
        // a path nobody needs: grass takes it back slowly, unless built over.
        if (town.storeys.containsKey(cell) || !_pathSince.containsKey(cell)) {
          continue;
        }
        _ghosts[cell] = (d, day, wear(cell));
      }
      _pathSince.removeWhere((c, since) {
        if (next.paths.containsKey(c)) return false;
        _lostPaths[c] = since;
        return true;
      });
      var newPaths = 0;
      for (final c in next.paths.keys) {
        if (!_pathSince.containsKey(c)) {
          final lost = _restoring ? _lostPaths[c] : null;
          if (lost == null) newPaths++;
          _pathSince[c] = lost ?? day;
        }
        _ghosts.remove(c);
      }
      _ghosts.removeWhere(
        (c, _) => town.storeys.containsKey(c) || next.spaces.containsKey(c),
      );
      details = next;
      derived.grow(day);
      _harbour = derived.harbour!;
      _moments = derived.moments!;
      _detailsRevision = town.revision;
      _edited.clear();
      if (newPaths > 0 && clock - _pathSoundAt > 1.5) {
        _pathSoundAt = clock;
        sound.play('path', gain: .18);
      }
    }

    _lap('refresh.details');
    final growth = derived?.growth ?? Growth(details, day);
    _lap('refresh.growth');
    nextChange = math.min(nextChange, growth.next);
    final items = <Detail>[], alpha = <int, double>{}, ghostKeys = <int>{};
    for (final d in details.items) {
      if (d.kind == Kind.yard && d.variant == 1 && d.sprite != 'vegetables') {
        continue; // yard animals move: residents.dart draws them
      }
      if (d.kind != Kind.path && d.kind != Kind.bridge) {
        items.add(d);
        continue;
      }
      final cell = d.y * terrain.width + d.x, since = _pathSince[cell]!;
      final space = details.spaces[cell];
      if (space == Kind.promenade || space == Kind.square) continue;
      var shown = d;
      if (d.variant == 1 && day - since < _cobbleDays) {
        // stone bridges and cobbles arrive together.
        shown = Detail(d.kind, d.x, d.y, mask: d.mask);
        nextChange = math.min(nextChange, since + _cobbleDays);
      }
      final a = d.kind == Kind.bridge ? 1.0 : wear(cell);
      if (a < 1) alpha[shown.key] = a;
      items.add(shown);
    }
    _ghosts.removeWhere((_, g) => day - g.$2 >= _grassDays);
    for (final (d, went, from) in _ghosts.values) {
      final step = ((day - went) / _grassDays * 8).floor();
      nextChange = math.min(nextChange, went + (step + 1) / 8 * _grassDays);
      final ghost = Detail(
        Kind.path,
        d.x,
        d.y,
        variant: Detail.fadingPath + d.variant,
        mask: d.mask,
      );
      alpha[ghost.key] = from * (1 - step / 8);
      ghostKeys.add(ghost.key);
      items.add(ghost);
    }
    // paddock animals walk: residents.dart draws them.
    items.addAll(
      growth.items.where((d) => !(d.kind == Kind.yard && d.variant == 1)),
    );

    final shown = {for (final d in items) d.key: d};
    final ghostCells = _ghosts.keys.toSet();
    for (final k in shown.keys) {
      if (!_shown.containsKey(k) && !ghostKeys.contains(k)) _born[k] = clock;
      _dying.remove(k);
    }
    for (final e in _shown.entries) {
      final d = e.value;
      if (shown.containsKey(e.key) || d.variant >= Detail.fadingPath) continue;
      if (d.kind == Kind.path &&
          ghostCells.contains(d.y * terrain.width + d.x)) {
        continue;
      }
      _dying[e.key] = (d, clock);
    }
    _born.removeWhere((k, _) => !shown.containsKey(k));
    _shown = shown;
    _items = items;
    _high = HighLife(details, items);
    _transit = Transit(details);
    _alpha = alpha;
    _lap('refresh.items');
    _nextChange = math.min(
      nextChange,
      residents.sync(details, growth.items, day),
    );
    _lap('refresh.sync');
    _sceneDirty = true;
  }

  /// dev only (?profile=1): milliseconds per frame for each part of
  /// update and render, averaged over [profileFrames] frames.
  void Function(Map<String, double>)? onProfile;
  static const profileFrames = 10;
  final _laps = <String, int>{};
  final _lapWatch = Stopwatch();
  var _lapCount = 0, _runs = 0;
  void _lap(String name) {
    if (onProfile == null) return;
    _laps[name] = (_laps[name] ?? 0) + _lapWatch.elapsedMicroseconds;
    _lapWatch
      ..reset()
      ..start();
  }

  @override
  void update(double dt) {
    if (!_ready) return;
    if (onProfile != null) {
      _lapWatch
        ..reset()
        ..start(); // not the idle time since the last frame
    }
    if (!_groundDone) _finishGround();
    clock += dt;
    if (!timePaused) day += dt * speeds[speedIndex] / secondsPerDay;
    town.now = day;
    _follow();
    _lap('refresh');
    _mix();
    _playMusic();
    _playPastimes();
    _lap('audio');
    final sky = _sky;
    _blown += dt * sky.wind * 1.6;
    residents
      ..transit = _transit
      ..clock = clock
      ..pace = speeds[speedIndex]
      ..wet = sky.rain
      ..fine = (1 - sky.rain - sky.fog - sky.snow - sky.cloud).clamp(0.0, 1.0);
    residents.update(
      timePaused ? 0 : dt * speeds[speedIndex],
      dt / fadeTime,
      day,
    );
    _lap('residents');
    final moving = _moving.length;
    _moving.removeWhere((_, m) => clock - m.start >= m.duration);
    if (_moving.length != moving) _sceneDirty = true;
    final before = _born.length;
    _born.removeWhere((_, t) => clock - t >= fadeTime);
    if (_born.length != before) _sceneDirty = true;
    _dying.removeWhere((_, e) => clock - e.$2 >= fadeTime);
    if (keyPan.length2 > 0) {
      camera += keyPan * (420 * dt / zoom);
      _clamp();
    }
    if ((zoom - _targetZoom).abs() > 1e-4) {
      final anchor = _zoomAnchor ?? screen / 2;
      final before = toWorld(anchor);
      final k = 1 - math.exp(-dt * 14); // ease towards the target
      zoom += (_targetZoom - zoom) * k;
      if ((zoom - _targetZoom).abs() < 1e-3) zoom = _targetZoom;
      camera += before - toWorld(anchor);
      _clamp();
    }
  }

  String get screenshotName {
    final season = Seasons(day);
    final name = Seasons.names[season.index].toLowerCase();
    return 'roag-$seed-$name-day${season.dayOfSeason}.png';
  }

  Future<Uint8List> screenshot() async {
    if (_detailsRevision != town.revision) _refresh();
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)..scale(2);
    _drawWorld(canvas, target: false);
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(
        (screen.x * 2).round(),
        (screen.y * 2).round(),
      );
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw StateError('PNG encoding failed');
        return Uint8List.sublistView(data);
      } finally {
        image.dispose();
      }
    } finally {
      picture.dispose();
    }
  }

  @override
  void render(ui.Canvas canvas) {
    _drawWorld(canvas, target: true);
    if (_ready && !_rendered) {
      _rendered = true;
      onReady?.call();
    }
  }

  void _drawWorld(ui.Canvas canvas, {required bool target}) {
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, screen.x, screen.y),
      ui.Paint()..color = const ui.Color(0xff28507a),
    );
    if (!_ready) return;
    canvas.save();
    canvas.translate(screen.x / 2, screen.y / 2);
    canvas.scale(zoom);
    canvas.translate(-camera.x, -camera.y);
    final season = Seasons(day, landscape);
    final paint = ui.Paint()
      ..filterQuality = ui.FilterQuality.none
      ..colorFilter = season.groundFilter;
    if (onProfile != null) {
      _lapWatch
        ..reset()
        ..start();
    }
    canvas.drawImage(ground, ui.Offset.zero, paint);
    if (_rice case final rice?) {
      canvas.drawImage(
        rice,
        ui.Offset.zero,
        ui.Paint()
          ..filterQuality = ui.FilterQuality.none
          ..colorFilter = riceFilter(season),
      );
    }
    final world = ui.Rect.fromLTWH(
      0,
      0,
      terrain.width * cellPixels * 1.0,
      terrain.height * cellPixels * 1.0,
    );
    final view = ui.Rect.fromCenter(
      center: ui.Offset(camera.x, camera.y),
      width: screen.x / zoom + 24,
      height: screen.y / zoom + 24,
    );
    final light = Daylight(day, landscape);
    final weather = _sky;
    final moment = _moments.at(day, weather);
    final clear = weather.clearLight;
    _weatherArt.shimmer(
      canvas,
      view,
      clock,
      (1 - light.night * .8) * (1 - weather.rain),
    );
    _fields?.glint(
      canvas,
      view,
      season,
      clock,
      (1 - light.night) * (1 - weather.rain) * (1 - weather.cloud),
    );
    _snowWanted = season.snow;
    if (_snowWanted != _snowLevel && !_snowBusy) _paintSnow(_snowWanted);
    final snow = _snow;
    if (snow != null) {
      canvas.drawImageRect(
        snow,
        ui.Rect.fromLTWH(0, 0, snow.width * 1.0, snow.height * 1.0),
        world,
        ui.Paint()..filterQuality = ui.FilterQuality.none,
      );
      if (moment != null && moment.kind == Moment.frost) {
        _weatherArt.frost(canvas, atlas, view, moment, _snowPixels!);
      }
    }
    _drawBloom(canvas, _landMoments.bloom(day, weather));
    final air = clear * _weatherArt.groundStrength(light, season);
    if (air > 0) {
      if (landscape == Landscape.temperate) {
        _weatherArt.mist(canvas, view, clock, air, _harbour.waters);
      } else if (landscape == Landscape.autumnWoodland) {
        if (light.f < .3) _weatherArt.mist(canvas, view, clock, air);
      } else if (landscape == Landscape.mistyMarsh ||
          landscape == Landscape.terracedHills) {
        _weatherArt.mist(canvas, view, clock, air);
      } else if (landscape == Landscape.desert) {
        _weatherArt.heat(canvas, view, clock, air, ground, paint);
      }
    }
    // evening mist gathers on the water by fishing hamlets.
    final dusk =
        clear *
        (1 - (light.f - .8).abs() / .1).clamp(0.0, 1.0) *
        (1 - season.snow);
    if (dusk > 0 && details.fishingWater.isNotEmpty) {
      _weatherArt.mist(
        canvas,
        view,
        clock,
        dusk * .8,
        details.fishingWater,
        true,
      );
    }
    _lap('ground');
    if (season.lookKey != _lookKey) {
      _lookKey = season.lookKey;
      _sceneDirty = true;
    }
    if (_sceneDirty) {
      _scene?.dispose();
      _scene = recordScene(
        cache: _sceneCache,
        town,
        atlas,
        details,
        // fittings of a cell just edited wait for the new layout.
        items: _edited.isEmpty
            ? _items
            : _items.where(
                (d) =>
                    groundLayer(d.kind) ||
                    !_edited.contains(d.y * terrain.width + d.x),
              ),
        hidden: _born.keys.toSet(),
        moving: _moving,
        alpha: _alpha,
        look: PlantLook(season, seed),
        snow: season.snow,
      );
      _sceneDirty = false;
      _lightsAt = -1;
    }
    _lap('scene');
    final sunStep = (day * 24).floor();
    if (sunStep != _sunStep || _shadowsOf != town.revision) {
      _shadows?.dispose();
      _shadows = recordShadows(town, light.sun, _shadowRows);
      _sunStep = sunStep;
      _shadowsOf = town.revision;
    }
    // lit windows change a little at a time; re-record every 1/96 of a day.
    final night = light.night;
    if (night > 0 && (day - _lightsAt).abs() >= 1 / 96) {
      _lights?.dispose();
      _lights = recordLights(_scene!, atlas, terrain, light.f);
      _lightsAt = day;
    }
    if (night > 0) {
      final near = view.inflate(Beacon.reach);
      for (final beacon in _scene!.beacons) {
        if (near.contains(beacon.lamp)) beacon.draw(canvas, clock, night);
      }
    }
    _lap('shadows+lights');
    _drawMirror(canvas, view, clock, night, weather);
    _lap('mirror');
    // sun glitter, strongest at noon and in the afternoon.
    final sun = light.f > .25 && light.f < .62
        ? math.sin((light.f - .25) / .37 * math.pi)
        : 0.0;
    _weatherArt.glitter(
      canvas,
      view,
      clock,
      // single-pixel sparkles vanish when zoomed far out; skip the work.
      zoom < 2 ? 0 : sun * (1 - weather.cloud) * (1 - weather.fog),
      frozen: season.snow >= .5,
    );
    _harbour.draw(
      canvas,
      atlas,
      view,
      _scene!.lit,
      day,
      clock,
      night,
      season.snow,
      fog: _sky.fog,
      beach: residents.beach,
    );
    _lap('water');
    final flat = zoom < 2
        ? _sceneCache.groundImage(
            terrain.width * cellPixels,
            terrain.height * cellPixels,
          )
        : null;
    if (flat != null) {
      canvas.drawImage(flat, ui.Offset.zero, _rowPaint);
    } else {
      canvas.drawPicture(_scene!.base);
    }
    _drawTrails(canvas, season.snow);
    if (_landMoments.pod(day, weather) case final pod?) {
      final lane = _sightLane(2, (i) => terrain.ground[i] == Ground.deep);
      if (lane != null) _harbour.pod(canvas, atlas, view, lane, clock, pod);
    }
    _harbour.wet(canvas, view, _wetness());
    _drawCastles(canvas, view);
    canvas.drawPicture(_shadows!);
    final fest = residents.celebrations?.at(day);
    _lap('base');
    _drawLayers(canvas, _scene!, view, season, night, fest);
    _lap('layers');
    if (fest != null) _drawBunting(canvas, fest);
    _drawFading(canvas, season);
    // weather, in world space over what is on screen. Particles move in real
    // time, so rain neither races at x4 nor hangs in the air when paused.
    final t = clock;
    final flock = moment?.kind == Moment.flock ? moment!.strength : 0.0;
    _weatherArt.hawks(
      canvas,
      atlas,
      view,
      t,
      (1 - night) * (1 - weather.rain) * (1 - weather.snow) * (1 - flock),
    );
    _weatherArt
      ..clouds(canvas, view, t + _blown, weather.cloud)
      ..rain(canvas, view, t, weather.rain)
      ..snowfall(canvas, view, t, weather.snow)
      ..dust(canvas, view, t, weather.dust)
      ..leaves(
        canvas,
        view,
        t,
        weather.rain > 0
            ? 0
            : landscape == Landscape.autumnWoodland
            ? .4 + .6 * season.autumn - .4 * season.winter
            : season.autumn,
      )
      ..fog(canvas, view, t, weather.fog)
      ..wind(
        canvas,
        view,
        t,
        weather.wind,
        season,
        (x, y) =>
            terrain.inside(x, y) &&
            !terrain.at(x, y).water &&
            town.heightAt(x, y) == 0,
      );
    if (air > 0 && landscape == Landscape.autumnWoodland) {
      _weatherArt.sunbeams(canvas, view, t, air);
    }
    if (landscape == Landscape.volcanicIsland) {
      // warm rain steams, and stops with it.
      _weatherArt.rainSteam(canvas, view, t, weather.rain);
    }
    if (_landMoments.bank(day, weather) case final bank?) {
      _weatherArt.fogBank(canvas, view, t, _moments.middle, bank);
    }
    final dim = weather.dim;
    final pink = _landMoments.sunset(day, weather);
    final day0 = ui.Color.lerp(
      light.tint,
      const ui.Color(0xfff0a8bc),
      pink * .5,
    )!;
    final tint = ui.Color.from(
      alpha: 1,
      red: day0.r * dim,
      green: day0.g * dim,
      blue: day0.b * dim,
    );
    if (tint != const ui.Color(0xffffffff)) {
      canvas.drawRect(
        world,
        ui.Paint()
          ..color = tint
          ..blendMode = ui.BlendMode.multiply,
      );
    }
    if (night > 0 && _lights != null) {
      canvas.saveLayer(
        world,
        ui.Paint()
          ..blendMode = ui.BlendMode.plus
          ..color = ui.Color.fromRGBO(0, 0, 0, night),
      );
      // the recorded lights erase the parts hidden behind buildings.
      if (landscape == Landscape.tropicalCoast) {
        _weatherArt.seaGlow(canvas, view.intersect(world), t, clear);
      }
      _weatherArt.nightLights(
        canvas,
        atlas,
        view.intersect(world),
        t,
        clear,
        _scene!.wildLights,
        // about one night in three is a great one for northern lights.
        hash(seed, (day - .5).floor(), 233) % 3 == 0 ? 1 : 0,
      );
      _harbour.lanternLights(canvas, view, clock, season.snow);
      canvas.drawPicture(_lights!);
      if (zoom >= 2) _drawWindowShapes(canvas, view);
      canvas.restore();
      _transitLights(canvas, view, night);
    }
    _weatherArt
      ..ashSunset(canvas, view.intersect(world), t, pink)
      ..wisps(canvas, view, t, _landMoments.wisps(day, weather))
      ..glowingPools(canvas, view, t, _landMoments.pools(day, weather))
      ..mountainGlow(
        canvas,
        view.intersect(world),
        t,
        _landMoments.mountain(day, weather),
      );
    final wild = _scene!.wildLights, middle = _moments.middle;
    _weatherArt
      ..forestGlow(canvas, view, t, _landMoments.forestGlow(day, weather), wild)
      ..crystalChime(
        canvas,
        view,
        middle,
        t,
        _landMoments.chime(day, weather),
        wild,
      )
      ..starShower(canvas, view, t, _landMoments.shower(day, weather));
    if (landscape == Landscape.volcanicIsland) {
      _weatherArt.steam(canvas, view, t, 1 - .45 * night);
    }
    _weatherArt.motes(canvas, atlas, view, t, weather);
    // fireflies glow on clear summer nights.
    final summer = season.weights[1];
    if (night > 0 && summer > 0 && weather.rain == 0) {
      _weatherArt.fireflies(canvas, view, t, night * summer);
    }
    if (fest != null) {
      _daylightNight = night;
      _festivalLights(canvas, view, fest);
    }
    if (fest?.kind == Festival.bonfire) {
      _fireGlow(canvas, _heart(fest!), 30, fest.strength, night);
    }
    for (final o in residents.tables) {
      if (o.lit && o.alpha > 0) {
        _fireGlow(canvas, ui.Offset(o.x, o.y), 24, o.alpha, night);
      }
      if (o.kind == Share.jars && o.alpha > 0) _jarLight(canvas, o, night);
    }
    _weatherArt
      ..rainbow(canvas, _moments.middle, weather.bow * (1 - night))
      ..lightning(canvas, view, t, weather.storm);
    if (moment != null) _weatherArt.overhead(canvas, atlas, view, moment);
    if (_landMoments.swirl(day, weather) case final leaves?) {
      _weatherArt.leafSwirl(canvas, view, _moments.middle, t, leaves);
    }
    if (_landMoments.cranes(day, weather) case final flock?) {
      _weatherArt.craneFlock(canvas, view, _moments.middle, flock);
    }
    if (target) _drawTarget(canvas);
    canvas.restore();
    _lap('weather');
    if (onProfile != null && ++_lapCount == profileFrames) {
      onProfile!({
        for (final e in _laps.entries) e.key: e.value / profileFrames / 1000,
        'zoom': zoom,
        'refreshes': _runs * 1.0,
        for (final e in sceneLaps.entries)
          'scene.${e.key}': e.value / profileFrames / 1000,
        'nextIn': _nextChange.isFinite
            ? (_nextChange - day) * secondsPerDay
            : -1,
      });
      _laps.clear();
      _lapCount = 0;
      _runs = 0;
      sceneLaps.clear();
    }
  }

  // the scene row by row, with people and animals between the rows so they
  // pass behind buildings and trees further south.
  void _drawLayers(
    ui.Canvas canvas,
    SceneLayers scene,
    ui.Rect view,
    Seasons season,
    double night, [
    Celebration? fest,
  ]) {
    _clearDay = (1 - night) * (1 - _sky.rain) * (1 - .7 * _sky.fog);
    // cool grey against daytime snow, pale smoke after dark.
    final smoke = ui.Color.lerp(
      const ui.Color(0x80809199),
      const ui.Color(0x85eee7d5),
      night,
    )!;
    final smokeColor = smoke.withValues(
      alpha: smoke.a * math.max(night, season.winter),
    );
    bool visible(double x, double y) =>
        x >= view.left - 6 &&
        x <= view.right + 6 &&
        y >= view.top &&
        y <= view.bottom + 4;
    final wind = _sky.wind;
    final edits = <int, List<BlockMotion>>{};
    for (final m in _moving.values) {
      (edits[m.y] ??= []).add(m);
    }
    final rows = <int, List<Object>>{}, ups = <int, List<High>>{};
    int row(double y) => ((y - 1) / cellPixels).floor();
    for (final p in residents.people) {
      final x = p.x + p.dx, y = p.y + p.dy;
      if (p.alpha > 0 && visible(x, y)) (rows[row(y)] ??= []).add(p);
    }
    for (final a in residents.animals) {
      if (a.alpha > 0 && visible(a.x, a.y)) (rows[row(a.y)] ??= []).add(a);
    }
    for (final o in residents.tables) {
      if (o.alpha > 0 && visible(o.x + o.drift, o.y)) {
        (rows[row(o.y)] ??= []).add(o);
      }
    }
    for (final b in _booths(fest)) {
      if (visible(b.x, b.y)) (rows[row(b.y)] ??= []).add(b);
    }
    // far out they would be specks, so roofs stay empty.
    if (_high case final high? when zoom >= 1.5) {
      for (final m in high.now(
        clock: clock,
        night: night,
        fair: _sky.rain < .2 && _sky.snow < .2,
        cold: season.winter > .5,
        visible: (x, y) =>
            x >= view.left - 6 &&
            x <= view.right + 6 &&
            y >= view.top - 4 &&
            y <= view.bottom + 14,
      )) {
        (ups[m.row] ??= []).add(m);
      }
    }
    for (final c in _traffic(visible)) {
      (rows[row(c.y)] ??= []).add(c);
    }
    for (final v in _seasonalLife(season, night)) {
      if (visible(v.x, v.y)) (rows[row(v.y)] ??= []).add(v);
    }
    final sites = residents.land;
    if (sites != null) {
      for (final v in landLife(
        terrain: terrain,
        sites: sites,
        season: season,
        sky: _sky,
        night: night,
        clock: clock,
        day: day,
        visible: visible,
      )) {
        (rows[row(v.y)] ??= []).add(v);
      }
    }
    if (_landMoments.herd(day, _sky) case final herd?) {
      final lane = _sightLane(
        1,
        (i) => !terrain.ground[i].water && !town.storeys.containsKey(i),
      );
      if (lane != null) {
        for (final v in reindeer(
          terrain,
          lane,
          clock,
          herd,
          built: town.storeys.containsKey,
        )) {
          if (visible(v.x, v.y)) (rows[row(v.y)] ??= []).add(v);
        }
      }
    }
    for (final v in _fieldLife(season)) {
      if (visible(v.x, v.y)) (rows[row(v.y)] ??= []).add(v);
    }
    if (zoom >= 2) _sceneCache.beginFrame();
    for (var y = 0; y < scene.rows.length; y++) {
      // allow for the tallest tower, stilts and drifting smoke.
      if ((y + 1) * cellPixels < view.top ||
          (y - Town.maxStoreys) * cellPixels > view.bottom + 36) {
        continue;
      }
      final picture = scene.rows[y];
      // zoomed out, a whole row is one image; zoomed in, its buildings are
      // sharper tiles and its plants keep their exact places.
      final baked = picture != null && zoom < 2
          ? _sceneCache.rowImage(y)
          : null;
      if (baked != null) {
        canvas.drawImage(baked.$1, baked.$2, _rowPaint);
      } else if (picture != null) {
        _sceneCache.drawRow(canvas, y, view);
      }
      for (final p in scene.wild[y] ?? const <WildPlace>[]) {
        if (wildBounds(p).overlaps(view)) drawWildMotion(canvas, p, clock);
      }
      for (final m in scene.motion[y] ?? const <LandmarkMotion>[]) {
        if (m.roof.dx >= view.left - 24 && m.roof.dx <= view.right + 12) {
          // sails spin faster in the wind.
          final t = m.kind == Landmark.windmill ? clock + _blown : clock;
          m.draw(canvas, atlas, t, day);
        }
      }
      for (final m in ups[y] ?? const <High>[]) {
        _drawHigh(canvas, m);
      }
      for (final m in edits[y] ?? const <BlockMotion>[]) {
        m.draw(canvas, atlas, town, details.layout, clock, season.snow);
      }
      if (smokeColor.a > 0) {
        for (final tip in scene.chimneys[y] ?? const <ui.Offset>[]) {
          if (tip.dx >= view.left - 12 && tip.dx <= view.right) {
            _weatherArt.smoke(canvas, tip, clock, smokeColor, wind);
          }
        }
      }
      if (fest != null && fest.anchor ~/ terrain.width == y) {
        _drawFeast(canvas, fest);
      }
      final movers = rows[y];
      if (movers == null) {
        if (fest != null) _drawGarlands(canvas, y, fest.strength);
        continue;
      }
      double at(Object m) => switch (m) {
        Person() => m.y + m.dy,
        Animal() => m.y,
        // a blanket lies under everyone; a heap of leaves half hides them.
        Table() => switch (m.kind) {
          Share.picnic ||
          Share.bowls ||
          Share.pebbles ||
          Share.tea ||
          Share.prism ||
          Share.gems ||
          Share.punt ||
          Share.spring => m.y - 9,
          Share.leaves => m.y,
          _ => m.y - 1,
        },
        _Booth() => m.y - .5,
        _Car() => m.y,
        _ => (m as Visitor).y,
      };
      movers.sort((a, b) => at(a).compareTo(at(b)));
      for (final m in movers) {
        switch (m) {
          case Person():
            _drawPerson(canvas, m);
          case Animal():
            _drawAnimal(canvas, m);
          case Table():
            _drawTable(canvas, m);
          case _Booth():
            _drawBooth(canvas, m);
          case _Car():
            m.draw(canvas);
          case Visitor():
            _drawVisitor(canvas, m);
        }
      }
      if (fest != null) _drawGarlands(canvas, y, fest.strength);
    }
    _drawCables(canvas, view, season.snow);
    _drawAloft(canvas, view);
  }

  final _plain = ui.Paint();
  double _daylightNight = 0; // how dark it is, for the festival lights
  double _clearDay = 1; // how much sun there is, for the prism
  final _shadow = ui.Paint()..color = const ui.Color(0x40000000);
  final _outline = SpriteAtlas.outlinePaint(1);
  ui.Paint _outlineFor(double alpha) =>
      alpha == 1 ? _outline : SpriteAtlas.outlinePaint(alpha);

  // people keep their colours, so each colour's paint is made once.
  final _tints = <(ui.Color, ui.BlendMode), ui.Paint>{};
  ui.Paint _tinted(ui.Color tint, double alpha, ui.BlendMode mode) {
    ui.Paint make() => ui.Paint()
      ..filterQuality = ui.FilterQuality.none
      ..colorFilter = ui.ColorFilter.mode(tint.withValues(alpha: alpha), mode);
    return alpha == 1 ? _tints[(tint, mode)] ??= make() : make();
  }

  // a sprite in its own colours, at some strength.
  final _fade = ui.Paint()..filterQuality = ui.FilterQuality.none;
  ui.Paint _faded(double alpha) =>
      _fade..color = ui.Color.fromRGBO(0, 0, 0, alpha);

  void _drawSprite(
    ui.Canvas canvas,
    String name,
    double x,
    double y,
    int facing,
    ui.Paint paint, [
    double outline = 0,
    double size = 12,
    double? width,
  ]) {
    final w = width ?? size;
    final dst = ui.Rect.fromLTWH(x - w / 2, y - size, w, size),
        src = atlas[name];
    if (facing < 0) {
      canvas.save();
      canvas.translate(x * 2, 0);
      canvas.scale(-1, 1);
    }
    if (outline > 0) {
      if (outline == 1 && size == 12 && w == 12) {
        final (sheet, at) = atlas.outline(name);
        canvas.drawImageRect(sheet, at, dst.inflate(1), _rowPaint);
      } else {
        atlas.drawOutline(canvas, src, dst, _outlineFor(outline));
      }
    }
    canvas.drawImageRect(atlas.image, src, dst, paint);
    if (facing < 0) canvas.restore();
  }

  void _drawPerson(ui.Canvas canvas, Person p) {
    // out of the tram's way, then back.
    final aside = _transit?.aside(p.x, p.y, clock) ?? 0;
    final x = (p.x + p.dx).roundToDouble();
    final y = (p.y + p.dy + aside).roundToDouble();
    if (p.sink > 0) {
      // up to the waist in warm water.
      canvas
        ..save()
        ..clipRect(ui.Rect.fromLTWH(x - 12, y - 24, 24, 24))
        ..translate(0, p.sink.roundToDouble());
      _drawFigure(canvas, p, x, y);
      canvas.restore();
      return;
    }
    _drawFigure(canvas, p, x, y);
  }

  void _drawFigure(ui.Canvas canvas, Person p, double x, double y) {
    if (p.child) return _drawChild(canvas, p, x, y);
    final dance =
        p.doing == Doing.celebrate &&
        p.holding == null &&
        (clock * 2.5 + p.home % 7 / 7).floor().isOdd;
    final bob = (p.doing == Doing.walk && (p.stride / 3).floor().isOdd) || dance
        ? -1
        : -p.hop.round();
    final bend =
        p.doing == Doing.sit ||
        p.doing == Doing.bask ||
        (p.table?.sits ?? false) ||
        p.table?.kind == Share.gems && (p.table!.age + p.slot) % 2.6 < 1.4 ||
        ((p.doing == Doing.farm || p.doing == Doing.work) && p.wait % 2 < .55);
    _shadow.color = ui.Color.fromRGBO(0, 0, 0, .25 * p.alpha);
    canvas.drawOval(ui.Rect.fromLTWH(x - 3.5, y - 1.5, 7, 2.5), _shadow);
    final paint = _tinted(p.tint, p.alpha, ui.BlendMode.modulate);
    final held = p.holding, beside = p.beside;
    if (beside != null) _drawBeside(canvas, p, beside, x, y, bend);
    final sprite = p.pitchfork
        ? p.sprite.replaceRange(p.sprite.length - 3, null, '110')
        : held != null && p.item
        ? p.sprite.replaceRange(p.sprite.length - 3, null, '104')
        : p.sprite;
    _drawSprite(
      canvas,
      sprite,
      x,
      y + bob + (bend ? 1 : 0),
      p.facing,
      paint,
      p.alpha,
    );
    if (held != null) {
      final rod = held == 'fishing-rod';
      _drawSprite(
        canvas,
        held,
        x + p.facing * (rod ? 6 : 4),
        y + bob - 2,
        p.facing,
        _faded(p.alpha),
        rod ? 0 : p.alpha,
        rod ? 12 : 8,
      );
      if (p.doing != Doing.walk &&
          (held == 'workshop-lute' || held == 'workshop-harp')) {
        _drawNotes(canvas, p, x, y);
      }
    }
    if (p.umbrella && residents.wet > .25 && p.doing != Doing.share) {
      _drawUmbrella(canvas, p, x, y + bob);
    }
  }

  // an umbrella, up while it rains; drawn in code, as the pack's is folded
  // over on its side.
  void _drawUmbrella(ui.Canvas canvas, Person p, double x, double y) {
    const colours = [
      0xffc8503c,
      0xff3f78a8,
      0xffd9a53c,
      0xff5c8a4c,
      0xff8a5a9c,
    ];
    final a = p.alpha * ((residents.wet - .25) * 5).clamp(0.0, 1.0);
    final pick = hash(p.home, p.slot, 972) % colours.length;
    // fully open, each colour is drawn once and kept.
    if (a == 1) {
      final kept = _umbrellas[pick * 2 + (p.facing > 0 ? 1 : 0)] ??= () {
        final recorder = ui.PictureRecorder();
        _paintUmbrella(ui.Canvas(recorder), colours[pick], 1, p.facing, 0, 0);
        return recorder.endRecording();
      }();
      canvas
        ..save()
        ..translate(x, y)
        ..drawPicture(kept)
        ..restore();
      return;
    }
    _paintUmbrella(canvas, colours[pick], a, p.facing, x, y);
  }

  final _umbrellas = <int, ui.Picture>{};
  void _paintUmbrella(
    ui.Canvas canvas,
    int rgb,
    double a,
    int facing,
    double x,
    double y,
  ) {
    final base = ui.Color(rgb);
    final dark = ui.Paint()..color = ui.Color.fromRGBO(27, 23, 22, .8 * a);
    final cloth = ui.Paint()..color = base.withValues(alpha: a);
    final light = ui.Paint()
      ..color = ui.Color.lerp(
        base,
        const ui.Color(0xffffffff),
        .35,
      )!.withValues(alpha: a);
    void bar(double dx, double dy, double w, double h, ui.Paint c) =>
        canvas.drawRect(ui.Rect.fromLTWH(x + dx, y + dy, w, h), c);
    bar(facing * 4.0, -13, 1, 8, dark); // the handle
    bar(-4, -18, 9, 1, dark);
    bar(-6, -17, 13, 1, dark);
    bar(-7, -16, 15, 3, dark);
    bar(-4, -17, 9, 1, cloth);
    bar(-6, -16, 13, 2, cloth);
    bar(-3, -17, 3, 1, light);
    bar(-5, -16, 3, 1, light);
  }

  // a towel and a parasol on the sand (24b), drawn in code: the pack has
  // neither.
  void _drawParasol(ui.Canvas canvas, Person p, double x, double y) {
    const colours = [
      0xffe0584a,
      0xff3f8fc4,
      0xffe9b23c,
      0xff4fa38a,
      0xffd9709a,
    ];
    final h = hash(p.home, p.slot, 987), c = colours[h % 5];
    final flat = ui.Paint();
    void bar(
      double dx,
      double dy,
      double w,
      double h,
      int rgb, [
      double k = 1,
    ]) => canvas.drawRect(
      ui.Rect.fromLTWH(x + dx, y + dy, w, h),
      flat..color = ui.Color(rgb).withValues(alpha: k * p.alpha),
    );
    const cream = 0xfffff3da, dark = 0xff2c2220;
    // the towel, striped, under them.
    bar(-8, -3, 16, 6, dark, .35);
    bar(-8, -4, 16, 6, colours[(h ~/ 5) % 5]);
    for (var k = -6.0; k < 8; k += 4) {
      bar(k, -4, 2, 6, cream);
    }
    // the parasol, planted beside them; its shade falls on the sand.
    final side = p.facing * 7.0;
    bar(side - 6, 1, 12, 2, dark, .2);
    bar(side, -13, 1, 14, 0xff7a5636);
    const rows = [2.0, 5.0, 7.0, 8.0];
    for (final (j, r) in rows.indexed) {
      bar(side - r, -18.0 + j, r * 2 + 1, 1, dark);
      if (j == 0) continue;
      for (var u = -r + 1; u < r; u++) {
        final stripe = ((u + 20) ~/ 3).isEven;
        bar(side + u, -18.0 + j, 1, 1, stripe ? c : cream);
      }
    }
    bar(side - 7, -14, 15, 1, dark);
    bar(side, -19, 1, 1, cream);
  }

  // sandcastles left on the beach on a warm day; drawn in code.
  void _drawCastles(ui.Canvas canvas, ui.Rect view) {
    final beach = residents.beach;
    if (beach <= 0) return;
    final p = ui.Paint(), w = terrain.width;
    for (final i in residents.castles) {
      final x = i % w * 12.0 - 1, y = (i ~/ w + 1) * 12.0 - 1;
      if (!view.inflate(12).contains(ui.Offset(x, y))) continue;
      void box(double dx, double dy, double bw, double bh, int rgb) =>
          canvas.drawRect(
            ui.Rect.fromLTWH(x + dx, y + dy, bw, bh),
            p..color = ui.Color(rgb).withValues(alpha: beach),
          );
      box(-5, -1, 10, 2, 0x99a9793f);
      box(-4, -4, 8, 4, 0xffb98a4c);
      box(-3, -4, 6, 3, 0xffe2b876);
      for (final dx in const [-4.0, 2.0]) {
        box(dx, -6, 3, 5, 0xffb98a4c);
        box(dx, -6, 2, 4, 0xffecc688);
      }
      box(-1, -2, 2, 2, 0xff8c6334);
      box(0, -9, 1, 5, 0xff7a5636);
      box(1, -9, 3, 2, 0xffe0584a);
    }
  }

  // what a few people share: the tables and the fire are pack sprites; the
  // blanket, the cards and the glow are drawn in code.
  void _drawTable(ui.Canvas canvas, Table o) {
    final x = o.x, y = o.y, a = o.alpha;
    final paint = ui.Paint()
      ..filterQuality = ui.FilterQuality.none
      ..color = ui.Color.fromRGBO(0, 0, 0, a);
    final flat = ui.Paint();
    void bar(double dx, double dy, double w, double h, int rgb) =>
        canvas.drawRect(
          ui.Rect.fromLTWH(x + dx, y + dy, w, h),
          flat..color = ui.Color(rgb).withValues(alpha: a),
        );
    switch (o.kind) {
      case Share.picnic:
        final cloth = o.cell.isEven ? 0xffc9503f : 0xff4a7fb0;
        bar(-10, -8, 20, 12, 0xff2a221e);
        for (var v = 0; v < 5; v++) {
          for (var u = 0; u < 9; u++) {
            bar(
              u * 2 - 9,
              v * 2 - 7,
              2,
              2,
              (u + v).isEven ? cloth : 0xffefe6d2,
            );
          }
        }
        for (final (dx, dy, name) in const [
          (-4.0, 0.0, 'market-basket'),
          (4.0, -1.0, 'workshop-bread'),
          (1.0, 3.0, 'works-grapes'),
        ]) {
          _drawSprite(canvas, name, x + dx, y + dy, 1, paint, a, 6);
        }
      case Share.meal:
        _drawSprite(canvas, 'long-table', x - 6, y + 2, 1, paint, a);
        _drawSprite(canvas, 'long-table', x + 6, y + 2, 1, paint, a);
        bar(-1, -4, 2, 3, 0xff774009); // no outline where they join
        for (final (dx, name) in const [
          (-8.0, 'workshop-bread'),
          (-2.0, 'works-grapes'),
          (3.0, 'workshop-mug'),
          (8.0, 'vegetables'),
        ]) {
          _drawSprite(canvas, name, x + dx, y - 4, 1, paint, 0, 6);
        }
      case Share.cards:
        _drawSprite(canvas, 'garden-table', x, y + 2, 1, paint, a, 10);
        for (final (dx, dy) in const [(-3.0, -5.0), (0.0, -6.0), (2.0, -4.0)]) {
          bar(dx, dy, 2, 2, 0xfff4ecd8);
        }
      case Share.story:
        _drawSprite(canvas, 'campfire', x, y + 1, 1, paint, a, 10);
      default:
        _drawPastime(canvas, o, paint);
    }
  }

  // the small figure out of the pack's family tile, at its own size.
  void _drawChild(ui.Canvas canvas, Person p, double x, double y) {
    final hop = p.doing == Doing.walk && (p.stride / 3).floor().isOdd
        ? 1
        : p.hop.round();
    _shadow.color = ui.Color.fromRGBO(0, 0, 0, .22 * p.alpha);
    canvas.drawOval(ui.Rect.fromLTWH(x - 2.5, y - 1.5, 5, 2), _shadow);
    final tile = atlas['folk-family'];
    final src = ui.Rect.fromLTWH(tile.left + 7, tile.top + 6, 5, 6);
    final dst = ui.Rect.fromLTWH(x - 2.5, y - 6 - hop, 5, 6);
    atlas.drawOutline(canvas, src, dst, _outlineFor(p.alpha));
    canvas.drawImageRect(
      atlas.image,
      src,
      dst,
      _tinted(p.tint, p.alpha, ui.BlendMode.srcIn),
    );
  }

  // two notes drift up from a lute or harp; drawn in code.
  void _drawNotes(ui.Canvas canvas, Person p, double x, double y) {
    for (var k = 0; k < 2; k++) {
      final t = (clock * .45 + k * .5 + p.home % 11 / 11) % 1;
      final paint = ui.Paint()
        ..color = ui.Color.fromRGBO(255, 226, 150, (1 - t) * p.alpha);
      final nx = (x + p.facing * 5 + math.sin(t * 6 + k * 2) * 2)
          .roundToDouble();
      final ny = (y - 12 - t * 10).roundToDouble();
      canvas.drawRect(ui.Rect.fromLTWH(nx, ny, 2, 1), paint); // head
      canvas.drawRect(ui.Rect.fromLTWH(nx + 1, ny - 3, 1, 3), paint); // stem
      canvas.drawRect(ui.Rect.fromLTWH(nx + 2, ny - 3, 1, 1), paint); // flag
    }
  }

  // a set-down prop in front of them: sparks off the anvil, a fire's glow
  // and a glint on the crystal are code-drawn.
  void _drawBeside(
    ui.Canvas canvas,
    Person p,
    String name,
    double x,
    double y,
    bool bend,
  ) {
    if (name == 'beach-parasol') return _drawParasol(canvas, p, x, y);
    final easel = name == 'easel';
    final bx = x + p.facing * (easel ? 10 : 7), a = p.alpha;
    final paint = ui.Paint()
      ..filterQuality = ui.FilterQuality.none
      ..color = ui.Color.fromRGBO(0, 0, 0, a);
    if (name == 'works-hearth') {
      final flicker = .5 + .12 * math.sin(clock * 9 + x);
      canvas.drawCircle(
        ui.Offset(bx, y - 4),
        11,
        ui.Paint()
          ..shader = ui.Gradient.radial(ui.Offset(bx, y - 4), 11, [
            ui.Color.fromRGBO(255, 170, 80, flicker * a),
            const ui.Color(0x00ffaa50),
          ]),
      );
    }
    if (name == 'winter-sparkles') {
      paint.color = ui.Color.fromRGBO(
        0,
        0,
        0,
        a * (.5 + .5 * math.sin(clock * 5 + x)).clamp(0, 1),
      );
    }
    _drawSprite(
      canvas,
      name,
      bx,
      y + 1,
      p.facing,
      paint,
      name == 'winter-sparkles' ? 0 : a,
      easel ? 12 : 8,
    );
    if (easel) {
      // the picture fills in, dab by dab, while they stand there; in code.
      const colours = [0xff5f9e4a, 0xff4f8fb8, 0xffd9785a, 0xffe2b64e];
      final h = hash(p.home, p.slot, x.toInt());
      final n = ((40 - p.wait) / 3).floor().clamp(1, 12);
      for (var k = 0; k < n; k++) {
        final r = hash(h, k);
        _shadow.color = ui.Color(colours[(r >> 6) % 4]).withValues(alpha: a);
        canvas.drawRect(
          ui.Rect.fromLTWH(bx - 3 + k % 4 * 1.5, y - 9 + k ~/ 4, 1.5, 1),
          _shadow,
        );
      }
    }
    if (name == 'workshop-anvil' && bend) {
      // a few sparks as the hammer lands.
      final h = (clock * 6).floor() * 31 + x.toInt();
      _shadow.color = ui.Color.fromRGBO(255, 214, 110, a);
      for (var k = 0; k < 3; k++) {
        final sx = bx + (h >> k) % 7 - 3, sy = y - 8 - (h >> (k + 3)) % 4;
        canvas.drawRect(ui.Rect.fromLTWH(sx, sy, 1, 1), _shadow);
      }
    }
  }

  ui.Offset _heart(Celebration fest) {
    final w = terrain.width;
    return ui.Offset(
      fest.anchor % w * cellPixels + 6.0,
      (fest.anchor ~/ w + 1) * cellPixels - 2.0,
    );
  }

  // daytime reflections, faint and crossed by moving ripples; dimmer at
  // night, in rain and in fog. One image draw, with no layer.
  void _drawMirror(
    ui.Canvas canvas,
    ui.Rect view,
    double clock,
    double night,
    Weather weather,
  ) {
    final mirror = _scene!.mirror;
    final a =
        .32 * (1 - .75 * night) * (1 - .6 * weather.rain) * (1 - weather.fog);
    if (mirror == null || a <= .01) return;
    final at = _scene!.mirrorAt;
    final area = ui.Rect.fromLTWH(
      at.dx,
      at.dy,
      mirror.width * 1.0,
      mirror.height * 1.0,
    );
    if (!area.overlaps(view)) return;
    canvas.drawImage(
      mirror,
      at,
      _mirrorPaint..color = ui.Color.fromRGBO(0, 0, 0, a),
    );
    if (zoom < 2) return; // ripples too fine to see from far out
    _ripple.color = ui.Color.fromRGBO(200, 235, 240, .5 * a);
    for (final r in _scene!.mirrored) {
      if (!r.overlaps(view)) continue;
      for (var k = 0; k < 2; k++) {
        final y = r.top + (clock * 3 + k * 6 + r.left / 7) % r.height;
        final dx = math.sin(clock * 1.7 + k + r.left) * 2;
        canvas.drawRect(
          ui.Rect.fromLTWH(r.left + 2 + dx, y.floorToDouble(), 7, 1),
          _ripple,
        );
      }
    }
  }

  final _mirrorPaint = ui.Paint()..filterQuality = ui.FilterQuality.none;
  final _ripple = ui.Paint();

  // rain soaks the boardwalks; they dry over a tenth of a day.
  double _wetness() {
    if (fixedWeather != null) return fixedWeather!.rain;
    // re-read the weather only every 1/500 of a day.
    if ((day - _wetAt).abs() < .002) return _wet;
    _wetAt = day;
    return _wet = _soak();
  }

  double _wetAt = -1, _wet = 0;

  double _soak() {
    var wet = 0.0;
    for (var k = 0; k < 6; k++) {
      final back = k * .02;
      wet = math.max(
        wet,
        Weather(seed, day - back, landscape).rain * (1 - back / .1),
      );
    }
    return wet;
  }

  // the centrepiece: a bonfire, a laden table or spring flowers. The table
  // top and the glow are code-drawn; the rest are Urizen sprites.
  void _drawFeast(ui.Canvas canvas, Celebration fest) {
    final c = _heart(fest), a = fest.strength;
    final paint = ui.Paint()
      ..filterQuality = ui.FilterQuality.none
      ..color = ui.Color.fromRGBO(0, 0, 0, a);
    switch (fest.kind) {
      case Festival.bonfire:
        _drawSprite(canvas, 'works-logs', c.dx, c.dy + 1, 1, paint, a, 10);
        final lick = 10 + (math.sin(clock * 11) * 1.5).roundToDouble();
        _drawSprite(
          canvas,
          'workshop-flame',
          c.dx,
          c.dy - 2,
          1,
          paint,
          a,
          lick,
        );
      case Festival.harvestFeast:
        _shadow.color = ui.Color.fromRGBO(0, 0, 0, .25 * a);
        canvas.drawRect(ui.Rect.fromLTWH(c.dx - 11, c.dy - 1, 22, 2), _shadow);
        canvas.drawRect(
          ui.Rect.fromLTWH(c.dx - 11, c.dy - 6, 22, 5),
          ui.Paint()..color = ui.Color.fromRGBO(122, 78, 46, a),
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(c.dx - 11, c.dy - 6, 22, 1),
          ui.Paint()..color = ui.Color.fromRGBO(170, 118, 70, a),
        );
        for (final (dx, name) in const [
          (-7.0, 'workshop-bread'),
          (0.0, 'works-grapes'),
          (7.0, 'workshop-mug'),
        ]) {
          _drawSprite(canvas, name, c.dx + dx, c.dy - 5, 1, paint, 0, 6);
        }
      case Festival.blossomFair:
        for (final dx in const [-8.0, 8.0]) {
          _drawSprite(
            canvas,
            'season-flowers',
            c.dx + dx,
            c.dy,
            1,
            paint,
            a,
            8,
          );
        }
        _drawSprite(canvas, 'flower-pot', c.dx, c.dy, 1, paint, a, 8);
      case Festival.musicNight || Festival.harbourNight:
        for (final dx in const [-9.0, 9.0]) {
          _drawSprite(
            canvas,
            'workshop-banner',
            c.dx + dx,
            c.dy,
            1,
            paint,
            a,
            10,
          );
        }
      default:
        _drawLocalFeast(canvas, fest);
    }
  }

  // code-drawn strings of pennants over the gathering, in local colours.
  void _drawBunting(ui.Canvas canvas, Celebration fest) {
    final c = _heart(fest), a = fest.strength;
    final colours = switch (landscape) {
      Landscape.tundra => const [0xffd04848, 0xfff2f2ee, 0xff3a9a9a],
      Landscape.tropicalCoast => const [0xffff6f7f, 0xffffd24a, 0xff2fb3a8],
      Landscape.autumnWoodland => const [0xffd8742c, 0xff8a2f3a, 0xffe8b848],
      Landscape.desert => const [0xffe07a2a, 0xff3a3a8a, 0xffe8c048],
      Landscape.mistyMarsh => const [0xff6a9a5a, 0xffe8d88a, 0xff8a6ab0],
      Landscape.terracedHills => const [0xffd8402c, 0xffffd9a0, 0xff3f7f72],
      Landscape.volcanicIsland => const [0xffe8762c, 0xff4a4450, 0xffffc860],
      Landscape.mushroomForest => const [0xffe8a040, 0xff8a3a7a, 0xff6aa84a],
      Landscape.crystalHighlands => const [0xff40d8e8, 0xff8a6ae0, 0xffe870c8],
      _ => const [0xffd04a3a, 0xffe8c048, 0xff4a7ac0],
    };
    final line = ui.Paint()
      ..color = ui.Color.fromRGBO(60, 44, 36, .8 * a)
      ..strokeWidth = 1;
    final flag = ui.Paint();
    for (final (x0, y0, x1, y1) in const [
      (-30.0, -30.0, 30.0, -30.0),
      (-26.0, -22.0, 26.0, -38.0),
    ]) {
      const n = 9;
      ui.Offset at(double u) => c.translate(
        x0 + (x1 - x0) * u,
        y0 + (y1 - y0) * u + 6 * math.sin(u * math.pi),
      );
      for (var k = 0; k < n; k++) {
        final p = at(k / n), q = at((k + 1) / n);
        canvas.drawLine(p, q, line);
        if (k == 0) continue;
        flag.color = ui.Color(colours[k % 3]).withValues(alpha: a);
        final sway = math.sin(clock * 3 + k) * .8;
        canvas.drawPath(
          ui.Path()
            ..moveTo(p.dx - 1.5, p.dy)
            ..lineTo(p.dx + 1.5, p.dy)
            ..lineTo(p.dx + sway, p.dy + 4)
            ..close(),
          flag,
        );
      }
    }
  }

  // a fire lights the faces around it, most of all after dark.
  void _fireGlow(
    ui.Canvas canvas,
    ui.Offset foot,
    double size,
    double strength,
    double night,
  ) {
    final c = foot.translate(0, -6);
    final r = size + 2 * math.sin(clock * 7);
    canvas.drawCircle(
      c,
      r,
      ui.Paint()
        ..blendMode = ui.BlendMode.plus
        ..shader = ui.Gradient.radial(c, r, [
          ui.Color.fromRGBO(255, 150, 60, (.18 + .3 * night) * strength),
          const ui.Color(0x00ff9640),
        ]),
    );
  }

  // trails worn by feet: speckles of bare earth, denser the more walked,
  // and hidden under lying snow.
  void _drawTrails(ui.Canvas canvas, double snow) {
    final cover = (snow * 4).round();
    if (cover >= 4) return;
    final key = residents.wornVersion * 5 + cover;
    if (key != _trailsKey) {
      _trailsKey = key;
      _trails?.dispose();
      final rec = ui.PictureRecorder(), c = ui.Canvas(rec);
      final w = terrain.width, seed = terrain.seed;
      final paint = ui.Paint()
        ..color = trailColour(terrain.landscape)
            .withValues(alpha: .7 * (1 - cover / 4));
      for (final (i, level) in residents.trails) {
        final x = (i % w) * cellPixels.toDouble(),
            y = (i ~/ w) * cellPixels.toDouble();
        for (var k = 0; k < level * 6; k++) {
          final h = hash(seed, i, 200 + k);
          final px = 2 + h % 8, py = 2 + (h >> 4) % 8;
          c.drawRect(ui.Rect.fromLTWH(x + px, y + py, 2, 1), paint);
        }
      }
      _trails = rec.endRecording();
    }
    canvas.drawPicture(_trails!);
  }

  // the lane a herd or a pod takes: found once a day, so building nearby
  // doesn't move them.
  Lane? _lane;
  int? _laneDay;
  Lane? _sightLane(int half, bool Function(int i) free) {
    if (_laneDay == day.floor()) return _lane;
    _laneDay = day.floor();
    return _lane = openLane(
      terrain,
      _moments.middle,
      free,
      half: half,
      least: 18,
    );
  }

  // desert flowers, painted when they open and dropped when they close.
  ui.Image? _bloom;
  void _drawBloom(ui.Canvas canvas, double amount) {
    if (amount <= 0) {
      _bloom?.dispose();
      _bloom = null;
      return;
    }
    canvas.drawImage(
      _bloom ??= _weatherArt.paintBloom(atlas),
      ui.Offset.zero,
      _faded(amount),
    );
  }

  List<Visitor> _fieldLife(Seasons season) {
    final fields = _fields, land = residents.land;
    if (fields == null || land == null || land.near.isEmpty) return const [];
    // what grows or is built may take a field; the rest stay where they are.
    final key = Object.hash(_detailsRevision, _items.length);
    if (key != _fieldsOf) {
      _fieldsOf = key;
      fields.settle(details, land, _items);
    }
    return fields.life(
      people: residents.people,
      season: season,
      sky: _sky,
      day: day,
      clock: clock,
    );
  }

  List<Visitor> _seasonalLife(Seasons season, double night) => seasonalLife(
    terrain: terrain,
    pond: residents.pond,
    people: residents.people,
    season: season,
    sky: _sky,
    night: night,
    clock: clock,
    day: day,
  );

  void _drawVisitor(ui.Canvas canvas, Visitor v) {
    final x = v.x.roundToDouble(), y = v.y.roundToDouble();
    if (v.snowman != null) return _drawSnowman(canvas, x, y, v);
    if (v.bee) {
      // drawn in code: the pack's bee is lost at this size.
      final p = ui.Paint();
      void dot(double dx, double dy, double w, int rgb) {
        p.color = ui.Color(rgb).withValues(alpha: v.alpha);
        canvas.drawRect(
          ui.Rect.fromLTWH(v.facing > 0 ? x + dx : x - dx - w, y + dy, w, 1),
          p,
        );
      }

      dot(-2, 0, 1, 0xff3a2c1c);
      dot(-1, 0, 1, 0xffffd34d);
      dot(0, 0, 1, 0xff3a2c1c);
      dot(1, 0, 1, 0xffffd34d);
      dot(-1, v.wings ? -1 : -2, 2, 0xffeef8ff);
      return;
    }
    final sprite = v.sprite;
    if (_drawWader(canvas, v, x, y)) return;
    if (sprite != null) {
      if (v.shadow) {
        _shadow.color = ui.Color.fromRGBO(0, 0, 0, .2 * v.alpha);
        final r = v.size * .3;
        canvas.drawOval(ui.Rect.fromLTWH(x - r, y - 1.5, r * 2, 2), _shadow);
      }
      final tint = ui.Color(v.tint).withValues(alpha: v.alpha);
      _drawSprite(
        canvas,
        sprite,
        x,
        y,
        v.facing,
        ui.Paint()
          ..filterQuality = ui.FilterQuality.none
          ..colorFilter = ui.ColorFilter.mode(tint, ui.BlendMode.srcIn),
        v.size > 8 ? v.alpha : 0,
        v.size,
      );
      if (v.antlers) {
        // drawn in code: the pack has no deer with antlers.
        final horn = ui.Paint()..color = ui.Color.fromRGBO(92, 62, 38, v.alpha);
        final hx = v.facing > 0 ? x - 4 : x + 2;
        // a reindeer's spread wide and high (29).
        final branches = landscape == Landscape.tundra
            ? const [
                (0, 0),
                (0, -1),
                (-1, -2),
                (-2, -3),
                (-2, -4),
                (1, -2),
                (2, -3),
                (2, -4),
                (3, -2),
              ]
            : const [(0, 0), (-1, -1), (1, -1), (1, -2)];
        for (final (dx, dy) in branches) {
          canvas.drawRect(
            ui.Rect.fromLTWH(hx + dx * v.facing, y - 13 + dy, 1, 1),
            horn,
          );
        }
      }
      return;
    }
    final skater = v.skater;
    if (skater != null) {
      _shadow.color = ui.Color.fromRGBO(0, 0, 0, .25 * v.alpha);
      canvas.drawOval(ui.Rect.fromLTWH(x - 3.5, y - 1.5, 7, 2.5), _shadow);
      _drawSprite(
        canvas,
        skater.sprite,
        x,
        y + (v.straw && v.wings ? 1 : 0),
        v.facing,
        ui.Paint()
          ..filterQuality = ui.FilterQuality.none
          ..colorFilter = ui.ColorFilter.mode(
            skater.tint.withValues(alpha: v.alpha),
            ui.BlendMode.modulate,
          ),
        v.alpha,
      );
      if (v.straw) {
        // a wide straw hat, drawn in code.
        final low = v.wings ? 1.0 : 0.0;
        _bar(canvas, x - 4, y - 11 + low, 8, 2, 0xff5a4424, v.alpha);
        _bar(canvas, x - 4, y - 11 + low, 8, 1, 0xfff0d890, v.alpha);
        _bar(canvas, x - 2, y - 12 + low, 4, 1, 0xffd9b860, v.alpha);
      }
      return;
    }
    // a dragonfly: a dark body and two pale wings that flicker.
    final body = ui.Paint()
      ..color = ui.Color.fromRGBO(28, 52, 70, .95 * v.alpha);
    canvas.drawRect(
      ui.Rect.fromLTWH(x - (v.facing > 0 ? 2 : 1), y, 4, 1),
      body,
    );
    body.color = ui.Color.fromRGBO(230, 245, 245, .7 * v.alpha);
    canvas.drawRect(
      ui.Rect.fromLTWH(x - 1, y - (v.wings ? 2 : 1), 1, v.wings ? 2 : 1),
      body,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(x + 1, y - (v.wings ? 1 : 2), 1, v.wings ? 1 : 2),
      body,
    );
  }

  // drawn in code: the pack has no snowman.
  void _drawSnowman(ui.Canvas canvas, double x, double y, Visitor v) {
    final p = ui.Paint();
    void box(double dx, double dy, double w, double h, int rgb) {
      p.color = ui.Color(rgb).withValues(alpha: v.alpha);
      final left = v.facing > 0 ? x + dx : x - dx - w;
      canvas.drawRect(ui.Rect.fromLTWH(left, y + dy, w, h), p);
    }

    _shadow.color = ui.Color.fromRGBO(0, 0, 0, .2 * v.alpha);
    canvas.drawOval(ui.Rect.fromLTWH(x - 4, y - 1.5, 8, 2.5), _shadow);
    const edge = 0xff8fa3bb, white = 0xfffbfdff, shade = 0xffcfdbe8;
    // an outline, so it reads against the snow.
    box(-3, -6, 6, 6, edge);
    box(-4, -5, 8, 4, edge);
    box(-3, -10, 6, 5, edge);
    box(-3, -5, 6, 4, white);
    box(-2, -1, 4, 1, shade);
    box(-3, -5, 1, 4, shade);
    box(-2, -10, 4, 4, white);
    box(0, -9, 1, 1, 0xff2b2f3a); // eyes, looking ahead
    box(2, -9, 1, 1, 0xff2b2f3a);
    box(2, -8, 2, 1, 0xfff08a3c); // a carrot nose
    const wool = [0xffc8453c, 0xff3f7fa8, 0xff5a8a42, 0xffd79b34];
    final h = v.snowman!;
    box(-3, -6, 6, 1, wool[h % 4]);
    box(-3, -5, 1, 2, wool[h % 4]);
    if ((h >> 3) % 3 > 0) {
      box(-3, -11, 6, 1, 0xff33303a); // a hat, on most of them
      box(-2, -13, 4, 2, 0xff33303a);
    }
    box(-6, -5, 2, 1, 0xff6b4a30); // stick arms
    box(4, -5, 2, 1, 0xff6b4a30);
  }

  void _drawAnimal(ui.Canvas canvas, Animal a) {
    final x = a.x.roundToDouble();
    var y = a.y.roundToDouble();
    final butterfly = a.kind == Critter.butterfly;
    if (a.kind == Critter.duck) {
      y += math.sin(clock * 2 + x) > .6 ? -1 : 0;
      // in spring some ducks lead a line of ducklings (21b).
      final spring = Seasons(day, landscape).spring;
      final brood = identityHashCode(a);
      if (spring > .5 && brood.isEven && a.alpha > 0) {
        for (var k = 0; k < 2 + brood % 3; k++) {
          final bob = math.sin(clock * 3 + k * 1.7) > .5 ? -1.0 : 0.0;
          _drawSprite(
            canvas,
            'habitat-duck',
            x - a.facing * (6 + 4 * k),
            y + 1 + bob + (k.isOdd ? 1 : 0),
            a.facing,
            ui.Paint()
              ..filterQuality = ui.FilterQuality.none
              ..color = ui.Color.fromRGBO(0, 0, 0, a.alpha * spring),
            a.alpha * spring,
            6,
          );
        }
      }
    }
    if (a.kind != Critter.duck && !butterfly) {
      _shadow.color = ui.Color.fromRGBO(0, 0, 0, .2 * a.alpha);
      canvas.drawOval(ui.Rect.fromLTWH(x - 3, y - 1.5, 6, 2), _shadow);
    }
    if (a.kind == Critter.cart) {
      // the wagon trails behind the horse, on the same shadow.
      // along the road it is on: beside on east-west roads, above or below
      // on north-south ones.
      final (ox, oy) = a.heading < 0 ? (a.facing, 0) : dirs[a.heading];
      final behind = x - ox * 10, back = y - oy * 7;
      _shadow.color = ui.Color.fromRGBO(0, 0, 0, .2 * a.alpha);
      canvas.drawOval(ui.Rect.fromLTWH(behind - 5, back - 1.5, 10, 2), _shadow);
      _drawSprite(
        canvas,
        const ['works-wagon', 'wagon-hay', 'carriage', 'wagon-crates'][a.look %
            4],
        behind,
        back,
        a.facing,
        _faded(a.alpha),
        a.alpha,
      );
    }
    final phase = day * secondsPerDay + a.cell;
    if (butterfly) y -= 5 + (math.sin(phase * 3) * 2).round();
    if (a.kind == Critter.rider &&
        (a.x - a.tx).abs() + (a.y - a.ty).abs() > 1) {
      y -= math.sin(clock * 11) > 0 ? 1 : 0; // a gentle trot
    }
    _drawSprite(
      canvas,
      a.sprite,
      x,
      y - a.hop.round(),
      // these sprites look left on the sheet.
      switch (a.kind) {
        Critter.rabbit || Critter.cart || Critter.rider => -a.facing,
        _ => a.facing,
      },
      butterfly
          ? (ui.Paint()
              ..filterQuality = ui.FilterQuality.none
              ..colorFilter = const ui.ColorFilter.mode(
                ui.Color(0xffffd27b),
                ui.BlendMode.srcIn,
              )
              ..color = ui.Color.fromRGBO(0, 0, 0, a.alpha))
          : _faded(a.alpha),
      a.alpha,
      butterfly
          ? 6
          : a.kind == Critter.crab
          ? 8
          : 12,
      butterfly && math.sin(phase * 15) < 0 ? 2 : null,
    );
    if (a.kind == Critter.cyclist) {
      // the cyclist's own colour, above the wheels.
      final tile = atlas[a.sprite];
      canvas.save();
      if (a.facing < 0) {
        canvas.translate(x * 2, 0);
        canvas.scale(-1, 1);
      }
      canvas.drawImageRect(
        atlas.image,
        ui.Rect.fromLTWH(tile.left, tile.top, 12, 8),
        ui.Rect.fromLTWH(x - 6, y - 12, 12, 8),
        _tinted(highCoats[a.look * 2 % 6], a.alpha, ui.BlendMode.srcIn),
      );
      canvas.restore();
    }
    if (a.kind == Critter.rider) {
      // the rider's own part of the tile, so they stand out from the horse.
      final tile = atlas[a.sprite], right = a.facing > 0;
      canvas.save();
      if (right) {
        canvas.translate(x * 2, 0);
        canvas.scale(-1, 1);
      }
      canvas.drawImageRect(
        atlas.image,
        ui.Rect.fromLTWH(tile.left + 6, tile.top + 1, 4, 6),
        ui.Rect.fromLTWH(x, y - 11, 4, 6),
        ui.Paint()
          ..filterQuality = ui.FilterQuality.none
          ..colorFilter = ui.ColorFilter.mode(
            (identityHashCode(a).isEven
                    ? const ui.Color(0xff5a9ac8)
                    : const ui.Color(0xffeee6d4))
                .withValues(alpha: a.alpha),
            ui.BlendMode.srcIn,
          ),
      );
      canvas.restore();
    }
  }

  // details that just appeared pop up; ones that just went fade away.
  void _drawFading(ui.Canvas canvas, Seasons season) {
    if (_born.isEmpty && _dying.isEmpty) return;
    final look = PlantLook(season, seed);
    void draw(Detail d, double alpha, double scale) {
      final ax = d.x * cellPixels + 6.0, ay = (d.y + 1) * cellPixels * 1.0;
      canvas.save();
      canvas.translate(ax, ay);
      canvas.scale(scale);
      canvas.translate(-ax, -ay);
      canvas.saveLayer(
        ui.Rect.fromLTWH(ax - 30, ay - 100, 60, 112),
        ui.Paint()..color = ui.Color.fromRGBO(0, 0, 0, alpha.clamp(0, 1)),
      );
      drawDetail(canvas, atlas, town, d, look);
      canvas.restore();
      canvas.restore();
    }

    for (final e in _born.entries) {
      final d = _shown[e.key];
      if (d == null) continue;
      final p = ((clock - e.value) / fadeTime).clamp(0.0, 1.0);
      // ease out with a little overshoot.
      final q = p - 1, back = 1 + 2.2 * q * q * q + 1.2 * q * q;
      draw(d, p * 2 * (_alpha[e.key] ?? 1), .4 + .6 * back);
    }
    for (final (d, t) in _dying.values) {
      draw(d, 1 - (clock - t) / fadeTime, 1);
    }
  }

  // a faint outline on the roof or ground cell under the pointer.
  void _drawTarget(ui.Canvas canvas) {
    final s = hover;
    if (s == null) return;
    final w = toWorld(s), hit = town.pick(w.x, w.y);
    if (hit == null || (hit.level == 0 && !town.buildable(hit.x, hit.y))) {
      return;
    }
    const c = cellPixels * 1.0;
    final top =
        (hit.y - hit.level) * c - (hit.level > 0 ? town.lift(hit.x, hit.y) : 0);
    canvas.drawRect(
      ui.Rect.fromLTWH(hit.x * c + .5, top + .5, c - 1, c - 1),
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const ui.Color(0x99fff6dc),
    );
  }
}

/// a new layout and what follows from it, worked out ahead in two parts.
class _Derived {
  _Derived(this.town) : revision = town.revision, details = Details(town);
  final Town town;
  final int revision;
  final Details details;
  Harbour? harbour;
  Moments? moments;
  Growth? growth;

  void grow(double day) {
    if (growth != null) return;
    harbour = Harbour(details);
    moments = Moments(details);
    growth = Growth(details, day);
  }
}

typedef _Change = ({
  int cell,
  int before,
  double? builtBefore,
  int after,
  double? builtAfter,
});
