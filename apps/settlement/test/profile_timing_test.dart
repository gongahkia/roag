import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/settlement_game.dart';

import 'colony_test.dart' show village;

void main() {
  for (final profile in [false, true]) {
    test(
      'timings are opt-in and preserve return values, failures and world: $profile',
      () {
        final c = village(), game = SettlementGame(c, (_) {}, profile: profile);
        final saved = c.encode();
        expect(game.measure('work', () => 42), 42);
        expect(
          () => game.measure('work', () => throw StateError('test')),
          throwsStateError,
        );
        expect(c.encode(), saved);
        if (profile) {
          expect(game.timings['work']!.calls, 2);
          expect(game.timings['work']!.totalUs, greaterThanOrEqualTo(0));
          expect(game.metrics['timings'], isNotEmpty);
        } else {
          expect(game.timings, isEmpty);
        }
      },
    );
  }
}
