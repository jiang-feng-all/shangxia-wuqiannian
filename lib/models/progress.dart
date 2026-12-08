/// 玩家进度模型：通关、积分、勋章、已兑换英雄卡。
class ProgressData {
  final List<String> completedLevels;
  final int points;
  final int correctAnswers;
  final List<String> badges;
  final List<String> ownedCards;

  const ProgressData({
    this.completedLevels = const [],
    this.points = 0,
    this.correctAnswers = 0,
    this.badges = const [],
    this.ownedCards = const [],
  });

  bool isCompleted(String levelId) => completedLevels.contains(levelId);

  ProgressData copyWith({
    List<String>? completedLevels,
    int? points,
    int? correctAnswers,
    List<String>? badges,
    List<String>? ownedCards,
  }) {
    return ProgressData(
      completedLevels: completedLevels ?? this.completedLevels,
      points: points ?? this.points,
      correctAnswers: correctAnswers ?? this.correctAnswers,
      badges: badges ?? this.badges,
      ownedCards: ownedCards ?? this.ownedCards,
    );
  }

  Map<String, dynamic> toJson() => {
        'completedLevels': completedLevels,
        'points': points,
        'correctAnswers': correctAnswers,
        'badges': badges,
        'ownedCards': ownedCards,
      };

  factory ProgressData.fromJson(Map<String, dynamic> json) {
    return ProgressData(
      completedLevels: (json['completedLevels'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      points: json['points'] as int? ?? 0,
      correctAnswers: json['correctAnswers'] as int? ?? 0,
      badges: (json['badges'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      ownedCards: (json['ownedCards'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}
