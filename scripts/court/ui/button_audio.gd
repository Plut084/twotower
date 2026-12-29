class_name ButtonAudio
extends AudioStreamPlayer

enum Kind { NONE, BUTTON, CARD, BARRACKS, HOTSPOT }
const KIND := &"ui_sound_kind"
const SOUND := &"ui_click_sound"
const MUTED := &"ui_click_muted"
const DOWN_TIME := &"ui_down_time"
const MIN_GAP_MS := 35

@export var default_down: AudioStream
@export var default_sound: AudioStream
@export var card_sound: AudioStream
@export var barracks_sound: AudioStream
@export var hotspot_sound: AudioStream


static func set_kind(button: BaseButton, kind: Kind) -> void:
	button.set_meta(KIND,kind)


static func set_sound(button: BaseButton, sound: AudioStream, down: AudioStream = null) -> void:
	# 单独指定确认音时不混入通用按下音。两段都清空时恢复原类别。
	button.set_meta(SOUND,[down,sound] if down or sound else null)


static func set_muted(button: BaseButton, muted := true) -> void:
	button.set_meta(MUTED,muted)


func _ready() -> void:
	var voices := AudioStreamPolyphonic.new()
	voices.polyphony = 6
	stream = voices
	play()
	get_tree().node_added.connect(_bind_button)
	for button in get_parent().find_children("*","BaseButton",true,false):
		_bind_button(button)


func _bind_button(node: Node) -> void:
	if not node is BaseButton or not get_parent().is_ancestor_of(node):
		return
	var callback := _on_pressed.bind(node)
	if not node.pressed.is_connected(callback):
		node.button_down.connect(_on_down.bind(node))
		node.pressed.connect(callback)


func _sound(button: BaseButton, down: bool) -> AudioStream:
	if button.get_meta(MUTED,false):
		return null
	if button.has_meta(SOUND):
		return button.get_meta(SOUND)[0 if down else 1]
	var kind: int = button.get_meta(KIND,Kind.NONE)
	if kind == Kind.BUTTON:
		return default_down if down else default_sound
	if not down:
		match kind:
			Kind.CARD: return card_sound
			Kind.BARRACKS: return barracks_sound
			Kind.HOTSPOT: return hotspot_sound
	return null


func _on_down(button: BaseButton) -> void:
	var sound := _sound(button,true)
	if sound:
		button.set_meta(DOWN_TIME,Time.get_ticks_msec())
		_play_sound(sound)


func _on_pressed(button: BaseButton) -> void:
	# 仅在确认时播放第二声。拖出取消也会发出 button_up。
	var sound := _sound(button,false)
	var start: int = button.get_meta(DOWN_TIME,-1)
	button.remove_meta(DOWN_TIME)
	if not sound:
		return
	var delay := start + MIN_GAP_MS - Time.get_ticks_msec()
	if start >= 0 and delay > 0:
		# 页面可能已销毁，计时只依赖常驻播放器。
		await get_tree().create_timer(delay/1000.0,true,false,true).timeout
	_play_sound(sound)


func play_card() -> void:
	_play_sound(card_sound)


func _play_sound(sound: AudioStream) -> void:
	if sound:
		var playback := get_stream_playback() as AudioStreamPlaybackPolyphonic
		playback.play_stream(sound)
