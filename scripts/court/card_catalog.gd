extends RefCounted

const Controller = preload("res://scripts/court/court.gd")

var court: Controller

const Spell = preload("res://scripts/cards/spell.gd")
const Tactics = preload("res://scripts/cards/tactics.gd")

const Emblem = preload("res://scripts/presentation/order_emblem.gd")
const Orders = preload("res://scripts/front/front_orders.gd")
const Body = preload("res://scripts/presentation/body.gd")

const Icon = preload("res://scripts/presentation/spell_fx.gd")

var match_only := false
var category := 0

var chosen := 0

var data := []

var counts := []
var draft := []
var deck_path := preload("res://scripts/cards/battle_rules.gd").DECK_FILE

var actions := []

var ranges := []

var names := []


func _init(scene: Controller) -> void:
	court = scene


func load_cards(model, in_battle := false) -> void:
	data = [model.swordsman, model.archer, model.spearman] + model.rules.spells
	data.append_array(model.Rules.EXTRA_TROOPS)
	counts = model.blue.starting_counts.duplicate() if in_battle else model.rules.load_deck(deck_path)
	match_only = in_battle
	for i in data.size():
		actions.append(data[i].attachment_action() if data[i] is Spell else Tactics.troop_order(i,model.rules))
		names.append(model.NAMES[i] if i < 3 else (Spell.TITLES[data[i].effect] if data[i] is Spell else model.rules.troop_name(i)))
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
	if court.catalog_origin != "pause":
		court.button("备 战", Rect2(812,78,154,50), court._card_catalog.open_prepare, true)
	for i in 4:
		court.button(["全部","士兵","法术","军令"][i],Rect2(117+i*134,150,122,46),filter_cards.bind(i),i==category,17)
	var visible_cards: Array[int] = []
	for group in [1,2,3]:
		if category != 0 and category != group:
			continue
		if group == 3:
			for id in Orders.TITLES.size():
				visible_cards.append(data.size()+id)
			continue
		for i in data.size():
			if match_only and counts[i] <= 0:
				continue
			if (data[i] is Spell) == (group == 2):
				visible_cards.append(i)
	if visible_cards.is_empty():
		chosen = -1
		court.label(court.page,"未携带此类卡牌",Rect2(116,260,688,180),20,court.MUTED)
		return
	if chosen not in visible_cards:
		chosen = visible_cards[0]
	if visible_cards.size() > 12:
		var page := visible_cards.find(chosen) / 12
		var pages := ceili(visible_cards.size()/12.0)
		for direction in [-1,1]:
			var target := posmod(page+direction,pages)
			court.button("‹" if direction < 0 else "›",Rect2(664 if direction < 0 else 758,150,44,46),select_card.bind(visible_cards[target*12]),false,24)
		court.label(court.page,"%d/%d" % [page+1,pages],Rect2(708,150,50,46),16,court.GOLD)
		visible_cards = visible_cards.slice(page*12,page*12+12)
	var columns := maxi(4, ceili(visible_cards.size() / 2.0))
	var gap := 688.0 / columns
	for n in visible_cards.size():
		var i := visible_cards[n]
		var r := Rect2(116+n%columns*gap,219+n/columns*210,gap-14,194)
		if i >= data.size():
			var id := i - data.size()
			var order = court.button(Orders.TITLES[id],r,select_card.bind(i),i==chosen,18)
			order.get_child(0).position.y = 64
			order.accent = court.GOLD if i == chosen else Emblem.TINTS[id]
			court.label(order,"军令",Rect2(0,12,r.size.x,25),16,court.GOLD)
			Emblem.place(order,id,Vector2(r.size.x/2,97),4)
			continue
		var tile = court.button(names[i],r,select_card.bind(i),i==chosen,20)
		tile.get_child(0).position.y = 64
		tile.accent = court.GOLD if i==chosen else (court.BLUE if not data[i] is Spell else Spell.TINTS[data[i].effect])
		portrait(tile,i,Vector2(r.size.x/2,93),3.0)
		court.label(tile,"法术" if data[i] is Spell else "士兵",Rect2(0,12,r.size.x,25),16,court.GOLD)
	var detail = court.frame(Rect2(826,150,338,474),Color("#91724e"))
	if chosen >= data.size():
		var id := chosen - data.size()
		Emblem.place(detail,id,Vector2(169,105),8)
		court.label(detail,Orders.TITLES[id],Rect2(0,186,338,46),30,court.GOLD)
		var field := id in Orders.FIELD
		var personal := id in Orders.PERSONAL
		var category_name := "常规军令 · 仅专属位" if personal else ("战场军令 · 仅公共位" if field else "公共专属军令")
		if id in Orders.INSTANT:
			category_name = "即时军令 · 仅公共位"
		court.label(detail,category_name,Rect2(0,241,338,35),17,court.MUTED)
		court.label(detail,Orders.description(id),Rect2(0,280,338,70),19,court.PAPER)
		var timing := "本轮首次符合条件时触发" if personal else ("双方同意后持续整轮" if field else "双方同意后，各自首次触发")
		if id in Orders.INSTANT:
			timing = "双方同意后立即结算"
		court.label(detail,timing,Rect2(0,354,338,94),17,court.GOLD)
		return
	fill_detail(detail,chosen,counts[chosen])


