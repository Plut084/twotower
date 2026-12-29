extends SceneTree

var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func wait_real(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func run() -> void:
	var court = preload("res://scenes/court.tscn").instantiate()
	court.prefs_path = "res://.godot/music-test-%d.cfg" % Time.get_ticks_usec()
	root.add_child(court)
	court.close_opening()
	var menu = court.menu_music
	var street = court.street_music
	var battle = court.battle_music
	var phrase: float = menu.PHRASE_SECONDS
	var rng := RandomNumberGenerator.new()
	rng.seed = 612
	paused = true
	Engine.time_scale = 0.6
	await wait_real(court.OPENING_FADE+0.1)

	# 覆盖曲首、任意拍、乐句边界和整曲循环前的双向切换。
	for i in 4:
		var source = menu if i%2 == 0 else street
		var target = street if i%2 == 0 else menu
		var length: float = source.stream.get_length()
		var position: float = [0.01, rng.randf_range(15.0,length-1), 29.90, length-0.15][i]
		source.seek(position)
		await wait_real(0.06)
		court.switch_music(target)
		await wait_real(0.35)
		var delta: float = target.get_playback_position()-source.get_playback_position()
		check(absf(wrapf(delta,-phrase/2,phrase/2))<0.08,"乐句未对齐：%f" % position)
		check(source.playing and target.playing and not battle.playing,"城内双向交叉淡化")
		check(absf(source.fade_level**2+target.fade_level**2-1.0)<0.03,"交叉淡化曲线保持平稳")
		await wait_real(court.TOWN_CROSSFADE-0.25)
		check(not source.playing and is_equal_approx(target.fade_level,1.0),"淡化完成后只保留目的地音乐")

	# 延迟起音前立即反向，随后等待超过延迟时间，确认旧回调不会再启动。
	var playback: AudioStreamPlayback = menu.get_stream_playback()
	court.switch_music(battle)
	await wait_real(0.08)
	court.switch_music(menu)
	await wait_real(0.60)
	check(menu.get_stream_playback()==playback and not battle.playing,"取消进场后应保持原实例")
	playback = null

	court.switch_music(battle)
	await wait_real(court.TO_BATTLE_DELAY+court.TO_BATTLE_IN+0.15)
	check(not menu.playing and battle.playing,"主菜单直达战场")
	var battle_at := rng.randf_range(30.0,95.0)
	battle.seek(battle_at)
	await wait_real(0.1)
	court.switch_music(street)
	await wait_real(court.FROM_BATTLE_DELAY/2)
	check(battle.playing and not street.playing,"战鼓应先于口琴退场")
	await wait_real(court.FROM_BATTLE_FADE+court.FROM_BATTLE_DELAY/2+0.15)
	check(street.playing and not battle.playing,"返回后街完成")
	street.seek(37.25)
	await wait_real(0.1)
	court.switch_music(battle)
	await wait_real(court.TO_BATTLE_DELAY+0.3)
	var expected: float = battle_at+0.1+court.FROM_BATTLE_FADE+0.3
	check(absf(battle.get_playback_position()-expected)<0.20,"战场曲应从淡出完成处续播")
	court.set_music_volume(0)
	await wait_real(0.15)
	check(is_zero_approx(battle.volume_linear) and is_zero_approx(street.volume_linear),"过渡期间静音")
	court.set_music_volume(50)
	await wait_real(court.TO_BATTLE_IN)
	court.switch_music(street)
	await wait_real(court.FROM_BATTLE_DELAY+0.35)
	check(absf(street.get_playback_position()-(37.35+court.TO_BATTLE_OUT+0.35))<0.20,"后街曲应从淡出完成处续播")

	# 两曲重叠期间快速切到第三个地点，再折返。
	for target in [menu,street,battle,menu,street]:
		court.switch_music(target)
		await wait_real(rng.randf_range(0.06,0.35))
	await wait_real(2.7)
	check(street.playing and not menu.playing and not battle.playing,"快速切换后没有残留播放")
	check(is_equal_approx(street.fade_level,1.0),"最终曲目恢复正常音量")
	court.free()
	paused = false
	Engine.time_scale = 1.0
	await wait_real(0.25)
	print("Music transition failures: ",failures)
	quit(failures)
