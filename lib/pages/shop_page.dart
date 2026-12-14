import 'dart:math';

import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../models/game.dart';
import '../services/game_engine.dart';
import '../theme/app_theme.dart';

/// 商店街页面：按场所类型展示不同功能
/// 武器铺 / 武馆 / 私塾 / 募兵处 / 医馆 / 钱庄
class ShopPage extends StatefulWidget {
  final String shopName;        // 场所名
  final GameState state;        // 游戏状态
  final GameEngine engine;      // 引擎
  final void Function(String log) onDone; // 关闭时回调（含日志）

  const ShopPage({
    super.key,
    required this.shopName,
    required this.state,
    required this.engine,
    required this.onDone,
  });

  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  final _rng = Random();
  String _msg = '';        // 操作提示
  List<Weapon> _shopWeapons = []; // 武器铺当前展示的武器（含随机刷新的神兵）
  TrapType _pendingTrapType = TrapType.pitfall; // 当前要布置的机关类型
  final Set<String> _trained = {}; // 本次进店已训练/学习的武将名（限训一次）

  Lord get _lord => widget.state.currentLord;

  @override
  void initState() {
    super.initState();
    // 武器铺初始化货架（随机刷出神兵）
    if (widget.shopName == '武器铺') {
      _refreshWeaponShelf();
    }
  }

