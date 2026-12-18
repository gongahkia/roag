part of 'colony.dart';

// Layer 1 needs (Colony.lifeRules >= 2). Numbers stay in the backend; players see states.
// Rates are per game hour (6.25s); vitals update once per simulated second.
const _hour = Rules.day / 24;

// (energy, stress) change per game hour for each activity.
const _activityVitals = <Activity, (double, double)>{
  Activity.working: (-7, 2.5),
  Activity.constructing: (-8, 3),
  Activity.responding: (-7, 8),
  Activity.responseTravel: (-5, 6),
  Activity.fleeing: (-5, 10),
  Activity.shelterTravel: (-5, 6),
  Activity.sheltering: (0, 4),
  Activity.emergencyWaiting: (-1, 5),
  Activity.waiting: (-1, 3),
  Activity.settling: (-2, 1),
  Activity.workTravel: (-3.5, 0),
  Activity.socialTravel: (-3.5, 0),
  Activity.gatheringTravel: (-3.5, 0),
  Activity.constructionTravel: (-3.5, 0),
  Activity.regionalDutyTravel: (-3.5, 0),
  Activity.incidentTravel: (-3.5, 0),
  Activity.arriving: (-3.5, 0),
  Activity.returning: (-3.5, 0),
  Activity.visiting: (-3, -5),
  Activity.socialising: (-1.5, -7),
  Activity.socialWaiting: (-1, 1),
  Activity.gathering: (-1.5, -9),
  Activity.resting: (11, -2),
  Activity.home: (-.5, -1.5),
  Activity.awayOnDuty: (-4, 2),
};

extension ResidentVitals on Colony {
  bool get vitalsEnabled => lifeRules >= 2;
  // Creative tracks and shows states but never penalises.
  bool get _vitalPenalties => vitalsEnabled && !session.unlimited;

  void _vitalsTick() {
    const step = 1 / _hour; // one simulated second in game hours
    for (final r in people.values) {
      if (!r.active || !r.arrived || r.activity == Activity.pending) continue;
      final (energy, stress) = _activityVitals[r.activity] ?? (0.0, 0.0);
      var stressRate = stress;
      if (!connected(r)) stressRate += 4; // cut off from the roads
      if (r.workIssue != Reason.none || r.leisureIssue != Reason.none) {
        stressRate += 3; // unmet work or leisure
      }
      if (happiness(r) < 40) stressRate += 3;
      if (foodEnabled) {
        if (r.fullness < 35) stressRate += 1.5; // hungry
        if (familyHungry(r)) stressRate += 2;
        stressRate += FoodRules.taxStress[taxLevel.clamp(0, 3)];
      }
      if ([
        r.mealBenefitUntil,
        r.careBenefitUntil,
        r.natureBenefitUntil,
        r.civicBenefitUntil,
        r.visitorBenefitUntil,
        r.eventBenefitUntil,
        r.heritageBenefitUntil,
      ].any((until) => until > clock)) {
        stressRate -= 2; // recent services and company
      }
      var healthRate = 0.0;
      if (r.energy < 10) {
        healthRate -= 3;
      } else if (r.energy < 25) {
        healthRate -= 1;
      }
      if (r.stress > 85) healthRate -= 2;
      // starvation alone stops at Unwell until Layer 3 adds death and medicine.
      if (foodEnabled && r.fullness < 15 && r.health > 30) healthRate -= 3;
      if (r.exposureUntil > clock && !r.sheltered) healthRate -= 4;
      if (r.careBenefitUntil > clock) healthRate += 5;
      if (r.energy >= 40 &&
          r.stress <= 60 &&
          (!foodEnabled || r.fullness >= 35)) {
        healthRate += 1.5;
      }
      r.energy = (r.energy + energy * step).clamp(0.0, 100.0);
      r.stress = (r.stress + stressRate * step).clamp(0.0, 100.0);
      r.health = (r.health + healthRate * step).clamp(0.0, 100.0);
    }
  }

  // multiplies work output; zero means too ill to work.
  double vitalOutput(Resident r) {
    if (!_vitalPenalties) return 1;
    if (r.health < 25) return 0;
    return (r.energy < 10
            ? .6
            : r.energy < 25
            ? .85
            : 1) *
        (r.stress > 90
            ? .7
            : r.stress > 70
            ? .85
            : 1) *
        (r.health < 50 ? .8 : 1) *
        foodOutputFactor(r);
  }

  double vitalSpeed(Resident r) => !_vitalPenalties
      ? 1
      : (r.energy < 10
                ? .7
                : r.energy < 25
                ? .85
                : 1) *
            (r.health < 50 ? .85 : 1);

  Map<String, int> vitalMood(Resident r) => !_vitalPenalties
      ? const {}
      : {
          if (r.energy < 10)
            'Exhausted': -10
          else if (r.energy < 25)
            'Tired': -4,
          if (r.stress > 90)
            'Overwhelmed': -12
          else if (r.stress > 70)
            'Stressed': -6,
          if (r.health < 25) 'Ill': -10 else if (r.health < 50) 'Unwell': -5,
          if (foodEnabled && r.fullness < 15)
            'Starving': -10
          else if (foodEnabled && r.fullness < 35)
            'Hungry': -4,
          if (foodEnabled && familyHungry(r)) 'Family hungry': -4,
          if (foodEnabled && taxLevel > 0)
            'Household tax': FoodRules.taxMood[taxLevel.clamp(0, 3)],
        };

  // e.g. "Tired · Calm · Healthy"
  String vitalSummary(Resident r) => [
    r.energy < 10
        ? 'Exhausted'
        : r.energy < 25
        ? 'Tired'
        : r.energy < 60
        ? 'Steady'
        : 'Rested',
    r.stress > 90
        ? 'Overwhelmed'
        : r.stress > 70
        ? 'Stressed'
        : r.stress > 40
        ? 'Tense'
        : 'Calm',
    r.health < 25
        ? 'Ill'
        : r.health < 50
        ? 'Unwell'
        : r.health < 80
        ? 'Fair'
        : 'Healthy',
    if (foodEnabled) hungerState(r),
  ].join(' · ');

  // urgent needs pre-empt the ordinary priority list.
  bool _vitalPreempt(Resident r) {
    if (!_vitalPenalties) return false;
    if (r.energy < 10 || r.health < 25) {
      final home = world.access(world.cottages[r.homeId]!);
      if (r.cell == home) {
        r.activity = Activity.resting;
        r.timer = _hour; // re-check after an hour of rest
      } else {
        goHome(r);
      }
      r.say(r.health < 25 ? Reason.restIll : Reason.restTired);
      return true;
    }
    if (r.stress > 90 && phase != 'Night' && _seekSocial(r)) return true;
    return false;
  }
}
