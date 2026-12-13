import 'dart:ui';

import 'package:flame/components.dart' show Vector2;
import 'package:flame/game.dart' show GameWidgetState;
import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/build_art.dart';
import 'package:roag_settlement/build_planning.dart';
import 'package:roag_settlement/colony.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/reasons.dart';
import 'package:roag_settlement/resident_presentation.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/settlement_game.dart';

import 'colony_test.dart' show advance, paint, village;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the live atlas includes every construction thumbnail and building exterior', () async {
    final game = SettlementGame(village(), (_) {});
    game.onGameResize(Vector2(820, 540));
    await game.onLoad();
    expect(
      game.art.keys,
      containsAll({
        'plot-wheelbarrow',
        'room-basket',
        'regional-monument',
        for (final exterior in BuildArt.exteriors.values) exterior.$1,
        for (final tool in Tool.values) BuildArt.frameFor(tool),
      }),
    );
  });

  test('hover shows the planned Cottage and the ground through it', () async {
    final c = village();
    const cell = Cell(11, 14);
    final game = SettlementGame(c, (_) {})
      ..onGameResize(Vector2(820, 540))
      ..reducedMotion = true;
    // use the widget's loader without starting a frame loop between samples.
    final host = GameWidgetState<SettlementGame>()..currentGame = game;
    await host.loaderFuture;
    addTearDown(() => host.disposeCurrentGame(callGameOnDispose: true));
    await game.ready();
    final centre = game.tileCenter(cell);

    // compare the inner ten world pixels, leaving out the selection border.
    Future<List<int>> sample({Landscape? expected}) async {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder)
        ..translate(20 - centre.dx, 20 - centre.dy);
      game.camera.renderTree(canvas);
      if (expected != null) {
        canvas
          ..translate(centre.dx, centre.dy)
          ..scale(4)
          ..translate(-cell.x * 12.0 - 6, -cell.y * 12.0 - 6);
        BuildArt(game.art).cottage(
          canvas,
          expected,
          cell,
          expected.at(cell).cottage!,
          opacity: .75,
        );
        canvas.drawRect(
          Rect.fromLTWH(cell.x * 12.0, cell.y * 12.0, 12, 12),
          Paint()..color = const Color(0xffd9c58d).withValues(alpha: .13),
        );
      }
      final picture = recorder.endRecording();
      final image = await picture.toImage(40, 40);
      final bytes = await image.toByteData();
      image.dispose();
      picture.dispose();
      return bytes!.buffer.asUint8List();
    }

    final grass = await sample();
    game.hover(centre);
    final planned = game.preview!.after!;
    final preview = await sample();
    game.clearPreview();
    expect(preview, isNot(grass));
    expect(preview, await sample(expected: planned));
    expect(await sample(), grass);
    c.construction.begin(Tool.cottage, cell);
    expect(await sample(), preview);
    c.session.cancelStroke();
    game.selection = BuildSelection(c, Tool.cottage)..toggle(cell);
    expect(await sample(), preview);
    game.selection!.toggle(cell);
    expect(await sample(), grass);
    expect(c.world.at(cell).cottage, isNull);
  });

  test(
    'only an open Market gets an awning, never a construction ghost',
    () async {
      final c = village();
      const cell = Cell(11, 14);
      paint(c, Tool.market, cell);
      final game = SettlementGame(c, (_) {})..onGameResize(Vector2(820, 540));
      await game.onLoad();
      final drawings = BuildArt(game.art);
      Future<List<int>> market(bool working, {double opacity = 1}) async {
        final recorder = PictureRecorder();
        final canvas = Canvas(recorder)
          ..translate(-cell.x * 12.0, -cell.y * 12.0);
        drawings.place(
          canvas,
          c.world,
          cell,
          working: working,
          opacity: opacity,
        );
        final picture = recorder.endRecording();
        final image = await picture.toImage(12, 12);
        final data = await image.toByteData();
        image.dispose();
        picture.dispose();
        return data!.buffer.asUint8List();
      }

      final closed = await market(false);
      expect(await market(true), isNot(closed));
      expect(await market(false), closed);
      expect(
        await market(true, opacity: .75),
        await market(false, opacity: .75),
      );
    },
  );

  test(
    'a player pause leaves the selected speed and queued crew intact',
    () async {
      final town = village()..speed = 4;
      final game = SettlementGame(town, (_) {})
        ..onGameResize(Vector2(820, 540));
      await game.onLoad();
      town.construction.begin(Tool.cottage, const Cell(11, 14));
      expect(town.construction.queueStroke(), isTrue);
      game.playerPaused = true;
      final save = town.encode();
      for (var i = 0; i < 20; i++) {
        game.update(.05);
      }
      expect(town.encode(), save);
      game.playerPaused = false;
      game.update(.05);
      expect(town.clock, closeTo(.2, 1e-9));
      expect(town.construction.orders, hasLength(1));
    },
  );

  test('a completed Market visit leaves a brief basket through a reload', () {
    final c = village(green: false);
    paint(c, Tool.market, const Cell(12, 14));
    Resident? customer;
    for (var i = 0; i < 2000 && customer == null; i++) {
      for (final r in c.people.values) {
        expect(ResidentPresentation.marketBasket(r, c.clock), isFalse);
      }
      c.update(.05);
      customer = c.people.values.where((r) => r.lastShopping >= 0).firstOrNull;
    }
    final shopper = customer!;
    expect(shopper.activity, Activity.returning);
    expect(c.tradeEarned, greaterThan(0));
    final checkpoint = c.encode();
    expect(ResidentPresentation.marketBasket(shopper, c.clock), isTrue);
    expect(c.encode(), checkpoint);
    final copy = Colony.decode(checkpoint);
    final restored = copy.people[shopper.homeId]!;
    expect(ResidentPresentation.marketBasket(restored, copy.clock), isTrue);
    advance(copy, 3.1);
    expect(ResidentPresentation.marketBasket(restored, copy.clock), isFalse);
  });

  test('gathering and placement messages stay readable at the edge and at minimum zoom', () async {
    final c = village();
    const cell = Cell(10, 14);
    final game = SettlementGame(c, (_) {})..onGameResize(Vector2(520, 540));
    await game.onLoad();
    final event = Gathering('test', c.places(Place.green).single.key, [], 15);
    c.event = event;
    final invitation = game.layoutMapLabel()!;
    expect(invitation.text.plainText, contains('arriving'));
    expect(invitation.bounds.right, lessThanOrEqualTo(514));
    expect(invitation.bounds.left, greaterThanOrEqualTo(6));
    expect(invitation.bounds.bottom, lessThan(game.tileCenter(cell).dy - 24));
    event.state = 'active';
    expect(game.layoutMapLabel()!.text.plainText, 'Evening gathering');

    const problem = 'This ground is occupied.';
    game.invalid(cell, problem);
    final notice = game.layoutMapLabel()!;
    expect(notice.text.plainText, problem);
    game.zoom(-3);
    expect(game.layoutMapLabel()!.bounds.size, notice.bounds.size);
    game.onGameResize(Vector2(175.5, 375));
    game.camera.viewfinder.position = Vector2(126, 352);
    final narrow = game.layoutMapLabel()!;
    expect(narrow.bounds.right, lessThanOrEqualTo(169.5));
    expect(narrow.bounds.left, greaterThanOrEqualTo(6));
    expect(narrow.bounds.top, greaterThan(game.tileCenter(cell).dy));
    expect(narrow.bounds.height, greaterThan(notice.bounds.height));

    game.camera.viewfinder.position = Vector2(430, 352);
    expect(game.layoutMapLabel(), isNull);
    game.resetPresentation();
    game.home();
    event.state = 'ended';
    expect(game.layoutMapLabel(), isNull);
  });

  test(
    'speech leaves the shop and the speaker visible at street zoom',
    () async {
      final c = village();
      final game = SettlementGame(c, (_) {})..onGameResize(Vector2(520, 540));
      await game.onLoad();
      final p = c.people.values.first;
      p
        ..arrived = true
        ..cell = const Cell(6, 15)
        ..x = 6.5
        ..y = 15.5
        ..activity = Activity.returning
        ..say(Reason.socialDone);
      game.updateSpeech(.05);
      final bubble = game.speech.visible.single;
      final topOfShop = game.camera.localToGlobal(Vector2(6 * 12, 14 * 12));
      expect(bubble.bounds.bottom, lessThanOrEqualTo(topOfShop.y));
      game.invalid(const Cell(6, 14), 'This ground is occupied.');
      final label = game.layoutMapLabel()!.bounds;
      expect(bubble.bounds.overlaps(label), isTrue);
      game.updateSpeech(.05);
      expect(game.speech.visible.single.bounds.overlaps(label), isFalse);
    },
  );
}
