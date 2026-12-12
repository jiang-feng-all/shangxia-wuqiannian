import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../models/level.dart';
import '../routes.dart';

/// 战役抉择页：一次策略选择 + 史实结果 + 每关 1 次谋士提示。
/// 由答题页衔接而来时，会合并答题成绩后统一进结算页。
class BattlePage extends StatefulWidget {
  const BattlePage({super.key});

  @override
  State<BattlePage> createState() => _BattlePageState();
}

class _BattlePageState extends State<BattlePage> {
  GameContent? _content;
  int? _selected;
  bool _hintUsed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final content = await ContentRepository.I.loadAll();
    if (!mounted) return;
    setState(() => _content = content);
  }

  @override
  Widget build(BuildContext context) {
    final rawArgs = ModalRoute.of(context)!.settings.arguments;
    final battleArgs = rawArgs is BattleArgs ? rawArgs : BattleArgs(level: rawArgs as Level);
    final level = battleArgs.level;
    if (_content == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final battle = _content!.battleById(level.battleId);
    if (battle == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('战役抉择')),
        body: const Center(child: Text('本关战役暂未生成')),
      );
    }

    final correct = _selected == battle.correctIndex;

    return Scaffold(
      appBar: AppBar(title: Text(battle.name)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${battle.year} · ${level.heroName}',
                style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 12),
            Text(battle.situation, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 20),
            ...List.generate(battle.options.length, (i) {
              Color? tileColor;
              if (_selected != null) {
                if (i == battle.correctIndex) {
                  tileColor = Colors.green.withOpacity(0.14);
                } else if (i == _selected) {
                  tileColor = Colors.red.withOpacity(0.14);
                }
              }
              return Card(
                child: ListTile(
                  tileColor: tileColor,
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  title: Text(battle.options[i].text),
                  onTap: _selected == null
                      ? () => setState(() => _selected = i)
                      : null,
                ),
              );
            }),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.lightbulb_outline),
              label: Text(_hintUsed ? '谋士提示已用' : '谋士提示（1 次）'),
              onPressed: _hintUsed
                  ? null
                  : () => setState(() => _hintUsed = true),
            ),
            if (_hintUsed)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('提示：${battle.options[battle.correctIndex].text}',
                    style: const TextStyle(color: Colors.black54)),
              ),
            if (_selected != null) ...[
              const SizedBox(height: 16),
              Text(correct ? '抉择正确！' : '史实结果与此不同',
                  style: TextStyle(
                      color: correct ? Colors.green : Colors.red,
                      fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              Text(battle.resultText, style: const TextStyle(height: 1.6)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pushReplacementNamed(
                  context,
                  Routes.result,
                  arguments: ResultArgs(
                    level: level,
                    correctCount: (battleArgs.quizCorrectCount ?? 0) + (correct ? 1 : 0),
                    questionCount: (battleArgs.quizQuestionCount ?? 0) + 1,
                    points: (battleArgs.quizPoints ?? 0) + (correct ? 20 : 5),
                    badge: battleArgs.fromQuiz
                        ? '通关·${level.heroName}'
                        : '战役·${battle.name}',
                  ),
                ),
                child: Text(battleArgs.fromQuiz ? '完成闯关 · 查看结算' : '完成战役'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
