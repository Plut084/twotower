extends RefCounted

const Controller = preload("res://scripts/front/front.gd")
const Spell = preload("res://scripts/cards/spell.gd")

var battle: Controller

const SpellFX = preload("res://scripts/presentation/spell_fx.gd")

const Body = preload("res://scripts/presentation/body.gd")

var font := SystemFont.new()


func _init(scene: Controller) -> void:
	battle = scene
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Noto Sans CJK SC", "PingFang SC", "sans-serif"])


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


func add_card(i: int) -> void:
	var kind: int = battle.mine.hand[i]
	var card := make_card_face(kind, i in battle.swaps or battle.selected == i, i in battle.swaps)
	card.position = card_position(i)
	battle.cards.append(card)
	if not battle.can_input() or battle.stage == battle.Stage.BATTLE or battle.stage == battle.Stage.END or (battle.stage == battle.Stage.PLAN and not battle.card_enabled(kind)):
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
		detail = data.card_preview()
	else:
		var body := Body.new()
		body.kind = kind
		body.side = battle.local_team
		portrait = body
		portrait.position = Vector2(44, 80)
		detail = "攻%d  血%d" % [data.attack, data.max_hp]
	portrait.scale = Vector2(2, 2)
	card.add_child(portrait)
	var cost := caption(str(battle.orders.price(clampi(data.cost,1,5),battle.local_team,battle.direct_order(kind))),Rect2(1,1,27,27),17,Color("#fff5c5"))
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
	return Vector2(640 - (battle.mine.hand.size() - 1) * 49 + i * 98 - 44, 590 - (8 if i in battle.swaps or battle.selected == i else 0))


func refresh_castles() -> void:
	for side in 2:
		var castle = battle.castles[side]
		battle.castle_labels[side].text = "%s方城堡  %d / %d" % ["蓝" if side == 0 else "红", castle.hp, castle.max_hp]
		castle.queue_redraw()
		if castle.hp == 0:
			castle.modulate = Color("#796876")
