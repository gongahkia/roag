// Writes raw RGBA terrain and its props for a seed: dart run tool/preview_terrain.dart SEED OUT
import 'dart:convert';
import 'dart:io';

import 'package:roag/terrain.dart';
import 'package:roag/terrain_image.dart';

void main(List<String> args) {
  final seed = int.parse(args[0]), out = args[1];
  final watch = Stopwatch()..start();
  final t = Terrain(seed);
  final gen = watch.elapsedMilliseconds;
  final masks = parseMasks(
    File('assets/sprites/atlas.json').readAsStringSync(),
  );
  final rgba = paintTerrain(t, masks);
  File('$out.rgba').writeAsBytesSync(rgba);
  File('$out.json').writeAsStringSync(
    jsonEncode({
      'w': t.width * cellPixels,
      'h': t.height * cellPixels,
      'props': [
        for (final p in t.props) [p.x, p.y, p.sprite, p.dx, p.dy],
      ],
      'counts': {for (final g in Ground.values) g.name: t.count(g)},
      'coastal': t.coastal,
      'ms': [gen, watch.elapsedMilliseconds - gen],
    }),
  );
}
