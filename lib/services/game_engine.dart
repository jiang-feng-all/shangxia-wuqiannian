/// 富甲天下4 复刻 —— 游戏引擎
/// 掷骰、移动、占城、过路费、税收结算、AI 决策、胜负判定

import 'dart:math';

import '../data/game_data.dart';
import '../models/game.dart';
import 'siege_engine.dart';

class GameEngine {
  final Random _rng = Random();

  /// 掷骰：1~6
  int rollDice() => 1 + _rng.nextInt(6);

  /// 移动主公，返回落点格子
  Tile moveLord(GameState state, int steps) {
    final lord = state.currentLord;
    final n = state.tiles.length;
    lord.position = (lord.position + steps) % n;
    return state.tiles[lord.position];
  }

  /// 玩家落地处理：返回事件描述
  /// 返回值：需要 UI 处理的动作类型
  String? landOnTile(GameState state) {
    final lord = state.currentLord;
    final tile = state.tiles[lord.position];
    switch (tile.type) {
      case TileType.start:
        // 经过/停留起点发工资
        lord.money += 1000;
        return '${lord.name} 经过起点，领到俸禄 1000 两';
      case TileType.city:
        final owner = state.cityOwner[tile.cityName];
        if (owner == null) {
          return 'occupy'; // 可占领
        } else if (owner == lord.name) {
          return 'own'; // 自己的城，收税
        } else {
          return 'toll'; // 他人城池，缴过路费
        }
      case TileType.event:
        return 'event';
      case TileType.facility:
        // 聚贤庄、武器铺、武馆、私塾、募兵处、医馆、钱庄等设施
        // 返回设施名，由页面决定打开对应页面
        return tile.label;
      default:
        return null;
    }
  }

  /// 占领城池
  void occupyCity(GameState state, String cityName) {
    // 若该城之前有主人，先从旧主人处移除，避免城归属残留
    final prevOwner = state.cityOwner[cityName];
    if (prevOwner != null && prevOwner != state.currentLord.name) {
      for (final l in state.lords) {
        if (l.name == prevOwner) {
          l.ownedCities.remove(cityName);
          break;
        }
      }
    }
    state.cityOwner[cityName] = state.currentLord.name;
    state.currentLord.ownedCities.add(cityName);
  }

  /// 招募武将：在野 -> 当前主公麾下
  /// 返回是否成功（银两不足返回 false）
  bool recruitGeneral(GameState state, General general, int price) {
    final lord = state.currentLord;
    if (lord.money < price) return false;
    if (!state.wildGenerals.contains(general.name)) return false;
    lord.money -= price;
    lord.generals.add(general);
    state.wildGenerals.remove(general.name);
    return true;
  }

  /// 购买武器并装备给武将
  /// 返回：null 成功，否则返回错误信息
  String? buyWeapon(GameState state, Weapon weapon, General general) {
    final lord = state.currentLord;
    if (lord.money < weapon.price) return '银两不足，无法购买';
    if (!lord.generals.contains(general)) return '该武将不在麾下';
    lord.money -= weapon.price;
    general.equipWeapon(weapon);
    return null;
  }

  /// 武馆训练：花学费随机提升武力 +1~+5
  /// 返回 null 成功，否则错误信息
  String? trainForce(GameState state, General general, int fee) {
    final lord = state.currentLord;
    if (lord.money < fee) return '银两不足，无法训练';
    if (!lord.generals.contains(general)) return '该武将不在麾下';
    lord.money -= fee;
    final gain = 1 + _rng.nextInt(5);
    general.force += gain;
    return null;
  }

  /// 私塾学习：花学费随机提升智力 +1~+5
  String? trainIntel(GameState state, General general, int fee) {
    final lord = state.currentLord;
    if (lord.money < fee) return '银两不足，无法学习';
    if (!lord.generals.contains(general)) return '该武将不在麾下';
    lord.money -= fee;
    final gain = 1 + _rng.nextInt(5);
    general.intel += gain;
    return null;
  }

