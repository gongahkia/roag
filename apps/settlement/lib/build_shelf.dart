import 'package:flame/components.dart' show Sprite;
import 'package:material_ui/material_ui.dart' hide Text;

import 'build_thumbnail.dart';
import 'coin_text.dart' show Text;
import 'colony.dart';
import 'construction_catalogue.dart';
import 'model.dart';
import 'region.dart';
import 'rules.dart';

const shelfGold = Color(0xffefd197);
const _panel = Color(0xff203228);
const _rim = Color(0xff647659);

String shortCoins(int milli) =>
    Rules.coins(milli).replaceFirst(RegExp(r'\.0$'), '');

String toolCost(Tool tool, bool free) {
  if (free) return 'Free';
  if (tool == Tool.repair) return '1–5 coins';
  final cost = Rules.cost(tool.name);
  if (cost == 0) return 'Free';
  if (tool == Tool.bridge) return '${shortCoins(cost)} per water tile';
  return '${shortCoins(cost)} ${cost == 1000 ? 'coin' : 'coins'}';
}

class ShelfPanel extends StatelessWidget {
  const ShelfPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(4),
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Color(0xff101e17),
      boxShadow: [BoxShadow(color: Color(0x9908110c), offset: Offset(0, 3))],
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(2, 2, 2, 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _panel,
          border: Border.all(color: _rim),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Padding(padding: padding, child: child),
        ),
      ),
    ),
  );
}

class ShelfSprite extends StatelessWidget {
  const ShelfSprite(this.name, {super.key, this.size = 20, this.color});
  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/$name.png',
    width: size,
    height: size,
    color: color,
    filterQuality: FilterQuality.none,
    excludeFromSemantics: true,
  );
}

class ShelfButton extends StatelessWidget {
  const ShelfButton(
    this.label,
    this.onPressed, {
    super.key,
    this.leading,
    this.child,
    this.hint,
    this.primary = false,
    this.selected = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  });
  final String label;
  final VoidCallback? onPressed;
  final Widget? leading, child;
  final String? hint;
  final bool primary, selected;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final button = TextButton(
      style: TextButton.styleFrom(
        shape: const RoundedRectangleBorder(),
        foregroundColor: primary ? const Color(0xff202619) : shelfGold,
        backgroundColor: primary
            ? shelfGold
            : selected
            ? const Color(0xff3b5037)
            : Colors.transparent,
        disabledForegroundColor: const Color(0xffadb1a9),
        disabledBackgroundColor: const Color(0xff3d4840),
        textStyle: const TextStyle(fontFamily: 'BigBlue', fontSize: 13),
        minimumSize: const Size(36, 36),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: padding,
      ),
      onPressed: onPressed,
      child:
          child ??
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 7)],
              Flexible(child: Text(label)),
            ],
          ),
    );
    // Keep the accessible name stable while the pointer rests on a tooltip.
    return Semantics(
      button: true,
      label: label,
      enabled: onPressed != null,
      onTap: onPressed,
      excludeSemantics: true,
      child: hint == null
          ? button
          : Tooltip(message: hint!, excludeFromSemantics: true, child: button),
    );
  }
}

class BuildShelf extends StatelessWidget {
  const BuildShelf({
    super.key,
    required this.region,
    required this.art,
    required this.onSelect,
    required this.onBuild,
  });
  final SettlementRegion region;
  final Map<String, Sprite> art;
  final ValueChanged<Tool> onSelect;
  final VoidCallback onBuild;

  @override
  Widget build(BuildContext context) {
    Widget pick(Tool? tool) {
      final name = tool?.label ?? 'Build';
      final available = tool == null || region.toolAvailable(tool);
      return SizedBox(
        width: 78,
        child: ShelfButton(
          tool == null ? 'Build catalogue' : name,
          tool == null
              ? onBuild
              : available
              ? () => onSelect(tool)
              : null,
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
          selected: tool == null,
          hint: tool == null
              ? 'Browse all available plans'
              : !available
              ? 'Learn $name in the tech tree'
              : tool == Tool.remove
              ? 'Remove buildings and roads (R)'
              : '$name · ${toolCost(tool, region.freeBuild)}',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (tool == null)
                const ShelfSprite('hammer', size: 24, color: shelfGold)
              else
                BuildThumbnail(tool, art, size: 24),
              const SizedBox(height: 5),
              Text(name, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      );
    }

    return ShelfPanel(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final tool in [
            Tool.cottage,
            Tool.path,
            Tool.garden,
            Tool.market,
          ])
            pick(tool),
          pick(null),
          Container(
            width: 1,
            height: 40,
            color: _rim,
            margin: const EdgeInsets.symmetric(horizontal: 4),
          ),
          pick(Tool.remove),
        ],
      ),
    );
  }
}

