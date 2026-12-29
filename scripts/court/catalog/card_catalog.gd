extends RefCounted

const Controller = preload("res://scripts/court/court.gd")

var court: Controller

const Spell = preload("res://scripts/cards/spell.gd")
const Tactics = preload("res://scripts/cards/tactics.gd")

const Emblem = preload("res://scripts/presentation/hud/order_emblem.gd")
const Orders = preload("res://scripts/front/orders/front_orders.gd")
const Body = preload("res://scripts/presentation/units/body.gd")

const Icon = preload("res://scripts/presentation/field/spell_fx.gd")
const EffectText = preload("res://scripts/presentation/effect_text.gd")
const Icons = preload("res://scripts/presentation/effect_icons.gd")
const ActionPreview = preload("res://scripts/court/catalog/action_preview.gd")
const SpellPreview = preload("res://scripts/court/catalog/spell_preview.gd")
const CardFace = preload("res://scripts/presentation/cards/card_face.gd")

const PAGE_SIZE := 12
const DETAIL := Rect2(812,150,352,484)
const GRID_LEFT := 116
const GRID_WIDTH := 678
const CARD_GAP := 12

var tiles := {}
var detail_panel: Control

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
	counts = model.mine.starting_counts.duplicate() if in_battle else model.rules.load_deck(deck_path)
	match_only = in_battle
	for i in data.size():
		actions.append(data[i].attachment_action() if data[i] is Spell else Tactics.troop_order(i,model.rules))
		names.append(model.NAMES[i] if i < 3 else (Spell.TITLES[data[i].effect] if data[i] is Spell else model.rules.troop_name(i)))
		ranges.append(model.range_text(i) if not data[i] is Spell else "")


func card_tint(i: int) -> Color:
	if i >= data.size():
		return Emblem.TINTS[i - data.size()]
	return Spell.TINTS[data[i].effect] if data[i] is Spell else court.BLUE


func portrait(parent, i: int, pos: Vector2, zoom: float) -> void:
	var sprite = Body.new() if not data[i] is Spell else Icon.new()
	if not data[i] is Spell:
		sprite.kind = i
		# 武器向右伸出，用整个剪影的中心对齐，给弓箭和长枪留出边距。
		pos += Vector2({1:-5,2:-1,12:-3,14:-1}.get(i,0),12) * zoom
	else:
		sprite.icon = data[i].effect
	sprite.position = pos.round()
	sprite.scale = Vector2.ONE*zoom
	parent.add_child(sprite)


func filter_cards(i: int) -> void:
	category = i
	chosen = -1
	court.show_page("cards",false)


func select_card(i: int) -> void:
	var last := chosen
	chosen = i
	if not tiles.has(i) or not is_instance_valid(detail_panel) or not detail_panel.is_inside_tree():
		court.show_page("cards",false)
		return
	# 同一页切换只重绘选框和详情，键盘焦点留在原按钮上。
	if last != i:
		tiles[last].queue_redraw()
		tiles[i].queue_redraw()
		court.page.remove_child(detail_panel)
		detail_panel.queue_free()
		show_detail()


func cards() -> void:
	tiles.clear()
	court._court_pages.heading("卡牌一览")
	var groups := [[],[],[],[]]
	for i in data.size():
		if not match_only or counts[i] > 0:
			groups[2 if data[i] is Spell else 1].append(i)
	groups[3] = range(data.size(),data.size()+Orders.TITLES.size())
	groups[0] = groups[1]+groups[2]+groups[3]
	for i in groups.size():
		var tab: String = ["全部","士兵","法术","军令"][i]
		var b = court.button("%s  %d" % [tab,groups[i].size()],Rect2(GRID_LEFT+i*132,150,124,46),filter_cards.bind(i),i==category,17)
		b.choice = true
		b.accessibility_name = tab
	var visible_cards: Array = groups[category]
	if visible_cards.is_empty():
		chosen = -1
		court.label(court.page,"未携带此类卡牌",Rect2(GRID_LEFT,260,GRID_WIDTH,180),20,court.MUTED)
		return
	if chosen not in visible_cards:
		chosen = visible_cards[0]
	if visible_cards.size() > PAGE_SIZE:
		var page := visible_cards.find(chosen) / PAGE_SIZE
		var pages := ceili(float(visible_cards.size())/PAGE_SIZE)
		for direction in [-1,1]:
			var target := posmod(page+direction,pages)
			var prev: bool = direction < 0
			var b = court.button("‹" if prev else "›",Rect2(650 if prev else 750,150,44,46),select_card.bind(visible_cards[target*PAGE_SIZE]),false,24)
			b.accessibility_name = "上一页" if prev else "下一页"
		court.label(court.page,"%d / %d" % [page+1,pages],Rect2(694,150,56,46),16,court.GOLD)
		visible_cards = visible_cards.slice(page*PAGE_SIZE,(page+1)*PAGE_SIZE)
	var columns := maxi(3, ceili(visible_cards.size()/2.0))
	var step := (GRID_WIDTH + CARD_GAP) / columns
	for n in visible_cards.size():
		var rect := Rect2(GRID_LEFT+n%columns*step,212+n/columns*218,step-CARD_GAP,204)
		make_tile(visible_cards[n],rect)
	show_detail()