  /// 募兵：花银两补兵，价格递增，有上限
  /// pricePerSoldier 由调用方根据当前兵力计算
  String? recruitTroops(GameState state, General general, int count, int pricePerSoldier) {
    final lord = state.currentLord;
    if (!lord.generals.contains(general)) return '该武将不在麾下';
    final cost = count * pricePerSoldier;
    if (lord.money < cost) return '银两不足，无法募兵';
    lord.money -= cost;
    general.troops += count;
    return null;
  }

  /// 医馆：回复武将体力至上限
  String? healGeneral(GameState state, General general, int fee) {
    final lord = state.currentLord;
    if (lord.money < fee) return '银两不足，无法治疗';
    if (!lord.generals.contains(general)) return '该武将不在麾下';
    lord.money -= fee;
    general.stamina = general.maxStamina;
    return null;
  }

  /// 武将阵亡：从主公麾下移除，加入阵亡名单
  /// 返回阵亡武将（若其体力未归零则返回 null，不处理）
  General? killGeneral(GameState state, General general) {
    // 只有体力归零才判定阵亡
    if (general.stamina > 0) return null;
    final lord = state.currentLord;
    final idx = lord.generals.indexWhere((g) => g.name == general.name);
    if (idx < 0) return null;
    lord.generals.removeAt(idx);
    state.deadGenerals.add(general.name);
    return general;
  }

  /// 医馆复活：花 3000 两复活一名阵亡武将，加入当前主公麾下，体力回满
  /// 返回 null 成功，否则错误信息
  String? reviveGeneral(GameState state, String generalName) {
    final lord = state.currentLord;
    const fee = 3000;
    if (!state.deadGenerals.contains(generalName)) return '该武将未阵亡';
    if (lord.money < fee) return '银两不足，无法复活';
    final g = generalByName(generalName);
    if (g == null) return '武将数据不存在';
    lord.money -= fee;
    g.stamina = g.maxStamina; // 复活后体力回满
    lord.generals.add(g);
    state.deadGenerals.remove(generalName);
    return null;
  }

  /// 钱庄：存款
  String? bankDeposit(GameState state, int amount) {
    final lord = state.currentLord;
    if (amount <= 0) return '存款金额无效';
    if (lord.money < amount) return '现金不足，无法存入';
    lord.money -= amount;
    lord.deposit += amount;
    return null;
  }

  /// 钱庄：取款
  String? bankWithdraw(GameState state, int amount) {
    final lord = state.currentLord;
    if (amount <= 0) return '取款金额无效';
    if (lord.deposit < amount) return '存款不足，无法取出';
    lord.deposit -= amount;
    lord.money += amount;
    return null;
  }

  /// 钱庄：结算利息（4% / 每轮）
  String settleBankInterest(GameState state) {
    final lines = <String>[];
    for (final lord in state.lords) {
      if (lord.deposit > 0) {
        final interest = (lord.deposit * 0.04).round();
        if (interest > 0) {
          lord.deposit += interest;
          lines.add('${lord.name} 钱庄利息 +$interest 两');
        }
      }
    }
    return lines.isEmpty ? '' : lines.join('，');
  }

  // ============ 锦囊铺（计谋卡） ============

  /// 购买锦囊：返回 null 成功，否则错误信息
  String? buyKit(GameState state, Kit kit) {
    final lord = state.currentLord;
    if (lord.money < kit.price) return '银两不足，无法购买';
    lord.money -= kit.price;
    lord.kits.add(kit);
    return null;
  }

