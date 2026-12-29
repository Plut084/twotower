extends SceneTree

var failures := 0
var capture := AudioEffectCapture.new()


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func energy() -> float:
	await create_timer(0.25,true,false,true).timeout
	var frames := capture.get_buffer(capture.get_frames_available())
	var level := 0.0
	for frame in frames:
		level += frame.length_squared()
	return level


func mouse(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	root.push_input(event,true)


func run() -> void:
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"ButtonTest")
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(bus,capture)
	var court = preload("res://scenes/court.tscn").instantiate()
	court.prefs_path = "res://.godot/button-test-%d.cfg" % Time.get_ticks_usec()
	court._card_catalog.deck_path = "res://.godot/button-deck-%d.cfg" % Time.get_ticks_usec()
	var player: ButtonAudio = court.get_node("ButtonAudio")
	player.bus = &"ButtonTest"
	root.add_child(court)
	court.close_opening()
	await create_timer(0.3).timeout
	var point := Vector2(640,298)
	mouse(point,true)
	var down := await energy()
	check(down > 0.01,"按下立即播放第一声")
	var drag := InputEventMouseMotion.new()
	drag.position = Vector2(20,20)
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(drag,true)
	mouse(drag.position,false)
	check(await energy() == 0.0 and court.screen == "home","移出按钮再松开不会播放确认声")
	mouse(point,true)
	check(is_equal_approx(await energy(),down),"长按期间只有第一声")
	mouse(point,false)
	var normal := await energy()
	check(court.screen == "street" and paused and normal > 0.01,"切页并暂停后仍能听到确认音")
	check(not player.card_sound and not player.barracks_sound and not player.hotspot_sound,"专用音效槽默认留空")
	var button := Button.new()
	court.page.add_child(button)
	button.button_down.emit()
	button.pressed.emit()
	check(await energy() == 0.0,"未标记的透明按钮不继承通用音效")
	ButtonAudio.set_kind(button,ButtonAudio.Kind.BUTTON)
	court.page.remove_child(button)
	court.page.add_child(button)
	button.pressed.emit()
	check(is_equal_approx(await energy(),normal),"动态按钮重新入树只播放一次")
	ButtonAudio.set_muted(button)
	button.button_down.emit()
	button.pressed.emit()
	check(await energy() == 0.0,"单键静音")
	ButtonAudio.set_muted(button,false)
	var original := player.default_sound
	var quiet := AudioStreamWAV.new()
	quiet.data = PackedByteArray([0,0,0,0])
	ButtonAudio.set_sound(button,quiet)
	button.button_down.emit()
	button.pressed.emit()
	check(await energy() == 0.0,"单段专用音覆盖两段通用音")
	player.default_sound = quiet
	ButtonAudio.set_sound(button,original)
	button.pressed.emit()
	check(is_equal_approx(await energy(),normal),"单键覆盖可独立发声")
	player.default_sound = original
	ButtonAudio.set_sound(button,player.default_down,original)
	button.button_down.emit()
	check(is_equal_approx(await energy(),normal),"可独立替换按下音")
	button.pressed.emit()
	check(is_equal_approx(await energy(),down),"可独立替换确认音")
	ButtonAudio.set_sound(button,null)
	button.pressed.emit()
	check(is_equal_approx(await energy(),normal),"恢复通用音效")
	button.pressed.emit()
	# 让音频线程先混出第一声的起音，再触发下一声。
	var first_frame := capture.get_frames_available()
	var deadline := Time.get_ticks_msec()+500
	while capture.get_frames_available() - first_frame < AudioServer.get_mix_rate()*0.07 and Time.get_ticks_msec() < deadline:
		await process_frame
	button.pressed.emit()
	var pair := await energy()
	check(pair > normal*1.8 and pair < normal*2.2,"快速连点两次播放两声，实测能量比 %.2f" % (pair/maxf(normal,0.001)))
	button.button_down.emit()
	button.pressed.emit()
	button.queue_free()
	check(absf(await energy() - (down+normal)) < 0.05*(down+normal),"轻点后按钮移除仍能完整播放两段")

	var barracks := Vector2(773,360)
	mouse(barracks,true)
	mouse(barracks,false)
	check(await energy() == 0.0 and court.screen == "prepare","点击兵营建筑无通用音")
	for item in court.page.find_children("*","BaseButton",true,false):
		if item.accessibility_name != "":
			check(player._sound(item,true) == player.default_down and player._sound(item,false) == original,"兵营按钮使用两段音效 " + item.accessibility_name)
	var minus := Vector2(321,215)
	var previous: Array = court._card_catalog.draft.duplicate()
	mouse(minus,true)
	mouse(minus,false)
	var minus_energy := await energy()
	check(absf(minus_energy - (down+normal)) < 0.05*(down+normal) and court._card_catalog.draft != previous,"兵营减牌刷新页面仍播放两段音效")
	court.back()
	court.show_page("cards",false)
	var tile: Button = court._card_catalog.tiles.values()[0]
	tile.button_down.emit()
	tile.pressed.emit()
	check(await energy() == 0.0,"图鉴卡牌无通用音")
	player.card_sound = original
	tile.pressed.emit()
	check(is_equal_approx(await energy(),normal),"卡牌可配置独立音效")
	player.card_sound = null
	court.back()
	court.street.travel(false)
	await create_timer(1.7,true,false,true).timeout
	capture.clear_buffer()
	var hand: Vector2 = court.game.hand_hitbox(0).get_center()
	mouse(hand,true)
	mouse(hand,false)
	check(await energy() == 0.0 and 0 in court.game.swaps,"起手换牌无通用音")
	player.card_sound = original
	mouse(hand,true)
	mouse(hand,false)
	check(is_equal_approx(await energy(),normal),"手牌使用预留的卡牌音效")
	player.card_sound = null
	court.game.restart.button_down.emit()
	court.game.restart.pressed.emit()
	check(court.screen == "pause" and await energy() > normal,"战场暂停按钮播放两段")
	court.free()
	paused = false
	AudioServer.remove_bus(bus)
	await create_timer(0.2).timeout
	print("Button audio failures: ",failures)
	quit(failures)
