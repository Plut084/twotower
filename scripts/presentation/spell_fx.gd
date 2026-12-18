extends "res://scripts/presentation/pixel_art.gd"

const Spell = preload("res://scripts/cards/spell.gd")
const Effect = Spell.Effect
var icon := -1
var preview: Array = []
var preview_tint := Color.WHITE
var points: Array[Vector2] = []
var active: Spell
var progress := 0.0
@export_range(0.4, 2.0, 0.05) var cast_seconds := 1.05

func play(spell: Spell, cells: Array) -> void:
	active = spell
	points.clear()
	for slot in cells:
		points.append(to_local(slot.to_global(Vector2(22, 17))))
	var tween := create_tween()
	tween.tween_method(set_progress, 0.0, 1.0, cast_seconds)
	await tween.finished
	active = null
	queue_redraw()

func set_progress(value: float) -> void:
	progress = value
	queue_redraw()

func _draw() -> void:
	if icon >= 0:
		draw_emblem(icon)
		return
	for slot in preview:
		var p := to_local(slot.global_position)
		draw_rect(Rect2(p, Vector2(44,35)), Color(preview_tint,0.2))
		draw_rect(Rect2(p, Vector2(44,35)), preview_tint, false, 2)
	if not active:
		return
	var tint: Color = Spell.TINTS[active.effect]
	var alpha := smoothstep(0,0.14,progress)*(1-smoothstep(0.72,1.0,progress))
	var burst := clampf((progress-0.43)/0.57,0,1)
	var charge := smoothstep(0,0.42,progress)
	# Keep the HUD and hand bright. Only dim the battlefield.
	draw_rect(Rect2(0,55,640,229),Color("#100d29",0.24*alpha))
	for i in points.size():
		var center := points[i]
		draw_set_transform(center)
		var radius := 10+charge*8+burst*5
		var glow := Color(tint,alpha)
		for j in 3:
			draw_circle(Vector2.ZERO,radius+j*4,Color(tint,alpha*(0.11-j*0.03)))
		for j in 6:
			var angle := progress*2.1+j*PI/3
			draw_arc(Vector2.ZERO,radius,angle,angle+0.72,6,glow,1)
			var rune := Vector2.RIGHT.rotated(angle+0.88)*radius
			diamond(roundi(rune.x),roundi(rune.y),2,2,glow)
		match active.effect:
			Effect.FIRE:
				fireball(center,burst,alpha)
			Effect.RAIN:
				volley(i,alpha)
			Effect.HEAL,Effect.FIELD_AID:
				blessing(center,active.effect == Effect.HEAL,alpha,glow)
			Effect.FROST,Effect.SHATTER:
				crystals(active.effect == Effect.SHATTER,burst,glow)
			Effect.THUNDER:
				lightning(i,glow)
			Effect.HOLY_SHIELD:
				draw_set_transform(center,0,Vector2.ONE*(0.7+charge*1.14+sin(burst*PI)*0.2))
				draw_ward(glow)
				draw_set_transform(center)
				draw_arc(Vector2.ZERO,radius-2,0,TAU,24,Color("#fff6ba",alpha),1)
			Effect.WIND:
				for j in 4:
					var a := progress*TAU*1.6+j*1.8
					var y := 12-j*7
					draw_set_transform(center+Vector2(0,y),0,Vector2(1,0.38))
					draw_arc(Vector2.ZERO,11+j*3,a,a+3.7,22,glow,4)
					draw_arc(Vector2.ZERO,11+j*3,a+2,a+3.7,12,Color(Color.WHITE,alpha),2)
				draw_set_transform(center)
		if burst > 0:
			sparks(burst,tint)
	draw_set_transform(Vector2.ZERO)

func sparks(t:float,tint:Color) -> void:
	for i in 16:
		var dir := Vector2.RIGHT.rotated(i*2.4)
		var p := (dir*(7+(1-pow(1-t,2))*(10+i%5*3))+Vector2.DOWN*t*t*6).round()
		var color := Color(tint.lerp(Color.WHITE,0.3+i%3*0.3),1-t)
		if i%3==0:
			diamond(int(p.x),int(p.y),2,3,color)
		else:
			draw_rect(Rect2(p,Vector2(2,2)),color)

