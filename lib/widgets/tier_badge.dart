import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 品质徽章：常见灰 / 稀有青 / 史诗紫 / 传说金。
class TierBadge extends StatelessWidget {
  final String tier;
  final double fontSize;

  const TierBadge({super.key, required this.tier, this.fontSize = 11});

  Color get _color {
    switch (tier) {
      case '传说':
        return const Color(0xFFC8912A);
      case '史诗':
        return const Color(0xFF7B5AA6);
      case '稀有':
        return AppTheme.bamboo;
      default:
        return Colors.grey.shade600;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _color.withOpacity(0.5), width: 0.5),
      ),
      child: Text(
        tier,
        style: TextStyle(color: _color, fontSize: fontSize, fontWeight: FontWeight.w500),
      ),
    );
  }
}
