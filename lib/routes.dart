import 'package:flutter/material.dart';

import 'models/level.dart';
import 'pages/achievement_page.dart';
import 'pages/bag_page.dart';
import 'pages/battle_page.dart';
import 'pages/boss_battle_page.dart';
import 'pages/chapter_map_page.dart';
import 'pages/daily_task_page.dart';
import 'pages/hero_codex_page.dart';
import 'pages/hero_card_shop_page.dart';
import 'pages/hero_growth_page.dart';
import 'pages/home_page.dart';
import 'pages/new_question_page.dart';
import 'pages/progress_page.dart';
import 'pages/quiz_page.dart';
import 'pages/result_page.dart';
import 'pages/story_page.dart';
import 'pages/summon_page.dart';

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

  // V2 新增
  static const heroGrowth = '/heroGrowth';
  static const codex = '/codex';
  static const summon = '/summon';
  static const daily = '/daily';
  static const achievement = '/achievement';
  static const boss = '/boss';
  static const newQuestion = '/newQuestion';

  // V3 新增
  static const bag = '/bag';

  static final Map<String, WidgetBuilder> pages = {
    home: (_) => const HomePage(),
    map: (_) => const ChapterMapPage(),
    story: (_) => const StoryPage(),
    quiz: (_) => const QuizPage(),
    battle: (_) => const BattlePage(),
    result: (_) => const ResultPage(),
    progress: (_) => const ProgressPage(),
    shop: (_) => const HeroCardShopPage(),
    heroGrowth: (_) => const HeroGrowthPage(),
    codex: (_) => const HeroCodexPage(),
    summon: (_) => const SummonPage(),
    daily: (_) => const DailyTaskPage(),
    achievement: (_) => const AchievementPage(),
    boss: (_) => const BossBattlePage(),
    newQuestion: (_) => const NewQuestionPage(),
    bag: (_) => const BagPage(),
  };
}

/// 战役页参数：可从故事页单独进入，也可由答题页带入成绩，完成后一次性结算。
class BattleArgs {
  final Level level;
  final int? quizCorrectCount;
  final int? quizQuestionCount;
  final int? quizPoints;

  const BattleArgs({
    required this.level,
    this.quizCorrectCount,
    this.quizQuestionCount,
    this.quizPoints,
  });

  /// 是否由答题流程衔接而来。
  bool get fromQuiz => quizCorrectCount != null;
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