  /// 使用锦囊：返回结果描述
  /// targetLordName / targetCityName 根据锦囊类型传对应目标
  String useKit(GameState state, Kit kit, {String? targetLordName, String? targetCityName}) {
    final lord = state.currentLord;
    final idx = lord.kits.indexWhere((k) => k.type == kit.type);
    if (idx < 0) return '没有这个锦囊';
    lord.kits.removeAt(idx);

    switch (kit.type) {
      case KitType.steal:
        Lord? target;
        if (targetLordName != null) {
          for (final l in state.lords) {
            if (l.name == targetLordName) { target = l; break; }
          }
        }
        if (target == null) return '目标无效';
        final steal = target.money >= 2000 ? 2000 : target.money;
        target.money -= steal;
        lord.money += steal;
        return '${lord.name} 使用顺手牵羊，窃取 ${target.name} $steal 两';
      case KitType.control:
        // 倒戈：把目标主公武力最高的武将招入己方
        Lord? target2;
        if (targetLordName != null) {
          for (final l in state.lords) {
            if (l.name == targetLordName) { target2 = l; break; }
          }
        }
        if (target2 == null || target2.generals.isEmpty) return '目标无效';
        var best = target2.generals.reduce((a, b) => a.force >= b.force ? a : b);
        target2.generals.remove(best);
        lord.generals.add(best);
        return '${lord.name} 使用移花接木，${best.name} 倒戈来投！';
      case KitType.earthquake:
        if (targetCityName == null) return '目标无效';
        state.earthquakeTurns[targetCityName] = 3;
        return '${lord.name} 使用地震，${targetCityName} 税收减半 3 轮';
      case KitType.plague:
        if (targetCityName == null) return '目标无效';
        final city = cityByName(targetCityName);
        if (city == null) return '目标无效';
        state.plagueTurns[targetCityName] = 3;
        return '${lord.name} 使用瘟疫，${targetCityName} 守军减半 3 轮';
      case KitType.teleport:
        moveLord(state, 6);
        return '${lord.name} 使用缩地成寸，前进 6 步';
      case KitType.shield:
        lord.shieldTurns = 2; // 本回合 + 下回合
        return '${lord.name} 使用铜墙铁壁，2 回合内免过路费与机关';
    }
  }

  // ============ 机关房（陷阱） ============

  /// 布置机关：在指定格子布置陷阱（覆盖旧陷阱）
  /// 返回 null 成功，否则错误信息
  String? placeTrap(GameState state, TrapType type, int tileIndex) {
    final lord = state.currentLord;
    final trap = kTrapTypes.firstWhere((t) => t.type == type);
    if (lord.money < trap.cost) return '银两不足，无法布置';
    // 不能布置在自己当前格、起点格
    if (tileIndex == lord.position) return '不能布置在自己所在的格子';
    if (state.tiles[tileIndex].type == TileType.start) return '不能布置在起点';
    lord.money -= trap.cost;
    state.traps[tileIndex] = Trap(
      type: trap.type,
      name: trap.name,
      desc: trap.desc,
      cost: trap.cost,
      damage: trap.damage,
      owner: lord.name,
    );
    return null;
  }

  /// 检查并触发机关：主公落到格子时调用
  /// 返回触发描述（无机关或免疫返回空串）
  String? triggerTrap(GameState state) {
    final lord = state.currentLord;
    // 铜墙铁壁免疫机关
    if (lord.shieldTurns > 0) return null;
    final trap = state.traps[lord.position];
    if (trap == null) return null;
    // 自己的机关不触发
    if (trap.owner == lord.name) return null;

    state.traps.remove(lord.position);
    final dmg = trap.damage;
    lord.money -= dmg;
    return '${lord.name} 踩中 ${trap.name}，损失 $dmg 两';
  }

  // ============ 工匠屋（建筑） ============

  /// 获取城池受建筑叠加后的税收（考虑 radius=1 邻接建筑 + 地震减半）
  int cityEffectiveTax(GameState state, String cityName) {
    final city = cityByName(cityName)!;
    double tax = city.baseTax.toDouble();
    // 本城建筑
    for (final b in state.cityBuildings[cityName] ?? const <Building>[]) {
      tax = tax * b.taxRate + b.taxBonus;
    }
    // 邻接城的 radius=1 建筑（叠加）
    for (final adj in kCityAdjacency[cityName] ?? const <String>[]) {
      for (final b in state.cityBuildings[adj] ?? const <Building>[]) {
        if (b.radius > 0) {
          tax = tax * b.taxRate + b.taxBonus;
        }
      }
    }
    // 地震减半
    if ((state.earthquakeTurns[cityName] ?? 0) > 0) {
      tax *= 0.5;
    }
    return tax.round();
  }

