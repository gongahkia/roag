import 'model.dart';
import 'colony.dart';
import 'region.dart';
import 'rules.dart';

class GuideChoice {
  final Tool? tool;
  final String? action;
  const GuideChoice.build(this.tool) : action = null;
  const GuideChoice.action(this.action) : tool = null;
}

// guidance describes existing state; it never grants money or changes simulation.
class OpeningGuide {
  final String title, message;
  final GuideChoice choice;
  final List<({String label, bool met})> requirements;
  const OpeningGuide(this.title, this.message, this.choice, this.requirements);

  factory OpeningGuide.of(SettlementRegion r) {
    final town = r.active, c = town.colony, w = c.world;
    final needs = <({String label, bool met})>[];
    const back = GuideChoice.action('guide');
    OpeningGuide guide(
      String title,
      String message, [
      GuideChoice choice = back,
    ]) => OpeningGuide(title, message, choice, needs);
    if (r.freeBuild) {
      return guide(
        'Build freely',
        r.researchOnlyConstruction
            ? 'Build with the tools you know. Learn more in the tech tree without spending coins.'
            : 'Creative includes all construction. Open a category to find its tools.',
        const GuideChoice.build(Tool.cottage),
      );
    }
    final village = town.stage != DevelopmentStage.hamlet;
    if (village && r.pendingDiscovery != null) {
      return guide(
        'Choose one discovery',
        'Review each card and choose a benefit for your settlement. The other cards can appear again.',
        const GuideChoice.action('discoveries'),
      );
    }
    if (village && r.hasLandOffer) {
      final fee = r.connectedCharters
          ? SettlementRegion.connectedCharterFee
          : SettlementRegion.foundingCost;
      final money = r.connectedCharters
          ? c.session.money
          : r.capital.colony.session.money;
      needs.add((
        label: 'Treasury · ${Rules.coins(money)}/${Rules.coins(fee)} coins',
        met: money >= fee,
      ));
      return guide(
        'Review the land offer',
        r.connectedCharters
            ? '${r.landOfferReminder}. Survey an adjoining district for ${Rules.coins(fee)} coins. It shares your residents and treasury.'
            : 'Found a separate settlement with its own residents and treasury.',
        const GuideChoice.action('land-offer'),
      );
    }
    if (town.stage.index >= DevelopmentStage.town.index) {
      return guide(
        'Town established',
        'Look for trading-post offers in the Town inbox. Build a Market on a connected road in each village so residents can start trading by land.',
      );
    }

    final plans = c.construction.orders.where((order) => !order.intent.move);
    final queuedHomes = plans.where(
      (o) => o.intent.tool.housingVariant != null,
    );
    final homes = w.cottages.entries
        .where((e) => w.access(e.value) != null && c.usable(e.key))
        .length;
    final goal = village ? 8 : 4;
    final remaining = goal - homes - queuedHomes.length;
    final progress = village ? town.townRequirements : town.villageRequirements;
    final queued = queuedHomes.isEmpty
        ? ''
        : ' · ${queuedHomes.length} planned';
    final arriving = homes >= goal && !progress.first;
    needs.addAll([
      (
        label:
            '${village ? 'Eight' : 'Four'} connected homes · $homes/$goal$queued'
            '${arriving ? ' · waiting for arrivals' : ''}',
        met: progress.first,
      ),
      if (village) ...[
        (label: '120 seconds of work across all residents', met: progress[1]),
        (
          label:
              'A connected Park, Community Hall, Well Court or Fountain Square',
          met: progress[2],
        ),
        (
          label:
              'One delivery or 20 coins from work · ${Rules.coins(c.workEarned)} earned',
          met: progress[3],
        ),
      ] else ...[
        (
          label:
              'Productive work · ${Rules.coins(c.workEarned)}/3 coins earned',
          met: progress[1],
        ),
        (label: 'A staffed, road-connected Market', met: progress[2]),
      ],
    ]);
    OpeningGuide build(Tool tool, String title, String message) {
      if (c.session.money < c.session.charge(Rules.cost(tool.name))) {
        return guide(
          'Recover your building budget',
          'A ${tool.label} costs ${Rules.coins(c.session.charge(Rules.cost(tool.name)))} coins. Let the grant and paid work refill the treasury.',
          const GuideChoice.action('resume'),
        );
      }
      return guide(title, message, GuideChoice.build(tool));
    }

    OpeningGuide waiting(ConstructionOrder order) => guide(
      '${order.label} planned',
      '${c.construction.status(order)} The cost is already reserved. Right-click the plan to cancel it and reclaim the coins.',
    );
    OpeningGuide restore(String id, String building) {
      if (c.status(id)?.usable == false) {
        return r.toolAvailable(Tool.repair)
            ? guide(
                'Repair the $building',
                'Send a mender to the damaged $building.',
                const GuideChoice.build(Tool.repair),
              )
            : guide(
                'Unlock repairs',
                'Study Roadworks to repair the damaged $building.',
                const GuideChoice.action('knowledge'),
              );
      }
      if (!c.usable(id)) {
        return guide(
          'Check the $building',
          'This building is temporarily closed. Inspect it to see what happened.',
        );
      }
      final cell = c.buildingCell(id)!;
      return guide(
        'Reconnect the $building',
        'Extend a path from the arrival lane to the $building at ${cell.x + 1}, ${cell.y + 1}. A road beside it must join the rest of the town.',
        const GuideChoice.build(Tool.path),
      );
    }

    if (homes < goal) {
      final cut = w.cottages.entries
          .where((e) => w.access(e.value) == null || !c.usable(e.key))
          .firstOrNull;
      if (cut != null) return restore(cut.key, 'home');
      if (remaining <= 0) return waiting(queuedHomes.first);
      return build(
        Tool.cottage,
        village ? 'Grow to eight households' : 'Welcome four households',
        'Plan $remaining more ${remaining == 1 ? 'home' : 'homes'} beside the connected path. Click once or drag to lay out a row.',
      );
    }
    if (arriving && progress.skip(1).every((met) => met)) {
      return guide(
        'Households are arriving',
        'The homes are ready. Let the new neighbours walk in from the arrival lane.',
      );
    }
    if (village) {
      if (!progress[2]) {
        const spaces = {
          Place.green,
          Place.hall,
          Place.wellCourt,
          Place.fountainSquare,
        };
        final space = w.places.keys
            .where((id) => spaces.contains(c.kind(id)))
            .firstOrNull;
        if (space != null) return restore(space, c.kind(space)!.label);
        final plan = plans
            .where((o) => spaces.contains(o.intent.tool.place))
            .firstOrNull;
        if (plan != null) return waiting(plan);
        return build(
          Tool.green,
          'Give the town a gathering place',
          'Build a Park beside a connected road so neighbours can meet after work.',
        );
      }
      return guide(
        'Earn Town status',
        'Residents pool their working time. Add paid jobs for idle neighbours or keep the current shifts running.',
      );
    }

    final markets = c.places(Place.market);
    if (markets.isEmpty) {
      final market = plans
          .where((o) => o.intent.tool == Tool.market)
          .firstOrNull;
      if (market != null) return waiting(market);
      final hasWork = c.workplaces.any(
        (e) =>
            (c.kind(e.key)?.income ?? 0) > 0 &&
            c.placeAccess(e.key) != null &&
            c.workSourceAvailable(e.key),
      );
      if (!hasWork) {
        final work = plans
            .where((o) => (o.intent.tool.place?.income ?? 0) > 0)
            .firstOrNull;
        if (work != null) return waiting(work);
        final farm = w.generation?.preset == EnvironmentPreset.caverns
            ? Tool.workshop
            : Tool.garden;
        return build(
          farm,
          'Give residents paid work',
          'Build a ${farm.label} beside the path. Residents find work on their own.',
        );
      }
      return build(
        Tool.market,
        'Open a working Market',
        'Build a Market on the connected path. It needs one resident to arrive and start a shift.',
      );
    }
    if (!progress[2]) {
      final connected = {
        for (final market in markets)
          if (c.placeAccess(market.key) != null) market.key,
      };
      if (connected.isEmpty) return restore(markets.first.key, 'Market');
      final vacancy = connected.any((id) => c.jobs(id) == 0);
      String? cutHome;
      for (final person in c.people.values) {
        final candidate = person.workId == null
            ? vacancy
            : connected.contains(person.workId);
        if (!candidate) continue;
        if (!c.connected(person) || !c.homeUsable(person)) {
          cutHome ??= person.homeId;
          continue;
        }
        return guide(
          'Wait for the Market shift',
          'The Market counts when a resident is on site and working. At night, wait for morning.',
        );
      }
      if (vacancy && queuedHomes.isNotEmpty) return waiting(queuedHomes.first);
      if (vacancy && c.hasSpareStaff) {
        return guide(
          'A Market shift is coming',
          'A neighbour can finish their shift and walk to the Market. One worker stays at the old workplace. At night, wait for morning.',
        );
      }
      if (cutHome != null) return restore(cutHome, 'home');
      return build(
        Tool.cottage,
        'Welcome a Market keeper',
        'No one can leave their post right now. Build a connected Cottage for another worker, or wait for a crew to return.',
      );
    }
    return guide(
      'Earn Village status',
      'Keep the Market staffed while residents earn three coins. Only time spent working earns progress.',
    );
  }
}
