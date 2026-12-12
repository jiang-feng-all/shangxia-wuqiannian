import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../models/hero_card.dart';
import '../models/progress.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/hero_image.dart';
import '../widgets/task_card.dart';
import '../widgets/tier_badge.dart';

/// 英雄卡商店：用答题与战役获得的积分兑换英雄卡。
/// V3：按品质拉开价签（常见50/稀有150/史诗400/传说1000），史诗传说只能靠积分兑换或求贤获得。
class HeroCardShopPage extends StatefulWidget {
  const HeroCardShopPage({super.key});

  @override
  State<HeroCardShopPage> createState() => _HeroCardShopPageState();
}

class _HeroCardShopPageState extends State<HeroCardShopPage> {
  GameContent? _content;
  ProgressData _progress = const ProgressData();

  // V3：按品质从低到高展示，价签逐级拉开
  static const _tierOrder = {'常见': 0, '稀有': 1, '史诗': 2, '传说': 3};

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

  List<HeroCard> get _sortedCards {
    final cards = List<HeroCard>.from(_content!.heroCards);
    cards.sort((a, b) {
      final ta = _tierOrder[a.tier] ?? 9;
      final tb = _tierOrder[b.tier] ?? 9;
      return ta != tb ? ta.compareTo(tb) : a.cost.compareTo(b.cost);
    });
    return cards;
  }

  Future<void> _buy(HeroCard card) async {
    final updated = await ProgressService.I.buyCard(current: _progress, card: card);
    if (!mounted) return;
    setState(() => _progress = updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('英雄卡商店')),
      body: _content == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('当前积分：${_progress.points}',
                          style: Theme.of(context).textTheme.titleMedium),
                      Text('已拥有 ${_progress.ownedCards.length} 张'),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _sortedCards.length,
                    itemBuilder: (context, index) {
                      final card = _sortedCards[index];
                      final owned = _progress.ownedCards.contains(card.id);
                      final affordable = _progress.points >= card.cost;
                      final tagColor = identityColor(card.identityTag);

                      return Card(
                        color: AppTheme.tierBackground(card.tier),
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        child: ListTile(
                          leading: HeroImage(
                              assetPath: card.image, name: card.name, size: 52, framed: true, tier: card.tier),
                          title: Row(
                            children: [
                              Text('${card.name} · ${card.title}'),
                              const SizedBox(width: 6),
                              TierBadge(tier: card.tier),
                            ],
                          ),
                          subtitle: Text(
                            '${card.identityTag} · ${card.cost} 积分',
                            style: TextStyle(color: tagColor),
                          ),
                          trailing: owned
                              ? const Icon(Icons.check_circle, color: Colors.green)
                              : FilledButton(
                                  onPressed: affordable ? () => _buy(card) : null,
                                  child: const Text('兑换'),
                                ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
