/// 英雄卡模型：积分兑换的收藏品。
class HeroCard {
  final String id;
  final String name;
  final String title;
  final String identityTag;
  final String image;
  final int cost;

  const HeroCard({
    required this.id,
    required this.name,
    required this.title,
    required this.identityTag,
    required this.image,
    required this.cost,
  });

  factory HeroCard.fromJson(Map<String, dynamic> json) {
    return HeroCard(
      id: json['id'] as String,
      name: json['name'] as String,
      title: json['title'] as String? ?? '',
      identityTag: json['identityTag'] as String? ?? '史实英雄',
      image: json['image'] as String? ?? '',
      cost: json['cost'] as int? ?? 100,
    );
  }
}
