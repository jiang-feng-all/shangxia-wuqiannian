import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../models/hero_card.dart';
import '../models/progress.dart';
import '../routes.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/hero_image.dart';
import '../widgets/tier_badge.dart';

/// 积分求贤页：抽卡 + 保底 + 重复转碎片（纯游戏内积分，无付费入口）。
class SummonPage extends StatefulWidget {
  const SummonPage({super.key});

  @override
  State<SummonPage> createState() => _SummonPageState();
}

class _SummonPageState extends State<SummonPage> {
  GameContent? _content;
  ProgressData _progress = const ProgressData();
  List<HeroCard> _lastResults = [];
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _load();
  }

  Future<void> _load() async {
    final content = await ContentRepository.I.loadAll();
    final progress = await ProgressService.I.load();
    if (!mounted) return;
    setState(() {
      _content = content;
      _progress = progress;
    });
  }

  Future<void> _summonOnce({required int times}) async {
    if (_content == null) return;
    final results = <HeroCard>[];
    var progress = _progress;
    for (var i = 0; i < times; i++) {
      final ticketFirst = progress.summonTickets > 0;
      if (!ticketFirst && progress.points < 100) break;
      final r = await ProgressService.I.summon(
        current: progress,
        cards: _content!.heroCards,
        useTicket: ticketFirst,
      );
      progress = r.progress;
      results.add(r.card);
    }
    if (mounted) {
      setState(() {
        _progress = progress;
        _lastResults = results;
      });
      if (results.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('积分或求贤令不足')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_content == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('积分求贤')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _stat('积分', '${_progress.points}'),
                        _stat('求贤令', '${_progress.summonTickets}'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '品质：常见 · 稀有 · 史诗 · 传说',
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '史诗与传说只能靠求贤获得；重复卡自动转为升星碎片。',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('保底机制', style: TextStyle(fontWeight: FontWeight.w500)),
                    const SizedBox(height: 6),
                    Text('连续 9 次未出史诗，第 10 次必出（当前 ${_progress.pityEpic}/9）'),
                    Text('累计 50 次未出传说，第 50 次必出（当前 ${_progress.pityLegendary}/50）'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _progress.points >= 900 || _progress.summonTickets >= 10
                  ? () => _summonOnce(times: 10)
                  : null,
              child: const Text('十连求贤 · 900 积分 / 10 求贤令'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _progress.summonTickets >= 1 || _progress.points >= 100
                  ? () => _summonOnce(times: 1)
                  : null,
              child: const Text('求贤一次 · 100 积分 / 1 求贤令'),
            ),
            const SizedBox(height: 8),
            const Text(
              '纯游戏内积分与求贤令，无任何真实付费入口。',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            if (_lastResults.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('最近一次求贤（${_lastResults.length} 位）',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.7,
                ),
                itemCount: _lastResults.length,
                itemBuilder: (_, i) {
                  final card = _lastResults[i];
                  return Column(
                    children: [
                      Expanded(
                        child: HeroImage(assetPath: card.image, name: card.name, size: null, framed: true, tier: card.tier),
                      ),
                      const SizedBox(height: 2),
                      Text(card.name, style: const TextStyle(fontSize: 11)),
                      TierBadge(tier: card.tier, fontSize: 9),
                    ],
                  );
                },
              ),
            ],
            const SizedBox(height: 24),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, Routes.codex),
              child: const Text('查看英雄图鉴'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.black54, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(fontSize: 22, color: AppTheme.cinnabar, fontWeight: FontWeight.w500)),
      ],
    );
  }
}
