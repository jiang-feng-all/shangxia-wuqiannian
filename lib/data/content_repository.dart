import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/battle.dart';
import '../models/boss_config.dart';
import '../models/chapter.dart';
import '../models/hero_card.dart';
import '../models/hero_skill.dart';
import '../models/level.dart';
import '../models/question.dart';

/// 内存中的全量游戏内容。
class GameContent {
  final List<Chapter> chapters;
  final List<Level> levels;
  final List<Question> questions;
  final List<Battle> battles;
  final List<HeroCard> heroCards;
  final SkillCatalog skills;
  final BossConfig boss;

  const GameContent({
    required this.chapters,
    required this.levels,
    required this.questions,
    required this.battles,
    required this.heroCards,
    required this.skills,
    required this.boss,
  });

  Level? levelById(String id) {
    for (final level in levels) {
      if (level.id == id) return level;
    }
    return null;
  }

  List<Question> questionsFor(Level level) {
    return level.questionIds
        .map((id) => questions.where((q) => q.id == id).toList())
        .expand((list) => list)
        .toList();
  }

  Battle? battleById(String id) {
    for (final battle in battles) {
      if (battle.id == id) return battle;
    }
    return null;
  }

  /// 按英雄名找英雄卡。
  HeroCard? cardByName(String name) {
    for (final card in heroCards) {
      if (card.name == name) return card;
    }
    return null;
  }

  /// 英雄品质：优先取技能表对应英雄第 4 技能是否为专属（传说），
  /// 其余按技能数量反推（常见 1 / 稀有 2 / 史诗 3）。
  String tierOf(String heroName) {
    final count = skills.forHero(heroName).length;
    switch (count) {
      case 4:
        return '传说';
      case 3:
        return '史诗';
      case 2:
        return '稀有';
      default:
        return '常见';
    }
  }
}

/// 内容仓库：从 assets/data 下的 JSON 读取并缓存，避免重复解析。
class ContentRepository {
  static final ContentRepository I = ContentRepository._();
  ContentRepository._();

  GameContent? _cache;

  Future<GameContent> loadAll() async {
    final cached = _cache;
    if (cached != null) return cached;

    final chapterJson = await _read('assets/data/chapters.json');
    final levelJson = await _read('assets/data/levels.json');
    final questionJson = await _read('assets/data/questions.json');
    final battleJson = await _read('assets/data/battles.json');
    final cardJson = await _read('assets/data/hero_cards.json');
    final skillJson = await _readMap('assets/data/hero_skills.json');
    final bossJson = await _readMap('assets/data/daily_boss.json');

    final skills = SkillCatalog.fromJson(skillJson);

    // hero_cards.json 无 tier 字段，按技能数量反推品质：1/2/3/4 → 常见/稀有/史诗/传说
    String tierFor(String name) {
      switch (skills.forHero(name).length) {
        case 4:
          return '传说';
        case 3:
          return '史诗';
        case 2:
          return '稀有';
        default:
          return '常见';
      }
    }

    final cards = cardJson.map((e) {
      final card = HeroCard.fromJson(e as Map<String, dynamic>);
      return HeroCard(
        id: card.id,
        name: card.name,
        title: card.title,
        identityTag: card.identityTag,
        image: card.image,
        cost: card.cost,
        tier: tierFor(card.name),
      );
    }).toList();

    final content = GameContent(
      chapters: chapterJson.map((e) => Chapter.fromJson(e as Map<String, dynamic>)).toList(),
      levels: levelJson.map((e) => Level.fromJson(e as Map<String, dynamic>)).toList(),
      questions: questionJson.map((e) => Question.fromJson(e as Map<String, dynamic>)).toList(),
      battles: battleJson.map((e) => Battle.fromJson(e as Map<String, dynamic>)).toList(),
      heroCards: cards,
      skills: skills,
      boss: BossConfig.fromJson(bossJson),
    );
    _cache = content;
    return content;
  }

  Future<List<dynamic>> _read(String path) async {
    final raw = await rootBundle.loadString(path);
    return jsonDecode(raw) as List<dynamic>;
  }

  Future<Map<String, dynamic>> _readMap(String path) async {
    final raw = await rootBundle.loadString(path);
    return jsonDecode(raw) as Map<String, dynamic>;
  }
}