class ShelfTray extends StatelessWidget {
  const ShelfTray({
    super.key,
    required this.title,
    required this.detail,
    required this.actions,
    this.leading,
    this.warning = false,
  });
  final String title, detail;
  final Widget? leading;
  final List<Widget> actions;
  final bool warning;

  @override
  Widget build(BuildContext context) => ShelfPanel(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    child: SizedBox(
      width: 592,
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: shelfGold, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: warning
                        ? const Color(0xffffb58c)
                        : const Color(0xffe3e6d4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ...actions,
        ],
      ),
    ),
  );
}

class ShelfDialog extends StatelessWidget {
  const ShelfDialog({
    super.key,
    required this.title,
    required this.body,
    this.sprite,
    this.width = 490,
    this.footer,
  });
  final String title;
  final Widget body;
  final String? sprite;
  final double width;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.all(24),
    backgroundColor: Colors.transparent,
    elevation: 0,
    shape: const RoundedRectangleBorder(),
    child: SizedBox(
      width: width,
      child: ShelfPanel(
        padding: const EdgeInsets.fromLTRB(15, 10, 15, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (sprite != null) ...[
                  ShelfSprite(sprite!, color: shelfGold, size: 24),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: const TextStyle(color: shelfGold, fontSize: 18),
                    ),
                  ),
                ),
                ShelfButton(
                  'Close $title',
                  () => Navigator.pop(context),
                  child: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
            const Divider(color: _rim, height: 18),
            Flexible(child: body),
            if (footer != null) ...[const SizedBox(height: 10), footer!],
          ],
        ),
      ),
    ),
  );
}

class BuildCatalogueDialog extends StatefulWidget {
  const BuildCatalogueDialog(this.region, this.art, {super.key});
  final SettlementRegion region;
  final Map<String, Sprite> art;

  @override
  State<BuildCatalogueDialog> createState() => _BuildCatalogueDialogState();
}

class _BuildCatalogueDialogState extends State<BuildCatalogueDialog> {
  late final groups = ConstructionCatalogue.available(widget.region);
  late String category = groups.keys.first;
  String query = '';

