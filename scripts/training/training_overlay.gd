extends RefCounted

const Controller = preload("res://scripts/training/training.gd")

const Lessons = preload("res://scripts/training/training_lessons.gd")

var training: Controller

var tour := 0

var info_title: Label

var info_body: Label

var previous: Button

var proceed: Button

var more: Button

var heading: Label

var instruction: Label

var warning := 0.0

var pulse := 0.0


func _init(scene: Controller) -> void:
	training = scene


func build_hud() -> void:
	training.motion.z_index = 3
	for item in [training.phase,training.gauge,training.status,training.forecast]:
		item.z_index = 5
	training.coach.panel = true
	training.coach.queue_redraw()
	heading = coach_label(14,29,17,training.GOLD)
	instruction = coach_label(41,50,18,training.PAPER)
	training.briefing.panel = true
	info_title = training.caption("",Rect2(26,20,450,40),24,training.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	info_body = training.caption("",Rect2(26,69,470,138),17,training.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	info_body.add_theme_constant_override("line_spacing",3)
	info_title.reparent(training.briefing,false)
	info_body.reparent(training.briefing,false)
	previous = training.make_button("上一页",Rect2(0,0,108,42))
	proceed = training.make_button("下一页",Rect2(0,0,136,42))
	previous.pressed.connect(func(): show_info(tour-1))
	proceed.pressed.connect(func(): show_info(tour+1 if tour >= 0 else Lessons.TOUR.size()))
	for button in [previous,proceed]:
		button.reparent(training.briefing,false)
		training.decorate(button,button == proceed)
	more = training.make_button("规则",Rect2(242,15,60,28))
	more.add_theme_font_size_override("font_size",14)
	more.reparent(training.coach,false)
	more.pressed.connect(func(): show_info(-1))
	training.beacon.draw.connect(draw_beacon)
	training.result.find_child("PlayAgain",true,false).text = "开始正式对战"


func coach_label(y: int, h: int, px: int, tint: Color) -> Label:
	var line := training.caption("",Rect2(22,y,280,h),px,tint,HORIZONTAL_ALIGNMENT_LEFT)
	line.reparent(training.coach,false)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_constant_override("line_spacing",3)
	return line


func show_info(index: int) -> void:
	tour = index
	training.briefing.visible = tour < Lessons.TOUR.size()
	if training.briefing.visible:
		var narrow := tour == 3
		var width := 292 if narrow else 524
		var height := 250 if narrow else 278
		training.briefing.size = Vector2(width,height)
		training.briefing.position = Lessons.TOUR[tour][3] if tour >= 0 else Vector2(378,210)
		info_title.size.x = width-52
		info_body.size = Vector2(width-52,height-143)
		info_title.text = Lessons.TOUR[tour][0] if tour >= 0 else Lessons.STEPS[training.lesson][0]
		info_body.text = Lessons.TOUR[tour][1] if tour >= 0 else Lessons.STEPS[training.lesson][2]
		previous.visible = tour > 0
		previous.position = Vector2(23,height-66)
		proceed.position = Vector2(width-159,height-66)
		proceed.text = "返回演练" if tour < 0 else ("开始演练" if tour == Lessons.TOUR.size()-1 else "下一页")
		training.briefing.queue_redraw()
	for item in [training.phase,training.gauge,training.status,training.forecast]:
		item.z_index = 0 if training.briefing.visible else 5
	training.status.visible = not training.briefing.visible and not training.banner.visible and training.stage != training.Stage.EXCHANGE
	training.forecast.visible = not training.briefing.visible and training.stage != training.Stage.EXCHANGE
	warning = 0
	update_coach()


func update_coach() -> void:
	if training.stage == training.Stage.END:
		return
	training.coach.visible = not training.briefing.visible and training.stage in [training.Stage.PLAN,training.Stage.EXCHANGE]
	if not training.coach.visible:
		return
	var step: Array = Lessons.STEPS[training.lesson]
	heading.text = step[0]
	instruction.text = step[1]
	if training.lesson == Lessons.Lesson.KEEP and not training.swaps.is_empty():
		instruction.text = "点击「换掉 1 张」确认换牌。"
	elif training.dash_origin:
		instruction.text = "点选 E2 空格完成突进。"
	elif training.source:
		if training.lesson == Lessons.Lesson.SIEGE:
			instruction.text = "点击右侧红堡，发动最后一击。"
		elif training.lesson == Lessons.Lesson.STRIKE:
			instruction.text = "点击 D2 敌军发动攻击。"
		else:
			instruction.text = "点击 %s 空格，向右移动。" % training.coordinate(training.goal())
	elif training.selected >= 0:
		instruction.text = "放到 %s 的士兵身上。" % training.coordinate(training.goal()) if training.goal().unit else "放到 %s 空格。" % training.coordinate(training.goal())
	instruction.modulate = Color.WHITE if warning <= 0 else Color("#ffab75")
	position_coach(focus_box())


func position_coach(box: Rect2) -> void:
	if not box.has_area():
		return
	if box.position.y > 560:
		var x := clampf(box.get_center().x - training.coach.size.x/2,16,1280-training.coach.size.x-16)
		training.coach.position = Vector2(x,box.position.y-training.coach.size.y-22).round()
		if box.size.x == 88 and training.forecast.visible:
			training.coach.position.y = 410
	elif box.end.x+22+training.coach.size.x <= 1270:
		training.coach.position = Vector2(box.end.x+22,box.get_center().y-58)
	else:
		training.coach.position = Vector2(box.position.x-training.coach.size.x-22,box.get_center().y-58)


func focus_box() -> Rect2:
	if training.stage not in [training.Stage.PLAN,training.Stage.EXCHANGE]:
		return Rect2()
	if training.briefing.visible:
		return Lessons.TOUR[tour][2] if tour >= 0 else Rect2(640,360,1,1)
	if training.lesson == Lessons.Lesson.PASS or (training.lesson == Lessons.Lesson.KEEP and not training.swaps.is_empty()):
		return training.advance.get_global_rect()
	if training.lesson == Lessons.Lesson.DRAW:
		return training.supply_button.get_global_rect()
	if training.source and training.lesson == Lessons.Lesson.SIEGE:
		return Rect2(999,231,218,265)
	var step: Array = Lessons.STEPS[training.lesson]
	if step[3] >= 0 and training.selected < 0:
		var i: int = training.blue.hand.find(step[3])
		return training.cards[i].get_global_rect() if i >= 0 and training.cards[i].visible else Rect2()
	var cell = training.goal() if training.selected >= 0 or training.source else training.slots[step[4]]
	return Rect2(cell.global_position,Vector2(88,72))


func draw_beacon() -> void:
	var box := focus_box()
	if not box.has_area() or (training.briefing.visible and tour < 0):
		return
	var glow := 0.5 + 0.5 * sin(pulse)
	var tint := Color("#ffca46").lerp(Color("#fff7be"),glow)
	var is_button := box.size.x > 150 and box.position.y > 560
	var is_card := box.size.x == 88 and box.size.y == 110
	box = lit_area(box)
	training.beacon.draw_rect(box.grow(3),Color(1,0.73,0.13,0.14+0.18*glow),false,6)
	training.beacon.draw_rect(box,Color("#170f20"),false,6)
	training.beacon.draw_rect(box,tint,false,3)
	for x in [-1,1]:
		for y in [-1,1]:
			var corner := box.get_center() + Vector2(x,y)*box.size/2
			training.beacon.draw_line(corner,corner-Vector2(x*15,0),tint,6)
			training.beacon.draw_line(corner,corner-Vector2(0,y*15),tint,6)
	if training.briefing.visible:
		return
	var bob := roundf(glow*6)
	var tip := Vector2(box.get_center().x,box.position.y-6-bob)
	if is_button or is_card:
		tip = Vector2(box.position.x-6-bob,box.get_center().y)
	training.beacon.draw_set_transform(tip,-PI/2 if is_button or is_card else 0)
	# 阶梯轮廓与棋盘的像素边饰保持一致。
	for pad in [3,0]:
		var ink := Color("#201421") if pad else tint
		training.beacon.draw_rect(Rect2(-6-pad,-32-pad,12+2*pad,17+2*pad),ink)
		for i in 5:
			var half: int = 3*(i+1)+pad
			training.beacon.draw_rect(Rect2(-half,-4*(i+1)-pad,2*half,4+2*pad),ink)
	training.beacon.draw_rect(Rect2(-3,-30,6,12),Color("#fffbdc"))
	training.beacon.draw_set_transform(Vector2.ZERO)


func lit_area(box: Rect2) -> Rect2:
	# 目标是棋格时，连同上方生命值一起露出。
	if box.size == Vector2(88,72):
		return box.grow_individual(3,15,3,2)
	return box.grow(4)


func warn_player() -> void:
	warning = 1.4
	update_coach()


func update(delta: float) -> void:
	pulse += delta*5
	var focus := focus_box()
	if training.coach.visible:
		position_coach(focus)
		more.visible = not training.dragging
	training.mask.visible = focus.has_area()
	if training.mask.visible:
		var area := lit_area(focus)
		training.mask.material.set_shader_parameter("focus_rect",Vector4(area.position.x,area.position.y,area.end.x,area.end.y))
	if warning > 0:
		warning -= delta
		if warning <= 0:
			update_coach()
	training.beacon.queue_redraw()
