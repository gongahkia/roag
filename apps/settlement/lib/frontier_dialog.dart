import 'dart:async';

import 'package:flame/components.dart' show Sprite;

import 'ruin_view.dart';
import 'frontier_life_view.dart';

import 'package:material_ui/material_ui.dart';

import 'region.dart';
import 'rules.dart';

class FrontierAction {
  final FrontierFind find;
  final bool visit;
  const FrontierAction(this.find, {this.visit = false});
}

class FrontierDialog extends StatefulWidget {
  final SettlementRegion region;
  final Map<String, Sprite> art;
  final VoidCallback? onChanged;
  final FrontierFind? selected;
  final bool Function(FrontierFind) explore;
  final bool Function(FrontierFind)? restore;
  const FrontierDialog(
    this.region, {
    super.key,
    this.selected,
    this.art = const {},
    this.onChanged,
    required this.explore,
    this.restore,
  });
  @override
  State<FrontierDialog> createState() => _FrontierDialogState();
}

class _FrontierDialogState extends State<FrontierDialog> {
  Timer? refresh;
  String notice = '';
  @override
  void initState() {
    super.initState();
    refresh = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    refresh?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final region = widget.region;
    final finds = region.localFinds.toList()
      ..sort((a, b) {
        final selected = (a == widget.selected ? 0 : 1).compareTo(
          b == widget.selected ? 0 : 1,
        );
        return selected != 0 ? selected : a.id.compareTo(b.id);
      });
    return AlertDialog(
      title: const Text('Frontier discoveries'),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Extend roads into new land to reach ruins, treasure and neighbouring communities.',
              ),
              if (notice.isNotEmpty) Text(notice),
              if (finds.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: Text(
                    'Unlock an adjoining parcel to discover what lies beyond your town.',
                  ),
                ),
              for (final find in finds) ...[
                const Divider(height: 28),
                Row(
                  children: [
                    Image.asset(
                      'assets/images/${find.sprite}.png',
                      width: 36,
                      height: 36,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.none,
                      color: const Color(0xffe4cc92),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        '${find.label} · ${find.focusCell.x + 1}, ${find.focusCell.y + 1}',
                        style: const TextStyle(color: Color(0xffead39b)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  find.localVillage != null
                      ? '${find.localVillage!.homes.where(region.active.colony.world.cottages.containsKey).length} homes · ${find.localVillage!.layout}. '
                            '${region.active.colony.world.pathComponent(region.active.colony.world.arrival).contains(find.localVillage!.root) ? 'Connected to your town.' : 'Independent local lanes; join them to your town with roads.'} '
                            'Click any house to inspect its resident. People use real local jobs and social spaces. '
                            '${find.localVillage!.managed ? 'You are managing further building.' : 'This community can grow toward six homes; building here puts you in charge.'}'
                      : find.kind == FrontierKind.village
                      ? find.villageSite != null
                            ? 'Previously discovered regional village: ${region.towns[find.villageSite]!.name}. Its existing map, residents and progress are preserved.'
                            : 'Reveal an older discovery in an available clearing on this map. Existing buildings and roads are kept.'
                      : '${find.kind == FrontierKind.ruins ? 'Study the remains: ' : 'Open the cache: '}${Rules.coins(region.frontierReward(find))} coins${find.kind == FrontierKind.ruins ? ' and 2 Materials (storage cap 32)' : ''}. Rewards can be collected once.',
                ),
                const SizedBox(height: 8),
                if (!find.claimed && region.frontierIssue(find) != null)
                  Text(
                    region.frontierIssue(find)!,
                    style: const TextStyle(color: Color(0xffd6b797)),
                  ),
                if (find.claimed) const Text('Explored · outcome saved'),
                if (find.ruinTheme != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Restore as ${find.ruinTheme!.tool.label}: ${region.freeBuild ? 'free' : '${Rules.coins(Rules.cost(find.ruinTheme!.tool.name))} coins'}. '
                    'Uses normal construction, residents and Undo/Redo. Exploration rewards are not repeated. Keep the site cell clear and a connected road beside it.',
                  ),
                  if (region.ruinRestored(find))
                    const Text('Restored · civic site on the town map')
                  else if (find.claimed &&
                      region.ruinRestorationIssue(find) != null)
                    Text(region.ruinRestorationIssue(find)!),
                  if (find.claimed &&
                      !region.ruinRestored(find) &&
                      widget.restore != null)
                    FilledButton(
                      onPressed: region.ruinRestorationIssue(find) == null
                          ? () {
                              notice = widget.restore!(find)
                                  ? 'Restored on the town map.'
                                  : 'Restoration could not be completed; the map was kept.';
                              setState(() {});
                            }
                          : null,
                      child: const Text('Restore heritage site'),
                    ),
                ],

                Wrap(
                  spacing: 12,
                  children: [
                    TextButton(
                      onPressed: () =>
                          Navigator.pop(context, FrontierAction(find)),
                      child: Text(
                        find.localVillage != null
                            ? 'View village'
                            : 'Show on map',
                      ),
                    ),
                    if (region.journeyVersion > 0)
                      TextButton(
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => FrontierLifeView(
                            find,
                            region.active.colony.world.seed,
                            widget.art,
                          ),
                        ),
                        child: const Text('Survey landscape'),
                      ),
                    if (region.journeyVersion > 0)
                      TextButton(
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => FrontierLifeView(
                            find,
                            region.active.colony.world.seed,
                            widget.art,
                            district: true,
                          ),
                        ),
                        child: const Text('Survey working district'),
                      ),
                    if (find.claimed && find.kind == FrontierKind.ruins)
                      TextButton(
                        onPressed: () async {
                          final started = await showDialog<bool>(
                            context: context,
                            builder: (_) => RuinView(
                              region: region,
                              find: find,
                              art: widget.art,
                              onChanged: () {
                                widget.onChanged?.call();
                              },
                            ),
                          );
                          if (context.mounted && started == true) {
                            Navigator.pop(context);
                          }
                        },
                        child: const Text('Survey ruins'),
                      ),
                    if (find.villageSite != null)
                      FilledButton(
                        onPressed: () => Navigator.pop(
                          context,
                          FrontierAction(find, visit: true),
                        ),
                        child: const Text('Visit village'),
                      )
                    else if (!find.claimed)
                      FilledButton(
                        onPressed: region.frontierIssue(find) == null
                            ? () {
                                notice = widget.explore(find) ? '' : 'No untouched clearing is available for this older marker. Existing buildings and construction history were kept. Expand new land to find more villages.';
                                setState(() {});
                              }
                            : null,
                        child: Text(switch (find.kind) {
                          FrontierKind.ruins => 'Explore ruins',
                          FrontierKind.treasure => 'Open treasure',
                          FrontierKind.village =>
                            find.localVillage == null
                                ? 'Reveal local village'
                                : 'Meet village',
                        }),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back to town'),
        ),
      ],
    );
  }
}