func fireball(center:Vector2,t:float,alpha:float) -> void:
	var dir := Vector2(-0.73 if center.x>320 else 0.73,-1)
	var head := dir*maxf(0,1-progress/0.43)*61
	if t < 0.28:
		for i in range(15,-1,-1):
			var p := head+dir*i*2.1+Vector2.RIGHT*sin(i*2+progress*22)*2
			var size := maxi(1,roundi((10-i*0.57)*(1-t*3)))
			diamond(roundi(p.x),roundi(p.y),size,size,Color(Color("#ffdc50").lerp(Color("#fa332b"),i/9.0),alpha))
		diamond(roundi(head.x),roundi(head.y),6,7,Color("#fffac6",alpha))
	if t <= 0:
		return
	var flash := sin(pow(t,0.55)*PI)
	draw_circle(Vector2.ZERO,24*flash,Color("#ff451f",flash*0.38))
	for i in 11:
		var x := roundi((i-5)*3*flash)
		var h := roundi(flash*(24-absf(x)+sin(i*7+progress*31)*6))
		var y := 10-roundi(t*13)-h/2
		diamond(x,y,6,h/2+3,Color("#ed3423",alpha))
		diamond(x,y+2,4,h/2,Color("#ff9227",alpha))
		diamond(x,y+5,3,h/3,Color("#fff273",alpha))
	for j in 5:
		var height := roundi((6+4*sin(j*13+t*14))*flash)
		diamond(j*4-8,5-height/2,4,maxi(1,height),Color("#fffcc0",alpha*flash))

func volley(index:int,alpha:float) -> void:
	for j in 6:
		var f := clampf((progress-0.052*j-index*0.035)*2.25,0,1)
		if f <= 0:
			continue
		var p := Vector2(j*6-15,(j*7)%17-7)+Vector2(19,-75)*(1-f)
		var glow := Color("#ffe18d",alpha)
		if f < 1:
			draw_line(p,p+Vector2(6,-24),Color("#ffaa45",0.35*alpha),3)
		else:
			draw_line(p+Vector2(-4,-2),p+Vector2(4,2),Color("#34182b",alpha),2)
		arrow(p,glow)
		draw_line(p+Vector2(3,-11),p+Vector2(4,-16),Color(Color.WHITE,alpha),3)

func blessing(center:Vector2,single:bool,alpha:float,glow:Color) -> void:
	for i in 5:
		var x := i*8-16
		var y := roundi(14-fmod(progress*44+i*13,40))
		draw_rect(Rect2(x-2,-35,5,47),Color(glow,alpha*0.13))
		cross_at(Vector2(x,y),glow,3)
	draw_set_transform(center,0,Vector2(1,0.36))
	draw_arc(Vector2(0,22),17,0,TAU,32,glow,2)
	draw_set_transform(center)
	var p := Vector2(0,-8*progress)
	cross_at(p,glow,11 if single else 9)
	cross_at(p,Color("#fffee2",alpha),7 if single else 5)

func crystals(shatter:bool,t:float,glow:Color) -> void:
	var scale_y := smoothstep(0.08,0.48,progress)
	if scale_y < 0.01:
		return
	for i in 7:
		var x := i*5-15
		var offset := Vector2(x,12)
		if shatter:
			offset += Vector2(x*1.2,-25+i%3*10)*t
		var h := (32-absf(x)+i%2*4)*scale_y
		var top := offset+Vector2(x*0.4,-h)
		var mid := top.lerp(offset,0.33)
		var left := mid+Vector2(-5,1)
		var right := mid+Vector2(5,-1)
		draw_colored_polygon([top,left,offset],Color("#4999e9",glow.a))
		draw_colored_polygon([top,right,offset],glow)
		draw_line(top,left,Color(Color.WHITE,glow.a),1.5)
		draw_line(top,offset,Color("#e1ffff",glow.a),1)
	if not shatter:
		snowflake(12*scale_y,Color(Color.WHITE,glow.a))
	else:
		ice_shards(1+2*t,Color(Color.WHITE,glow.a))

