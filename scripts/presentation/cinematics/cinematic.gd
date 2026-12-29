extends "res://scripts/presentation/pixel_art.gd"

signal finished

enum Shot { OPENING, VICTORY, DEFEAT }
const BridgeScene = preload("res://scripts/presentation/cinematics/bridge_scene.gd")
const Mark = preload("res://scripts/presentation/cinematics/title_mark.gd")
const NIGHT := Color("#0b0b1c")
const SUN := Color("#ffdf83")
const TITLE_TIME := 2.52
const MENU_FADE := 0.83
const ENDING_LENGTH := 2.1
var mark := Mark.new()
var scene: BridgeScene
var shot := Shot.OPENING
var fallen_team := 1
var elapsed := 0.0
var playing := false
var menu_fade_start := -1.0
var waiting_for_start: bool:
	get: return playing and shot == Shot.OPENING and elapsed >= TITLE_TIME and menu_fade_start < 0
var report: Control
var hint_font := SystemFont.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hint_font.font_names = PackedStringArray(["Microsoft YaHei UI","Noto Sans CJK SC","sans-serif"])
	add_child(mark)
	set_process(false)
	set_process_input(false)


func play(which: Shot, fallen := 1) -> void:
	shot = which
	fallen_team = fallen
	elapsed = 0
	menu_fade_start = -1.0
	playing = true
	if scene:
		scene.free()
	scene = BridgeScene.new()
	add_child(scene)
	mark.silver = shot == Shot.DEFEAT
	if shot == Shot.OPENING:
		scene.opening()
	else:
		var lost := shot == Shot.DEFEAT
		scene.ending(fallen if lost else 1-fallen,lost)
		mark.text = "胜利" if shot == Shot.VICTORY else "失败"
		mark.subtitle = "VICTORY" if shot == Shot.VICTORY else "DEFEAT"
		mark.position = Vector2(238,228)
		report.hide()
	mark.queue_redraw()
	set_process(true)
	set_process_input(true)
	_update_shot()


func _input(event: InputEvent) -> void:
	if not playing or not is_visible_in_tree():
		return
	if event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		if not event.is_pressed() or event.is_echo():
			return
		var click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
		if shot == Shot.OPENING:
			if menu_fade_start >= 0 or (event is InputEventMouseButton and not click):
				return
			if waiting_for_start:
				menu_fade_start = elapsed
			else:
				elapsed = TITLE_TIME
			_update_shot()
		elif click or event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
			_finish()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		set_process(false)
		set_process_input(false)
		return
	var frame := int(elapsed*30)
	elapsed += delta
	if shot == Shot.OPENING and menu_fade_start >= 0 and elapsed >= menu_fade_start + MENU_FADE:
		_finish()
	elif shot != Shot.OPENING and playing and elapsed >= ENDING_LENGTH:
		_finish()
	elif (playing and not waiting_for_start) or frame != int(elapsed*30):
		_update_shot()


func _finish() -> void:
	playing = false
	set_process_input(false)
	if shot == Shot.OPENING:
		set_process(false)
		hide()
	else:
		elapsed = ENDING_LENGTH
		_update_shot()
	finished.emit()


func _update_shot() -> void:
	if shot == Shot.OPENING:
		var dissolve := smoothstep(0.0,MENU_FADE,elapsed-menu_fade_start) if menu_fade_start >= 0 else 0.0
		scene.advance(elapsed,dissolve)
		self_modulate.a = 1.0-dissolve
		mark.position = Vector2(640,159).lerp(Mark.HOME,dissolve).round()
		mark.reveal = smoothstep(0.93,1.81,elapsed)
	else:
		scene.visible = elapsed >= 0.73
		if scene.visible:
			scene.salute(elapsed-0.73)
		mark.reveal = smoothstep(1.05,1.76,elapsed)
		var entry := smoothstep(1.67,ENDING_LENGTH,elapsed)
		report.visible = entry > 0.0
		report.position.y = 346+roundf(18*(1.0-entry))
		report.modulate.a = entry
	mark.modulate.a = smoothstep(0.0,0.26,mark.reveal)
	queue_redraw()


func _draw() -> void:
	if shot == Shot.OPENING:
		var light := smoothstep(0.0,0.48,elapsed)
		block(0,0,1280,720,Color(NIGHT,1.0-light))
		_particles(56)
		_clash()
		var bar := 42+roundi(317*(1.0-smoothstep(0.0,0.62,elapsed)))
		for y in [0,720-bar]:
			block(0,y,1280,bar,NIGHT)
		for y in [bar,718-bar]:
			block(0,y,1280,2,GOLD)
	else:
		if elapsed < 0.73:
			_last_strike()
			return
		var light := smoothstep(0.73,1.05,elapsed)
		block(0,0,1280,720,Color(Color.BLACK,1.0-light))
		if shot == Shot.VICTORY:
			_glint(701,237,light*(0.75+0.25*sin(elapsed*2)))
			_salute_sparks()
			_particles(64)
		else:
			_rain()
		var dark := Color(NIGHT,0.88)
		var clear := Color(NIGHT,0)
		block(0,0,310,720,dark)
		draw_polygon(PackedVector2Array([Vector2(310,0),Vector2(620,0),Vector2(540,720),Vector2(310,720)]),
			PackedColorArray([dark,clear,clear,dark]))
	if waiting_for_start:
		_start_prompt()
	elif playing and menu_fade_start < 0:
		var hint := "点击或按 Esc 跳过"
		draw_string_outline(hint_font,Vector2(1012,704),hint,HORIZONTAL_ALIGNMENT_RIGHT,235,15,4,NIGHT)
		draw_string(hint_font,Vector2(1012,704),hint,HORIZONTAL_ALIGNMENT_RIGHT,235,15,Color("#efdfc9"))


