import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/battle_engine.dart';
import 'hero_image.dart';

/// V4 战斗动画舞台：主将放大插画 + Q版水墨小兵方阵 + 刀光特效 + 水墨背景。
/// 我方主将 + 20 名同兵种小兵；蚩尤主将 + 30 名混编小兵（骑/步/弓各 10）。
/// 兵力图标来自 assets/images/battle/；兵种外观与克制高亮仍由配置驱动。
/// 注意：本文件只改视觉，不改任何战斗数值/克制/奖励逻辑。
class BattleStage extends StatefulWidget {
  final String heroImage;
  final String heroName;
  final String heroUnitType;
  final String bossImage;
  final String bossName;
  final String bossUnitType;
  final Map<String, int> bossUnitComposition;
  final int heroMaxHp;
  final int bossMaxHp;
  final List<BattleStep> steps;
  final VoidCallback onFinished;

  const BattleStage({
    super.key,
    required this.heroImage,
    required this.heroName,
    this.heroUnitType = '步兵',
    required this.bossImage,
    required this.bossName,
    this.bossUnitType = '步兵',
    this.bossUnitComposition = const {'骑兵': 10, '步兵': 10, '弓兵': 10},
    required this.heroMaxHp,
    required this.bossMaxHp,
    required this.steps,
    required this.onFinished,
  });

  @override
  State<BattleStage> createState() => _BattleStageState();
}

class _UnitVisual {
  final String asset;
  final Color color;
  const _UnitVisual(this.asset, this.color);
}

