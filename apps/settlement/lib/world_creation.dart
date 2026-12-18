import 'package:material_ui/material_ui.dart' hide Text;

import 'coin_text.dart' show Text;

import 'model.dart';
import 'colony.dart';
import 'region.dart';
import 'resident_identity.dart';
import 'world_generation.dart';

enum PlayMode {
  survival(
    'Survival',
    'Earn coins, research technology and prepare for incidents.',
  ),
  creative(
    'Creative',
    'Build anything for free from the start. Events are non-destructive.',
  );

  final String label, description;
  const PlayMode(this.label, this.description);

  static PlayMode of(SettlementRegion region) =>
      region.freeBuild ? creative : survival;
}

class WorldDraft {
  final String seed;
  final EnvironmentPreset preset;
  final PlayMode mode;
  final bool frontiers;
  const WorldDraft(
    this.seed,
    this.preset, [
    this.mode = PlayMode.survival,
    this.frontiers = false,
  ]);

  // recorded/programmatic drafts retain their catalogue unless creation opts in.
  SettlementRegion createRegion({
    bool guidedConstruction = false,
    bool knowledgeProgression = false,
    bool paidTechnology = false,
    bool ecologicalTerrain = false,
    bool livingTowns = false,
    bool lifeRules = false,
  }) {
    final r = SettlementRegion.fromColony(
      Colony(
          LandscapeSession(
            WorldGeneration.create(seed, preset, ecological: ecologicalTerrain),
          ),
          nativeFrontier: preset.newFrontier,
        )
        ..incidentMode = mode == PlayMode.creative
            ? IncidentMode.peaceful
            : IncidentMode.standard,
      name: !livingTowns || seed == '202'
          ? 'First Hearth'
          : ResidentIdentity.landName(seed, const [
              'Hearth',
              'Rise',
              'Green',
              'Landing',
              'Cross',
              'Well',
              'Fold',
              'Haven',
            ]),
      variedNames: livingTowns,
      expandedNames: livingTowns,
      progression: mode == PlayMode.creative
          ? ProgressionMode.freeBuild
          : ProgressionMode.discovery,
    );
    if (livingTowns) {
      r.enableHouseholdLife(fresh: true);
    }
    if (lifeRules) r.enableLifeRules();
    if (frontiers || preset.newFrontier) r.enableFrontiers();
    if (guidedConstruction || knowledgeProgression || paidTechnology) {
      if (paidTechnology) {
        r.enableResearchConstruction();
      } else {
        r.constructionVersion = knowledgeProgression ? 2 : 1;
      }
      r.journeyVersion = 1;
    }
    return r;
  }
}

// draft controls do not hold or modify the active colony.
class WorldCreationDialog extends StatefulWidget {
  final VoidCallback exportCurrent;
  final List<EnvironmentPreset>? available;
  const WorldCreationDialog({
    required this.exportCurrent,
    this.available,
    super.key,
  });
  @override
  State<WorldCreationDialog> createState() => _WorldCreationDialogState();
}

class _WorldCreationDialogState extends State<WorldCreationDialog> {
  final seed = TextEditingController(text: '202');
  EnvironmentPreset preset = EnvironmentPreset.plains;
  String? error;
  PlayMode mode = PlayMode.survival;
  Iterable<EnvironmentPreset> get environments => mode == PlayMode.creative
      ? EnvironmentPreset.values
      : widget.available ??
            EnvironmentPreset.values.where(
              (p) =>
                  p.index < EnvironmentPreset.pineUplands.index ||
                  p.hasLandscapeVariant,
            );
  @override
  void dispose() {
    seed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Create a new world'),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<PlayMode>(
              initialValue: mode,
              decoration: const InputDecoration(labelText: 'Mode'),
              items: [
                for (final mode in PlayMode.values)
                  DropdownMenuItem(value: mode, child: Text(mode.label)),
              ],
              onChanged: (value) => setState(() {
                mode = value!;
                if (!environments.contains(preset)) preset = environments.first;
              }),
            ),
            const SizedBox(height: 8),
            Text(mode.description),
            const SizedBox(height: 8),
            DropdownButtonFormField<EnvironmentPreset>(
              key: ValueKey(preset),
              initialValue: preset,
              decoration: const InputDecoration(labelText: 'Environment'),
              items: [
                for (final p in environments)
                  DropdownMenuItem(value: p, child: Text(p.label)),
              ],
              onChanged: (p) => setState(() => preset = p!),
            ),
            const SizedBox(height: 12),
            Text(preset.description),
            const SizedBox(height: 12),
            TextField(
              controller: seed,
              maxLength: 64,
              decoration: InputDecoration(
                labelText: 'World seed',
                helperText: 'Numbers or text · same seed, same region and founding land',
                errorText: error,
              ),
            ),
            TextButton(
              onPressed: () => setState(() {
                seed.text = DateTime.now().millisecondsSinceEpoch.toString();
                error = null;
              }),
              child: const Text('Generate seed'),
            ),
            const SizedBox(height: 12),
            const Text(
              'Creating replaces the entire active region and all its towns. Export a copy to return. Opening or cancelling this screen keeps your region.',
              style: TextStyle(color: Color(0xffe1b68d)),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: widget.exportCurrent,
        child: const Text('Export current copy'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Continue existing settlement'),
      ),
      FilledButton(
        onPressed: () {
          try {
            final text = canonicalSeed(seed.text);
            Navigator.pop(context, WorldDraft(text, preset, mode, true));
          } on FormatException catch (e) {
            setState(() => error = e.message);
          }
        },
        child: const Text('Create world'),
      ),
    ],
  );
}

class WorldPreparationDialog extends StatefulWidget {
  final SettlementRegion Function() create;
  final ValueChanged<double>? onProgress;
  final VoidCallback? onFailure;
  final bool browserOverlay;
  const WorldPreparationDialog({
    required this.create,
    this.onProgress,
    this.onFailure,
    this.browserOverlay = false,
    super.key,
  });
  @override
  State<WorldPreparationDialog> createState() => _WorldPreparationDialogState();
}

class _WorldPreparationDialogState extends State<WorldPreparationDialog> {
  double progress = 0;
  bool failed = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => prepare());
  }

  Future<void> prepare() async {
    try {
      widget.onProgress?.call(0);
      final next = widget.create();
      await next.prepareTerrain(
        progress: (value) {
          if (!mounted || (value * 100).floor() == (progress * 100).floor()) {
            return;
          }
          widget.onProgress?.call(value);
          if (widget.browserOverlay) {
            progress = value;
          } else {
            setState(() => progress = value);
          }
        },
      );
      if (mounted) Navigator.pop(context, next);
    } catch (_) {
      if (mounted) {
        widget.onFailure?.call();
        setState(() => failed = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: widget.browserOverlay && !failed
        ? const SizedBox.shrink()
        : AlertDialog(
            title: const Text('Preparing world'),
            content: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    failed
                        ? 'World preparation could not finish. Your current settlement is unchanged.'
                        : 'Preparing unexplored land… ${(progress * 100).floor()}%',
                  ),
                  if (!failed) ...[
                    const SizedBox(height: 16),
                    LinearProgressIndicator(value: progress),
                  ],
                ],
              ),
            ),
            actions: [
              if (failed)
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Return to settlement'),
                ),
            ],
          ),
  );
}
