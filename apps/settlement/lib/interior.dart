import 'appearance.dart';
import 'ruin_art.dart';
import 'mine_art.dart';
import 'climate.dart';
import 'colony.dart';
import 'model.dart';
import 'room_layout.dart';
import 'field_journal.dart';
import 'resident_presentation.dart';
import 'residents.dart';

enum InteriorKind { house, shipDeck, building, ferryDeck }

class InteriorTarget {
  final InteriorKind kind;
  final String id;
  const InteriorTarget(this.kind, this.id);
  static const buildings = {
    Place.foragingCamp,
    Place.rangerLodge,
    Place.apothecary,
    Place.alchemist,
    Place.jeweller,
    Place.bakehouse,
    Place.communityKitchen,
    Place.foodStall,
    Place.festivalGarden,
    Place.windmill,
    Place.pyramidalHall,
    Place.domedPavilion,
    Place.terracedShrine,
    Place.fortifiedGate,
    Place.stoneRetreat,
    Place.potteryStall,
    Place.leatherStall,
    Place.toolStall,
    Place.readingRoom,
    Place.musicHall,
    Place.market,
    Place.ferryLanding,
    Place.archive,
    Place.civicPalace,
    Place.forum,
    Place.citadel,
    Place.chapel,
    Place.domedSanctuary,
    Place.steppedShrine,
    Place.pagoda,
    Place.waysideChapel,
    Place.starShrine,
    Place.weaver,
    Place.carpenter,
    Place.inn,
    Place.garden,
    Place.mineralWorks,
    Place.mineDepot,
    Place.tailor,
    Place.wardrobe,
    Place.washPlace,
    Place.hall,
  };
  Cell? location(Colony colony) => switch (kind) {
    InteriorKind.house => colony.world.cottages[id],
    InteriorKind.ferryDeck =>
      colony.ferryById(id) == null
          ? null
          : Cell(
              (colony.ferryById(id)!.position.dx / 12).floor(),
              (colony.ferryById(id)!.position.dy / 12).floor(),
            ),
    InteriorKind.shipDeck =>
      colony.kind(id) == Place.cargoWharf ? colony.world.places[id] : null,
    InteriorKind.building =>
      buildings.contains(colony.kind(id)) ? colony.world.places[id] : null,
  };
  bool exists(Colony colony) => location(colony) != null;
  static InteriorTarget? at(Colony colony, Cell cell) {
    if (!colony.world.contains(cell)) return null;
    final lot = colony.world.at(cell);
    if (lot.cottageId != null) {
      return InteriorTarget(InteriorKind.house, lot.cottageId!);
    }
    if (buildings.contains(lot.place)) {
      return InteriorTarget(InteriorKind.building, lot.placeId!);
    }
    return null;
  }

  static InteriorTarget? forBuilding(Colony colony, Cell cell) {
    final target = at(colony, cell);
    if (target != null) return target;
    if (colony.world.contains(cell) &&
        colony.world.at(cell).place == Place.cargoWharf) {
      return InteriorTarget(
        InteriorKind.shipDeck,
        colony.world.at(cell).placeId!,
      );
    }
    return null;
  }

  static InteriorTarget? forResident(Colony colony, Resident person) {
    final ferry = person.ferryRide;
    if (ferry != null && colony.ferryById(ferry) != null) {
      return InteriorTarget(InteriorKind.ferryDeck, ferry);
    }
    final home = InteriorTarget(InteriorKind.house, person.homeId);
    if (home.occupied(colony)) return home;
    final workplace = switch (person.activity) {
      Activity.working => person.workId,
      Activity.socialising || Activity.gathering => person.destination,
      _ => null,
    };
    if (workplace != null &&
        buildings.contains(colony.kind(workplace)) &&
        colony.placeAccess(workplace) == person.cell &&
        !person.moving) {
      return InteriorTarget(InteriorKind.building, workplace);
    }
    return null;
  }

  Resident? occupant(Colony colony) =>
      kind == InteriorKind.house ? colony.people[id] : null;
  List<Resident> attendees(Colony colony) {
    if (kind == InteriorKind.ferryDeck) {
      return [
        for (final id in colony.ferryById(this.id)?.passengers ?? <String>[])
          if (colony.actor(id)?.ferryRide == this.id) colony.actor(id)!,
      ];
    }
    if (kind != InteriorKind.building || !exists(colony)) return const [];
    final access = colony.placeAccess(id);
    if (access == null) return const [];
    final people =
        [
              ...colony.people.values,
              for (final visit in colony.visits.values) visit.actor,
            ]
            .where(
              (person) =>
                  person.active &&
                  person.arrived &&
                  !person.sheltered &&
                  !person.moving &&
                  person.cell == access &&
                  (person.activity == Activity.working && person.workId == id ||
                      person.activity == Activity.socialising &&
                          person.destination == id ||
                      colony.kind(id) == Place.festivalGarden &&
                          person.activity == Activity.gathering &&
                          person.destination == id &&
                          colony.event?.green == id &&
                          colony.event!.invited.contains(person.homeId)),
            )
            .toList()
          ..sort((a, b) => a.homeId.compareTo(b.homeId));
    return people;
  }

  String activity(Colony colony) {
    if (kind == InteriorKind.ferryDeck) {
      final ferry = colony.ferryById(id);
      return ferry == null
          ? 'Ferry no longer present'
          : colony.ferryStatus(ferry);
    }
    if (kind == InteriorKind.building) {
      final place = colony.kind(id), people = attendees(colony);
      final workers = people
          .where((p) => p.activity == Activity.working)
          .length;
      return '$workers/${place?.workCapacity ?? 0} working · ${people.length - workers} visitors here';
    }
    final resident = occupant(colony);
    if (resident == null) return 'Awaiting a resident';
    final work = colony.kind(resident.workId);
    return '${resident.name} · ${colony.actorTravelLabel(resident)}'
        '${[Activity.working, Activity.workTravel].contains(resident.activity) && work != null ? ' · ${work.label}' : ''}';
  }

