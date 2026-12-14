import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/devhub_theme.dart';

class AmbientBackground extends StatefulWidget {
  final Widget child;
  const AmbientBackground({super.key, required this.child});

  @override
  State<AmbientBackground> createState() => _AmbientBackgroundState();
}

class _AmbientBackgroundState extends State<AmbientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 22),
  )..repeat();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [Color(0xFF071329), Color(0xFF0A1B38), Color(0xFF080F20)]
                    : const [Color(0xFFF8FAFF), Color(0xFFEEF3FB), Color(0xFFFFFFFF)],
              ),
            ),
          ),
          if (isDark)
            Positioned.fill(child: CustomPaint(painter: _GlowPainter(controller.value))),
          widget.child,
        ],
      ),
    );
  }
}

class _GlowPainter extends CustomPainter {
  final double t;
  const _GlowPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    const colors = [DevHubColors.burgundy, DevHubColors.royalBlue, DevHubColors.red];
    for (var i = 0; i < 7; i++) {
      final phase = t * 2 * math.pi + i * 1.55;
      final x = size.width * (.10 + (.80 * (i % 3) / 2)) + math.sin(phase) * 26;
      final y = size.height * (.12 + (.76 * (i % 4) / 3)) + math.cos(phase * .7) * 20;
      final radius = size.shortestSide * .20;
      paint.shader = RadialGradient(
        colors: [colors[i % colors.length].withValues(alpha: .15), Colors.transparent],
      ).createShader(Rect.fromCircle(center: Offset(x, y), radius: radius));
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GlowPainter old) => old.t != t;
}
