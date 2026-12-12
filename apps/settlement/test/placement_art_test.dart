import 'package:flame/components.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/build_art.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/settlement_game.dart';

import 'colony_test.dart' show village;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the live atlas includes every construction thumbnail and building exterior', () async {
    final game = SettlementGame(village(), (_) {});
    game.onGameResize(Vector2(820, 540));
    await game.onLoad();
    expect(
      game.art.keys,
      containsAll({
        for (final exterior in BuildArt.exteriors.values) exterior.$1,
        for (final tool in Tool.values) BuildArt.frameFor(tool),
      }),
    );
  });
}
