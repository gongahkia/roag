import 'dart:ui';

import 'climate.dart';
import 'model.dart';

// Keep separate pictures on either side of a building and at each actor depth.
class CanopyRows {
  List<Cell> _objects = const [];
  Season? _season;
  final _rows = <int, (int, Picture)>{};

  // A camera move or a new landscape supplies a new list in draw order.
  void prepare(List<Cell> objects, Season season) {
    if (identical(_objects, objects) && _season == season) return;
    clear();
    _objects = objects;
    _season = season;
  }

  // Start at a visible tree and return the last tree drawn at this depth.
  int draw(
    Canvas canvas,
    Landscape scene,
    int first,
    void Function(Canvas, Cell) tree,
  ) {
    var row = _rows[first];
    if (row == null) {
      final recorder = PictureRecorder(), layer = Canvas(recorder);
      var last = first;
      tree(layer, _objects[first]);
      while (last + 1 < _objects.length) {
        final next = _objects[last + 1];
        if (next.y != _objects[first].y) break;
        final lot = scene.at(next);
        if (lot.cottage != null || lot.place != null) break;
        tree(layer, next);
        last++;
      }
      row = _rows[first] = (last, recorder.endRecording());
    }
    canvas.drawPicture(row.$2);
    return row.$1;
  }

  void clear() {
    for (final (_, picture) in _rows.values) {
      picture.dispose();
    }
    _rows.clear();
    _objects = const [];
    _season = null;
  }
}
