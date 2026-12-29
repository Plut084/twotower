extends "res://scripts/presentation/pixel_art.gd"

signal impacted
signal completed

const Spell = preload("res://scripts/cards/spell.gd")
const Icons = preload("res://scripts/presentation/effect_icons.gd")
const Emblem = preload("res://scripts/presentation/hud/order_emblem.gd")
const Effect = Spell.Effect
const EMBLEMS := {
	Effect.FIRE:"fire", Effect.RAIN:"volley", Effect.HEAL:"heal",
	Effect.FROST:"frost", Effect.THUNDER:"bolt", Effect.HOLY_SHIELD:"ward"
}
# Large card portraits keep the silhouette of their corresponding status icon.
# Distinguish an area heal, lateral wind and splintering ice from their effects.
const SPELL_ART := {
	Effect.FIELD_AID: "..y/..h..........h/.yhy..llll..yhy/..y...lphm...y/......lphm/...lllphhplll/...phhhhhhhhl/...lppphhpplm/...mmmphhmmmm/pm....lphm....lm/lpm...lphm...plm/.llm..mmmd..plm/..mlmm....mlmm/...dmllmmlmmd/.....dmmmmd",
	Effect.SHATTER: ".......p/......phl/..p..phlmd...h/.phl..plmd/..md..plmd...l/......lmd..pll/..l....d..phmd/.phl.....plmd/.plmd..h..md/..lmd.hph....m/p..dm..l..lp/....d....plmd/......pl..lmd/.....phmd..d/.....lmd/......m",
	Effect.WIND: "........pppl/.......pl..lm/.......l...pl/..p.......plm/..lpppppppld/....mmmmm....p/.............ll/pppppppppppppml/.llllllllmmmmd/....ddddd/..ppppppllm/....mm...pl/.......l.pl/.......pllm/........md"
}
static var _portraits := {}
const IMPACT := 0.46
const FIELD_TOP := 108.0
var icon := -1
var preview: Array = []
var preview_tint := Color.WHITE
var points: Array[Vector2] = []
var recipients: Array[int] = []
var wind_offset := Vector2.ZERO
var active: Spell
var progress := 0.0
var sequence: Tween
var caster := Vector2.ZERO
@export_range(0.4, 2.0, 0.05) var cast_seconds := 1.05


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST


func play(spell: Spell, cells: Array, team := 0, landing = null, priest = null) -> void:
	if sequence and sequence.is_valid():
		sequence.kill()
	z_index = 1
	active = spell
	progress = 0.0
	points.clear()
	recipients.clear()
	for slot in cells:
		# 群疗保留整块选区，治疗光点只落在能恢复生命的友军上。
		if not spell.heals() or spell.accepts(slot, team):
			recipients.append(points.size())
		points.append(to_local(slot.to_global(Vector2(22, 17))))
	wind_offset = to_local(landing.to_global(Vector2(22, 17))) - points[0] if landing else Vector2.ZERO
	caster = Vector2.ZERO
	if priest:
		caster = to_local(priest.to_global(Vector2(0, -9)))
		var axis := points[0] - caster
		priest.motion.strike(axis, 0.0, false)
		caster += Vector2(18 * (signf(axis.x) if axis.x else priest.motion.facing), -8)
	sequence = create_tween()
	sequence.tween_method(set_progress, 0.0, IMPACT, cast_seconds * IMPACT)
	sequence.tween_callback(_impact.bind(cells))
	sequence.tween_method(set_progress, IMPACT, 1.0, cast_seconds * (1.0 - IMPACT))
	await sequence.finished
	active = null
	z_index = 0
	queue_redraw()
	completed.emit()