  String whereabouts(Colony colony) {
    final resident = occupant(colony);
    if (resident == null) {
      return 'A new resident can move in along a connected path.';
    }
    if (!resident.arrived) return 'Moving in · awaiting the arrival path';
    if (resident.ferryRide != null) {
      return 'Aboard a passenger ferry · Happiness ${colony.happiness(resident)}';
    }
    if (occupied(colony)) {
      return 'Inside this house · Happiness ${colony.happiness(resident)}';
    }
    final target = colony.kind(resident.destination);
    return 'In town at ${resident.cell.x + 1}, ${resident.cell.y + 1}'
        '${target == null ? '' : ' · destination: ${target.label}'}'
        ' · Happiness ${colony.happiness(resident)}';
  }

  bool occupied(Colony colony) {
    final resident = occupant(colony);
    return resident != null &&
        resident.active &&
        resident.ferryRide == null &&
        resident.arrived &&
        [Activity.home, Activity.resting].contains(resident.activity) &&
        !ResidentPresentation.outside(resident, colony.world);
  }
}

class InteriorObject {
  final String sprite, label;
  final Cell cell;
  final String? emptySprite;
  const InteriorObject(this.sprite, this.label, this.cell, {this.emptySprite});
}

class InteriorPlan {
  final InteriorKind kind;
  final int variant, serviceStock;
  final Place? place;
  final Season season;
  final bool celebrating, studyDisplay;
  final RoomFurnishings? furnishings;
  final String? owner;
  final int roomRevision;
  const InteriorPlan(
    this.kind, {
    this.variant = 0,
    this.serviceStock = 0,
    this.place,
    this.season = Season.summer,
    this.celebrating = false,
    this.studyDisplay = false,
    this.furnishings,
    this.owner,
    this.roomRevision = 0,
  });
  factory InteriorPlan.forTarget(
    InteriorTarget target,
    Colony colony, {
    bool defaults = false,
  }) => InteriorPlan(
    target.kind,
    studyDisplay:
        !defaults &&
        (colony.journal?.enabled ?? false) &&
        [Place.readingRoom, Place.archive].contains(colony.kind(target.id)),
    furnishings: defaults ? null : colony.rooms,
    owner: target.id,
    roomRevision: defaults ? 0 : colony.rooms?.revision ?? 0,
    variant:
        Appearance.identityHash('${colony.world.seed}:${target.id}:room') %
        houseLayouts.length,
    place: colony.kind(target.id),
    serviceStock: colony.servicePortions?.call(target.id) ?? 0,
    season: colony.season,
    celebrating:
        colony.kind(target.id) == Place.festivalGarden &&
        colony.event?.green == target.id &&
        colony.event?.state == 'active' &&
        target.attendees(colony).any((p) => p.activity == Activity.gathering),
  );
  bool get ship =>
      kind == InteriorKind.shipDeck || kind == InteriorKind.ferryDeck;
  int get width => ship ? 9 : 11;
  int get height => ship ? 15 : 9;
  static final sprites = {
    ...MineArt.sprites,
    ...RuinArt.sprites,
    ...RoomArt.sprites,
    ...JourneyArt.props.keys,
    'interior-floor',
    'interior-wall',
    'interior-window',
    'interior-door',
    'interior-bed',
    'interior-chest',
    'interior-barrel',
    'interior-rope',
    'interior-stairs',
    for (final list in [
      ...houseLayouts,
      ...buildingObjects.values,
      deckObjects,
      ferryObjects,
    ])
      for (final object in list) ...[
        object.sprite,
        if (object.emptySprite != null) object.emptySprite!,
      ],
  };
  static const homeDetails = [
    InteriorObject('civic-detail-r29-c027', 'Low seat', Cell(2, 1)),
    InteriorObject('civic-detail-r29-c028', 'Cushioned seat', Cell(8, 1)),
  ];
  static const houseObjects = [
    ...homeDetails,
    InteriorObject('interior-bed', 'Bed', Cell(2, 2)),
    InteriorObject('reading-hearth', 'Hearth', Cell(8, 2)),
    InteriorObject('court-table', 'Table', Cell(5, 3)),
    InteriorObject('court-stool', 'Stool', Cell(5, 4)),
    InteriorObject('reading-bookcase', 'Bookcase', Cell(2, 5)),
    InteriorObject('interior-chest', 'Chest', Cell(8, 5)),
    InteriorObject('reading-lantern', 'Lantern', Cell(8, 6)),
    InteriorObject('room-closet', 'Closet', Cell(2, 3)),
    InteriorObject('room-pantry', 'Pantry', Cell(8, 4)),
    InteriorObject('room-candle', 'Candle', Cell(3, 6)),
  ];
  static const houseLayouts = [
    houseObjects,
    [
      ...homeDetails,
      InteriorObject('room-double-bed', 'Double bed', Cell(2, 2)),
      InteriorObject('room-closet', 'Closet', Cell(8, 2)),
      InteriorObject('room-cabinet', 'Cabinet', Cell(2, 4)),
      InteriorObject('room-bookcase', 'Bookcase', Cell(8, 4)),
      InteriorObject('court-table', 'Table', Cell(5, 3)),
      InteriorObject('room-chair-a', 'Chair', Cell(4, 3)),
      InteriorObject('room-chair-b', 'Chair', Cell(6, 3)),
      InteriorObject('room-sofa-left', 'Sofa left', Cell(2, 6)),
      InteriorObject('room-sofa-middle', 'Sofa middle', Cell(3, 6)),
      InteriorObject('room-sofa-right', 'Sofa right', Cell(4, 6)),
      InteriorObject('room-candle', 'Candle', Cell(8, 6)),
    ],
    [
      ...homeDetails,
      InteriorObject('interior-bed', 'Bed', Cell(2, 2)),
      InteriorObject('room-pantry', 'Pantry', Cell(8, 2)),
      InteriorObject('room-cabinet', 'Cabinet', Cell(8, 5)),
      InteriorObject('room-closet', 'Closet', Cell(2, 5)),
      InteriorObject('court-table', 'Table', Cell(5, 3)),
      InteriorObject('room-chair-a', 'Chair', Cell(5, 4)),
      InteriorObject('room-chair-b', 'Chair', Cell(6, 3)),
      InteriorObject('room-goblet', 'Tableware', Cell(6, 4)),
      InteriorObject('room-basket', 'Basket', Cell(8, 6)),
      InteriorObject('reading-hearth', 'Hearth', Cell(2, 6)),
      InteriorObject('room-candle', 'Candle', Cell(8, 4)),
    ],
  ];
  static const buildingObjects = {
    Place.tailor: [
      InteriorObject('textile-r26-c006', 'Garment display 1', Cell(1, 1)),
      InteriorObject('textile-r26-c007', 'Garment display 2', Cell(2, 1)),
      InteriorObject('textile-r26-c008', 'Garment display 3', Cell(3, 1)),
      InteriorObject('textile-r26-c009', 'Garment display 4', Cell(4, 1)),
      InteriorObject('textile-r26-c010', 'Garment display 5', Cell(5, 1)),
      InteriorObject('textile-r26-c011', 'Garment display 6', Cell(6, 1)),
      InteriorObject('textile-r26-c012', 'Garment display 7', Cell(7, 1)),
      InteriorObject('textile-r26-c013', 'Garment display 8', Cell(8, 1)),
      InteriorObject('textile-r26-c014', 'Garment display 9', Cell(9, 1)),
      InteriorObject('textile-r26-c015', 'Garment display 10', Cell(1, 2)),
      InteriorObject('textile-r26-c016', 'Garment display 11', Cell(2, 2)),
      InteriorObject('textile-r26-c017', 'Garment display 12', Cell(3, 2)),
      InteriorObject('textile-r26-c018', 'Garment display 13', Cell(4, 2)),
      InteriorObject('textile-r26-c019', 'Garment display 14', Cell(5, 2)),
      InteriorObject('textile-r26-c020', 'Garment display 15', Cell(6, 2)),
      InteriorObject('textile-r27-c000', 'Garment display 16', Cell(7, 2)),
    ],
    Place.washPlace: [
      InteriorObject('water-r32-c007', 'Communal washtub', Cell(3, 2)),
      InteriorObject('water-r32-c006', 'Water vessel', Cell(7, 2)),
    ],
    Place.wardrobe: [
      InteriorObject('textile-r27-c001', 'Garment display 1', Cell(1, 1)),
      InteriorObject('textile-r27-c002', 'Garment display 2', Cell(2, 1)),
      InteriorObject('textile-r27-c003', 'Garment display 3', Cell(3, 1)),
      InteriorObject('textile-r27-c004', 'Garment display 4', Cell(4, 1)),
      InteriorObject('textile-r27-c005', 'Garment display 5', Cell(5, 1)),
      InteriorObject('textile-r27-c006', 'Garment display 6', Cell(6, 1)),
      InteriorObject('textile-r27-c007', 'Garment display 7', Cell(7, 1)),
      InteriorObject('textile-r27-c008', 'Garment display 8', Cell(8, 1)),
      InteriorObject('textile-r27-c009', 'Garment display 9', Cell(9, 1)),
      InteriorObject('textile-r27-c010', 'Garment display 10', Cell(1, 2)),
      InteriorObject('textile-r27-c011', 'Garment display 11', Cell(2, 2)),
      InteriorObject('textile-r28-c001', 'Garment display 12', Cell(3, 2)),
      InteriorObject('textile-r28-c002', 'Garment display 13', Cell(4, 2)),
      InteriorObject('textile-r28-c003', 'Garment display 14', Cell(5, 2)),
      InteriorObject('textile-r29-c006', 'Garment display 15', Cell(6, 2)),
      InteriorObject('textile-r29-c007', 'Garment display 16', Cell(7, 2)),
      InteriorObject('textile-r19-c033', 'Wardrobe chest', Cell(8, 2)),
      InteriorObject('textile-r47-c005', 'Travel napsack', Cell(9, 2)),
    ],

    Place.foragingCamp: [
      InteriorObject(
        'frontier-r09-c009',
        'Collected woodland plant A',
        Cell(2, 2),
      ),
      InteriorObject(
        'frontier-r09-c013',
        'Collected woodland plant B',
        Cell(8, 2),
      ),
      InteriorObject('room-basket', 'Foraging basket', Cell(2, 4)),
      InteriorObject('court-table', 'Sorting table', Cell(8, 4)),
    ],
    Place.rangerLodge: [
      InteriorObject('frontier-r09-c020', 'Woodland specimen C', Cell(2, 2)),
      InteriorObject('frontier-r10-c000', 'Woodland specimen D', Cell(8, 2)),
      InteriorObject('reading-bookcase', 'Field notes', Cell(2, 4)),
      InteriorObject('court-table', 'Ranger desk', Cell(8, 4)),
    ],
    Place.apothecary: [
      InteriorObject(
        'specialist-r04-c026',
        'Care bottle 1',
        Cell(2, 2),
        emptySprite: 'specialist-r04-c027',
      ),
      InteriorObject(
        'specialist-r04-c028',
        'Care bottle 2',
        Cell(4, 2),
        emptySprite: 'specialist-r04-c029',
      ),
      InteriorObject(
        'specialist-r04-c030',
        'Care bottle 3',
        Cell(6, 2),
        emptySprite: 'specialist-r04-c031',
      ),
      InteriorObject(
        'specialist-r04-c032',
        'Care bottle 4',
        Cell(8, 2),
        emptySprite: 'specialist-r04-c033',
      ),
      InteriorObject('court-table', 'Preparation table', Cell(2, 4)),
      InteriorObject('room-cabinet', 'Care supplies', Cell(8, 4)),
    ],
    Place.alchemist: [
      InteriorObject('specialist-r13-c029', 'Alchemy table', Cell(3, 2)),
      InteriorObject('specialist-r14-c032', 'Laboratory book', Cell(7, 2)),
      InteriorObject('room-crate-a', 'Materials crate', Cell(2, 4)),
      InteriorObject('room-crate-b', 'Wares crate', Cell(8, 4)),
    ],
    Place.jeweller: [
      InteriorObject('specialist-r22-c000', 'Mineral sample 1', Cell(1, 1)),
      InteriorObject('specialist-r22-c001', 'Mineral sample 2', Cell(2, 1)),
      InteriorObject('specialist-r22-c002', 'Mineral sample 3', Cell(3, 1)),
      InteriorObject('specialist-r22-c003', 'Mineral sample 4', Cell(4, 1)),
      InteriorObject('specialist-r22-c004', 'Mineral sample 5', Cell(5, 1)),
      InteriorObject('specialist-r22-c005', 'Mineral sample 6', Cell(6, 1)),
      InteriorObject('specialist-r22-c006', 'Mineral sample 7', Cell(7, 1)),
      InteriorObject('court-table', 'Jeweller workbench', Cell(2, 4)),
      InteriorObject('room-crate-b', 'Wares crate', Cell(8, 4)),
    ],
    Place.foodStall: [
      InteriorObject('food-r19-c016', 'Provision display 1', Cell(1, 1)),
      InteriorObject('food-r20-c001', 'Provision display 2', Cell(2, 1)),
      InteriorObject('food-r20-c002', 'Provision display 3', Cell(3, 1)),
      InteriorObject('food-r20-c003', 'Provision display 4', Cell(4, 1)),
      InteriorObject('food-r20-c004', 'Provision display 5', Cell(5, 1)),
      InteriorObject('food-r20-c005', 'Provision display 6', Cell(6, 1)),
      InteriorObject('food-r20-c006', 'Provision display 7', Cell(7, 1)),
      InteriorObject('food-r20-c007', 'Provision display 8', Cell(8, 1)),
      InteriorObject('food-r20-c008', 'Provision display 9', Cell(9, 1)),
      InteriorObject('food-r20-c009', 'Provision display 10', Cell(1, 2)),
      InteriorObject('food-r20-c010', 'Provision display 11', Cell(2, 2)),
      InteriorObject('food-r20-c011', 'Provision display 12', Cell(3, 2)),
      InteriorObject('food-r20-c012', 'Provision display 13', Cell(4, 2)),
      InteriorObject('food-r20-c013', 'Provision display 14', Cell(5, 2)),
      InteriorObject('food-r20-c014', 'Provision display 15', Cell(6, 2)),
      InteriorObject('food-r20-c015', 'Provision display 16', Cell(7, 2)),
      InteriorObject('food-r20-c016', 'Provision display 17', Cell(8, 2)),
      InteriorObject('food-r20-c017', 'Provision display 18', Cell(9, 2)),
      InteriorObject('food-r20-c018', 'Provision display 19', Cell(1, 3)),
      InteriorObject('food-r20-c019', 'Provision display 20', Cell(2, 3)),
      InteriorObject('court-table', 'Preparation table', Cell(2, 4)),
      InteriorObject('room-basket', 'Serving basket', Cell(8, 4)),
    ],
    Place.communityKitchen: [
      InteriorObject('food-r18-c011', 'Provision display 1', Cell(1, 1)),
      InteriorObject('food-r18-c012', 'Provision display 2', Cell(2, 1)),
      InteriorObject('food-r18-c013', 'Provision display 3', Cell(3, 1)),
      InteriorObject('food-r18-c016', 'Provision display 4', Cell(4, 1)),
      InteriorObject('food-r18-c017', 'Provision display 5', Cell(5, 1)),
      InteriorObject('food-r18-c018', 'Provision display 6', Cell(6, 1)),
      InteriorObject('food-r18-c019', 'Provision display 7', Cell(7, 1)),
      InteriorObject('food-r19-c000', 'Provision display 8', Cell(8, 1)),
      InteriorObject('food-r19-c001', 'Provision display 9', Cell(9, 1)),
      InteriorObject('food-r19-c002', 'Provision display 10', Cell(1, 2)),
      InteriorObject('food-r19-c006', 'Provision display 11', Cell(2, 2)),
      InteriorObject('food-r19-c007', 'Provision display 12', Cell(3, 2)),
      InteriorObject('food-r19-c008', 'Provision display 13', Cell(4, 2)),
      InteriorObject('food-r19-c009', 'Provision display 14', Cell(5, 2)),
      InteriorObject('food-r19-c010', 'Provision display 15', Cell(6, 2)),
      InteriorObject('food-r19-c011', 'Provision display 16', Cell(7, 2)),
      InteriorObject('food-r19-c012', 'Provision display 17', Cell(8, 2)),
      InteriorObject('food-r19-c013', 'Provision display 18', Cell(9, 2)),
      InteriorObject('food-r19-c014', 'Provision display 19', Cell(1, 3)),
      InteriorObject('food-r19-c015', 'Provision display 20', Cell(2, 3)),
      InteriorObject('court-table', 'Preparation table', Cell(2, 4)),
      InteriorObject('room-basket', 'Serving basket', Cell(8, 4)),
    ],
    Place.bakehouse: [
      InteriorObject('food-r17-c011', 'Provision display 1', Cell(1, 1)),
      InteriorObject('food-r17-c012', 'Provision display 2', Cell(2, 1)),
      InteriorObject('food-r17-c014', 'Provision display 3', Cell(3, 1)),
      InteriorObject('food-r17-c015', 'Provision display 4', Cell(4, 1)),
      InteriorObject('food-r17-c016', 'Provision display 5', Cell(5, 1)),
      InteriorObject('food-r17-c018', 'Provision display 6', Cell(6, 1)),
      InteriorObject('food-r17-c020', 'Provision display 7', Cell(7, 1)),
      InteriorObject('food-r17-c021', 'Provision display 8', Cell(8, 1)),
      InteriorObject('food-r17-c022', 'Provision display 9', Cell(9, 1)),
      InteriorObject('food-r17-c023', 'Provision display 10', Cell(1, 2)),
      InteriorObject('food-r18-c000', 'Provision display 11', Cell(2, 2)),
      InteriorObject('food-r18-c001', 'Provision display 12', Cell(3, 2)),
      InteriorObject('food-r18-c002', 'Provision display 13', Cell(4, 2)),
      InteriorObject('food-r18-c003', 'Provision display 14', Cell(5, 2)),
      InteriorObject('food-r18-c004', 'Provision display 15', Cell(6, 2)),
      InteriorObject('food-r18-c005', 'Provision display 16', Cell(7, 2)),
      InteriorObject('food-r18-c006', 'Provision display 17', Cell(8, 2)),
      InteriorObject('food-r18-c007', 'Provision display 18', Cell(9, 2)),
      InteriorObject('food-r18-c008', 'Provision display 19', Cell(1, 3)),
      InteriorObject('food-r18-c010', 'Provision display 20', Cell(2, 3)),
      InteriorObject('court-table', 'Preparation table', Cell(2, 4)),
      InteriorObject('room-basket', 'Serving basket', Cell(8, 4)),
    ],
    Place.festivalGarden: [
      InteriorObject('festival-r28-c027', 'Festival light B', Cell(8, 6)),
      InteriorObject('festival-r26-c026', 'Spring stems', Cell(1, 1)),
      InteriorObject('festival-r26-c027', 'Summer stems', Cell(2, 1)),
      InteriorObject('festival-r26-c028', 'Autumn stems', Cell(3, 1)),
      InteriorObject('festival-r27-c026', 'Ribbon stand', Cell(4, 1)),
      InteriorObject('festival-r27-c027', 'Clover ornament', Cell(5, 1)),
      InteriorObject('festival-r27-c028', 'Harvest ornament', Cell(6, 1)),
      InteriorObject('festival-r27-c029', 'Potted flowers', Cell(7, 1)),
      InteriorObject('festival-r27-c032', 'Branch planting', Cell(8, 1)),
      InteriorObject('festival-r28-c026', 'Festival light A', Cell(2, 6)),
      InteriorObject('festival-r46-c026', 'Heraldic banner 1', Cell(9, 1)),
      InteriorObject('festival-r46-c027', 'Heraldic banner 2', Cell(1, 2)),
      InteriorObject('festival-r46-c028', 'Heraldic banner 3', Cell(2, 2)),
      InteriorObject('festival-r46-c029', 'Heraldic banner 4', Cell(3, 2)),
      InteriorObject('festival-r46-c030', 'Heraldic banner 5', Cell(4, 2)),
      InteriorObject('festival-r46-c031', 'Heraldic banner 6', Cell(5, 2)),
      InteriorObject('festival-r46-c032', 'Heraldic banner 7', Cell(6, 2)),
      InteriorObject('festival-r46-c033', 'Heraldic banner 8', Cell(7, 2)),
      InteriorObject('festival-r46-c034', 'Heraldic banner 9', Cell(8, 2)),
      InteriorObject('festival-r46-c035', 'Heraldic banner 10', Cell(9, 2)),
      InteriorObject('festival-r46-c036', 'Heraldic banner 11', Cell(1, 3)),
      InteriorObject('festival-r46-c037', 'Heraldic banner 12', Cell(2, 3)),
      InteriorObject('court-stool', 'Garden seat', Cell(2, 4)),
      InteriorObject('court-stool', 'Garden seat', Cell(8, 4)),
    ],
    Place.windmill: [
      InteriorObject('craft-hoe', 'Grain rake', Cell(2, 2)),
      InteriorObject('room-crate-a', 'Mill supplies', Cell(8, 2)),
      InteriorObject('court-table', 'Miller’s table', Cell(5, 3)),
      InteriorObject('room-basket', 'Provision basket', Cell(8, 6)),
    ],
    Place.pyramidalHall: [
      InteriorObject('civic-detail-r24-c026', 'Portrait bust', Cell(2, 1)),
      InteriorObject('civic-detail-r24-c027', 'Civic statue', Cell(4, 1)),
      InteriorObject('civic-detail-r24-c028', 'Carved bust', Cell(6, 1)),
      InteriorObject('civic-detail-r26-c029', 'Framed panel', Cell(8, 1)),
      InteriorObject('civic-column', 'Hall column', Cell(2, 2)),
      InteriorObject('court-table', 'Gathering table', Cell(5, 3)),
      InteriorObject('civic-torch', 'Hall light', Cell(8, 2)),
      InteriorObject('room-bookcase', 'Town records', Cell(8, 6)),
    ],
    Place.domedPavilion: [
      InteriorObject('civic-detail-r26-c030', 'Display board', Cell(2, 1)),
      InteriorObject('civic-detail-r26-c031', 'Round display', Cell(4, 1)),
      InteriorObject('civic-detail-r26-c032', 'Display pointer', Cell(6, 1)),
      InteriorObject('civic-detail-r26-c048', 'Patterned panel', Cell(8, 1)),
      InteriorObject('court-shrub', 'Pavilion planting', Cell(2, 2)),
      InteriorObject('court-table', 'Shared table', Cell(5, 3)),
      InteriorObject('room-chair-a', 'Seat', Cell(2, 4)),
      InteriorObject('round3-teapot', 'Teapot', Cell(8, 6)),
    ],
    Place.terracedShrine: [
      InteriorObject('civic-bell', 'Gathering bell', Cell(2, 2)),
      InteriorObject('civic-torch', 'Shrine light', Cell(8, 2)),
      InteriorObject('court-stool', 'Seat', Cell(2, 4)),
      InteriorObject('room-cabinet', 'Civic supplies', Cell(8, 6)),
    ],
    Place.fortifiedGate: [
      InteriorObject('civic-detail-r26-c049', 'Civic figurine', Cell(2, 1)),
      InteriorObject('civic-detail-r29-c026', 'Stone basin', Cell(4, 1)),
      InteriorObject('civic-detail-r29-c027', 'Low seat', Cell(6, 1)),
      InteriorObject('civic-detail-r29-c028', 'Cushioned seat', Cell(8, 1)),
      InteriorObject('civic-column', 'Courtyard column', Cell(2, 2)),
      InteriorObject('gate-sign', 'Town sign', Cell(8, 2)),
      InteriorObject('court-table', 'Meeting table', Cell(5, 3)),
      InteriorObject('civic-torch', 'Courtyard light', Cell(8, 6)),
    ],
    Place.stoneRetreat: [
      InteriorObject('civic-detail-r29-c029', 'Serving bench', Cell(2, 1)),
      InteriorObject('civic-detail-r29-c030', 'Storage bench', Cell(4, 1)),
      InteriorObject('civic-detail-r29-c033', 'Slatted screen', Cell(6, 1)),
      InteriorObject('civic-detail-r29-c034', 'Slatted partition', Cell(8, 1)),
      InteriorObject('civic-hatch', 'Cellar hatch', Cell(2, 2)),
      InteriorObject('reading-bookcase', 'Quiet reading shelves', Cell(8, 2)),
      InteriorObject('court-table', 'Reading table', Cell(5, 3)),
      InteriorObject('room-candle', 'Candle', Cell(8, 6)),
    ],
    Place.potteryStall: [
      InteriorObject('stall-urn', 'Urn', Cell(2, 2)),
      InteriorObject('stall-pot', 'Pot', Cell(8, 2)),
      InteriorObject('court-table', 'Potter’s work table', Cell(5, 3)),
      InteriorObject('room-crate-a', 'Workshop supplies', Cell(2, 6)),
    ],
    Place.leatherStall: [
      InteriorObject('stall-hide', 'Stretched hide', Cell(2, 2)),
      InteriorObject('craft-shears', 'Shears', Cell(8, 2)),
      InteriorObject('court-table', 'Leatherworker’s table', Cell(5, 3)),
      InteriorObject('room-crate-a', 'Workshop supplies', Cell(2, 6)),
    ],
    Place.toolStall: [
      InteriorObject('stall-knife', 'Knife', Cell(2, 2)),
      InteriorObject('stall-bucket', 'Bucket', Cell(8, 2)),
      InteriorObject('court-table', 'Toolmaker’s bench', Cell(5, 3)),
      InteriorObject('room-crate-b', 'Workshop wares', Cell(8, 6)),
    ],
    Place.readingRoom: [
      InteriorObject('atlas-desert', 'Desert illustration', Cell(1, 1)),
      InteriorObject('atlas-hills', 'Hills illustration', Cell(2, 1)),
      InteriorObject('atlas-plains', 'Plains illustration', Cell(3, 1)),
      InteriorObject('atlas-camp', 'Camp illustration', Cell(4, 1)),
      InteriorObject('atlas-tent', 'Tent illustration', Cell(5, 1)),
      InteriorObject('atlas-volcano', 'Volcano illustration', Cell(6, 1)),
      InteriorObject('round3-scroll', 'Scroll', Cell(2, 2)),
      InteriorObject('round3-written-scroll', 'Written scroll', Cell(8, 2)),
      InteriorObject('round3-calendar', 'Calendar', Cell(2, 4)),
      InteriorObject('round3-flower-sign', 'Flower sign', Cell(8, 4)),
      InteriorObject('round3-small-table', 'Small table', Cell(5, 3)),
      InteriorObject('round3-padded-chair', 'Padded chair', Cell(2, 6)),
      InteriorObject(
        'round3-stepped-back-chair',
        'Stepped-back chair',
        Cell(8, 6),
      ),
    ],
    Place.musicHall: [
      InteriorObject('round3-guitar', 'Guitar', Cell(2, 2)),
      InteriorObject('round3-balalaika', 'Balalaika', Cell(8, 2)),
      InteriorObject('round3-candelabrum', 'Candelabrum', Cell(2, 4)),
      InteriorObject('round3-hanging-light', 'Hanging light', Cell(8, 4)),
      InteriorObject('round3-furnished-table', 'Furnished table', Cell(5, 3)),
      InteriorObject('round3-fork', 'Fork', Cell(2, 6)),
      InteriorObject('round3-plate', 'Plate', Cell(8, 6)),
    ],
    Place.market: [
      InteriorObject('produce-mushroom', 'Mushroom display', Cell(1, 1)),
      InteriorObject('produce-carrot', 'Carrot display', Cell(2, 1)),
      InteriorObject('produce-apple', 'Apple display', Cell(3, 1)),
      InteriorObject('produce-cherries', 'Cherries display', Cell(4, 1)),
      InteriorObject('produce-pumpkin', 'Pumpkin display', Cell(5, 1)),
      InteriorObject('produce-pear', 'Pear display', Cell(6, 1)),
      InteriorObject('produce-cabbage', 'Cabbage display', Cell(7, 1)),
      InteriorObject('produce-strawberry', 'Strawberry display', Cell(8, 1)),
      InteriorObject('round3-open-chest', 'Open chest', Cell(2, 2)),
      InteriorObject('round3-full-chest', 'Full chest', Cell(8, 2)),
      InteriorObject('round3-mug', 'Mug', Cell(2, 4)),
      InteriorObject('round3-bowl', 'Bowl', Cell(8, 4)),
      InteriorObject('round3-bottle', 'Bottle', Cell(5, 3)),
      InteriorObject('round3-teapot', 'Teapot', Cell(2, 6)),
      InteriorObject('round3-cooking-pot', 'Cooking pot', Cell(8, 6)),
    ],
    Place.ferryLanding: [
      InteriorObject('ferry-anchor', 'Mooring anchor', Cell(2, 2)),
      InteriorObject('ferry-barrel', 'Dock barrel', Cell(8, 2)),
      InteriorObject('ferry-crate', 'Supplies crate', Cell(8, 4)),
      InteriorObject('court-table', 'Dockkeeper desk', Cell(5, 3)),
    ],
    Place.archive: [
      InteriorObject('civic-ladder', 'Archive ladder', Cell(2, 2)),
      InteriorObject('civic-hatch', 'Records cellar hatch', Cell(8, 2)),
      InteriorObject('room-bookcase', 'Records shelves', Cell(2, 4)),
      InteriorObject('room-cabinet', 'Catalogue cabinet', Cell(8, 4)),
      InteriorObject('court-table', 'Research desk', Cell(5, 3)),
      InteriorObject('civic-torch', 'Reading torch', Cell(8, 6)),
    ],
    Place.civicPalace: [
      InteriorObject('civic-bell', 'Assembly bell', Cell(2, 2)),
      InteriorObject('civic-torch', 'Ceremonial torch', Cell(8, 2)),
      InteriorObject('court-table', 'Council table', Cell(5, 3)),
      InteriorObject('room-cabinet', 'Civic records', Cell(8, 4)),
    ],
    Place.forum: [
      InteriorObject('civic-bell', 'Debate bell', Cell(2, 2)),
      InteriorObject('court-table', 'Forum table', Cell(5, 3)),
      InteriorObject('room-bookcase', 'Town records', Cell(8, 2)),
    ],
    Place.citadel: [
      InteriorObject('civic-torch', 'Hall torch', Cell(2, 2)),
      InteriorObject('civic-ladder', 'Loft ladder', Cell(8, 2)),
      InteriorObject('court-table', 'Meeting table', Cell(5, 3)),
      InteriorObject('interior-chest', 'Town chest', Cell(8, 6)),
    ],
    Place.chapel: [
      InteriorObject('civic-bell', 'Gathering bell', Cell(2, 2)),
      InteriorObject('civic-torch', 'Gathering light', Cell(8, 2)),
      InteriorObject('court-table', 'Shared table', Cell(5, 3)),
      InteriorObject('court-stool', 'Seat', Cell(2, 4)),
      InteriorObject('room-cabinet', 'Supplies', Cell(8, 6)),
    ],
    Place.domedSanctuary: [
      InteriorObject('civic-bell', 'Gathering bell', Cell(2, 2)),
      InteriorObject('civic-torch', 'Gathering light', Cell(8, 2)),
      InteriorObject('court-table', 'Shared table', Cell(5, 3)),
      InteriorObject('court-stool', 'Seat', Cell(2, 4)),
      InteriorObject('room-cabinet', 'Supplies', Cell(8, 6)),
    ],
    Place.steppedShrine: [
      InteriorObject('civic-bell', 'Gathering bell', Cell(2, 2)),
      InteriorObject('civic-torch', 'Gathering light', Cell(8, 2)),
      InteriorObject('court-table', 'Shared table', Cell(5, 3)),
      InteriorObject('court-stool', 'Seat', Cell(2, 4)),
      InteriorObject('room-cabinet', 'Supplies', Cell(8, 6)),
    ],
    Place.pagoda: [
      InteriorObject('civic-bell', 'Gathering bell', Cell(2, 2)),
      InteriorObject('civic-torch', 'Gathering light', Cell(8, 2)),
      InteriorObject('court-table', 'Shared table', Cell(5, 3)),
      InteriorObject('court-stool', 'Seat', Cell(2, 4)),
      InteriorObject('room-cabinet', 'Supplies', Cell(8, 6)),
    ],
    Place.waysideChapel: [
      InteriorObject('civic-bell', 'Gathering bell', Cell(2, 2)),
      InteriorObject('civic-torch', 'Gathering light', Cell(8, 2)),
      InteriorObject('court-table', 'Shared table', Cell(5, 3)),
      InteriorObject('court-stool', 'Seat', Cell(2, 4)),
      InteriorObject('room-cabinet', 'Supplies', Cell(8, 6)),
    ],
    Place.starShrine: [
      InteriorObject('civic-bell', 'Gathering bell', Cell(2, 2)),
      InteriorObject('civic-torch', 'Gathering light', Cell(8, 2)),
      InteriorObject('court-table', 'Shared table', Cell(5, 3)),
      InteriorObject('court-stool', 'Seat', Cell(2, 4)),
      InteriorObject('room-cabinet', 'Supplies', Cell(8, 6)),
    ],
    Place.weaver: [
      InteriorObject('craft-loom', 'Loom', Cell(2, 2)),
      InteriorObject('craft-mannequin', 'Fitting stand', Cell(8, 2)),
      InteriorObject('craft-shears', 'Shears', Cell(2, 4)),
      InteriorObject('room-cabinet', 'Cabinet', Cell(8, 4)),
      InteriorObject('court-table', 'Work table', Cell(5, 3)),
      InteriorObject('room-crate-a', 'Supplies crate', Cell(2, 6)),
      InteriorObject('room-crate-b', 'Wares crate', Cell(8, 6)),
      InteriorObject('craft-sign', 'Workshop sign', Cell(5, 7)),
      InteriorObject('room-candle', 'Candle', Cell(6, 2)),
    ],
    Place.carpenter: [
      InteriorObject('craft-saw', 'Saw', Cell(2, 2)),
      InteriorObject('craft-hammer', 'Hammer', Cell(4, 2)),
      InteriorObject('craft-nails', 'Nails', Cell(6, 2)),
      InteriorObject('craft-chimney', 'Workshop chimney', Cell(8, 2)),
      InteriorObject('court-table', 'Work table', Cell(5, 3)),
      InteriorObject('room-chair-a', 'Chair', Cell(2, 4)),
      InteriorObject('room-cabinet', 'Cabinet', Cell(8, 4)),
      InteriorObject('room-crate-a', 'Supplies crate', Cell(2, 6)),
      InteriorObject('room-crate-b', 'Wares crate', Cell(8, 6)),
      InteriorObject('craft-hanging-sign', 'Workshop sign', Cell(5, 7)),
    ],
    Place.inn: [
      InteriorObject('inn-cheese', 'Cheese display', Cell(1, 1)),
      InteriorObject('inn-meat', 'Meat display', Cell(2, 1)),
      InteriorObject('inn-egg', 'Egg display', Cell(3, 1)),
      InteriorObject('inn-acorn', 'Acorn display', Cell(4, 1)),
      InteriorObject('inn-shrimp', 'Shrimp display', Cell(5, 1)),
      InteriorObject('inn-banana', 'Banana display', Cell(6, 1)),
      InteriorObject('inn-soup', 'Soup display', Cell(7, 1)),
      InteriorObject('inn-rice', 'Rice display', Cell(8, 1)),
      InteriorObject('inn-stew', 'Stew display', Cell(9, 1)),
      InteriorObject('inn-cookie', 'Cookie display', Cell(3, 2)),
      InteriorObject('inn-milk', 'Milk display', Cell(4, 2)),
      InteriorObject('room-cooking-fire', 'Kitchen fire', Cell(8, 2)),
      InteriorObject('room-pantry', 'Pantry', Cell(8, 4)),
      InteriorObject('room-basket', 'Basket', Cell(8, 6)),
      InteriorObject('room-goblet', 'Tableware', Cell(6, 3)),
      InteriorObject('court-table', 'Shared table', Cell(5, 3)),
      InteriorObject('room-chair-a', 'Chair', Cell(4, 3)),
      InteriorObject('room-chair-b', 'Chair', Cell(5, 4)),
      InteriorObject('craft-broom', 'Broom', Cell(2, 4)),
      InteriorObject('room-sofa-left', 'Sofa left', Cell(2, 7)),
      InteriorObject('room-sofa-middle', 'Sofa middle', Cell(3, 7)),
      InteriorObject('room-sofa-right', 'Sofa right', Cell(4, 7)),
      InteriorObject('room-candle', 'Candle', Cell(2, 2)),
    ],
    Place.garden: [
      InteriorObject('craft-shovel', 'Shovel', Cell(2, 2)),
      InteriorObject('craft-hoe', 'Hoe', Cell(4, 2)),
      InteriorObject('craft-rake', 'Rake', Cell(6, 2)),
      InteriorObject('plot-watering-can', 'Watering can', Cell(8, 2)),
      InteriorObject('plot-scarecrow', 'Spare scarecrow', Cell(8, 4)),
      InteriorObject('court-stool', 'Stool', Cell(2, 4)),
      InteriorObject('room-basket', 'Basket', Cell(2, 6)),
      InteriorObject('room-crate-a', 'Produce crate', Cell(8, 6)),
      InteriorObject('craft-sign', 'Farm sign', Cell(5, 7)),
    ],
    Place.mineralWorks: [
      InteriorObject('craft-pickaxe', 'Pickaxe', Cell(2, 2)),
      InteriorObject('craft-shovel', 'Shovel', Cell(4, 2)),
      InteriorObject('craft-nails', 'Nails', Cell(6, 2)),
      InteriorObject('room-candle', 'Candle', Cell(8, 2)),
      InteriorObject('room-cabinet', 'Cabinet', Cell(8, 4)),
      InteriorObject('room-crate-a', 'Supplies crate', Cell(2, 6)),
      InteriorObject('room-crate-b', 'Mineral crate', Cell(8, 6)),
      InteriorObject('craft-hanging-sign', 'Works sign', Cell(5, 7)),
    ],
  };
  static const deckObjects = [
    InteriorObject('ship-mast', 'Mast', Cell(4, 5)),
    InteriorObject('ship-helm', 'Helm', Cell(4, 11)),
    InteriorObject('interior-stairs', 'Cabin hatch', Cell(4, 8)),
    InteriorObject('interior-rope', 'Coiled rope', Cell(2, 6)),
    InteriorObject('interior-barrel', 'Barrel', Cell(6, 7)),
    InteriorObject('interior-chest', 'Cargo chest', Cell(6, 9)),
  ];
  static const ferryObjects = [
    InteriorObject('ferry-anchor', 'Mooring anchor', Cell(4, 4)),
    InteriorObject('ferry-barrel', 'Deck barrel', Cell(2, 7)),
    InteriorObject('ferry-crate', 'Supplies crate', Cell(6, 7)),
    InteriorObject('ship-helm', 'Ferry helm', Cell(4, 11)),
  ];
  String objectSprite(InteriorObject object) {
    if (place != Place.apothecary || object.emptySprite == null) {
      return object.sprite;
    }
    final index = buildingObjects[place]!.indexOf(object);
    return index < serviceStock ? object.sprite : object.emptySprite!;
  }

