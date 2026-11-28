import 'appearance.dart';
import 'model.dart';
import 'residents.dart';

// append-only atlas rows; source order is checked against the asset manifest.
abstract final class WorkAppearance {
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
    Place.carpenter: 0,
    Place.potteryStall: 5,
    Place.leatherStall: 10,
    Place.toolStall: 7,
    Place.mineralWorks: 1,
    Place.garden: 2,
    Place.inn: 3,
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
        person.activity != Activity.working ||
        person.moving ||
        person.sheltered ||
        person.workId == null ||
        person.destination != person.workId) {
      return null;
    }
    final cell = world.places[person.workId];
    if (cell == null ||
        world.access(cell) != person.cell ||
        !world.activePaths.contains(person.cell)) {
      return null;
    }
    return workplaces[world.at(cell).place];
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
        : '${person.name} · ${labels[pose]} work pose';
  }
}
