part of 'colony.dart';

class FamilyMember {
  const FamilyMember(this.name, this.role, this.born, this.lifespan);

  final String name, role;
  final int born, lifespan;

  String relationship(int day) =>
      role == 'child' && day - born >= 6 ? 'grown child' : role;

  List<Object> toJson() => [name, role, born, lifespan];
}

class Household {
  final members = <FamilyMember>[];
  int births = 0, nextBirth = 0, mourningUntil = 0;
  List<Object> toJson() => [
    births,
    nextBirth,
    mourningUntil,
    members.map((m) => m.toJson()).toList(),
  ];
}

class HouseholdLife {
  bool enabled = false;
  int updated = 0;
  final homes = <String, Household>{};

  Map<String, Object> toJson() => {
    'day': updated,
    'homes': {for (final e in homes.entries) e.key: e.value.toJson()},
  };

  void restore(Object? raw, Landscape world, double clock) {
    if (raw == null) return;
    const invalid = FormatException('Invalid household history.');
    final day = (clock / Rules.day).floor() + 1;
    if (raw is! Map<String, dynamic> ||
        raw['day'] is! int ||
        raw['day'] < 0 ||
        raw['day'] > day ||
        raw['homes'] is! Map<String, dynamic>) {
      throw invalid;
    }
    final entries = raw['homes'] as Map<String, dynamic>;
    if (entries.length > world.cottages.length) throw invalid;
    for (final entry in entries.entries) {
      final row = entry.value;
      if (!world.cottages.containsKey(entry.key) ||
          row is! List ||
          row.length != 4 ||
          row[0] is! int ||
          row[0] < 0 ||
          row[0] > day ||
          row[1] is! int ||
          row[1] < 0 ||
          row[1] > day + 12 ||
          row[2] is! int ||
          row[2] < 0 ||
          row[2] > day + 2 ||
          row[3] is! List ||
          row[3].length > 3) {
        throw invalid;
      }
      final house = Household()
        ..births = row[0]
        ..nextBirth = row[1]
        ..mourningUntil = row[2];
      for (final member in row[3]) {
        if (member is! List ||
            member.length != 4 ||
            !ResidentIdentity.validName(member[0]) ||
            !const ['partner', 'elder', 'child'].contains(member[1]) ||
            member[2] is! int ||
            member[2] < -40 ||
            member[2] > day ||
            member[3] is! int ||
            member[3] < 18 ||
            member[3] > 70) {
          throw invalid;
        }
        house.members.add(
          FamilyMember(member[0], member[1], member[2], member[3]),
        );
      }
      homes[entry.key] = house;
    }
    updated = raw['day'];
    enabled = true;
  }
}

extension TownHouseholds on Colony {
  Set<String> get livingNames => {
    for (final person in people.values) person.name,
    for (final visit in visits.values) visit.actor.name,
    for (final house in households.homes.values)
      for (final family in house.members) family.name,
  };

  String newResidentName(Resident person, Set<String> used) {
    final key = '${world.seed}:${person.homeId}';
    final preferred = ResidentIdentity.variedName(
      key,
      surname: person.peopleKind == PeopleKind.human
          ? null
          : person.peopleKind.newName(key).split(' ').last,
    );
    return ResidentIdentity.reserveName(key, preferred, used);
  }

  List<FamilyMember> familyOf(String home) =>
      households.homes[home]?.members ?? const [];

  int get householdPopulation =>
      people.length +
      households.homes.values.fold(
        0,
        (total, house) => total + house.members.length,
      );

  double householdOutput(String home, {Place? workplace}) {
    final house = households.homes[home];
    if (house == null) return 1;
    if (house.mourningUntil > day) return .65;
    return house.members.any((m) => m.role == 'child' && day - m.born >= 6)
        ? (workplace?.craftsWares == true && (apprenticeships?.call() ?? false)
              ? 1.16
              : 1.08)
        : 1;
  }

  FamilyMember _familyMember(
    Resident resident,
    String role,
    int serial,
    int age,
    Set<String> used,
  ) {
    final key = '${world.seed}:${resident.homeId}:$role:$serial';
    final preferred = ResidentIdentity.variedName(
      key,
      surname: resident.name.split(' ').last,
    );
    return FamilyMember(
      ResidentIdentity.reserveName(key, preferred, used),
      role,
      day - age,
      48 + ResidentIdentity.hash(key, 979) % 20,
    );
  }

