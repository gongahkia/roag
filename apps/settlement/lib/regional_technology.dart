part of 'region.dart';

extension RegionalTechnology on SettlementRegion {
  void enableResearchConstruction() {
    constructionVersion = 4;
    _refreshStudyOffer();
  }

  void _refreshStudyOffer() {
    final offer = pendingDiscovery;
    if (!researchOnlyConstruction || offer == null) return;
    final remaining = offer.choices.where((choice) {
      final study = choice.tool == null
          ? null
          : constructionResearch(choice.tool!);
      return study == null || !hasTechnology(study);
    }).toList();
    if (remaining.length == offer.choices.length) return;
    // a deferred grant cannot fund a completed study. keep the other choices
    // and the original milestone without consuming the next seasonal draw.
    if (remaining.isEmpty) {
      final replacement = Discovery.values.where(eligibleDiscovery).firstOrNull;
      if (replacement != null) remaining.add(replacement);
    }
    pendingDiscovery = remaining.isEmpty
        ? null
        : DiscoveryOffer(offer.milestone, offer.at, remaining);
  }

  Iterable<Tool> technologyTools(Technology node) sync* {
    yield* node.tools;
    if (node == Technology.founding &&
        capital.colony.world.generation?.preset == EnvironmentPreset.caverns) {
      yield* ConstructionProgression.cavernFoundation;
    }
  }

  Technology? constructionResearch(Tool tool) =>
      ConstructionProgression.cavernFoundation.contains(tool) &&
          capital.colony.world.generation?.preset == EnvironmentPreset.caverns
      ? Technology.founding
      : Technology.byTool[tool];

  bool hasTechnology(Technology node) =>
      node == Technology.founding || _technologies.contains(node);

  int technologyPrice(Technology node) =>
      freeBuild ||
          (!usesPaidTechnology &&
              node.effect.isEmpty &&
              node.furnishings.isEmpty &&
              node.tools.every(toolAvailable))
      ? 0
      : researchOnlyConstruction &&
            discoveries.any(
              (choice) =>
                  choice.tool != null &&
                  constructionResearch(choice.tool!) == node,
            )
      ? node.coins * 4 ~/ 5 * 1000
      : node.cost;

  String discoveryDescription(Discovery choice) {
    final tool = choice.tool;
    if (!researchOnlyConstruction || tool == null) return choice.description;
    final research = constructionResearch(tool)!;
    return 'The letter funds part of ${research.label}, reducing its research price '
        'from ${research.coins} to ${research.coins * 4 ~/ 5} coins.';
  }

  String? technologyPrerequisite(Technology node) {
    final missing = node.requires.where((parent) => !hasTechnology(parent));
    if (missing.isNotEmpty) {
      return 'Requires ${missing.map((parent) => parent.label).join(' and ')}.';
    }
    if (!freeBuild && node.column >= 3) {
      final stage = node.column >= 5
          ? DevelopmentStage.town
          : DevelopmentStage.village;
      if (capital.stage.index < stage.index) {
        return 'Requires a ${stage.label}.';
      }
    }
    return null;
  }

  String? technologyIssue(Technology node) {
    if (hasTechnology(node)) return 'Already learned.';
    final prerequisite = technologyPrerequisite(node);
    if (prerequisite != null) return prerequisite;
    final session = active.colony.session;
    if (session.stroke != null) return 'Finish the current construction first.';
    if (session.money < technologyPrice(node)) {
      return 'The town treasury cannot cover this research yet.';
    }
    return null;
  }

  bool researchTechnology(Technology node) {
    if (technologyIssue(node) != null) return false;
    final price = technologyPrice(node);
    active.colony.session.money -= price;
    _grantTechnology(node);
    _refreshStudyOffer();
    remember(
      'technology-learned',
      activeId,
      price == 0
          ? '${active.name} learned ${node.label}.'
          : '${active.name} funded ${node.label} for ${price ~/ 1000} coins.',
    );
    return true;
  }

  String? signetIssue(Technology? node) {
    if (node != null && (node.signetSprite == null || !hasTechnology(node))) {
      return 'Research this signet first.';
    }
    if (active.signet == node) return 'Already selected.';
    if (!freeBuild && active._signetDay == active.colony.day) {
      return 'You can change the town signet tomorrow.';
    }
    return null;
  }

  bool displaySignet(Technology? node) {
    if (signetIssue(node) != null) return false;
    active._signet = node;
    active._signetDay = active.colony.day;
    remember(
      'signet',
      activeId,
      node == null
          ? '${active.name} put away its town signet.'
          : '${active.name} displayed the ${node.label}.',
    );
    return true;
  }

  bool furnishingAvailable(String id) {
    final research = Technology.byFurnishing[id];
    return (!researchOnlyConstruction && freeBuild) ||
        research == null ||
        hasTechnology(research);
  }

  bool _grantTechnology(Technology node) {
    if (!_technologies.add(node)) return false;
    for (final place in node.output) {
      _researchOutput.update(place, (count) => count + 1, ifAbsent: () => 1);
    }
    return true;
  }
}