func make_tile(i: int, rect: Rect2) -> void:
	var order := i >= data.size()
	var title: String = Orders.TITLES[i-data.size()] if order else names[i]
	var w := rect.size.x
	var tile := Button.new()
	ButtonAudio.set_kind(tile,ButtonAudio.Kind.CARD)
	tile.position = rect.position
	tile.size = rect.size
	tile.accessibility_name = title
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","hover_pressed","focus"]:
		tile.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	court.page.add_child(tile)
	tiles[i] = tile
	tile.draw.connect(draw_tile.bind(tile,i))
	tile.pressed.connect(select_card.bind(i))
	var tint := card_tint(i)
	if order:
		var id := i - data.size()
		var kind := "专属军令" if id in Orders.PERSONAL else ("即时军令" if id in Orders.INSTANT else "战场军令")
		court.label(tile,kind,Rect2(0,9,w,26),15,tint.lightened(0.25))
		Emblem.place(tile,id,Vector2(w/2,94),5)
	else:
		Icons.cost_badge(tile,clampi(data[i].cost,1,5),Rect2(5,5,36,36),court.bold,18)
		var category_text := "法术" if data[i] is Spell else "士兵"
		# 分类居中，最窄的卡面给左上角费用留出间距。
		court.label(tile,category_text,Rect2(maxf(w/2,60)-20,8,40,26),14,tint)
		var zoom := 2.25 if i == 1 and w < 120 else 2.65
		portrait(tile,i,Vector2(w/2,75),zoom)
		var reach: String = data[i].card_range(true) if data[i] is Spell else "射程 %s 格" % ranges[i]
		if not data[i] is Spell and data[i].attack == 0:
			reach = "无法攻击"
		var summary: String = data[i].catalog_value() if data[i] is Spell else data[i].card_preview()
		EffectText.place(tile,Rect2(6,144,w-12,24),court.font,reach,14,tint.lightened(0.25))
		var values = EffectText.place(tile,Rect2(5,168,w-10,26),court.font,summary,15,court.PAPER)
		tile.accessibility_description = "%s，%s，%s" % [category_text,reach,values.accessibility_name]
	court.label(tile,title,Rect2(0,151 if order else 113,w,32),18 if title.length() >= 4 else 20,court.PAPER)


func draw_tile(tile: Button, i: int) -> void:
	var w := int(tile.size.x)
	var h := int(tile.size.y)
	var tint := card_tint(i)
	var selected := chosen == i
	var hot := tile.is_hovered() or tile.has_focus()
	var edge := court.GOLD if selected else (tint if hot else tint.darkened(0.54))
	var base := Color("#181c35").lerp(tint,0.14 if hot else 0.05)
	if tile.button_pressed:
		base = base.darkened(0.22)
	var footer := 144 if i >= data.size() else 112
	var strip := Color("#422f29") if selected else Color("#10132a")
	tile.draw_rect(Rect2(0,0,w,h),base)
	tile.draw_rect(Rect2(0,footer,w,h-footer),strip)
	var line := 2 if selected or hot else 1
	tile.draw_rect(Rect2(0,0,w,h).grow(-0.5*line),edge,false,line)
	if selected:
		tile.draw_rect(Rect2(1,0,w-2,4),court.GOLD)


