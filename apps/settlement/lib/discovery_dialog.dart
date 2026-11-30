import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';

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
                    ? 'Creative includes every discoverable building and environment.'
                    : region.progression != ProgressionMode.discovery
                    ? 'This saved region keeps its original construction catalogue and discovery rules.'
                    : 'Keep building. The first discovery comes with Village development or three days; later offers follow every two seasons, plus regional milestones.',
              ),
              if (region.discoveries.isNotEmpty) const SizedBox(height: 12),
              for (final d in region.discoveries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text('${d.label}\n${d.description}'),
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
  const _DiscoveryOfferDialog(
    this.offer, {
    required this.celebrate,
    required this.unlocks,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      constraints: const BoxConstraints(maxWidth: 1016),
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: LayoutBuilder(
        builder: (context, viewport) {
          final narrow = viewport.maxWidth < 720;
          const minCardWidth = 192.0;
          const gap = 13.0;
          final padding = narrow ? 14.0 : 25.0;
          final totalGaps = gap * (offer.choices.length - 1);
          final lane =
              ((viewport.maxWidth -
                          2 * (padding + 1) -
                          minCardWidth * offer.choices.length -
                          totalGaps) /
                      2)
                  .clamp(17.0, 60.0);
          final innerWidth = math.max(
            0.0,
            viewport.maxWidth - 2 * (lane + padding + 1),
          );
          final cardWidth = ((innerWidth - totalGaps) / offer.choices.length)
              .clamp(minCardWidth, 274.0);
          final scrolls =
              (cardWidth + gap) * offer.choices.length - gap > innerWidth + .5;
          return Stack(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: lane),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xff222d25),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xff7f704d)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x660f130f),
                        blurRadius: 28,
                        offset: Offset(0, 12),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(padding, 24, padding, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: const Text(
                            'Seasonal Discoveries',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 25,
                              color: Color(0xfff3dfad),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Choose one lasting opportunity for your region.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xffcbd0b9),
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 23),
                        ScrollConfiguration(
                          behavior: ScrollConfiguration.of(context).copyWith(
                            dragDevices: {
                              ...ScrollConfiguration.of(context).dragDevices,
                              PointerDeviceKind.mouse,
                            },
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(minWidth: innerWidth),
                              child: IntrinsicHeight(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  spacing: gap,
                                  children: [
                                    for (final discovery in offer.choices)
                                      SizedBox(
                                        width: cardWidth,
                                        child: _DiscoveryCard(
                                          discovery,
                                          unlocks(discovery),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (scrolls)
                          const Padding(
                            padding: EdgeInsets.only(top: 10),
                            child: Text(
                              'Scroll sideways to see every card.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xffcbd0b9)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (celebrate)
                Positioned.fill(
                  child: IgnorePointer(child: CoinCelebration(lane: lane)),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _DiscoveryCard extends StatelessWidget {
  final Discovery discovery;
  final List<Tool> unlocks;
  const _DiscoveryCard(this.discovery, this.unlocks);

  @override
  Widget build(BuildContext context) {
    final (suit, category, accent) = switch (discovery.category) {
      DiscoveryCategory.building => (
        Icons.square_rounded,
        'Building',
        const Color(0xff834834),
      ),
      DiscoveryCategory.infrastructure => (
        Icons.change_history_rounded,
        'Infrastructure',
        const Color(0xff5f5839),
      ),
      DiscoveryCategory.peoples => (
        Icons.favorite,
        'People',
        const Color(0xff863d4b),
      ),
      DiscoveryCategory.biome => (
        Icons.park,
        'Environment',
        const Color(0xff345843),
      ),
      DiscoveryCategory.regional => (
        Icons.diamond,
        'Regional',
        const Color(0xff486055),
      ),
    };
    return Semantics(
      container: true,
      identifier: 'discovery-card-${discovery.name}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xffeee0b8),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: const Color(0xffd0b681)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accent.withValues(alpha: .54)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(13, 11, 13, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(suit, size: 15, color: accent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          category,
                          style: TextStyle(
                            fontSize: 11,
                            color: accent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  Align(
                    alignment: Alignment.center,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xff293229),
                        border: Border.all(color: accent, width: 2),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(11),
                        child: Image.asset(
                          'assets/images/${discovery.icon}.png',
                          width: 48,
                          height: 48,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.none,
                          color: const Color(0xfff3d795),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    discovery.label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xff35291b),
                      fontSize: 17,
                      height: 1.16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    discovery.description,
                    style: const TextStyle(
                      color: Color(0xff413625),
                      fontSize: 12,
                      height: 1.44,
                    ),
                  ),
                  const Spacer(),
                  if (unlocks.isNotEmpty)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xff2c392f),
                      ),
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
                                      padding: const EdgeInsets.only(
                                        bottom: 10,
                                      ),
                                      child: Text(
                                        '${tool.label}\n${tool.purpose}',
                                      ),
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
                      child: Text(
                        'View ${unlocks.length} construction unlocks',
                      ),
                    ),
                  const SizedBox(height: 18),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xff2c392f),
                      foregroundColor: const Color(0xfff9e9bf),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => Navigator.pop(context, discovery.id),
                    child: Text(
                      'Choose',
                      semanticsLabel: 'Choose ${discovery.label}',
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: RotatedBox(
                      quarterTurns: 2,
                      child: Icon(suit, size: 15, color: accent),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CoinCelebration extends StatefulWidget {
  final double lane;
  const CoinCelebration({required this.lane, super.key});

  @override
  State<CoinCelebration> createState() => CoinCelebrationState();
}

class CoinCelebrationState extends State<CoinCelebration>
    with SingleTickerProviderStateMixin {
  late final progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1650),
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