  /// 获取城池受建筑叠加后的过路费
  int cityEffectiveToll(GameState state, String cityName) {
    final city = cityByName(cityName)!;
    double toll = city.baseToll.toDouble();
    for (final b in state.cityBuildings[cityName] ?? const <Building>[]) {
      toll = toll * b.tollRate + b.tollBonus;
    }
    for (final adj in kCityAdjacency[cityName] ?? const <String>[]) {
      for (final b in state.cityBuildings[adj] ?? const <Building>[]) {
        if (b.radius > 0) {
          toll = toll * b.tollRate + b.tollBonus;
        }
      }
    }
    return toll.round();
  }

  /// 获取城池受建筑叠加后的守军强度
  int cityEffectiveDefense(GameState state, String cityName) {
    final city = cityByName(cityName)!;
    int defense = city.defense;
    for (final b in state.cityBuildings[cityName] ?? const <Building>[]) {
      defense += b.defenseBonus;
    }
    for (final adj in kCityAdjacency[cityName] ?? const <String>[]) {
      for (final b in state.cityBuildings[adj] ?? const <Building>[]) {
        if (b.radius > 0) defense += b.defenseBonus;
      }
    }
    // 瘟疫：守军减半
    if ((state.plagueTurns[cityName] ?? 0) > 0) {
      defense = (defense / 2).round();
    }
    return defense;
  }

  /// 获取城池受建筑叠加后的城墙耐久
  int cityEffectiveWall(GameState state, String cityName) {
    final city = cityByName(cityName)!;
    int wall = city.wall;
    for (final b in state.cityBuildings[cityName] ?? const <Building>[]) {
      wall += b.wallBonus;
    }
    for (final adj in kCityAdjacency[cityName] ?? const <String>[]) {
      for (final b in state.cityBuildings[adj] ?? const <Building>[]) {
        if (b.radius > 0) wall += b.wallBonus;
      }
    }
    return wall;
  }

  /// 建造建筑：返回 null 成功，否则错误信息
  String? buildBuilding(GameState state, Building building, String cityName) {
    final lord = state.currentLord;
    if (state.cityOwner[cityName] != lord.name) return '该城不是你的';
    if (lord.money < building.cost) return '银两不足，无法建造';
    lord.money -= building.cost;
    final list = state.cityBuildings[cityName] ?? [];
    list.add(building);
    state.cityBuildings[cityName] = list;
    return null;
  }

  /// 拆除建筑：返还一半成本
  /// 返回 null 成功，否则错误信息
  String? demolishBuilding(GameState state, Building building, String cityName) {
    final lord = state.currentLord;
    final list = state.cityBuildings[cityName] ?? const [];
    if (state.cityOwner[cityName] != lord.name) return '该城不是你的';
    if (!list.contains(building)) return '该城没有此建筑';
    list.remove(building);
    if (list.isEmpty) {
      state.cityBuildings.remove(cityName);
    }
    lord.money += (building.cost / 2).round();
    return null;
  }

  /// 每轮递减地震/瘟疫/铜墙铁壁回合
  void tickEffects(GameState state) {
    void _tick(Map<String, int> map) {
      final expired = <String>[];
      map.forEach((key, turns) {
        if (turns <= 1) {
          expired.add(key);
        } else {
          map[key] = turns - 1;
        }
      });
      for (final c in expired) {
        map.remove(c);
      }
    }

    _tick(state.earthquakeTurns);
    _tick(state.plagueTurns);
    for (final lord in state.lords) {
      if (lord.shieldTurns > 0) lord.shieldTurns--;
    }
  }

  /// 驻守武将：当前主公把一名随行武将派去驻守某座已占领的城池
  /// 返回是否成功
  bool stationGeneral(GameState state, String generalName, String cityName) {
    final lord = state.currentLord;
    // 该城必须是自己的
    if (state.cityOwner[cityName] != lord.name) return false;
    final idx = lord.generals.indexWhere((g) => g.name == generalName);
    if (idx < 0) return false;
    // 至少要留一名武将随行（避免主公身边无将）
    if (lord.generals.length <= 1) return false;

    final g = lord.generals.removeAt(idx);
    state.cityGuard[cityName] = g.name;
    return true;
  }