func _impact(cells: Array) -> void:
	# Area effects shake the board once, regardless of the number of targets.
	match active.effect:
		Effect.FIRE: get_parent().shake(Vector2(0.5 if points[0].x > 320 else -0.5, 1), 5.0)
		Effect.THUNDER: get_parent().shake(Vector2.DOWN, 6.0)
		Effect.SHATTER: get_parent().shake(Vector2.RIGHT, 4.0)
	for i in recipients:
		var unit = cells[i].unit
		if not unit:
			continue
		match active.effect:
			Effect.FIRE, Effect.RAIN, Effect.THUNDER, Effect.SHATTER:
				unit.motion.hit(unit.incoming(active.damage_to(unit)) == 0, Vector2(0.5 if unit.team else -0.5, 1))
			Effect.HEAL, Effect.FIELD_AID, Effect.HOLY_SHIELD:
				unit.motion.imbue(Spell.TINTS[active.effect])
			Effect.FROST:
				unit.motion.clear_for_popup()
	impacted.emit()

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
	if not active or points.is_empty() or progress <= 0 or progress >= 1:
		return
	var tint: Color = Spell.TINTS[active.effect]
	var alpha := smoothstep(0,0.11,progress)*(1-smoothstep(0.73,1.0,progress))
	var glow := Color(tint,alpha)
	var charge := minf(1.0,progress/IMPACT)
	var burst := maxf(0.0,(progress-IMPACT)/(1.0-IMPACT))
	draw_rect(Rect2(0,55,640,229),Color("#100d29",0.19*alpha))
	if caster != Vector2.ZERO and progress < IMPACT:
		for j in 8:
			var u := clampf((charge - 0.31) * 1.55 - 0.035 * j, 0, 1)
			var p := caster.lerp(points[0],u) + Vector2.UP * 10 * sin(PI * u)
			draw_circle(p.round(), 5 - 0.5 * j, Color(glow, alpha * (0.85 - j * 0.1)))
			if j == 0:
				star(p,6,Color(Color.WHITE,alpha))
	# Range attacks share a single source or border across all affected tiles.
	var bounds := Rect2(points[0],Vector2.ZERO)
	for p in points:
		bounds = bounds.expand(p)
	if active.effect == Effect.THUNDER:
		storm(bounds,glow,charge,burst)
	elif active.effect == Effect.FIELD_AID:
		aid_field(bounds.grow_individual(21,17,21,17),glow,burst)
	for i in points.size():
		var center := points[i]
		draw_set_transform(center)
		match active.effect:
			Effect.FIRE:
				fireball(center,glow,charge,burst)
			Effect.RAIN:
				volley(i,glow)
			Effect.HEAL:
				blessing(glow,charge,burst,true)
			Effect.FIELD_AID:
				if i in recipients:
					blessing(glow,charge,burst,false)
			Effect.FROST:
				freeze(center,glow,charge,burst)
			Effect.SHATTER:
				shatter(center,glow,charge,burst)
			Effect.THUNDER:
				if progress >= IMPACT:
					star(Vector2.ZERO,13*(1-burst),glow)
					splinters(7,burst,glow)
			Effect.HOLY_SHIELD:
				ward(center,glow,charge,burst)
			Effect.WIND:
				gust(center,glow,charge,burst)
	draw_set_transform(Vector2.ZERO)


func halo(p: Vector2, radius: float, tint: Color) -> void:
	for i in 3:
		draw_circle(p,radius*(1.0-i*0.24),Color(tint,tint.a*(0.09+i*0.04)))


func star(p: Vector2, size: float, tint: Color) -> void:
	if size < 1:
		return
	var x := roundi(p.x)
	var y := roundi(p.y)
	var w := maxi(1,roundi(size*0.22))
	diamond(x,y,w,roundi(size),tint)
	diamond(x,y,roundi(size),w,tint)
	diamond(x,y,w,w+1,Color(Color.WHITE,tint.a))


func splinters(count: int, t: float, tint: Color) -> void:
	for j in count:
		var ray := Vector2.RIGHT.rotated(j*2.4)
		var p := ray*(6+(15+j%4*4)*t*(2-t)) + Vector2.DOWN*t*t*6
		var shade := tint.lerp(Color(Color.WHITE,tint.a),0.23*(j%4))
		draw_line(p.round(),(p+ray*(7-6*t)).round(),shade,1+j%2)


