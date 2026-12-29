extends SceneTree

var court
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func press(title: String) -> void:
	for item in court.page.get_children():
		if item is Button and item.accessibility_name == title:
			item.pressed.emit()
			return
	check(false,"找不到按钮 " + title)


func run() -> void:
	court = preload("res://scenes/court.tscn").instantiate()
	court.prefs_path = "res://.godot/settings-test-%d.cfg" % Time.get_ticks_usec()
	var music := court.get_node("MenuMusic") as AudioStreamPlayer
	var base_volume := music.volume_linear
	root.add_child(court)
	court.close_opening()
	press("游戏设置")
	var volume := court.page.get_node("MusicVolume") as HSlider
	check(volume.value==100,"默认保留场景音乐音量")
	var playback := music.get_stream_playback()
	volume.grab_focus()
	volume.value = 40
	await create_timer(court.menu_music.fade_seconds+0.1).timeout
	await process_frame
	check(volume.has_focus() and music.get_stream_playback()==playback,"调节音量不重建页面或重播音乐")
	check(is_equal_approx(music.volume_linear,base_volume*0.4),"淡入完成后保持设定音量")
	volume.value = 0
	check(is_zero_approx(music.volume_linear),"音量为零时静音")
	volume.value = 35
	playback = null
	press("战斗速度 快速 ×1.2")
	press("悬停详情 关闭")
	var config := ConfigFile.new()
	check(config.load(court.prefs_path)==OK,"设置持久化")
	check(config.get_value("game","speed",-1)==2 and not config.get_value("game","hints",true),"保存各项设置")
	check(config.get_value("audio","music_volume",-1)==35 and court.page.get_node("MusicVolume").value==35,"其他选项保留音乐音量")
	check(court.page.get_node("Choice2_0").has_focus(),"切换选项后保留焦点")
	court.back()
	press("联机对战")
	court.link.address.text = "invalid"
	court.link.address.text_submitted.emit("invalid")
	check(not court.link.peer and court.link.address.editable and "IPv4" in court.link.notice.text,"错误地址可以重新输入")
	court.back()
	press("对战指南")
	await create_timer(0.25).timeout
	var content := Rect2(100,65,1080,590)
	for item in court.page.get_children():
		if item is Label:
			check(content.encloses(item.get_rect()),"指南文字越界 "+item.text)
			check(item.size.y<=62,"指南文字超过行高 "+item.text)
	court.back()
	press("开始对战")
	check(court.screen == "street" and paused, "单机对战先进入后街")
	press("前往战场")
	await create_timer(0.85).timeout
	check(not court.game.show_details and is_equal_approx(Engine.time_scale,court.SPEEDS[2]),"对战应用设置")
	court.pause_game()
	press("返回主菜单")
	press("取消")
	check(court.screen=="pause" and paused,"取消退出保留暂停状态")
	press("继续对战")
	check(court.screen=="battle" and not paused,"继续对战")
	await create_timer(0.75).timeout
	court.pause_game()
	press("游戏设置")
	court.page.get_node("MusicVolume").value = 0
	check(not music.playing,"暂停时调节音量不会启动菜单音乐")
	var prefs: String = court.prefs_path
	court.free()
	paused = false
	await process_frame
	court = preload("res://scenes/court.tscn").instantiate()
	court.prefs_path = prefs
	root.add_child(court)
	court.show_page("settings",false)
	await create_timer(court.menu_music.fade_seconds+0.1).timeout
	check(court.page.get_node("MusicVolume").value==0 and is_zero_approx(court.menu_music.volume_linear),"重启保留静音")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(court.prefs_path))
	court.free()
	# AudioServer releases the Ogg playback on the audio thread after the scene exits.
	await create_timer(0.25,true,false,true).timeout
	print("Court UI failures: ",failures)
	quit(failures)
