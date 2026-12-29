extends AudioStreamPlayer

const PHRASE_SECONDS := 15.0 # 主菜单和后街都是 64 BPM，每四小节一个乐句。

@onready var _base_volume := volume_linear
var volume_percent := 100:
	set(value):
		volume_percent = clampi(value, 0, 100)
		_apply_volume()
var fade_level := 0.0
var _resume_position := 0.0
var _fade: Tween


func _apply_volume() -> void:
	volume_linear = _base_volume * fade_level * volume_percent / 100.0


func _set_fade(level: float) -> void:
	fade_level = level
	_apply_volume()


func _cancel_fade() -> void:
	if _fade:
		_fade.kill()
		_fade = null


func _resume(position: float) -> void:
	_set_fade(0.0)
	play(position)


func fade_in(seconds: float, delay := 0.0, sync_from: AudioStreamPlayer = null) -> void:
	_cancel_fade()
	if not stream:
		return
	_fade = create_tween().set_ignore_time_scale(true)
	# 折返时保留当前播放实例和推子位置，不重新起音。
	if not playing:
		var position := _resume_position
		if sync_from and sync_from.playing:
			var phase := fposmod(sync_from.get_playback_position(), PHRASE_SECONDS)
			position = floorf(position / PHRASE_SECONDS) * PHRASE_SECONDS + phase
		position = fposmod(position, stream.get_length())
		if delay > 0.0:
			_fade.tween_callback(_resume.bind(position)).set_delay(delay)
		else:
			_resume(position)
	_fade.tween_method(_set_fade, fade_level, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _save_and_stop() -> void:
	_resume_position = get_playback_position()
	stop()


func fade_out(seconds: float, staggered: bool) -> void:
	_cancel_fade()
	if not playing:
		return
	_fade = create_tween().set_ignore_time_scale(true)
	# 战斗曲与城内曲速度不同，提前压低旧曲，减少两段主旋律同时响起的时间。
	var ease_mode := Tween.EASE_IN_OUT if staggered else Tween.EASE_IN
	_fade.tween_method(_set_fade, fade_level, 0.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(ease_mode)
	_fade.tween_callback(_save_and_stop)


func shutdown() -> void:
	_cancel_fade()
	stop()