func fireball(center: Vector2, glow: Color, charge: float, t: float) -> void:
	var heat := Color("#ff4b22",glow.a)
	var core := Color("#fff9be",glow.a)
	if progress < IMPACT:
		# Sample the same accelerating arc for the head and the tapered trail.
		var start := Vector2(-74 if center.x>320 else 74,-minf(60,center.y-FIELD_TOP-20))
		var r := 5+14*(1-charge)
		for side in [-1,1]:
			draw_polyline([Vector2(side*r,-4),Vector2(side*(r-4),0),Vector2(side*r,4)],glow,2)
		var head := start*(1-charge*charge) + Vector2.UP*6*sin(charge*PI)
		var normal := start.normalized().orthogonal()
		halo(head,22,heat)
		for j in range(11,0,-1):
			var u := maxf(0,charge-j*0.032)
			var p := start*(1-u*u) + Vector2.UP*6*sin(u*PI)
			var drift := sin(j*2.1+charge*22)
			var width := 10.0 - 0.7*j
			p += normal * drift * j * 0.32
			draw_circle(p.round(),width,Color(heat,glow.a*(1-0.053*j)))
			draw_circle((p+normal*drift*2).round(),width*0.68,Color("#ffb429",glow.a))
			var spark := p + normal * (8 + j*0.64) * (1 if j%2 else -1)
			diamond(roundi(spark.x),roundi(spark.y),1,1+j%2,core)
		draw_circle(head.round(),10,heat)
		draw_circle(head.round(),8,Color("#ffb429",glow.a))
		draw_circle((head-start.normalized()*2).round(),5,core)
		star(head,7,core)
		return
	var flash := 1-smoothstep(0,0.34,t)
	halo(Vector2.ZERO,32,Color(heat,glow.a*(1-t)))
	draw_set_transform(center+Vector2(0,8),0,Vector2(1,0.26))
	draw_arc(Vector2.ZERO,7+26*t*(2-t),0,TAU,24,Color(glow,glow.a*(1-t)),2)
	draw_set_transform(center)
	# The fire opens outwards, leaving the struck soldier visible in the middle.
	for i in 7:
		var x := (i-3)*(3+5*t)
		var h := (29-absf(i-3)*4+sin(i*4+t*19)*5)*(1-t)*(1-t)
		if h < 2:
			continue
		var foot := Vector2(x,10-t*16)
		var tip := foot+Vector2((i-3)*3+sin(t*24+i)*3,-h)
		var width := 7-5*t
		for c in [heat,Color("#ffae28",glow.a),core]:
			shape([foot+Vector2(-width,0),tip,foot+Vector2(width,0),foot+Vector2(0,4)],c)
			tip = tip.lerp(foot,0.35)
			width *= 0.65
	star(Vector2.ZERO,19*flash,core)
	for j in 14:
		var p := Vector2(sin(j*17)*(6+29*t),5-(25+j%5*8)*t+24*t*t)
		diamond(roundi(p.x),roundi(p.y),1,2+j%2,core if j%3 == 0 else glow)


func volley(index: int, glow: Color) -> void:
	var dir := 1 if points[0].x>320 else -1
	# Use a shallower angle on the top row, clear of the banners above the board.
	var flight := Vector2(-dir*32,-minf(66,points[index].y-FIELD_TOP-15))
	var shaft := flight.normalized()*15
	var normal := shaft.orthogonal().normalized()
	for j in 5:
		var age := progress-IMPACT-0.063*absi(j-2)-0.009*(index+j%2)
		var f := clampf(1+age/0.34,0,1)
		var mark := Vector2((j-2)*8,(j*7)%12+1)
		var p := (mark+flight*(1-f*f)).round()
		var tail := shaft
		if age < 0:
			draw_line(mark-Vector2(3,0),mark+Vector2(3,0),Color(glow,glow.a*0.7))
			if f <= 0:
				continue
			draw_line(p,p+shaft*1.3,Color(glow,glow.a*0.4),4)
		else:
			draw_line(mark-Vector2(4,0),mark+Vector2(4,0),Color(INK,glow.a),2)
			star(p,7*(1-age/0.14),glow)
			tail += normal*sin(age*80)*maxf(0,1-age*5)*2
		draw_line(p,p+tail,Color(INK,glow.a),3)
		draw_line(p,p+tail,glow,1.5)
		if age < 0:
			shape([p,p+tail*0.32-normal*2,p+tail*0.32+normal*2],Color.WHITE)
		for side in [-1,1]:
			draw_line(p+tail*0.72,p+tail+normal*side*2,Color("#fff6d5",glow.a),1.5)