  /// 召回守将：把驻守的武将召回随行
  /// 返回是否成功
  bool recallGeneral(GameState state, String cityName) {
    final lord = state.currentLord;
    final guardName = state.cityGuard[cityName];
    if (guardName == null) return false;
    if (state.cityOwner[cityName] != lord.name) return false;
    final g = generalByName(guardName);
    if (g != null) lord.generals.add(g);
    state.cityGuard.remove(cityName);
    return true;
  }

  /// 缴过路费
  int payToll(GameState state, String cityName) {
    final lord = state.currentLord;
    // 铜墙铁壁免疫过路费
    if (lord.shieldTurns > 0) {
      lord.shieldTurns--;
      return 0;
    }
    final ownerName = state.cityOwner[cityName];
    // 无主城不应缴过路费，兜底返回 0
    if (ownerName == null) return 0;
    final toll = cityEffectiveToll(state, cityName);
    state.currentLord.money -= toll;
    final owner = state.lords.firstWhere((l) => l.name == ownerName);
    owner.money += toll;
    return toll;
  }

  /// 收取自己城池税收
  int collectTax(GameState state, String cityName) {
    final tax = cityEffectiveTax(state, cityName);
    state.currentLord.money += tax;
    return tax;
  }

  /// 15 天结算：所有主公按占据城池收税
  String settleRound(GameState state) {
    final lines = <String>[];
    for (final lord in state.lords) {
      var income = 0;
      for (final cityName in lord.ownedCities) {
        income += cityEffectiveTax(state, cityName);
      }
      lord.money += income;
      if (income > 0) lines.add('${lord.name} 收税 +$income 两');
    }
    return lines.isEmpty ? '本回合无人收税' : lines.join('，');
  }

  /// 随机事件
  String randomEvent(GameState state) {
    final lord = state.currentLord;
    final r = _rng.nextInt(5);
    switch (r) {
      case 0:
        lord.money += 800;
        return '${lord.name} 遇到商人，获利 800 两';
      case 1:
        lord.money -= 500;
        return '${lord.name} 遭遇山贼，损失 500 两';
      case 2:
        lord.money += 1500;
        return '${lord.name} 挖到宝藏，得 1500 两';
      case 3:
        lord.money -= 800;
        return '${lord.name} 天灾歉收，损失 800 两';
      default:
        return '${lord.name} 平安无事';
    }
  }

  /// AI 决策：占城则攻城（自动结算），缴过路费则缴，聚贤庄自动招募，占城后自动驻守
  String aiTurn(GameState state) {
    final steps = rollDice();
    final lord = state.currentLord;
    moveLord(state, steps);
    final tile = state.tiles[lord.position];
    var log = '${lord.name} 掷出 $steps 点，移动到「${tile.label}」';

    // 机关触发
    final trapLog = triggerTrap(state);
    if (trapLog != null) log += '，$trapLog';

    if (tile.type == TileType.city) {
      final owner = state.cityOwner[tile.cityName];
      if (owner == null) {
        // AI 攻打无主城：先检查是否有守将（目前无主城开局无守将，直接攻城）
        final city = cityByName(tile.cityName!)!;
        if (lord.generals.isEmpty) {
          log += '，无武将可用，无法攻打 ${tile.cityName}';
          return log;
        }
        final best = lord.generals.reduce(
          (a, b) => a.force >= b.force ? a : b,
        );
        // 用建筑加成后的守军/城墙
        final effectiveCity = City(
          name: city.name,
          terrain: city.terrain,
          population: city.population,
          baseTax: city.baseTax,
          baseToll: city.baseToll,
          defense: cityEffectiveDefense(state, city.name),
          wall: cityEffectiveWall(state, city.name),
        );
        final battle = SiegeBattle(city: effectiveCity, attacker: best, rng: _rng);
        while (!battle.isOver) {
          battle.attack();
        }
        battle.commitTroops();
        if (battle.attackerWon) {
          occupyCity(state, tile.cityName!);
          log += '，派 ${best.name} 攻占了 ${tile.cityName}';
          // AI 占城后若有多名武将，自动驻守最弱的一名
          _aiStation(state, tile.cityName!);
        } else {
          // AI 攻城失败：兵败阵亡
          best.stamina = 0;
          final died = killGeneral(state, best);
          log += died != null
              ? '，派 ${best.name} 攻打 ${tile.cityName} 兵败阵亡'
              : '，派 ${best.name} 攻打 ${tile.cityName} 失败';
        }
      } else if (owner != lord.name) {
        final toll = payToll(state, tile.cityName!);
        log += toll == 0
            ? '，铜墙铁壁护体，免缴过路费'
            : '，向 $owner 缴过路费 $toll 两';
      }
    } else if (tile.type == TileType.event) {
      log += '，${randomEvent(state)}';
    } else if (tile.type == TileType.start) {
      lord.money += 1000;
      log += '，领俸禄 1000 两';
    } else if (tile.type == TileType.facility) {
      // 聚贤庄：AI 自动招募；商店：AI 简单消费
      if (tile.label == '聚贤庄') {
        log += _aiRecruit(state);
      } else {
        log += _aiShop(state, tile.label);
      }
    }
    return log;
  }

