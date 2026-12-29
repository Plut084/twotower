extends SceneTree

const SCREEN := Rect2(0,0,1280,720)
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func click(box: Rect2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = box.get_center()
		root.push_input(event,true)
		await process_frame
	await process_frame


func run() -> void:
	Engine.time_scale = 6
	var game = preload("res://scenes/training.tscn").instantiate()
	root.add_child(game)
	check(not game.west_street.camera.enabled and not game.hud.has_node("WestGate"),"教学不启用西街镜头或城门入口")
	var ui = game._training_overlay
	var orders = game.orders
	var lessons := []
	var pages := []
	await create_timer(1.6).timeout
	check(orders.history.slots.size() == 3 and orders.history.slots.all(func(slot): return not slot.visible),"未发军令时隐藏占位")
	# 只点击画面上的按钮和高亮区，连同鼠标命中、遮罩和军令翻牌一起验证。
	var deadline := Time.get_ticks_msec()+30000
	var actions := 0
	var before_strike := 0
	while game.stage != game.Stage.END and Time.get_ticks_msec() < deadline and not failures:
		await process_frame
		if game.briefing.visible:
			var page: int = ui.page
			if page >= 0:
				pages.append(page)
			check(SCREEN.encloses(game.briefing.get_global_rect()),"说明面板越界")
			check(ui.info_body.get_global_rect().end.y <= ui.proceed.get_global_rect().position.y,"说明正文遮挡下一步")
			if page in [2,6]:
				await click(ui.previous.get_global_rect())
				check(ui.page == page-1,"返回上页")
				await click(ui.proceed.get_global_rect())
			await click(ui.proceed.get_global_rect())
			check(not game.briefing.visible or ui.page != page,"继续演练")
		elif orders.visible and not orders.busy:
			if orders.proceed.visible:
				await click(orders.proceed.get_global_rect())
			elif orders.consent.visible:
				await click(orders.consent.get_global_rect())
		elif game.coach.visible and ui.focus_box().has_area():
			if game.lesson not in lessons:
				lessons.append(game.lesson)
				match game.lesson:
					game.Lessons.Lesson.STRIKE:
						before_strike = game.balance
						check(game.can_step(game.slots[5],game.slots[4]),"反击不妨碍剑士移动")
					game.Lessons.Lesson.CAST:
						check(game.balance == before_strike,"主动攻击不消耗战势")
					game.Lessons.Lesson.REGROUP:
						check(not game.can_step(game.slots[5],game.slots[12]) and not game.card_target(13,game.slots[5]),"攻击后无法移动或突进")
					game.Lessons.Lesson.ADVANCE:
						check(game.can_step(game.slots[5],game.slots[12]),"再次接权后可以进入前线")
				await click(ui.more.get_global_rect())
				check(game.briefing.visible,"打开当前规则")
				continue
			var coach: Rect2 = game.coach.get_global_rect()
			check(SCREEN.encloses(coach),"提示框越界")
			check(coach.encloses(ui.instruction.get_global_rect()),"指令越界")
			check(not coach.intersects(ui.focus_box()),"提示框挡住了目标")
			actions += 1
			check(actions <= game.Lessons.STEPS.size()*3,"演练未响应高亮区的点击")
			await click(ui.focus_box())
	check(pages == range(ui.TITLES.size()),"按次序显示战场与军令介绍")
	check(lessons == range(game.Lessons.STEPS.size()),"完成全部演练步骤")
	check(game.stage == game.Stage.END and game.castles[1].hp == 0,"演练胜利")
	game.free()
	print("Tutorial UI failures: ",failures)
	quit(failures)
