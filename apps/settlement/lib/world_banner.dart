import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'climate.dart';

class WorldBanner extends StatelessWidget {
  static const duration = Duration(milliseconds: 2700);
  final String title, identifier;
  final Color tint;

  WorldBanner.season(Season season, int year, {super.key})
    : title = '${season.label} · Year $year',
      identifier = 'season-transition',
      tint = switch (season) {
        Season.spring => const Color(0xffc6df9b),
        Season.summer => const Color(0xffeed499),
        Season.autumn => const Color(0xffe9ae87),
        Season.winter => const Color(0xffd2e6ed),
      };

  const WorldBanner.land(String name, {super.key})
    : title = '$name unlocked',
      identifier = 'land-transition',
      tint = const Color(0xffecd39a);

  const WorldBanner.visit(this.title, {super.key})
    : identifier = 'area-transition',
      tint = const Color(0xffecd39a);

  const WorldBanner.connection(this.title, {super.key})
    : identifier = 'land-connection-transition',
      tint = const Color(0xffecd39a);

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: Semantics(
        identifier: identifier,
        liveRegion: true,
        label: title,
        child: ExcludeSemantics(
          child: RepaintBoundary(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: reducedMotion ? Duration.zero : duration,
              builder: (context, progress, _) {
                final strength = reducedMotion
                    ? 1.0
                    : math.min(
                        Curves.easeOut.transform((progress * 5).clamp(0, 1)),
                        Curves.easeInOut.transform(
                          ((1 - progress) * 4).clamp(0, 1),
                        ),
                      );
                return ColoredBox(
                  color: const Color(0xff0b160f)
                      .withValues(alpha: .58 * strength),
                  child: Center(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 24,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            const Color(0xff17241c)
                                .withValues(alpha: .84 * strength),
                            const Color(0xff17241c)
                                .withValues(alpha: .84 * strength),
                            Colors.transparent,
                          ],
                          stops: const [0, .22, .78, 1],
                        ),
                      ),
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: tint.withValues(alpha: strength),
                          fontSize: MediaQuery.sizeOf(context).width < 600
                              ? 23
                              : 40,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
