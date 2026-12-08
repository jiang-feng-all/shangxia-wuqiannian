import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../models/level.dart';
import '../routes.dart';

/// 答题页：3 道题，单选即反馈，结束后进入结算。
class QuizPage extends StatefulWidget {
  const QuizPage({super.key});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  GameContent? _content;
  int _index = 0;
  int _correct = 0;
  int? _selected;
  bool _answered = false;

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

  void _choose(int choice, int answerIndex) {
    if (_answered) return;
    setState(() {
      _selected = choice;
      _answered = true;
      if (choice == answerIndex) _correct++;
    });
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

    return Scaffold(
      appBar: AppBar(title: Text('答题 ${_index + 1}/${questions.length}')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(question.stem, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 20),
            ...List.generate(question.options.length, (i) {
              Color? tileColor;
              if (_answered) {
                if (i == question.answerIndex) {
                  tileColor = Colors.green.withOpacity(0.14);
                } else if (i == _selected) {
                  tileColor = Colors.red.withOpacity(0.14);
                }
              }
              return Card(
                child: ListTile(
                  tileColor: tileColor,
                  leading: CircleAvatar(child: Text('ABCD'[i])),
                  title: Text(question.options[i]),
                  onTap: () => _choose(i, question.answerIndex),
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
            if (_answered)
              FilledButton(
                onPressed: () {
                  if (_index < questions.length - 1) {
                    setState(() {
                      _index++;
                      _selected = null;
                      _answered = false;
                    });
                  } else {
                    Navigator.pushReplacementNamed(
                      context,
                      Routes.result,
                      arguments: ResultArgs(
                        level: level,
                        correctCount: _correct,
                        questionCount: questions.length,
                        points: _correct * 10,
                        badge: '答题·${level.heroName}',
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
}
