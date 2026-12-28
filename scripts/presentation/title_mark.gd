extends "res://scripts/presentation/pixel_art.gd"

# The title keeps the same registration point when the prologue gives way to the menu.
const HOME := Vector2(640,128)
const SHADOW := Color("#180f28")
var face := SystemFont.new()
var roman := SystemFont.new()
var text := "双堡对阵"
var subtitle := "TWIN KEEP"
var silver := false
var reveal := 1.0:
	set(value):
		if reveal != value:
			reveal = value
			queue_redraw()


func _init() -> void:
	face.font_names = PackedStringArray(["STZhongsong","SimSun","Noto Serif CJK SC","serif"])
	face.font_weight = 900
	roman.font_names = PackedStringArray(["Georgia","Times New Roman","serif"])
	roman.font_weight = 700


func _draw() -> void:
	if reveal <= 0:
		return
	var light := Color("#e2edff") if silver else Color("#fff1bb")
	var edge := Color("#93aacc") if silver else Color("#ffc360")
	var shade := Color("#374465") if silver else Color("#8a4229")
	var px := 98 if text.length() == 2 else 94
	var spacing := px + 16 + roundi(34*(1.0-reveal))
	var baseline := roundf((face.get_ascent(px)-face.get_descent(px))*0.5)
	for i in text.length():
		var t := smoothstep(0.08*i,0.65+0.08*i,reveal)
		var point := Vector2(roundf((i-(text.length()-1)*0.5)*spacing)-px,baseline+roundf(16*(1-t)))
		var glyph := text[i]
		draw_string_outline(face,point+Vector2(0,6),glyph,HORIZONTAL_ALIGNMENT_CENTER,2*px,px,15,Color(SHADOW,t))
		draw_string_outline(face,point,glyph,HORIZONTAL_ALIGNMENT_CENTER,2*px,px,12,Color(SHADOW,t))
		draw_string_outline(face,point+Vector2(0,4),glyph,HORIZONTAL_ALIGNMENT_CENTER,2*px,px,5,Color(shade,t))
		draw_string_outline(face,point,glyph,HORIZONTAL_ALIGNMENT_CENTER,2*px,px,3,Color(edge,t))
		draw_string(face,point,glyph,HORIZONTAL_ALIGNMENT_CENTER,2*px,px,Color(light,t))
	# A winged lozenge above the title and a spaced inscription between the two rules.
	var span := roundi(116*smoothstep(0.1,0.9,reveal))
	for side in [-1,1]:
		draw_set_transform(Vector2(0,-79),0,Vector2(side,1))
		for i in 3:
			var width := span-24*i
			if width > 0:
				block(15,-5+6*i,width+4,7,SHADOW)
				block(16,-4+6*i,width,3,light if not i else edge)
		if span > 86:
			diamond(span+30,-3,6,6,SHADOW)
			diamond(span+30,-3,4,4,light)
	draw_set_transform(Vector2.ZERO)
	diamond(0,-79,19,24,SHADOW)
	diamond(0,-79,15,20,edge)
	diamond(0,-79,11,15,shade)
	diamond(0,-79,6,10,light)
	var alpha := smoothstep(0.4,1.0,reveal)
	for i in subtitle.length():
		var point := Vector2((2*i-subtitle.length()+1)*11-20,86)
		draw_string_outline(roman,point,subtitle[i],HORIZONTAL_ALIGNMENT_CENTER,40,18,6,Color(SHADOW,alpha))
		draw_string(roman,point,subtitle[i],HORIZONTAL_ALIGNMENT_CENTER,40,18,Color(light,alpha))
	for side in [-1,1]:
		draw_set_transform(Vector2(0,80),0,Vector2(side,1))
		var start := subtitle.length()*11+18
		block(start,-2,span,5,Color(SHADOW,alpha))
		block(start,0,span,2,Color(edge,alpha))
		diamond(start,0,8,8,Color(SHADOW,alpha))
		diamond(start,0,5,5,Color(light,alpha))
	draw_set_transform(Vector2.ZERO)