func fill_detail(detail: Control, index: int, quantity: int) -> void:
	var item = data[index]
	portrait(detail,index,Vector2(169,105),5.0)
	court.label(detail,names[index],Rect2(0,186,338,46),30,court.GOLD)
	var quantity_label := "携带" if match_only else "出战"
	court.label(detail,"%s    ·    %d 战势    ·    %s %d 张" % ["士兵" if not item is Spell else "法术",clampi(item.cost,1,5),quantity_label,quantity],Rect2(0,241,338,35),17,court.MUTED)
	var desc: String
	if not item is Spell:
		desc = "攻击 %d    生命 %d    射程 %s 格\n" % [item.attack,item.max_hp,ranges[index]]
		var ability: String = court.rules.ability(index)
		if not ability.is_empty():
			desc = "攻击 %d    生命 %d    射程 %s 格\n%s" % [item.attack,item.max_hp,ranges[index],ability]
	else:
		desc = item.instruction() + "。"
		if item.effect == Spell.Effect.RAIN:
			desc = "敌方一行内每名敌军受到 %d 点伤害" % item.power
		if item.effect == Spell.Effect.FROST:
			desc = "冻结一名敌军 %d 个行动阶段。\n期间无法移动、攻击或反击。" % item.power
	var body := court.label(detail,"",Rect2(18,280,302,66),16,court.PAPER)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.text = desc
	body.add_theme_constant_override("line_spacing",5)
	if actions[index] < 0:
		return
	var extra := court.label(detail,"",Rect2(20,354,298,94),17,court.GOLD)
	extra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var price: int = court.tactics.order_cost(actions[index]) if not item is Spell else clampi(item.attachment_price(),1,5)
	extra.text = court.tactics.info(actions[index],price)
	extra.add_theme_constant_override("line_spacing",4)


func show_draft_detail(row: Control, index: int, tint: Color) -> void:
	if row.has_node("CardDetail"):
		return
	var x := row.size.x + 10 if row.position.x < 800 else -348.0
	var y := clampf(row.position.y - 204,136,180) - row.position.y
	var detail = court.frame(Rect2(x,y,338,474),tint,row)
	detail.name = "CardDetail"
	detail.z_index = 5
	fill_detail(detail,index,draft[index])


func hide_draft_detail(row: Control) -> void:
	var detail := row.get_node_or_null("CardDetail")
	if detail:
		row.remove_child(detail)
		detail.queue_free()


func open_prepare() -> void:
	draft = counts.duplicate()
	court.show_page("prepare")


