@tool
extends "res://scripts/presentation/pixel_art.gd"

# Blue is left of zero, red is right. Zero itself still belongs to the acting side.
const STEP := 64
const LIMIT := 5
const NO_PREVIEW := 99
const NIGHT := Color("#090d23")
const SUN := Color("#ffd363")
const LIGHT := Color("#fff7c7")
const TONES := [Color("#43dfff"), Color("#ff725c")]
const FIRE := [
	[Color("#5540dc"), Color("#178dff"), Color("#4eefff"), Color("#e5ffff")],
	[Color("#a41d3a"), Color("#ff4823"), Color("#ff9b28"), Color("#fff7a0")]
]

var marker := -2.0
var ghost := NO_PREVIEW
var travel: Tween
var destination := -2
var side := 0
var origin := -2.0
var change := ""
var elapsed := 2.0
var duration := 0.0
var face := SystemFont.new()
var clock := 0.0
var fire_time := 0.0
var handover := false
var crossed_at := -1.0


func _init() -> void:
	face.font_names = PackedStringArray(["Microsoft YaHei UI","Noto Sans CJK SC","PingFang SC","sans-serif"])
	face.font_weight = 700
	set_process(not Engine.is_editor_hint())


func reset(value: int, team: int) -> void:
	if travel:
		travel.kill()
	side = team
	destination = value
	handover = false
	crossed_at = -1.0
	marker = clampf(value,-LIMIT,LIMIT)
	preview(NO_PREVIEW)
	elapsed = 2.0
	queue_redraw()


func move_to(value: int, team := -1) -> void:
	if team < 0:
		team = side if value == 0 else int(value > 0)
	if value == destination and team == side:
		return
	handover = team != side
	crossed_at = -1.0
	var delta := absi(value)-absi(destination)
	change = "%s接权 +%d" % ["蓝方" if team == 0 else "红方",absi(value)] if handover else "战势  %+d" % delta
	if travel:
		travel.kill()
	# Continue from the on-screen location when another action resolves mid-slide.
	origin = marker
	destination = value
	side = team
	preview(NO_PREVIEW)
	duration = 0.32 + minf(0.28,absf(origin-clampf(value,-LIMIT,LIMIT))*0.05)
	travel = create_tween()
	travel.tween_method(_advance,0.0,duration+0.66,duration+0.66)
	_advance(0.0)


func _advance(time: float) -> void:
	elapsed = time
	marker = lerpf(origin,clampf(destination,-LIMIT,LIMIT),smoothstep(0.0,duration,time))
	if handover and crossed_at < 0 and marker*destination >= 0:
		crossed_at = time
	queue_redraw()


func preview(value: int) -> void:
	if ghost != value:
		ghost = value
		queue_redraw()


func _process(delta: float) -> void:
	var frame := int(clock*20)
	clock += delta
	# 积分火焰的时间，避免移动途中切换速度时跳帧。
	fire_time += delta*lerpf(0.52,1.65,absf(marker)/LIMIT)
	if frame != int(clock*20):
		queue_redraw()


func _draw() -> void:
	var center := roundi(marker*STEP)
	var impact := elapsed-duration
	var moving := impact < 0.0
	var target := clampi(ghost,-LIMIT,LIMIT)*STEP
	var showing := not moving and ghost != NO_PREVIEW and target != center
	_rail(center)
	var heat := minf(1.0,absf(marker)/LIMIT)
	var team := int(center>0) if center else side
	_burn(center,team,heat,showing)
	if moving:
		var start := roundi(origin*STEP)
		var tail := mini(absi(center-start),98)
		for i in 5:
			var width := roundi(tail*(1.0-i*0.16))
			block(center-width if center > start else center,-8+i*2,width,16-i*3,Color(LIGHT,0.34))
		_cinders(center,team,signi(center-start))
	for i in range(-LIMIT,LIMIT+1):
		var x := i*STEP
		if absi(x-center) > 32:
			_tick(i,absi(x)<absi(center) and x*center>0,showing and x==target)
	if showing:
		_route(center,target)
	if crossed_at >= 0 and elapsed-crossed_at < 0.46:
		_ignite((elapsed-crossed_at)/0.46)
	if not moving and impact < 0.66:
		_sparks(center,impact/0.66)
	_cursor(center,team,heat,1.0-smoothstep(0.0,0.34,impact) if not moving else 0.0)
	# 高战势时火尖伸到变化提示后方，文字始终在最上层。
	if impact < 0.66:
		_change_label(1.0-smoothstep(0.34,0.66,impact))
	draw_set_transform(Vector2.ZERO)