func _start_prompt() -> void:
	var pulse := 0.5+0.5*cos((elapsed-TITLE_TIME)*PI)
	var light := SUN.lerp(Color("#fff9de"),pulse)
	var text := "按下任意键开始"
	var baseline := Vector2(440,596)
	draw_string_outline(hint_font,baseline,text,HORIZONTAL_ALIGNMENT_CENTER,400,26,9,NIGHT)
	draw_string(hint_font,baseline,text,HORIZONTAL_ALIGNMENT_CENTER,400,26,light)
	for side in [-1,1]:
		draw_set_transform(Vector2(640,586),0,Vector2(side,1))
		block(116,-2,70,5,NIGHT)
		block(116,-1,68,2,GOLD)
		diamond(114,0,11,11,NIGHT)
		diamond(114,0,7,7,light)
		diamond(114,0,3,3,INK)
	draw_set_transform(Vector2.ZERO)


func _last_strike() -> void:
	# The camera stays on the actual battlefield until the last pieces of masonry fall.
	var t := smoothstep(0.0,0.22,elapsed)
	var blackout := smoothstep(0.48,0.73,elapsed)
	var shadow := Color(NIGHT,0.87*t)
	var clear := Color(NIGHT,0)
	draw_set_transform(Vector2(1280*(1-fallen_team),0),0,Vector2(2*fallen_team-1,1))
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(1060,0),Vector2(1060,720),Vector2(0,720)]),
		PackedColorArray([shadow,clear,clear,shadow]))
	draw_set_transform(Vector2.ZERO)
	var edge := roundi(144*t)
	block(0,0,1280,edge,NIGHT)
	block(0,720-edge,1280,edge,NIGHT)
	block(0,0,1280,720,Color(Color.BLACK,blackout))


func _glint(x: int, y: int, strength: float) -> void:
	if strength < 0.04:
		return
	for i in 5:
		draw_circle(Vector2(x,y),(12+i*10)*strength,Color(SUN,0.09*strength))
	diamond(x,y,roundi(76*strength),3,Color(SUN,strength))
	diamond(x,y,3,roundi(44*strength),Color(SUN,strength))
	diamond(x,y,roundi(26*strength),2,Color.WHITE)
	diamond(x,y,2,roundi(18*strength),Color.WHITE)


func _clash() -> void:
	var t := (elapsed-1.23)/0.62
	if t <= 0 or t >= 1:
		return
	_glint(640,436,2.3*smoothstep(0.0,0.12,t)*(1-smoothstep(0.18,0.65,t)))
	for i in 28:
		var v := Vector2.from_angle(i*2.4)*(56+i*53%122)
		var p := Vector2(640,436)+v*t+Vector2(0,108*t*t)
		if p.y < 520:
			diamond(roundi(p.x),roundi(p.y),2,3+i%3,Color(SUN,1-t))


func _salute_sparks() -> void:
	# A short shower of sparks follows the final lift of the sword.
	var t := (elapsed-1.60)/1.1
	if t <= 0.0 or t >= 1.0:
		return
	var tint: Color = TEAM_COLOR[1-fallen_team]
	for i in 30:
		var angle := -PI+PI*(i+0.5)/30
		var v := Vector2.from_angle(angle)*(122+i*89%245)
		var p := Vector2(934,250)+v*t+Vector2(0,212*t*t)
		var fade := 1.0-smoothstep(0.3,1.0,t)
		diamond(roundi(p.x),roundi(p.y),2,4,Color(SUN if i%3 else tint,fade))
		block(roundi(p.x),roundi(p.y),1,2,Color(Color.WHITE,fade))


func _particles(count: int) -> void:
	for i in count:
		var depth := 1+i%3
		var t := fposmod(i*0.618+elapsed*0.042*depth,1.0)
		var x := roundi(fposmod(i*271+t*140+sin(i+t*7)*27,1300))-10
		var y := roundi(730-740*t)
		var alpha := sin(PI*t)*(0.68+0.28*sin(i*1.7+elapsed*3))
		if shot == Shot.OPENING and x < 640:
			block(x,y,depth+1,depth,Color("#a7eaff",alpha))
		else:
			block(x,y,depth+1,depth,Color(SUN,alpha))
		if i%6 == 0:
			block(x-2,y+1,depth+5,1,Color(Color.WHITE,alpha))
			block(x+1,y-3,1,depth+6,Color(Color.WHITE,alpha))


func _rain() -> void:
	for i in 150:
		var depth := 1+i%3
		var y := fposmod(i*211+elapsed*(330+depth*125),760)
		var p := Vector2(300+fposmod(i*109-y*0.24,1040),y-20).round()
		draw_line(p,p+Vector2(-2,8)*depth,Color("#abc8ff",0.06*depth),1 if depth < 3 else 2)
	for i in 16:
		var t := fposmod(elapsed*1.7+i*0.37,1)
		var p := Vector2(550+i*149%720,504+i*41%18)
		draw_arc(p,3+t*15,1.25,1.90,5,Color("#b7d2ff",0.5*(1.0-t)),2)