  /// AI 占城后自动驻守（留一名最弱武将守城）
  void _aiStation(GameState state, String cityName) {
    final lord = state.currentLord;
    if (lord.generals.length <= 1) return;
    // 找武力最低的武将驻守
    var weakest = lord.generals.first;
    for (final g in lord.generals) {
      if (g.force < weakest.force) weakest = g;
    }
    lord.generals.remove(weakest);
    state.cityGuard[cityName] = weakest.name;
  }

  /// AI 在聚贤庄自动招募
  String _aiRecruit(GameState state) {
    final lord = state.currentLord;
    // 优先招相性匹配的武将
    General? target;
    for (final name in state.wildGenerals.toList()) {
      final g = generalByName(name);
      if (g == null) continue;
      if (g.faction == _lordFaction(lord.name)) {
        target = g;
        break;
      }
    }
    target ??= state.wildGenerals.isNotEmpty
        ? generalByName(state.wildGenerals.first)
        : null;

    if (target == null) return '，聚贤庄无人可招';
    final price = 5000;
    if (lord.money < price) return '，聚贤庄银两不足，未招募';
    lord.money -= price;
    lord.generals.add(target);
    state.wildGenerals.remove(target.name);
    return '，在聚贤庄招募了 ${target.name}';
  }

  /// AI 在商店的简单消费行为
  String _aiShop(GameState state, String shop) {
    final lord = state.currentLord;
    // 医馆特殊：即使无武将也能复活阵亡武将
    if (shop == '医馆') {
      if (state.deadGenerals.isNotEmpty && lord.money >= 3000) {
        final name = state.deadGenerals.first;
        final g = generalByName(name);
        if (g != null) {
          lord.money -= 3000;
          g.stamina = g.maxStamina;
          lord.generals.add(g);
          state.deadGenerals.remove(name);
          return '，在医馆复活了 $name';
        }
      }
      if (lord.generals.isEmpty) return '，医馆无武将可治疗';
    } else if (lord.generals.isEmpty) {
      return '，$shop 无武将可用';
    }
    final best = lord.generals.reduce((a, b) => a.force >= b.force ? a : b);
    switch (shop) {
      case '武器铺':
        // 买最贵买得起的普通武器装备给武力最高武将
        Weapon? pick;
        for (final w in kWeapons) {
          if (lord.money >= w.price) pick = w;
        }
        if (pick == null) return '，武器铺银两不足';
        lord.money -= pick.price;
        best.equipWeapon(pick);
        return '，在武器铺为 ${best.name} 购得${pick.name}';
      case '武馆':
        if (lord.money < 500) return '，武馆银两不足';
        lord.money -= 500;
        best.force += 1 + _rng.nextInt(5);
        return '，在武馆训练 ${best.name}（武力提升）';
      case '私塾':
        if (lord.money < 500) return '，私塾银两不足';
        lord.money -= 500;
        best.intel += 1 + _rng.nextInt(5);
        return '，在私塾令 ${best.name} 学习（智力提升）';
      case '募兵处':
        if (lord.money < 1000) return '，募兵处银两不足';
        lord.money -= 1000;
        best.troops += 500;
        return '，在募兵处为 ${best.name} 募兵 500';
      case '医馆':
        // 复活已在方法开头处理，这里只治疗体力
        if (best.stamina >= best.maxStamina) return '，医馆无需治疗';
        if (lord.money < 300) return '，医馆银两不足';
        lord.money -= 300;
        best.stamina = best.maxStamina;
        return '，在医馆治疗 ${best.name}';
      case '钱庄':
        if (lord.money < 1000) return '，钱庄现金不足';
        lord.money -= 1000;
        lord.deposit += 1000;
        return '，在钱庄存入 1000 两';
      case '锦囊铺':
        // 买最便宜买得起的锦囊
        Kit? pickKit;
        for (final k in kKits) {
          if (lord.money >= k.price) pickKit = k;
        }
        if (pickKit == null) return '，锦囊铺银两不足';
        lord.money -= pickKit.price;
        lord.kits.add(pickKit);
        return '，在锦囊铺购得${pickKit.name}';
      case '机关房':
        // 随机在自己的城池附近布置一个机关
        if (lord.money < 1000) return '，机关房银两不足';
        // 选一个空地格（非起点、非自己当前位置）布置陷坑
        final candidates = <int>[];
        for (var i = 0; i < state.tiles.length; i++) {
          if (state.tiles[i].type == TileType.start) continue;
          if (i == lord.position) continue;
          if (state.traps.containsKey(i)) continue;
          candidates.add(i);
        }
        if (candidates.isEmpty) return '，无处布置机关';
        final pos = candidates[_rng.nextInt(candidates.length)];
        final err = placeTrap(state, TrapType.pitfall, pos);
        return err != null ? '，$err' : '，在机关房布置了陷坑';
      case '工匠屋':
        // 在自己的城建造最贵买得起的建筑
        if (lord.ownedCities.isEmpty) return '，工匠屋无城可建';
        Building? pickB;
        for (final b in kBuildings) {
          if (lord.money >= b.cost) pickB = b;
        }
        if (pickB == null) return '，工匠屋银两不足';
        final cityName = lord.ownedCities.first;
        final err = buildBuilding(state, pickB, cityName);
        return err != null ? '，$err' : '，在工匠屋为 $cityName 建造了${pickB.name}';
      default:
        return '';
    }
  }

