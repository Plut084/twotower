extends RefCounted

const Controller = preload("res://scripts/training/training.gd")
const Lessons = preload("res://scripts/training/training_lessons.gd")
const TITLES := ["破城演练","卡牌区","作战区域","战势条","蓝方专属","红方专属","双方公共"]
const AREAS := [Rect2(994,155,256,405),Rect2(16,578,1248,127),Rect2(316,172,648,346),Rect2(294,6,692,97)]
const PANELS := [Rect2(406,210,524,270),Rect2(378,266,524,270),Rect2(978,172,290,346),Rect2(378,146,524,270)]
const COPY = preload("res://scripts/training/intro.gd").TEXT
const HIGHLIGHT := Color("#ffda8a")
var training: Controller
var page := -1
var previous: Button
var info_title: Label
var info_step: Label
var info_body: Label
var proceed: Button
var more: Button
var heading: Label
var progress: Label
var instruction: Label
var warning := 0.0
var pulse := 0.0


func _init(scene: Controller) -> void:
	training = scene


func build_hud() -> void:
	training._front_hud.show_prompts = false
	training.motion.z_index = 3
	for panel in [training.coach,training.briefing]:
		panel.panel = true
		panel.focus_mode = Control.FOCUS_NONE
		panel.queue_redraw()
	heading = panel_label(training.coach,Rect2(22,15,98,30),19,HIGHLIGHT)
	progress = panel_label(training.coach,Rect2(118,15,74,30),15,training.MUTED)
	progress.draw.connect(draw_progress)
	instruction = panel_label(training.coach,Rect2(22,56,252,50),17,training.PAPER)
	instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instruction.add_theme_constant_override("line_spacing",2)
	info_title = panel_label(training.briefing,Rect2(26,20,0,38),24,HIGHLIGHT)
	info_step = panel_label(training.briefing,Rect2(0,22,116,34),16,training.MUTED)
	info_step.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info_body = panel_label(training.briefing,Rect2(26,76,0,0),18,training.PAPER)
	info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	info_body.add_theme_constant_override("line_spacing",5)
	training.briefing.hide()
	proceed = training.make_button("返回演练",Rect2(365,212,132,46))
	proceed.pressed.connect(next_page)
	previous = training.make_button("上一页",Rect2(22,212,106,46))
	previous.reparent(training.briefing,false)
	training.decorate(previous,false)
	previous.pressed.connect(func(): show_info(true,page-1))
	proceed.reparent(training.briefing,false)
	training.decorate(proceed,true)
	more = training.make_button("规则",Rect2(206,15,68,32))
	more.add_theme_font_size_override("font_size",15)
	more.reparent(training.coach,false)
	training.decorate(more)
	more.pressed.connect(show_info.bind(true))
	training.beacon.draw.connect(draw_beacon)
	training.result.find_child("PlayAgain",true,false).text = "开始正式对战"


func panel_label(parent: Control, rect: Rect2, points: int, tint: Color) -> Label:
	var line := training.caption("",rect,points,tint,HORIZONTAL_ALIGNMENT_LEFT)
	line.reparent(parent,false)
	return line


func draw_progress() -> void:
	var track := Rect2(Vector2(22,52)-progress.position,Vector2(training.coach.size.x-44,2))
	progress.draw_rect(track,Color("#383d56"))
	track.size.x = roundf(track.size.x * (training.lesson+1)/Lessons.STEPS.size())
	progress.draw_rect(track,training.GOLD)


func step_text() -> String:
	return "%d / %d" % [training.lesson+1,Lessons.STEPS.size()]


func next_page() -> void:
	if page in [0,1,4,5]:
		show_info(true,page+1)
	else:
		if page == 6:
			training.orders.show_votes()
		show_info(false)


