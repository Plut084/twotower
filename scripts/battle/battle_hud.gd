extends RefCounted

const Controller = preload("res://scripts/battle/battlefield.gd")
const Spell = preload("res://scripts/cards/spell.gd")

var battle: Controller

const SpellFX = preload("res://scripts/presentation/spell_fx.gd")

const Body = preload("res://scripts/presentation/body.gd")

var crystals: Node2D

var undo_button: Button

var font := SystemFont.new()


func _init(scene: Controller) -> void:
	battle = scene
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Noto Sans CJK SC", "PingFang SC", "sans-serif"])


func build_hud() -> void:
	caption("双堡对阵", Rect2(400, 28, 480, 60), 44, battle.PAPER)
	battle.phase = caption("布阵阶段", Rect2(468, 88, 344, 25), 14, battle.MUTED)
	caption("蓝方阵地", Rect2(328, 191, 280, 32), 23, Color("#9fdee7"))
	caption("红方阵地", Rect2(672, 191, 280, 32), 23, Color("#ffac95"))
	battle.castle_labels.append(caption("蓝方城堡", Rect2(45, 518, 255, 29), 17, Color("#9fdee7")))
	battle.castle_labels.append(caption("红方城堡", Rect2(980, 518, 255, 29), 17, Color("#ffac95")))
	battle.status = caption("", Rect2(210, 126, 860, 38), 18, battle.PAPER)
	battle.opponent = caption("", Rect2(913, 22, 350, 36), 17, battle.PAPER)
	battle.energy = caption("", Rect2(32, 584, 200, 34), 23, Color("#94eaff"))
	crystals = Node2D.new()
	crystals.name = "ActionCrystals"
	crystals.position = Vector2(132, 632)
	crystals.draw.connect(draw_crystals)
	battle.get_node("HUD").add_child(crystals)
	battle.carry = caption("", Rect2(32, 644, 200, 28), 15, battle.GOLD)
	battle.piles = caption("", Rect2(32, 670, 200, 28), 16, battle.PAPER)
	battle.restart = make_button("重新开局", Rect2(28, 22, 116, 38))
	battle.restart.pressed.connect(battle.reset_match)
	battle.supply_button = make_button("", Rect2(1040, 587, 202, 35))
	battle.supply_button.pressed.connect(battle.buy_card)
	undo_button = make_button("撤销上一步", Rect2(1040, 626, 202, 35))
	undo_button.pressed.connect(battle.undo)
	battle.advance = make_button("", Rect2(1040, 665, 202, 38))
	battle.advance.add_theme_stylebox_override("normal", button_style(Color("#624338"), battle.GOLD))
	battle.advance.pressed.connect(battle.confirm)


func caption(value: String, rect: Rect2, font_size: int, color: Color, alignment := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = value
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color("#182131"))
	label.add_theme_color_override("font_outline_color", Color("#16142b"))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_constant_override("shadow_offset_y", 2)
	battle.get_node("HUD").add_child(label)
	return label


func make_button(value: String, rect: Rect2) -> Button:
	var button := Button.new()
	button.text = value
	button.focus_mode = Control.FOCUS_NONE
	button.position = rect.position
	button.size = rect.size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", battle.PAPER)
	button.add_theme_color_override("font_pressed_color", Color("#ffe3a7"))
	button.add_theme_stylebox_override("normal", button_style(Color("#263648"), Color("#536379")))
	button.add_theme_stylebox_override("hover", button_style(Color("#34495b"), Color("#8190a0")))
	button.add_theme_stylebox_override("pressed", button_style(Color("#473a37"), battle.GOLD))
	button.add_theme_stylebox_override("hover_pressed", button_style(Color("#514138"), battle.GOLD))
	var focus_box := button_style(Color.TRANSPARENT, battle.PAPER)
	focus_box.draw_center = false
	button.add_theme_stylebox_override("focus", focus_box)
	battle.get_node("HUD").add_child(button)
	return button


func button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


