import 'package:flutter/material.dart';

import 'models/level.dart';
import 'pages/battle_page.dart';
import 'pages/chapter_map_page.dart';
import 'pages/hero_card_shop_page.dart';
import 'pages/home_page.dart';
import 'pages/progress_page.dart';
import 'pages/quiz_page.dart';
import 'pages/result_page.dart';
import 'pages/story_page.dart';

/// 路由名称集中管理，避免字符串散落。
class Routes {
  static const home = '/';
  static const map = '/map';
  static const story = '/story';
  static const quiz = '/quiz';
  static const battle = '/battle';
  static const result = '/result';
  static const progress = '/progress';
  static const shop = '/shop';

  static final Map<String, WidgetBuilder> pages = {
    home: (_) => const HomePage(),
    map: (_) => const ChapterMapPage(),
    story: (_) => const StoryPage(),
    quiz: (_) => const QuizPage(),
    battle: (_) => const BattlePage(),
    result: (_) => const ResultPage(),
    progress: (_) => const ProgressPage(),
    shop: (_) => const HeroCardShopPage(),
  };
}

/// 结算页参数：本关结果信息。
class ResultArgs {
  final Level level;
  final int correctCount;
  final int questionCount;
  final int points;
  final String badge;

  const ResultArgs({
    required this.level,
    required this.correctCount,
    required this.questionCount,
    required this.points,
    required this.badge,
  });
}