  /// 刷新武器货架：普通武器全上 + 概率刷出神兵
  void _refreshWeaponShelf() {
    final list = <Weapon>[...kWeapons];
    // 神兵：每次进出 30% 概率刷出一件随机神兵
    if (_rng.nextDouble() < 0.3) {
      list.add(kDivineWeapons[_rng.nextInt(kDivineWeapons.length)]);
    }
    // 按价格升序排列
    list.sort((a, b) => a.price.compareTo(b.price));
    setState(() {
      _shopWeapons = list;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.shopName),
        centerTitle: true,
        backgroundColor: AppTheme.cinnabar,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // 现金栏
          Container(
            color: const Color(0xFFF7F1E3),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_lord.name,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                Text('现金 ${_lord.money} 两',
                    style: const TextStyle(fontSize: 14, color: AppTheme.cinnabar, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          if (_msg.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Text(_msg, style: TextStyle(fontSize: 13, color: Colors.orange.shade800)),
            ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  /// 根据场所类型返回主体内容
  Widget _body() {
    switch (widget.shopName) {
      case '武器铺':
        return _weaponShop();
      case '武馆':
        return _trainShop(force: true);
      case '私塾':
        return _trainShop(force: false);
      case '募兵处':
        return _recruitTroopsShop();
      case '医馆':
        return _healShop();
      case '钱庄':
        return _bankShop();
      case '锦囊铺':
        return _kitShop();
      case '机关房':
        return _trapShop();
      case '工匠屋':
        return _builderShop();
      default:
        return const Center(child: Text('未知场所'));
    }
  }

  // ===== 武器铺 =====
  Widget _weaponShop() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const Expanded(
                child: Text('购买武器给武将装备，永久提升六维',
                    style: TextStyle(fontSize: 13, color: Colors.black54)),
              ),
              TextButton.icon(
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('刷新'),
                onPressed: _refreshWeaponShelf,
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final w in _shopWeapons)
                Card(
                  child: ListTile(
                    leading: Icon(
                      w.divine ? Icons.auto_awesome : Icons.gavel,
                      color: w.divine ? Colors.orange : AppTheme.cinnabar,
                    ),
                    title: Row(
                      children: [
                        Text(w.name,
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: w.divine ? Colors.orange.shade800 : Colors.black87)),
                        if (w.divine) const SizedBox(width: 6),
                        if (w.divine)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                                color: Colors.orange.shade100,
                                borderRadius: BorderRadius.circular(4)),
                            child: const Text('神兵',
                                style: TextStyle(fontSize: 10, color: Colors.orange)),
                          ),
                      ],
                    ),
                    subtitle: Text(w.bonusText),
                    trailing: Text('${w.price}两',
                        style: TextStyle(
                            color: AppTheme.cinnabar,
                            fontWeight: FontWeight.bold,
                            fontSize: 15)),
                    onTap: () => _buyWeapon(w),
                  ),
                ),
            ],
          ),
        ),
        _doneButton(),
      ],
    );
  }

  void _buyWeapon(Weapon w) {
    // 每次购买都重新选择要装备的武将（支持给不同武将分别买）
    _showPickGeneral('请选择要装备「${w.name}」的武将', (g) {
      _doBuyWeapon(w, g);
    });
  }

  void _doBuyWeapon(Weapon w, General g) {
    final err = widget.engine.buyWeapon(widget.state, w, g);
    setState(() {
      _msg = err ?? '${g.name} 装备了${w.name}（${w.bonusText}）';
    });
  }

  void _showPickGeneral(String title, void Function(General) onPick) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SizedBox(
        height: 320,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final g in _lord.generals)
                    ListTile(
                      leading: CircleAvatar(
                          backgroundColor: AppTheme.cinnabar,
                          child: Text(g.name.substring(0, 1),
                              style: const TextStyle(color: Colors.white))),
                      title: Text('${g.name}  武力${g.force}'),
                      onTap: () {
                        Navigator.pop(context);
                        onPick(g);
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===== 武馆 / 私塾 =====
  Widget _trainShop({required bool force}) {
    final label = force ? '武力' : '智力';
    final fee = 500;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text('花费 $fee 两，随机提升武将$label +1~+5（每名武将本次限训一次）',
              style: const TextStyle(fontSize: 14, color: Colors.black54)),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final g in _lord.generals)
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                        backgroundColor: AppTheme.cinnabar,
                        child: Text(g.name.substring(0, 1),
                            style: const TextStyle(color: Colors.white))),
                    title: Text('${g.name}  ${troopName(g.troop)}'),
                    subtitle: Text(
                        '武力${g.force} 智力${g.intel} 体力${g.stamina}/${g.maxStamina} 兵${g.troops}'),
                    trailing: _trained.contains(g.name)
                        ? const Text('已训练',
                            style: TextStyle(color: Colors.grey, fontSize: 13))
                        : FilledButton(
                            onPressed: () => _doTrain(g, force, fee, label),
                            child: Text('训练 $fee'),
                          ),
                  ),
                ),
            ],
          ),
        ),
        _doneButton(),
      ],
    );
  }

  void _doTrain(General g, bool force, int fee, String label) {
    final err = force
        ? widget.engine.trainForce(widget.state, g, fee)
        : widget.engine.trainIntel(widget.state, g, fee);
    setState(() {
      if (err == null) {
        _trained.add(g.name);
        _msg = '${g.name} 训练完成（当前$label ${force ? g.force : g.intel}）';
      } else {
        _msg = err;
      }
    });
  }

  // ===== 募兵处 =====
  Widget _recruitTroopsShop() {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('给武将补兵，每兵 1 两起、随兵力递增',
              style: TextStyle(fontSize: 14, color: Colors.black54)),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final g in _lord.generals)
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                        backgroundColor: AppTheme.cinnabar,
                        child: Text(g.name.substring(0, 1),
                            style: const TextStyle(color: Colors.white))),
                    title: Text(g.name),
                    subtitle: Text('兵力 ${g.troops}'),
                    trailing: FilledButton(
                      onPressed: () => _recruitTroopsFor(g),
                      child: const Text('募兵 500'),
                    ),
                  ),
                ),
            ],
          ),
        ),
        _doneButton(),
      ],
    );
  }

  void _recruitTroopsFor(General g) {
    // 价格随兵力递增：每兵 1 两起，每 1000 兵 +0.5 两
    final pricePerSoldier = 1 + (g.troops ~/ 1000) * 1;
    final err = widget.engine.recruitTroops(widget.state, g, 500, pricePerSoldier);
    setState(() {
      _msg = err ?? '${g.name} 募兵 500，兵力升至 ${g.troops}';
    });
  }

  // ===== 医馆 =====
  Widget _healShop() {
    final deadList = widget.state.deadGenerals
        .map((n) => generalByName(n))
        .whereType<General>()
        .toList();
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text('花 300 两回复武将体力至上限',
              style: TextStyle(fontSize: 14, color: Colors.black54)),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              // 复活区（阵亡武将）
              if (deadList.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('阵亡武将（花 3000 两复活，加入麾下）',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.redAccent)),
                ),
                for (final g in deadList)
                  Card(
                    color: Colors.red.shade50,
                    child: ListTile(
                      leading: CircleAvatar(
                          backgroundColor: Colors.redAccent,
                          child: Text(g.name.substring(0, 1),
                              style: const TextStyle(color: Colors.white))),
                      title: Text('${g.name}（已阵亡）'),
                      subtitle: Text('复活后体力回复至 ${g.maxStamina}'),
                      trailing: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
                        onPressed: () {
                          final err =
                              widget.engine.reviveGeneral(widget.state, g.name);
                          setState(() {
                            _msg = err ?? '${g.name} 已复活，加入你的麾下！';
                          });
                        },
                        child: const Text('复活 3000'),
                      ),
                    ),
                  ),
                const Divider(height: 24),
              ],
              // 治疗区（在世武将）
              const Text('治疗武将：',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              for (final g in _lord.generals)
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                        backgroundColor: AppTheme.cinnabar,
                        child: Text(g.name.substring(0, 1),
                            style: const TextStyle(color: Colors.white))),
                    title: Text(g.name),
                    subtitle: Text('体力 ${g.stamina}/${g.maxStamina}'),
                    trailing: FilledButton(
                      onPressed: g.stamina >= g.maxStamina
                          ? null
                          : () {
                              final err =
                                  widget.engine.healGeneral(widget.state, g, 300);
                              setState(() {
                                _msg = err ?? '${g.name} 体力已回复';
                              });
                            },
                      child: const Text('治疗'),
                    ),
                  ),
                ),
            ],
          ),
        ),
        _doneButton(),
      ],
    );
  }

  // ===== 钱庄 =====
  Widget _bankShop() {
    final deposit = _lord.deposit;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text('存款每月利息 4%（每轮结算）',
                  style: const TextStyle(fontSize: 14, color: Colors.black54)),
              const SizedBox(height: 8),
              Text('现金 ${_lord.money} 两 · 存款 $deposit 两',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FilledButton(
              onPressed: () => _bankOp(deposit: true),
              child: const Text('存入 1000'),
            ),
            const SizedBox(width: 16),
            OutlinedButton(
              onPressed: deposit <= 0 ? null : () => _bankOp(deposit: false),
              child: const Text('取出 1000'),
            ),
          ],
        ),
        const Spacer(),
        _doneButton(),
      ],
    );
  }

  void _bankOp({required bool deposit}) {
    final err = deposit
        ? widget.engine.bankDeposit(widget.state, 1000)
        : widget.engine.bankWithdraw(widget.state, 1000);
    setState(() {
      _msg = err ?? (deposit ? '已存入 1000 两' : '已取出 1000 两');
    });
  }

  // ===== 锦囊铺 =====
  Widget _kitShop() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('购买锦囊（计谋卡），随身携带随时使用',
                  style: TextStyle(fontSize: 14, color: Colors.black54)),
              const SizedBox(height: 8),
              Text('当前持有：${_lord.kits.map((k) => k.name).join('、')}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final kit in kKits)
                Card(
                  child: ListTile(
                    leading: Icon(
                      kit.type == KitType.steal ? Icons.remove_red_eye
                          : kit.type == KitType.control ? Icons.swap_horiz
                          : kit.type == KitType.earthquake ? Icons.waves
                          : kit.type == KitType.plague ? Icons.sick
                          : kit.type == KitType.teleport ? Icons.directions_run
                          : Icons.shield,
                      color: AppTheme.cinnabar,
                    ),
                    title: Text(kit.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(kit.desc),
                    trailing: _ownsKit(kit.type)
                        ? const Text('已购买',
                            style: TextStyle(color: Colors.grey, fontSize: 13))
                        : FilledButton(
                            onPressed: () => _buyKit(kit),
                            child: Text('${kit.price}两'),
                          ),
                  ),
                ),
            ],
          ),
        ),
        _doneButton(),
      ],
    );
  }

  bool _ownsKit(KitType type) {
    return _lord.kits.any((k) => k.type == type);
  }

  void _buyKit(Kit kit) {
    final err = widget.engine.buyKit(widget.state, kit);
    setState(() {
      _msg = err ?? '购得${kit.name}，已放入随身锦囊';
    });
  }

  // ===== 机关房 =====
  Widget _trapShop() {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('布置机关，敌人经过时触发损失银两（一次性）',
              style: TextStyle(fontSize: 14, color: Colors.black54)),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final trap in kTrapTypes)
                Card(
                  child: ListTile(
                    leading: Icon(
                      trap.type == TrapType.pitfall ? Icons.report_problem
                          : trap.type == TrapType.fireTrap ? Icons.local_fire_department
                          : trap.type == TrapType.arrowTrap ? Icons.gps_fixed
                          : Icons.terrain,
                      color: Colors.orange.shade800,
                    ),
                    title: Text(trap.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${trap.desc} · 成本 ${trap.cost} 两'),
                    trailing: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: Colors.orange.shade800),
                      onPressed: () => _placeTrapWithType(trap.type),
                      child: Text('布置 ${trap.cost}两'),
                    ),
                  ),
                ),
            ],
          ),
        ),
        _doneButton(),
      ],
    );
  }

  void _placeTrapWithType(TrapType type) {
    _pendingTrapType = type;
    _placeTrap();
  }

  void _placeTrap() {
    // 让玩家选择要布置的格子
    showModalBottomSheet(
      context: context,
      builder: (_) => SizedBox(
        height: 420,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('选择布置机关的格子', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            Expanded(
              child: GridView.count(
                crossAxisCount: 6,
                padding: const EdgeInsets.all(12),
                children: [
                  for (var i = 0; i < widget.state.tiles.length; i++)
                    _trapTile(i),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _trapTile(int index) {
    final tile = widget.state.tiles[index];
    final hasTrap = widget.state.traps.containsKey(index);
    final canPlace = tile.type != TileType.start && index != _lord.position && !hasTrap;
    return Padding(
      padding: const EdgeInsets.all(2),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: hasTrap ? Colors.red.shade100 : null,
        ),
        onPressed: canPlace ? () {
          Navigator.pop(context);
          final err = widget.engine.placeTrap(widget.state, _pendingTrapType, index);
          setState(() {
            _msg = err ?? '已布置 ${trapName(_pendingTrapType)} 在第 ${index + 1} 格';
          });
        } : null,
        child: Text(
          hasTrap ? '⚠' : (tile.label.length > 1 ? tile.label.substring(0, 1) : tile.label),
          style: const TextStyle(fontSize: 10),
        ),
      ),
    );
  }

  // ===== 工匠屋 =====
  Widget _builderShop() {
    final owned = _lord.ownedCities.toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('建造建筑提升城池（同城可叠加，radius 建筑惠及邻城）',
                  style: TextStyle(fontSize: 14, color: Colors.black54)),
              const SizedBox(height: 8),
              Text(owned.isEmpty ? '你还没有城池' : '你的城池：${owned.join('、')}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final b in kBuildings)
                Card(
                  child: ListTile(
                    leading: Icon(
                      b.radius > 0 ? Icons.public : Icons.home_work,
                      color: b.radius > 0 ? Colors.purple : AppTheme.cinnabar,
                    ),
                    title: Row(
                      children: [
                        Text(b.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        if (b.radius > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                                color: Colors.purple.shade100,
                                borderRadius: BorderRadius.circular(4)),
                            child: const Text('范围',
                                style: TextStyle(fontSize: 10, color: Colors.purple)),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text('${b.desc} · ${b.bonusText}'),
                    trailing: FilledButton(
                      onPressed: owned.isEmpty ? null : () => _buildBuilding(b, owned),
                      child: Text('${b.cost}两'),
                    ),
                  ),
                ),
            ],
          ),
        ),
        _doneButton(),
      ],
    );
  }

  void _buildBuilding(Building b, List<String> ownedCities) {
    // 选城池
    showDialog(
      context: context,
      builder: (_) => SimpleDialog(
        title: Text('在哪个城池建造${b.name}？'),
        children: [
          for (final city in ownedCities)
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(context);
                final err = widget.engine.buildBuilding(widget.state, b, city);
                setState(() {
                  _msg = err ?? '在 $city 建造了${b.name}（${b.bonusText}）';
                });
              },
              child: Text(city),
            ),
        ],
      ),
    );
  }

  Widget _doneButton() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: FilledButton(
          onPressed: () {
            widget.onDone(_msg);
            Navigator.pop(context);
          },
          child: const Text('离开'),
        ),
      ),
    );
  }
}
