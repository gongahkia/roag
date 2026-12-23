part of 'weather.dart';

enum Moment { petals, balloons, flock, frost, lanterns, stars }

typedef MomentFrame = ({
  Moment kind,
  int key,
  double phase,
  double strength,
  Offset centre,
});

/// The town supplies launch sites. Only the seed and saved day set the timing.
class Moments {
  Moments(Details details)
    : seed = details.town.terrain.seed,
      land = details.town.terrain.landscape {
    final t = details.town.terrain;
    Offset centre(int i) =>
        Offset(i % t.width * 12.0 + 6, i ~/ t.width * 12.0 + 6);
    final blocks = details.town.storeys;
    _centre = blocks.isEmpty
        ? Offset(t.width * 6.0, t.height * 6.0)
        : centre(blocks.keys.first);
    middle = blocks.isEmpty
        ? _centre
        : blocks.keys.fold(Offset.zero, (a, i) => a + centre(i)) /
              blocks.length.toDouble();
    for (final d in details.items) {
      if (d.kind == Kind.fountain ||
          d.kind == Kind.stall ||
          (d.kind == Kind.park && d.mask == 9)) {
        final p = centre(t.index(d.x, d.y));
        if (d.kind == Kind.fountain) _lanterns.add(p);
        _balloons.add(p);
      }
    }
    _lanterns.addAll((details.docks.keys.toList()..sort()).map(centre));
  }

  final int seed;
  final Landscape land;
  late final Offset _centre;

  /// the middle of the town, or of the map before there is one.
  late final Offset middle;

  /// the whole day in a season whose evening has the lanterns.
  static int lanternDay(int seed, int season) {
    final h = hash(seed, season, 206);
    for (var k = 0; k < 5; k++) {
      final slot = ((season == 0 ? 0 : h % 5) + (h.isEven ? 2 : 3) * k) % 5;
      if (slot == 2) return season * 5 + k;
    }
    return season * 5; // the stride visits every slot, so never reached
  }

  /// a wet lantern evening moves the season's celebration to the next day.
  static int festivalDay(int seed, int season, Landscape land) {
    final day = lanternDay(seed, season);
    final sky = Weather(seed, day + .75, land);
    return sky.rain + sky.fog + sky.snow >= .5 ? day + 1 : day;
  }

  final _lanterns = <Offset>[], _balloons = <Offset>[];

  MomentFrame? at(double day, Weather sky) {
    final whole = day.floor(), f = day - whole;
    final season = whole ~/ Seasons.length;
    final h = hash(seed, season, 206);
    // stride by two or three through five slots, visiting each once per season.
    final slot =
        ((season == 0 ? 0 : h % 5) + (h.isEven ? 2 : 3) * (whole % 5)) % 5;
    // the lanterns follow a celebration moved by the weather.
    final before = (whole - 1) ~/ 5;
    final moved =
        whole > 0 &&
        festivalDay(seed, before, land) == whole &&
        lanternDay(seed, before) != whole &&
        f >= .6;
    if (slot == 4 && !moved) return null;
    final kind = moved
        ? Moment.lanterns
        : switch (slot) {
            2 => Moment.lanterns,
            3 => Moment.stars,
            _ => const [
              Moment.petals,
              Moment.balloons,
              Moment.flock,
              Moment.frost,
            ][season % 4],
          };
    final jitter = hash01(seed, whole, 207);
    final (start, duration) = switch (kind) {
      Moment.lanterns => (.70 + .04 * jitter, .13),
      Moment.stars => (.85 + .075 * jitter, .06),
      _ => (.21 + .16 * jitter, .12),
    };
    final phase = (f - start) / duration;
    if (phase <= 0 || phase >= 1) return null;
    var strength =
        1 - sky.rain - sky.fog - sky.snow - sky.dust - sky.spores - sky.glints;
    if (kind == Moment.stars) strength *= (1 - sky.cloud / .7).clamp(0, 1);
    if (strength <= 0) return null;
    final key = hash(seed, whole, 208);
    final sites = switch (kind) {
      Moment.balloons => _balloons,
      Moment.lanterns => _lanterns,
      _ => null,
    };
    if (sites != null && sites.isEmpty) return null;
    return (
      kind: kind,
      key: key,
      phase: phase,
      strength: strength * math.min(1.0, math.min(phase, 1 - phase) * 6),
      centre: sites == null ? _centre : sites[key % sites.length],
    );
  }
}

extension MomentArt on WeatherArt {
  // draw below paths, boats and buildings. Sample the actual painted ice and
  // snow, since the shore is warped and even deep snow leaves patches bare.
  void frost(
    Canvas canvas,
    SpriteAtlas atlas,
    Rect view,
    MomentFrame m,
    List<int> rgba,
  ) {
    const scale = cellPixels ~/ snowRes;
    final width = terrain.width * snowRes;
    for (final (tx, ty, x, y) in _tiles(view, 42)) {
      final h = _h(tx, ty, m.key);
      final pulse = (m.phase * 4 + h % 100 / 100) % 1;
      if (pulse >= .25) continue;
      final px = x + (h >> 8) % 42, py = y + (h >> 16) % 42;
      if (px < 0 ||
          py < 0 ||
          px >= terrain.width * cellPixels ||
          py >= terrain.height * cellPixels) {
        continue;
      }
      final i = py ~/ scale * width + px ~/ scale;
      if (rgba[i * 4 + 3] == 0) continue;
      final alpha = math.sin(pulse * 4 * math.pi) * m.strength;
      final size = 4.0 + (alpha * 6).round();
      final dst = Rect.fromCenter(
        center: Offset(px, py),
        width: size,
        height: size,
      );
      _tile(
        canvas,
        atlas,
        'winter-sparkles',
        dst.shift(const Offset(0, 1)),
        0xff609ad1,
        alpha * .65,
      );
      _tile(canvas, atlas, 'winter-sparkles', dst, 0xffffffff, alpha);
    }
  }

