extends SceneTree

var front
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func place(x:int,y:int,kind:int,team:int):
	var slot = front.slots.filter(func(c): return front.coords(c) == Vector2i(x,y))[0]
	front.deploy(slot,kind)
	slot.unit.team = team
	return slot

func check(ok:bool,label:String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func reset_board() -> void:
	for cell in front.slots:
		front.remove_unit(cell)
	front.red.hand.clear()
	front.balance = 2
	front.castles[0].hp = 100

func run() -> void:
	front = preload("res://scenes/front.tscn").instantiate()
	root.add_child(front)
	front.side = 1
	reset_board()
	place(1,0,0,1)
	place(2,0,0,0).unit.hp = 1
	place(0,2,0,1)
	front.castles[0].hp = 1
	check(front.choose_enemy_action().get("cell") == front.castles[0],"直接攻城获胜")

	reset_board()
	place(3,1,0,1)
	place(2,1,0,0)
	var weak = place(3,2,0,0)
	weak.unit.hp = 1
	check(front.choose_enemy_action().get("cell") == weak,"优先击杀")

	reset_board()
	var fragile = place(3,1,0,1)
	fragile.unit.hp = 1
	place(2,1,0,0).unit.shield = 20
	var safe = front.choose_enemy_action()
	check(not safe.has("origin") or not safe.cell.unit,"避免送死")

	reset_board()
	place(1,1,1,1)
	check(front.choose_enemy_action().get("cell") == front.castles[0],"弓手攻城")
	front.spent_attack[front.army(1)[0].unit] = true
	check(not front.choose_enemy_action().has("origin"),"弓手保留攻城射程")
	front.spent_attack.clear()

	reset_board()
	place(1,0,0,0)
	var victim = place(2,2,0,0)
	victim.unit.hp = 1
	front.red.hand.assign([3])
	check(front.choose_enemy_action().get("cell") == victim,"火球收尾")

	reset_board()
	place(1,0,0,1)
	front.castles[0].hp = 1
	var move = front.choose_enemy_action()
	check(move.has("origin") and front.coords(move.cell).x == 0,"移动后可攻城获胜")

	reset_board()
	front.red.hand.assign([0,1,2])
	check(front.choose_enemy_action().has("card"),"空场部署")
	for kind in front.types.size():
		reset_board()
		var ally = place(3,1,0,1)
		ally.unit.hp = 6
		var foe = place(2,1,0,0)
		foe.unit.shield = 10
		place(2,0,1,0)
		front.red.hand.assign([kind])
		for points in [0,3]:
			front.balance = points
			var action = front.choose_enemy_action()
			if action.has("card"):
				front.aid_attachment = action.get("aid_attachment",false)
				check(front.card_target(kind,action.cell),"卡牌目标 %d" % kind)
				if action.has("landing"):
					check(action.landing in front.landing_cells(kind,action.cell),"落点 %d" % kind)
				front.aid_attachment = false
			elif action.has("origin"):
				check(front.can_strike(action.origin,action.cell) or front.can_step(action.origin,action.cell),"行动 %d" % kind)
	print("Card scenarios: ",front.types.size()*2)
	print("AI failures: ",failures)
	quit(failures)
