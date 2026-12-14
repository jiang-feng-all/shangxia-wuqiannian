/// 攻城战页面：派武将攻打无主城池
/// 选武将 -> 掷骰攻城 -> 看城墙/守军血量 -> 胜负结算
import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../models/game.dart';
import '../services/siege_engine.dart';
import '../theme/app_theme.dart';

/// 攻城战结果回调：win=true 占领成功，false 失败；retreated=true 表示主动撤退（无损）
typedef SiegeResult = void Function(bool win, General? general, {bool retreated});

class SiegePage extends StatefulWidget {
  final City city;
  final List<General> availableGenerals; // 可出战的武将
  final SiegeResult onResult;

  const SiegePage({
    super.key,
    required this.city,
    required this.availableGenerals,
    required this.onResult,
  });

  @override
  State<SiegePage> createState() => _SiegePageState();
}

class _SiegePageState extends State<SiegePage> {
  SiegeBattle? _battle;
  General? _selectedGeneral;
  bool _generalChosen = false;

  /// 选择武将并开战
  void _chooseGeneral(General g) {
    setState(() {
      _selectedGeneral = g;
      _battle = SiegeBattle(city: widget.city, attacker: g);
      _generalChosen = true;
    });
  }

  /// 掷骰攻城
  void _attack() {
    if (_battle == null || _battle!.isOver) return;
    setState(() {
      _battle!.attack();
      if (_battle!.isOver) {
        // 战斗结束，回写兵力（结果由玩家点按钮后回调）
        _battle!.commitTroops();
      }
    });
  }

  /// 释放计谋
  void _castSkill(Skill skill) {
    if (_battle == null || _battle!.isOver) return;
    setState(() {
      final ok = _battle!.castSkill(skill);
      if (!ok) {
        _battle!.log.add('体力不足，无法释放「${skill.name}」');
      }
      if (_battle!.isOver) {
        _battle!.commitTroops();
      }
    });
  }

  /// 撤退（无损，不判阵亡）
  void _retreat() {
    Navigator.pop(context);
    widget.onResult(false, _selectedGeneral, retreated: true);
  }

