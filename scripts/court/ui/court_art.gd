extends "res://scripts/presentation/pixel_art.gd"

var clock := 0.0

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var tick := int(clock*20)
	clock += delta
	if tick != int(clock*20):
		queue_redraw()

func _draw() -> void:
	for i in 38:
		var x := int(i * 137 + clock * 4) % 640
		var y := 318 - (i * 47 + int(clock * 7)) % 293
		diamond(x,y,1,1,Color(1,0.84,0.46,0.5 + 0.42*sin(clock*2+i)))
	for y in range(4):
		block(0,0,640,12+y*9,Color("#100e2a24"))
	for i in 40:
		var x := i * 16
		block(x,317,13,11,INK)
		block(x+1,318,11,9,Color("#49465e"))
		block(x+1,318,11,1,Color("#95809a"))
	block(0,326,640,34,INK)
	for row in 3:
		for col in 28:
			var x := col * 24 - 12 * (row % 2)
			block(x,327+row*11,23,10,Color("#323049").darkened(0.16*row))
			block(x,327+row*11,23,1,Color("#655471").darkened(0.18*row))
	for side in 2:
		_standard(42 if not side else 598,side)
		_brazier(183 if not side else 457)
	block(0,0,640,2,GOLD)
	block(0,358,640,2,GOLD)


func _standard(x: int, team: int) -> void:
	var cloth: Color = TEAM_DEEP[team]
	var wave := sin(clock*2.1+team)
	for i in range(-19,20):
		var h := 77-absi(i)+roundi(2*sin(i*0.17+clock*2))
		var color := cloth.lightened(0.08*sin(i*0.55+wave))
		if absi(i) in [14,16]:
			color = GOLD
		block(x+i,0,1,h+2,INK)
		if absi(i) < 18:
			block(x+i,0,1,h,color)
			block(x+i,h-3,1,2,GOLD)
	var y := 34+roundi(wave)
	diamond(x,y,14,22,GOLD)
	diamond(x,y,13,20,cloth.darkened(0.55))
	draw_crest(team,Rect2(x-12,y-9,24,18))
	diamond(x,y+27,2,4,Color("#ffebae"))


func _brazier(x: int) -> void:
	var time := clock*7+x
	var flame := Color("#ff8a36")
	for i in 5:
		draw_circle(Vector2(x,295),9+i*5+2*sin(time),Color(flame,0.10-i*0.012))
	for i in 5:
		var height := 21-absi(2-i)*5+roundi(4*sin(time+i*2))
		for j in height:
			var t := float(j)/height
			var left := x+4*(i-2)+roundi(4*t*sin(time+j*0.35))
			var w := 1+roundi(3*(1-t))
			block(left-w,299-j,2*w,1,Color("#ff5b24") if t>0.7 else Color("#ffb333"))
			if t < 0.5:
				block(left-2,299-j,4,1,Color("#fff4a6"))
	for i in 7:
		var rise := fposmod(clock*0.68+i*0.37,1.0)
		block(x+i*17%21-10+roundi(sin(time+i)*3),284-roundi(32*rise),1,2,Color("#ffd275",1-rise))
	block(x-6,304,12,22,INK)
	block(x-3,304,6,20,Color("#584761"))
	for i in 5:
		var w := 16-i*2
		block(x-w,298+2*i,w*2,3,INK)
		block(x-w+2,298+2*i,w*2-4,2,GOLD if not i else Color("#90534b").darkened(i*0.15))
	for y in [310,319]:
		block(x-7,y,14,2,GOLD)
	diamond(x,315,3,4,Color("#ffdb7c"))
	block(x-12,323,24,4,INK)
	block(x-11,323,22,1,GOLD)
