import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/battle.dart';
import '../models/chapter.dart';
import '../models/hero_card.dart';
import '../models/level.dart';
import '../models/question.dart';

/// 内存中的全量游戏内容。
class GameContent {
  final List<Chapter> chapters;
  final List<Level> levels;
  final List<Question> questions;
  final List<Battle> battles;
  final List<HeroCard> heroCards;

  const GameContent({
    required this.chapters,
    required this.levels,
    required this.questions,
    required this.battles,
    required this.heroCards,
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

    final content = GameContent(
      chapters: chapterJson.map((e) => Chapter.fromJson(e as Map<String, dynamic>)).toList(),
      levels: levelJson.map((e) => Level.fromJson(e as Map<String, dynamic>)).toList(),
      questions: questionJson.map((e) => Question.fromJson(e as Map<String, dynamic>)).toList(),
      battles: battleJson.map((e) => Battle.fromJson(e as Map<String, dynamic>)).toList(),
      heroCards: cardJson.map((e) => HeroCard.fromJson(e as Map<String, dynamic>)).toList(),
    );
    _cache = content;
    return content;
  }

  Future<List<dynamic>> _read(String path) async {
    final raw = await rootBundle.loadString(path);
    return jsonDecode(raw) as List<dynamic>;
  }
}
