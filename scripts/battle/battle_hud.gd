extends RefCounted

const Controller = preload("res://scripts/front/front.gd")
const CardFace = preload("res://scripts/presentation/card_face.gd")

var battle: Controller

var font := SystemFont.new()
var cost_font := SystemFont.new()


func _init(scene: Controller) -> void:
	battle = scene
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Noto Sans CJK SC", "PingFang SC", "sans-serif"])
	cost_font.font_names = font.font_names
	cost_font.font_weight = 700


func caption(value: String, rect: Rect2, font_size: int, color: Color, alignment := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	return CardFace.caption(battle.get_node("HUD"),font,value,rect,font_size,color,alignment)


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
	return CardFace.panel_style(fill,border)


func add_card(i: int) -> void:
	var kind: int = battle.mine.hand[i]
	var card := make_card_face(kind, i in battle.swaps or battle.selected == i, i in battle.swaps)
	card.position = card_position(i)
	battle.cards.append(card)
	if not battle.can_input() or battle.stage == battle.Stage.BATTLE or battle.stage == battle.Stage.END or (battle.stage == battle.Stage.PLAN and not battle.card_enabled(kind)):
		card.modulate = Color("#b1aec3")


func make_card_face(kind: int, marked := false, swapping := false) -> Panel:
	var data = battle.types[kind]
	var price := battle.orders.price(clampi(data.cost,1,5),battle.local_team,battle.direct_order(kind))
	return CardFace.make(battle.get_node("HUD"),kind,data,battle.card_name(kind),price,
		battle.local_team,font,cost_font,marked,swapping)


func card_position(i: int) -> Vector2:
	return Vector2(640 - (battle.mine.hand.size() - 1) * 49 + i * 98 - 44, 590 - (8 if i in battle.swaps or battle.selected == i else 0))


func refresh_castles() -> void:
	for side in 2:
		var castle = battle.castles[side]
		var critical: bool = castle.hp * 4 <= castle.max_hp
		var tint: Color = [Color("#a3e7ff"), Color("#ffb7a1")][side]
		battle.castle_labels[side].add_theme_color_override("font_color",Color("#ffcd70") if critical else tint)
		battle.castle_labels[side].text = "%s方城堡    %d / %d" % ["蓝" if side == 0 else "红", castle.hp, castle.max_hp]
		castle.queue_redraw()
		if castle.hp == 0:
			castle.modulate = Color("#796876")
