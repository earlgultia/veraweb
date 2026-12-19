import 'dart:math' as math;

import 'package:flutter/material.dart';

class LivingBibleSplash extends StatefulWidget {
  const LivingBibleSplash({required this.onFinished, super.key});
  final VoidCallback onFinished;

  @override
  State<LivingBibleSplash> createState() => _LivingBibleSplashState();
}

class _LivingBibleSplashState extends State<LivingBibleSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 4500),
        )
        ..forward().whenComplete(() {
          if (mounted && !_done) {
            _done = true;
            widget.onFinished();
          }
        });
  bool _done = false;

  double _interval(double start, double end, Curve curve) => curve.transform(
    ((_controller.value - start) / (end - start)).clamp(0.0, 1.0),
  );

  void _skip() {
    if (_done) return;
    _done = true;
    _controller.stop();
    widget.onFinished();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _skip,
    child: Scaffold(
      backgroundColor: const Color(0xFF071126),
      body: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _AtmospherePainter(animation: _controller, seed: 42),
            ),
          ),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              final mark = _interval(.56, .77, Curves.easeOutBack);
              final tagline = _interval(.71, .91, Curves.easeOutCubic);
              final poweredBy = _interval(.81, .96, Curves.easeOutCubic);
              Widget letter(int index) {
                const name = 'VERALUME';
                final start = .12 + index * .052;
                final progress = ((t - start) / .105).clamp(0.0, 1.0);
                final eased = Curves.easeOutBack
                    .transform(progress)
                    .clamp(0.0, 1.0);
                final color = Color.lerp(
                  const Color(0xFFB97831),
                  const Color(0xFFFFE8AC),
                  Curves.easeOutCubic.transform(progress),
                )!;
                return Opacity(
                  opacity: Curves.easeOut.transform(progress),
                  child: Transform.translate(
                    offset: Offset(0, 22 * (1 - eased)),
                    child: Transform.scale(
                      scale: .72 + .28 * eased,
                      child: Text(
                        name[index],
                        style: TextStyle(
                          color: color,
                          fontFamily: 'serif',
                          fontSize: 46,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                );
              }

              return Stack(
                fit: StackFit.expand,
                children: [
                  Align(
                    alignment: const Alignment(0, -.02),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Opacity(
                          opacity: mark,
                          child: Transform.scale(
                            scale: .78 + .22 * mark,
                            child: Container(
                              width: 48,
                              height: 48,
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF172239),
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: const Color(
                                    0xFFD9B86C,
                                  ).withValues(alpha: .55),
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(11),
                                child: Image.asset(
                                  'assets/branding/app-icon-source.png',
                                  fit: BoxFit.cover,
                                  cacheWidth: 144,
                                  cacheHeight: 144,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 25),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [for (var i = 0; i < 8; i++) letter(i)],
                          ),
                        ),
                        const SizedBox(height: 17),
                        Container(
                          width: 230 * mark,
                          height: 1.5,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Colors.transparent,
                                Color(0xFFE5C77E),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Opacity(
                          opacity: tagline,
                          child: Transform.translate(
                            offset: Offset(0, 9 * (1 - tagline)),
                            child: const Text(
                              'Let His Word Illuminate Your Life.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFFE8D9B8),
                                fontFamily: 'serif',
                                fontSize: 15,
                                letterSpacing: .35,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Opacity(
                          opacity: poweredBy,
                          child: Transform.translate(
                            offset: Offset(0, 6 * (1 - poweredBy)),
                            child: const Text(
                              'Powered by ArkyByte Technologies',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFFB8B1A2),
                                fontSize: 10,
                                letterSpacing: 1.05,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 22,
                    left: 0,
                    right: 0,
                    child: Opacity(
                      opacity: .48 * (1 - t),
                      child: const Text(
                        'Tap anywhere to continue',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}

class _AtmospherePainter extends CustomPainter {
  _AtmospherePainter({required this.animation, required this.seed})
    : super(repaint: animation);
  final Animation<double> animation;
  final int seed;
  late final List<_StarParticle> _stars = List.generate(22, (index) {
    final random = math.Random(seed + index);
    return _StarParticle(
      x: random.nextDouble(),
      baseY: random.nextDouble(),
      drift: 18 + random.nextDouble() * 34,
      phase: random.nextDouble(),
      radius: .7 + random.nextDouble() * 1.4,
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final particles = animation.value;
    final progress = Curves.easeOutCubic.transform(
      ((particles - .35) / (.82 - .35)).clamp(0.0, 1.0),
    );
    final center = Offset(size.width / 2, size.height * .47);
    final radius = size.width * .8;
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFE8B85D).withValues(alpha: .28 * progress),
          const Color(0xFF9E6E2D).withValues(alpha: .12 * progress),
          Colors.transparent,
        ],
        stops: const [0, .38, 1],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF071126),
    );
    canvas.drawCircle(center, radius, glow);

    final halo = Paint()
      ..color = const Color(0xFFD9B86C).withValues(alpha: .09 * progress)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var ring = 0; ring < 3; ring++) {
      final ringSize = size.width * (.28 + ring * .13);
      canvas.drawOval(
        Rect.fromCenter(
          center: center.translate(0, 4 + ring * 3),
          width: ringSize * 1.65,
          height: ringSize * .58,
        ),
        halo
          ..color = const Color(
            0xFFD9B86C,
          ).withValues(alpha: (.14 - ring * .035) * progress),
      );
    }

    final beam = Paint()
      ..color = const Color(0xFFFFD887).withValues(alpha: .09 * progress);
    for (var i = 0; i < 9; i++) {
      final angle = -math.pi / 2 + (i - 4) * .22;
      final reach = size.height * (.27 + (i.isEven ? .12 : 0)) * progress;
      final end =
          center + Offset(math.cos(angle) * reach, math.sin(angle) * reach);
      canvas.drawLine(center, end, beam..strokeWidth = i.isEven ? 2 : 1.2);
    }

    final softParticle = Paint();
    final particle = Paint();
    for (final star in _stars) {
      final x = star.x * size.width;
      final y =
          (star.baseY * size.height -
              (particles * star.drift + star.phase * star.drift)) %
          size.height;
      final shimmer =
          .34 + .22 * math.sin(particles * math.pi * 2 + star.phase * 8);
      final color = const Color(
        0xFFFFD887,
      ).withValues(alpha: shimmer.clamp(.12, .62) * progress);
      canvas.drawCircle(
        Offset(x, y),
        star.radius * 2.4,
        softParticle..color = color.withValues(alpha: color.a * .18),
      );
      canvas.drawCircle(Offset(x, y), star.radius, particle..color = color);
    }

    // One brief, soft shooting star adds motion to the galaxy backdrop while
    // keeping the wordmark as the visual focus. It shares the splash timeline.
    final flight = ((particles - .20) / .29).clamp(0.0, 1.0);
    if (particles >= .20 && particles <= .49) {
      final eased = Curves.easeOutCubic.transform(flight);
      final start = Offset(size.width * .91, size.height * .13);
      final finish = Offset(size.width * .37, size.height * .41);
      final head = Offset.lerp(start, finish, eased)!;
      final direction = finish - start;
      final length = direction.distance;
      final tail = head - direction / length * size.width * .15;
      final fade =
          math.sin(math.pi * flight) *
          Curves.easeInOut.transform(((particles - .20) / .05).clamp(0.0, 1.0));
      final streak = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            const Color(0xFFFFD36E).withValues(alpha: .08 * fade),
            const Color(0xFFFFD36E).withValues(alpha: .7 * fade),
            const Color(0xFFFFF4D6).withValues(alpha: fade),
          ],
        ).createShader(Rect.fromPoints(tail, head))
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(tail, head, streak);
      canvas.drawCircle(
        head,
        1.9,
        Paint()..color = const Color(0xFFFFF7E5).withValues(alpha: fade),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AtmospherePainter oldDelegate) =>
      oldDelegate.animation != animation || oldDelegate.seed != seed;
}

class _StarParticle {
  const _StarParticle({
    required this.x,
    required this.baseY,
    required this.drift,
    required this.phase,
    required this.radius,
  });

  final double x;
  final double baseY;
  final double drift;
  final double phase;
  final double radius;
}
