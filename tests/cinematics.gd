extends SceneTree

const Film = preload("res://scripts/presentation/cinematics/cinematic.gd")
const MENU_SETTLE := Film.MENU_FADE + 0.6
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func click(point: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = down
		root.push_input(event,true)
		await process_frame


func cancel() -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.pressed = down
		root.push_input(event,true)
		await process_frame


func press_start(joypad: bool) -> void:
	for down in [true,false]:
		if joypad:
			var button := InputEventJoypadButton.new()
			button.button_index = JOY_BUTTON_X
			button.pressed = down
			root.push_input(button,true)
		else:
			var key := InputEventKey.new()
			key.keycode = KEY_A
			key.pressed = down
			root.push_input(key,true)
		await process_frame


func run() -> void:
	var court = preload("res://scenes/court.tscn").instantiate()
	root.add_child(court)
	check(court.intro.playing and not court.page.visible,"普通启动播放开场")
	Engine.time_scale = 6.0
	await click(Vector2(640,280))
	check(court.intro and court.intro.waiting_for_start and not court.page.visible,"点击跳到标题等待画面")
	var repeat := InputEventKey.new()
	repeat.keycode = KEY_A
	repeat.pressed = true
	repeat.echo = true
	root.push_input(repeat,true)
	var release := InputEventKey.new()
	release.keycode = KEY_A
	release.pressed = false
	root.push_input(release,true)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	root.push_input(wheel,true)
	root.push_input(InputEventMouseMotion.new(),true)
	await create_timer(MENU_SETTLE).timeout
	check(court.intro and court.intro.waiting_for_start,"重复按键、松开、滚轮和移动均不推进开场")
	await click(Vector2(640,280))
	await create_timer(MENU_SETTLE).timeout
	check(not court.intro and court.page.visible and court.game == null,"点击进入菜单不误点开始对战")
	await click(Vector2(95,680))
	check(court.screen == "home" and not court.intro and court.page.visible,"点击主菜单左下角不会重播开场")
	court.play_opening()
	await cancel()
	check(court.screen == "home" and court.intro and court.intro.waiting_for_start,"开场时 Esc 只跳到标题")
	await press_start(false)
	await create_timer(MENU_SETTLE).timeout
	check(not court.intro and court.page.visible,"普通字母键可进入菜单")
	court.play_opening()
	await create_timer(Film.TITLE_TIME+MENU_SETTLE).timeout
	check(court.intro and court.intro.waiting_for_start and not court.page.visible,"开场自然播放后停留在标题")
	check(court.intro.scene.castles.size() == 2 and court.intro.scene.soldiers.size() == 8,"双堡前列阵")
	await press_start(true)
	await create_timer(MENU_SETTLE).timeout
	check(not court.intro and court.page.visible,"手柄按键可进入菜单")
	court.play_opening()
	await press_start(true)
	check(court.intro and court.intro.waiting_for_start,"手柄可跳到标题")
	await click(Vector2(640,280))
	await create_timer(MENU_SETTLE).timeout
	check(not court.intro and court.game == null,"手柄跳过后点击不会穿透")
	court.start()
	var g = court.game
	var ending = g._front_hud.ending
	await cancel()
	check(court.screen == "battle" and not paused,"跳过对战入场不触发暂停")
	Engine.time_scale = 4.0
	g.confirm()
	g.deploy(g.slots[14],0,0)
	g.castles[1].hp = 1
	await g.order(g.slots[14],g.castles[1])
	check(g.result.visible and ending.playing and ending.shot == Film.Shot.VICTORY,"攻破红堡立即进入胜利演出")
	check(ending.scene.standard.team == 0 and not ending.scene.guard.fallen,"胜利展示我方战旗与剑士")
	check(not ending.report.visible and g.castles[1].collapse < 1.0,"先播放坍塌")
	await click(Vector2(238,500))
	check(g.stage == g.Stage.END and not ending.playing and ending.report.visible,"点击跳过不误触重开")
	g.refresh_ui()
	check(not ending.playing,"重复刷新不会重播")
	await click(Vector2(80,630))
	check(court.screen == "battle","结算屏蔽底层牌库按钮")
	await click(Vector2(238,500))
	check(g.stage == g.Stage.EXCHANGE and not g.result.visible and g.castles[1].hp > 0,"重新对战恢复城堡")
	await create_timer(1.3).timeout
	g.side = 1
	g.castles[0].hp = 0
	g.commit(1)
	check(ending.playing and ending.shot == Film.Shot.DEFEAT and not ending.report.visible,"第二局显示失败演出")
	check(ending.scene.standard.team == 0 and ending.scene.guard.fallen and ending.scene.sky.storm,"失败展示我方残旗与雨景")
	await create_timer(Film.ENDING_LENGTH+0.25).timeout
	check(not ending.playing and ending.report.visible,"结算自然结束")
	await click(Vector2(238,570))
	check(court.screen == "home" and court.game == null and not court.intro,"返回主菜单不强制重播")
	court.start(true)
	g = court.game
	await cancel()
	g.briefing.hide()
	g.castles[1].hp = 0
	g.commit(1)
	await cancel()
	check(court.screen == "battle" and g.result_title.text == "演练完成","跳过演练结算不离开战场")
	await click(Vector2(238,500))
	check(court.game.scene_file_path == court.GAME.resource_path,"演练结束可进入正式对战")
	await create_timer(court.menu_music.fade_seconds+0.25,true,false,true).timeout
	check(not court.menu_music.playing,"从演练转入正式对战时主菜单音乐保持关闭")
	court.free()
	await process_frame
	print("Cinematic failures: ",failures)
	quit(failures)
