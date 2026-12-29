extends RefCounted

const Spell = preload("res://scripts/cards/spell.gd")
const SpellFX = preload("res://scripts/presentation/field/spell_fx.gd")
const Body = preload("res://scripts/presentation/units/body.gd")
const EffectText = preload("res://scripts/presentation/effect_text.gd")
const Icons = preload("res://scripts/presentation/effect_icons.gd")


static func make(parent: Node, kind: int, data, title: String, price: int, side: int, font: Font, bold: Font, marked := false, swapping := false) -> Panel:
	var card := Panel.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size = Vector2(88,110)
	var border: Color = Spell.TINTS[data.effect] if data is Spell else [Color("#89c9fa"),Color("#ff9888")][side]
	if marked:
		border = Color("#ffda83")
	var fill := Color("#13152b").lerp(border,0.16)
	card.add_theme_stylebox_override("panel",panel_style(fill,border))
	card.draw.connect(draw_card_frame.bind(card,border,marked,swapping))
	parent.add_child(card)
	# 出牌时，指令融合和直接施法会取出卡面的第一个子节点。
	var portrait: Node2D
	if data is Spell:
		var emblem := SpellFX.new()
		emblem.icon = data.effect
		portrait = emblem
		portrait.position = Vector2(44,55)
	else:
		var body := Body.new()
		body.kind = kind
		body.side = side
		portrait = body
		portrait.position = Vector2(39,78) if kind == 1 else Vector2(44,80)
	portrait.scale = Vector2.ONE * (1.8 if kind == 1 else 2.0)
	card.add_child(portrait)
	Icons.cost_badge(card,price,Rect2(1,2,26,28),bold,14)
	caption(card,font,title,Rect2(24,2,61,25),14 if title.length() > 3 else 16,Color("#fff0d2"))
	if swapping:
		caption(card,font,"换掉",Rect2(2,82,84,25),16,Color("#ffecaa"))
	else:
		var values = EffectText.place(card,Rect2(4,82,80,26),font,data.card_preview(),15,Color("#fff0d2"))
		values.name = "CardValues"
	return card


static func draw_card_frame(card: Panel, border: Color, marked: bool, swapping: bool) -> void:
	card.draw_rect(Rect2(2,2,84,25),Color("#101329"))
	card.draw_rect(Rect2(2,82,84,26),Color("#843f36") if swapping else Color("#0d1226"))
	card.draw_circle(Vector2(44,55),24,Color(border,0.09))
	if marked:
		card.draw_rect(Rect2(-2,-2,92,114),Color("#fff0a8"),false,2)
		card.draw_rect(Rect2(-4,-4,96,118),Color("#ffbf554d"),false,2)


static func caption(parent: Node, font: Font, value: String, rect: Rect2, font_size: int, color: Color, alignment := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = value
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_shadow_color",Color("#0c0c1d"))
	label.add_theme_color_override("font_outline_color",Color("#12132a"))
	label.add_theme_constant_override("outline_size",2 if font_size < 18 else 3)
	label.add_theme_constant_override("shadow_offset_y",1)
	parent.add_child(label)
	return label


static func panel_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style
