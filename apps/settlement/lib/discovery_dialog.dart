import 'package:material_ui/material_ui.dart';

import 'region.dart';

class DiscoveryDialog extends StatelessWidget {
  final SettlementRegion region;
  const DiscoveryDialog(this.region, {super.key});
  @override
  Widget build(BuildContext context) {
    final offer = region.pendingDiscovery;
    return AlertDialog(
      title: const Text('Seasonal Discoveries'),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (offer != null) ...[
                const Text(
                  'Choose one lasting opportunity for this region. Take your time; these choices stay the same when you return.',
                ),
                for (final d in offer.choices)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Image.asset(
                                'assets/images/${d.icon}.png',
                                width: 28,
                                height: 28,
                                filterQuality: FilterQuality.none,
                                color: const Color(0xffdbc68c),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  d.label,
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(d.description),
                          const SizedBox(height: 8),
                          Text(
                            '${d.category.name} · ${d.scope}',
                            style: const TextStyle(fontSize: 10),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton(
                              onPressed: () => Navigator.pop(context, d.id),
                              child: Text('Choose ${d.label}'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ] else ...[
                Text(
                  region.progression == ProgressionMode.legacy
                      ? 'This existing region retains its original construction catalogue. You may opt into occasional discoveries; historical milestones grant no backlog.'
                      : region.freeBuild
                      ? 'Free Build provides creative access to every discoverable building and environment.'
                      : 'Keep building. The first discovery comes with Village development or three days; later offers follow every two seasons, plus regional milestones.',
                ),
                if (region.progression != ProgressionMode.discovery)
                  TextButton(
                    onPressed: () => Navigator.pop(context, 'enable'),
                    child: const Text('Enable Seasonal Discoveries'),
                  ),
                if (region.discoveries.isNotEmpty) const SizedBox(height: 12),
                for (final d in region.discoveries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text('${d.label}\n${d.description}'),
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(offer == null ? 'Back to building' : 'Choose later'),
        ),
      ],
    );
  }
}

class SocietyDialog extends StatelessWidget {
  final RegionalTown town;
  const SocietyDialog(this.town, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = town.colony, s = c.society;
    return AlertDialog(
      title: Text('${town.name} · Community'),
      content: SizedBox(
        width: 510,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.concern),
              const SizedBox(height: 12),
              Text(
                'Happiness ${c.happinessMean} · current experiences\nSatisfaction ${s.satisfaction.round()} · lasting confidence\nAnxiety ${s.anxiety.round()} · disruption and insecurity\nCommunity relations ${s.relations.round()} · fair shared opportunities',
              ),
              const SizedBox(height: 12),
              Text(
                'Population ${c.people.length} · ${s.labour} available workers\n${s.employed} with reachable work · ${s.productive} working now\nShared service access ${(s.serviceAccess * 100).round()}%',
              ),
              const SizedBox(height: 12),
              const Text(
                'Build and connect homes, workplaces and shared spaces. Trained protection, shelters and repairs help after trouble. Confidence and cooperation recover gradually; nobody needs individual orders.',
              ),
              const SizedBox(height: 12),
              for (final e in s.communities.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    '${e.key.label} · ${e.value.population} residents\n${e.value.employed}/${e.value.labour} employed · confidence ${e.value.satisfaction.round()}\n${e.key.effect}',
                  ),
                ),
              Text(
                'Concern totals refresh every five simulated seconds. Productive stability: ${((c.societyOutput - 1) * 100).toStringAsFixed(1)}%. Only actual work earns income.',
                style: const TextStyle(fontSize: 10),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back to building'),
        ),
      ],
    );
  }
}
