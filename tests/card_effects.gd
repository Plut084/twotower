extends SceneTree

const EffectText = preload("res://scripts/presentation/effect_text.gd")
const Icons = preload("res://scripts/presentation/effect_icons.gd")
const Spell = preload("res://scripts/cards/spell.gd")
const Tactics = preload("res://scripts/cards/tactics.gd")
const SPELL_ICONS := ["damage","damage","heal","frost","damage","heal","damage","shift","ward"]
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func has_icon(label: EffectText, key: String) -> bool:
	for line in label.lines:
		if Icons.texture(key) in line:
			return true
	return false

func check_action_text(game, kind: int) -> void:
	var action: int = game.effect_of(kind)
	var data = game.types[kind]
	var category := "command"
	if data is Spell:
		category = "curse" if data.attaches_to_enemy() else "attach"
	var title: String = game.card_name(kind)
	check(Tactics.action_type(action) == category,title+" · 指令或附着阵营")
	var detail: EffectText = game._front_hud.detail_effect
	check_hidden_badges(game.cards[0],title)
	check(detail.visible and Icons.ICONS[category][0] in detail.text and Tactics.TITLES[action] in detail.text,title+" · 悬浮说明保留指令或附着文字")
	check(not has_icon(detail,category) and not detail.lines.is_empty() and Icons.texture(Tactics.ACTION_ICONS[action]) not in detail.lines[0],title+" · 悬浮标题隐藏角标")

func check_hidden_badges(card: Control, title: String) -> void:
	for path in ["ActionType","ActionIcon"]:
		var badge := card.get_node_or_null(path) as Control
		check(not badge or not badge.visible,title+" · 隐藏角标 "+path)

func check_cards(game) -> void:
	var hud = game._front_hud
	for kind in game.types.size():
		var data = game.types[kind]
		var title: String = game.card_name(kind)
		game.mine.hand.assign([kind])
		game.refresh_ui()
		var flame := game.cards[0].get_node_or_null("CostFlame") as TextureRect
		check(flame and flame.texture == Icons.texture("momentum") and flame.mouse_filter == Control.MOUSE_FILTER_IGNORE,title+" · 手牌战势蓝焰")
		var values = game.cards[0].get_node_or_null("CardValues")
		check(values is EffectText and values.mouse_filter == Control.MOUSE_FILTER_IGNORE,title+" · 卡面图标不阻挡鼠标")
		if not values is EffectText:
			continue
		if data is Spell:
			var key: String = SPELL_ICONS[data.effect]
			var amount: int = 1 if data.effect in [Spell.Effect.WIND,Spell.Effect.HOLY_SHIELD] else data.power
			check(has_icon(values,key) and "[%s]%d" % [key,amount] in values.text,title+" · 直接施法图标与数值")
		else:
			check(has_icon(values,"attack") and "[attack]%d" % data.attack in values.text,title+" · 攻击")
			check(has_icon(values,"hp") and "[hp]%d" % data.max_hp in values.text,title+" · 生命")
		check("[" not in values.accessibility_name and not values.accessibility_name.is_empty(),title+" · 图标可朗读")
		game.inspect_piece(0,null)
		if not data is Spell:
			check(hud.detail_body.text == game.rules.ability(kind,true),title+" · 换牌时兵种说明只显示专属能力")
			if hud.detail_body.text.is_empty():
				check(hud.detail_body.size.y == 0,title+" · 无专属能力时不留空行")
		check(hud.detail_badge.text == "[cost]%d" % data.cost and not has_icon(hud.detail_effect,"cost"),title+" · 两种用法同价只标一次")
		check(game.card_hint(kind).count("[cost]") == 1,title+" · 选牌提示不重复标价")
		check_action_text(game,kind)
		game.swaps.append(0)
		game.refresh_ui()
		var card = game.cards[0]
		check(not card.has_node("CardValues") and card.get_children().any(func(node): return node is Label and node.text == "换掉"),title+" · 换牌标记替代卡面数值")
		check_hidden_badges(card,title+" · 换牌")
		game.swaps.clear()

