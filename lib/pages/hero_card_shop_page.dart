import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../models/hero_card.dart';
import '../models/progress.dart';
import '../services/progress_service.dart';
import '../widgets/hero_image.dart';
import '../widgets/task_card.dart';

/// 英雄卡商店：用答题与战役获得的积分兑换英雄卡。
class HeroCardShopPage extends StatefulWidget {
  const HeroCardShopPage({super.key});

  @override
  State<HeroCardShopPage> createState() => _HeroCardShopPageState();
}

class _HeroCardShopPageState extends State<HeroCardShopPage> {
  GameContent? _content;
  ProgressData _progress = const ProgressData();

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
                    itemCount: _content!.heroCards.length,
                    itemBuilder: (context, index) {
                      final card = _content!.heroCards[index];
                      final owned = _progress.ownedCards.contains(card.id);
                      final affordable = _progress.points >= card.cost;
                      final tagColor = identityColor(card.identityTag);

                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        child: ListTile(
                          leading: HeroImage(
                              assetPath: card.image, name: card.name, size: 52),
                          title: Text('${card.name} · ${card.title}'),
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
