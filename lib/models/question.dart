/// 单选题模型：4 个选项，answerIndex 从 0 开始。
class Question {
  final String id;
  final String stem;
  final List<String> options;
  final int answerIndex;
  final String explanation;

  const Question({
    required this.id,
    required this.stem,
    required this.options,
    required this.answerIndex,
    required this.explanation,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'] as String,
      stem: json['stem'] as String,
      options: (json['options'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      answerIndex: json['answerIndex'] as int? ?? 0,
      explanation: json['explanation'] as String? ?? '',
    );
  }
}
