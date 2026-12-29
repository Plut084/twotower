extends Node2D

const Valley = preload("res://scripts/presentation/field/valley.gd")
const Keep = preload("res://scripts/presentation/field/castle.gd")
const Bridge = preload("res://scripts/presentation/cinematics/stone_span.gd")
const Body = preload("res://scripts/presentation/units/body.gd")
const Guard = preload("res://scripts/presentation/cinematics/standard_guard.gd")
const Standard = preload("res://scripts/presentation/cinematics/war_standard.gd")
const SUNRISE = preload("res://assets/cinematics/daybreak.png")
const STORM = preload("res://assets/cinematics/storm.png")
const FLOOR_Y := 260
const RANKS := [[13,1,2,0],[13,1,12,0]]
const PLACES := [40,110,191,267]
const SIZES := [2.1,2.1,2.55,3.0]
var sky := Valley.new()
var span := Bridge.new()
var castles: Array[Keep] = []
var soldiers: Array[Body] = []
var standard: Standard
var guard: Guard


func _ready() -> void:
	scale = Vector2(2,2)
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sky)


func opening() -> void:
	for team in 2:
		var keep := Keep.new()
		keep.team = team
		keep.show_health = false
		castles.append(keep)
		add_child(keep)
	add_child(span)
	for team in 2:
		for rank in PLACES.size():
			_troop(RANKS[team][rank],team,SIZES[rank],team == 1)


func ending(team: int, lost: bool) -> void:
	sky.sky_texture = STORM if lost else SUNRISE
	sky.storm = lost
	sky.queue_redraw()
	add_child(span)
	standard = Standard.new()
	standard.team = team
	standard.fallen = lost
	standard.position = Vector2(478 if lost else 502,FLOOR_Y)
	standard.scale = Vector2.ONE*1.15
	span.add_child(standard)
	if lost:
		span.modulate = Color("#aabbde")
	else:
		_troop(2,team,2.55,false)
		_troop(14,team,2.55,true)
	guard = Guard.new()
	guard.side = team
	guard.fallen = lost
	guard.position = Vector2(404,FLOOR_Y)
	guard.scale = Vector2.ONE*2.0
	span.add_child(guard)


func _troop(kind: int, team: int, size: float, flipped: bool) -> void:
	var actor := Body.new()
	actor.kind = kind
	actor.side = team
	actor.scale = Vector2(-size if flipped else size,size)
	soldiers.append(actor)
	span.add_child(actor)


func advance(time: float, dissolve: float) -> void:
	# The distant peaks move more slowly than the front rank. The keeps settle
	# onto the exact positions and scales of their counterparts on the home page.
	var pull := 1.0-smoothstep(0.0,1.8,time)
	_zoom(sky,Vector2(320,144),1.0+pull*0.12)
	_zoom(span,Vector2(320,FLOOR_Y),1.0+pull*0.3)
	span.position.y += roundf(145*dissolve)
	for keep in castles:
		var left := lerpf(76-26*pull,99,dissolve)
		keep.position = Vector2(left if keep.team == 0 else 640-left,lerpf(-18,-48,dissolve)).round()
		keep.scale = Vector2.ONE*lerpf(1.0,1.5,dissolve)
	var clash := smoothstep(1.08,1.32,time)-smoothstep(1.48,1.94,time)
	for i in soldiers.size():
		var rank := i%PLACES.size()
		var actor := soldiers[i]
		var walk := smoothstep(0.08*(3-rank),1.06+0.08*(3-rank),time)
		var x: int = PLACES[rank]-roundi(160*(1.0-walk))
		actor.position = Vector2(x if actor.side == 0 else 640-x,FLOOR_Y)
		if actor.stride != walk*4:
			actor.stride = walk*4
		if rank == 3:
			actor.swing = 0.58*clash+0.04*sin(time*3.4)
		elif actor.kind != 1:
			actor.swing = -0.055+0.048*sin(time*3+i)


func salute(time: float) -> void:
	var settle := 1.0-smoothstep(0,1.45,time)
	_zoom(sky,Vector2(420,200),1.0+0.05*settle)
	_zoom(span,Vector2(430,205),1.0+0.18*settle)
	standard.time = time
	standard.rotation = lerpf(0.03,0.36,smoothstep(0.0,0.87,time)) if guard.fallen else -0.10*settle
	standard.queue_redraw()
	guard.time = time
	guard.queue_redraw()
	for i in soldiers.size():
		var actor := soldiers[i]
		var walk := smoothstep(0.0,0.77,time)
		var cheer := clampf((time-0.74-i*0.16)/0.42,0.0,1.0)
		var x := 294-47*(1-walk) if i == 0 else 569+47*(1-walk)
		actor.position = Vector2(roundf(x),FLOOR_Y-roundf(10*sin(PI*cheer)))
		actor.stride = walk*1.5
		actor.swing = -0.25*cheer+0.035*sin(4*time+i)


func _zoom(layer: Node2D, focus: Vector2, factor: float) -> void:
	layer.scale = Vector2.ONE*factor
	layer.position = (focus*(1.0-factor)).round()
