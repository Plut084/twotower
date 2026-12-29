extends Node2D

const CREST := preload("res://assets/textures/blue_crest.png")
const SLIDE_SECONDS := 0.62

var court
var game
@onready var camera: Camera2D = $FieldCamera
@onready var street_x: float = $Scenery.position.x
var sliding := false
var dragging := false
var drag_origin := 0.0


func activate(controller) -> void:
	court = controller
	game = court.game
	camera.enabled = true
	camera.make_current()
	move_camera(street_x if game.waiting_at_barracks else 0.0)
	set_street_view(game.waiting_at_barracks)

	var gate := hotspot(Rect2(48,265,248,208),"暂回后街",visit)
	gate.name = "WestGate"
	gate.tooltip_text = "暂回后街，保留本局进度  ←"
	var hud = game.hud
	hud.add_child(gate)
	hud.move_child(gate,0)


func can_visit() -> bool:
	return court.screen == "battle" and game.can_input() and game.grabbed < 0 and game.selected < 0 and game.source == null


func visit() -> void:
	if can_visit():
		travel(true)


func set_street_view(enabled: bool) -> void:
	$Scenery.visible = enabled
	game.set_street_view(enabled)


func move_camera(x: float) -> void:
	# 镜头左上角对齐整数像素，战场坐标保持不变。
	camera.position.x = roundf(clampf(x,street_x,0.0))
	camera.force_update_scroll()


func handle_camera_input(event: InputEvent) -> bool:
	if sliding:
		return true
	if dragging:
		if event is InputEventMouseMotion:
			move_camera(drag_origin - event.position.x)
			if (event.button_mask & MOUSE_BUTTON_MASK_MIDDLE) == 0:
				snap(camera.position.x < street_x * 0.5)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE and not event.pressed:
			snap(camera.position.x < street_x * 0.5)
		elif event.is_action_pressed("ui_cancel"):
			snap(court.screen == "street")
		return true
	var in_street: bool = court.screen == "street"
	if not in_street and not can_visit():
		return false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == (KEY_RIGHT if in_street else KEY_LEFT):
			travel(not in_street)
			return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE and event.pressed:
		dragging = true
		drag_origin = camera.position.x + event.position.x
		begin_move()
		return true
	return false


func begin_move() -> void:
	court.get_tree().paused = true
	court.get_node("Menus").hide()
	set_street_view(true)


func travel(to_street: bool) -> void:
	if sliding or dragging or court.screen != ("battle" if to_street else "street"):
		return
	snap(to_street)


func pan_to(to_street: bool) -> void:
	if not dragging:
		begin_move()
	dragging = false
	sliding = true
	# 点击、按键或松开拖动确定目的地时就换曲，镜头抵达时不重复触发。
	court.switch_music(court.street_music if to_street else court.battle_music)
	if to_street != (court.screen == "street"):
		var sound: AudioStreamPlayer = court.get_node("ToStreet" if to_street else "ToBattle")
		if sound.stream:
			sound.play()
	var target := street_x if to_street else 0.0
	var distance := absf(target - camera.position.x)
	if distance > 0:
		var pan := camera.create_tween().set_ignore_time_scale(true)
		pan.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		pan.tween_method(move_camera,camera.position.x,target,SLIDE_SECONDS * distance / absf(street_x))
		await pan.finished
	move_camera(target)
	sliding = false
	set_street_view(to_street)


func snap(to_street: bool) -> void:
	await pan_to(to_street)
	if not to_street and game.waiting_at_barracks:
		game.reset_match()
		game.waiting_at_barracks = false
	court.show_page("street" if to_street else "battle",false)


func bar(y: int, height: int) -> void:
	var strip := ColorRect.new()
	strip.position.y = y
	strip.size = Vector2(1280,height)
	strip.color = Color("#101127f5")
	court.page.add_child(strip)
	var rule := ColorRect.new()
	rule.size = Vector2(1280,2)
	rule.position.y = height-2 if y == 0 else 0
	rule.color = Color("#947257")
	strip.add_child(rule)


func hotspot(area: Rect2, title: String, callback: Callable, kind := ButtonAudio.Kind.HOTSPOT) -> Button:
	var hit := Button.new()
	ButtonAudio.set_kind(hit,kind)
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.position = area.position
	hit.size = area.size
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.accessibility_name = title
	for state in ["normal","pressed","hover","hover_pressed"]:
		hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	hit.pressed.connect(callback)
	return hit


func landmark(title: String, area: Rect2, callback: Callable, primary: bool, kind := ButtonAudio.Kind.HOTSPOT) -> void:
	var plaque = court.button(title,Rect2(area.get_center().x-84,511,168,52),callback,primary)
	var hit := hotspot(area,title,callback,kind)
	hit.mouse_entered.connect(func(): plaque.modulate = Color(1.3,1.3,1.3))
	hit.mouse_exited.connect(func(): plaque.modulate = Color.WHITE)
	court.page.add_child(hit)


func build_menu() -> void:
	var pending: bool = game.waiting_at_barracks
	bar(0,78)
	bar(603,117)
	var crest := Sprite2D.new()
	crest.texture = CREST
	crest.position = Vector2(55,39)
	crest.scale = Vector2(2,2)
	court.page.add_child(crest)
	court.label(court.page,"蓝堡后街",Rect2(91,12,136,54),27,court.GOLD)
	court.label(court.page,"按住鼠标中键拖动镜头",Rect2(252,14,300,49),16,court.MUTED,HORIZONTAL_ALIGNMENT_LEFT)
	court.button("卡牌一览",Rect2(872,14,154,49),court.show_page.bind("cards"),false,18)
	court.button("主菜单  Esc" if pending else "返回战场  Esc",Rect2(1044,14,202,49),court.back,false,18)
	var sign = court.frame(Rect2(52,513,140,48),Color("#776787"))
	court.label(sign,"商店",Rect2(0,0,140,48),18,court.MUTED)
	landmark("演武场",Rect2(250,266,188,210),court.show_page.bind("drill_ground"),false)
	landmark("秘法塔",Rect2(476,214,160,262),court.show_page.bind("arcane_tower"),false)
	landmark("兵营 · 备战",Rect2(684,266,188,210),court._card_catalog.open_prepare,true,ButtonAudio.Kind.BARRACKS)
	landmark("前往战场" if pending else "继续对战",Rect2(975,162,250,319),travel.bind(false),false)
	court.label(court.page,"出战卡组",Rect2(30,632,143,52),24,court.GOLD)
	court.label(court.page,"士兵  %d    ·    法术  %d" % [court.rules.SOLDIERS,court.rules.SPELLS],Rect2(179,632,224,52),19,court.PAPER)
	var hint := "点击兵营调整卡组，点击蓝堡出战" if pending else "对战已暂停，备战调整将于下一局生效"
	court.label(court.page,hint,Rect2(420,632,456,52),18,court.MUTED)
	court.button("开始对战   →" if pending else "继续对战   →",Rect2(997,630,244,60),travel.bind(false),true,21)
