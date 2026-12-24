part of 'game.dart';

/// one car of the train, or the tram: something that takes its place among the
/// people on its row (34).
class _Car {
  const _Car(this.x, this.y, this.draw);
  final double x, y;
  final void Function(ui.Canvas) draw;
}

// the railway, trams and cable cars (34). Where they are follows from the
// clock; only what is in view is drawn.
extension on RoagGame {
  Iterable<_Car> _traffic(bool Function(double x, double y) visible) sync* {
    final transit = _transit;
    if (transit == null) return;
    if (transit.railway case final line?) {
      final run = transit.train(clock);
      for (var k = 0; k < Transit.cars; k++) {
        // the engine leads whichever way it is going.
        final behind = (k + .5) * Transit.coach;
        final p = line.at(
          run.back
              ? run.at + behind
              : run.at + Transit.cars * Transit.coach - behind,
        );
        if (!visible(p.x, p.y)) continue;
        final way = run.back ? (x: p.x, y: p.y, dx: -p.dx, dy: -p.dy) : p;
        yield _Car(p.x, p.y + 3, (canvas) {
          drawCoach(canvas, atlas, landscape, k, way);
          if (k == 0 && run.moving) drawSteam(canvas, p.x, p.y, clock);
        });
      }
    }
    if (transit.tram case final line?) {
      final run = transit.tramAt(clock), start = line.at(0);
      final x = start.x + run.at;
      if (visible(x, start.y) || visible(x + Transit.tramLong, start.y)) {
        yield _Car(
          x + Transit.tramLong / 2,
          start.y + 2,
          (canvas) => drawTram(canvas, landscape, x, start.y, run.moving),
        );
      }
    }
  }

  void _drawCables(ui.Canvas canvas, ui.Rect view, double snow) {
    final transit = _transit;
    if (transit == null) return;
    for (final (k, c) in transit.cables.indexed) {
      final box = ui.Rect.fromLTRB(
        c.x0,
        math.min(c.y0, c.y1),
        c.x1,
        math.max(c.y0, c.y1),
      ).inflate(24);
      if (!box.overlaps(view)) continue;
      drawCable(canvas, landscape, c, transit.cabins(k, clock), clock, snow);
    }
  }

  // lamplight around whatever is running after dark.
  void _transitLights(ui.Canvas canvas, ui.Rect view, double night) {
    final transit = _transit;
    if (transit == null || night <= .1) return;
    final near = view.inflate(14);
    void glow(double x, double y) {
      if (near.contains(ui.Offset(x, y))) drawTransitGlow(canvas, x, y, night);
    }

    if (transit.railway case final line?) {
      final run = transit.train(clock);
      for (var k = 0; k < Transit.cars; k += 2) {
        final p = line.at(run.at + (k + .5) * Transit.coach);
        glow(p.x, p.y - 4);
      }
    }
    if (transit.tram case final line?) {
      final start = line.at(0), x = start.x + transit.tramAt(clock).at;
      glow(x + 6, start.y - 5);
      glow(x + 18, start.y - 5);
    }
    for (final (k, c) in transit.cables.indexed) {
      final (a, b) = transit.cabins(k, clock);
      for (final u in [a, b]) {
        glow(
          c.x0 + (c.x1 - c.x0) * u,
          c.y0 + (c.y1 - c.y0) * u + sag(c, u) + 8,
        );
      }
    }
  }
}
