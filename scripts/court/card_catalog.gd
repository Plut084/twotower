extends RefCounted

const Controller = preload("res://scripts/court/court.gd")

var court: Controller

const Spell = preload("res://scripts/cards/spell.gd")
const Tactics = preload("res://scripts/cards/tactics.gd")

const Body = preload("res://scripts/presentation/body.gd")

const Icon = preload("res://scripts/presentation/spell_fx.gd")

var match_only := false
var category := 0

var chosen := 0

var data := []

var counts := []

var actions := []

var ranges := []

var names := []


func _init(scene: Controller) -> void:
	court = scene


func load_cards(model, in_battle := false) -> void:
	data = [model.swordsman, model.archer, model.spearman] + model.rules.spells
	if model.rules.axeman_count > 0:
		data.append(model.Rules.AXEMAN)
	counts = model.blue.starting_counts.duplicate() if in_battle else model.rules.counts()
	match_only = in_battle
	for i in data.size():
		actions.append(Tactics.SUNDER if data[i] == model.Rules.AXEMAN else i if i < 3 else data[i].attachment_action())
		names.append("斧兵" if data[i] == model.Rules.AXEMAN else model.NAMES[i] if i < 3 else Spell.TITLES[data[i].effect])
		ranges.append(model.range_text(i) if not data[i] is Spell else "")


func portrait(parent, i: int, pos: Vector2, zoom: float) -> void:
	var sprite = Body.new() if not data[i] is Spell else Icon.new()
	if not data[i] is Spell:
		sprite.kind = i
		pos.y += zoom*10
	else:
		sprite.icon = data[i].effect
	sprite.position = pos
	sprite.scale = Vector2.ONE*zoom
	parent.add_child(sprite)


func filter_cards(i: int) -> void:
	category = i
	chosen = -1
	court.show_page("cards",false)


func select_card(i: int) -> void:
	chosen = i
	court.show_page("cards",false)


func cards() -> void:
	court._court_pages.heading("卡 牌 一 览")
	for i in 3:
		court.button(["全部","士兵","法术"][i],Rect2(117+i*134,150,122,46),filter_cards.bind(i),i==category,17)
	var visible_cards: Array[int] = []
	for i in data.size():
		if match_only and counts[i] <= 0:
			continue
		if (category == 1 and data[i] is Spell) or (category == 2 and not data[i] is Spell):
			continue
		visible_cards.append(i)
	if visible_cards.is_empty():
		chosen = -1
		court.label(court.page,"未携带此类卡牌",Rect2(116,260,688,180),20,court.MUTED)
		return
	if chosen not in visible_cards:
		chosen = visible_cards[0]
	var columns := maxi(4, ceili(visible_cards.size() / 2.0))
	var gap := 688.0 / columns
	for n in visible_cards.size():
		var i := visible_cards[n]
		var r := Rect2(116+n%columns*gap,219+n/columns*210,gap-14,194)
		var tile = court.button(names[i],r,select_card.bind(i),i==chosen,20)
		tile.get_child(0).position.y = 64
		tile.accent = court.GOLD if i==chosen else (court.BLUE if not data[i] is Spell else Spell.TINTS[data[i].effect])
		portrait(tile,i,Vector2(r.size.x/2,93),3.0)
		court.label(tile,"%d 战势" % clampi(data[i].cost,1,5),Rect2(0,12,r.size.x,25),16,court.GOLD)
	var detail = court.frame(Rect2(826,150,338,474),Color("#91724e"))
	var item = data[chosen]
	portrait(detail,chosen,Vector2(169,105),5.0)
	court.label(detail,names[chosen],Rect2(0,186,338,46),30,court.GOLD)
	var quantity_label := "携带" if match_only else "牌库"
	court.label(detail,"%s    ·    %d 战势    ·    %s %d 张" % ["士兵" if not item is Spell else "法术",clampi(item.cost,1,5),quantity_label,counts[chosen]],Rect2(0,241,338,35),17,court.MUTED)
	var desc: String
	if not item is Spell:
		desc = "攻击 %d    生命 %d    射程 %s 格\n下次接权可行动，射程内反击。" % [item.attack,item.max_hp,ranges[chosen]]
		if actions[chosen] == Tactics.SUNDER:
			desc = "攻击 %d    生命 %d    射程 1 格\n主动攻击敌兵时，先移除其坚守或圣盾。" % [item.attack,item.max_hp]
	else:
		desc = item.instruction().replace("亮牌后","") + "。"
		if item.effect == Spell.Effect.RAIN:
			desc = "敌方一行内每名敌军受到 %d 点伤害" % item.power
		if item.effect == Spell.Effect.FROST:
			desc = "冻结一名敌军 %d 个行动阶段。\n期间无法移动、攻击或反击。" % item.power
	var body := court.label(detail,"",Rect2(18,280,302,66),16,court.PAPER)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.text = desc
	body.add_theme_constant_override("line_spacing",5)
	if actions[chosen] < 0:
		return
	var extra := court.label(detail,"",Rect2(20,354,298,94),17,court.GOLD)
	extra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var price: int = court.tactics.order_cost(actions[chosen]) if not item is Spell else clampi(item.attachment_price(),1,5)
	extra.text = court.tactics.info(actions[chosen],price)
	extra.add_theme_constant_override("line_spacing",4)