  bool festivalVisible(String sprite) => switch (sprite) {
    'festival-r28-c026' || 'festival-r28-c027' => celebrating,
    'festival-r26-c026' || 'festival-r27-c027' => season == Season.spring,
    'festival-r26-c027' => season == Season.summer,
    'festival-r26-c028' || 'festival-r27-c028' => season == Season.autumn,
    'festival-r27-c032' => season == Season.winter,
    _ => true,
  };
  String? finish(String type) =>
      owner == null ? null : furnishings?.finish(owner!, type);
  List<InteriorObject> get objects {
    final layout = furnishings?.layouts[owner];
    if (layout == null) {
      if (!studyDisplay) return defaultObjects;
      final used = defaultObjects.map((o) => o.cell).toSet(),
          cells = <Cell>[
            for (var y = 1; y < 8; y++)
              for (var x = 1; x < 10; x++)
                if (RoomArt.inside(Cell(x, y)) && !used.contains(Cell(x, y)))
                  Cell(x, y),
          ],
          props = JourneyArt.props.entries.toList();
      return [
        ...defaultObjects,
        for (var i = 0; i < props.length; i++)
          InteriorObject(props[i].key, props[i].value, cells[i]),
      ];
    }
    return [
      if (!layout.empty) ...defaultObjects,
      for (final e in layout.items.entries)
        for (final p in RoomArt.byId[furnishings!.order(e.key)!.kind]!.pieces)
          InteriorObject(
            p.$1,
            RoomArt.byId[furnishings!.order(e.key)!.kind]!.label,
            Cell(e.value.x + p.$2.x, e.value.y + p.$2.y),
          ),
    ];
  }

