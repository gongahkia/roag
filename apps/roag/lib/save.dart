import 'dart:convert';

import 'details.dart';
import 'terrain.dart';
import 'town.dart';

typedef FadingPath = (Detail, double, double);

class WorldSave {
  WorldSave(
    this.day,
    this.speed,
    this.paused,
    this.blocks,
    this.paths,
    this.fading, {
    this.name,
    this.landscape = Landscape.temperate,
    this.lanes = const {},
  });

  final String? name;
  final Landscape landscape;

  // every save before 10b used the original generator, even named towns.
  static Landscape landscapeOf(Map<String, dynamic> data) =>
      data.containsKey('landscape')
      ? Landscape.values.byName(data['landscape'] as String)
      : Landscape.temperate;

  final double day;
  final int speed;
  final bool paused;
  final Map<int, (int, double)> blocks;
  final Map<int, double> paths;
  final Map<int, FadingPath> fading;
  final Set<int> lanes; // worn trails that became lanes (since 20c)

  String encode() => jsonEncode({
    if (name != null) 'name': name,
    'landscape': landscape.name,
    'day': day,
    'speed': speed,
    'paused': paused,
    'blocks': [
      for (final e in blocks.entries) [e.key, e.value.$1, e.value.$2],
    ],
    'paths': [
      for (final e in paths.entries) [e.key, e.value],
    ],
    'fading': [
      for (final e in fading.entries)
        [e.key, e.value.$1.mask, e.value.$1.variant, e.value.$2, e.value.$3],
    ],
    if (lanes.isNotEmpty) 'lanes': (lanes.toList()..sort()),
  });

  // validate the complete snapshot before applying any edits.
  factory WorldSave.decode(String raw, Town town, int speedCount) =>
      WorldSave.fromMap(
        jsonDecode(raw) as Map<String, dynamic>,
        town,
        speedCount,
      );

  factory WorldSave.fromMap(
    Map<String, dynamic> data,
    Town town,
    int speedCount,
  ) {
    final landscape = landscapeOf(data);
    if (town.terrain.landscape != landscape) throw const FormatException();
    final w = town.terrain.width;
    int index(dynamic value, int limit) {
      if (value is! int || value < 0 || value >= limit) {
        throw const FormatException();
      }
      return value;
    }

    int cell(dynamic value) => index(value, w * town.terrain.height);
    double number(dynamic value, double max) {
      if (value is! num || !value.isFinite || value < 0 || value > max) {
        throw const FormatException();
      }
      return value.toDouble();
    }

    final day = number(data['day'], double.maxFinite);
    final blocks = <int, (int, double)>{};
    for (final row in data['blocks'] as List) {
      final i = cell(row[0]), height = index(row[1], Town.maxStoreys + 1);
      if (height == 0 || !town.buildable(i % w, i ~/ w)) {
        throw const FormatException();
      }
      blocks[i] = (height, number(row[2], day));
    }
    final paths = <int, double>{
      for (final row in data['paths'] as List)
        cell(row[0]): number(row[1], day),
    };
    final fading = <int, FadingPath>{};
    for (final row in data['fading'] as List) {
      final i = cell(row[0]);
      fading[i] = (
        Detail(
          Kind.path,
          i % w,
          i ~/ w,
          mask: index(row[1], 256),
          variant: index(row[2], 2),
        ),
        number(row[3], day),
        number(row[4], 1),
      );
    }
    final lanes = <int>{
      for (final c in (data['lanes'] as List?) ?? const []) cell(c),
    };
    if (lanes.any((i) => town.terrain.ground[i].water)) {
      throw const FormatException();
    }
    return WorldSave(
      day,
      index(data['speed'], speedCount),
      data['paused'] as bool,
      blocks,
      paths,
      fading,
      name: data['name'] as String?,
      landscape: landscape,
      lanes: lanes,
    );
  }

  void restore(Town town) {
    town.now = day;
    for (final e in blocks.entries) {
      town.storeys[e.key] = e.value.$1;
      town.builtAt[e.key] = e.value.$2;
    }
    town.lanes
      ..clear()
      ..addAll(lanes);
    town.revision++;
  }
}

List<int> recentWorlds(int seed, List<int> previous) =>
    <int>{seed, ...previous}.take(8).toList();
