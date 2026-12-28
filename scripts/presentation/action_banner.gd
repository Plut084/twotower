extends "res://scripts/presentation/pixel_art.gd"

const Tactics = preload("res://scripts/cards/tactics.gd")

@export_range(0.5, 2.0, 0.05) var handover_seconds := 1.5
@export_range(0.2, 1.0, 0.05) var windup_seconds := 0.4
var team := 0
var animation: Tween
enum Style { ACTION, SOLO_HANDOVER, ONLINE_HANDOVER }
var style := Style.ACTION
var action := Tactics.NONE
var sweep := 0.0:
	set(value):
		sweep = value
		queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func handover(actor: int, seconds: float, refill := false) -> Tween:
	var title := "轮到蓝方行动" if actor == 0 else "轮到红方行动"
	if refill:
		title += "   ·   空手补 1 张"
	return _animate(actor,title,seconds,Style.ONLINE_HANDOVER)


func present(actor: int, title: String, seconds: float, solo_handover := false, card_action := Tactics.NONE) -> Tween:
	return _animate(actor, title, seconds, Style.SOLO_HANDOVER if solo_handover else Style.ACTION,card_action)


func _animate(actor: int, title: String, seconds: float, banner_style: Style, card_action := Tactics.NONE) -> Tween:
	if animation:
		animation.kill()
	team = actor
	style = banner_style
	action = card_action
	sweep = 0.0
	$Title.text = title
	$Title.add_theme_font_size_override("font_size",[20,22,26][style])
	$Title.modulate = TEAM_COLOR[team].lightened(0.55)
	var direction := -1 if team == 0 else 1
	# Keep the board and both order icons clear during handover.
	position = Vector2(640 + direction * (48 if style == Style.ACTION else 80),135)
	scale = Vector2(0.88,0.62)
	modulate.a = 0
	show()
	animation = create_tween().set_trans(Tween.TRANS_SINE)
	animation.tween_property(self, "position:x", 640.0, 0.2).set_ease(Tween.EASE_OUT)
	animation.parallel().tween_property(self, "modulate:a", 1.0, 0.14)
	animation.parallel().tween_property(self,"sweep",1.0,seconds - 0.18).set_trans(Tween.TRANS_LINEAR)
	animation.parallel().tween_property(self,"scale",Vector2.ONE,0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	animation.tween_property(self, "modulate:a", 0.0, 0.18)
	animation.parallel().tween_property(self, "position:x", 640.0 - direction * 28, 0.18)
	animation.tween_callback(hide)
	return animation


func _draw() -> void:
	var tint: Color = TEAM_COLOR[team]
	var changing_side := style != Style.ACTION
	if changing_side:
		draw_wings(tint)
	block(-280,-23,560,46,INK)
	block(-274,-21,548,42,TEAM_DEEP[team].darkened(0.48))
	for y in [-22,20]:
		block(-272,y,544,2,tint)
		var head := int(lerpf(-270,270,sweep)) * (1 if team == 0 else -1)
		for i in 8:
			var x := head - i * 6 * (1 if team == 0 else -1)
			if abs(x) < 269:
				block(x-3,y-1,6,4,Color(1,0.96,0.75,(1.0-i/8.0)*sin(PI*sweep)))
	for sign_x in [-1,1]:
		var x: int = 276*sign_x
		if changing_side:
			diamond(x,0,38,32,INK)
			diamond(x,0,35,29,GOLD)
			diamond(x,0,31,25,TEAM_DEEP[team].darkened(0.24))
			draw_crest(team,Rect2(x-20,-15,40,30))
		elif action != Tactics.NONE:
			diamond(x,0,25,25,INK)
			diamond(x,0,22,22,tint)
			diamond(x,0,20,20,TEAM_DEEP[team].darkened(0.45))
			diamond(x,0,4,4,Color("#fff1bb"))
		else:
			diamond(x,0,18,18,INK)
			diamond(x,0,12,12,tint)
			diamond(x,0,8,8,TEAM_DEEP[team])
			diamond(x,0,4,4,Color("#fff1bb"))


func draw_wings(tint: Color) -> void:
	var extent := roundi(104*smoothstep(0.0,0.26,sweep)*(1.0-smoothstep(0.76,1.0,sweep)))
	for direction in [-1,1]:
		draw_set_transform(Vector2(276*direction,0),0,Vector2(direction,1))
		for i in 4:
			var width := extent - 16*i
			if width <= 0:
				continue
			var y := -14 + 8*i
			block(0,y,width,7,INK)
			block(0,y+1,width,4,tint.darkened(i*0.16))
			block(width,y-1,4,5,GOLD)
		if extent > 48:
			var shine := roundi(sweep*124)
			diamond(shine,-13,5,8,Color("#fff6d6",sin(PI*sweep)))
	draw_set_transform(Vector2.ZERO)
