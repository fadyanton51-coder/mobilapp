import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/devhub_theme.dart';

class NeonCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color glow;

  const NeonCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.glow = DevHubColors.purple,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: dark ? DevHubColors.panel.withValues(alpha: .82) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: glow.withValues(alpha: dark ? .13 : .07),
            blurRadius: 22,
            spreadRadius: 1,
          ),
        ],
        border: Border.all(
          color: glow.withValues(alpha: dark ? .32 : .16),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            padding: padding,
            color: dark ? Colors.white.withValues(alpha: .025) : Colors.white.withValues(alpha: .94),
            child: child,
          ),
        ),
      ),
    );
  }
}