func show_info(open: bool, index := -1) -> void:
	page = index
	training.briefing.visible = open
	training.mask.z_index = 21 if page >= 4 else 4
	training.beacon.z_index = 22 if page >= 4 else 9
	training.briefing.z_index = 23 if page >= 4 else 10
	if open:
		# GUI 按节点顺序命中，单独提高 z_index 仍会被军令背景拦截。
		training.briefing.move_to_front()
		var box := Rect2(378,216,524,278)
		if page >= 0:
			box = PANELS[page] if page < 4 else Rect2(192,504,896,204)
		training.briefing.position = box.position
		training.briefing.size = box.size
		training.briefing.accent = training.orders.TINTS[page-4] if page >= 4 else training.GOLD
		info_title.size.x = box.size.x-172
		info_step.position.x = box.size.x-142
		info_body.size.x = box.size.x-52
		info_body.add_theme_font_size_override("font_size",17 if page == 2 else 18)
		info_title.text = TITLES[page] if page >= 0 else Lessons.STEPS[training.lesson][0]
		info_body.text = COPY[info_title.text] if page >= 0 else Lessons.STEPS[training.lesson][2]
		info_body.size.y = info_body.get_minimum_size().y
		info_step.text = "演练  " + step_text()
		if page in [0,1,2]:
			info_step.text = "战场  %d / 3" % (page+1)
		elif page >= 4:
			info_step.text = "军令  %d / 3" % (page-3)
		previous.visible = page in [1,2,5,6]
		previous.position.y = box.size.y-68
		proceed.position = box.size-Vector2(154,68)
		proceed.text = {2:"开始演练",3:"继续",6:"继续",-1:"返回演练"}.get(page,"下一页")
		training.briefing.queue_redraw()
	for item in [training.phase,training.gauge,training.forecast]:
		item.z_index = 0 if training.briefing.visible else 5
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
	progress.text = step_text()
	progress.queue_redraw()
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
	elif training.selected >= 0 and training.lesson == Lessons.Lesson.DEPLOY:
		instruction.text = "点击 B2 空格，部署剑士。"
	elif training.selected >= 0:
		instruction.text = "放到 %s 的士兵身上。" % training.coordinate(training.goal()) if training.goal().unit else "放到 %s 空格。" % training.coordinate(training.goal())
	if warning > 0:
		heading.text = "看金色标记"
	instruction.modulate = Color.WHITE if warning <= 0 else Color("#ffb788")
	position_coach(focus_box())


func position_coach(box: Rect2) -> void:
	if not box.has_area():
		return
	var coach_size: Vector2 = training.coach.size
	if box.position.y > 560:
		var x := clampf(box.get_center().x-coach_size.x/2,16,1280-coach_size.x-16)
		training.coach.position = Vector2(x,384 if box.size.x > 150 else 416).round()
	else:
		# 将提示放在棋盘外，避免遮挡下一步要选的士兵或落点。
		var x := 1272-coach_size.x if box.get_center().x < 640 else 8.0
		training.coach.position = Vector2(x,box.get_center().y-coach_size.y/2).round()


func focus_box() -> Rect2:
	if page >= 4:
		return training.orders.cards[page-4].get_global_rect()
	if page >= 0:
		return AREAS[page]
	if training.stage not in [training.Stage.PLAN,training.Stage.EXCHANGE]:
		return Rect2()
	if training.briefing.visible:
		return Rect2(640,360,1,1)
	if training.can_confirm_lesson():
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
	if not box.has_area() or (training.briefing.visible and page < 0):
		return
	var glow := 0.5 + 0.5 * sin(pulse)
	var tint := Color("#ffca46").lerp(Color("#fff7be"),glow)
	var is_button := box.size.x > 150 and box.position.y > 560
	box = lit_area(box)
	training.beacon.draw_rect(box,Color("#170f20"),false,4)
	training.beacon.draw_rect(box,tint,false,2)
	for x in [-1,1]:
		for y in [-1,1]:
			var corner := box.get_center() + Vector2(x,y)*box.size/2
			training.beacon.draw_line(corner,corner-Vector2(x*12,0),tint,4)
			training.beacon.draw_line(corner,corner-Vector2(0,y*12),tint,4)
	if training.briefing.visible:
		return
	var bob := roundf(glow*6)
	var tip := Vector2(box.get_center().x,box.position.y-6-bob)
	if is_button:
		tip = Vector2(box.position.x-6-bob,box.get_center().y)
	var arrow_size := 0.75 if box.position.y > 560 and not is_button else 1.0
	training.beacon.draw_set_transform(tip,-PI/2 if is_button else 0,Vector2.ONE*arrow_size)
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
	var tooltip := training.orders.history.hover_card
	if tooltip:
		tooltip.visible = not training.briefing.visible
		if training.coach.visible and training.coach.get_global_rect().intersects(tooltip.get_global_rect()):
			tooltip.position.x = 320 if training.coach.position.x < 640 else 700
	if training.coach.visible:
		position_coach(focus)
		more.visible = not training.dragging
	var selecting := training.selected >= 0 or training.source != null
	var over_action := focus.size.x > 150 and focus.has_point(training.get_viewport().get_mouse_position())
	training.forecast.visible = training.coach.visible and training.stage == training.Stage.PLAN and (selecting or over_action) and not training.forecast.text.is_empty()
	training.mask.visible = focus.has_area()
	if training.mask.visible:
		var area := lit_area(focus)
		training.mask.material.set_shader_parameter("focus_rect",Vector4(area.position.x,area.position.y,area.end.x,area.end.y))
	if warning > 0:
		warning -= delta
		if warning <= 0:
			update_coach()
	training.beacon.queue_redraw()