  @override
  Widget build(BuildContext context) {
    final city = widget.city;
    return Scaffold(
      appBar: AppBar(title: Text('攻打「${city.name}」')),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/original/FIGHT_GROUND.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          color: Colors.black.withOpacity(0.55),
          child: Column(
            children: [
              // 城池信息 + 守军
              _cityInfoCard(city),
              Expanded(
                child: !_generalChosen
                    ? _generalSelectView()
                    : _battleView(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 根据武将地形特长显示兵力加成提示
  String _terrainBonus(General g, City city) {
    final apt = g.terrainApt(city.terrain);
    if (apt >= 85) return ' · 地形精通，出战兵力 +40%';
    if (apt >= 70) return ' · 地形擅长，出战兵力 +15%';
    return '';
  }

  /// 城池地形特点提示
  String _terrainHint(City city) {
    switch (city.terrain) {
      case '水': return '水城：水战值高的武将（如水军）出战兵力大增';
      case '林': return '林城：林战值高的武将（如弓兵）出战兵力大增';
      default: return '陆城：陆战值高的武将出战兵力大增';
    }
  }

  /// 城池与守军信息
  Widget _cityInfoCard(City city) {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text('${city.name}（${city.terrain}城 · 人口 ${city.population}）',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text('守军 ${city.defense} 人 · 城墙耐久 ${city.wall}',
              style: const TextStyle(fontSize: 14, color: AppTheme.cinnabar)),
          const SizedBox(height: 4),
          Text(_terrainHint(city),
              style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      ),
    );
  }

  /// 选择出战武将
  Widget _generalSelectView() {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('选择出战武将：',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 12),
              if (widget.availableGenerals.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('没有可出战的武将',
                      style: TextStyle(color: Colors.white70, fontSize: 14)),
                ),
              for (final g in widget.availableGenerals)
                Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.cinnabar,
                      child: Text(g.name.substring(0, 1), style: const TextStyle(color: Colors.white)),
                    ),
                    title: Text(g.name),
                    subtitle: Text(
                      '武力 ${g.force} · ${troopName(g.troop)} · 兵力 ${g.troops}'
                      '${_terrainBonus(g, widget.city)}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _chooseGeneral(g),
                  ),
                ),
            ],
          ),
        ),
        // 离开按钮：无武将可派或想放弃时退出
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.arrow_back),
              label: const Text('离开（放弃攻城）'),
              style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
              onPressed: () => _retreat(),
            ),
          ),
        ),
      ],
    );
  }

  /// 战斗界面
  Widget _battleView() {
    final b = _battle!;
    final g = _selectedGeneral!;
    final city = widget.city;

    return Column(
      children: [
        // 双方状态
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(child: _sidePanel('我方 · ${g.name}', g.troops, g.force, Colors.blueAccent)),
              const SizedBox(width: 8),
              Expanded(child: _sidePanel('守军', b.garrison, city.defense, Colors.redAccent)),
            ],
          ),
        ),
        // 城墙耐久条
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: _hpBar('城墙耐久', b.wallHp, city.wall, const Color(0xFFFFB300)),
        ),
        // 计谋栏
        _skillBar(),
        // 战斗日志
        Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.6),
              borderRadius: BorderRadius.circular(8),
            ),
            child: SingleChildScrollView(
              reverse: true,
              child: Text(
                b.log.join('\n'),
                style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.5),
              ),
            ),
          ),
        ),
        // 操作按钮
        Padding(
          padding: const EdgeInsets.all(16),
          child: b.isOver
              ? _resultButtons()
              : Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.casino),
                        label: const Text('掷骰攻城'),
                        onPressed: _attack,
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('撤退'),
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                      onPressed: _retreat,
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  /// 计谋栏：展示当前武将的计谋，点击释放
  Widget _skillBar() {
    final g = _selectedGeneral!;
    final b = _battle!;
    if (g.skills.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('计谋', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              Text('体力 ${g.stamina}', style: const TextStyle(color: Colors.amber, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final skill in g.skills)
                InkWell(
                  onTap: (b.isOver || g.stamina < skill.cost) ? null : () => _castSkill(skill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: (b.isOver || g.stamina < skill.cost)
                          ? Colors.white24
                          : const Color(0xFF7B3F00),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.amber.shade200),
                    ),
                    child: Column(
                      children: [
                        Text(skill.name,
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text('耗体 ${skill.cost}',
                            style: TextStyle(
                              color: g.stamina < skill.cost ? Colors.redAccent : Colors.white70,
                              fontSize: 11,
                            )),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// 一方兵力面板
  Widget _sidePanel(String label, int troops, int power, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('兵力 $troops', style: TextStyle(fontSize: 13, color: color, fontWeight: FontWeight.bold)),
          Text('战力 $power', style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      ),
    );
  }

  /// 血条
  Widget _hpBar(String label, int cur, int max, Color color) {
    final pct = max <= 0 ? 0.0 : (cur / max).clamp(0.0, 1.0);
    return Row(
      children: [
        SizedBox(width: 70, child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 13))),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 12,
              backgroundColor: Colors.white24,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
        SizedBox(
          width: 70,
          child: Text('$cur/$max', textAlign: TextAlign.right, style: const TextStyle(color: Colors.white, fontSize: 12)),
        ),
      ],
    );
  }

  /// 战斗结束按钮
  Widget _resultButtons() {
    final b = _battle!;
    final win = b.attackerWon;
    return Column(
      children: [
        Text(
          win ? '攻破城池！' : '攻城失败！',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: win ? Colors.amber : Colors.redAccent,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () {
              Navigator.pop(context);
              widget.onResult(win, _selectedGeneral!);
            },            child: Text(win ? '占领城池' : '撤退'),
          ),
        ),
      ],
    );
  }
}