  void _householdBoundary() {
    if (!households.enabled || households.updated == day) return;
    households.updated = day;
    late final used = {...livingNames, ...?neighbourNames?.call()};
    final food =
        people.values.any(
          (resident) =>
              resident.lastWork >= clock - Rules.day &&
              const [
                Place.garden,
                Place.fishingWharf,
                Place.mushroomFarm,
                Place.pasture,
                Place.chickenCoop,
              ].contains(kind(resident.workId)) &&
              placeAccess(resident.workId) != null,
        ) ||
        places(Place.communityKitchen).any(
          (p) =>
              placeAccess(p.key) != null &&
              (servicePortions?.call(p.key) ?? 0) > 0,
        );
    for (final resident in people.values) {
      if (!resident.arrived) continue;
      final linked = connected(resident) && homeUsable(resident);
      if (!linked && !households.homes.containsKey(resident.homeId)) continue;
      final id = resident.homeId;
      final roll = ResidentIdentity.hash('${world.seed}:$id', 5317);
      final house = households.homes.putIfAbsent(id, () {
        final house = Household()..nextBirth = day + 2 + roll % 7;
        if (roll % 5 < 3) {
          house.members.add(_familyMember(resident, 'partner', 0, 18, used));
        }
        if (roll % 7 == 0) {
          house.members.add(_familyMember(resident, 'elder', 0, 36, used));
        }
        return house;
      });
      if (house.members.where((m) => day - m.born >= m.lifespan).firstOrNull
          case final elder?) {
        _loseRelative(resident, house, elder, 'after a long life');
        continue;
      }
      if (house.members.where((m) => m.role == 'child' && day - m.born == 6)
          case final grown when grown.isNotEmpty) {
        for (final member in grown) {
          onTownNews?.call(
            clock,
            '${member.name} came of age and began helping the household.',
          );
        }
      }
      if (day < house.nextBirth ||
          day < house.mourningUntil ||
          house.members.length >= 3 ||
          !house.members.any((m) => m.role == 'partner') ||
          !linked ||
          !food ||
          !_canWelcomeChild(id)) {
        continue;
      }
      final child = _familyMember(resident, 'child', ++house.births, 0, used);
      house.members.add(child);
      house.nextBirth = day + 7 + roll % 5;
      onTownNews?.call(
        clock,
        '${child.name} was born. The household welcomed a child.',
      );
    }
  }

  bool _canWelcomeChild(String id) {
    if (society.satisfaction >= 54) return true;
    return society.satisfaction >= 49 &&
        (midwifery?.call() ?? false) &&
        _nearbyCare(world.cottages[id]!, needsWorker: false) != null;
  }

  void _householdCrisisLoss(Incident e) {
    if (e.kind == IncidentKind.violentCrime &&
        ResidentIdentity.hash('${world.seed}:${e.id}', 37) % 3 != 0) {
      return;
    }
    final resident = people[e.target], house = households.homes[e.target];
    final member =
        house?.members.where((m) => m.role == 'elder').firstOrNull ??
        house?.members.firstOrNull;
    if (resident == null || house == null || member == null) return;
    _loseRelative(
      resident,
      house,
      member,
      e.kind == IncidentKind.outbreak
          ? 'after falling ill'
          : 'during the attacks',
    );
  }

  void _loseRelative(
    Resident resident,
    Household house,
    FamilyMember member,
    String reason,
  ) {
    house.members.remove(member);
    final home = world.cottages[resident.homeId];
    final supported =
        home != null &&
        const [Place.chapel, Place.councilHouse].any(
          (place) => places(place).any(
            (p) =>
                _nearDistrict(p.value, home, 7) && placeAccess(p.key) != null,
          ),
        );
    house.mourningUntil = day + (supported ? 1 : 2);
    onFamilyLoss?.call(resident, member);
    onTownNews?.call(
      clock,
      '${member.name} died $reason. The household is in mourning.',
    );
  }

  void _visitMourners(Cell chapel) {
    for (final entry in households.homes.entries) {
      final house = entry.value, home = world.cottages[entry.key];
      if (house.mourningUntil > day + 1 &&
          home != null &&
          _nearDistrict(home, chapel, 7) &&
          world.access(home) != null) {
        house.mourningUntil = day + 1;
        final person = people[entry.key];
        if (person != null) {
          onTownNews?.call(
            clock,
            'The priest comforted ${person.name}’s household.',
          );
        }
      }
    }
  }
}
