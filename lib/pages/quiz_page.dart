import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../models/level.dart';
import '../models/progress.dart';
import '../models/question.dart';
import '../routes.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';

/// 答题页：5 道题 + 谋士提示三层递进（消耗谋略值），结束后进入结算。
class QuizPage extends StatefulWidget {
  const QuizPage({super.key});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  GameContent? _content;
  ProgressData _progress = const ProgressData();
  int _index = 0;
  int _correct = 0;
  int? _selected;
  bool _answered = false;
  int _hintLevel = 0; // 0 无 / 1 方向 / 2 排除 / 3 揭晓
  int _hintedQuestions = 0; // 用到第 3 层的题数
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

  void _choose(int choice, int answerIndex) {
    if (_answered || _hintLevel >= 3) return;
    setState(() {
      _selected = choice;
      _answered = true;
      if (choice == answerIndex) _correct++;
    });
  }

  /// 谋士提示：每层 3 谋略值，第 3 层揭晓答案并本题得分减半。
  Future<void> _useHint(Question question) async {
    if (_progress.strategyPoints < 3 || _hintLevel >= 3) return;
    final updated = await ProgressService.I.spendStrategyPoints(
      current: _progress,
      amount: 3,
    );
    final next = _hintLevel + 1;
    if (!mounted) return;
    setState(() {
      _progress = updated;
      _hintLevel = next;
      if (next == 3) {
        _answered = true;
        _selected = question.answerIndex;
        _correct++;
        _hintedQuestions++;
      }
    });
  }

  List<int> _excludedOptions(Question q) {
    final result = <int>[];
    for (var i = 0; i < q.options.length; i++) {
      if (i != q.answerIndex && result.length < 1) result.add(i);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final level = ModalRoute.of(context)!.settings.arguments as Level;
    if (_content == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final questions = _content!.questionsFor(level);
    if (questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('答题')),
        body: const Center(child: Text('本关题库暂未生成')),
      );
    }
    final question = questions[_index];
    final excluded = _hintLevel >= 2 ? _excludedOptions(question) : <int>[];

    return Scaffold(
      appBar: AppBar(
        title: Text('答题 ${_index + 1}/${questions.length}'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Row(
                children: [
                  const Icon(Icons.lightbulb_outline, size: 16, color: Colors.amber),
                  const SizedBox(width: 4),
                  Text('${_progress.strategyPoints}'),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(question.stem, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            _hintBar(question),
            const SizedBox(height: 12),
            ...List.generate(question.options.length, (i) {
              final isExcluded = excluded.contains(i);
              Color? tileColor;
              if (_answered) {
                if (i == question.answerIndex) {
                  tileColor = Colors.green.withOpacity(0.14);
                } else if (i == _selected) {
                  tileColor = Colors.red.withOpacity(0.14);
                }
              } else if (isExcluded) {
                tileColor = Colors.grey.shade200;
              }
              return Card(
                child: ListTile(
                  tileColor: tileColor,
                  leading: CircleAvatar(child: Text('ABCD'[i])),
                  title: Text(
                    question.options[i],
                    style: isExcluded && !_answered
                        ? const TextStyle(color: Colors.grey)
                        : null,
                  ),
                  onTap: isExcluded || _answered
                      ? null
                      : () => _choose(i, question.answerIndex),
                ),
              );
            }),
            if (_answered)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(question.explanation,
                    style: const TextStyle(color: Colors.black54, height: 1.5)),
              ),
            const Spacer(),
            if (_hintLevel < 3 && !_answered)
              OutlinedButton.icon(
                onPressed: _progress.strategyPoints >= 3
                    ? () => _useHint(question)
                    : null,
                icon: const Icon(Icons.lightbulb_outline),
                label: Text(_hintLabel),
              ),
            if (_answered)
              FilledButton(
                onPressed: () {
                  if (_index < questions.length - 1) {
                    setState(() {
                      _index++;
                      _selected = null;
                      _answered = false;
                      _hintLevel = 0;
                    });
                  } else {
                    final rawPoints = _correct * 10;
                    final finalPoints = _hintedQuestions > 0
                        ? (rawPoints / 2).round()
                        : rawPoints;
                    Navigator.pushReplacementNamed(
                      context,
                      Routes.result,
                      arguments: ResultArgs(
                        level: level,
                        correctCount: _correct,
                        questionCount: questions.length,
                        points: finalPoints,
                        badge: _hintedQuestions > 0
                            ? '答题·${level.heroName}（谋士相助）'
                            : '答题·${level.heroName}',
                      ),
                    );
                  }
                },
                child: Text(_index < questions.length - 1 ? '下一题' : '完成答题'),
              ),
          ],
        ),
      ),
    );
  }

  String get _hintLabel {
    switch (_hintLevel) {
      case 0:
        return '锦囊妙计 · 3 谋略值（给思考方向）';
      case 1:
        return '谋士献策 · 3 谋略值（排除 1 个错误项）';
      default:
        return '真相揭晓 · 3 谋略值（得分减半）';
    }
  }

  Widget _hintBar(Question question) {
    if (_hintLevel == 0) return const SizedBox.shrink();
    final text = switch (_hintLevel) {
      1 => '提示：仔细想想${question.stem.length > 12 ? '题干中的关键词' : '这段史实的时间线'}。',
      2 => '谋士已帮你排除 1 个错误选项，再想想。',
      _ => '真相揭晓：正确答案是 ${'ABCD'[question.answerIndex]}。本题得分减半。',
    };
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.bamboo.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: const TextStyle(fontSize: 13)),
    );
  }
}
