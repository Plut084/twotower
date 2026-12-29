@tool
extends "res://scripts/presentation/pixel_art.gd"

const SKY = preload("res://assets/textures/valley.png")
@export var battlefield := false
var sky_texture: Texture2D = SKY
var storm := false
var time := 0.0

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return
	var frame := int(time*15)
	time += delta
	if frame != int(time*15):
		queue_redraw()

func _draw() -> void:
	var offset := -44 if battlefield else 0
	if battlefield:
		block(0,307,640,53,Color("#0d1328"))
	draw_set_transform(Vector2(0,offset))
	draw_texture_rect(sky_texture,Rect2(0,0,640,360),false,Color("#eee7ff") if battlefield else Color.WHITE)
	# Thin banks of illuminated haze at different depths.
	for layer in 3:
		for i in 9:
			var x := int(time*(2+layer*2)+i*139+layer*41)%790-110
			var y := 113+layer*41+(i*31)%21
			var mist := Color("#ffdeb1" if layer==0 else "#bbb2ec",0.11)
			block(x,y,41+i*7,1,mist)
			block(x+9,y-1,19+i*4,1,mist)
			block(x+21,y-2,i*2,1,mist)
	for i in (0 if storm else 14):
		var x := 79+(i*83)%485
		var y := 8+(i*61)%42
		var shine := maxf(0,sin(time*1.6+i*18))
		if shine > 0.45:
			block(x-1,y,3,1,Color("#ffeecc",shine))
			block(x,y-2,1,5,Color("#ffeecc",shine))
	# Birds coast, then beat their wings in loose formation.
	for i in (0 if storm else 7):
		var x := int(time*11+184-i*9)%740-44
		var y := 113+i%3*4+roundi(sin(time+i)*2)-i
		var wing := roundi(sin(time*7+i)) if sin(time*2+i)>0 else -1
		block(x,y,2,1,Color("#4f315c"))
		for side in [-1,1]:
			block(x+side*2,y+wing,2,1,Color("#4f315c"))
	# Moving white water and reflected sunlight.
	for i in 16:
		var t := fmod(time*0.8+i*0.189,1.0)
		var x := 485+i*7%14-roundi(12*t)
		block(x,225+int(t*66),1,3+i%5,Color("#d1f8ff",0.55*sin(t*PI)))
	for i in 20:
		var y := 210+i
		var x := roundi(260+sin(i*0.21-1.5)*26)
		block(x,y,i%5+2,1,Color("#ffedbe",maxf(0,sin(time*2.5+i*7))*0.6))
	draw_set_transform(Vector2.ZERO)
