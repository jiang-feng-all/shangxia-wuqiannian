import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 竹简任务卡：卷轴=答题，战旗=战役，印章=通关。
class TaskCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const TaskCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: accent.withOpacity(0.14),
          child: Icon(icon, color: accent),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

/// 身份标签颜色：史实/传说/文学/警示四类一眼分清。
Color identityColor(String tag) {
  switch (tag) {
    case '传说人物':
      return Colors.orange;
    case '文学形象':
      return Colors.purple;
    case '警示人物':
      return AppTheme.cinnabar;
    default:
      return AppTheme.bamboo;
  }
}
