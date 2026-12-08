/// 战役抉择中的一个策略选项。
class BattleOption {
  final String text;
  final String feedback;

  const BattleOption({required this.text, required this.feedback});

  factory BattleOption.fromJson(Map<String, dynamic> json) {
    return BattleOption(
      text: json['text'] as String? ?? '',
      feedback: json['feedback'] as String? ?? '',
    );
  }
}

/// 战役模型：形势一句话 + 2~3 个策略 + 正确选项 + 史实结果。
class Battle {
  final String id;
  final String name;
  final String year;
  final String situation;
  final List<BattleOption> options;
  final int correctIndex;
  final String resultText;

  const Battle({
    required this.id,
    required this.name,
    required this.year,
    required this.situation,
    required this.options,
    required this.correctIndex,
    required this.resultText,
  });

  factory Battle.fromJson(Map<String, dynamic> json) {
    return Battle(
      id: json['id'] as String,
      name: json['name'] as String,
      year: json['year'] as String? ?? '',
      situation: json['situation'] as String? ?? '',
      options: (json['options'] as List<dynamic>? ?? const [])
          .map((e) => BattleOption.fromJson(e as Map<String, dynamic>))
          .toList(),
      correctIndex: json['correctIndex'] as int? ?? 0,
      resultText: json['resultText'] as String? ?? '',
    );
  }
}
