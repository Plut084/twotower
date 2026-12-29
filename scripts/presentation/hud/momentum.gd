@tool
extends "res://scripts/presentation/pixel_art.gd"

const TONES := [Color("#97e6ff"), Color("#ffb29b"), Color("#ffdb88")]
const FIRE := [
	[Color("#5540dc"), Color("#178dff"), Color("#4eefff"), Color("#e5ffff")],
	[Color("#a41d3a"), Color("#ff4823"), Color("#ff9b28"), Color("#fff7a0")],
	[Color("#b24a17"), Color("#ff9617"), Color("#ffdb34"), Color("#fffddd")]
]
const AREA := Rect2(-328,-28,656,52)
const STEP := 29
const TEAM_Y := 4
const GOLD_Y := 3
const GOLD_SCALE := 0.66
const FLIGHT := 0.40
const STAGGER := 0.09
const LANDING := 0.32
const RECOVERY_DELAY := 0.14
const RECOVERY_STEP := 0.22
const IDLE_FPS := 20

var side := 0
var local_team := 0
var points := 2
var used := 0
var incoming: int:
	get: return used
var limit := 3
var projected := -1
var projected_extra := 0
var projected_next: int:
	get: return incoming + projected_extra
var preview_started := 0.0
var passing := false
var face := SystemFont.new()
var clock := 0.0
var elapsed := 1.0
var transferred := 0
var spent := 0
var opening := false
var recovering := 0


func _init() -> void:
	face.font_names = PackedStringArray(["Microsoft YaHei UI","Noto Sans CJK SC","PingFang SC","sans-serif"])
	face.font_weight = 600
	set_process(not Engine.is_editor_hint())


func reset(team: int) -> void:
	side = team
	points = 0
	used = 0
	transferred = 0
	spent = 0
	opening = true
	recovering = 0
	elapsed = 1.0
	clear_preview()
	queue_redraw()


func set_points(team: int, value: int, debt: int) -> void:
	if not opening and side == team and points == value and used == debt:
		return
	var handover := opening or side != team
	# 接权时保留对方借火送来的战势。基础战势逐团点亮，运输另在抵达时结算。
	recovering = maxi(0,value-incoming) if handover else 0
	opening = false
	transferred = 0 if handover else maxi(0,debt-used)
	spent = 0 if handover else maxi(0,points-value)
	side = team
	points = value
	used = debt
	elapsed = 0.0
	clear_preview()
	queue_redraw()


func visible_points() -> int:
	if recovering == 0:
		return points
	var lit := clampi(1+floori((elapsed-RECOVERY_DELAY)/RECOVERY_STEP),0,recovering)
	return points-recovering+lit


func preview(value: int, extra: int) -> void:
	if value == projected and extra == projected_extra and not passing:
		return
	preview_started = clock
	projected = value
	projected_extra = extra
	passing = false
	queue_redraw()


func preview_pass() -> void:
	clear_preview()
	passing = true


func clear_preview() -> void:
	preview(-1,0)


func _process(delta: float) -> void:
	var frame := int(clock*IDLE_FPS)
	# 飞行和落地逐帧更新。使用推进前的时间，确保最后一帧回到正常尺寸。
	var in_motion := transferred > 0 and elapsed < FLIGHT + (transferred-1)*STAGGER + LANDING
	if recovering > 0 and elapsed < RECOVERY_DELAY + (recovering-1)*RECOVERY_STEP + LANDING:
		in_motion = true
	clock += delta
	elapsed += delta
	if in_motion or frame != int(clock*IDLE_FPS):
		queue_redraw()


func supply_point(team: int, count: int) -> Vector2:
	var offset := 65 + STEP * (maxi(1,count) - 1)
	return Vector2(-offset if team == 0 else offset,TEAM_Y)


