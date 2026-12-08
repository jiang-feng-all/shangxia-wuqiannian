/// 章节模型：10 个历史大章，每章包含若干关卡。
class Chapter {
  final String id;
  final String title;
  final String era;
  final List<String> levelIds;

  const Chapter({
    required this.id,
    required this.title,
    required this.era,
    required this.levelIds,
  });

  factory Chapter.fromJson(Map<String, dynamic> json) {
    return Chapter(
      id: json['id'] as String,
      title: json['title'] as String,
      era: json['era'] as String,
      levelIds: (json['levelIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}
