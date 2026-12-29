extends "res://scripts/presentation/pixel_art.gd"

const BRASS := Color("#a35d40")
const LIGHT := Color("#ffe8a9")
const SHADOW := Color("#100e23")
const DURATION := 0.68
const CONTACT := 0.22

var progress := 0.0
var tween: Tween


func play() -> void:
	if tween:
		tween.kill()
	$Impact.stop()
	advance(0.0)
	show()
	tween = create_tween()
	tween.tween_method(advance,0.0,1.0,DURATION)
	tween.tween_callback(hide)


func advance(value: float) -> void:
	# 与火花共用接触点。即使跨帧或调整战斗速度，每次交剑也只响一次。
	if progress < CONTACT and value >= CONTACT:
		$Impact.play()
	progress = value
	modulate.a = smoothstep(0.0,0.12,value) * (1.0 - smoothstep(0.58,1.0,value))
	queue_redraw()


func _draw() -> void:
	var approach := 1.0 - smoothstep(0.0,0.30,progress)
	var offset := Vector2(roundf(120*approach),roundf(38*approach))
	for team in 2:
		var facing := 1 - team*2
		draw_set_transform(Vector2(-facing*offset.x,offset.y),0,Vector2(facing,1))
		draw_sword(team)
	draw_set_transform(Vector2.ZERO)
	if progress >= CONTACT and progress < 0.74:
		draw_sparks(inverse_lerp(CONTACT,0.74,progress))


func draw_sword(team: int) -> void:
	shape([Vector2(-29,19),Vector2(18,-28),Vector2(33,-33),Vector2(28,-18),Vector2(-19,29)],SHADOW)
	shape([Vector2(-27,20),Vector2(19,-26),Vector2(30,-30),Vector2(26,-19),Vector2(-20,27)],Color("#a2b5db"))
	shape([Vector2(-27,20),Vector2(19,-26),Vector2(30,-30),Vector2(-24,24)],Color("#fff8d7"))
	for i in range(24,40):
		block(-i-3,i-3,6,6,SHADOW)
		block(-i-2,i-2,4,4,BRASS if i%4 else GOLD)
	for i in range(-10,11):
		block(-24+i-2,24+i-2,5,5,BRASS)
		block(-24+i-2,24+i-2,4,4,GOLD)
		block(-24+i-2,24+i-2,2,2,LIGHT)
	for x in [24,40]:
		diamond(-x,x,7,7,SHADOW)
		diamond(-x,x,6,6,LIGHT)
		diamond(-x,x,4,4,TEAM_DEEP[team])
		diamond(-x,x,2,2,TEAM_COLOR[team])


func draw_sparks(t: float) -> void:
	var flash := (1.0 - smoothstep(0.12,0.60,t)) * smoothstep(0.0,0.1,t)
	if flash > 0.02:
		diamond(0,0,roundi(100*flash),4,Color(LIGHT,flash))
		diamond(0,0,5,roundi(60*flash),Color(LIGHT,flash))
		diamond(0,0,12,12,Color(Color.WHITE,flash))
	for i in 26:
		var speed := 56 + i*73%104
		var p := Vector2.from_angle(i*2.4)*speed*(1.0-(1.0-t)*(1.0-t))
		p.y += 32*t*t
		diamond(roundi(p.x),roundi(p.y),1+i%2,2+i%3,Color(LIGHT if i%3 else GOLD,1.0-t))