  List<InteriorObject> get defaultObjects => switch (kind) {
    InteriorKind.house => houseLayouts[variant % houseLayouts.length],
    InteriorKind.shipDeck => deckObjects,
    InteriorKind.ferryDeck => ferryObjects,
    InteriorKind.building =>
      place == Place.festivalGarden
          ? [
              for (final object in buildingObjects[place]!)
                if (festivalVisible(object.sprite)) object,
            ]
          : buildingObjects[place] ?? const [],
  };
  static const actorCells = [
    Cell(3, 5),
    Cell(4, 5),
    Cell(5, 5),
    Cell(6, 5),
    Cell(7, 5),
    Cell(4, 6),
    Cell(5, 6),
    Cell(6, 6),
  ];
  List<(Resident, Cell)> actors(InteriorTarget target, Colony colony) {
    if (kind == InteriorKind.house) {
      final person = target.occupant(colony);
      return person != null && target.occupied(colony)
          ? [(person, occupantCell)]
          : const [];
    }
    if (kind == InteriorKind.ferryDeck) {
      final people = target.attendees(colony);
      return [
        for (var i = 0; i < people.length && i < 2; i++)
          (people[i], Cell(3 + i * 2, 9)),
      ];
    }
    if (kind != InteriorKind.building) return const [];
    final people = target.attendees(colony);
    return [
      for (var i = 0; i < people.length && i < actorCells.length; i++)
        (people[i], actorCells[i]),
    ];
  }

  bool contains(Cell cell) {
    if (cell.y < 0 || cell.y >= height || cell.x < 0 || cell.x >= width) {
      return false;
    }
    if (!ship) return true;
    final inset = cell.y == 0 || cell.y == 14
        ? 4
        : cell.y == 1 || cell.y == 13
        ? 3
        : cell.y == 2 || cell.y == 12
        ? 2
        : 1;
    return cell.x >= inset && cell.x < width - inset;
  }

  bool edge(Cell cell) =>
      contains(cell) && cell.neighbours.any((next) => !contains(next));
  Cell get occupantCell => const Cell(5, 5);
}
