import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../models/boss_config.dart';
import '../models/hero_card.dart';
import '../models/progress.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/hero_image.dart';
import '../widgets/tier_badge.dart';

/// V3 包裹：显示通用英雄碎片，按品质列出每位英雄的兑换所需碎片并可兑换。
class BagPage extends StatefulWidget {
  const BagPage({super.key});

  @override
  State<BagPage> createState() => _BagPageState();
}

class _BagPageState extends State<BagPage> {
  GameContent? _content;
  ProgressData _progress = const ProgressData();
  String _filter = '全部';

  static const _filters = ['全部', '传说', '史诗', '稀有', '常见'];

  @override
  void initState() {
    super.initState();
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

  int _costFor(HeroCard card) {
    return _content?.boss.fragmentRules.shardsFor(card.tier) ?? 0;
  }

  Future<void> _exchange(HeroCard card) async {
    final cost = _costFor(card);
    if (_progress.heroFragments < cost) return;
    final updated = await ProgressService.I.exchangeHeroByFragments(
      current: _progress,
      card: card,
      cost: cost,
    );
    if (!mounted) return;
    final wasOwned = _progress.ownsHero(card.name);
    setState(() => _progress = updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(wasOwned
            ? '${card.name}碎片 +5（已拥有，转为升星碎片）'
            : '兑换成功！${card.name} 已加入收藏'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('英雄包裹')),
      body: _content == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _fragmentHeader(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _filters.map((f) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(f),
                          selected: _filter == f,
                          onSelected: (_) => setState(() => _filter = f),
                        ),
                      )).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    itemCount: _visibleCards.length,
                    itemBuilder: (context, index) =>
                        _cardTile(_visibleCards[index]),
                  ),
                ),
              ],
            ),
    );
  }

  List<HeroCard> get _visibleCards {
    final cards = _content!.heroCards;
    if (_filter == '全部') return cards;
    return cards.where((c) => c.tier == _filter).toList();
  }

  Widget _fragmentHeader() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6E8F7D), Color(0xFF8FAB99)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(Icons.extension, color: Colors.white, size: 36),
          const SizedBox(height: 8),
          const Text('英雄碎片', style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 4),
          Text('${_progress.heroFragments}',
              style: const TextStyle(
                  color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('打蚩尤攒碎片 · 四档起每天可换1位史诗英雄',
              style: TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _cardTile(HeroCard card) {
    final cost = _costFor(card);
    final owned = _progress.ownsHero(card.name);
    final enough = _progress.heroFragments >= cost;

    return Card(
      color: AppTheme.tierBackground(card.tier),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: ListTile(
        leading: HeroImage(assetPath: card.image, name: card.name, size: 52, framed: true, tier: card.tier),
        title: Row(
          children: [
            Text(card.name, style: const TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(width: 6),
            TierBadge(tier: card.tier),
          ],
        ),
        subtitle: Text('${card.title} · 兑换需 $cost 碎片'),
        trailing: owned
            ? const Text('已拥有',
                style: TextStyle(color: Colors.green, fontSize: 12))
            : FilledButton(
                onPressed: enough ? () => _exchange(card) : null,
                child: Text(enough ? '兑换' : '差${cost - _progress.heroFragments}'),
              ),
      ),
    );
  }
}
