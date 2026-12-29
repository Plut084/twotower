extends SceneTree

const PORTER := 15
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func run() -> void:
	Engine.time_scale = 6
	var game = preload("res://scenes/front.tscn").instantiate()
	root.add_child(game)
	game.orders_enabled = false
	game.confirm()
	var rules = game.rules
	var path := "res://.godot/porter-%d.cfg" % Time.get_ticks_usec()
	var deck: Array = rules.counts()
	deck[0] -= 1
	deck[1] += 1
	var old := ConfigFile.new()
	old.set_value("deck","counts",deck.slice(0,PORTER))
	check(old.save(path) == OK and rules.load_deck(path) == deck,"保留旧卡组")
	deck[1] -= 1
	deck[PORTER] = 1
	check(rules.save_deck(deck,path) == OK and rules.load_deck(path) == deck,"携带辎重兵并读档")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	var c = game.slots
	game.blue.hand.assign([PORTER,PORTER,PORTER])
	game.balance = 2
	game.refresh_ui()
	check(game.target_cost(PORTER,c[0]) == 2,"部署费用")
	await game.play_card(0,c[0])
	check(c[0].unit.hp == 22 and game.balance == 0 and not game.card_target(PORTER,c[0]),"部署不立即回费，新兵无法转交")
	game.deploy(c[2],0)
	game.deploy(c[9],0)
	game.deploy(c[17],PORTER,0)
	check(not game.can_strike(c[17],game.castles[1]),"不能攻城")
	check(game.can_strike(c[2],c[9]) and game.target_cost(PORTER,c[2]) == 2,"指令和部署同费")
	c[2].unit.rooted = true
	check(not game.card_target(PORTER,c[2]),"定身不能转交")
	c[2].unit.rooted = false
	c[2].unit.frozen = 1
	check(not game.card_target(PORTER,c[2]),"冻结不能转交")
	c[2].unit.cleanse()
	game.selected = 0
	game.refresh_ui()
	game.update_aim(c[2],false)
	game.update_forecast(Vector2.ZERO,-1,c[2])
	check(game.gauge.projected == 1 and game.gauge.projected_extra == 0,"零战势时预览净回一费")
	await game.play_card(0,c[2])
	check(game.balance == 1 and game.side == 0 and game.moved.has(c[2].unit),"越线前完成回费")
	check(not game.card_target(PORTER,c[2]) and not game.can_step(c[2],c[1]) and game.can_strike(c[2],c[9]),"不能重复转交，保留攻击")
	await game.play_card(0,c[2])
	check(game.balance == 1 and game.blue.hand == [PORTER],"无效转交不扣牌或费用")
	game.remove_unit(c[17])
	check(rules.transport_enabled and "运输" in rules.ability(PORTER,true),"正式对局启用回合开始运输")
	rules.transport_enabled = false
	game.side = 1
	game.overdraft = 1
	await game.change_side(2)
	check(game.balance == 3 and game.transport_gain == 0 and game.gauge.points == 3,"关闭运输时只结算基础战势与金火")
	rules.transport_enabled = true
	for i in 2:
		game.side = 1
		await game.change_side(2)
		check(game.balance == 3 and game.transport_gain == 1,"每次己方回合开始恢复一次")
		game.refresh_ui()
		check(game.balance == 3 and game.gauge.points == 3 and c[0].unit.motion.body.delivery == 1.0,"运输特效结束，刷新不重复增加战势")
	check(game.can_step(c[0],c[1]) and not game.card_target(1,c[0]),"可以行军，不可接受纯攻击强化")
	c[0].unit.set_boon(game.Tactics.LIGHTNING)
	await game.order(c[0],c[1])
	check(c[1].unit and c[1].unit.boon == game.Tactics.NONE and c[1].unit.shield == 4 and game.balance == 3,"雷霆移动后不残留无效的攻击强化")
	game.remove_unit(c[1])
	game.deploy(c[0],PORTER)
	game.deploy(c[1],0,1)
	check(not game.can_strike(c[0],c[1]) and not game.can_counter(c[0],c[1]),"贴身也无法攻击或反击")
	game.deploy(c[3],PORTER)
	game.side = 1
	game.change_side(2)
	await create_timer(0.3).timeout
	game.refresh_ui()
	check(game.gauge.points == 2 and game.pending_transport == 2 and c[0].unit.motion.body.delivery > 0,"先播放恢复特效，战势图标不提前增加")
	while game.handing_over:
		await process_frame
	check(game.balance == 4 and game.gauge.points == 4,"两名辎重兵各恢复一点")
	game.side = 1
	await game.change_side(4)
	check(game.balance == 5 and game.transport_gain == 1,"运输不突破上限")
	game.side = 1
	game.overdraft = 3
	game.refresh_ui()
	check(game.gauge.incoming == 3,"蓄势只显示三团均衡之火")
	await game.change_side(2)
	check(game.balance == 5 and game.gauge.points == 5 and game.transport_gain == 0,"已达上限时不产生运输奖励")
	game.remove_unit(c[0])
	game.remove_unit(c[3])
	game.side = 1
	await game.change_side(2)
	check(game.balance == 2,"离场不改变战势")
	game.deploy(c[9],PORTER,1)
	game.blue.hand.assign([3])
	game.balance = 0
	game.selected = 0
	game.refresh_ui()
	game.update_aim(c[9],false)
	game.update_forecast(Vector2.ZERO,-1,c[9])
	check(game.gauge.projected_next == 2,"只预览借火的两点，不预加基础战势和运输")
	c[9].unit.hp = 10
	game.update_forecast(Vector2.ZERO,-1,c[9])
	check(game.gauge.projected_next == 1,"击破辎重兵获得一点，仅借一团火")
	await game.play_card(0,c[9])
	check(not c[9].unit and game.balance == 0 and game.overdraft == 1,"法术缴获在透支前结算")
	await check_capture(game)
	game.free()
	print("Porter failures: ",failures)
	quit(failures)