func animate_draw(first: int) -> void:
	for i in range(first, battle.cards.size()):
		var card := battle.cards[i]
		card.pivot_offset = card.size * 0.5
		card.scale = Vector2(0.25, 0.8)
		var deal := card.create_tween()
		deal.tween_interval((i - first) * 0.035)
		deal.tween_property(card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func draw_crystals() -> void:
	var capacity: int = battle.blue.base + battle.blue.reserve
	var spacing := minf(19, 180.0 / capacity)
	var width := spacing * 0.39
	for i in capacity:
		var x := (i - (capacity - 1) * 0.5) * spacing
		var tint := Color("#63ddff") if i < battle.blue.base else battle.GOLD
		var points := PackedVector2Array([Vector2(x,-9),Vector2(x+width,0),Vector2(x,9),Vector2(x-width,0)])
		crystals.draw_colored_polygon(points, tint if i < battle.blue.ap else Color("#414160"))
		if i < battle.blue.ap:
			crystals.draw_colored_polygon([points[0], points[1], points[2]], tint.darkened(0.33))
			crystals.draw_line(Vector2(x,-6),Vector2(x-width*0.6,0),battle.PAPER,1.5)


func refresh_ui() -> void:
	crystals.queue_redraw()
	battle.phase.text = "第 %d 回合  ·  %s" % [battle.round_number, ["起手换牌","布阵阶段","交战中","对局结束"][battle.stage]]
	battle.energy.text = "行动力  %d / %d" % [battle.blue.ap, battle.blue.base + battle.blue.reserve]
	battle.carry.text = "基础 %d   继承 %d   可留 %d" % [battle.blue.base, battle.blue.reserve, mini(battle.blue.ap, battle.rules.reserve_cap)]
	battle.piles.text = "牌库 %d   弃牌 %d" % [battle.blue.deck.size(), battle.blue.discard.size()]
	battle.opponent.text = "红方手牌 %d   ·   基础行动力 %d" % [battle.red.hand.size(), battle.red.base]
	battle.supply_button.text = "补给 +1 张  ·  %d 费" % battle.rules.supply_cost
	battle.supply_button.disabled = battle.stage != battle.Stage.PLAN or not battle.blue.can_supply(battle.reserved_spaces())
	battle.supply_button.tooltip_text = "每回合最多 %d 次，已用 %d 次。为可撤销的部署预留手牌位置。" % [battle.rules.supply_limit, battle.blue.supplies]
	undo_button.disabled = battle.stage != battle.Stage.PLAN or battle.history.is_empty() or not battle.rules.allow_undo
	battle.restart.disabled = battle.stage == battle.Stage.BATTLE
	battle.advance.disabled = battle.stage == battle.Stage.BATTLE
	battle.advance.text = ["保留全部" if battle.swaps.is_empty() else "更换 %d 张" % battle.swaps.size(), "结束回合", "结算中", "再来一局"][battle.stage]
	for card in battle.cards:
		battle.get_node("HUD").remove_child(card)
		card.queue_free()
	battle.cards.clear()
	for i in battle.blue.hand.size():
		add_card(i)
	for slot in battle.slots:
		slot.available = battle.valid_destination(slot)
	battle._spell_targeting.refresh_markers()


func add_card(i: int) -> void:
	var kind: int = battle.blue.hand[i]
	var card := make_card_face(kind, i in battle.swaps or battle.selected == i, i in battle.swaps)
	card.position = card_position(i)
	battle.cards.append(card)
	if battle.stage == battle.Stage.BATTLE or battle.stage == battle.Stage.END or (battle.stage == battle.Stage.PLAN and not battle.card_enabled(kind)):
		card.modulate = Color("#b1aec3")


func make_card_face(kind: int, marked := false, swapping := false) -> Panel:
	var data = battle.types[kind]
	var card := Panel.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size = Vector2(88, 110)
	var border: Color = battle.Spell.TINTS[data.effect] if data is Spell else Color("#648dbc")
	if marked:
		border = battle.GOLD
	var fill := Color("#302440") if data is Spell else Color("#192945")
	card.add_theme_stylebox_override("panel", button_style(Color("#49364a") if marked else fill, border))
	card.draw.connect(draw_card_frame.bind(card,border,marked))
	battle.get_node("HUD").add_child(card)
	var portrait: Node2D
	var detail: String
	if data is Spell:
		var emblem := SpellFX.new()
		emblem.icon = data.effect
		portrait = emblem
		portrait.position = Vector2(44, 55)
		detail = data.summary()
	else:
		var body := Body.new()
		body.kind = kind
		portrait = body
		portrait.position = Vector2(44, 80)
		detail = "攻%d  血%d" % [data.attack, data.max_hp]
	portrait.scale = Vector2(2, 2)
	card.add_child(portrait)
	var cost := caption(str(battle.cost_of(kind)),Rect2(1,1,27,27),17,Color("#fff5c5"))
	cost.name = "Cost"
	cost.reparent(card,false)
	var title := caption(battle.card_name(kind), Rect2(27, 3, 58, 24), 15, battle.PAPER)
	title.reparent(card, false)
	var values := caption("换掉" if swapping else detail, Rect2(0, 83, 88, 24), 13, battle.PAPER)
	values.reparent(card, false)
	return card


func draw_card_frame(card: Panel, border: Color, marked: bool) -> void:
	card.draw_rect(Rect2(3,3,82,24),Color("#0e1326"))
	card.draw_rect(Rect2(3,83,82,24),Color("#101528"))
	card.draw_rect(Rect2(4,28,80,1),Color(border,0.5))
	card.draw_rect(Rect2(4,81,80,1),Color(border,0.5))
	for i in 3:
		card.draw_arc(Vector2(44,55),24-i*4,0,TAU,8,Color(border,0.12),1)
	for x in [5,78]:
		for y in [31,77]:
			card.draw_rect(Rect2(x,y,5,2),border)
	card.draw_colored_polygon([Vector2(2,2),Vector2(27,2),Vector2(27,24),Vector2(14,32),Vector2(2,24)],battle.GOLD)
	card.draw_colored_polygon([Vector2(3,3),Vector2(25,3),Vector2(25,23),Vector2(14,30),Vector2(3,23)],Color("#694326"))
	if marked:
		card.draw_rect(Rect2(-2,-2,92,114),Color("#ffe3a0"),false,2)


func card_position(i: int) -> Vector2:
	return Vector2(640 - (battle.blue.hand.size() - 1) * 49 + i * 98 - 44, 590 - (8 if i in battle.swaps or battle.selected == i else 0))


func refresh_castles() -> void:
	for side in 2:
		var castle = battle.castles[side]
		battle.castle_labels[side].text = "%s方城堡  %d / %d" % ["蓝" if side == 0 else "红", castle.hp, castle.max_hp]
		castle.queue_redraw()
		if castle.hp == 0:
			castle.modulate = Color("#796876")
