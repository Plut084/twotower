extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func check_attack_actions(game) -> void:
	game.confirm()
	game.balance = 0
	game.blue.hand.assign([13])
	var priest = game.slots[1]
	var attacker = game.slots[2]
	var empty = game.slots[5]
	var enemy = game.slots[9]
	var sieger = game.slots[17]
	var castle = game.castles[1]
	game.deploy(priest,14)
	game.deploy(attacker,0)
	game.deploy(enemy,0)
	game.deploy(sieger,0,0)
	game.source = attacker
	game.refresh_ui()
	game.update_aim(enemy,false)
	game.update_forecast(Vector2.ZERO,-1,enemy)
	check(game.gauge.projected == 0 and game.gauge.projected_extra == 0,"攻击预览不扣战势或透支")
	check(game.can_step(attacker,empty) and game.card_target(13,attacker),"攻击前可移动或突进")
	await game.order(attacker,enemy)
	check(game.balance == 0 and game.side == 0 and game.can_input() and enemy.unit.hp == 22,"零战势主动攻击后不换手")
	check(not game.can_strike(attacker,enemy) and not game.can_step(attacker,empty) and not game.card_target(13,attacker),"攻击后不能再攻击、移动或突进")
	check(not game.spent_attack.has(enemy.unit) and not attacker.unit.has_debuff(),"反击不占次数，攻击后不能移动不是负面状态")
	await game.order(attacker,empty)
	await game.play_card(0,attacker,empty)
	check(not empty.unit and attacker.unit and game.blue.hand == [13] and game.balance == 0,"非法移动和突进不扣牌或战势")
	var hp: int = castle.hp
	await game.order(sieger,castle)
	check(castle.hp == hp-8 and game.balance == 0 and game.side == 0,"其他士兵可继续免费攻城")
	check(not game.can_step(sieger,game.slots[16]) and game.dash_cells(sieger).is_empty(),"攻城后无法移动或突进")
	game.balance = 2
	await game.order(priest,attacker)
	check(game.balance == 2-game.Tactics.PRAYER_COST and not game.can_strike(priest,enemy),"祈愈仍消耗战势和攻击次数")
	check(game.can_step(priest,game.slots[0]) and game.card_target(13,priest),"祈愈后仍能移动或突进")

func check_turn_draw(game) -> void:
	game.orders_enabled = false
	var player = game.blue
	player.hand.clear()
	player.deck.assign([1,2])
	game.side = 1
	await game.change_side(game.pass_value)
	check(player.hand == [2] and player.deck == [1],"空手时只补一张")
	game.side = 1
	await game.change_side(game.pass_value)
	game.refresh_ui()
	check(player.hand == [2,1] and player.deck.is_empty(),"有手牌时也补一张，刷新不重复补牌")
	game.side = 1
	await game.change_side(game.pass_value)
	check(player.hand == [2,1],"无牌可抽时跳过")
	player.discard.assign([0])
	game.side = 1
	await game.change_side(game.pass_value)
	check(player.hand == [2,1,0] and player.discard.is_empty(),"自动补牌可回收弃牌")
	player.hand.resize(game.rules.hand_limit)
	player.deck.assign([3])
	game.side = 1
	await game.change_side(game.pass_value)
	check(player.hand.size() == game.rules.hand_limit and player.deck == [3],"满手时不消耗牌库")
	game.rules = game.rules.duplicate()
	game.rules.allow_mulligan = false
	game.reset_match()
	check(game.stage == game.Stage.PLAN and player.hand.size() == game.rules.opening_hand + 1,"关闭换牌时首回合也补牌")