func show_detail() -> void:
	detail_panel = court.frame(DETAIL,card_tint(chosen))
	detail_panel.name = "CardDetail"
	if chosen >= data.size():
		var id := chosen - data.size()
		var category_name := "专属军令" if id in Orders.PERSONAL else "战场军令 · 仅公共位"
		var timing := "本轮首次符合条件时触发" if id in Orders.PERSONAL else "双方同意后持续整轮"
		if id in Orders.PERSONAL and id not in Orders.DETAILS and Orders.MODIFIERS[id].size() > 1:
			timing = "本轮只触发先满足条件的一项"
		if id in Orders.INSTANT:
			category_name = "即时军令 · 仅公共位"
			timing = "双方同意后立即结算"
		detail_header(detail_panel,chosen,Orders.TITLES[id],category_name)
		Emblem.place(detail_panel,id,Vector2(176,86),7)
		detail_section(detail_panel,"军令效果",Orders.description(id),232)
		detail_section(detail_panel,"生效时机",timing,350)
	else:
		var spell := data[chosen] is Spell
		var titles := ["直接施法","附着预览"] if spell else ["基础部署","指令预览"]
		for i in 2:
			var tab = court.button(titles[i],Rect2(24+156*i,20,148,40),switch_detail.bind(i == 1),false,17)
			tab.choice = true
			tab.name = "BaseTab" if i == 0 else "ActionTab"
			tab.reparent(detail_panel,false)
		switch_detail(false)


func switch_detail(preview: bool) -> void:
	var previous := detail_panel.get_node_or_null("Content")
	if previous:
		if detail_panel.get_node("ActionTab").primary == preview:
			return
		detail_panel.remove_child(previous)
		previous.queue_free()
	# 保留页签按钮和键盘焦点，只替换下方内容。
	for tab in [detail_panel.get_node("BaseTab"),detail_panel.get_node("ActionTab")]:
		tab.primary = (tab.name == "ActionTab") == preview
		tab.accent = court.GOLD if tab.primary else Color("#b59060")
		var title: Label = tab.get_child(0)
		title.add_theme_color_override("font_color",court.GOLD if tab.primary else court.PAPER)
		title.add_theme_font_override("font",court.bold if tab.primary else court.font)
		tab.queue_redraw()
	var content := Control.new()
	content.name = "Content"
	content.size = DETAIL.size
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_panel.add_child(content)
	if preview:
		action_detail(content,chosen)
	else:
		base_detail(content,chosen)