func aid_field(area: Rect2, glow: Color, t: float) -> void:
	draw_rect(area,Color(glow,glow.a*0.1))
	var y := area.end.y-area.size.y*smoothstep(0.1,0.86,progress)
	draw_rect(Rect2(area.position.x,y,area.size.x,2),Color(glow,glow.a*0.48))
	for i in 4:
		var corner := area.get_center()+area.size*Vector2(-0.5+i%2,-0.5+i/2)
		var inward := (area.get_center()-corner).sign()
		var span := 10+12*sin(PI*t)
		draw_polyline([corner+Vector2(inward.x*span,0),corner,corner+Vector2(0,inward.y*span)],glow,2)
		star(corner,3,glow)


func blessing(glow: Color, charge: float, t: float, single: bool) -> void:
	var ivory := Color("#ffffd9",glow.a)
	var lift := charge*charge*9+t*9
	var p := Vector2(0,roundf(7-lift))
	var r := (10 if single else 7)*(0.4+charge*0.6)*(1-0.5*t)
	if single:
		for j in 5:
			var x := (j-2)*7
			var h := (32+6*cos(j+progress*12))*charge
			draw_rect(Rect2(x-2,10-h,5,h),Color(glow,glow.a*0.22))
			star(Vector2(x,10-h),3,ivory)
		for side in [-1,1]:
			for j in 3:
				var root := p+Vector2(side*7,j*3)
				var wing := Vector2(side*(15-3*j),-charge*10+sin(t*TAU)*4)
				shape([root,root+wing,root+Vector2(side*4,2)],ivory)
	halo(p,r*2,glow)
	cross_at(p,glow,r)
	cross_at(p,ivory,r*0.6)
	for j in 6:
		var mote := Vector2(15*sin(j*11+progress*3),11-fmod(33*progress+j*11,29))
		star(mote,2+j%2,ivory if j%2 else glow)


func freeze(center: Vector2, glow: Color, charge: float, t: float) -> void:
	var frost := Color("#e6ffff",glow.a)
	var reach := 30-15*charge
	for i in 12:
		var p := Vector2.RIGHT.rotated(i*PI/6+charge)*(reach+5*sin(13*t+i))
		star(p,2+i%3,frost)
	# Faceted ice grows from the outside in. The centre seals on impact.
	halo(Vector2.ZERO,23*charge,glow)
	for j in 7:
		var i := j-3
		var growth := smoothstep(0.6-0.14*absi(i),1.0-0.08*absi(i),charge)
		var h := growth*(31-absf(i)*5+2*(j%2))*(1-0.45*t)
		if h < 2:
			continue
		var base := Vector2(5*i,11)
		var top := base+Vector2(i*2,-h)
		var left := base.lerp(top,0.65)+Vector2(-5,1)
		var right := base.lerp(top,0.65)+Vector2(5,-1)
		shape([base,left,top],Color("#3175d4",glow.a*0.92))
		shape([base,top,right],Color(glow,glow.a*0.8))
		draw_polyline([left,top,right],frost,1.5)
		draw_line(top,base,frost)
	draw_set_transform(center+Vector2(0,roundf(-11+charge*9)),(1-charge)*PI*0.5)
	var r := 5+charge*7-5*t
	snowflake(r+2,Color("#315cb0",glow.a))
	snowflake(r,frost)
	if progress >= IMPACT:
		star(Vector2.ZERO,18*(1-smoothstep(0,0.28,t)),frost)


