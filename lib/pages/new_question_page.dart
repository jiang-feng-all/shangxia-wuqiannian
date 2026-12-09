import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class _TimelineQuestion {
  final String id;
  final String prompt;
  final List<String> items;
  final String explanation;

  const _TimelineQuestion(this.id, this.prompt, this.items, this.explanation);

  factory _TimelineQuestion.fromJson(Map<String, dynamic> json) => _TimelineQuestion(
        json['id'] as String? ?? '',
        json['prompt'] as String? ?? '',
        (json['items'] as List<dynamic>? ?? const []).map((e) => e.toString()).toList(),
        json['explanation'] as String? ?? '',
      );
}

class _RelicPair {
  final String relic;
  final String dynasty;

  const _RelicPair(this.relic, this.dynasty);

  factory _RelicPair.fromJson(Map<String, dynamic> json) =>
      _RelicPair(json['relic'] as String? ?? '', json['dynasty'] as String? ?? '');
}

class _RelicQuestion {
  final String id;
  final String prompt;
  final List<_RelicPair> pairs;
  final String explanation;

  const _RelicQuestion(this.id, this.prompt, this.pairs, this.explanation);

  factory _RelicQuestion.fromJson(Map<String, dynamic> json) => _RelicQuestion(
        json['id'] as String? ?? '',
        json['prompt'] as String? ?? '',
        (json['pairs'] as List<dynamic>? ?? const [])
            .map((e) => _RelicPair.fromJson(e as Map<String, dynamic>))
            .toList(),
        json['explanation'] as String? ?? '',
      );
}

/// 新题型统一入口：路由参数为题型字符串 'timeline' 或 'relic'。
class NewQuestionPage extends StatefulWidget {
  const NewQuestionPage({super.key});

  @override
  State<NewQuestionPage> createState() => _NewQuestionPageState();
}

class _NewQuestionPageState extends State<NewQuestionPage> {
  List<_TimelineQuestion> _timeline = [];
  List<_RelicQuestion> _relic = [];
  int _index = 0;
  bool _ready = false;

  // 时间线：当前顺序
  List<String> _currentOrder = [];
  // 文物配对：每个文物选择的朝代索引，-1 未选
  List<int> _selectedDynasty = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _load();
  }

  Future<void> _load() async {
    final raw = await rootBundle.loadString('assets/data/new_questions.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final timeline = (json['timeline'] as List<dynamic>? ?? const [])
        .map((e) => _TimelineQuestion.fromJson(e as Map<String, dynamic>))
        .toList();
    final relic = (json['relic'] as List<dynamic>? ?? const [])
        .map((e) => _RelicQuestion.fromJson(e as Map<String, dynamic>))
        .toList();
    if (!mounted) return;
    setState(() {
      _timeline = timeline;
      _relic = relic;
      _initQuestion();
    });
  }

  String get _type => ModalRoute.of(context)!.settings.arguments as String? ?? 'timeline';

  bool get _isTimeline => _type == 'timeline';

  int get _questionCount => _isTimeline ? _timeline.length : _relic.length;

  void _initQuestion() {
    if (_questionCount == 0) return;
    if (_isTimeline) {
      _currentOrder = List<String>.from(_timeline[_index].items)..shuffle();
    } else {
      _selectedDynasty = List<int>.filled(_relic[_index].pairs.length, -1);
    }
  }

  void _move(int from, int to) {
    if (to < 0 || to >= _currentOrder.length) return;
    setState(() {
      final item = _currentOrder.removeAt(from);
      _currentOrder.insert(to, item);
    });
  }

  bool get _timelineCorrect {
    if (_timeline.isEmpty || _index >= _timeline.length) return false;
    final answer = _timeline[_index].items;
    for (var i = 0; i < answer.length; i++) {
      if (_currentOrder[i] != answer[i]) return false;
    }
    return true;
  }

  bool get _relicCorrect {
    if (_relic.isEmpty || _index >= _relic.length) return false;
    final pairs = _relic[_index].pairs;
    for (var i = 0; i < pairs.length; i++) {
      if (_selectedDynasty[i] != i) return false;
    }
    return true;
  }

  void _next() {
    if (_index < _questionCount - 1) {
      setState(() {
        _index++;
        _initQuestion();
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_ready == false || _questionCount == 0) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(_isTimeline ? '时间线排序 ${_index + 1}/${_questionCount}' : '文物配对 ${_index + 1}/${_questionCount}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isTimeline ? _timeline[_index].prompt : _relic[_index].prompt,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              _isTimeline ? '用 ↑↓ 调整顺序，把最早的放在最上面' : '为每件文物选择所属朝代',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 20),
            if (_isTimeline) _timelineBody() else _relicBody(),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: (_isTimeline ? _timelineCorrect : _relicCorrect) ? _next : null,
              child: Text(_index < _questionCount - 1 ? '下一题' : '完成'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _timelineBody() {
    return Column(
      children: List.generate(_currentOrder.length, (i) {
        return Card(
          child: ListTile(
            leading: CircleAvatar(child: Text('${i + 1}')),
            title: Text(_currentOrder[i]),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_upward),
                  onPressed: i > 0 ? () => _move(i, i - 1) : null,
                ),
                IconButton(
                  icon: const Icon(Icons.arrow_downward),
                  onPressed: i < _currentOrder.length - 1 ? () => _move(i, i + 1) : null,
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _relicBody() {
    final pairs = _relic[_index].pairs;
    final dynasties = pairs.map((p) => p.dynasty).toList();
    return Column(
      children: List.generate(pairs.length, (i) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(child: Text(pairs[i].relic)),
                const SizedBox(width: 12),
                SizedBox(
                  width: 120,
                  child: DropdownButton<int>(
                    value: _selectedDynasty[i] == -1 ? null : _selectedDynasty[i],
                    hint: const Text('选朝代'),
                    isExpanded: true,
                    items: List.generate(dynasties.length, (j) {
                      return DropdownMenuItem<int>(
                        value: j,
                        child: Text(dynasties[j], overflow: TextOverflow.ellipsis),
                      );
                    }),
                    onChanged: (v) => setState(() => _selectedDynasty[i] = v ?? -1),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
