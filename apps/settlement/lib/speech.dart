import 'dart:math';
import 'dart:ui';

import 'ambient_lines.dart';
import 'climate.dart';
import 'colony.dart';
import 'model.dart';
import 'reasons.dart';
import 'residents.dart';
import 'rules.dart';

SpeechTopic? speechTopic(Colony c, Resident r, Reason reason) {
  if (reason.problem || r.safetyRole != null) return null;
  if (reason == Reason.none) {
    if (identical(c.construction.worker, r) &&
        r.activity == Activity.constructing &&
        (c.construction.active?.progress ?? 0) > 0) {
      return switch (c.construction.active!.craft) {
        ConstructionCraft.roads ||
        ConstructionCraft.masonry => SpeechTopic.roadwork,
        ConstructionCraft.repairs => SpeechTopic.mending,
        ConstructionCraft.moving => SpeechTopic.moving,
        ConstructionCraft.building => SpeechTopic.building,
        ConstructionCraft.clearing => null,
      };
    }
    if (!r.arrived &&
        r.activity == Activity.arriving &&
        c.people.containsKey(r.homeId) &&
        r.moving) {
      return SpeechTopic.welcome;
    }
    if (r.activity == Activity.working &&
        r.workProgress > 0 &&
        c.kind(r.workId) == Place.market &&
        c.placeAccess(r.workId) == r.cell &&
        c.staffed(r.workId)) {
      return SpeechTopic.marketOpen;
    }
  }
  if (reason == Reason.visitorTrading && c.visits[r.homeId]?.freight != null) {
    return SpeechTopic.freight;
  }
  if (reason == Reason.visitorHosting) {
    return switch (c.visits[r.homeId]?.role) {
      VisitorRole.guide => SpeechTopic.trails,
      VisitorRole.musician => SpeechTopic.music,
      VisitorRole.librarian => SpeechTopic.reading,
      _ => null,
    };
  }
  if (reason == Reason.offWork) {
    if (c.kind(r.workId) == Place.market) return SpeechTopic.marketWalk;
    if (c.raining) return SpeechTopic.rain;
    if (c.weather == WeatherKind.snow) return SpeechTopic.snow;
    if (r.gardenDay == c.day) return SpeechTopic.gardenWalk;
  }
  if (reason == Reason.workDone) {
    return switch (r.messagePlace) {
      Place.garden => SpeechTopic.fieldwork,
      Place.mushroomFarm => SpeechTopic.mushrooms,
      Place.market => SpeechTopic.marketShift,
      Place.fishingWharf ||
      Place.ferryLanding ||
      Place.cargoWharf => SpeechTopic.waterfront,
      Place.communityKitchen ||
      Place.foodStall ||
      Place.bakehouse => SpeechTopic.kitchen,
      final place when place?.craftsWares == true => SpeechTopic.workshop,
      _ => null,
    };
  }
  if (reason == Reason.socialDone && r.messagePlace != null) {
    if (r.messagePlace == Place.market && r.lastShopping == r.lastSocial) {
      return SpeechTopic.shopping;
    }
    // service is awarded at the end of a visit. An older benefit is not a new meal.
    if (r.mealBenefitUntil == r.lastSocial + Rules.serviceBenefitDuration) {
      return SpeechTopic.meal;
    }
    if (r.careBenefitUntil == r.lastSocial + Rules.serviceBenefitDuration) {
      return SpeechTopic.care;
    }
    if (r.messagePlace!.natureVenue) return SpeechTopic.nature;
    if (r.messagePlace!.civicVenue) return SpeechTopic.heritage;
    if (c.society.initialised &&
        c.society.serviceAccess >= .8 &&
        (r.homeId.codeUnits.last + c.day) % 3 == 0) {
      return SpeechTopic.kindServices;
    }
    if (r.messagePlace == Place.green) return SpeechTopic.green;
    if (r.messagePlace == Place.hall) return SpeechTopic.hall;
  }
  if (reason == Reason.gathering && r.homeId.codeUnits.last.isEven) {
    return SpeechTopic.gatheringMusic;
  }
  return null;
}

class BubbleCandidate {
  final Resident resident;
  final List<Rect> positions;
  final Reason? displayReason;
  final SpeechTopic? topic;
  Reason get reason => displayReason ?? resident.feedback;
  BubbleCandidate(
    this.resident,
    this.positions, {
    this.displayReason,
    this.topic,
  });
}

class SpeechBubble {
  final String residentId;
  final Reason reason;
  final String text;
  final SpeechTopic? topic;
  Rect bounds;
  double until;
  SpeechBubble(
    this.residentId,
    this.reason,
    this.text,
    this.bounds,
    this.until, {
    this.topic,
  });

  bool applies(Reason current, SpeechTopic? subject) {
    if (reason.problem ||
        reason == Reason.visitorTrading ||
        reason == Reason.visitorTelling ||
        reason == Reason.visitorHosting) {
      return current == reason;
    }
    // live calls belong to the open stall or work site. Recollections can
    // finish as the speaker steps through the door.
    if (reason == Reason.none && topic != SpeechTopic.welcome) {
      return topic == subject;
    }
    return true;
  }
}

