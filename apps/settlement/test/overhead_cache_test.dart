import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/hud_scene_cache.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/reasons.dart';
import 'package:roag_settlement/settlement_game.dart';

import 'colony_test.dart' show village;

void main() {
  test(
    'HUD topology cache follows preview, commit, undo and town identity',
    () {
      final c = village(), cache = HudSceneCache();
      int original(Landscape scene) => scene.cells
          .where((p) => scene.at(p).cottage != null && scene.access(p) == null)
          .length;
      void check(Landscape scene) =>
          expect(cache.disconnectedHomes(scene), original(scene));
      check(c.world);
      for (var i = 0; i < 20; i++) {
        check(c.world);
      }
      expect(cache.builds, 1);
      c.session.beginStroke(Tool.remove, const Cell(2, 15));
      check(c.session.view);
      expect(c.session.finishStroke(), isTrue);
      check(c.session.world);
      expect(c.session.undo(), isTrue);
      check(c.session.world);
      check(village().world);
      expect(cache.builds, greaterThan(1));
    },
  );
  test(
    'overview detail keeps warnings and selected speech without mutating saves',
    () {
      final c = village(), game = SettlementGame(c, (_) {});
      final r = c.people.values.first, saved = c.encode();
      game.camera.viewfinder.zoom = 2;
      expect(game.overviewDetail, isTrue);
      expect(game.showSpeech(r, Reason.noWork), isTrue);
      expect(game.showSpeech(r, Reason.socialDone), isFalse);
      game.inspectedResident = r.homeId;
      expect(game.showSpeech(r, Reason.socialDone), isTrue);
      game.inspectedResident = null;
      game.camera.viewfinder.zoom = 4;
      expect(game.showSpeech(r, Reason.socialDone), isTrue);
      expect(game.showSpeech(r, Reason.none), isFalse);
      expect(c.encode(), saved);
    },
  );
}
