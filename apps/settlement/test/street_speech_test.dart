import 'dart:ui';

import 'package:flame/components.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/ambient_lines.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/reasons.dart';
import 'package:roag_settlement/region.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/rules.dart';
import 'package:roag_settlement/settlement_game.dart';
import 'package:roag_settlement/speech.dart';
import 'package:roag_settlement/world_creation.dart';

import 'colony_test.dart' show advance, paint, village;
import 'habitat_fixture.dart';
import 'settlement_continuity_test.dart' show plan;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'a shortage of shared spaces does not give thanks for excellent service',
    () {
      final c = village(), game = SettlementGame(c, (_) {});
      advance(c, 100);
      final p = c.people.values.first
        ..arrived = true
        ..activity = Activity.returning
        ..problem = Reason.none
        ..message = Reason.none;
      c.society
        ..initialised = true
        ..anxiety = 0
        ..serviceAccess = .25;
      expect(game.speechReason(p), Reason.communityServices);
      expect(
        ambientLines(game.speechReason(p)),
        isNot(contains('It’s easier to get what we need now.')),
      );
    },
  );

  test('a keeper on shift cannot complain that their own stall is empty', () {
    final c = village(), game = SettlementGame(c, (_) {});
    paint(c, Tool.market, const Cell(12, 14));
    final p = c.people.values.first
      ..workId = c.places(Place.market).single.key
      ..arrived = true
      ..activity = Activity.working
      ..problem = Reason.marketUnstaffed;
    expect(game.speechReason(p), isNot(Reason.marketUnstaffed));
  });

  test(
    'each deck uses every line before a repeat, even with hidden previews',
    () {
      const box = Rect.fromLTWH(30, 100, 124, 60);
      const topic = SpeechTopic.fieldwork;
      final n = topic.lines.length;
      List<String> draw(int seed) {
        final d = SpeechDirector(seed: seed), heard = <String>[];
        for (var i = 0; i < 2 * n; i++) {
          final r = Resident('home-$i', const Cell(1, 15), Activity.returning)
            ..say(Reason.workDone);
          final candidates = [
            BubbleCandidate(r, const [box], topic: topic),
          ];
          final line = d.lineFor(r.homeId, r.message, topic: topic);
          d.update(.05, candidates, avoid: const [box]);
          expect(d.visible, isEmpty);
          expect(d.lineFor(r.homeId, r.message, topic: topic), line);
          d.update(.05, candidates);
          expect(d.visible.single.text, line);
          heard.add(line);
          for (var j = 0; j < 45; j++) {
            d.update(.1, []);
          }
        }
        expect(heard.take(n), unorderedEquals(topic.lines));
        expect(heard.skip(n), unorderedEquals(topic.lines));
        expect(heard[n], isNot(heard[n - 1]));
        return heard;
      }

      expect(draw(18), draw(18));
      expect(draw(18), isNot(draw(19)));
      for (final deck in [
        for (final reason in Reason.values)
          if (reason != Reason.none) ambientLines(reason),
        for (final topic in SpeechTopic.values) topic.lines,
      ]) {
        expect(deck.toSet().length, deck.length);
        expect(deck.length, greaterThan(1));
        expect(
          deck.every((s) => s.trim().isNotEmpty && s.length <= 60),
          isTrue,
        );
      }
    },
  );

  test(
    'real shopping, a lost road and a change of job select truthful lines',
    () {
      final c = village(green: false), game = SettlementGame(c, (_) {});
      paint(c, Tool.market, const Cell(12, 14));
      for (var i = 0; i < 2000 && c.tradeEarned == 0; i++) {
        c.update(.05);
      }
      final r = c.people.values.firstWhere((p) => p.lastShopping >= 0);
      final before = c.encode();
      expect(speechTopic(c, r, game.speechReason(r)), SpeechTopic.shopping);
      expect(c.encode(), before);
      r.problem = Reason.homeCut;
      expect(game.speechReason(r), Reason.homeCut);
      expect(speechTopic(c, r, game.speechReason(r)), isNull);
      r
        ..problem = Reason.none
        ..lastWork = c.clock
        ..say(Reason.workDone, at: Place.garden)
        ..workId = c.places(Place.market).single.key;
      expect(speechTopic(c, r, game.speechReason(r)), SpeechTopic.fieldwork);
    },
  );

  test(
    'a meal requires a serving on this visit, even while a benefit lasts',
    () {
      final region = habitatTown(PlayMode.survival, populated: false),
          t = region.capital,
          c = t.colony;
      paint(c, Tool.communityKitchen, const Cell(2, 16));
      paint(c, Tool.cottage, const Cell(2, 14), const Cell(7, 14));
      t.stock[TradeGood.provisions] = t.produced[TradeGood.provisions] = 8;
      region.setSpeed(1);
      for (
        var i = 0;
        i < 3000 && !c.people.values.any((p) => p.mealBenefitUntil > c.clock);
        i++
      ) {
        region.update(.05);
      }
      final r = c.people.values.firstWhere((p) => p.mealBenefitUntil > c.clock);
      expect(t.industry.batches.values.single.served, greaterThan(0));
      expect(speechTopic(c, r, r.message), SpeechTopic.meal);
      r
        ..lastSocial += Rules.socialDuration
        ..say(Reason.socialDone, at: Place.hall);
      expect(speechTopic(c, r, r.message), isNot(SpeechTopic.meal));
    },
  );

  test(
    'short walks finish the line at home and never start one indoors',
    () async {
      final c = village(),
          game = SettlementGame(c, (_) {})..onGameResize(Vector2(520, 540));
      await game.onLoad();
      final r = c.people.values.first;
      final home = c.world.cottages[r.homeId]!, lane = c.world.access(home)!;
      r
        ..arrived = true
        ..cell = lane
        ..x = lane.x + .5
        ..y = lane.y + .5
        ..activity = Activity.home;
      expect(game.speechAnchor(r), isNull);
      r
        ..activity = Activity.returning
        ..lastSocial = c.clock
        ..say(Reason.socialDone, at: Place.green);
      game.updateSpeech(.05);
      final b = game.speech.visible.single;
      r.activity = Activity.home;
      expect(game.speechAnchor(r), Offset((home.x + .5) * 12, home.y * 12.0));
      for (var i = 0; i < 19; i++) {
        game.updateSpeech(.1);
      }
      expect(game.speech.visible.single, same(b));
      for (var i = 0; i < 14; i++) {
        game.updateSpeech(.1);
      }
      expect(game.speech.visible, isEmpty);
      expect(game.speechAnchor(r), isNull);
    },
  );

  test(
    'live calls stop when a Market closes or the work is cancelled',
    () async {
      final c = village(green: false);
      paint(c, Tool.market, const Cell(12, 14));
      final game = SettlementGame(c, (_) {})..onGameResize(Vector2(820, 540));
      await game.onLoad();
      final id = c.places(Place.market).single.key;
      for (var i = 0; i < 2000 && !c.staffed(id); i++) {
        c.update(.05);
      }
      advance(c, .1);
      final keeper = c.people.values.firstWhere((p) => p.workId == id);
      expect(
        speechTopic(c, keeper, game.speechReason(keeper)),
        SpeechTopic.marketOpen,
      );
      game.updateSpeech(.05);
      expect(
        game.speech.visible.any(
          (b) => SpeechTopic.marketOpen.lines.contains(b.text),
        ),
        isTrue,
      );
      keeper.activity = Activity.returning;
      game.updateSpeech(.05);
      expect(
        game.speech.visible.any(
          (b) => SpeechTopic.marketOpen.lines.contains(b.text),
        ),
        isFalse,
      );

      final town = Colony(LandscapeSession(Landscape.create()));
      final map = SettlementGame(town, (_) {})..onGameResize(Vector2(520, 540));
      await map.onLoad();
      const site = Cell(6, 14);
      expect(plan(town, Tool.cottage, site), isTrue);
      for (var i = 0; i < 200 && map.speech.visible.isEmpty; i++) {
        map.update(.05);
      }
      expect(map.speech.visible.single.residentId, 'charter-builder');
      expect(
        SpeechTopic.building.lines,
        contains(map.speech.visible.single.text),
      );
      expect(town.construction.cancelAt(site), isTrue);
      map.update(.05);
      expect(map.speech.visible, isEmpty);
    },
  );

  test(
    'visiting guests speak at the venue and fall silent when it closes',
    () async {
      final c = village(), id = c.places(Place.green).single.key;
      final visit = Visit(
        'visit-1',
        VisitorRole.storyteller,
        id,
        0,
        c.placeAccess(id)!,
      );
      c.visits[visit.id] = visit;
      visit.actor
        ..activity = Activity.socialising
        ..destination = id
        ..say(Reason.visitorTelling);
      final game = SettlementGame(c, (_) {})..onGameResize(Vector2(820, 540));
      await game.onLoad();
      game.updateSpeech(.05);
      expect(game.speech.visible.single.residentId, visit.id);
      expect(
        ambientLines(Reason.visitorTelling),
        contains(game.speech.visible.single.text),
      );
      visit.leaving = true;
      game.updateSpeech(.05);
      expect(game.speech.visible, isEmpty);
      for (final pair in [
        (VisitorRole.guide, SpeechTopic.trails),
        (VisitorRole.librarian, SpeechTopic.reading),
        (VisitorRole.musician, SpeechTopic.music),
      ]) {
        final v = Visit('visit-2', pair.$1, id, 0, c.placeAccess(id)!);
        c.visits[v.id] = v;
        expect(speechTopic(c, v.actor, Reason.visitorHosting), pair.$2);
      }
    },
  );
}