func adjust(i: int, delta: int) -> void:
	var value: int = draft[i] + delta
	if value < 0 or value > court.rules.limit(i):
		return
	var magic: bool = court.rules.is_spell(i)
	if court.rules.total(draft,magic) + delta > (court.rules.SPELLS if magic else court.rules.SOLDIERS):
		return
	draft[i] = value
	court.show_page("prepare",false)


func restore_default() -> void:
	draft = court.rules.counts()
	court.show_page("prepare",false)


func save_selection(message: Label) -> void:
	if court.rules.save_deck(draft,deck_path) != OK:
		message.text = "保存失败，请重试"
		return
	counts = draft.duplicate()
	court.back()


func prepare() -> void:
	court._court_pages.heading("备 战    ·    出战卡组")
	var troops: int = court.rules.total(draft,false)
	var magic: int = court.rules.total(draft,true)
	var selected := troops + magic
	var total_cost := 0
	for i in draft.size():
		total_cost += draft[i] * data[i].cost
	var average := "%.2f" % (float(total_cost) / selected) if selected > 0 else "—"
	court.label(court.page,"平均战势  " + average,Rect2(496,78,240,50),22,court.GOLD).name = "AverageCost"
	court.label(court.page,"已选  %d / 15" % selected,Rect2(736,78,220,50),22,court.GOLD)
	court.label(court.page,"士兵   %d / 9    ·    每种最多 3 张" % troops,Rect2(112,144,330,44),19,court.BLUE)
	court.label(court.page,"法术   %d / 6    ·    每种最多 2 张" % magic,Rect2(469,144,690,44),19,court.GOLD)
	var soldier_index := 0
	var spell_index := 0
	for i in data.size():
		var spell: bool = court.rules.is_spell(i)
		var x := 469 + (spell_index % 2)*354 if spell else 112
		var y := 196 + (spell_index / 2)*74 if spell else 184 + soldier_index*65
		if spell:
			spell_index += 1
		else:
			soldier_index += 1
		var tint: Color = Spell.TINTS[data[i].effect] if spell else court.BLUE
		var row = court.frame(Rect2(x,y,336,66 if spell else 62),tint if draft[i] else Color("#514964"))
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.mouse_entered.connect(show_draft_detail.bind(row,i,tint))
		row.mouse_exited.connect(hide_draft_detail.bind(row))
		portrait(row,i,Vector2(38,32),1.5)
		court.label(row,names[i],Rect2(72,7,105,28),18,court.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
		court.label(row,"%d 战势" % data[i].cost,Rect2(72,32,105,24),15,court.MUTED,HORIZONTAL_ALIGNMENT_LEFT)
		court.label(row,str(draft[i]),Rect2(229,9,40,48),22,court.GOLD if draft[i] else court.MUTED)
		var full: bool = magic >= court.rules.SPELLS if spell else troops >= court.rules.SOLDIERS
		for delta in [-1,1]:
			var add: bool = delta > 0
			var b = court.button("+" if add else "−",Rect2(270 if add else 180,11,48,44),adjust.bind(i,delta))
			b.reparent(row,false)
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			b.accessibility_name = ("增加" if add else "减少") + names[i]
			b.disabled = (full or draft[i] >= court.rules.limit(i)) if add else draft[i] == 0
			if b.disabled:
				b.modulate.a = 0.35
			else:
				b.accent = tint
	var ready: bool = court.rules.valid(draft)
	var tip := "换牌请先减后加，保存后下局生效" if ready else "还需  %d 张士兵  ·  %d 张法术" % [9-troops,6-magic]
	var message := court.label(court.page,tip,Rect2(112,581,500,54),18,court.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	court.button("恢复默认",Rect2(772,581,164,54),restore_default,false,18)
	var save = court.button("保存卡组",Rect2(954,581,204,54),save_selection.bind(message),true)
	save.disabled = not ready
	if not ready:
		save.modulate.a = 0.4