func detail_section(detail: Control, title: String, body: String, y: int) -> void:
	court.label(detail,title,Rect2(24,y,304,28),16,court.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	EffectText.place(detail,Rect2(24,y+33,304,0),court.font,body,17,court.PAPER,HORIZONTAL_ALIGNMENT_LEFT)


func detail_range(detail: Control, title: String, value: String, y: int) -> void:
	court.label(detail,title,Rect2(24,y,76,32),16,court.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	EffectText.place(detail,Rect2(102,y,226,32),court.font,value,17,court.PAPER,HORIZONTAL_ALIGNMENT_RIGHT)


func detail_title(detail: Control, title: String, y: int, px := 22) -> void:
	EffectText.place(detail,Rect2(24,y,201,38),court.bold,title,px,court.GOLD,HORIZONTAL_ALIGNMENT_LEFT)


func draw_sections(layer: Control, tint: Color, dividers: Array) -> void:
	for y in dividers:
		layer.draw_rect(Rect2(24,y,304,1),Color(tint,0.32))


func base_detail(detail: Control, index: int) -> void:
	var item = data[index]
	var tint := card_tint(index)
	detail_title(detail,names[index],69)
	EffectText.place(detail,Rect2(228,69,100,38),court.font,"[momentum]%d 战势" % clampi(item.cost,1,5),17,court.PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
	detail.draw.connect(draw_sections.bind(detail,tint,[333]))
	if item is Spell:
		var window := SpellPreview.new()
		window.name = "SpellPreview"
		window.position = Vector2(24,114)
		detail.add_child(window)
		window.setup_spell(item,court.font)
		detail_range(detail,"施法范围",item.card_range(),291)
		detail_section(detail,"法术效果",item.instruction(),341)
		return
	portrait(detail,index,Vector2(176,165),4.0)
	var labels := ["[attack]攻击力","[hp]生命值","[range]射程"]
	var values := [str(item.attack),str(item.max_hp),ranges[index]+" 格" if item.attack else "—"]
	for i in 3:
		var x := 23+i*102
		EffectText.place(detail,Rect2(x,226,102,28),court.font,labels[i],16,tint)
		court.label(detail,values[i],Rect2(x,254,102,32),22,court.PAPER)
	var reach := "上下左右相邻格" if ranges[index] == "1" else "横向与纵向格数相加"
	detail_range(detail,"攻击范围",reach if item.attack else "无法攻击或反击",291)
	var ability: String = court.rules.ability(index,true)
	if ability.is_empty():
		detail_section(detail,"部署规则","部署在己方后两列的空格\n与敌军至少相距 2 格",341)
	else:
		detail_section(detail,"特殊能力",ability,341)


func action_detail(detail: Control, index: int) -> void:
	var item = data[index]
	var action: int = actions[index]
	detail_title(detail,"%s · %s" % [names[index],Tactics.TITLES[action]],69)
	detail.draw.connect(draw_sections.bind(detail,card_tint(index),[333]))
	var window := ActionPreview.new()
	window.name = "ActionPreview"
	window.position = Vector2(24,114)
	detail.add_child(window)
	var price: int = item.attachment_price() if item is Spell else item.cost
	var face := CardFace.make(window,index,item,names[index],clampi(price,1,5),0,court.font,court.bold,true)
	window.setup(index,action,court.tactics,court.font,face)
	detail_range(detail,"附着目标" if item is Spell else "指令目标",Tactics.action_target(action),291)
	detail_section(detail,"附着效果" if item is Spell else "指令效果",court.tactics.describe(action),341)


func detail_header(detail: Control, i: int, title: String, meta: String) -> void:
	var tint := card_tint(i)
	var backing := Control.new()
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_child(backing)
	backing.draw.connect(draw_detail.bind(backing,tint))
	court.label(detail,title,Rect2(24,146,304,40),27,court.GOLD)
	EffectText.place(detail,Rect2(24,185,304,28),court.font,meta,16,tint.lightened(0.26))


func draw_detail(detail: Control, tint: Color) -> void:
	detail.draw_circle(Vector2(176,86),64,Color(tint,0.07),true,-1,false)
	draw_sections(detail,tint,[219,337])


func fill_draft_detail(detail: Control, index: int) -> void:
	var item = data[index]
	var cost := clampi(item.cost,1,5)
	var tint := card_tint(index)
	# CourtFrame 在 draw 信号之后绘制底板，分隔线放在其上层。
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_child(overlay)
	overlay.draw.connect(draw_sections.bind(overlay,tint,[84,204]))
	portrait(detail,index,Vector2(49,46),2.0)
	court.label(detail,names[index],Rect2(88,12,138,34),22,court.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	court.label(detail,"出战 %d 张" % draft[index],Rect2(232,14,96,34),16,court.MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	var meta := "基础消耗    [momentum]%d 战势" % cost
	EffectText.place(detail,Rect2(88,48,240,28),court.font,meta,16,tint,HORIZONTAL_ALIGNMENT_LEFT)
	var note: String
	if item is Spell:
		detail_range(detail,"施法范围",item.card_range(),89)
		note = item.instruction()
	else:
		var stats := "[attack]攻击 %d    [hp]生命 %d    [range]射程 %s 格" % [item.attack,item.max_hp,ranges[index]]
		if item.attack == 0:
			stats = item.card_preview(ranges[index])
		EffectText.place(detail,Rect2(24,89,304,32),court.font,stats,16,court.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
		note = court.rules.ability(index,true)
		if note.is_empty():
			note = "只能攻击上下左右相邻的目标" if ranges[index] == "1" else "攻击距离按横向和纵向格数之和计算"
	EffectText.place(detail,Rect2(24,124,304,0),court.font,note,16,court.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	var action: int = actions[index]
	if action >= 0:
		detail_title(detail,Tactics.action_header(action),210,19)
		detail_range(detail,"作用范围",Tactics.action_target(action),248)
		EffectText.place(detail,Rect2(24,284,304,0),court.font,court.tactics.describe(action),16,court.PAPER,HORIZONTAL_ALIGNMENT_LEFT)


func show_draft_detail(row: Control, index: int) -> void:
	if row.has_node("CardDetail"):
		row.get_node("CardDetail").show()
		return
	var x := row.size.x + 12 if row.position.x < 800 else -DETAIL.size.x-12
	var detail = court.frame(Rect2(x,183-row.position.y,DETAIL.size.x,396),card_tint(index),row)
	detail.name = "CardDetail"
	detail.z_index = 5
	fill_draft_detail(detail,index)


func hide_draft_detail(row: Control) -> void:
	var detail := row.get_node_or_null("CardDetail")
	if detail:
		detail.hide()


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


func prepare_heading(x: int, title: String, current: int, limit: int, per_card: int, tint: Color) -> void:
	court.label(court.page,"%s   %d / %d" % [title,current,limit],Rect2(x,147,120,36),19,tint,HORIZONTAL_ALIGNMENT_LEFT)
	court.label(court.page,"每种最多 %d 张" % per_card,Rect2(x+213,147,123,36),15,court.MUTED,HORIZONTAL_ALIGNMENT_RIGHT)


func draft_row(i: int, pos: Vector2, full: bool) -> void:
	var tint := card_tint(i)
	var height := 58 if data[i] is Spell else 52
	var row = court.frame(Rect2(pos,Vector2(336,height)),tint.darkened(0.32) if draft[i] else Color("#44435b"))
	# 仅在卡名或图标上展示详情，增减数量时不遮挡相邻卡牌。
	var preview := Control.new()
	preview.size = Vector2(180,height)
	row.add_child(preview)
	preview.mouse_entered.connect(show_draft_detail.bind(row,i))
	preview.mouse_exited.connect(hide_draft_detail.bind(row))
	portrait(preview,i,Vector2(35,height/2),1.2 if i == 1 else 1.4)
	court.label(preview,names[i],Rect2(68,4,76,26),18,court.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	Icons.cost_badge(preview,data[i].cost,Rect2(145,2,30,30),court.bold,15)
	EffectText.place(preview,Rect2(68,height-26,108,24),court.font,data[i].card_preview(),15,court.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	court.label(row,str(draft[i]),Rect2(229,(height-46)/2,44,46),22,court.GOLD if draft[i] else court.MUTED)
	for delta in [-1,1]:
		var add: bool = delta > 0
		var b = court.button("+" if add else "−",Rect2(273 if add else 181,(height-44)/2,48,44),adjust.bind(i,delta),false,23)
		b.reparent(row,false)
		b.accessibility_name = ("增加" if add else "减少") + names[i]
		b.disabled = (full or draft[i] >= court.rules.limit(i)) if add else draft[i] == 0
		b.accent = tint if not b.disabled else court.MUTED
		if b.disabled:
			b.mouse_default_cursor_shape = Control.CURSOR_ARROW
			b.modulate.a = 0.42


func prepare() -> void:
	court._court_pages.heading("备战 · 出战卡组")
	var troops: int = court.rules.total(draft,false)
	var magic: int = court.rules.total(draft,true)
	var selected := troops + magic
	var total_cost := 0
	for i in draft.size():
		total_cost += draft[i] * data[i].cost
	var average := "%.2f" % (float(total_cost) / selected) if selected > 0 else "—"
	court.label(court.page,"平均战势  " + average,Rect2(530,78,214,50),20,court.MUTED).name = "AverageCost"
	court.label(court.page,"已选  %d / %d" % [selected,court.rules.SOLDIERS+court.rules.SPELLS],Rect2(750,78,202,50),21,court.GOLD)
	prepare_heading(116,"士兵",troops,court.rules.SOLDIERS,court.rules.limit(0),court.BLUE)
	prepare_heading(472,"法术",magic,court.rules.SPELLS,court.rules.limit(3),court.GOLD)
	court.label(court.page,"悬停卡名可查看详情",Rect2(828,147,336,36),15,court.MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	var soldier_index := 0
	var spell_index := 0
	for i in data.size():
		if court.rules.is_spell(i):
			draft_row(i,Vector2(472+spell_index%2*356,189+spell_index/2*64),magic >= court.rules.SPELLS)
			spell_index += 1
		else:
			draft_row(i,Vector2(116,189+soldier_index*56),troops >= court.rules.SOLDIERS)
			soldier_index += 1
	var ready: bool = court.rules.valid(draft)
	var tip := "换牌请先减后加，保存后即可出战" if court.game and court.game.waiting_at_barracks else "本局卡组不变，保存后下局生效"
	if not ready:
		tip = "还需  %d 张士兵  ·  %d 张法术" % [court.rules.SOLDIERS-troops,court.rules.SPELLS-magic]
	var message := court.label(court.page,tip,Rect2(116,581,560,54),18,court.PAPER if ready else court.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	court.button("恢复默认",Rect2(772,581,164,54),restore_default,false,18)
	var save = court.button("保存卡组",Rect2(954,581,204,54),save_selection.bind(message),true)
	save.disabled = not ready
	if not ready:
		save.modulate.a = 0.4
		save.mouse_default_cursor_shape = Control.CURSOR_ARROW