func check_capture(game) -> void:
	var c = game.slots
	game.deploy(c[9],PORTER,1)
	c[9].unit.hp = 8
	c[9].unit.add_shield(2)
	game.source = c[2]
	game.update_aim(c[9],false)
	game.update_forecast(Vector2.ZERO,-1,c[9])
	check(game.gauge.projected == 0,"护盾挡住致命伤时无奖励")
	c[2].unit.set_boon(game.Tactics.SUNDER)
	game.update_forecast(Vector2.ZERO,-1,c[9])
	check(game.gauge.projected == 1,"破盾击杀预览")
	await game.order(c[2],c[9])
	check(game.balance == 1 and not c[9].unit and game.resolving_gain == 0,"普通攻击击杀只奖励一次")
	check(game.gauge.get_child_count() > 0,"击破奖励飞向战势条")
	await create_timer(0.4).timeout
	check(game.gauge.get_child_count() == 0,"缴获特效自动清理")
	game.spent_attack.clear()
	c[2].unit.set_boon(game.Tactics.VOLLEY)
	for index in [9,12,15]:
		game.deploy(c[index],PORTER,1)
		c[index].unit.hp = 6
	c[15].unit.set_boon(game.Tactics.BLESS)
	game.source = c[2]
	game.update_aim(c[9],false)
	game.update_forecast(Vector2.ZERO,-1,c[9])
	check(game.gauge.projected == 3,"齐射预览只统计实际击破的辎重兵")
	await game.order(c[2],c[9])
	check(game.balance == 3 and c[15].unit and not c[12].unit,"齐射击破两人恢复两点")
	game.remove_unit(c[15])
	game.balance = 0
	game.overdraft = game.OVERDRAFT_LIMIT
	game.blue.hand.assign([4,11])
	for index in [9,10,11]:
		game.deploy(c[index],PORTER,1)
		c[index].unit.hp = 10
	game.selected = 0
	game.refresh_ui()
	game.update_aim(c[9],false)
	game.update_forecast(Vector2.ZERO,-1,c[9])
	check(game.gauge.projected == 1 and game.gauge.projected_extra == 0,"金火用完仍可用三次缴获抵扣箭雨费用")
	await game.play_card(0,c[9])
	check(game.balance == 1 and game.overdraft == game.OVERDRAFT_LIMIT,"箭雨逐名缴获，不恢复已用金火")
	game.deploy(c[9],PORTER,1)
	c[9].unit.hp = 5
	c[9].unit.add_shield(5)
	c[9].unit.set_boon(game.Tactics.BLESS)
	check(game.card_target(11,c[9]),"圣裁清盾后击破可抵扣费用")
	await game.play_card(0,c[9])
	check(game.balance == 0 and not c[9].unit,"圣裁按清除的护盾造成伤害并缴获")
	game.deploy(c[9],0,1)
	game.deploy(c[2],PORTER,0)
	c[2].unit.hp = 1
	game.side = 1
	game.balance = 4
	await game.order(c[9],c[2])
	check(game.balance == 5 and not c[2].unit,"红方击破蓝方辎重兵同样获得战势")
	game.spent_attack.clear()
	game.deploy(c[2],PORTER,0)
	c[2].unit.hp = 1
	await game.order(c[9],c[2])
	check(game.balance == 5 and not c[2].unit,"缴获不突破战势上限")
