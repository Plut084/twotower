@tool
extends "res://scripts/presentation/pixel_art.gd"

@export_enum("蓝方","红方") var team := 0
@export_range(1, 99999) var max_hp := 100
@export var show_health := true
var hp: int:
	set(value):
		if value == hp:
			return
		# 联机客端直接收到生命快照，本地则在伤害结算前已调用 hit()。
		if value < hp and wind > 0.0 and impact <= 0.0:
			hit()
		if value <= 0:
			collapse = 0.0
		elif value >= max_hp:
			impact = 0.0
		hp = value
		queue_redraw()

const KEEPS := [preload("res://assets/textures/azure_keep.png"), preload("res://assets/textures/crimson_keep.png")]
var wind := 0.0
var impact := 0.0
var collapse := 0.0

func _ready() -> void:
	hp = max_hp

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return
	var frame := int(wind * 16)
	wind += delta
	if int(wind * 16) != frame or impact > 0 or (hp <= 0 and collapse < 1.0):
		impact = maxf(0.0, impact - delta * 2.2)
		if hp <= 0:
			collapse = minf(1.0, collapse + delta / 0.68)
		queue_redraw()

func hit() -> void:
	impact = 1.0
	queue_redraw()

func _draw() -> void:
	var tremor := impact if hp > 0 else 1.0 - collapse
	var shake := Vector2(3.0 * sin(tremor * 25), 1.5 * cos(tremor * 31)) * tremor
	draw_set_transform(shake.round(),0,Vector2(1-2*team,1))
	var ratio := float(hp) / max_hp
	var tint := Color.WHITE.lerp(Color("#817486"), 0.45 * (1.0-ratio))
	var crop := Rect2(0,0,146,221) if show_health else Rect2(0,0,160,226)
	tint = tint.lerp(Color(2.2,1.4,1.1),pow(impact,6))
	if hp > 0:
		draw_texture_rect_region(KEEPS[team],Rect2(Vector2(-80,64),crop.size),crop,tint)
		flag(0,96,17 if show_health else 26,TEAM_COLOR[team])
		for x in [-43,43]:
			flag(x,123,12,TEAM_COLOR[team])
		for x in [-16,16]:
			torch(x,205)
		for p in [Vector2(-11,147),Vector2(0,147),Vector2(11,147),Vector2(-43,176),Vector2(43,176)]:
			draw_circle(p,9,Color(1,0.48,0.1,0.09+sin(wind*3+p.x)*0.04))
		if ratio <= 0.5:
			smoke(34,163)
		if ratio <= 0.25:
			smoke(-39,152)
			smoke(9,126)
		if impact > 0:
			burst(0,196,1.0-impact,1)
	else:
		draw_ruins(crop,tint)
		smoke(-42,173)
		smoke(36,192)
		smoke(0,228)
		if collapse < 1.0:
			burst(0,183,collapse,2)
	draw_set_transform(Vector2.ZERO)
	if not show_health:
		return
	block(-59,264,118,12,Color("#111328dd"))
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


func draw_ruins(crop: Rect2, tint: Color) -> void:
	# 各段城墙错时下落，在断面处裁去坍塌的部分，地基和血条保持原位。
	for i in 16:
		var x := i*10 - 80
		var width := mini(10,int(crop.size.x)-i*10)
		if width <= 0:
			break
		var top := 204 - i*23%15
		if x < -20:
			top -= 24
		var base := Rect2(i*10,top-64,width,crop.size.y-(top-64))
		draw_texture_rect_region(KEEPS[team],Rect2(x,top,width,base.size.y),base,tint)
		var delay := absf(x+5)*0.003 + (i%3)*0.025
		var fall := clampf((collapse - delay)*1.42,0.0,1.0)
		var height := top-64-roundi(130*fall*fall)
		if height > 0:
			var drift := signi(x+5)*roundi(6*fall*fall)
			draw_texture_rect_region(KEEPS[team],Rect2(x+drift,top-height,width,height),Rect2(i*10,0,width,height),tint)
		if fall > 0.68 and x >= -50 and x < 50:
			for j in 3:
				var y := top - (j+i*3)%4
				block(x+j*3,y,4,4,INK)
				block(x+j*3,y,3,1,Color("#a98482"))
	# 城门洞开，火光从拱门内透出。
	block(-11,199,22,30,Color("#180f26"))
	block(-7,195,14,5,Color("#180f26"))
	for i in 6:
		block(-12+i,223-i*2,24-i*2,6,Color(1.0,0.29,0.05,0.12))


func burst(cx: int, cy: int, t: float, power: int) -> void:
	var flash := pow(1.0-t,5)
	draw_circle(Vector2(cx,cy),29*power,Color(1.0,0.42,0.06,flash*0.66))
	diamond(cx,cy,roundi(29*power*flash)+1,3,Color("#fff8c6",flash))
	diamond(cx,cy,3,roundi(21*power*flash)+1,Color("#fff8c6",flash))
	for i in 18*power:
		var side := i%2*2-1
		var x := cx + side*roundi(4+t*(8+i*7%28)*power)
		var y := cy + roundi(power*t*(76*t-26-i*13%68))
		if y >= 242:
			continue
		var alpha := 1.0-smoothstep(0.55,1.0,t)
		if i%3:
			block(x,y,2+i%3,3,Color(INK,alpha))
			block(x,y,1+i%3,2,Color("#b09aa5",alpha))
		else:
			block(x-2*side,y,3,2,Color("#ff742a",alpha))
			block(x,y,2,2,Color("#fff3ac",alpha))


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
	draw_circle(Vector2(x,y),15,Color(1,0.25,0.04,0.28+0.06*sin(wind*10+x)))
	for tongue in 3:
		var base := x+(tongue-1)*5
		var phase := wind*9+base
		var height := 10+roundi(3*sin(phase))+(6 if tongue == 1 else 0)
		for j in height:
			var f := float(j)/height
			var center := base+roundi(f*(sin(phase+j*0.4)*3-3))
			var width := roundi(4*(1.0-f))
			block(center-width,y-j,width*2+1,1,Color("#ed4825"))
			if width > 1:
				block(center-width+1,y-j,width*2-1,1,Color("#fff6a7") if f < 0.3 else Color("#ffae32"))