func check_details(game) -> void:
	var hud = game._front_hud
	game.stage = game.Stage.PLAN
	game.orders.available = [[game.Orders.BAN],[game.Orders.BAN]]
	for kind in game.types.size():
		game.mine.hand.assign([kind])
		game.refresh_ui()
		game.inspect_piece(0,null)
		if game.types[kind] is Spell:
			check_hidden_badges(game.cards[0],game.card_name(kind)+" · 魔法禁区")
			check(has_icon(hud.detail_body,"seal") and not hud.detail_effect.visible,"魔法禁区隐藏法术附着")
			check(game.cards[0].has_node("CardValues"),"魔法禁区保留直接施法数值")
		else:
			check_action_text(game,kind)
	var cell = game.slots[0]
	game.deploy(cell,0)
	cell.unit.hp -= 3
	cell.unit.add_shield(7)
	cell.unit.set_boon(game.Tactics.FIRE)
	game.inspect_piece(-1,cell)
	var vitals: EffectText = cell.unit.get_node("Vitals")
	check(has_icon(vitals,"hp") and "[shield]7" in vitals.text,"生命和护盾用卡面图标分开显示")
	check("[hp]%d/%d" % [cell.unit.hp,cell.unit.stats.max_hp] in hud.detail_values.text,"场上当前生命与上限")
	check("[shield]7" in hud.detail_body.text and has_icon(hud.detail_effect,"fire"),"场上护盾与已附着效果")

func check_previews(game) -> void:
	game.orders.available = [[game.Orders.CAST],[]]
	game.mine.hand.assign([5,7,11])
	game.selected = 0
	game.refresh_ui()
	game.inspect_piece(0,null)
	check(game._front_hud.detail_badge.text == "[cost]0" and "[cost]1" in game._front_hud.detail_effect.text,"施法减费不改变附着费用")
	check("[cost]0" in game.card_hint(5) and "[cost]1" in game.card_hint(5),"军令使两种用法费用不同时保留各自价格")
	check(game.cards[0].get_node("Cost").text == "0" and has_icon(game._front_hud.detail_badge,"momentum"),"零费手牌与详情都显示蓝焰")
	var ally = game.slots[0]
	game.deploy(ally,0)
	ally.unit.hp -= 3
	game.update_aim(ally,false)
	check("[heal]3" in game.status.text and "[shield]+5" in game.status.text,"圣光术区分实际治疗与溢出护盾")
	for i in [9,10,12,13]:
		game.deploy(game.slots[i],0)
		game.slots[i].unit.add_shield(2)
	game.update_aim(game.slots[9],false)
	check(game.cards[0].get_node("Cost").text == "1","切换为敌军附着时焰心显示附着费用")
	game.update_aim(ally,false)
	check(game.cards[0].get_node("Cost").text == "0","切回直接施法时恢复减免费用")
	game.selected = 1
	game.refresh_ui()
	game.update_aim(game.slots[9],false)
	check(game.status.text.count("[hp]30→22") == 4 and game.status.text.count("[shield]2→0") == 4,"雷鸣击对每个有盾目标单独计算")
	check(game.status.lines.size() == 2,"四目标带盾预览分成两行")
	game.selected = 2
	game.refresh_ui()
	game.update_aim(game.slots[9],false)
	check("[shield]2 → 0" in game.status.text and "[hp]30 → 28" in game.status.text,"圣裁先清盾再扣血")
	game.clear_selection()

func run() -> void:
	var game = preload("res://scenes/front.tscn").instantiate()
	root.add_child(game)
	for key in Icons.ICONS:
		var texture := Icons.texture(key)
		check(texture != null and texture.get_size() == Vector2(16,16),"有效图标 "+key)
	for action in Tactics.TITLES.size():
		check(Tactics.ACTION_ICONS.has(action) and Icons.ICONS.has(Tactics.ACTION_ICONS[action]),"动作图标 "+Tactics.TITLES[action])
	check_cards(game)
	check_details(game)
	check_previews(game)
	var orders = game.orders
	orders.deal(game)
	orders.dealt[2] = game.Orders.RAIN
	orders.reveal(2)
	check(orders.emblems[2].visible and has_icon(orders.faces[2],"move"),"揭晓暴雨军令")
	orders.deal(game)
	check(not orders.emblems[2].visible and not has_icon(orders.faces[2],"move") and orders.faces[2].text == "封存","新一轮不泄露公共军令")
	game.free()
	await process_frame
	print("Card effect failures: ",failures)
	quit(failures)