func shatter(center: Vector2, glow: Color, charge: float, t: float) -> void:
	var white := Color("#f0ffff",glow.a)
	var spread := t*(2-t)
	var radius := 18-5*charge
	halo(Vector2.ZERO,radius+12,glow)
	# Split one cut gemstone into spinning, independently falling facets.
	for i in 8:
		var axis := Vector2.UP.rotated(i*PI/4)
		var tip := axis*radius*Vector2(1,1.36)
		var left := axis.rotated(-PI/8)*radius*Vector2(1,1.36)*0.77
		var right := axis.rotated(PI/8)*radius*Vector2(1,1.36)*0.77
		var offset := axis*(11*(1-charge)+(19+i%3*6)*spread)
		offset.y += t*t*15
		draw_set_transform(center+offset.round(),t*(4 if i%2 else -3))
		shape([Vector2.ZERO,left,tip],Color("#597fee",glow.a*0.83))
		shape([Vector2.ZERO,tip,right],glow)
		draw_polyline([left,tip,right],white,1.5)
		draw_line(tip,tip*(1-charge),white)
	draw_set_transform(center)
	if progress < IMPACT:
		star(Vector2.ZERO,charge*7,white)
	else:
		splinters(14,spread,white)
		star(Vector2.ZERO,27*(1-smoothstep(0,0.28,t)),white)


func storm(bounds: Rect2, glow: Color, charge: float, t: float) -> void:
	var crown := Vector2(bounds.get_center().x,maxf(FIELD_TOP+12,bounds.position.y-47))
	var frame := int(progress*20)
	var power := 1-smoothstep(0.12,0.76,t)
	var echo := 1-smoothstep(0,0.17,absf(t-0.5))
	var strength := glow.a*(0.26+0.74*charge)*minf(1,power+echo*0.72)
	var white := Color("#fff6ff",strength)
	halo(crown,13,Color(glow,strength))
	for j in 5:
		var x := (j-2)*10
		var y := roundf(2*cos(j*6.9+progress*8))
		draw_circle(crown+Vector2(x,y),7+2*(j%2),Color("#452766",strength*0.88))
		draw_arc(crown+Vector2(x,y),7+2*(j%2),0.6,2.8,6,Color(glow,strength),1.5)
	star(crown,9*charge,white)
	for i in points.size():
		var start := crown
		var reach := charge*charge*charge
		# Branch down from the nearest upper target in the same column.
		for p in points:
			if is_equal_approx(p.x,points[i].x) and p.y < points[i].y:
				start = crown.lerp(p,reach)
				reach = smoothstep(0.78,1.0,charge)
				break
		if reach < 0.01:
			continue
		var end := start.lerp(points[i],reach)
		var path := PackedVector2Array([start])
		var thickness := 1+3*charge*charge+echo
		for j in range(1,8):
			var offset := sin(17*j+11*i+frame*5)*6+cos(7*j+frame)*3
			var node := (start.lerp(end,j/8.0)+Vector2(offset*charge,0)).round()
			path.append(node)
			if j == 2 or j == 5:
				var d := Vector2(-1 if offset<0 else 1,1)*charge
				draw_polyline([node,node+Vector2(8,4)*d,node+Vector2(5,7)*d,node+Vector2(15,12)*d],Color(glow,strength),1.5)
		path.append(end)
		draw_polyline(path,Color("#a45bff",strength*0.33),thickness*2.4)
		draw_polyline(path,Color(glow,strength),thickness)
		draw_polyline(path,white,thickness*0.42)
		star(end,4+charge*3,white)
		if progress >= IMPACT:
			halo(end,24,Color(glow,strength))


