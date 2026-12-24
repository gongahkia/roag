part of 'game.dart';

const highCoats = [
  ui.Color(0xffd06a5a),
  ui.Color(0xff5a82c0),
  ui.Color(0xff6aa85a),
  ui.Color(0xffe0aa4a),
  ui.Color(0xffeee6d4),
  ui.Color(0xff4a9a9a),
];

// people, birds and cats up high (33).
extension on RoagGame {
  // body, wing, and how big: pigeons, crows, gulls, parrots, bats and so on.
  (ui.Color, ui.Color) get _plumage => switch (landscape) {
    Landscape.temperate => (
      const ui.Color(0xffb9bfca),
      const ui.Color(0xff7d8596),
    ),
    Landscape.tundra => (
      const ui.Color(0xfff5f8fb),
      const ui.Color(0xffa9bccb),
    ),
    Landscape.desert => (
      const ui.Color(0xfff1e2c4),
      const ui.Color(0xffb98d63),
    ),
    Landscape.mushroomForest => (
      const ui.Color(0xff5b4660),
      const ui.Color(0xff3d2f45),
    ),
    Landscape.crystalHighlands => (
      const ui.Color(0xffb8e9f5),
      const ui.Color(0xff7f8fd6),
    ),
    Landscape.autumnWoodland => (
      const ui.Color(0xff3c3a44),
      const ui.Color(0xff25242c),
    ),
    Landscape.tropicalCoast => (
      const ui.Color(0xfff8f7f0),
      const ui.Color(0xffa7b3bd),
    ),
    Landscape.mistyMarsh => (
      const ui.Color(0xff8f9aa3),
      const ui.Color(0xff5c6771),
    ),
    Landscape.terracedHills => (
      const ui.Color(0xff7a5a45),
      const ui.Color(0xff533b30),
    ),
    Landscape.volcanicIsland => (
      const ui.Color(0xffe2503c),
      const ui.Color(0xff3d9ad0),
    ),
  };

  ui.Image _bakeBirds() {
    final (body, wing) = _plumage;
    final recorder = ui.PictureRecorder(), canvas = ui.Canvas(recorder);
    void box(int pose, double dx, double dy, double w, double h, ui.Color c) =>
        canvas.drawRect(
          ui.Rect.fromLTWH(pose * 8 + 4 + dx, 4 + dy, w, h),
          ui.Paint()..color = c,
        );
    for (final pose in const [0, 1]) {
      final dy = pose == 0 ? -2.0 : 0.0;
      box(pose, -1, -1, 3, 1, body);
      box(pose, -3, dy, 2, 1, wing);
      box(pose, 2, dy, 2, 1, wing);
    }
    box(2, -1, -3, 4, 3, const ui.Color(0x9929252a));
    box(2, -1, -2, 3, 2, body);
    box(2, -1, -2, 1, 1, wing);
    box(2, 1, -3, 1, 1, body);
    box(2, 2, -2, 1, 1, const ui.Color(0xffe58a3c));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(24, 6);
    picture.dispose();
    return image;
  }

  void _drawHigh(ui.Canvas canvas, High m) {
    final x = m.x.roundToDouble(), y = m.y.roundToDouble();
    switch (m.kind) {
      case HighKind.bird:
        // three poses facing right, each eight pixels wide: wings up, wings
        // down, and sitting.
        final pose = !m.flying ? 2 : (m.flap ? 0 : 1);
        final sheet = _birds[landscape] ??= _bakeBirds();
        final src = ui.Rect.fromLTWH(pose * 8, 0, 8, 6);
        if (m.facing > 0) {
          canvas.drawImageRect(
            sheet,
            src,
            ui.Rect.fromLTWH(x - 4, y - 4, 8, 6),
            _rowPaint,
          );
        } else {
          canvas
            ..save()
            ..translate(x, y)
            ..scale(-1, 1)
            ..drawImageRect(
              sheet,
              src,
              const ui.Rect.fromLTWH(-4, -4, 8, 6),
              _rowPaint,
            )
            ..restore();
        }
      case HighKind.cat:
        _drawSprite(
          canvas,
          'cat',
          x,
          y - (m.flap ? 1 : 0),
          m.facing,
          _tinted(
            const [
              ui.Color(0xffe8a25a),
              ui.Color(0xfff2ece0),
              ui.Color(0xff77727c),
            ][m.look % 3],
            m.alpha,
            ui.BlendMode.modulate,
          ),
          m.alpha,
          9,
        );
      case HighKind.balcony || HighKind.terrace || HighKind.walkway:
        final h = hash(m.look, m.row, 1350);
        // the rail in front hides them from the knees down.
        canvas
          ..save()
          ..clipRect(ui.Rect.fromLTWH(x - 9, y - 16, 18, 12));
        _drawSprite(
          canvas,
          'folk-r0${h % 2}-c104',
          x,
          y - (m.flap ? 1 : 0) + (m.kind == HighKind.terrace ? 1 : 0),
          m.facing,
          _tinted(
            highCoats[(h >> 3) % highCoats.length],
            m.alpha,
            ui.BlendMode.modulate,
          ),
          m.alpha,
        );
        canvas.restore();
    }
  }

  // a shape passing behind a lit window now and then. It takes away some of the
  // light, so nothing shows where a building in front hides the window.
  void _drawWindowShapes(ui.Canvas canvas, ui.Rect view) {
    final f = day - day.floorToDouble(), near = view.inflate(4);
    var shown = 0;
    for (final w in _scene!.windows) {
      final u = windowShape(seed, w.key, clock);
      if (u == null || !near.overlaps(w.tile)) continue;
      if (!Daylight.windowLit(seed, w.key, f)) continue;
      final pane = w.tile.deflate(3);
      canvas
        ..save()
        ..clipRect(pane);
      final x = (pane.left - 3 + u * (pane.width + 3)).roundToDouble();
      canvas
        ..drawRect(ui.Rect.fromLTWH(x, pane.top + 1, 2, 2), _dimmed)
        ..drawRect(ui.Rect.fromLTWH(x - .5, pane.top + 3, 3, 5), _dimmed)
        ..restore();
      if (++shown == 10) break;
    }
  }
}

final _dimmed = ui.Paint()
  ..color = const ui.Color(0xb3000000)
  ..blendMode = ui.BlendMode.dstOut;

final _birds = <Landscape, ui.Image>{};