# Each half has its own enamel and a continuous polished brass rim.
func _rail(center: int) -> void:
	for team in 2:
		var sign_x := 2*team-1
		draw_set_transform(Vector2.ZERO,0,Vector2(sign_x,1))
		var tint: Color = TONES[team]
		var metal := Color("#ab7044")
		block(0,-14,322,29,NIGHT)
		for dy in [-1,1]:
			block(0,dy*11-1,321,3,metal)
			block(0,dy*12,320,1,GOLD if dy>0 else LIGHT)
			block(0,dy*9,320,1,tint.darkened(0.42))
		block(0,-7,320,15,TEAM_DEEP[team].darkened(0.4))
		block(0,-6,320,5,Color(tint,0.14))
		block(0,6,320,1,Color(tint,0.28))
		for i in 5:
			var x := i*STEP
			shape([Vector2(x+5,6),Vector2(x+24,-7),Vector2(x+42,-7),Vector2(x+23,6)],Color(tint,0.09))
			shape([Vector2(x+23,6),Vector2(x+46,-6),Vector2(x+60,6)],Color(NIGHT,0.21))
		if center*sign_x > 0:
			var span := absi(center)
			block(0,-8,span,17,tint.darkened(0.34))
			block(0,-7,span,13,tint)
			block(0,-6,span,3,tint.lightened(0.66))
			block(0,0,span,4,tint.darkened(0.12))
			block(0,6,span,2,tint.lightened(0.34))
			for x in range(12,span-20,32):
				shape([Vector2(x,5),Vector2(x+10,-7),Vector2(x+17,-7),Vector2(x+7,5)],Color(Color.WHITE,0.26))
		# Stepped quillons at the outer tips.
		for i in 3:
			var length := 28-i*5
			block(317,-11+i*8,length,6,NIGHT)
			block(317,-10+i*8,length-2,3,GOLD)
			block(317,-10+i*8,length-2,1,LIGHT)
		draw_set_transform(Vector2.ZERO)


func _tick(i: int, lit: bool, target: bool) -> void:
	var x := i*STEP
	var tint: Color = SUN if not i else TONES[int(i>0)]
	var major := not i or absi(i)==LIMIT
	var r := 14 if major else 9
	var h := 18 if major else 13
	if target:
		var breath := roundi(2*cos(TAU*clock))
		diamond(x,0,r+7+breath,h+6+breath,Color(SUN,0.26))
		diamond(x,0,r+4,h+4,LIGHT)
		tint = SUN
	diamond(x,0,r+1,h+1,NIGHT)
	diamond(x,0,r-1,h-1,GOLD if major else tint.darkened(0.22))
	diamond(x,0,r-3,h-3,NIGHT)
	var gem := tint if lit or target or major else tint.darkened(0.42)
	diamond(x,0,r-5,h-5,gem)
	if major:
		shape([Vector2(x-r+5,0),Vector2(x,h-5),Vector2(x+r-5,0)],gem.darkened(0.26))
		shape([Vector2(x,0),Vector2(x-r+5,0),Vector2(x,-h+5)],gem.lightened(0.58))
	diamond(x,-1,r-7,h-8,gem.lightened(0.31))
	block(x-1,-h+6,2,3,Color.WHITE)
	var color := LIGHT if target or not i else tint.lightened(0.52)
	draw_string(face,Vector2(x-18,39),str(absi(i)),HORIZONTAL_ALIGNMENT_CENTER,36,19 if target else 17,color)


func _route(start: int, end: int) -> void:
	var direction := signi(end-start)
	var length := absi(end-start)
	var shift := roundi(36*clock)%12
	for i in range(31+shift,length-5,12):
		var x := start+i*direction
		block(x-4,-22,9,5,NIGHT)
		block(x-3,-21,7,3,SUN)
	for i in 4:
		block(end-7+2*i,-24+2*i,14-4*i,2,LIGHT)


# Draw fire on a two-pixel grid. The tips lean away from the handover line.
func _flame(x: int, y: int, height: int, lean: int, team: int) -> void:
	var colors: Array = FIRE[team]
	var phase := fire_time*9+x*0.13
	for step in range(0,height,2):
		var t := float(step)/height
		var drift := roundi((lean*t*t+sin(phase+5*t)*t*5)*0.5)*2
		var half := 2+2*roundi(height*0.14*(1-t))
		var cx := x+drift
		block(cx-half,y-step,2*half,2,colors[0] if t>0.8 else colors[1])
		if half>2:
			block(cx-half+2,y-step,2*half-4,2,colors[2])
		if half>4 and t<0.48:
			block(cx-half+4,y-step,2*half-8,2,colors[3])


func _burn(center: int, team: int, heat: float, showing: bool) -> void:
	var direction := 2*team-1
	var span := absi(center)
	var colors: Array = FIRE[team]
	# Leave the upper edge clear for the forecast line.
	for dx in range(16,span-27,12):
		var flicker := 0.5+0.3*sin(fire_time*8+dx*0.21)+0.2*cos(fire_time*11-dx*0.36)
		var height := roundi(5+heat*7+(5+heat*17)*flicker)
		_flame(direction*dx,2,mini(height,17) if showing else height,direction*6,team)
	var rise := 6 if showing else roundi(12+heat*12)
	for i in range(1,1+span/20):
		var t := fposmod(fire_time*0.95+i*0.62,1.0)
		var x := direction*(i*20+roundi(7*t))
		block(x,-11-roundi(t*rise),2,3,Color(colors[3],heat*(1-t)))


