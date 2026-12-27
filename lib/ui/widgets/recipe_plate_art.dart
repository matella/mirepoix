import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Tactile print-cookbook cover plate that shows real recipe photography when
/// available and falls back smoothly to warm offline ceramic plate art.
class RecipePlateArt extends StatelessWidget {
  const RecipePlateArt({
    super.key,
    required this.accentHex,
    required this.motif,
    this.imageUrl = '',
    this.compact = false,
  });

  final int accentHex;
  final String motif;
  final String imageUrl;
  final bool compact;

  IconData get _icon => switch (motif) {
        'gnocchi' => Icons.spa_outlined,
        'pasta' => Icons.ramen_dining_outlined,
        'tomato' => Icons.local_florist_outlined,
        'aubergine' => Icons.eco_outlined,
        'bread' => Icons.bakery_dining_outlined,
        'tart' => Icons.pie_chart_outline_rounded,
        'eggs' => Icons.breakfast_dining_outlined,
        _ => Icons.restaurant_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final fallback = _buildPlate(context);
    if (imageUrl.trim().isEmpty) return fallback;

    return Image.network(
      imageUrl.trim(),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
      loadingBuilder: (_, child, progress) {
        if (progress == null) return child;
        return fallback;
      },
    );
  }

  Widget _buildPlate(BuildContext context) {
    final c = HeirloomColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = Color(accentHex);
    final plateTint = isDark
        ? Color.lerp(c.surfaceLow, baseColor, 0.24)!
        : Color.lerp(c.canvas, baseColor, 0.42)!;
    final ringColor = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : c.ink.withValues(alpha: 0.14);

    return Container(
      decoration: BoxDecoration(color: plateTint),
      child: Center(
        child: Container(
          width: compact ? 38 : 68,
          height: compact ? 38 : 68,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c.surface.withValues(alpha: isDark ? 0.28 : 0.72),
            border: Border.all(color: ringColor, width: 1),
          ),
          child: Center(
            child: Container(
              width: compact ? 28 : 52,
              height: compact ? 28 : 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: ringColor, width: 0.8),
              ),
              child: Icon(
                _icon,
                size: compact ? 16 : 24,
                color: c.ink.withValues(alpha: 0.78),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
