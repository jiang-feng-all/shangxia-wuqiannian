import 'package:flutter/material.dart';

import 'pages/game_page.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const FujiaApp());
}

class FujiaApp extends StatelessWidget {
  const FujiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '富甲天下4 · 复刻',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const HomePage(),
    );
  }
}

/// 主页：标题 + 开始游戏
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/original/STAGEPIC_WINPIC00.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: Center(
          child: Container(
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.85),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('富甲天下',
                    style: TextStyle(fontSize: 42, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('三国大富翁 · 复刻',
                    style: TextStyle(fontSize: 16, color: Colors.black54)),
                const SizedBox(height: 36),
                FilledButton.icon(
                  icon: const Icon(Icons.casino),
                  label: const Text('开始游戏', style: TextStyle(fontSize: 18)),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const GamePage()),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  '个人学习复刻 · 素材版权归原厂商',
                  style: TextStyle(fontSize: 12, color: Colors.black38),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
