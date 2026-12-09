/// V2 英雄技能：通用技能按主属性分配，传说第 4 技能为典故专属技。
class HeroSkill {
  final int slot;
  final String id;
  final String name;
  final String kind; // 通用 / 专属
  final String attr; // 武力 / 谋略 / 统率
  final double value;
  final String desc;
  final String? attribution;
  final String? role;
  final List<dynamic>? penalty;
  final int unlockStar;

  const HeroSkill({
    required this.slot,
    required this.id,
    required this.name,
    required this.kind,
    required this.attr,
    required this.value,
    required this.desc,
    this.attribution,
    this.role,
    this.penalty,
    required this.unlockStar,
  });

  bool get isExclusive => kind == '专属';

  factory HeroSkill.fromJson(Map<String, dynamic> json) {
    return HeroSkill(
      slot: json['slot'] as int? ?? 1,
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      kind: json['kind'] as String? ?? '通用',
      attr: json['attr'] as String? ?? '武力',
      value: (json['value'] as num?)?.toDouble() ?? 0,
      desc: json['desc'] as String? ?? '',
      attribution: json['attribution'] as String?,
      role: json['role'] as String?,
      penalty: json['penalty'] as List<dynamic>?,
      unlockStar: json['unlockStar'] as int? ?? 1,
    );
  }

  /// 输出给 UI 的「+8%」文案。
  String get valueLabel => '+${(value * 100).round()}%';
}

/// 全量技能表：按英雄名索引技能列表。
class SkillCatalog {
  final Map<String, int> tierSkillCount;
  final Map<String, List<int>> tierUnlockStars;
  final List<dynamic> commonSkillPool;
  final List<dynamic> legendarySkills;
  final Map<String, List<HeroSkill>> heroSkills;

  const SkillCatalog({
    required this.tierSkillCount,
    required this.tierUnlockStars,
    required this.commonSkillPool,
    required this.legendarySkills,
    required this.heroSkills,
  });

  List<HeroSkill> forHero(String name) => heroSkills[name] ?? const [];

  int countFor(String tier) => tierSkillCount[tier] ?? 1;

  factory SkillCatalog.fromJson(Map<String, dynamic> json) {
    final raw = json['heroSkills'] as Map<String, dynamic>? ?? const {};
    final parsed = <String, List<HeroSkill>>{};
    raw.forEach((key, value) {
      parsed[key] = (value as List<dynamic>)
          .map((e) => HeroSkill.fromJson(e as Map<String, dynamic>))
          .toList();
    });
    final stars = <String, List<int>>{};
    (json['tierUnlockStars'] as Map<String, dynamic>? ?? const {}).forEach((key, value) {
      stars[key] = (value as List<dynamic>).map((e) => (e as num).toInt()).toList();
    });
    return SkillCatalog(
      tierSkillCount: (json['tierSkillCount'] as Map<String, dynamic>? ?? const {})
          .map((k, v) => MapEntry(k, (v as num).toInt())),
      tierUnlockStars: stars,
      commonSkillPool: json['commonSkillPool'] as List<dynamic>? ?? const [],
      legendarySkills: json['legendarySkills'] as List<dynamic>? ?? const [],
      heroSkills: parsed,
    );
  }
}
