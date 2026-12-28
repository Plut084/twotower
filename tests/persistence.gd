extends SceneTree

const T = preload("res://scripts/cards/tactics.gd")
var failures := 0
var game
var a
var b

func _initialize():
	run.call_deferred()

func check(ok:bool, label:String):
	if not ok:
		failures += 1
		push_error(label)

func attack():
	game.spent_attack.clear()
	a.unit.hp = a.unit.stats.max_hp
	b.unit.hp = b.unit.stats.max_hp
	await game.order(a,b)

func run():
	Engine.time_scale = 12
	game = preload("res://scenes/front.tscn").instantiate()
	root.add_child(game)
	game.confirm()
	game.balance = 100
	a = game.slots[2]
	b = game.slots[9]
	game.deploy(a,0)
	game.deploy(b,0)
	var u = a.unit
	var v = b.unit
	check(game.attachment_or_command_cost(6)==2 and game.cost_of(6)==2,"冰冻术费用")
	check(game.tactics.fire_damage==12 and game.tactics.volley_damage==7 and T.WALL_BONUS==8,"附着伤害")
	for kind in [6,3,4,10,1,2,12]:
		var effect: int = game.effect_of(kind)
		v.cleanse()
		await attack()
		game.blue.hand.assign([kind])
		await game.play_card(0,a)
		var balance: int = game.balance
		var hp: int = v.hp
		check(game.spent_attack.has(u) and not game.can_strike(a,b),"附着不恢复攻击次数")
		await game.order(a,b)
		check(v.hp==hp and game.balance==balance and u.boon==effect,"重复攻击被拒绝且不消耗附着")
		game.spent_attack.clear()
		check(game.can_strike(a,b) and game.attack_price(false,a)==0 and game.attack_price(true,a)==0,"恢复攻击次数后可出手，附着不改变攻击费用")
		if effect == T.GUST:
			game.deploy(game.slots[10],0)
		await attack()
		check(game.balance==balance and u.boon==T.NONE and game.spent_attack.has(u) and not game.can_strike(a,b),"免战势仍消耗攻击次数")
		if effect == T.ICE:
			check(v.frozen==1,"霜刃冻结一阶段")
		if effect == T.GUST:
			game.remove_unit(game.slots[10])
	v.cleanse()
	u.set_boon(T.SUNDER)
	await attack()
	check(u.boon == T.NONE,"无盾目标仍消耗破盾令")
	u.set_boon(T.SUNDER)
	v.add_shield(20)
	v.set_boon(T.BLESS)
	await attack()
	check(u.boon == T.NONE and not v.shielded() and v.hp == v.stats.max_hp-u.stats.attack,"破盾先于伤害")
	u.set_boon(T.SUPPORT)
	v.frozen = 1
	await attack()
	check(u.boon == T.NONE,"无反击仍消耗援射")
	v.frozen = 0
	u.set_boon(T.SUPPORT)
	await attack()
	check(u.boon == T.NONE and u.hp == u.stats.max_hp-6,"援射不减免反击伤害")
	u.set_boon(T.VOLLEY)
	await attack()
	check(u.boon == T.NONE,"无额外目标仍消耗齐射")
	u.set_boon(T.VOLLEY)
	game.deploy(game.slots[12],0)
	await attack()
	check(u.boon == T.NONE and game.slots[12].unit.hp == 30-game.tactics.volley_damage,"齐射命中后消耗")
	for effect in [T.ICE,T.PIN]:
		u.set_boon(effect)
		v.frozen = 2
		v.rooted = true
		await attack()
		check(u.boon == T.NONE,"重复控制仍消耗")
		u.set_boon(effect)
		v.cleanse()
		await attack()
		check(u.boon == T.NONE and v.has_debuff(),"新增控制时消耗")
		v.cleanse()
	v.set_boon(T.BLESS)
	v.add_shield(25)
	v.cleanse()
	v.take_damage(0)
	check(v.shield == 20 and v.boon == T.BLESS,"护盾上限、净化和零伤害")
	v.take_damage(8)
	check(v.shield == 20 and v.boon == T.NONE,"圣盾优先于数值护盾")
	v.set_boon(T.ICE_ARMOR)
	v.take_damage(20)
	check(v.shield == 0 and v.boon == T.ICE_ARMOR,"数值护盾耗尽后仍有冰甲")
	await attack()
	check(u.frozen == 1 and v.boon == T.NONE,"冰甲受主动攻击后生效")
	u.cleanse()
	u.set_boon(T.GUST)
	game.deploy(game.slots[10],0)
	await attack()
	check(u.boon == T.NONE and b.unit == v and v.hp == v.stats.max_hp-u.stats.attack-8,"后格受阻加伤并消耗击退")
	u.set_boon(T.GUST)
	game.remove_unit(game.slots[10])
	await attack()
	check(u.boon == T.NONE and game.slots[10].unit == v and v.hp == v.stats.max_hp-u.stats.attack,"位移不加伤")
	for cell in game.slots:
		game.remove_unit(cell)
	var c = game.slots
	game.spent_attack.clear()
	game.blue.hand.assign([7,4,7])
	for i in [9,10,12,13,14]:
		game.deploy(c[i],0)
	game.deploy(c[3],0)
	check(game.attachment_or_command_cost(4)==2 and game.attachment_or_command_cost(11)==2,"齐射和圣裁费用")
	check(game.affected_slots(game.types[7],c[9]).size()==4 and game.card_target(7,c[11]),"雷鸣击覆盖四格并可选空格")
	check(game.square_area(game.types[7],c[17]).size()==4,"田字格边缘收回")
	check(game.target_cost(7,c[3])==3 and game.target_cost(7,c[9])==3,"雷鸣击直施和附着均为三费")
	c[13].unit.add_shield(4)
	c[10].unit.add_shield(12)
	await game.play_card(0,c[9])
	check(c[13].unit.shield==0 and c[13].unit.hp==24,"雷鸣击破盾后扣除剩余伤害")
	check(c[10].unit.shield==2 and c[10].unit.hp==30,"雷鸣击有盾伤害十点")
	for i in [9,12,14]:
		check(c[i].unit.hp==30-(0 if i==14 else 8),"田字格伤害")
	await game.play_card(0,c[9])
	check(c[9].unit.hp==12 and c[10].unit.hp==22 and c[12].unit.hp==22,"箭雨单行伤害")
	await game.play_card(0,c[3])
	u = c[3].unit
	var before: int = game.balance
	check(game.can_step(c[3],c[5]) and game.step_price(c[3])==0,"雷霆移动两格")
	await game.order(c[3],c[5])
	check(game.balance==before and u.shield==4 and not u.lightning_move and u.lightning_attack,"免费移动后保留攻击强化")
	check(game.step_price(c[5])==game.step_cost and game.attack_price(false,c[5])==0,"强化分开计次")
	await game.order(c[5],c[12])
	check(game.balance==before and u.boon==T.NONE and c[12].unit.hp==8 and c[13].unit.hp==24,"雷霆攻击加六且不溅射")
	check(u.hp==28 and u.shield==0,"先移动再攻击不重复获得护盾")
	game.deploy(c[17],0,0)
	u = c[17].unit
	u.set_boon(T.LIGHTNING)
	var hp: int = game.castles[1].hp
	await game.order(c[17],game.castles[1])
	check(game.balance==before and game.castles[1].hp==hp-14 and u.shield==4 and u.lightning_move and not u.lightning_attack,"先攻城保留移动强化")
	await game.order(c[17],c[15])
	check(c[17].unit==u and u.lightning_move and not game.can_step(c[17],c[15]),"雷霆无法在攻城后立即移动")
	game.spent_attack.clear()
	await game.order(c[17],c[15])
	check(c[15].unit==u and game.balance==before and u.shield==4 and u.boon==T.NONE,"下阶段雷霆仍可免费移动两格，不重复获得护盾")
	for cell in c:
		game.remove_unit(cell)
	game.moved.clear()
	game.spent_attack.clear()
	game.deploy(c[3],0)
	game.deploy(c[12],0)
	game.blue.hand.assign([0,1,13])
	before = game.balance
	for kind in [0,1,2,12]:
		check(game.attachment_or_command_cost(kind)==2,"士兵指令两费")
	await game.play_card(0,c[3])
	u = c[3].unit
	check(game.balance==before-2 and u.shield==12,"坚守立即加盾")
	check(c[5] in game.dash_cells(c[3]),"突进两格")
	game.deploy(c[4],0)
	check(c[5] not in game.dash_cells(c[3]),"突进不可穿人")
	game.remove_unit(c[4])
	game.moved[u]=true
	await game.play_card(1,c[3],c[4])
	check(game.balance==before-5 and c[4].unit==u and u.shield==16 and game.moved.has(u),"已移动后突进一格加盾")
	check(not game.can_strike(c[4],c[12]),"剑士原射程")
	await game.play_card(0,c[4])
	check(game.can_strike(c[4],c[12]) and not game.can_counter(c[4],c[12]),"援射只增加主动攻击射程")
	await game.order(c[4],c[12])
	check(game.balance==before-7 and u.boon==T.NONE and game.spent_attack.has(u),"远距攻击消耗援射和攻击次数")
	game.deploy(c[0],1)
	check(game._front_targeting.in_reach(c[0],1) and game._front_targeting.in_reach(c[0],2) and not game._front_targeting.in_reach(c[0],3),"弓手射程")
	game.blue.hand.assign([13])
	await game.play_card(0,c[0],c[2])
	check(c[2].unit!=null and c[2].unit.shield==4 and not game.moved.has(c[2].unit),"突进两格保留移动次数")
	print("Persistence failures: ",failures)
	quit(failures)