  @override
  Widget build(BuildContext context) {
    final matches = query.isEmpty
        ? groups[category]!
        : [
            for (final group in groups.entries)
              for (final tool in group.value)
                if (tool.label.toLowerCase().contains(query) ||
                    group.key.toLowerCase().contains(query))
                  tool,
          ];
    return ShelfDialog(
      title: 'Build',
      sprite: 'hammer',
      width: 656,
      body: SizedBox(
        height: 408,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Search available plans',
                isDense: true,
                prefixIcon: Icon(Icons.search, size: 18),
              ),
              onChanged: (s) => setState(() => query = s.trim().toLowerCase()),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (query.isEmpty) ...[
                    SizedBox(
                      width: 196,
                      child: ListView(
                        primary: false,
                        children: [
                          for (final group in groups.keys)
                            ShelfButton(
                              group,
                              () => setState(() => category = group),
                              selected: group == category,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(group),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: matches.isEmpty
                        ? const Center(
                            child: Text(
                              'No available plan matches. Check the tech tree for unlocks.',
                            ),
                          )
                        : ListView.builder(
                            key: ValueKey((category, query)),
                            primary: false,
                            itemCount: matches.length,
                            itemBuilder: (context, i) {
                              final tool = matches[i];
                              return ShelfButton(
                                tool.label,
                                () => Navigator.pop(context, tool),
                                child: Row(
                                  children: [
                                    BuildThumbnail(tool, widget.art, size: 24),
                                    const SizedBox(width: 10),
                                    Expanded(child: Text(tool.label)),
                                    Text(
                                      toolCost(tool, widget.region.freeBuild),
                                      style: const TextStyle(
                                        color: Color(0xffd4e1bd),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TownButtons extends StatelessWidget {
  const TownButtons(
    this.region, {
    super.key,
    required this.pending,
    required this.paused,
    required this.onAction,
    required this.onPause,
    required this.onSpeed,
    required this.onLetters,
    required this.onChronicle,
    required this.onTreasury,
  });

  final SettlementRegion region;
  final int pending;
  final bool paused;
  final ValueChanged<String> onAction;
  final VoidCallback onPause, onSpeed;
  final VoidCallback? onLetters, onChronicle, onTreasury;

  @override
  Widget build(BuildContext context) {
    final town = region.active, colony = town.colony;
    final population = colony.householdPopulation;
    final coins = shortCoins(colony.session.money);
    final speed = colony.speed;
    final date = '${colony.season.label} · Day ${colony.day}';
    final divider = Container(width: 1, height: 20, color: _rim);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label:
          '${town.name} · ${town.stage.label} · $date · ${colony.weather.label} · '
          '$population ${population == 1 ? 'person' : 'people'} · '
          '$pending pending ${pending == 1 ? 'letter' : 'letters'}',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: ShelfPanel(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Semantics(
                      identifier: 'region-button-${region.activeId}',
                      child: ShelfButton(
                        'Town menu',
                        () => onAction('town'),
                        hint: '${town.name} · ${town.stage.label}',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const ShelfSprite('hall', color: shelfGold),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                town.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.arrow_drop_down, size: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                  divider,
                  ShelfButton(
                    'Treasury: $coins coins',
                    onTreasury,
                    hint: 'Treasury · $coins coins',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const ShelfSprite('coin', size: 16),
                        const SizedBox(width: 6),
                        Text(
                          coins,
                          style: const TextStyle(color: Color(0xfff5ecd6)),
                        ),
                      ],
                    ),
                  ),
                  ShelfButton(
                    'Townsfolk',
                    () => onAction('people'),
                    hint:
                        'Home residents · ${colony.people.length}\nFamily members · ${population - colony.people.length}\nEach home can send one worker.',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const ShelfSprite('resident', color: Color(0xffc1dca9)),
                        const SizedBox(width: 5),
                        Text(
                          '$population',
                          style: const TextStyle(color: Color(0xfff5ecd6)),
                        ),
                      ],
                    ),
                  ),
                  ShelfButton(
                    'Town chronicle',
                    onChronicle,
                    hint: '$date · ${colony.weather.label} · ${colony.phase}',
                    child: Text(date, style: const TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          ShelfPanel(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ShelfButton(
                  'Town inbox',
                  onLetters,
                  hint: pending > 0 ? '$pending pending' : 'Town noticeboard',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const ShelfSprite(
                        'round3-written-scroll',
                        color: shelfGold,
                      ),
                      const SizedBox(width: 6),
                      const Text('Letters'),
                      if (pending > 0) ...[
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          color: const Color(0xffa6442b),
                          child: Text(
                            '$pending',
                            style: const TextStyle(
                              color: Color(0xfffcf1d7),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                divider,
                ShelfButton(
                  paused ? 'Resume time' : 'Pause time',
                  onPause,
                  hint: paused ? 'Resume at $speed×' : 'Pause time',
                  child: Icon(
                    paused ? Icons.play_arrow : Icons.pause,
                    size: 20,
                    color: paused ? shelfGold : const Color(0xfff3eddc),
                  ),
                ),
                ShelfButton(
                  '$speed×',
                  onSpeed,
                  hint: 'Change speed · 1×, 2× or 4×',
                  selected: paused,
                  child: Text('$speed×', style: const TextStyle(fontSize: 14)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TownMenu extends StatelessWidget {
  const TownMenu(this.region, {super.key});
  final SettlementRegion region;

  @override
  Widget build(BuildContext context) {
    final town = region.active, c = town.colony;
    final tools = [
      ('region', 'Region', 'gate-sign'),
      ('people', 'Townsfolk', 'resident'),
      ('knowledge', 'Tech tree', 'reading-bookcase'),
      ('almanac', 'Almanac', 'signet-archive'),
      ('inbox', 'Letters', 'round3-written-scroll'),
      ('chronicle', 'Chronicle', 'round3-calendar'),
      ('treasury', 'Treasury', 'coin'),
      ('files', 'World files', 'round3-full-chest'),
      if (c.places(Place.ferryLanding).isNotEmpty || c.ferries.isNotEmpty)
        ('ferries', 'Ferries', 'signet-ferry-writ'),
      ('guide', 'Checklist', 'round3-scroll'),
      ('world', 'World info', 'hall'),
    ];
    return ShelfDialog(
      title: town.name,
      sprite: 'hall',
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${town.stage.label} · ${c.season.label} · Day ${c.day} · ${c.weather.label}',
              style: const TextStyle(color: Color(0xffc5d5ac)),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final (action, label, sprite) in tools)
                  SizedBox(
                    width: 214,
                    child: ShelfButton(
                      label,
                      () => Navigator.pop(context, action),
                      selected: true,
                      child: Row(
                        children: [
                          ShelfSprite(
                            sprite,
                            size: 22,
                            color: sprite == 'coin' ? null : shelfGold,
                          ),
                          const SizedBox(width: 10),
                          Text(label),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      footer: Row(
        children: [
          ShelfButton('Inspect', () => Navigator.pop(context, 'inspect')),
          ShelfButton('Controls', () => Navigator.pop(context, 'help')),
          const Spacer(),
          ShelfButton(
            'Back to town',
            () => Navigator.pop(context),
            primary: true,
          ),
        ],
      ),
    );
  }
}
