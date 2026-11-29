// authored disposable fixtures; no private save or profile access.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/world_creation.dart';

import '../test/craft_commissions_test.dart' show craftTown;
import '../test/ruin_conservation_test.dart' show conservationTown;
import '../test/frontier_gates_test.dart' show gateTown;

void main() {
  test('export combined content fixtures', () {
    final out = Directory(Platform.environment['ROUND8_OUT']!)
      ..createSync(recursive: true);
    final values = <String, Object>{};
    for (final mode in PlayMode.values) {
      final region = craftTown(mode), town = region.active;
      final owner = town.colony.world.cottages.keys.first;
      for (final kind in [
        'craft-material-0',
        'craft-vessel-34',
        'craft-pendant-2',
        'craft-material-3',
      ]) {
        expect(town.rooms.commission(town.colony.world, owner, kind), isTrue);
      }
      values[mode.label] = {
        'crafts': region.encode(),
        'craftOwner': owner,
        'ruins': conservationTown(mode).encode(),
        'gates': gateTown(mode).encode(),
      };
    }
    File('${out.path}/fixtures.json').writeAsStringSync(jsonEncode(values));
  });
}