func ward(center: Vector2, glow: Color, charge: float, t: float) -> void:
	var ivory := Color("#fffee3",glow.a)
	var size := 0.6+charge*0.48+0.12*sin(PI*t)-0.42*t*t
	halo(Vector2.ZERO,29*size,glow)
	draw_set_transform(center+Vector2(0,8*(1-charge)),0,Vector2.ONE*size)
	var edge := PackedVector2Array([Vector2(0,-17),Vector2(15,-12),Vector2(13,6),Vector2(0,17),Vector2(-13,6),Vector2(-15,-12),Vector2(0,-17)])
	shape([edge[0],edge[1],edge[2],edge[3]],Color("#b56413",glow.a*0.48))
	shape([edge[0],edge[5],edge[4],edge[3]],Color("#fff3b1",glow.a*0.34))
	draw_polyline(edge,Color("#713919",glow.a),4)
	draw_polyline(edge,glow,2)
	for i in 6:
		draw_line(edge[i]*0.83,edge[i+1]*0.83,ivory)
		star(edge[i],3,ivory)
	var gem := Vector2(0,-1)
	cross_at(gem,glow,8)
	cross_at(gem,ivory,5)
	for side in [-1,1]:
		for i in 3:
			var root := Vector2(side*14,i*5-5)
			var wing := Vector2(side*(15-i*3),-10)*charge
			draw_line(root,root+wing,glow,3)
			draw_line(root,root+wing,ivory)
	if progress >= IMPACT:
		star(gem,20*(1-smoothstep(0,0.35,t)),ivory)
		star(Vector2(-14+28*t,-11),6,ivory)


func gust(center: Vector2, glow: Color, charge: float, t: float) -> void:
	var white := Color("#edfff8",glow.a)
	var sweep := smoothstep(0,0.85,t)
	var focus := center+wind_offset*sweep
	if not wind_offset.is_zero_approx():
		var dir := wind_offset.normalized()
		for i in 2:
			var v := dir*(12+i*8+5*sin(progress*14))
			draw_polyline([v+Vector2(-7,0),v+dir*5,v+Vector2(7,0)],white,2)
		for side in [-1,1]:
			var head := wind_offset*sweep+Vector2(side*14,0)
			var tail := head-wind_offset*(0.6*sin(PI*sweep))
			draw_line(head,tail,Color(glow,glow.a*0.55),2)
	for j in 4:
		var a := progress*TAU*1.85+j*1.8
		var y := 10-j*7
		var radius := (10+j*3)*(0.68+0.32*charge)
		var ring := focus+Vector2(sin(a)*4,y)
		draw_set_transform(ring,0,Vector2(1,0.36))
		draw_arc(Vector2.ZERO,radius,a,a+3.7,22,glow,4)
		draw_arc(Vector2.ZERO,radius,a+2,a+3.7,12,white,2)
		draw_set_transform(ring)
		for i in 3:
			var p := Vector2.RIGHT.rotated(a+4+i)*Vector2(radius+3,6)
			diamond(roundi(p.x),roundi(p.y),3,1,white if i == 0 else glow)


func draw_emblem(effect: int) -> void:
	if not _portraits.has(effect):
		if EMBLEMS.has(effect):
			var source: Array = Icons.ICONS[EMBLEMS[effect]]
			_portraits[effect] = Emblem.pixel_texture(source[2],source[1])
		else:
			_portraits[effect] = Emblem.pixel_texture(SPELL_ART[effect],Spell.TINTS[effect])
	var emblem: Texture2D = _portraits[effect]
	var bounds := emblem.get_size()
	bounds *= 22.0 / maxf(bounds.x,bounds.y)
	draw_texture_rect(emblem,Rect2(-bounds*0.5,bounds),false)


func cross_at(p: Vector2, tint: Color, size: float) -> void:
	draw_rect(Rect2(p-Vector2(size,size/3),Vector2(size*2,size*2/3)),tint)
	draw_rect(Rect2(p-Vector2(size/3,size),Vector2(size*2/3,size*2)),tint)

func snowflake(size: float, tint: Color) -> void:
	for i in 6:
		var dir := Vector2.UP.rotated(i*PI/3)
		draw_line(Vector2.ZERO,dir*size,tint,1.5)
		for angle in [-0.85,0.85]:
			draw_line(dir*size*0.55,dir*size*0.55 + dir.rotated(angle)*size*0.36,tint,1)
