import 'dart:ui' show Canvas, Paint;

import 'package:flame/components.dart';

class AlmanacRecords {
  static const limit = 8192;
  static final _key = RegExp(r'^[A-Za-z][A-Za-z0-9:_-]{0,95}$');
  final Set<String> _seen = {};
  bool enabled = false;

  bool knows(String key) => _seen.contains(key);

  void see(String key) {
    if (enabled && _seen.length < limit) _seen.add(key);
  }

  List<String> toJson() => _seen.toList()..sort();
  int get count => _seen.length;
  bool get isNotEmpty => _seen.isNotEmpty;

  void restore(Object? raw) {
    if (raw is! List || raw.length > limit) {
      throw const FormatException('Invalid almanac.');
    }
    for (final key in raw) {
      if (key is! String || !_key.hasMatch(key) || !_seen.add(key)) {
        throw const FormatException('Invalid almanac entry.');
      }
    }
    enabled = true;
  }
}

class AlmanacArtScope {
  AlmanacRecords? active;
}

// only sprites drawn inside the world or a real interior are recorded.
// thumbnails, research cards, and other previews use these sprites outside that scope.
class AlmanacSprite extends Sprite {
  AlmanacSprite(
    super.image,
    this.scope,
    String name, {
    super.srcPosition,
    super.srcSize,
  }) : key = 'sprite:$name';

  final AlmanacArtScope scope;
  final String key;
  AlmanacRecords? _recordedIn;

  @override
  void render(
    Canvas canvas, {
    Vector2? position,
    Vector2? size,
    Anchor anchor = Anchor.topLeft,
    Paint? overridePaint,
    double? bleed,
  }) {
    final book = scope.active;
    if (book != null && !identical(book, _recordedIn)) {
      book.see(key);
      _recordedIn = book;
    }
    super.render(
      canvas,
      position: position,
      size: size,
      anchor: anchor,
      overridePaint: overridePaint,
      bleed: bleed,
    );
  }
}
