extends Button

const INK := Color("#0c0d21")
const GILT := Color("#ffe1a0")

var accent := Color("#b78d56")
var primary := false
var hero := false
var choice := false
var sheen := 1.0
var sweep: Tween
var lowered := false
var host_button: Button
var panel := false:
	set(value):
		panel = value
		if panel:
			mouse_filter = Control.MOUSE_FILTER_IGNORE
			focus_mode = FOCUS_NONE
		queue_redraw()


func _ready() -> void:
	flat = true
	for state in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	if host_button:
		# The HUD owns an ordinary Button. Mirror all its visual states, including disabled.
		host_button.draw.connect(queue_redraw)
	elif not panel:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button_down.connect(_press.bind(true))
		button_up.connect(_press.bind(false))
	if not panel:
		var source := host_button if host_button else self
		source.mouse_entered.connect(_shine)
		source.focus_entered.connect(_shine)


func _press(active: bool) -> void:
	if lowered == active or panel:
		return
	lowered = active
	# Leave the hit box fixed while the face and its lettering travel together.
	for item in get_children():
		if item is Label or item is Node2D:
			item.position.y += 2 if active else -2


func _shine() -> void:
	var source := host_button if host_button else self
	if panel or choice or source.disabled or size.x < 78 or size.y < 40:
		return
	if sweep:
		sweep.kill()
	sweep = create_tween().set_ignore_time_scale(true)
	sweep.tween_method(_advance_sheen,0.0,1.0,0.45)


func _advance_sheen(t: float) -> void:
	sheen = t
	queue_redraw()


func _panel(rect: Rect2) -> void:
	var w := rect.size.x
	var h := rect.size.y
	if h <= 80:
		# Compact rows use an edge stripe instead of a frame around every entry.
		_slab(rect,4,Color("#1e253e"),Color("#1e253e"))
		draw_rect(Rect2(0,7,3,h-14),accent)
		return
	_slab(Rect2(2,6,w-4,h-4),10,Color("#070817b0"),Color("#070817b0"))
	_slab(rect,11,INK,INK)
	_slab(rect.grow(-3),9,accent,accent.darkened(0.38))
	_slab(rect.grow(-5),8,Color("#151a32"),Color("#101429"))
	for x in [14,w-14]:
		for y in [5,h-6]:
			var dx := 1 if x < w/2 else -1
			draw_rect(Rect2(x,y,dx*28,1).abs(),accent.lightened(0.3))


# A cut-corner plate with separate lit and shaded facets, drawn on whole pixels.
func _slab(rect: Rect2, cut: int, top: Color, bottom: Color) -> void:
	var l := rect.position.x
	var r := rect.end.x
	var t := rect.position.y
	var b := rect.end.y
	var points := PackedVector2Array([Vector2(l+cut,t),Vector2(r-cut,t),Vector2(r,t+cut),Vector2(r,b-cut),
		Vector2(r-cut,b),Vector2(l+cut,b),Vector2(l,b-cut),Vector2(l,t+cut)])
	var upper := top.lerp(bottom,cut/rect.size.y)
	var lower := bottom.lerp(top,cut/rect.size.y)
	draw_polygon(points,PackedColorArray([top,top,upper,lower,bottom,bottom,lower,upper]))


func _bar(x: int,y: int,w: int,h: int,tint: Color) -> void:
	draw_rect(Rect2(x,y,w,h),tint)


func _crystal(x: int, y: int, r: int, tint: Color) -> void:
	var diamond := PackedVector2Array([Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r),Vector2(x-r,y)])
	draw_polygon(diamond,PackedColorArray([tint.lightened(0.65),tint,tint.darkened(0.64),tint.darkened(0.15)]))
	_bar(x-1,y-r+2,2,2,Color("#fff8d5"))


func _mounts(rect: Rect2) -> void:
	var cy := int(rect.size.y)/2
	for side in 2:
		var start := Vector2(rect.position.x if side==0 else rect.end.x,rect.position.y)
		draw_set_transform(start,0,Vector2(1-2*side,1))
		var gem := Color("#57daff") if side==0 else Color("#ff5640")
		_bar(37,cy-1,29,2,Color("#a15e2e"))
		_bar(37,cy,29,1,Color("#fff3bd"))
		_crystal(30,cy,12,INK)
		_crystal(30,cy,10,Color("#fff0be"))
		_crystal(30,cy,8,gem)
	draw_set_transform(Vector2.ZERO)


func _glint(rect: Rect2, cut: int) -> void:
	var left := int(rect.position.x)+cut
	var right := int(rect.end.x)-cut
	var x := roundi(lerpf(left-40,right+40,sheen))
	var strength := sin(PI*sheen)
	for y in range(7,int(rect.size.y)-7,2):
		var p := x+(int(rect.size.y)/2-y)/2
		var a := maxi(left,p-12)
		var b := mini(right,p+12)
		if b>a:
			_bar(a,int(rect.position.y)+y,b-a,2,Color(1,0.94,0.74,0.13*strength))
	if x>left and x<right:
		var y := int(rect.position.y)+3
		_bar(x-14,y,28,2,Color(1,0.97,0.86,strength))
		_bar(x-1,y-3,3,8,Color(1,0.98,0.9,strength))


func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO,size.round())
	if panel:
		_panel(bounds)
		return
	var source := host_button if host_button else self
	var muted := source.disabled
	var hot := not muted and (source.is_hovered() or source.has_focus())
	var down := source.get_draw_mode() in [DRAW_PRESSED,DRAW_HOVER_PRESSED]
	var small := size.x < 78 or size.y < 40
	var rim := GILT if primary or hot else accent
	var top := Color("#3c476b")
	var base := Color("#181d37")
	if hero:
		top = Color("#ffe693")
		base = Color("#d07824")
	elif primary:
		top = Color("#b95634")
		base = Color("#60223a")
	if muted:
		rim = Color("#565771")
		top = Color("#2c304a")
		base = Color("#16182d")
	elif down:
		top = top.darkened(0.34)
		base = base.lightened(0.06)
	elif hot:
		top = top.lightened(0.15)
		base = base.lightened(0.09)
	var body := bounds.grow_individual(0,0,0,-2)
	if down:
		body.position.y += 2
	# Filters, settings and steppers sit within an existing panel.
	if choice or small:
		var active := primary or hot
		var line := rim if active else accent.lerp(Color("#393f5c"),0.68)
		if muted:
			line = rim.darkened(0.20)
		_slab(body,6,line,line.darkened(0.36))
		_slab(body.grow(-2 if active else -1),5,top.darkened(0.12),base)
		if primary:
			_bar(10,int(body.end.y)-3,int(body.size.x)-20,2,GILT)
		return
	var cut := 18 if hero else 11
	_slab(Rect2(0,2,body.size.x,body.size.y),cut,INK,INK)
	_slab(body,cut,INK,INK)
	_slab(body.grow(-2),cut-1,rim.lightened(0.35),rim.darkened(0.4))
	_slab(body.grow(-4),cut-2,INK,INK)
	_slab(body.grow(-5),cut-3,top,base)
	var x := cut+2
	var w := int(body.size.x)-2*x
	_bar(x,int(body.position.y)+5,w,2,top.lightened(0.25))
	_bar(x,int(body.end.y)-7,w,2,base.darkened(0.25))
	if hero:
		_mounts(body)
	if hot and not down and sheen < 1.0:
		_glint(body,cut)
