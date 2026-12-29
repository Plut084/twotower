extends SceneTree

const O = preload("res://scripts/front/orders/front_orders.gd")
const EffectText = preload("res://scripts/presentation/effect_text.gd")
var game
var orders
var cells
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func scenario(blue: Array, red := []) -> void:
	for cell in cells:
		game.remove_unit(cell)
	game.clear_selection()
	game.newly_deployed.clear()
	game.spent_attack.clear()
	game.moved.clear()
	game.stage = game.Stage.PLAN
	game.side = 0
	game.balance = 20
	orders.available = [blue,red]

func check_single_use() -> void:
	# 按牌面逐项验证，双条件军令分别从两条路径触发。
	var actions := [
		[O.SUPPLY],[O.RECRUIT],[O.CAST],[O.COMMAND],
		[O.MOVE],[O.MOVE],[O.RECRUIT,O.SUPPLY],[O.CAST,O.COMMAND],
		[O.ATTACK],[O.ATTACK],[O.RECRUIT],[O.COUNTER],
		[O.HEAL],[O.SIEGE],[O.RECRUIT],[O.MOVE],
		[O.ATTACK,O.SIEGE],[O.RECRUIT],[O.ATTACK,O.SIEGE],[O.RECRUIT],
		[O.CAST,O.RECRUIT],[O.MOVE],[O.RECRUIT],[O.SIEGE]
	]
	for id in O.PERSONAL:
		for team in 2:
			for action in actions[id]:
				var label: String = O.TITLES[id]
				var other := O.RECRUIT if id == O.SUPPLY else O.SUPPLY
				orders.available = [[],[]]
				orders.available[team] = [id,O.FOG]
				orders.available[1-team] = [other,O.FOG]
				orders.price(2,team,action,true)
				if id in [O.HEAVY,O.SHORTAGE]:
					orders.consume(team,action,false)
				check(orders.active(team,id),label+" 预览或条件不符不消耗")
				orders.consume(team,action,true)
				check(not orders.active(team,id),label+" 首次触发即失效")
				for again in actions[id]:
					check(orders.price(2,team,again,true)==2,label+" 不重复调整战势")
					orders.consume(team,again,true)
				check(orders.available[team]==[O.FOG] and orders.available[1-team]==[other,O.FOG],label+" 保留战场与对方军令")
	orders.available = [[],[]]


func check_card_text() -> void:
	for id in O.TITLES.size():
		var title: String = O.TITLES[id]
		var slot := 0 if id in O.PERSONAL else 2
		orders.dealt[slot] = id
		orders.history.ids = orders.dealt.duplicate()
		orders.reveal(slot)
		var hover: Control = orders.history.make_card(slot)
		for card in [orders.cards[slot],hover]:
			for line in card.get_children():
				if line is EffectText:
					check(O.description(id) in line.text,title+" · 军令原文")
					check(line.get_rect().end.y <= (212 if card == hover else 262),title+" · 正文与生效条件分开")
					for runs in line.lines:
						check(line.line_width(runs,17) <= line.size.x,title+" · 说明能以至少 17 像素显示")
		hover.free()
	orders.history.clear()
	check("战势消耗" in O.description(O.CAST),"施法令标明战势消耗")
	check("射程" in O.description(O.FOG) and "祈愈" in O.description(O.FOG),"浓雾标明射程和祈愈")
	check("上下左右" in O.description(O.ALONE),"孤军奋战标明相邻范围")