  void overhead(Canvas canvas, SpriteAtlas atlas, Rect view, MomentFrame m) {
    final p = m.phase, origin = m.centre;
    switch (m.kind) {
      case Moment.petals:
        final drift = 200 * p;
        for (final (tx, ty, x, y) in _tiles(
          view.inflate(24).translate(-drift, 0),
          64,
        )) {
          final h = _h(tx, ty, m.key);
          final sway = p * 15 + h % 17;
          for (var k = 0; k < 4; k++) {
            final dx =
                x + drift + (h >> 8) % 56 + k * 8 + math.sin(sway + k) * 4;
            final dy = y + (h >> 16) % 48 + math.sin(sway * .7 + k) * 9 + k * 3;
            final width = math.cos(sway * 2 + k) > 0 ? 2.0 : 1.0;
            _momentPaint.color = Color.fromRGBO(
              255,
              k.isOdd ? 181 : 224,
              220,
              .88 * m.strength,
            );
            canvas.drawRect(
              Rect.fromLTWH(dx.roundToDouble(), dy.roundToDouble(), width, 1),
              _momentPaint,
            );
          }
        }
      case Moment.flock:
        final lead = origin + Offset(350 - 700 * p, -35 + 36 * math.sin(5 * p));
        for (var k = -3; k <= 3; k++) {
          final beat = math.sin(p * 72 + k * 1.4);
          final c = lead + Offset(k.abs() * 14.0, k * 10.0 + beat * 2);
          final rect = Rect.fromCenter(
            center: c,
            width: 10,
            height: beat > 0 ? 8 : 5,
          );
          _tile(canvas, atlas, 'wild-hawk', rect, 0xff313846, m.strength * .9);
        }
      case Moment.balloons || Moment.lanterns:
        final lit = m.kind == Moment.lanterns;
        final count = lit ? 5 : 3;
        for (var k = 0; k < count; k++) {
          final u = (p - k * .075) / (1 - (count - 1) * .075);
          if (u <= 0 || u >= 1) continue;
          final h = _h(k, 0, m.key);
          final x = origin.dx + u * (20 + h % 43) + math.sin(u * 8 + k) * 6;
          final y = origin.dy - 8 - u * (78 + (h >> 8) % 30);
          final c = Offset(x.roundToDouble(), y.roundToDouble());
          final alpha = m.strength * math.min(1.0, math.min(u, 1 - u) * 6);
          if (lit) {
            _glow(canvas, c, 12, 0xffffa134, alpha * .65);
            canvas.drawRect(
              Rect.fromCenter(center: c, width: 4, height: 5),
              _momentPaint..color = Color.fromRGBO(255, 163, 64, alpha),
            );
            _tile(
              canvas,
              atlas,
              'reading-lantern',
              Rect.fromCenter(center: c, width: 8, height: 10),
              0xffffedaf,
              alpha,
            );
          } else {
            const colors = [0xffef705d, 0xff75c9ed, 0xffffcc59];
            final dst = Rect.fromCenter(center: c, width: 12, height: 12);
            _tile(
              canvas,
              atlas,
              'village-balloons',
              dst.shift(const Offset(0, 1)),
              0xff412837,
              alpha * .8,
            );
            _tile(canvas, atlas, 'village-balloons', dst, colors[k], alpha);
          }
        }
      case Moment.stars:
        for (var k = 0; k < 3; k++) {
          final u = (p - k * .30) / .40;
          if (u <= 0 || u >= 1) continue;
          final h = _h(k, 1, m.key);
          final head =
              origin +
              Offset(h % 130 - 162 + 218 * u, -89 + (h >> 8) % 72 + 58 * u);
          final alpha = m.strength * math.sin(u * math.pi);
          for (var j = 0; j < 26; j++) {
            final c = head - Offset(j * 1.0, j * .266);
            _momentPaint.color = Color.fromRGBO(
              189,
              222,
              255,
              alpha * (1 - j / 26),
            );
            canvas.drawRect(
              Rect.fromLTWH(c.dx.roundToDouble(), c.dy.roundToDouble(), 1, 1),
              _momentPaint,
            );
          }
          _glow(canvas, head, 7, 0xff99d9ff, alpha);
          canvas.drawRect(
            Rect.fromCenter(center: head, width: 2, height: 2),
            _momentPaint..color = Color.fromRGBO(255, 251, 217, alpha),
          );
        }
      case Moment.frost:
        break;
    }
  }

  void _tile(
    Canvas canvas,
    SpriteAtlas atlas,
    String name,
    Rect dst,
    int rgb,
    double alpha,
  ) {
    _momentPaint
      ..color = const Color(0xffffffff)
      ..colorFilter = ColorFilter.mode(
        Color(rgb).withValues(alpha: alpha),
        BlendMode.srcIn,
      );
    atlas.draw(canvas, name, dst, paint: _momentPaint);
    _momentPaint.colorFilter = null;
  }

  void _glow(Canvas canvas, Offset c, double radius, int rgb, double alpha) {
    _momentPaint
      ..color = const Color(0xffffffff)
      ..shader = Gradient.radial(c, radius, [
        Color(rgb).withValues(alpha: alpha),
        Color(rgb).withValues(alpha: 0),
      ]);
    canvas.drawCircle(c, radius, _momentPaint);
    _momentPaint.shader = null;
  }
}