func _draw() -> void:
	for y in range(int(AREA.position.y),int(AREA.end.y)):
		var inset := maxi(0,y-int(AREA.end.y)+11)
		block(-328+inset,y,656-2*inset,1,Color("#b38c5e"))
		if y >= AREA.position.y+2 and y < AREA.end.y-2:
			block(-326+inset,y,652-2*inset,1,Color("#13152c"))
			for team in 2:
				var w := 148-inset
				block(-326+inset if team == 0 else 178,y,w,1,Color(TEAM_DEEP[team],0.18))
	var remaining := limit-used
	var active_count := clampi(visible_points(),0,5)
	var next_count := clampi(incoming,0,5)
	var gold_start := -STEP*(limit-1)/2
	# 只有中央三支火炬共用标题，分隔线留在金边内侧。
	block(-46,-26,92,48,Color("#251d2b"))
	for x: int in [-46,45]:
		block(x,-22,1,40,Color("#826048"))
	draw_string(face,Vector2(-45,-11),"均衡之火",HORIZONTAL_ALIGNMENT_CENTER,90,15,TONES[2])
	for i in active_count:
		var x := int(supply_point(side,i+1).x)
		if projected >= 0 and i >= projected:
			_preview_flame(x,side,i,true)
			continue
		var index := i-(points-recovering)
		var age := elapsed-RECOVERY_DELAY-index*RECOVERY_STEP
		var scale_up := 1.0+0.22*_pulse(age) if index >= 0 else 1.0
		_flame(x,TEAM_Y,side,i,1.0,scale_up)
	for i in range(points,mini(5,projected)):
		_preview_flame(int(supply_point(side,i+1).x),side,i)
	for i in limit:
		var x := gold_start+STEP*i
		_torch(x,i,i < remaining,i >= remaining-projected_extra)
	for i in next_count:
		# 靠近目标的均衡之火先飞向最远的空位，后续火种不交叉追越。
		var flight_index := next_count-1-i
		var landing := flight_index < transferred
		var time := elapsed-STAGGER*flight_index-FLIGHT
		if landing and time < 0.0:
			continue
		var pulse := _pulse(time) if landing else 0.0
		_flame(int(supply_point(1-side,i+1).x),TEAM_Y-int(passing)*2,1-side,i,1.0,1.0+pulse*0.22)
	if projected_next > next_count:
		for i in range(next_count,mini(5,projected_next)):
			var x := int(supply_point(1-side,i+1).x)
			_preview_flame(x,1-side,i)
	for i in transferred:
		var age := elapsed-STAGGER*i
		if age >= FLIGHT:
			continue
		var t := maxf(0.0,age/FLIGHT)
		var slot := remaining+(transferred-1-i if side == 0 else i)
		var from := gold_start+slot*STEP
		var to := supply_point(1-side,next_count-i)
		var lift := sin(PI*t)
		var pos := Vector2(from,GOLD_Y).lerp(to,smoothstep(0,1,t))
		var outside := smoothstep(38.0,60.0,absf(pos.x))
		_flame(pos.x,pos.y-12.0*lift*outside,2,slot,1.0,lerpf(GOLD_SCALE,1.0,outside))
	if spent > 0 and elapsed < 0.20:
		var t := elapsed/0.20
		for i in mini(5,spent):
			var x := int(supply_point(side,active_count+i+1).x)
			_flame(x,TEAM_Y-roundi(10*t),side,i,1.0-t,1.0-t*0.5)
	draw_set_transform(Vector2.ZERO)
	for team in 2:
		var label := "我方" if team == local_team else "敌方"
		var x := int(supply_point(team,2).x)
		block(x-16,-26,32,15,Color("#13152c"))
		draw_string(face,Vector2(x-20,-13),label,HORIZONTAL_ALIGNMENT_CENTER,40,14,TONES[team])


func _pulse(time: float) -> float:
	return sin(PI*clampf(time/LANDING,0,1))


