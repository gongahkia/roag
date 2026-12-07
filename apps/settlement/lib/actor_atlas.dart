import 'dart:ui';

import 'appearance.dart';
import 'work_appearance.dart';

abstract final class ActorAtlas {
  static const _cell = 52.0;
  static final _bodyRows = {
    for (final (index, body) in Appearance.renderBodies.indexed) body: index,
    for (final (index, body) in Appearance.frontierBodies.indexed)
      body:
          Appearance.renderBodies.length + WorkAppearance.poses.length + index,
    for (final (index, body) in Appearance.regionalBodies.indexed)
      body:
          Appearance.renderBodies.length +
          WorkAppearance.poses.length +
          Appearance.frontierBodies.length +
          index,
  };

  static final _frames = List<Rect>.generate(
    (_bodyRows.length + WorkAppearance.poses.length) * 8,
    (i) => Rect.fromLTWH(
      i % 8 * _cell,
      (i ~/ 8 + (i >= 32 ? 1 : 0)) * _cell,
      _cell,
      _cell,
    ),
    growable: false,
  );

  static Rect frame(
    String body,
    int palette, {
    int? workPose,
    bool mirrored = false,
  }) {
    final row = workPose == null
        ? _bodyRows[body] ?? _bodyRows['plain-v1']!
        : Appearance.renderBodies.length + workPose;
    return _frames[row * 8 + palette.clamp(0, 3) * 2 + (mirrored ? 1 : 0)];
  }
}
