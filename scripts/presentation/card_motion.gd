extends Node2D

const DECK := Vector2(47, 637)
const DISCARD := Vector2(144, 637)
const ENEMY := Vector2(1226, 48)
const CREST := preload("res://assets/textures/blue_crest.png")
const GOLD := Color("#f4c276")
const BLUE := Color("#79d6ff")
const INK := Color("#12162e")
const HALF := Vector2(44, 55)
enum Route { DEAL, RETURN, DISCARD, OVERFLOW, SHUFFLE }

@export_range(0.1, 1.0, 0.01) var duration := 0.44
@export_range(0.0, 0.2, 0.01) var stagger := 0.07
var deal_delay := 0.0
var arrivals: Array[Node2D] = []

func _draw() -> void:
	for pile in [DECK, DISCARD]:
		var tint := BLUE if pile == DECK else GOLD
		for i in range(2,-1,-1):
			var box := Rect2(pile + Vector2(-10+i*2,-12-i*2), Vector2(18,24))
			draw_rect(box, INK)
			draw_rect(box, tint.darkened(i*0.23),false,1)
		draw_colored_polygon([pile+Vector2(-6,0),pile+Vector2(-1,-7),pile+Vector2(4,0),pile+Vector2(-1,7)],tint)

func reset() -> void:
	for child in get_children():
		child.free()
	arrivals.clear()
	deal_delay = 0.0

func cancel_arrivals() -> void:
	for flight in arrivals:
		if is_instance_valid(flight):
			flight.free()
	arrivals.clear()

func deal(card: Panel, face: Panel, index: int) -> void:
	var end := card.position + HALF
	card.hide()
	var flight := fly(face, DECK, end, Route.DEAL, deal_delay + index*stagger)
	arrivals.append(flight)
	flight.tree_exiting.connect(card.show, CONNECT_ONE_SHOT)

func return_card(face: Panel, start: Vector2, index: int) -> void:
	var delay := index*stagger
	fly(face,start,DECK,Route.RETURN,delay)
	deal_delay = duration*0.72 + delay

func shuffle_cards() -> void:
	for i in 3:
		fly(null,DISCARD,DECK,Route.SHUFFLE,i*stagger)
	deal_delay = duration + 2*stagger

func overflow(face: Panel, index: int) -> void:
	fly(face,DECK,DISCARD,Route.OVERFLOW,deal_delay+index*stagger)

func discard(face: Panel, start: Vector2, team: int) -> void:
	fly(face,start,DISCARD if team == 0 else ENEMY,Route.DISCARD,0.0)

func fly(face: Panel, start: Vector2, end: Vector2, route: Route, delay: float) -> Node2D:
	var flight := Node2D.new()
	add_child(flight)
	flight.hide()
	var back := Node2D.new()
	flight.add_child(back)
	back.draw.connect(draw_back.bind(back))
	if face:
		face.reparent(flight,false)
		face.position = -HALF
	var tween := flight.create_tween()
	if delay > 0:
		tween.tween_interval(delay)
	var seconds := duration * (1.55 if route == Route.OVERFLOW else 1.0)
	tween.tween_method(update_flight.bind(flight,face,back,start,end,route),0.0,1.0,seconds)
	tween.tween_callback(flight.queue_free)
	return flight

func update_flight(t: float, flight: Node2D, face: Panel, back: Node2D, start: Vector2, end: Vector2, route: Route) -> void:
	flight.show()
	var progress := smoothstep(0,1,t)
	var arc := sin(PI*t)
	var size := 0.22 + 0.45*arc
	var flip := 1.0
	var face_up := false
	match route:
		Route.DEAL:
			size = lerpf(0.22,1.0,progress)
			flip = cos(PI*smoothstep(0.22,0.76,t))
			face_up = flip < 0
		Route.RETURN:
			size = lerpf(1.0,0.22,progress)
			flip = cos(PI*smoothstep(0.15,0.7,t))
			face_up = flip > 0
		Route.DISCARD:
			size = 0.52 + 0.22*arc - 0.32*progress
			face_up = true
		Route.OVERFLOW:
			flip = cos(TAU*t)
			face_up = flip < 0
	flight.position = start.lerp(end,progress) + Vector2.UP * arc * (80 if route == Route.OVERFLOW else 52)
	flight.rotation = arc * (-0.16 if end.x > start.x else 0.16)
	flight.scale = Vector2(maxf(0.025,absf(flip))*size,size)
	back.visible = not face_up
	if face:
		face.visible = face_up

func draw_back(back: Node2D) -> void:
	back.draw_rect(Rect2(-44,-55,88,110),INK)
	back.draw_rect(Rect2(-42,-53,84,106),GOLD,false,3)
	back.draw_rect(Rect2(-36,-47,72,94),Color("#284271"))
	back.draw_rect(Rect2(-34,-45,68,90),BLUE,false,1)
	back.draw_arc(Vector2.ZERO,29,0,TAU,8,GOLD,2)
	back.draw_texture_rect(CREST,Rect2(-24,-18,48,36),false)