func run() -> void:
	Engine.time_scale = 8
	var game = preload("res://scenes/front.tscn").instantiate()
	root.add_child(game)
	check(game.types.size() == 16 and game.types[15] == game.Rules.PORTER and game.types[13] == game.Rules.CAVALRY and game.types[14] == game.Rules.PRIEST and game.rules.counts().size() == game.types.size(), "牌库与卡牌索引")
	check(game.slots.size() == 18 and game.army(0).is_empty() and game.army(1).is_empty(), "空场开局")
	check(game.types[0].max_hp == 30 and game.types[0].attack == 8, "剑士属性")
	check(game.types[2].max_hp == 28 and game.types[2].attack == 10, "枪兵属性")
	check(game.types[12].max_hp==24 and game.types[12].attack==8,"斧兵属性")
	check(game.types[13].max_hp == 26 and game.types[13].attack == 10, "骑兵属性")
	game.swaps.append(0)
	game.confirm()
	check(game.stage == game.Stage.PLAN and game.blue.hand.size() == game.rules.opening_hand + 1, "换牌后先手补一张")
	check(game.red.hand.size() == game.rules.opening_hand and game.balance == game.opening,"只为行动方免费补牌")
	var enemy = game.slots[9]
	game.deploy(enemy,0)
	game.deploy(game.slots[10],0)
	game.deploy(game.slots[12],0)
	check(game.affected_slots(game.types[4],enemy).size() == 2, "箭雨范围")
	check(game.affected_slots(game.types[7],enemy).size() == 3, "雷鸣击范围")
	var hp: int = enemy.unit.hp
	game.blue.hand.assign([3,8])
	game.balance = 5
	await game.play_card(0,enemy)
	check(enemy.unit.hp == hp - game.types[3].power and game.blue.discard.count(3) == 1, "火球伤害与弃牌")
	var ally = game.slots[2]
	game.deploy(ally,0)
	ally.unit.hp = 1
	await game.play_card(0,ally)
	check(ally.unit.hp == 1 + game.types[8].power and game.blue.discard.count(8) == 1, "战地医援与弃牌")
	game.balance = 20
	var victim = enemy.unit
	victim.hp = victim.stats.max_hp
	victim.set_boon(game.Tactics.BLESS)
	check(game.target_cost(8,ally)==2 and game.target_cost(8,enemy)==2,"战地医援直施和封魔均为两费")
	check(game.target_cost(5,ally)==1 and game.target_cost(5,enemy)==1,"圣光术直施和禁疗均为一费")
	game.blue.hand.assign([8])
	await game.play_card(0,enemy)
	check(game.balance==18 and victim.sealed and not victim.healing_blocked and victim.boon==game.Tactics.BLESS,"战地医援对敌封魔并保留圣盾")
	check(not game.card_target(5,enemy) and not game.card_target(11,enemy),"封魔禁止禁疗与圣裁")
	victim.cleanse()
	game.balance = 20
	game.blue.hand.assign([5,11,11,3,3,11])
	await game.play_card(0,enemy)
	check(game.balance==19 and victim.healing_blocked and not game.card_target(5,enemy) and game.card_target(8,enemy) and victim.boon==game.Tactics.BLESS,"即时禁疗不覆盖圣盾")
	victim.hp -= 1
	check(not victim.can_heal(),"禁疗生效")
	victim.cleanse()
	check(victim.can_heal(),"可净化禁疗")
	var prior: int = victim.hp
	await game.play_card(0,enemy)
	check(game.balance==17 and not victim.shielded() and victim.hp==prior and not game.card_target(11,enemy),"圣裁只移除圣盾")
	victim.add_shield(6)
	victim.set_boon(game.Tactics.BLESS)
	await game.play_card(0,enemy)
	check(game.balance==15 and victim.hp==prior-6 and not victim.shielded(),"圣裁清盾后造成原护盾值伤害")
	victim.frozen = 1
	victim.frozen_during_attack = true
	victim.set_boon(game.Tactics.BLESS)
	await game.play_card(0,enemy)
	check(victim.hp==prior-6 and not victim.frozen and not victim.frozen_during_attack,"火球被挡后解冻")
	victim.frozen = 1
	victim.hp = victim.stats.max_hp
	ally.unit.hp = ally.unit.stats.max_hp
	await game.play_card(0,ally)
	check(victim.frozen==1 and ally.unit.boon==game.Tactics.FIRE,"附着烈焰时尚未解冻")
	await game.order(ally,enemy)
	check(victim.frozen==0 and victim.hp==victim.stats.max_hp-ally.unit.stats.attack-game.tactics.fire_damage and ally.unit.hp==ally.unit.stats.max_hp,"烈焰伤害后解冻且不补反击")
	victim.add_shield(12)
	await game.play_card(0,enemy)
	check(enemy.unit==null,"圣裁击杀")
	game.reset_match()
	check(game.stage == game.Stage.EXCHANGE and game.army(1).is_empty() and game.blue.discard.is_empty(), "重新开局")
	await check_attack_actions(game)
	await check_turn_draw(game)
	await process_frame
	game.free()
	var tutorial = preload("res://scenes/training.tscn").instantiate()
	root.add_child(tutorial)
	check(tutorial.blue.hand == [0,1,13,5] and tutorial.castles[1].hp == 20, "教程开局")
	print("Battle failures: ",failures)
	quit(failures)
