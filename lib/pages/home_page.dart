import 'package:flutter/material.dart';

import '../routes.dart';
import '../theme/app_theme.dart';

/// 首页：游戏入口。
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('上下五千年')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.account_balance, size: 72, color: AppTheme.bamboo),
              const SizedBox(height: 16),
              const Text(
                '上下五千年',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              const Text('穿越时空，与英雄同行', style: TextStyle(color: Colors.black54)),
              const SizedBox(height: 40),
              FilledButton(
                onPressed: () => Navigator.pushNamed(context, Routes.map),
                child: const Text('开始旅程'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.pushNamed(context, Routes.map),
                child: const Text('继续上次进度'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, Routes.shop),
                child: const Text('英雄卡商店'),
              ),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, Routes.progress),
                child: const Text('我的进度'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
