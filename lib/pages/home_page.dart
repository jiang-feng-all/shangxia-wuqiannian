import 'package:flutter/material.dart';

import '../models/progress.dart';
import '../routes.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';

/// 首页：游戏入口 + V2 每日玩法入口。
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  ProgressData _progress = const ProgressData();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final progress = await ProgressService.I.load();
    if (mounted) setState(() => _progress = progress);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('上下五千年')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.account_balance, size: 64, color: AppTheme.bamboo),
            const SizedBox(height: 12),
            const Text('上下五千年', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            const Text('穿越时空，与英雄同行', style: TextStyle(color: Colors.black54)),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _stat('积分', '${_progress.points}'),
                    _stat('英雄', '${_progress.growth.length}'),
                    _stat('碎片', '${_progress.heroFragments}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.pushNamed(context, Routes.map),
              child: const Text('开始旅程 · 97 关'),
            ),
            const SizedBox(height: 20),
            Text('每日与收集', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 2.2,
              children: [
                _entry(Icons.sports_martial_arts, '每日闯关', '打蚩尤拿奖励', AppTheme.cinnabar, Routes.boss),
                _entry(Icons.auto_awesome, '积分求贤', '抽取英雄卡', Colors.purple, Routes.summon),
                _entry(Icons.grid_view, '英雄图鉴', '收集进度', AppTheme.bamboo, Routes.codex),
                _entry(Icons.calendar_month, '每日任务', '签到领奖', Colors.orange, Routes.daily),
                _entry(Icons.military_tech, '成就徽章', '点亮成就', Colors.amber.shade700, Routes.achievement),
                _entry(Icons.card_membership, '英雄卡商店', '积分兑换英雄卡', Colors.teal, Routes.shop),
                _entry(Icons.workspace_premium, '英雄包裹', '碎片兑换英雄', Colors.indigo, Routes.bag),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _entry(IconData icon, String title, String subtitle, Color color, String route) {
    return Card(
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, route),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
                    Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.black54)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
