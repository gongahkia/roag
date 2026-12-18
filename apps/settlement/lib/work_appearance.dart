import 'appearance.dart';
import 'model.dart';
import 'residents.dart';

// append-only atlas rows; source order is checked against the asset manifest.
abstract final class WorkAppearance {
  static const performancePoses = [
    'performance-108',
    'performance-115',
    'performance-116',
    'performance-119',
    'performance-124',
    'performance-123',
    'performance-122',
    'performance-121',
    'performance-120',
    'performance-125',
    'performance-126',
    'performance-127',
    'performance-128',
    'performance-129',
    'performance-134',
    'performance-133',
    'performance-132',
    'performance-131',
    'performance-130',
    'performance-135',
    'performance-136',
    'performance-137',
    'performance-138',
    'performance-139',
    'performance-144',
    'performance-143',
    'performance-148',
    'performance-149',
    'performance-147',
    'performance-142',
    'performance-141',
    'performance-146',
    'performance-145',
    'performance-140',
    'performance-150',
    'performance-151',
    'performance-155',
    'performance-156',
    'performance-161',
    'performance-160',
    'performance-164',
    'performance-163',
    'performance-162',
    'performance-157',
    'performance-158',
    'performance-152',
    'performance-153',
    'performance-154',
    'performance-159',
    'performance-169',
    'performance-168',
    'performance-167',
    'performance-166',
    'performance-165',
  ];
  static const performanceStart = 11;
  static const poses = [
    'work-hammer',
    'work-pick',
    'work-spade',
    'work-broom',
    'work-fork',
    'work-vessel',
    'work-container',
    'work-short-tool',
    'work-axe',
    'work-rod',
    'work-blade',
    ...performancePoses,
  ];
  static const labels = [
    'Hammer',
    'Pick',
    'Spade',
    'Broom',
    'Forked tool',
    'Work vessel',
    'Work container',
    'Small hand tool',
    'Axe',
    'Fishing rod',
    'Short blade',
  ];
  static const workplaces = <Place, int>{
    Place.foragingCamp: 5,
    Place.rangerLodge: 7,
    Place.apothecary: 6,
    Place.fieldClinic: 6,
    Place.alchemist: 7,
    Place.jeweller: 7,
    Place.bakehouse: 5,
    Place.communityKitchen: 5,
    Place.foodStall: 5,
    Place.windmill: 5,
    Place.carpenter: 0,
    Place.potteryStall: 5,
    Place.leatherStall: 10,
    Place.toolStall: 7,
    Place.mineralWorks: 1,
    Place.surveyCamp: 1,
    Place.garden: 2,
    Place.inn: 3,
    Place.washPlace: 3,
    Place.loadingYard: 6,
    Place.granary: 6,
    Place.quarry: 1,
    Place.storehouse: 6,
    Place.cargoWharf: 6,
    Place.watchpost: 10,
    Place.citadel: 10,
    Place.chapel: 5,
    Place.waysideChapel: 5,
    Place.starShrine: 5,
    Place.pasture: 4,
    Place.chickenCoop: 4,
    Place.duckPond: 5,
    Place.wetlandSanctuary: 5,
    Place.firehouse: 6,
    Place.forge: 7,
    Place.lumberCamp: 8,
    Place.fishingWharf: 9,
  };
  static int? index(Resident person, Landscape world) {
    if (person.bodyId != 'plain-v1' ||
        !person.active ||
        !person.arrived ||
        person.moving ||
        person.sheltered) {
      return null;
    }
    if (person.constructionTool case final tool?
        when person.activity == Activity.constructing) {
      return switch (tool) {
        Tool.mountainCut || Tool.retainedPass => 1,
        Tool.clear => 8,
        final tool when tool.isRoad => 2,
        _ => 0,
      };
    }
    final performing = person.activity == Activity.socialising;
    final target = performing ? person.destination : person.workId;
    if (target == null ||
        person.destination != target ||
        (!performing && person.activity != Activity.working)) {
      return null;
    }
    final cell = world.places[target];
    if (cell == null ||
        world.access(cell) != person.cell ||
        !world.activePaths.contains(person.cell)) {
      return null;
    }
    final place = world.at(cell).place;
    if (performing) {
      if (place != Place.musicHall) return null;
      // stable static stage props; no animation order or combat meaning is inferred.
      return performanceStart +
          Appearance.identityHash('${person.homeId}|$target') %
              performancePoses.length;
    }
    return workplaces[place];
  }

  static String sprite(Resident person, Landscape world) {
    final pose = index(person, world);
    return pose == null
        ? Appearance.sprite(person.bodyId, person.palette)
        : '${poses[pose]}-${Appearance.palettes[person.palette.clamp(0, 3)]}';
  }

  static String label(Resident person, Landscape world) {
    final pose = index(person, world);
    return pose == null
        ? person.name
        : pose >= performanceStart
        ? '${person.name} · Stage stance ${pose - performanceStart + 1}'
        : '${person.name} · ${labels[pose]} work pose';
  }
}