class _BattleStageState extends State<BattleStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  int _index = 0;

  static const _bg = 'assets/images/battle/battle_bg.png';
  static const _slash = 'assets/images/battle/slash_effect.png';
  static const _infantry = 'assets/images/battle/soldier_infantry.png';
  static const _cavalry = 'assets/images/battle/soldier_cavalry.png';
  static const _archer = 'assets/images/battle/soldier_archer.png';

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _ctrl.addStatusListener((status) {
      if (status != AnimationStatus.completed) return;
      if (_index + 1 < widget.steps.length) {
        setState(() => _index++);
        _ctrl.forward(from: 0);
      } else {
        widget.onFinished();
      }
    });
    if (widget.steps.isNotEmpty) _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  /// 兵种外观：贴图 + 主色；color 用于描边/高亮，asset 用于小兵图案。
  _UnitVisual _unitVisual(String unitType) {
    return switch (unitType) {
      '骑兵' => const _UnitVisual(_cavalry, Color(0xFF8C6D3F)),
      '弓兵' => const _UnitVisual(_archer, Color(0xFF4E7A9C)),
      _ => const _UnitVisual(_infantry, Color(0xFF6E8F7D)),
    };
  }

  @override
  Widget build(BuildContext context) {
    if (widget.steps.isEmpty) {
      return const SizedBox(height: 340, child: Center(child: Text('无战斗过程')));
    }
    final step = widget.steps[_index.clamp(0, widget.steps.length - 1)];

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final v = _ctrl.value;
        // 冲锋：0→0.35 冲上去，0.35→0.58 回弹归位
        final charge = v < 0.35
            ? v / 0.35
            : (v < 0.58 ? 1 - (v - 0.35) / 0.23 : 0.0);
        final hit = v >= 0.32 && v <= 0.58;
        final shake = hit ? math.sin(v * 200) * 4.0 : 0.0;
        final isGuard = step.action == '防御';
        final bossUnitNow =
            step.bossUnit.isEmpty ? widget.bossUnitType : step.bossUnit;
        final heroVisual = _unitVisual(widget.heroUnitType);
        final bossVisual = _unitVisual(bossUnitNow);
        final heroRows = List<List<_UnitVisual?>>.generate(
          5,
          (_) => List<_UnitVisual?>.filled(4, heroVisual),
        );
        final bossRows = _mixedRows(widget.bossUnitComposition, bossUnitNow);
        final comp = widget.bossUnitComposition;
        final bossTotal = comp.values.fold(0, (sum, n) => sum + n);
        final heroLabel = '我方 20 · ${widget.heroUnitType}';
        final bossLabel = '${widget.bossName} $bossTotal · 骑${comp['骑兵'] ?? 0} 步${comp['步兵'] ?? 0} 弓${comp['弓兵'] ?? 0}';

        return Container(
          height: 340,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // 水墨战场背景（裁掉底部水印：对齐顶部）
              Positioned.fill(
                child: Image.asset(
                  _bg,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  errorBuilder: (_, __, ___) => Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFE8F0E9), Color(0xFFF7EFE9)],
                      ),
                    ),
                  ),
                ),
              ),
              // 地面色带
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  height: 40,
                  color: const Color(0xB9B9A98F),
                  child: const Center(
                    child: Text('———— 战 场 ————',
                        style: TextStyle(fontSize: 10, color: Colors.white70)),
                  ),
                ),
              ),
              // 我方（左）：主将 + 20 名同兵种小兵
              Positioned(
                left: 8 + charge * 24,
                bottom: 34,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _squad(rows: heroRows, label: heroLabel, isHero: true, charge: charge),
                    const SizedBox(width: 6),
                    _hero(
                      image: widget.heroImage,
                      name: widget.heroName,
                      unitAsset: heroVisual.asset,
                      hurt: false,
                      weaponTurns: isGuard ? 0.0 : (-0.5 + charge * 1.4),
                      guarding: isGuard,
                      isHero: true,
                    ),
                  ],
                ),
              ),
              // 蚩尤方（右）：主将受击抖动 + 30 名混编小兵
              Positioned(
                right: 8 + shake,
                bottom: 34,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _hero(
                      image: widget.bossImage,
                      name: widget.bossName,
                      unitAsset: bossVisual.asset,
                      hurt: hit && !isGuard,
                      weaponTurns: -(isGuard ? 0.0 : (-0.5 + charge * 1.4)) * 0.4,
                      guarding: false,
                      isHero: false,
                    ),
                    const SizedBox(width: 6),
                    _squad(rows: bossRows, label: bossLabel, isHero: false, charge: 0),
                  ],
                ),
              ),
              // 刀光特效：命中瞬间在战场中央闪现
              if (hit && step.damage > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 96,
                  child: Center(
                    child: Opacity(
                      opacity: (1 - (v - 0.32) / 0.26).clamp(0.0, 1.0),
                      child: Image.asset(
                        _slash,
                        width: 150,
                        height: 90,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              // 伤害飘字
              if (hit && step.damage > 0)
                Positioned(
                  right: 96,
                  top: 92 - (v - 0.32) * 120,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '-${step.damage}',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFB3261E),
                          shadows: [Shadow(offset: Offset(1, 1), color: Colors.white)],
                        ),
                      ),
                      if (step.countered)
                        const Text('克制 +20%',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFB3261E),
                              shadows: [Shadow(offset: Offset(1, 1), color: Colors.white)],
                            )),
                    ],
                  ),
                ),
              // 顶部回合与招式
              Positioned(
                top: 10,
                left: 12,
                right: 12,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('第 ${step.round} 回合 · ${step.action} · Boss $bossUnitNow',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                    Text('${_index + 1}/${widget.steps.length}',
                        style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  ],
                ),
              ),
              // 血条 + 兵力
              Positioned(
                top: 34,
                left: 12,
                right: 12,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _hpBar(
                        step.heroHp,
                        widget.heroMaxHp,
                        const Color(0xFF6E8F7D),
                        '${widget.heroName} · ${widget.heroUnitType} 20',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _hpBar(
                        step.bossHp,
                        widget.bossMaxHp,
                        const Color(0xFFB3261E),
                        bossLabel,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _hpBar(int hp, int maxHp, Color color, String label) {
    final ratio = maxHp <= 0 ? 0.0 : (hp / maxHp).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500)),
        const SizedBox(height: 2),
        Container(
          height: 8,
          decoration: BoxDecoration(
            color: Colors.black12,
            borderRadius: BorderRadius.circular(4),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: ratio,
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _hero({
    required String image,
    required String name,
    required String unitAsset,
    required bool hurt,
    required double weaponTurns,
    required bool guarding,
    required bool isHero,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.rotate(
          angle: weaponTurns,
          child: Text(guarding ? '🛡️' : '⚔️', style: const TextStyle(fontSize: 22)),
        ),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: hurt ? Colors.red.withOpacity(0.5) : Colors.white.withOpacity(0.65),
            border: Border.all(
              color: isHero ? const Color(0xFF6E8F7D) : const Color(0xFFB3261E),
              width: 2,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: HeroImage(assetPath: image, name: name, size: 64),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(unitAsset, width: 14, height: 14,
                errorBuilder: (_, __, ___) => const SizedBox(width: 14, height: 14)),
            const SizedBox(width: 2),
            Text(name,
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500)),
          ],
        ),
      ],
    );
  }

  /// 蚩尤混编小兵：骑兵/步兵/弓兵各占 2 列 × 5 行；activeUnit 对应的兵种高亮。
  List<List<_UnitVisual?>> _mixedRows(
      Map<String, int> comp, String activeUnit) {
    const order = ['骑兵', '步兵', '弓兵'];
    const maxRows = 5;
    const colsPerBlock = 2;
    final rows = List<List<_UnitVisual?>>.generate(
      maxRows,
      (_) => List<_UnitVisual?>.filled(order.length * colsPerBlock, null),
    );
    for (var b = 0; b < order.length; b++) {
      final type = order[b];
      final count = comp[type] ?? 0;
      final visual = _unitVisual(type);
      for (var r = 0; r < maxRows; r++) {
        for (var c = 0; c < colsPerBlock; c++) {
          final n = r * colsPerBlock + c;
          if (n < count) {
            rows[r][b * colsPerBlock + c] = visual;
          }
        }
      }
    }
    return rows;
  }

  /// 小兵方阵：用 Q版贴图绘制，我方冲锋按序递进；空格留白保持阵列对齐。
  Widget _squad({
    required List<List<_UnitVisual?>> rows,
    required String label,
    required bool isHero,
    required double charge,
  }) {
    final cols = rows.isEmpty ? 0 : rows.first.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.72),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(label, style: const TextStyle(fontSize: 9, color: Colors.black54)),
        ),
        const SizedBox(height: 2),
        Column(
          children: List.generate(rows.length, (row) {
            return Row(
              children: List.generate(cols, (col) {
                final visual = rows[row][col];
                final order = row * cols + col;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 0.5, vertical: 1),
                  child: Transform.translate(
                    offset: Offset(
                      isHero ? charge * (8 + order * 0.9) : -charge * (8 + order * 0.3),
                      0,
                    ),
                    child: SizedBox(
                      width: 20,
                      height: 22,
                      child: visual == null
                          ? null
                          : Image.asset(
                              visual.asset,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                            ),
                    ),
                  ),
                );
              }),
            );
          }),
        ),
      ],
    );
  }
}