func lightning(index:int,glow:Color) -> void:
	var frame := int(progress*16)+index*11
	var power := smoothstep(0.05,0.31,progress)*(1-smoothstep(0.62,0.89,progress))
	var path := PackedVector2Array([Vector2.ZERO])
	var steps := 10
	for other in points:
		if other.x == points[index].x and other.y < points[index].y:
			steps = 7
	for j in range(1,steps):
		var dx := roundi(7*sin(j*17+frame*57)+3*cos(j*45+frame))
		var p := Vector2(dx if j != 6 else 0, -j*7)
		path.append(p)
		if j%3==1:
			draw_polyline([p,p+Vector2(-10,6),p+Vector2(-7,9),p+Vector2(-16,13)],Color(glow,power),1)
	draw_polyline(path,Color(glow,power*0.3),9)
	draw_polyline(path,Color(glow,power),4)
	draw_polyline(path,Color(Color.WHITE,power),1.4)
	var flash := power*(0.47+0.28*sin(progress*36))
	diamond(0,0,11,3,Color("#fff5ff",flash))
	diamond(0,0,4,12,Color("#fff5ff",flash))

func draw_emblem(effect: int) -> void:
	var tint: Color = Spell.TINTS[effect]
	draw_circle(Vector2.ZERO,12,Color("#120f28"))
	draw_arc(Vector2.ZERO,11,0,TAU,8,tint,1)
	match effect:
		Effect.FIRE:
			draw_colored_polygon([Vector2(-7,1),Vector2(-5,-6),Vector2(-3,-2),Vector2(1,-10),Vector2(7,0),Vector2(5,6),Vector2(0,8),Vector2(-5,6)],Color("#ff592c"))
			draw_colored_polygon([Vector2(-4,4),Vector2(1,-4),Vector2(4,4),Vector2(0,7)],Color("#ffe177"))
		Effect.RAIN:
			for x in [-5,0,5]:
				arrow(Vector2(x-1,6 if x else 9),tint)
		Effect.HEAL:
			cross_at(Vector2.ZERO,tint,7)
			cross_at(Vector2.ZERO,Color("#efffce"),4)
		Effect.FROST:
			snowflake(9,tint)
		Effect.THUNDER:
			bolt(Vector2.ZERO, 1.0, tint)
		Effect.FIELD_AID:
			draw_arc(Vector2.ZERO,7,0,TAU,12,tint,1)
			cross_at(Vector2.ZERO,tint,4)
		Effect.HOLY_SHIELD:
			draw_ward(tint)
		Effect.WIND:
			for i in 3:
				draw_arc(Vector2(i*2-4,i*4-8),7,0.1,2.8,10,tint,1.5)
		Effect.SHATTER:
			ice_shards(1.0,tint)

func draw_ward(tint: Color) -> void:
	var edge := PackedVector2Array([Vector2(0,-8),Vector2(7,-5),Vector2(6,3),Vector2(0,9),Vector2(-6,3),Vector2(-7,-5),Vector2(0,-8)])
	draw_colored_polygon(edge,Color("#695239",tint.a))
	draw_polyline(edge,tint,1.5)
	cross_at(Vector2.ZERO,tint,4)


func bolt(point: Vector2, size: float, tint: Color) -> void:
	draw_polyline([point+Vector2(2,-9)*size, point+Vector2(-4,0)*size,
		point+Vector2(4,-1)*size, point+Vector2(-2,9)*size], tint, 2)

func ice_shards(size: float, tint: Color) -> void:
	for i in 3:
		var dir := Vector2.UP.rotated(i*TAU/3)
		draw_colored_polygon([dir*10*size, dir.rotated(0.7)*6*size,
			dir*2*size, dir.rotated(-0.7)*6*size], tint)

func arrow(p: Vector2, tint: Color) -> void:
	draw_line(p+Vector2(3,-12),p,tint,1.5)
	draw_line(p,p+Vector2(-2,-4),tint,1.5)
	draw_line(p,p+Vector2(4,-3),tint,1.5)

func cross_at(p: Vector2, tint: Color, size: float) -> void:
	draw_rect(Rect2(p-Vector2(size,size/3),Vector2(size*2,size*2/3)),tint)
	draw_rect(Rect2(p-Vector2(size/3,size),Vector2(size*2/3,size*2)),tint)

func snowflake(size: float, tint: Color) -> void:
	for i in 6:
		var dir := Vector2.UP.rotated(i*PI/3)
		draw_line(Vector2.ZERO,dir*size,tint,1.5)
		for angle in [-0.85,0.85]:
			draw_line(dir*size*0.55,dir*size*0.55 + dir.rotated(angle)*size*0.36,tint,1)
