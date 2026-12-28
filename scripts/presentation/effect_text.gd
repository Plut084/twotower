extends Control

const Icons = preload("res://scripts/presentation/effect_icons.gd")

var font: Font
var points: int
var line_gap := 8
var tint: Color
var background: StyleBox
var alignment: HorizontalAlignment
var lines: Array = []
var text := "":
	set(value):
		text = value
		lines.clear()
		var names := PackedStringArray()
		for line in text.split("\n"):
			var runs := []
			var plain := ""
			for part in line.split("[",false):
				var end := part.find("]")
				if end >= 0:
					var key := part.left(end)
					runs.append(Icons.texture(key))
					part = part.substr(end+1)
					var meaning: String = Icons.ICONS[key][0]
					if not part.begins_with(meaning) and not (key == "momentum" and part.ends_with(" 战势")):
						plain += meaning + " "
				if not part.is_empty():
					runs.append(part)
					plain += part
			lines.append(runs)
			names.append(plain)
		accessibility_name = "\n".join(names)
		update_minimum_size()
		queue_redraw()


static func place(parent: Node, rect: Rect2, face: Font, value: String, px: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER):
	var label = new()
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.texture_filter = TEXTURE_FILTER_NEAREST
	label.position = rect.position
	label.size = rect.size
	label.font = face
	label.points = px
	label.tint = color
	label.alignment = align
	label.text = value
	parent.add_child(label)
	return label


func _get_minimum_size() -> Vector2:
	return Vector2(0,0 if text.is_empty() else (points+line_gap)*lines.size())


func icon_size(px: int) -> int:
	# 小卡保持原生像素，详情中的图标稍大于文字。
	return 16 if px in [13,14,15,16] else px+2


func line_width(runs: Array, px: int) -> float:
	var width := 0.0
	for run in runs:
		width += icon_size(px)+3 if run is Texture2D else font.get_string_size(run,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	return width


func fitted_points() -> int:
	# 同一段落保持字号一致，避免较长的效果行单独变小。
	var available := size.x - (background.get_minimum_size().x if background else 0.0)
	var px := points
	for runs in lines:
		while px > 9 and line_width(runs,px) > available:
			px -= 1
	return px


func _draw() -> void:
	if background:
		draw_style_box(background,Rect2(Vector2.ZERO,size))
	var step := points + line_gap
	var center := (size.y - (lines.size()-1)*step)*0.5
	var px := fitted_points()
	for runs in lines:
		var width := line_width(runs,px)
		var x := 0.0
		if alignment == HORIZONTAL_ALIGNMENT_CENTER:
			x = roundf((size.x - width)*0.5)
		elif alignment == HORIZONTAL_ALIGNMENT_RIGHT:
			x = size.x - width
		var baseline := roundf(center + (font.get_ascent(px)-font.get_descent(px))*0.5)
		for run in runs:
			if run is Texture2D:
				var side := icon_size(px)
				draw_texture_rect(run,Rect2(x,roundf(center-side*0.5),side,side),false)
				x += side+3
			else:
				var pos := Vector2(x,baseline)
				draw_string_outline(font,pos,run,HORIZONTAL_ALIGNMENT_LEFT,-1,px,3,Color("#100d20"))
				draw_string(font,pos,run,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)
				x += font.get_string_size(run,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		center += step