func run() -> void:
	Engine.time_scale = 8
	var court = preload("res://scenes/court.tscn").instantiate()
	root.add_child(court)
	court._card_catalog.category = 3
	for id in O.TITLES.size():
		court._card_catalog.select_card(court._card_catalog.data.size()+id)
		check(not O.description(id).is_empty(),O.TITLES[id])
		if id % 12 == 0 or id == 31:
			await process_frame
	court.free()
	game = preload("res://scenes/front.tscn").instantiate()
	root.add_child(game)
	game.orders_enabled = false
	cells = game.slots
	orders = game.orders
	check_card_text()
	check_single_use()
	seed(491)
	var previous := []
	var fields := 0
	var instants := 0
	game.blue.discard.append(0)
	game.blue.deck.append(1)
	var seen := {}
	for i in 10000:
		var deal: Array = orders.draw_orders(previous)
		check(deal[0] in O.PERSONAL and deal[1] in O.PERSONAL and deal[0] != deal[1],"专属位")
		check(deal[2] in O.FIELD or deal[2] in O.INSTANT,"公共位")
		for id in deal:
			check(id not in previous,"连续去重")
			seen[id] = true
		if deal[2] in O.FIELD:
			fields += 1
		if deal[2] in O.INSTANT:
			instants += 1
		previous = deal
	print("10000 deals, field orders: ",fields," instant: ",instants)
	check(seen.size()==40 and fields in range(6800,7200) and instants in range(2800,3200) and fields+instants==10000 and O.PERSONAL.size()==24,"抽取分布")
	orders.dealt = [O.HASTE,O.AID,O.FOG]
	orders.public_active = false
	orders.finish_phase()
	check(orders.history.ids[2]==-1 and not orders.active(0,O.FOG),"封存")
	orders.public_active = true
	orders.finish_phase()
	orders.consume(0,O.MOVE)
	check(game.range_text(1)=="1" and game.range_text(14)=="1–2" and orders.active(1,O.FOG),"浓雾")
	scenario([O.HASTE,O.DRUM])
	game.blue.hand.assign([13])
	await game.play_card(0,cells[3])
	check(game.can_step(cells[3],cells[12]) and not game.ready_unit(cells[3]),"新兵仅可行军三格")
	await game.order(cells[3],cells[12])
	check(cells[12].unit != null and orders.available[0].is_empty(),"急行消耗")
	scenario([O.HASTE,O.RAIN])
	game.deploy(cells[3],13)
	check(not game.can_step(cells[3],cells[5]),"暴雨优先")
	scenario([O.PREPARE,O.FORTIFY])
	game.blue.hand.assign([0])
	await game.play_card(0,cells[3])
	check(cells[3].unit.shield == 16,"部署叠盾")
	orders.available[0] = [O.HEAVY]
	game.newly_deployed.clear()
	check(game.step_price(cells[3]) == game.step_cost+1,"重甲加费")
	await game.order(cells[3],cells[4])
	check(cells[4].unit.shield == 20,"重甲上限")
	scenario([O.ASSAULT,O.DESPERATE],[O.RIPOSTE,O.DESPERATE])
	game.deploy(cells[5],0)
	game.deploy(cells[12],0)
	var a = cells[5].unit
	var b = cells[12].unit
	await game.order(cells[5],cells[12])
	check(b.hp == b.stats.max_hp-a.stats.attack-13 and a.hp == a.stats.max_hp-6-11,"攻击与反击")
	check(orders.available == [[],[O.DESPERATE]],"独立消耗")
	scenario([O.AID,O.SUN])
	game.deploy(cells[0],0)
	game.deploy(cells[1],0)
	cells[0].unit.hp -= 15
	cells[1].unit.hp -= 20
	game.blue.hand.assign([8])
	await game.play_card(0,cells[0])
	check(cells[0].unit.hp == cells[0].unit.stats.max_hp-5 and cells[1].unit.hp == cells[1].unit.stats.max_hp-5,"群疗优先级")
	check(orders.available[0] == [O.SUN],"战场令保留")
	orders.available[0] = [O.BAN]
	game.deploy(cells[9],0)
	check(not game.card_target(5,cells[9]) and game.card_target(5,cells[0]) and game.card_target(0,cells[0]),"禁止附着")
	scenario([O.BREACH,O.SACRIFICE])
	game.deploy(cells[11],0)
	var attacker = cells[11].unit
	attacker.team = 0
	attacker.hp = 8
	attacker.add_shield(15)
	var after = game.castles[1].hp-attacker.stats.attack-20
	await game.order(cells[11],game.castles[1])
	check(game.castles[1].hp == after and not cells[11].unit,"破釜沉舟")
	scenario([O.RESERVE,O.SHORTAGE])
	game.deploy(cells[4],1)
	game.deploy(cells[12],0)
	check(game.attack_price()==0 and game.attack_price(true)==0,"攻击与攻城均为零费，进攻令不返还战势")
	check(game.strike_power(cells[4].unit,cells[12]) == maxi(0,cells[4].unit.stats.attack-6),"远射减伤")
	orders.consume(0,O.ATTACK,false)
	check(orders.available[0]==[O.SHORTAGE],"近战保留箭矢短缺")
	await game.order(cells[4],cells[12])
	check(orders.available[0].is_empty(),"远射消耗")
	scenario([O.REGROUP,O.CONSCRIPT])
	game.blue.hand.assign([0])
	await game.play_card(0,cells[3])
	check(game.blue.hand.size()==1 and cells[3].unit.hp==cells[3].unit.stats.max_hp-8 and game.balance==19,"征召与抽牌")
	scenario([O.RECRUIT,O.MANA])
	check(game.cost_of(0)==game.types[0].cost and game.cost_of(3)==game.types[3].cost-1,"魔力充盈")
	orders.consume(0,O.CAST)
	check(orders.available[0]==[O.RECRUIT],"二选一")
	scenario([O.AID,O.DECAY])
	game.deploy(cells[3],0)
	cells[3].unit.hp -= 1
	game.blue.hand.assign([5])
	await game.play_card(0,cells[3])
	check(cells[3].unit.shield==2 and orders.available[0]==[O.DECAY],"圣光溢出护盾向下取整")
	scenario([O.ALONE],[O.ALONE])
	game.deploy(cells[5],0)
	game.deploy(cells[12],0)
	check(game.strike_power(cells[5].unit,cells[12])==12 and game.counter_power(cells[5],cells[12])==10,"孤军奋战")
	game.deploy(cells[4],0)
	check(game.strike_power(cells[5].unit,cells[12])==8,"有友军时不加伤")
	orders.available[0] = [O.MORALE]
	check(game.strike_power(cells[5].unit,cells[12])==11,"战意高昂")
	orders.available[0] = [O.WALL,O.BREACH]
	cells[5].unit.set_boon(game.Tactics.FIRE)
	check(game.strike_power(cells[5].unit,game.castles[1])==23,"城防与烈焰叠加")
	orders.reset()
	for agree in [false,true]:
		game.round_number += 1
		orders.deal(game)
		orders.dealt = [O.MUD,O.LIGHT,O.RAIN]
		while orders.busy:
			await process_frame
		orders.confirm_phase()
		while orders.busy:
			await process_frame
		check(orders.dealt[2] not in O.PERSONAL and orders.faces[2].text=="封存","投票前隐藏公共令")
		orders.red_agrees = true
		orders.vote(agree)
		while orders.busy:
			await process_frame
		orders.confirm_phase()
		await orders.finished
		check(game.step_price()==game.step_cost+1 and orders.price(game.step_cost,1,O.MOVE)==game.step_cost-1,"原公共军令只影响持有方")
		for team in 2:
			check(orders.active(team,orders.dealt[2])==agree,"同意或封存")
		check(orders.history.ids[2]==(orders.dealt[2] if agree else -1),"历史记录保密")
	print("orders failures: ",failures)
	quit(failures)
