extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func run() -> void:
	Engine.time_scale = 8
	var game = preload("res://scenes/front.tscn").instantiate()
	root.add_child(game)
	check(game.types.size() == 15 and game.types[13] == game.Rules.CAVALRY and game.types[14] == game.Rules.PRIEST and game.rules.counts().size() == game.types.size(), "牌库与卡牌索引")
	check(game.slots.size() == 18 and game.army(0).is_empty() and game.army(1).is_empty(), "空场开局")
	check(game.types[0].max_hp == 32 and game.types[0].attack == 8, "剑士属性")
	check(game.types[2].max_hp == 30 and game.types[2].attack == 10, "枪兵属性")
	check(game.types[13].max_hp == 26 and game.types[13].attack == 10, "骑兵属性")
	game.swaps.append(0)
	game.confirm()
	check(game.stage == game.Stage.PLAN and game.blue.hand.size() == game.rules.opening_hand, "换牌")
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
	game.reset_match()
	check(game.stage == game.Stage.EXCHANGE and game.army(1).is_empty() and game.blue.discard.is_empty(), "重新开局")
	game.free()
	var tutorial = preload("res://scenes/training.tscn").instantiate()
	root.add_child(tutorial)
	check(tutorial.blue.hand == [0,1,13,5] and tutorial.castles[1].hp == 24, "教程开局")
	print("Battle failures: ",failures)
	quit(failures)
