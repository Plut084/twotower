extends AudioStreamPlayer

@export_range(0.0, 3.0, 0.05, "suffix:s") var fade_seconds := 0.45
@onready var _base_volume := volume_linear
var volume_percent := 100:
	set(value):
		volume_percent = clampi(value, 0, 100)
		_apply_volume()
var _fade_level := 0.0
var _active := false
var _fade: Tween


func _apply_volume() -> void:
	volume_linear = _base_volume * _fade_level * volume_percent / 100.0


func _set_fade(level: float) -> void:
	_fade_level = level
	_apply_volume()


func set_active(active: bool) -> void:
	if _active == active:
		return
	_active = active
	if _fade:
		_fade.kill()
	if active and not playing:
		_set_fade(0.0)
		play()
	_fade = create_tween().set_ignore_time_scale(true)
	_fade.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if active else Tween.EASE_IN)
	_fade.tween_method(_set_fade, _fade_level, 1.0 if active else 0.0, fade_seconds)
	if not active:
		_fade.tween_callback(stop)
