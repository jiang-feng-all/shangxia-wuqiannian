/// 关卡模型：一位英雄 + 完整故事 + 3 道题 + 1 场战役。
class Level {
  final String id;
  final String chapterId;
  final String title;
  final String era;
  final String heroName;
  final String heroTitle;
  /// 身份标签：史实英雄 / 传说人物 / 文学形象 / 警示人物
  final String identityTag;
  final String heroImage;
  final List<String> story;
  final List<String> questionIds;
  final String battleId;

  const Level({
    required this.id,
    required this.chapterId,
    required this.title,
    required this.era,
    required this.heroName,
    required this.heroTitle,
    required this.identityTag,
    required this.heroImage,
    required this.story,
    required this.questionIds,
    required this.battleId,
  });

  factory Level.fromJson(Map<String, dynamic> json) {
    return Level(
      id: json['id'] as String,
      chapterId: json['chapterId'] as String,
      title: json['title'] as String,
      era: json['era'] as String,
      heroName: json['heroName'] as String,
      heroTitle: json['heroTitle'] as String,
      identityTag: json['identityTag'] as String? ?? '史实英雄',
      heroImage: json['heroImage'] as String? ?? '',
      story: (json['story'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      questionIds: (json['questionIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      battleId: json['battleId'] as String? ?? '',
    );
  }
}