  /// 主公名 -> 相性
  Faction _lordFaction(String lordName) {
    switch (lordName) {
      case '刘备': return Faction.shu;
      case '曹操': return Faction.wei;
      case '孙权': return Faction.wu;
      default: return Faction.neutral;
    }
  }

  /// 检查胜负：破产或占领 12 城
  void checkWin(GameState state) {
    // 破产判定：负资产归零（主公不会出局，仍可继续，只是没钱）
    for (final l in state.lords) {
      if (l.money < 0) l.money = 0;
    }
    // 占领 12 城胜利（16 城地图）
    for (final lord in state.lords) {
      if (lord.ownedCities.length >= 12) {
        state.isOver = true;
        state.winner = lord.name;
        return;
      }
    }
    // 胜利条件收敛：只保留「占领 12 城」作为唯一胜负判定，
    // 避免因主公破产被误判为游戏结束。
    // （原 alive.length<=1 逻辑在单主公恰好破产时会错误触发结束，已移除）
  }

  /// 推进到下一个主公；一圈结束进入下一轮并结算税收 + 钱庄利息
  String nextLord(GameState state) {
    state.currentLordIndex = (state.currentLordIndex + 1) % state.lords.length;
    state.day++;
    if (state.currentLordIndex == 0) {
      state.round++;
      // 每轮结束结算一次税收 + 钱庄利息 + 递减效果回合
      tickEffects(state);
      final tax = settleRound(state);
      final interest = settleBankInterest(state);
      if (tax.isNotEmpty && interest.isNotEmpty) return '$tax；$interest';
      return tax.isNotEmpty ? tax : interest;
    }
    return '';
  }
}
