import 'package:material_ui/material_ui.dart' hide Text;

import 'coin_text.dart';
import 'discovery_dialog.dart';
import 'decision_dialogue.dart';

import 'region.dart';
import 'model.dart';
import 'technology.dart';
import 'rules.dart';

enum RegionalLetter {
  commissions(
    'Trade commissions',
    'civic-commissions',
    'signet-merchant-ledger',
  ),
  posts('Trading-post offers', 'civic-posts', 'signet-ferry-writ'),
  petitions('Local petitions', 'civic-petitions', 'round3-written-scroll');

  const RegionalLetter(this.label, this.action, this.sprite);
  final String label, action, sprite;

  // null hides the notice; a zero count keeps it available without a badge.
  ({int pending, String? summary})? notice(SettlementRegion region) {
    switch (this) {
      case commissions:
        if (region.activeCivicOrder(region.activeId) case final order?) {
          final mandate = order.mandate;
          final sea = mandate == CivicMandate.harbour ? ' by sea' : '';
          return (
            pending: 0,
            summary:
                '${order.delivered} of ${mandate.quantity} ${mandate.good.label.toLowerCase()} delivered$sea.',
          );
        }
        final requests = [
          for (final mandate in region.civicOffers(region.activeId))
            '${mandate.quantity} ${mandate.good.label.toLowerCase()}${mandate == CivicMandate.harbour ? ' by sea' : ''}',
        ];
        if (requests.isEmpty) return null;
        final alternatives = requests.length == 1
            ? requests.single
            : '${requests.take(requests.length - 1).join(', ')} or ${requests.last}';
        return (pending: 1, summary: 'Export $alternatives.');
      case posts:
        final count = region.tradePostSites.take(_postOfferLimit).length;
        return count == 0 ? null : (pending: count, summary: null);
      case petitions:
        if (!region.freeBuild && !_petitionPlans.any(region.hasTechnology)) {
          return null;
        }
        return (
          pending: region.guildSuccessionDue(region.active) ? 1 : 0,
          summary: null,
        );
    }
  }

  static const _postOfferLimit = 3;

  static const _petitionPlans = [
    Technology.floodSurvey,
    Technology.festivalCharter,
    Technology.apprenticeships,
    Technology.harbourOffice,
  ];
}

class CivicMandatesDialog extends StatefulWidget {
  const CivicMandatesDialog(
    this.region,
    this.letter, {
    required this.onChanged,
    required this.onVisitPost,
    super.key,
  });

  final SettlementRegion region;
  final RegionalLetter letter;
  final VoidCallback onChanged;
  final ValueChanged<String> onVisitPost;

  @override
  State<CivicMandatesDialog> createState() => _CivicMandatesDialogState();
}

class _CivicMandatesDialogState extends State<CivicMandatesDialog> {
  @override
  Widget build(BuildContext context) {
    final region = widget.region, town = region.active, site = town.siteId;
    final active = region.activeCivicOrder(site);
    final commissions = widget.letter == RegionalLetter.commissions;
    final mandates = active == null
        ? region.civicOffers(site).toList()
        : [active.mandate];
    final posts = region.tradePostSites
        .take(RegionalLetter._postOfferLimit)
        .toList();
    final postIssues = {
      if (widget.letter == RegionalLetter.posts)
        for (final post in posts) post.id: region.tradePostIssue(post.id),
    };
    final dialogue = switch (widget.letter) {
      RegionalLetter.commissions => [
        for (final mandate in mandates)
          _spoken(
            region.civicAuthority(site, mandate),
            region.mandateLetter(site, mandate),
          ),
      ],
      RegionalLetter.posts => [
        for (final post in posts)
          _spoken(
            region.patronAt(post.id),
            'I can set aside land at ${region.siteName(post)}. Send a charter and let your merchants open a market there.',
          ),
      ],
      RegionalLetter.petitions => _petitionDialogue(town),
    };
    final offers = switch (widget.letter) {
      RegionalLetter.commissions => [
        for (final mandate in mandates)
          DecisionOffer(
            identifier: 'mandate-${mandate.name}',
            title: '${mandate.good.label} · ${mandate.title}',
            terms: [
              (
                'Deliver',
                '${mandate.quantity} ${mandate.good.label}${mandate == CivicMandate.harbour ? ' by sea' : ''} from ${town.name}.',
              ),
              ('Gain', mandate.benefit),
              if (active != null) ...[
                (
                  'Progress',
                  '${active.delivered} of ${mandate.quantity} delivered.',
                ),
                (
                  'If withdrawn',
                  'Lose progress and the completion bonus. Buyers keep goods already delivered.',
                ),
              ],
            ],
          ),
      ],
      RegionalLetter.posts => [
        for (final post in posts)
          DecisionOffer(
            identifier: 'post-${post.id}',
            title: '${region.siteName(post)} · ${post.environment.label}',
            terms: [
              ('Offered by', region.patronAt(post.id).style),
              (
                'Cost',
                region.freeBuild
                    ? 'Free in Creative.'
                    : '${Rules.coins(SettlementRegion.foundingCost)} coins from ${region.capital.name}.',
              ),
              (
                'Gain',
                'A trading post with ${Rules.coins(SettlementRegion.foundingAllocation)} coins in its own treasury.',
              ),
              if (postIssues[post.id] case final issue?) ('Required', issue),
            ],
          ),
      ],
      RegionalLetter.petitions => _initiatives(town),
    };

    return DecisionOffersDialog(
      title: widget.letter.label,
      description: offers.isEmpty
          ? 'There are no open letters for ${town.name}.'
          : switch (widget.letter) {
              RegionalLetter.commissions =>
                'Buyers count your exports when they unload the shipment.',
              RegionalLetter.posts => '',
              RegionalLetter.petitions => town.name,
            },
      offers: offers,
      dialogue: dialogue,
      actions: [
        DecisionUtility(
          label: commissions && active != null
              ? 'Keep commission'
              : 'Back to town',
          sprite: 'interior-door',
          onPressed: () => Navigator.pop(context),
        ),
        if (commissions && active != null)
          FilledButton(
            onPressed: () {
              if (!region.withdrawCivicOrder(site)) return;
              widget.onChanged();
              Navigator.pop(context);
            },
            child: const Text('Withdraw commission'),
          ),
        if (commissions && active == null)
          for (final mandate in mandates)
            FilledButton(
              onPressed: () {
                if (!region.acceptCivicOrder(site, mandate)) return;
                widget.onChanged();
                Navigator.pop(context);
              },
              child: Text(
                mandates.length == 1
                    ? 'Accept commission'
                    : 'Accept ${mandate.title} commission',
              ),
            ),
        if (widget.letter == RegionalLetter.posts)
          for (final post in posts)
            FilledButton(
              onPressed: postIssues[post.id] != null
                  ? null
                  : () {
                      if (!region.charterTradePost(post.id)) return;
                      widget.onChanged();
                      Navigator.pop(context);
                      widget.onVisitPost(post.id);
                    },
              child: Text('Charter ${region.siteName(post)}'),
            ),
      ],
    );
  }

