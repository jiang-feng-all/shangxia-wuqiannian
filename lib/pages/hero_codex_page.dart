import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../models/hero_card.dart';
import '../models/progress.dart';
import '../routes.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/hero_image.dart';
import '../widgets/tier_badge.dart';

/// 英雄图鉴：97 位剪影墙 + 收集进度 + 详情入口。
class HeroCodexPage extends StatefulWidget {
  const HeroCodexPage({super.key});

  @override
  State<HeroCodexPage> createState() => _HeroCodexPageState();
}

class _HeroCodexPageState extends State<HeroCodexPage> {
  GameContent? _content;
  ProgressData _progress = const ProgressData();
  bool _ready = false;
  String _filter = '全部';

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

  @override
  Widget build(BuildContext context) {
    if (_content == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final content = _content!;
    final cards = _filter == '全部'
        ? content.heroCards
        : content.heroCards.where((c) => c.tier == _filter).toList();
    final owned = content.heroCards.where((c) => _progress.ownsHero(c.name)).length;

    return Scaffold(
      appBar: AppBar(title: const Text('英雄图鉴')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('收集进度'),
                    Text('$owned / ${content.heroCards.length}',
                        style: const TextStyle(fontWeight: FontWeight.w500)),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: owned / content.heroCards.length,
                  color: Colors.amber,
                ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: ['全部', '传说', '史诗', '稀有', '常见']
                  .map((t) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(t),
                          selected: _filter == t,
                          onSelected: (_) => setState(() => _filter = t),
                        ),
                      ))
                  .toList(),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.78,
              ),
              itemCount: cards.length,
              itemBuilder: (_, i) => _cardTile(cards[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardTile(HeroCard card) {
    final owned = _progress.ownsHero(card.name);
    final tier = _content!.tierOf(card.name);
    return Card(
      color: AppTheme.tierBackground(card.tier),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => owned ? _openDetail(card) : _showHowToGet(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: owned
                  ? HeroImage(assetPath: card.image, name: card.name, size: null, framed: true, tier: card.tier)
                  : Container(
                      color: Colors.grey.shade300,
                      alignment: Alignment.center,
                      child: const Icon(Icons.help_outline, size: 40, color: Colors.grey),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Column(
                children: [
                  Text(owned ? '${card.unitIcon} ${card.name}' : '未收集',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 3),
                  if (owned) TierBadge(tier: tier, fontSize: 10),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openDetail(HeroCard card) {
    Navigator.pushNamed(context, Routes.heroGrowth, arguments: card);
  }

  void _showHowToGet() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('未收集的英雄'),
        content: const Text('去「积分求贤」抽取，通关和每日任务也能获得求贤令。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('知道了')),
        ],
      ),
    );
  }
}
