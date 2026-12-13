/// 单挑页面：武将一对一回合制招式对决
/// 四招式（普攻/必杀/防御/蓄气）、HP/SP条、SP满弹必杀提示、胜负结算
import 'package:flutter/material.dart';

import '../models/game.dart';
import '../services/duel_engine.dart';
import '../theme/app_theme.dart';

/// 单挑结果回调：true 我方胜，false 败
typedef DuelResult = void Function(bool win);

class DuelPage extends StatefulWidget {
  final General attacker; // 我方武将
  final General defender; // 敌方守将
  final DuelResult onResult;

  const DuelPage({
    super.key,
    required this.attacker,
    required this.defender,
    required this.onResult,
  });

  @override
  State<DuelPage> createState() => _DuelPageState();
}

class _DuelPageState extends State<DuelPage> {
  Duel? _duel;
  bool _showUltimatePrompt = false; // SP满时弹必杀提示

  @override
  void initState() {
    super.initState();
    _duel = Duel(attacker: widget.attacker, defender: widget.defender);
    _duel!.log.add('${widget.attacker.name} 与 ${widget.defender.name} 阵前单挑！');
  }

  /// 玩家选择招式
  void _chooseMove(DuelMove move) {
    if (_duel == null || _duel!.isOver) return;
    setState(() {
      _duel!.attackerMove(move);
      _afterMove();
    });
  }

  /// 招式执行后处理：判断是否结束、是否SP满
  void _afterMove() {
    final d = _duel!;
    if (d.isOver) {
      return;
    }
    // SP 满 100 且非本回合刚放完必杀，弹提示
    if (d.attackerSpFull) {
      _showUltimatePrompt = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showUltimateDialog();
      });
    }
  }

  /// 弹出必杀提示框
  void _showUltimateDialog() {
    final d = _duel!;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('气力已满！'),
        content: Text('是否释放必杀技「${d.attacker.ultimate}」？'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _skipUltimate();
            },
            child: const Text('暂不放'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _doUltimate();
            },
            child: const Text('释放必杀'),
          ),
        ],
      ),
    );
  }

  /// 释放必杀（从提示框点确认）
  void _doUltimate() {
    setState(() {
      _showUltimatePrompt = false;
      _duel!.attackerMove(DuelMove.ultimate);
    });
  }

  /// 暂不放必杀
  void _skipUltimate() {
    setState(() {
      _showUltimatePrompt = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = _duel!;
    return Scaffold(
      appBar: AppBar(title: const Text('武将单挑')),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/original/FIGHT_GROUND2.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          color: Colors.black.withOpacity(0.6),
          child: Column(
            children: [
              // 双方状态
              _duelStatus(d),
              // 战斗日志
              Expanded(
                child: Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SingleChildScrollView(
                    reverse: true,
                    child: Text(
                      d.log.join('\n'),
                      style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.5),
                    ),
                  ),
                ),
              ),
              // 操作区
              Padding(
                padding: const EdgeInsets.all(16),
                child: d.isOver ? _resultButtons(d) : _moveButtons(d),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 双方 HP/SP 状态
  Widget _duelStatus(Duel d) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _fighterRow(d.attacker, d.attackerHp, d.attackerMaxHp, d.attackerSp, true),
          const SizedBox(height: 16),
          _fighterRow(d.defender, d.defenderHp, d.defenderMaxHp, d.defenderSp, false),
        ],
      ),
    );
  }

  Widget _fighterRow(General g, int hp, int maxHp, int sp, bool isMe) {
    final hpPct = maxHp <= 0 ? 0.0 : (hp / maxHp).clamp(0.0, 1.0);
    final spPct = (sp / Duel.maxSp).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              backgroundColor: isMe ? AppTheme.cinnabar : Colors.indigo,
              child: Text(g.name.substring(0, 1), style: const TextStyle(color: Colors.white)),
            ),
            const SizedBox(width: 8),
            Text(g.name, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            const Spacer(),
            Text('武力 ${g.force}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 6),
        _bar('HP', hpPct, hp, maxHp, isMe ? Colors.greenAccent : Colors.redAccent),
        const SizedBox(height: 4),
        _bar('SP', spPct, sp, Duel.maxSp, Colors.amber),
      ],
    );
  }

  Widget _bar(String label, double pct, int cur, int max, Color color) {
    return Row(
      children: [
        SizedBox(width: 28, child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 14,
              backgroundColor: Colors.white24,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
        SizedBox(width: 60, child: Text('$cur/$max', textAlign: TextAlign.right, style: const TextStyle(color: Colors.white, fontSize: 12))),
      ],
    );
  }

  /// 四招式按钮
  Widget _moveButtons(Duel d) {
    final canUltimate = d.attackerSpFull;
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _moveBtn(DuelMove.attack, '普攻', Icons.gavel, Colors.blueAccent, enabled: true)),
            const SizedBox(width: 8),
            Expanded(child: _moveBtn(DuelMove.ultimate, '必杀', Icons.flash_on, Colors.orange, enabled: canUltimate, highlight: canUltimate)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _moveBtn(DuelMove.defend, '防御', Icons.shield, Colors.green, enabled: true)),
            const SizedBox(width: 8),
            Expanded(child: _moveBtn(DuelMove.charge, '蓄气', Icons.bolt, Colors.purpleAccent, enabled: true)),
          ],
        ),
      ],
    );
  }

  Widget _moveBtn(DuelMove move, String label, IconData icon, Color color, {required bool enabled, bool highlight = false}) {
    return FilledButton.icon(
      icon: Icon(icon),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: highlight ? Colors.orange : color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      onPressed: enabled ? () => _chooseMove(move) : null,
    );
  }

  /// 结算按钮
  Widget _resultButtons(Duel d) {
    final win = d.attackerWon;
    return Column(
      children: [
        Text(
          win ? '单挑胜利！' : '单挑失败！',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: win ? Colors.amber : Colors.redAccent,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () {
              // 回写体力（体力归零即阵亡，由 game_page 判定）
              d.commitStamina();
              Navigator.pop(context);
              widget.onResult(win);
            },
            child: const Text('继续'),
          ),
        ),
      ],
    );
  }

  /// 构建后若 SP 满弹提示
  // 提示逻辑已在 _afterMove 中通过 _showUltimateDialog 处理
}