  DecisionLine _spoken(RegionalPatron patron, String words) =>
      (name: patron.style, sprite: patron.sprite, words: words);

  List<DecisionLine> _petitionDialogue(RegionalTown town) {
    final r = widget.region, id = town.siteId;
    bool learned(Technology t) => r.freeBuild || r.hasTechnology(t);
    return [
      if (learned(Technology.floodSurvey))
        _spoken(
          r.patronAt(id),
          'A full cistern is worth a great deal in dry weather. Before the rains, I would sooner see its headwater drawn down.',
        ),
      if (learned(Technology.festivalCharter))
        _spoken(
          r.civicAuthority(id, CivicMandate.weights),
          'Give us room by a working Market and we’ll sell what you can put on the stalls.',
        ),
      if (learned(Technology.apprenticeships))
        _spoken(
          r.civicAuthority(id, CivicMandate.cloth),
          'My apprentices have learned a trade. The guild wants to know whose shop should carry the licence when I step down.',
        ),
      if (learned(Technology.harbourOffice))
        _spoken(
          r.civicAuthority(id, CivicMandate.harbour),
          'The harbour looks different in a gale. Let my boatmen sound the way, or signal your captain to turn for home while there’s time.',
        ),
    ];
  }

  void _act(bool Function() perform) {
    if (!perform()) return;
    widget.onChanged();
    setState(() {});
  }