func _cinders(x: int, team: int, direction: int) -> void:
	for i in 16:
		var t := fposmod(clock*2.2+i*0.43,1.0)
		var dx := -direction*roundi(24+t*(40+i%6*5))
		var y := roundi((i%5-2)*6-t*t*14)
		block(x+dx,y,2+i%5,2,Color(FIRE[team][2+i%2],1-t))


func _ignite(t: float) -> void:
	var power := sin(PI*sqrt(t))
	for i in range(-3,4):
		_flame(10*i,6,roundi((34-5*absi(i))*power),4*i,side)
	for s in [-1,1]:
		for i in 6:
			var x: int = s*roundi((28+15*i)*t)
			block(x,-roundi((5+4*i)*power),3,3,Color(FIRE[side][2+i%2],1-t))


# 三股火舌共用一团圆弧形的焰底。逐行对齐两像素网格，焰尖摆动，焰心保持稳定。
func _fire_layer(radius: int, height: int, phase: float, tint: Color, rim := 0) -> void:
	for y in range(0,radius,2):
		var width := 2*roundi(0.5*sqrt(radius*radius-(y+1)*(y+1)))
		block(-width-rim,y-rim,2*(width+rim),2+2*rim,tint)
	for y in range(2,height+1,2):
		var t := float(y)/height
		var wave := 4*sin(phase-5*t)+2*sin(phase*0.59-3*t)
		var curl := 7*cos(TAU*t)-2
		var cx := 2*roundi(t*(t*wave+curl)*radius/48.0)
		var half := 2*maxi(1,roundi(radius*0.42*(1-t)*(1+0.54*t)))
		block(cx-half-rim,-y-rim,2*(half+rim),2+2*rim,tint)
	for s: int in [-1,1]:
		var sway := phase*1.2 + s*2.0
		var reach := roundi(height*(0.67+s*0.07)+3*sin(sway))
		for y in range(2,reach+1,2):
			var t := float(y)/reach
			var cx := 2*roundi(s*(0.34*radius+t*sin(4*t+sway)*1.55+1.7*sin(2*t)))
			var half := 2*maxi(1,roundi(radius*0.17*(1-t*t)))
			block(cx-half-rim,-y-rim,2*(half+rim),2+2*rim,tint)


func _cursor(x: int, team: int, heat: float, pulse: float) -> void:
	var colors: Array = FIRE[team]
	var phase := fire_time*7.0
	# 中段避让回合文字，两端留出更高的火舌。
	var room := lerpf(37,60,smoothstep(156,240,absf(x)))
	var flicker := (1.0+heat*2.0)*sin(phase)
	var height := roundi(minf(room,24+heat*30+heat*heat*6+flicker+pulse*3))
	var radius := 16+2*roundi(7*heat)
	var core := 10+2*roundi(4*heat)
	draw_set_transform(Vector2(x,8))
	if heat > 0.4:
		var glow := smoothstep(0.4,1.0,heat)*(0.07+0.02*sin(phase))
		for i in 7:
			draw_circle(Vector2(0,-6),radius+3+i*2,Color(colors[1],glow*(1.0-i/7.0)))
	_fire_layer(radius,height,phase,NIGHT,2)
	_fire_layer(radius,height,phase,colors[0])
	_fire_layer(radius-2,height-3,phase,colors[1])
	_fire_layer(radius-4-2*roundi(heat*1.7),roundi(height*0.76),phase,colors[2])
	_fire_layer(core,roundi(height*0.57),phase,colors[3])
	for i in roundi(heat*10):
		var t := fposmod(fire_time*1.25+i*0.38,1.0)
		var dx := (1-2*(i%2))*(radius-4*(i%3))+roundi(4*sin(phase+i))
		var y := -roundi(height*(0.38+t*0.62))
		block(dx,y,2,3+i%3,Color(colors[2+i%2],sin(PI*t)))
	draw_set_transform(Vector2.ZERO)
	var value := absi(destination) if elapsed >= duration else absi(roundi(marker))
	var px := 24+roundi(8*heat) if value<10 else 20
	var point := Vector2(x-24,8+roundi(px*0.36-5*heat))
	draw_string_outline(face,point,str(value),HORIZONTAL_ALIGNMENT_CENTER,48,px,3,colors[3])
	draw_string(face,point,str(value),HORIZONTAL_ALIGNMENT_CENTER,48,px,NIGHT)


func _sparks(x: int, t: float) -> void:
	for i in 12:
		var dir := Vector2.from_angle(i*TAU/12+0.22)
		var d := dir*Vector2(27+27*t,22+6*t)
		var size := 1+roundi((1-t)*3)
		diamond(x+roundi(d.x),roundi(d.y)+5,size,size,Color(LIGHT,1-t))


func _change_label(alpha: float) -> void:
	var x := -254 if side == 0 else 254
	var tint: Color = TONES[side].lightened(0.38)
	var y := -43+roundi(4*(1-smoothstep(0,0.13,elapsed)))
	block(x-70,y-15,140,30,Color(NIGHT,alpha))
	block(x-66,y+14,132,2,Color(tint,alpha))
	draw_string(face,Vector2(x-70,y+7),change,HORIZONTAL_ALIGNMENT_CENTER,140,19,Color(tint,alpha))
