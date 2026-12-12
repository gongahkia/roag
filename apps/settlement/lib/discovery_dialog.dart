import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Text;

import 'coin_text.dart' show Text;
import 'decision_dialogue.dart';

import 'region.dart';
import 'model.dart';

class DiscoveryDialog extends StatelessWidget {
  final SettlementRegion region;
  final bool celebrate;
  const DiscoveryDialog(this.region, {super.key, this.celebrate = false});

  @override
  Widget build(BuildContext context) {
    final offer = region.pendingDiscovery;
    if (offer != null) {
      return PopScope(
        canPop: false,
        child: _DiscoveryOfferDialog(
          offer,
          celebrate: celebrate,
          unlocks: region.constructionUnlocks,
          describe: region.discoveryDescription,
        ),
      );
    }
    return AlertDialog(
      title: const Text('Seasonal Discoveries'),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                region.freeBuild
                    ? 'Creative includes every discoverable environment. Learn building plans for free in the tech tree.'
                    : region.progression != ProgressionMode.discovery
                    ? (region.researchOnlyConstruction
                          ? 'Building plans are available through the tech tree.'
                          : 'This saved region keeps its original construction catalogue and discovery rules.')
                    : region.usesKnowledge
                    ? 'Your first discovery comes when the founding settlement reaches Village. More follow at milestones and every two seasons.'
                    : 'Keep building. The first discovery comes with Village development or three days; later offers follow every two seasons, plus regional milestones.',
              ),
              if (region.discoveries.isNotEmpty) const SizedBox(height: 12),
              for (final d in region.discoveries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text('${d.label}\n${region.discoveryDescription(d)}'),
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

class _DiscoveryOfferDialog extends StatelessWidget {
  final DiscoveryOffer offer;
  final bool celebrate;
  final List<Tool> Function(Discovery) unlocks;
  final String Function(Discovery) describe;
  const _DiscoveryOfferDialog(
    this.offer, {
    required this.celebrate,
    required this.unlocks,
    required this.describe,
  });

  @override
  Widget build(BuildContext context) {
    return DecisionOffersDialog(
      title: 'Seasonal Discoveries',
      description: 'Choose one lasting opportunity for your region.',
      dialogue: const [
        (
          name: 'The travelling chronicler',
          sprite: 'person-storyteller-body-v1-cream',
          words: 'I bring word from the next towns. Which of these leads shall we follow?',
        ),
      ],
      offers: [
        for (final discovery in offer.choices)
          _DiscoveryOffer(discovery, unlocks(discovery), describe(discovery)),
      ],
      actions: [
        for (final discovery in offer.choices)
          FilledButton(
            onPressed: () => Navigator.pop(context, discovery.id),
            child: Text('Choose ${discovery.label}'),
          ),
      ],
      celebrate: celebrate,
    );
  }
}

class DecisionOffersDialog extends StatelessWidget {
  const DecisionOffersDialog({
    super.key,
    required this.title,
    required this.offers,
    this.description = '',
    this.dialogue = const [],
    this.celebrate = false,
    this.actions = const [],
  });

  final String title, description;
  final List<Widget> offers;
  final List<DecisionLine> dialogue;
  final bool celebrate;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Dialog(
    constraints: const BoxConstraints(maxWidth: 790),
    alignment: Alignment.center,
    insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
    backgroundColor: const Color(0xf2222d25),
    child: Stack(
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 24,
                          color: Color(0xfff3dfad),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        description,
                        style: const TextStyle(color: Color(0xffcbd0b9)),
                      ),
                    ],
                    if (dialogue.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      DecisionDialogue(dialogue),
                    ],
                    for (final offer in offers) ...[
                      const SizedBox(height: 8),
                      const Divider(color: Color(0xff625e45)),
                      offer,
                    ],
                  ],
                ),
              ),
            ),
            if (actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Divider(color: Color(0xff625e45)),
                    DecisionActions(actions),
                  ],
                ),
              ),
          ],
        ),
        if (celebrate)
          const Positioned.fill(
            child: IgnorePointer(child: CoinCelebration(lane: 24)),
          ),
      ],
    ),
  );
}

class DecisionActions extends StatelessWidget {
  const DecisionActions(this.actions, {super.key});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    runSpacing: 4,
    children: actions,
  );
}

class DecisionUtility extends StatelessWidget {
  const DecisionUtility({
    super.key,
    required this.label,
    required this.sprite,
    required this.onPressed,
  });

  final String label, sprite;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    icon: Image.asset(
      'assets/images/$sprite.png',
      width: 24,
      height: 24,
      filterQuality: FilterQuality.none,
      color: const Color(0xffcbd0b9),
      excludeFromSemantics: true,
    ),
  );
}