  Widget _topic(
    String title,
    String id,
    List<(String, String)> terms, {
    required List<Widget> status,
    required List<Widget> actions,
  }) => DecisionOffer(
    identifier: 'petition-$id',
    title: title,
    terms: terms,
    details: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 5,
      children: [...status, if (actions.isNotEmpty) DecisionActions(actions)],
    ),
  );

  Widget _action(String label, bool Function()? perform) => FilledButton(
    onPressed: perform == null ? null : () => _act(perform),
    child: Text(label),
  );

  List<Widget> _initiatives(RegionalTown town) {
    final r = widget.region, c = town.colony, s = r.initiatives(town.siteId);
    final water = r.sluices(town).toList(),
        downstream = r.downstream(town).toList();
    final ships = r.diversions(town).toList(),
        shops = r.guildShops(town).toList();
    final docks = c
        .places(Place.cargoWharf)
        .where(
          (dock) => c.placeAccess(dock.key) != null && c.workers(dock.key) > 0,
        );
    final fairBooked = s?.fairSeason == r.fairSeason(town);
    final hasMarket = !fairBooked && r.canBookFair(town);
    final hasGuildSeat = s != null && c.world.places.containsKey(s.guildSeat);
    final guildDue = r.guildSuccessionDue(town);
    final canChooseGuild = shops.isNotEmpty && (!hasGuildSeat || guildDue);
    String at(Cell cell) => '${cell.x}, ${cell.y}';
    bool learned(Technology t) => r.freeBuild || r.hasTechnology(t);
    return [
      if (learned(Technology.floodSurvey))
        _topic(
          'Watershed rights',
          'watershed-rights',
          [
            (
              'Keep water',
              'A maintained water-edge Cistern shields nearby farms from dry spells.',
            ),
            (
              'Draw down',
              'Spend one prepared charge to reduce flood damage for two days.',
            ),
          ],
          status: [
            if (water.isEmpty)
              const Text('Connect and staff a Cistern beside open water.'),
            if (s != null && s.waterUntil > c.day)
              Text('Downstream protection through Day ${s.waterUntil - 1}.'),
            if (water.isNotEmpty && downstream.isEmpty)
              const Text(
                'A founded town farther down a connected river crossing can share flood relief.',
              ),
          ],
          actions: [
            for (final entry in water) ...[
              _action(
                'Retain at ${at(entry.value)}',
                s?.cistern == entry.key && s?.storeWater == true
                    ? null
                    : () => r.setSluice(town, entry.key),
              ),
              for (final other in [town, ...downstream])
                _action(
                  'Draw down for ${other == town ? 'nearby low ground' : other.name}'
                  '${water.length > 1 ? ' at ${at(entry.value)}' : ''}',
                  town.industry.portions(entry.key) == 0 ||
                          (r.initiatives(other.siteId)?.waterUntil ?? 0) >
                              other.colony.day
                      ? null
                      : () => r.setSluice(town, entry.key, releaseTo: other),
                ),
            ],
          ],
        ),
      if (learned(Technology.festivalCharter))
        _topic(
          'Seasonal trade fair',
          'seasonal-trade-fair',
          [
            (
              'Set aside',
              'Three crates for one visiting merchant each season.',
            ),
            (
              'Gain',
              'Extra earnings on completed Market visits. Unsold crates return at season’s end.',
            ),
          ],
          status: [
            if (fairBooked)
              Text(
                '${s!.merchant!.label} · ${s.fairSales} sold · ${s.fairStock} left',
              )
            else if (s != null && s.fairStock > 0)
              Text(
                'Waiting for room to return ${s.fairStock} ${s.merchant!.good.label}.',
              )
            else if (!hasMarket)
              const Text('A connected Market needs a vendor on duty.'),
          ],
          actions: [
            if (hasMarket)
              for (final merchant in FairMerchant.values)
                _action(
                  'Invite ${merchant.label} · ${r.fairAvailable(town, merchant)}/3 ${merchant.good.label}',
                  r.fairAvailable(town, merchant) < 3
                      ? null
                      : () => r.bookFair(town, merchant),
                ),
          ],
        ),
      if (learned(Technology.apprenticeships))
        _topic(
          'Guild succession',
          'guild-succession',
          [
            (
              'Required',
              'An appointed workshop, 60 productive seconds and at least two days.',
            ),
            (
              'Gain',
              'The workshop that receives the licence gains 15% of base output.',
            ),
          ],
          status: [
            if (shops.isEmpty)
              const Text('Connect a craft workshop to the roads.')
            else if (hasGuildSeat && s.successor)
              Text('Guild licence held by the ${c.kind(s.guildSeat)!.label}.')
            else if (hasGuildSeat && !guildDue)
              Text(
                'Apprentice term · ${s.guildWork.floor()}/60 productive seconds',
              ),
          ],
          actions: [
            if (canChooseGuild) ...[
              if (guildDue)
                _action(
                  'Keep the local apprentice',
                  () => r.keepGuildHeir(town),
                ),
              for (final shop in shops.where((p) => p.key != s?.guildSeat))
                _action(
                  'Name ${c.kind(shop.key)!.label} at ${at(shop.value)}',
                  () => r.chooseGuildSeat(town, shop.key),
                ),
            ],
          ],
        ),
      if (learned(Technology.harbourOffice))
        _topic(
          'Coastal pilotage',
          'coastal-pilotage',
          [
            (
              'Required',
              '36 productive Cargo Wharf seconds. A two-day rescue watch costs one Material.',
            ),
            (
              'Gain',
              'Faster sea travel and the ability to guide or turn back freight. Returned cargo settles at the origin wharf.',
            ),
          ],
          status: [
            if (docks.isEmpty && s?.pilotWharf.isEmpty != false)
              const Text('Connect and staff a Cargo Wharf.'),
            if (s != null && s.pilotWharf.isNotEmpty) ...[
              Text(
                'Pilot training · ${s.seamanship.floor()}/36 productive seconds',
              ),
              if (s.pilotWatch > c.day)
                Text('Rescue watch on duty through Day ${s.pilotWatch - 1}.'),
            ],
          ],
          actions: [
            for (final dock in docks.where(
              (entry) => entry.key != s?.pilotWharf,
            ))
              _action(
                'Train pilots at ${at(dock.value)}',
                () => r.stationPilots(town, dock.key),
              ),
            if (s != null && s.pilotWharf.isNotEmpty) ...[
              if (s.pilotWatch <= c.day)
                _action(
                  'Provision rescue watch · 1 Material',
                  s.seamanship < 36 || town.stock[TradeGood.materials]! == 0
                      ? null
                      : () => r.armPilotWatch(town),
                ),
              for (final ship in ships)
                _action(
                  'Signal ${ship.good.label} shipment home',
                  () => r.divertFreight(town, ship),
                ),
            ],
          ],
        ),
    ];
  }
}
