import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roag_settlement/interior.dart';
import 'package:roag_settlement/room_editor.dart';
import 'package:roag_settlement/world_creation.dart';

import 'room_furnishings_test.dart' show furnishingTown;

void main() {
  testWidgets(
    'closed catalogue lays out one design and new choices still commission correctly',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final r = furnishingTown(PlayMode.creative),
          c = r.active.colony,
          owner = c.world.cottages.keys.first;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RoomEditor(
              colony: c,
              target: InteriorTarget(InteriorKind.house, owner),
              art: const {},
              onChanged: () {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Dotted floor', skipOffstage: false), findsNothing);
      await tester.ensureVisible(find.text('Long table'));
      await tester.tap(find.text('Long table'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Dotted floor'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Dotted floor'));
      await tester.pumpAndSettle();
      expect(find.text('Dotted floor'), findsOneWidget);
      await tester.ensureVisible(find.text('Commission furnishing'));
      await tester.tap(find.text('Commission furnishing'));
      await tester.pump();
      expect(r.active.rooms.orders.single.kind, 'district-r06-c001');
      expect(r.active.rooms.orders.single.owner, owner);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
