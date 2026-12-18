@tool
extends "res://scripts/presentation/pixel_art.gd"

@export_enum("蓝方","红方") var team := 0
@export_range(1, 99999) var max_hp := 100
@export var show_health := true
var hp: int

const KEEPS := [preload("res://assets/textures/azure_keep.png"), preload("res://assets/textures/crimson_keep.png")]
var wind := 0.0
var impact := 0.0

func _ready() -> void:
	hp = max_hp

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return
	var frame := int(wind * 16)
	wind += delta
	if int(wind * 16) != frame or impact > 0:
		impact = maxf(0.0, impact - delta * 2.6)
		queue_redraw()

func hit() -> void:
	impact = 1.0

func _draw() -> void:
	var shake := roundi(2 * impact * sin(impact * 23))
	draw_set_transform(Vector2(shake,0),0,Vector2(1-2*team,1))
	var ratio := float(hp) / max_hp
	var tint := Color.WHITE.lerp(Color("#817486"), 0.45 * (1.0-ratio))
	var crop := Rect2(0,0,146,221) if show_health else Rect2(0,0,160,226)
	draw_texture_rect_region(KEEPS[team],Rect2(Vector2(-80,64),crop.size),crop,tint.lerp(Color(2.2,1.4,1.1),pow(impact,6)))
	if show_health:
		block(-59,264,118,12,Color("#111328dd"))
	if hp > 0:
		flag(0,96,17 if show_health else 26,TEAM_COLOR[team])
		for x in [-43,43]:
			flag(x,123,12,TEAM_COLOR[team])
		for x in [-16,16]:
			torch(x,205)
		for p in [Vector2(-11,147),Vector2(0,147),Vector2(11,147),Vector2(-43,176),Vector2(43,176)]:
			draw_circle(p,9,Color(1,0.48,0.1,0.09+sin(wind*3+p.x)*0.04))
	if ratio <= 0.5:
		smoke(30,163)
		if ratio <= 0.25:
			smoke(-39,152)
			smoke(9,126)
	if impact > 0:
		for i in 18:
			var t := 1.0-impact
			var x := roundi((i%2*2-1)*(5+t*(12+i*7%26)))
			var y := roundi(196-t*(i*13%64)+t*t*54)
			block(x,y,2+i%3,2,Color(GOLD if i%2 else Color("#9a80a2"),impact))
	draw_set_transform(Vector2.ZERO)
	if not show_health:
		return
	block(-50, 247, 100, 9, INK)
	block(-49, 248, 98, 7, Color("#806752"))
	block(-48, 249, 96, 5, Color("#251b31"))
	var fill := roundi(96.0 * hp / max_hp)
	block(-48, 249, fill, 5, TEAM_COLOR[team].darkened(0.16))
	block(-48, 249, fill, 1, TEAM_COLOR[team].lightened(0.4))
	for tick in range(-36,48,12):
		block(tick,249,1,5,Color("#15122880"))
	for x in [-50,50]:
		diamond(x,251,4,4,GOLD)
		diamond(x,251,2,2,INK)


func torch(x: int, y: int) -> void:
	block(x-2,y+2,5,8,INK)
	block(x-3,y+2,7,2,GOLD)
	var flicker := sin(wind*12+x)
	for i in 3:
		draw_circle(Vector2(x,y), 6+i*4+flicker, Color(1,0.39,0.08,0.16-i*0.04))
	for i in 8:
		var width := 3-i/3
		var left := x+roundi(sin(wind*9+x+i*0.6)*i*0.31)
		block(left-width,y+1-i,2*width,1,Color("#ff6928"))
		if i<5:
			block(left-1,y+1-i,2,1,Color("#fff9ae"))
	block(x+roundi(flicker*3),y-8-int(wind*13+x)%5,1,1,GOLD)

func flag(x: int, base: int, length: int, color: Color) -> void:
	var top := base-length
	block(x-1,top,2,length,INK)
	block(x,top,1,length,GOLD)
	diamond(x,top,2,3,Color("#ffdb81"))
	for i in range(1,length+1):
		var wave := sin(wind*5-i*0.34+x)
		var y := top+2+roundi(wave*i*0.1)
		var h := length/2-maxi(0,i-length*2/3)
		block(x-i,y,1,h+1,INK)
		block(x-i,y,1,h,TEAM_DEEP[team].lerp(color,0.58+wave*0.32))
		block(x-i,y,1,1,GOLD)
		if length > 18 and abs(i-8)<4:
			var size := 3-absi(i-8)
			block(x-i,y+6-size,1,1+2*size,Color("#fff1b2"))

func smoke(x: int, y: int) -> void:
	for i in 10:
		var t := fmod(wind*0.54+i*0.1,1.0)
		var w := roundi(3+t*8)
		var left := x-roundi(19*t*t+sin(wind*3+i)*3)
		var top := y-roundi(t*42)
		block(left-w,top,w*2,w,Color("#2e213d",0.72*(1-t)))
		block(left-w+2,top-2,w,2,Color("#90738a",0.5*(1-t)))
		block(left+w,top,1,2,Color("#ff9933",1-t))
	torch(x,y)

