import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/hero_card.dart';
import '../models/progress.dart';

/// 本地进度服务：通关、积分、勋章、英雄卡全部存在 App 私有目录。
class ProgressService {
  static final ProgressService I = ProgressService._();
  ProgressService._();

  static const _key = 'progress_v1';

  Future<ProgressData> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return const ProgressData();
    try {
      return ProgressData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const ProgressData();
    }
  }

  Future<void> save(ProgressData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(data.toJson()));
  }

  /// 完成一关：重复通关不重复加分，只更新更好的成绩。
  Future<ProgressData> completeLevel({
    required ProgressData current,
    required String levelId,
    required int points,
    required int correctAnswers,
    required String badge,
  }) async {
    final already = current.isCompleted(levelId);
    final completed = already
        ? List<String>.from(current.completedLevels)
        : <String>[...current.completedLevels, levelId];
    final badges = current.badges.contains(badge)
        ? List<String>.from(current.badges)
        : <String>[...current.badges, badge];

    final updated = current.copyWith(
      completedLevels: completed,
      points: current.points + (already ? 0 : points),
      correctAnswers: current.correctAnswers + correctAnswers,
      badges: badges,
    );
    await save(updated);
    return updated;
  }

  /// 积分兑换英雄卡。
  Future<ProgressData> buyCard({
    required ProgressData current,
    required HeroCard card,
  }) async {
    if (current.ownedCards.contains(card.id) || current.points < card.cost) {
      return current;
    }
    final updated = current.copyWith(
      points: current.points - card.cost,
      ownedCards: <String>[...current.ownedCards, card.id],
    );
    await save(updated);
    return updated;
  }
}