class _DiscoveryOffer extends StatelessWidget {
  final Discovery discovery;
  final List<Tool> unlocks;
  final String description;
  const _DiscoveryOffer(this.discovery, this.unlocks, this.description);

  @override
  Widget build(BuildContext context) {
    return DecisionOffer(
      identifier: 'discovery-card-${discovery.name}',
      title: discovery.label,
      terms: [('Gain', description)],
      details: unlocks.isNotEmpty
          ? DecisionUtility(
              label: 'View ${unlocks.length} construction unlocks',
              sprite: 'round3-written-scroll',
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => AlertDialog(
                  title: Text('${discovery.label} · construction'),
                  content: SizedBox(
                    width: 420,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final tool in unlocks)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Text('${tool.label}\n${tool.purpose}'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Back to choices'),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}

class DecisionOffer extends StatelessWidget {
  const DecisionOffer({
    super.key,
    required this.identifier,
    required this.title,
    this.terms = const [],
    this.details,
  });

  final String identifier, title;
  final List<(String, String)> terms;
  final Widget? details;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      identifier: identifier,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 7,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xfff3dfad),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            for (final (label, value) in terms)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 92,
                    child: Text(
                      label,
                      style: const TextStyle(color: Color(0xffd9b983)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(value)),
                ],
              ),
            ?details,
          ],
        ),
      ),
    );
  }
}

class CoinCelebration extends StatefulWidget {
  static const duration = Duration(milliseconds: 1650);
  final double lane;
  const CoinCelebration({required this.lane, super.key});

  @override
  State<CoinCelebration> createState() => CoinCelebrationState();
}

class CoinCelebrationState extends State<CoinCelebration>
    with SingleTickerProviderStateMixin {
  late final progress = AnimationController(
    vsync: this,
    duration: CoinCelebration.duration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      progress.value = .24;
    } else if (!progress.isAnimating && progress.value < 1) {
      progress.forward();
    }
  }

  @override
  void dispose() {
    progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(painter: _CoinPainter(progress, widget.lane)),
  );
}

class _CoinPainter extends CustomPainter {
  final Animation<double> progress;
  final double lane;
  _CoinPainter(this.progress, this.lane) : super(repaint: progress);

  static final particles = _scatter();

  static List<(double, double, double, double, double, double)> _scatter() {
    final random = math.Random(481);
    return List.generate(
      38,
      (_) => (
        random.nextDouble() * .21,
        .20 + random.nextDouble() * .76,
        random.nextDouble(),
        random.nextDouble(),
        3 + random.nextDouble() * 6,
        random.nextDouble() * math.pi * 2,
      ),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (progress.value >= 1) return;
    final brush = Paint();
    for (final right in [false, true]) {
      canvas.save();
      canvas.clipRect(
        Rect.fromLTWH(right ? size.width - lane : 0, 0, lane, size.height),
      );
      for (var i = 0; i < particles.length ~/ 2; i++) {
        final (delay, spread, height, lift, radius, angle) =
            particles[i + (right ? particles.length ~/ 2 : 0)];
        final t = (progress.value - delay) / (1 - delay);
        if (t <= 0 || t >= 1) continue;
        final opacity = math.min(1.0, t * 16) * math.min(1.0, (1 - t) * 3);
        final sideways = (lane - 6) * spread * (2 * t - t * t);
        final x = right ? size.width - lane + sideways : lane - sideways;
        final y =
            size.height *
            (.28 +
                height * .29 -
                (.14 + .28 * lift) * math.sin(t * math.pi) +
                .20 * t * t);
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(angle + t * (right ? 4 : -4));
        canvas.scale(.28 + .72 * math.cos(angle + t * 10).abs(), 1);
        brush.color = const Color(0xff8d5423).withValues(alpha: opacity);
        canvas.drawCircle(Offset.zero, radius, brush);
        brush.color = const Color(0xffefb849).withValues(alpha: opacity);
        canvas.drawCircle(Offset(0, -radius * .13), radius * .87, brush);
        brush.color = const Color(0xffffe8a1).withValues(alpha: opacity);
        canvas.drawCircle(Offset(0, -radius * .14), radius * .62, brush);
        brush.color = const Color(0xffbf8435).withValues(alpha: opacity);
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(0, -radius * .13),
            width: radius * .30,
            height: radius * .72,
          ),
          brush,
        );
        canvas.restore();
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CoinPainter oldDelegate) => lane != oldDelegate.lane;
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