func _torch(x: int, index: int, lit: bool, giving: bool) -> void:
	draw_set_transform(Vector2(0,GOLD_Y-5))
	var rim := Color("#ffda7b") if lit else Color("#a79a91")
	var brass := Color("#bd752c") if lit else Color("#665c65")
	block(x-3,15,6,8,INK)
	block(x-2,16,4,6,Color("#814429") if lit else Color("#50404a"))
	block(x-2,17,2,4,brass)
	block(x-3,20,6,2,brass)
	block(x-7,12,14,4,brass)
	block(x-5,16,10,2,brass)
	block(x-4,14,2,3,rim)
	if lit:
		if giving:
			_preview_flame(x,2,index,true)
		else:
			_flame(x,GOLD_Y,2,index,1.0,GOLD_SCALE)
		draw_set_transform(Vector2(0,GOLD_Y-5))
	else:
		block(x-6,9,12,3,Color("#4e4651"))
		block(x-4,7,5,3,Color("#716570"))
		block(x+2,8,3,2,Color("#968998"))
	block(x-9,11,18,3,brass)
	block(x-9,11,18,2,rim)
	draw_set_transform(Vector2.ZERO)


func _preview_flame(x: int, team: int, index: int, spending := false) -> void:
	# 消耗与增加同步闪烁。消耗向下收缩，增加向上伸展，暗帧也保留各自的描边。
	var wave := 0.5 + 0.5*cos((clock-preview_started)*TAU/0.84)
	var pulse := smoothstep(0.08,0.90,wave)
	var phase := clock*6+index*2.3+team*1.7
	var colors: Array = FIRE[team]
	var size := Vector2(lerpf(0.90,1.04,pulse),lerpf(0.90,1.20,pulse))
	var y := TEAM_Y+5-roundi(3*pulse)
	var outline := Color("#ffbb38").lerp(Color("#fff7ac"),pulse)
	if spending:
		outline = Color("#bd54ff").lerp(Color("#ff99ff"),pulse)
		size = Vector2(lerpf(0.93,1.06,pulse),lerpf(0.63,1.07,pulse))
		y = TEAM_Y+7-roundi(4*pulse)
		if team == 2:
			size *= GOLD_SCALE
			y = GOLD_Y+5
	var height := 18+roundi(sin(phase))
	var alpha := lerpf(0.12,1.0,pulse)
	draw_set_transform(Vector2(x,y),0,size)
	draw_circle(Vector2(0,-2),13,Color(outline,0.24*pulse))
	_fire_layer(9,height,phase,outline,3 if spending else 2,0.63)
	_fire_layer(9,height,phase,colors[0].darkened(0.30),0,0.63)
	_fire_layer(8,height-2,phase,Color(colors[1],alpha),0,0.63)
	_fire_layer(7,12,phase,Color(colors[2],alpha),0,0.63)
	_fire_layer(4,8,phase,Color(colors[3],alpha),0,0.63)
	draw_set_transform(Vector2.ZERO)


func _flame(x: float, y: float, team: int, index: int, alpha := 1.0, zoom := 1.0) -> void:
	var phase := clock*6+index*2.3+team*1.7
	var colors: Array = FIRE[team]
	draw_set_transform(Vector2(x,y+5),0,Vector2.ONE*zoom)
	draw_circle(Vector2(0,-3),15,Color(colors[1],0.09*alpha))
	var height := 20+roundi(2*sin(phase))
	_fire_layer(10,height,phase,Color(colors[0],alpha))
	_fire_layer(9,height-2,phase,Color(colors[1],alpha))
	_fire_layer(7,13,phase,Color(colors[2],alpha))
	_fire_layer(4,8,phase,Color(colors[3],alpha))
	block(8,-17-roundi(3*sin(phase)),2,2,Color(colors[2],alpha))
	draw_set_transform(Vector2.ZERO)


func _fire_layer(radius: int, height: int, phase: float, tint: Color, rim := 0, sway_scale := 1.0) -> void:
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
			var cx := 2*roundi(s*(0.34*radius+sway_scale*(t*sin(4*t+sway)*1.55+1.7*sin(2*t))))
			var half := 2*maxi(1,roundi(radius*0.17*(1-t*t)))
			block(cx-half-rim,-y-rim,2*(half+rim),2+2*rim,tint)
