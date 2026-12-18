import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';

import 'game.dart';

void main() {
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: GameWidget(game: RoagGame()),
    ),
  );
}