// presentation-only time, screen-space layout and cooldowns never enter a save.
class SpeechDirector {
  double time = 0;
  final List<SpeechBubble> visible = [];
  final Map<String, double> _lastSpoken = {}, _lastComplaint = {};
  final Map<String, int> _lastSignal = {};
  final Map<Reason, double> _lastCause = {};
  final Map<Reason, String> _lastId = {};
  final _remaining = <List<String>, List<String>>{};
  final Random _random;

  SpeechDirector({int? seed}) : _random = Random(seed);

  // layout can ask repeatedly. Spend a line only when there is room to show it.
  List<String> _choices(List<String> source) =>
      _remaining.putIfAbsent(source, () => source.toList()..shuffle(_random));

  String _takeLine(List<String> source) {
    final choices = _choices(source);
    final text = choices.removeLast();
    if (choices.isEmpty) {
      choices
        ..addAll(source)
        ..shuffle(_random);
      if (choices.length > 1 && choices.last == text) {
        choices.insert(0, choices.removeLast());
      }
    }
    return text;
  }

  bool finishing(String id) =>
      visible.any((b) => !b.reason.problem && b.residentId == id);

  String lineFor(String residentId, Reason reason, {SpeechTopic? topic}) {
    for (final bubble in visible) {
      if (bubble.residentId == residentId && bubble.applies(reason, topic)) {
        return bubble.text;
      }
    }
    final lines = topic?.lines ?? ambientLines(reason);
    return lines.isEmpty ? '' : _choices(lines).last;
  }

  void update(
    double dt,
    List<BubbleCandidate> candidates, {
    List<Rect> avoid = const [],
  }) {
    time += dt.clamp(0.0, .1);
    final byId = {for (final c in candidates) c.resident.homeId: c};
    visible.removeWhere((b) {
      final c = byId[b.residentId];
      if (c == null ||
          !c.resident.active ||
          b.until <= time ||
          !b.applies(c.reason, c.topic)) {
        return true;
      }
      final options = c.positions.where(
        (r) =>
            !avoid.any((a) => a.overlaps(r)) &&
            !visible.any(
              (other) => other != b && other.bounds.inflate(5).overlaps(r),
            ),
      );
      if (options.isEmpty) return true;
      b.bounds = options.first;
      return false;
    });
    final sorted = [...candidates]
      ..sort((a, b) {
        final priority = (b.reason.problem ? 1 : 0).compareTo(
          a.reason.problem ? 1 : 0,
        );
        if (priority != 0) return priority;
        final aTurn = a.resident.homeId.compareTo(_lastId[a.reason] ?? '') > 0,
            bTurn = b.resident.homeId.compareTo(_lastId[b.reason] ?? '') > 0;
        if (aTurn != bTurn) return aTurn ? -1 : 1;
        return a.resident.homeId.compareTo(b.resident.homeId);
      });
    while (visible.length < Rules.bubbleLimit) {
      final available = sorted.where((c) {
        final r = c.resident, reason = c.reason;
        if (!r.active ||
            reason == Reason.none && c.topic == null ||
            visible.any((b) => b.reason == reason) ||
            time - (_lastCause[reason] ?? -1000) <
                (reason.problem || reason == Reason.none
                    ? Rules.causeCooldown
                    : Rules.positiveCauseCooldown) ||
            visible.any((b) => b.residentId == r.homeId) ||
            time - (_lastSpoken[r.homeId] ?? -1000) < Rules.bubbleCooldown) {
          return false;
        }
        if (reason.problem &&
            time - (_lastComplaint['${r.homeId}:${reason.name}'] ?? -1000) <
                Rules.complaintCooldown) {
          return false;
        }
        if (!reason.problem && _lastSignal[r.homeId] == r.signalSerial) {
          return false;
        }
        return c.positions.any(
          (rect) =>
              !avoid.any((a) => a.overlaps(rect)) &&
              !visible.any((b) => b.bounds.inflate(5).overlaps(rect)),
        );
      }).toList();
      if (available.isEmpty) break;
      final positive = available.where((c) => !c.reason.problem);
      // leave room for a truthful positive even in a large unsettled village.
      final c =
          visible.length == Rules.bubbleLimit - 1 &&
              visible.every((b) => b.reason.problem) &&
              positive.isNotEmpty
          ? positive.first
          : available.first;
      final r = c.resident, reason = c.reason;
      final rect = c.positions.firstWhere(
        (rect) =>
            !avoid.any((a) => a.overlaps(rect)) &&
            !visible.any((b) => b.bounds.inflate(5).overlaps(rect)),
      );
      final lines = c.topic?.lines ?? ambientLines(reason);
      visible.add(
        SpeechBubble(
          r.homeId,
          reason,
          _takeLine(lines),
          rect,
          time + Rules.bubbleSeconds,
          topic: c.topic,
        ),
      );
      _lastSpoken[r.homeId] = time;
      _lastId[reason] = r.homeId;
      _lastCause[reason] = time;
      if (reason.problem) {
        _lastComplaint['${r.homeId}:${reason.name}'] = time;
      } else {
        _lastSignal[r.homeId] = r.signalSerial;
      }
    }
  }
}
