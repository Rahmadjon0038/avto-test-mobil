import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../l10n/app_strings.dart';

/// Saytdagi qoida: 18 ta to'g'ri javob (qisqa testda — savollarning 90 foizi).
bool shouldCelebrate(int correct, int total) =>
    total > 0 && correct >= math.min(18, (total * 0.9).ceil());

/// Sharlar va ikki pastki burchakdan otiladigan konfetti. Bosishlarga xalaqit bermaydi.
void showCelebrationEffects(BuildContext context) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => Positioned.fill(
      child: IgnorePointer(child: _CelebrationEffects(onDone: () => entry.remove())),
    ),
  );
  overlay.insert(entry);
}

class CelebrationBanner extends StatelessWidget {
  const CelebrationBanner({super.key, this.exam = false});

  final bool exam;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF16A34A), Color(0xFF0EA5E9)]),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            strings.t('celebrate_title'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
          ),
          Text(
            strings.t(exam ? 'celebrate_exam' : 'celebrate_ticket'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _CelebrationEffects extends StatefulWidget {
  const _CelebrationEffects({required this.onDone});

  final VoidCallback onDone;

  @override
  State<_CelebrationEffects> createState() => _CelebrationEffectsState();
}

class _CelebrationEffectsState extends State<_CelebrationEffects> with SingleTickerProviderStateMixin {
  static const double _seconds = 4.2;
  late final AnimationController _controller;
  late final List<_Confetti> _confetti;
  late final List<_Balloon> _balloons;

  @override
  void initState() {
    super.initState();
    final random = math.Random();
    final colors = <Color>[
      AppColors.primary,
      const Color(0xFF22C55E),
      const Color(0xFFF59E0B),
      const Color(0xFFEF4444),
      const Color(0xFFA855F7),
      const Color(0xFF06B6D4),
    ];
    Color color() => colors[random.nextInt(colors.length)];
    // Ikki to'lqin, har burchakdan.
    _confetti = <_Confetti>[
      for (final wave in <double>[0, 0.55])
        for (final fromLeft in <bool>[true, false])
          for (var i = 0; i < 44; i++)
            _Confetti(
              fromLeft: fromLeft,
              delay: wave + random.nextDouble() * 0.18,
              vx: 0.15 + random.nextDouble() * 0.75,
              vy: 0.75 + random.nextDouble() * 0.85,
              spin: (random.nextDouble() - 0.5) * 16,
              size: 6 + random.nextDouble() * 6,
              color: color(),
            ),
    ];
    _balloons = <_Balloon>[
      for (var i = 0; i < 9; i++)
        _Balloon(
          x: 0.05 + i * 0.11 + random.nextDouble() * 0.04,
          delay: random.nextDouble() * 0.9,
          speed: 0.34 + random.nextDouble() * 0.18,
          radius: 17 + random.nextDouble() * 9,
          color: color(),
        ),
    ];
    _controller = AnimationController(vsync: this, duration: Duration(milliseconds: (_seconds * 1000).round()))
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onDone();
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => CustomPaint(
        size: Size.infinite,
        painter: _CelebrationPainter(_controller.value * _seconds, _confetti, _balloons),
      ),
    );
  }
}

class _Confetti {
  const _Confetti({
    required this.fromLeft,
    required this.delay,
    required this.vx,
    required this.vy,
    required this.spin,
    required this.size,
    required this.color,
  });

  final bool fromLeft;
  final double delay;
  final double vx;
  final double vy;
  final double spin;
  final double size;
  final Color color;
}

class _Balloon {
  const _Balloon({required this.x, required this.delay, required this.speed, required this.radius, required this.color});

  final double x;
  final double delay;
  final double speed;
  final double radius;
  final Color color;
}

class _CelebrationPainter extends CustomPainter {
  const _CelebrationPainter(this.time, this.confetti, this.balloons);

  final double time;
  final List<_Confetti> confetti;
  final List<_Balloon> balloons;

  @override
  void paint(Canvas canvas, Size size) {
    final fade = (1 - ((time - 3.4) / 0.8)).clamp(0.0, 1.0);
    final paint = Paint();

    for (final balloon in balloons) {
      final t = time - balloon.delay;
      if (t < 0) continue;
      final y = size.height + balloon.radius * 3 - t * balloon.speed * size.height;
      final x = size.width * balloon.x + math.sin(t * 3 + balloon.x * 9) * 8;
      if (y < -60) continue;
      paint.color = balloon.color.withValues(alpha: 0.85 * fade);
      canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: balloon.radius * 1.7, height: balloon.radius * 2.1), paint);
      canvas.drawLine(
        Offset(x, y + balloon.radius * 1.05),
        Offset(x + math.sin(t * 4) * 4, y + balloon.radius * 2.4),
        paint..strokeWidth = 1.2,
      );
    }

    for (final piece in confetti) {
      final t = time - piece.delay;
      if (t < 0) continue;
      // Tez otilib, keyin sekin tushadi: havo qarshiligi bilan.
      final drive = 1 - math.exp(-2.6 * t);
      final dx = piece.vx * size.width * drive * 0.95;
      final x = piece.fromLeft ? dx : size.width - dx;
      final y = size.height - piece.vy * size.height * 0.82 * drive + size.height * 0.16 * t * t;
      if (y > size.height + 20) continue;
      paint.color = piece.color.withValues(alpha: fade);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(piece.spin * t);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: piece.size, height: piece.size * 0.55), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CelebrationPainter oldDelegate) => oldDelegate.time != time;
}
