import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../models/game.dart';
import '../services/game_engine.dart';
import '../theme/app_theme.dart';
import 'duel_page.dart';
import 'recruit_page.dart';
import 'shop_page.dart';
import 'siege_page.dart';

/// 大富翁核心游戏页：环形地图 + 掷骰移动 + 占城 + 过路费 + AI 对战
class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  late GameState _state;
  final GameEngine _engine = GameEngine();
  String _log = '游戏开始！点击「掷骰」前进。';
  bool _diceRolled = false;
  bool _awaitingChoice = false; // 等待玩家占城/缴过路费选择
  String? _landedCity;
  bool _diceAnimating = false;
  bool _turnEnding = false; // 防止回合结束被重复触发（快速连点）

  @override
  void initState() {
    super.initState();
    _state = GameState(
      lords: buildInitialLords(),
      tiles: buildMap(),
      cityOwner: {},
      currentLordIndex: 0,
      day: 1,
      round: 1,
      wildGenerals: buildInitialWildGenerals(),
      cityGuard: {},
      deadGenerals: {},
    );
  }

  /// 玩家掷骰
  void _rollDice() {
    if (_diceRolled || _awaitingChoice || _state.isOver) return;
    setState(() => _diceAnimating = true);
    final steps = _engine.rollDice();
    final lord = _state.currentLord;

    Future.delayed(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      setState(() {
        _diceAnimating = false;
        _diceRolled = true;
        final tile = _engine.moveLord(_state, steps);
        _log = '你掷出 $steps 点，移动到「${tile.label}」';

        // 机关触发
        final trapLog = _engine.triggerTrap(_state);
        if (trapLog != null) _log += '，$trapLog';

        final result = _engine.landOnTile(_state);
        if (result == 'occupy') {
          _landedCity = tile.cityName;
          _awaitingChoice = true;
          _log += '，这是无主城池，可以占领！';
          return; // 等待玩家选择，不结束回合
        } else if (result == 'toll') {
          _landedCity = tile.cityName;
          _awaitingChoice = true;
          _log += '，这是 ${_state.cityOwner[tile.cityName]} 的城池，需缴过路费。';
          return; // 等待玩家选择，不结束回合
        } else if (result == 'own') {
          final tax = _engine.collectTax(_state, tile.cityName!);
          _log += '，收取本城税收 +$tax 两。';
        } else if (result == 'event') {
          _log += '，${_engine.randomEvent(_state)}';
        } else if (result == '聚贤庄') {
          // 聚贤庄：进入招募页
          _log += '，来到聚贤庄，可招募在野武将。';
          _openRecruitPage();
          return;
        } else if (result != null) {
          // 商店设施：打开对应商店页
          _log += '，来到$result。';
          _openShopPage(result);
          return;
        }
        // 无需选择，直接结束玩家回合，进入 AI 回合
        _endPlayerTurn();
      });
    });
  }

  /// 玩家选择占城：进入攻城战
  void _chooseOccupy() {
    if (!_awaitingChoice || _landedCity == null) return; // 防连点重复触发
    final city = cityByName(_landedCity!)!;
    setState(() {
      _awaitingChoice = false;
    });
    // 检查是否有守将：有则先单挑，无则直接攻城
    final guardName = _state.cityGuard[city.name];
    if (guardName != null) {
      _startDuelBeforeSiege(city, guardName);
    } else {
      _startSiege(city);
    }
  }

  /// 进入攻城战（无守将时）
  void _startSiege(City city) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SiegePage(
          city: _effectiveCity(city),
          availableGenerals: _state.currentLord.generals,
          onResult: (win, general, {retreated = false}) {
            if (retreated) {
              // 主动撤退/离开：无损，不判阵亡
              setState(() {
                _log = '你从「${city.name}」撤军，城池仍在。';
              });
              _landedCity = null;
              _endPlayerTurn();
              return;
            }
            if (win) {
              _engine.occupyCity(_state, city.name);
              _landedCity = null; // 占领完成，清空落点状态
              setState(() {
                _log = '你派 ${general!.name} 攻占了「${city.name}」！';
              });
              // 占城后询问是否驻守
              _askStation(city);
            } else {
              // 攻城失败：兵败即阵亡（体力归零），统一走阵亡判定
              general!.stamina = 0;
              final died = _engine.killGeneral(_state, general);
              setState(() {
                if (died != null) {
                  _log = '${general.name} 攻打「${city.name}」兵败阵亡！';
                } else {
                  _log = '${general.name} 攻打「${city.name}」失败，城池仍在。';
                }
              });
              _landedCity = null;
              _endPlayerTurn();
            }
          },
        ),
      ),
    );
  }

  /// 有守将时先单挑
  void _startDuelBeforeSiege(City city, String guardName) {
    final guard = generalByName(guardName)!;
    final attacker = _pickPlayerGeneralForDuel();
    if (attacker == null) {
      // 无武将可派，直接攻城
      _startSiege(city);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DuelPage(
          attacker: attacker,
          defender: guard,
          onResult: (win) {
            if (win) {
              // 单挑赢：守将败退流落聚贤庄，守军城墙减半
              _state.wildGenerals.add(guard.name);
              _state.cityGuard.remove(city.name);
              setState(() {
                _log = '${attacker.name} 单挑击败 ${guard.name}，守将败退，守军大乱！';
              });
              // 给玩家选择：继续攻城 or 离开（不强制攻城）
              _askContinueSiege(city);
            } else {
              // 单挑输：判断攻方武将是否阵亡
              final died = _engine.killGeneral(_state, attacker);
              setState(() {
                if (died != null) {
                  _log = '${attacker.name} 单挑不敌 ${guard.name}，重伤阵亡！';
                } else {
                  _log = '${attacker.name} 单挑不敌 ${guard.name}，攻城失败。';
                }
              });
              _landedCity = null;
              _endPlayerTurn();
            }
          },
        ),
      ),
    );
  }

  /// 选玩家单挑武将（默认武力最高）
  General? _pickPlayerGeneralForDuel() {
    final generals = _state.currentLord.generals;
    if (generals.isEmpty) return null;
    return generals.reduce((a, b) => a.force >= b.force ? a : b);
  }

  /// 单挑胜利后：选择继续攻城还是离开（守军已减半）
  void _askContinueSiege(City city) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('击败守将「$city」！'),
        content: const Text('守将已败退，守军大乱（守军城墙减半）。是否乘胜攻城？'),
        actions: [
          TextButton(
            onPressed: () {
              if (_turnEnding) return;
              Navigator.pop(context);
              // 放弃攻城，直接结束回合
              _landedCity = null;
              _endPlayerTurn();
            },
            child: const Text('离开'),
          ),
          FilledButton(
            onPressed: () {
              if (_turnEnding) return;
              Navigator.pop(context);
              _startSiege(city); // 继续攻城（守军已减半）
            },
            child: const Text('乘胜攻城'),
          ),
        ],
      ),
    );
  }

  /// 构造建筑加成后的有效城池（守军/城墙叠加建筑效果）
  City _effectiveCity(City city) {
    return City(
      name: city.name,
      terrain: city.terrain,
      population: city.population,
      baseTax: city.baseTax,
      baseToll: city.baseToll,
      defense: _engine.cityEffectiveDefense(_state, city.name),
      wall: _engine.cityEffectiveWall(_state, city.name),
    );
  }

  /// 占城后询问是否驻守
  void _askStation(City city) {
    final lord = _state.currentLord;
    if (lord.generals.length <= 1) {
      // 只有一名武将，无法驻守
      _landedCity = null;
      _endPlayerTurn();
      return;
    }
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('占领「${city.name}」成功！'),
        content: const Text('是否派一名武将驻守此城？驻守的武将可作为守将迎战来犯者。'),
        actions: [
          TextButton(
            onPressed: () {
              if (_turnEnding) return;
              Navigator.pop(context);
              _landedCity = null;
              _endPlayerTurn();
            },
            child: const Text('不驻守'),
          ),
          FilledButton(
            onPressed: () {
              if (_turnEnding) return;
              Navigator.pop(context);
              _pickStationGeneral(city);
            },
            child: const Text('驻守'),
          ),
        ],
      ),
    );
  }

  /// 选择驻守武将
  void _pickStationGeneral(City city) {
    final lord = _state.currentLord;
    showDialog(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text('选择驻守武将'),
        children: [
          for (final g in lord.generals)
            SimpleDialogOption(
              onPressed: () {
                if (_turnEnding) return;
                Navigator.pop(context);
                _engine.stationGeneral(_state, g.name, city.name);
                setState(() {
                  _log = '你派 ${g.name} 驻守「${city.name}」。';
                });
                _landedCity = null;
                _endPlayerTurn();
              },
              child: Text('${g.name}（武力 ${g.force}）'),
            ),
        ],
      ),
    );
  }

  /// 打开招募页（聚贤庄）
  void _openRecruitPage() {
    final lord = _state.currentLord;
    final wildList = _state.wildGenerals
        .map((n) => generalByName(n))
        .whereType<General>()
        .toList();
    final lordFaction = _lordFactionOf(lord.name);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RecruitPage(
          wildGenerals: wildList,
          lordFaction: lordFaction,
          money: lord.money,
          onResult: (general) {
            if (general != null) {
              final price = _recruitPrice(general, lordFaction);
              final ok = _engine.recruitGeneral(_state, general, price);
              setState(() {
                _log = ok
                    ? '你在聚贤庄招募了 ${general.name}（花费 $price 两）！'
                    : '招募 ${general.name} 失败。';
              });
            } else {
              setState(() {
                _log = '你离开了聚贤庄。';
              });
            }
            _endPlayerTurn();
          },
        ),
      ),
    );
  }

  /// 招募价格（与招募页一致）
  int _recruitPrice(General g, Faction lordFaction) {
    const base = 5000;
    if (g.faction == lordFaction) return (base * 0.6).round();
    if (g.faction == Faction.neutral) return base;
    return (base * 1.5).round();
  }

  /// 打开商店页（武器铺/武馆/私塾/募兵处/医馆/钱庄/锦囊铺/机关房/工匠屋）
  void _openShopPage(String shopName) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ShopPage(
          shopName: shopName,
          state: _state,
          engine: _engine,
          onDone: (log) {
            setState(() {
              if (log.isNotEmpty) _log = '$log';
            });
            _endPlayerTurn();
          },
        ),
      ),
    );
  }

  /// 主公名 -> 相性
  Faction _lordFactionOf(String lordName) {
    switch (lordName) {
      case '刘备': return Faction.shu;
      case '曹操': return Faction.wei;
      case '孙权': return Faction.wu;
      default: return Faction.neutral;
    }
  }

  /// 使用锦囊：弹窗选择锦囊及目标
  void _openKitUse() {
    final lord = _state.currentLord;
    if (lord.kits.isEmpty) return;
    showDialog(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text('选择要使用的锦囊'),
        children: [
          for (final kit in lord.kits)
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(context);
                _useKitWithTarget(kit);
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(kit.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(kit.desc, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// 根据锦囊类型选择目标并释放
  void _useKitWithTarget(Kit kit) {
    final lord = _state.currentLord;
    if (kit.type == KitType.teleport || kit.type == KitType.shield) {
      // 无需目标
      final log = _engine.useKit(_state, kit);
      setState(() => _log = log);
      return;
    }
    if (kit.type == KitType.steal || kit.type == KitType.control) {
      // 选目标主公
      final targets = _state.lords.where((l) => l.name != lord.name).toList();
      showDialog(
        context: context,
        builder: (_) => SimpleDialog(
          title: Text('对谁使用${kit.name}？'),
          children: [
            for (final t in targets)
              SimpleDialogOption(
                onPressed: () {
                  Navigator.pop(context);
                  final log = _engine.useKit(_state, kit, targetLordName: t.name);
                  setState(() => _log = log);
                },
                child: Text('${t.name}（现金 ${t.money} 两）'),
              ),
          ],
        ),
      );
      return;
    }
    // earthquake / plague：选目标城池
    showDialog(
      context: context,
      builder: (_) => SimpleDialog(
        title: Text('对哪座城池使用${kit.name}？'),
        children: [
          for (final c in kCities)
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(context);
                final log = _engine.useKit(_state, kit, targetCityName: c.name);
                setState(() => _log = log);
              },
              child: Text('${c.name}（城主 ${_state.cityOwner[c.name] ?? '无主'}）'),
            ),
        ],
      ),
    );
  }

  /// 玩家选择缴过路费
  void _choosePayToll() {
    if (_turnEnding || !_awaitingChoice || _landedCity == null) return; // 防连点/状态错乱
    final cityName = _landedCity!;
    final owner = _state.cityOwner[cityName];
    // 无主城不应缴过路费（按钮本不该出现，这里做兜底）
    if (owner == null) return;
    setState(() {
      final toll = _engine.payToll(_state, cityName);
      _log = '你缴纳过路费 $toll 两给 $owner。';
      _landedCity = null;
      _awaitingChoice = false;
    });
    _endPlayerTurn();
  }

  /// 结束玩家回合，进入 AI 回合
  void _endPlayerTurn() {
    if (_turnEnding) return; // 防止快速连点导致重复结束回合
    _turnEnding = true;
    _engine.checkWin(_state);
    if (_state.isOver) {
      setState(() {
        _diceRolled = false;
      });
      _turnEnding = false;
      return;
    }
    final settle = _engine.nextLord(_state);
    if (settle.isNotEmpty) _log = '$settle\n$_log';
    _runAiTurns();
    _turnEnding = false;
  }

  /// 依次执行 AI 回合
  void _runAiTurns() {
    // 收集 AI 日志
    final logs = <String>[];
    var safety = 0; // 防死循环上限
    while (!_state.isOver && !_state.currentLord.isPlayer && safety < 200) {
      safety++;
      try {
        final log = _engine.aiTurn(_state);
        logs.add(log);
        _engine.checkWin(_state);
        if (_state.isOver) break;
        final settle = _engine.nextLord(_state);
        if (settle.isNotEmpty) logs.add(settle);
      } catch (e) {
        logs.add('(AI 回合异常: $e)');
        // 异常时强行推进到下一位，避免卡死
        _engine.nextLord(_state);
        if (_state.currentLord.isPlayer) break;
      }
    }

    setState(() {
      if (logs.isNotEmpty) {
        _log = logs.join('\n');
      }
      _diceRolled = false;
      _diceAnimating = false;
      if (_state.currentLord.isPlayer && !_state.isOver) {
        _log = '轮到你了，点击「掷骰」。\n' + _log;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_state.isOver ? '游戏结束' : '富甲天下 · 第 ${_state.round} 轮'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // 主公状态栏
          _lordStatusBar(),
          // 随身武将栏（仅显示当前主公）
          _generalBar(),
          const Divider(height: 1),
          // 地图
          Expanded(child: _mapView()),
          // 日志
          _logPanel(),
          // 操作区
          _actionBar(),
        ],
      ),
    );
  }

  /// 主公状态栏
  Widget _lordStatusBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: Row(
        children: [
          for (final lord in _state.lords) ...[
            Expanded(
              child: Column(
                children: [
                  Text(
                    lord.name,
                    style: TextStyle(
                      fontWeight: lord.isPlayer ? FontWeight.bold : FontWeight.normal,
                      color: _state.currentLord.name == lord.name
                          ? AppTheme.cinnabar
                          : Colors.black87,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text('${lord.money}两', style: const TextStyle(fontSize: 12)),
                  Text('城${lord.ownedCities.length}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
                ],
              ),
            ),
            if (lord != _state.lords.last) const SizedBox(width: 4),
          ],
        ],
      ),
    );
  }

  /// 随身武将栏：显示当前主公携带的武将，点击查看详情
  Widget _generalBar() {
    final lord = _state.currentLord;
    return Container(
      color: const Color(0xFFF7F1E3),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      child: Row(
        children: [
          Text('随身武将',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black54)),
          const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final g in lord.generals)
                    GestureDetector(
                      onTap: () => _showGeneralDetail(g),
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.cinnabar.withValues(alpha: 0.4)),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: AppTheme.cinnabar,
                              child: Text(g.name.substring(0, 1),
                                  style: const TextStyle(color: Colors.white, fontSize: 12)),
                            ),
                            const SizedBox(width: 6),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(g.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                                Text('${troopName(g.troop)} ${g.troops}',
                                    style: const TextStyle(fontSize: 10, color: Colors.black54)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 武将详情弹窗
  void _showGeneralDetail(General g) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppTheme.cinnabar,
              child: Text(g.name.substring(0, 1), style: const TextStyle(color: Colors.white)),
            ),
            const SizedBox(width: 12),
            Text(g.name, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _statRow('武力', g.force),
              _statRow('智力', g.intel),
              _statRow('水战', g.water),
              _statRow('陆战', g.land),
              _statRow('林战', g.forest),
              _statRow('体力', g.stamina),
              const Divider(height: 20),
              Text('兵种：${troopName(g.troop)}', style: const TextStyle(fontSize: 13)),
              Text('兵力：${g.troops}', style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 8),
              if (g.skills.isNotEmpty) ...[
                const Text('计谋：', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                for (final s in g.skills)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('· ${s.name}（${s.desc}，耗体力 ${s.cost}）',
                        style: const TextStyle(fontSize: 12, color: Colors.black87)),
                  ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('关闭')),
        ],
      ),
    );
  }

  Widget _statRow(String label, int value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(width: 50, child: Text(label, style: const TextStyle(fontSize: 13, color: Colors.black54))),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: value / 100,
                minHeight: 8,
                backgroundColor: Colors.black12,
                valueColor: const AlwaysStoppedAnimation(AppTheme.cinnabar),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text('$value', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  /// 环形地图视图
  Widget _mapView() {
    final tiles = _state.tiles;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          for (var i = 0; i < tiles.length; i++) _tileWidget(tiles[i], i),
        ],
      ),
    );
  }

  /// 单个格子
  Widget _tileWidget(Tile tile, int index) {
    final lord = _state.currentLord;
    final isHere = lord.position == index;
    final owner = tile.cityName != null ? _state.cityOwner[tile.cityName] : null;

    Color bg;
    switch (tile.type) {
      case TileType.start:
        bg = const Color(0xFFFFF3C4);
        break;
      case TileType.city:
        bg = owner == null ? Colors.white : _ownerColor(owner);
        break;
      case TileType.event:
        bg = const Color(0xFFE8E0F0);
        break;
      case TileType.facility:
        // 聚贤庄绿色，商店类土黄色
        bg = tile.label == '聚贤庄'
            ? const Color(0xFFD4EDDA)
            : const Color(0xFFF5E6C8);
        break;
      default:
        bg = Colors.grey.shade200;
    }

    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isHere ? AppTheme.cinnabar : Colors.black26,
          width: isHere ? 2.5 : 1,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            tile.label.length > 2 ? tile.label.substring(0, 2) : tile.label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
            textAlign: TextAlign.center,
          ),
          // 显示占据标记
          if (tile.type == TileType.city && owner != null)
            Positioned(
              top: 2,
              right: 2,
              child: Text(owner.substring(0, 1),
                  style: const TextStyle(fontSize: 9, color: Colors.black54)),
            ),
          // 城池地形标记：陆/水/林（显示城池特点）
          if (tile.type == TileType.city && tile.cityName != null)
            Positioned(
              bottom: 1,
              right: 1,
              child: Text(
                _cityTerrain(tile.cityName!),
                style: TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                  color: _terrainColor(tile.cityName!),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _ownerColor(String ownerName) {
    final idx = _state.lords.indexWhere((l) => l.name == ownerName);
    const colors = [Color(0xFFFFE0E0), Color(0xFFE0E8FF), Color(0xFFE0FFE0)];
    return colors[idx % colors.length];
  }

  /// 城池地形简称：陆/水/林
  String _cityTerrain(String cityName) {
    final c = cityByName(cityName);
    return c?.terrain ?? '';
  }

  /// 地形标记颜色：水=蓝，林=绿，陆=棕
  Color _terrainColor(String cityName) {
    final c = cityByName(cityName);
    switch (c?.terrain) {
      case '水': return const Color(0xFF1565C0);
      case '林': return const Color(0xFF2E7D32);
      default: return const Color(0xFF795548);
    }
  }

  /// 日志面板
  Widget _logPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      color: Colors.white,
      constraints: const BoxConstraints(maxHeight: 120),
      child: SingleChildScrollView(
        child: Text(_log, style: const TextStyle(fontSize: 13, height: 1.5)),
      ),
    );
  }

  /// 操作区
  Widget _actionBar() {
    if (_state.isOver) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text('${_state.winner} 统一天下！',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.cinnabar)),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('返回主页'),
            ),
          ],
        ),
      );
    }

    if (_awaitingChoice && _landedCity != null) {
      final owner = _state.cityOwner[_landedCity];
      final isOwn = owner == _state.currentLord.name;
      // 无主城（owner==null）：只显示"攻打城池"，不显示"缴过路费"
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!isOwn) ...[
              FilledButton.icon(
                icon: const Icon(Icons.flag),
                label: const Text('攻打城池'),
                onPressed: _chooseOccupy,
              ),
              if (owner != null) ...[
                const SizedBox(width: 16),
                OutlinedButton.icon(
                  icon: const Icon(Icons.payments),
                  label: Text('缴过路费 ${cityByName(_landedCity!)!.baseToll}两'),
                  onPressed: _choosePayToll,
                ),
              ],
            ],
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          if (_state.currentLord.kits.isNotEmpty)
            IconButton.outlined(
              icon: const Icon(Icons.auto_awesome),
              tooltip: '使用锦囊',
              onPressed: (_diceRolled || _diceAnimating) ? null : _openKitUse,
            ),
          const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: 52,
              child: FilledButton.icon(
                icon: _diceAnimating
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.casino),
                label: Text(_diceAnimating ? '掷骰中…' : '掷骰'),
                onPressed: (_diceRolled || _diceAnimating) ? null : _rollDice,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
