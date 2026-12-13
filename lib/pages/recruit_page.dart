/// 聚贤庄招募页：列出在野武将，按相性定价，招募入队
import 'package:flutter/material.dart';

import '../models/game.dart';
import '../theme/app_theme.dart';

/// 招募结果回调：返回招募成功的武将（null 表示未招募）
typedef RecruitResult = void Function(General? general);

class RecruitPage extends StatefulWidget {
  final List<General> wildGenerals; // 可招募的在野武将
  final Faction lordFaction;        // 当前主公相性（定价依据）
  final int money;                  // 当前主公银两
  final RecruitResult onResult;

  const RecruitPage({
    super.key,
    required this.wildGenerals,
    required this.lordFaction,
    required this.money,
    required this.onResult,
  });

  @override
  State<RecruitPage> createState() => _RecruitPageState();
}

class _RecruitPageState extends State<RecruitPage> {
  /// 计算招募价格：基础价 × 相性系数
  int priceFor(General g) {
    const base = 5000;
    final same = g.faction == widget.lordFaction;
    final neutral = g.faction == Faction.neutral;
    if (same) return (base * 0.6).round();   // 相性近，便宜
    if (neutral) return base;                 // 中立，原价
    return (base * 1.5).round();              // 相性远，贵
  }

  void _recruit(General g) {
    final price = priceFor(g);
    if (widget.money < price) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('银两不足，无法招募！')),
      );
      return;
    }
    Navigator.pop(context);
    widget.onResult(g);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('聚贤庄 · 招募武将')),
      body: widget.wildGenerals.isEmpty
          ? const Center(child: Text('当前没有在野武将可招募'))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: widget.wildGenerals.length,
              itemBuilder: (context, i) {
                final g = widget.wildGenerals[i];
                final price = priceFor(g);
                final affordable = widget.money >= price;
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.cinnabar,
                      child: Text(g.name.substring(0, 1), style: const TextStyle(color: Colors.white)),
                    ),
                    title: Text(g.name),
                    subtitle: Text(
                      '武力 ${g.force} · 智力 ${g.intel} · ${troopName(g.troop)} · 相性 ${factionName(g.faction)}',
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('$price 两', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: affordable ? AppTheme.cinnabar : Colors.grey)),
                        const Text('招募', style: TextStyle(fontSize: 11, color: Colors.black54)),
                      ],
                    ),
                    onTap: () => _recruit(g),
                  ),
                );
              },
            ),
    );
  }
}
