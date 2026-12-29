extends HSlider


func _ready() -> void:
	step = 1
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_stylebox_override("slider", _track(Color("#242b49"), Color("#735739")))
	add_theme_stylebox_override("grabber_area", _track(Color("#d69b46"), Color("#e9be78")))
	add_theme_stylebox_override("grabber_area_highlight", _track(Color("#f4bb58"), Color("#ffe1a0")))
	add_theme_icon_override("grabber", _jewel(Color("#60c8ff")))
	add_theme_icon_override("grabber_highlight", _jewel(Color("#b7f3ff")))


func _track(fill: Color, rim: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = rim
	style.set_border_width_all(1)
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	return style


func _jewel(tint: Color) -> Texture2D:
	const Emblem = preload("res://scripts/presentation/hud/order_emblem.gd")
	# A 12×12 stone plus the shared pixel rim retains the 28×28 grabber.
	const STONE := ".....hy/....ylmg/...yllmmg/..yllpmmdg/.ylhpppmddg/hlppppmmmddg/ymlmmmmddvvg/.gmddmmddvg/..gddmdvvg/...gddvvg/....gdvg/.....gg"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return Emblem.pixel_texture(STONE,tint)
