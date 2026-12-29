extends Node

const GAME = preload("res://scenes/front.tscn")
const TRAINING = preload("res://scenes/training.tscn")
const Frame = preload("res://scripts/court/ui/court_frame.gd")
const Cinematic = preload("res://scripts/presentation/cinematics/cinematic.gd")
const Music = preload("res://scripts/court/menu_music.gd")
const OPENING_FADE := 0.45
const TOWN_CROSSFADE := 2.0
const TO_BATTLE_OUT := 1.58
const TO_BATTLE_DELAY := 0.25
const TO_BATTLE_IN := 2.30
const FROM_BATTLE_FADE := 1.85
const FROM_BATTLE_DELAY := 0.68
const GOLD := Color("#ffdc93")
const PAPER := Color("#fff0ce")
const MUTED := Color("#c4c1d2")
const BLUE := Color("#90ddff")
const RED := Color("#ffa18d")
const SPEEDS := [0.6,0.8,1.2]
var prefs_path := "user://court.cfg"
@onready var page = $Menus/Page
@onready var menu_music: Music = $MenuMusic
@onready var street_music: Music = $StreetMusic
@onready var battle_music: Music = $BattleMusic
var _music_target: Music
var game
var link = preload("res://scripts/court/duel.gd").new()
var screen := ""
var catalog_origin := "home"
var speed := 1
var fullscreen := false
var hints := true
var font := SystemFont.new()
var bold := SystemFont.new()
var rules
var tactics
var overdraft_limit: int
var pass_points: int
var transition: Tween
var intro: Cinematic
var street

var _card_catalog := preload("res://scripts/court/catalog/card_catalog.gd").new(self)
var _match_catalog
var _court_pages := preload("res://scripts/court/court_pages.gd").new(self)


func _ready() -> void:
	link.name = "Duel"
	add_child(link)
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Noto Sans CJK SC","PingFang SC","sans-serif"])
	bold.font_names = font.font_names
	bold.font_weight = 700

	var model = GAME.instantiate()
	rules = model.rules
	tactics = model.tactics
	overdraft_limit = model.OVERDRAFT_LIMIT
	pass_points = model.pass_value
	_card_catalog.load_cards(model)
	model.free()
	var cfg := ConfigFile.new()
	if cfg.load(prefs_path) == OK:
		speed = clampi(cfg.get_value("game","speed",1),0,2)
		hints = cfg.get_value("game","hints",true)
		fullscreen = cfg.get_value("game","fullscreen",false)
		set_music_volume(int(cfg.get_value("audio","music_volume",100)))
		if fullscreen:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	show_page("home")
	var args := OS.get_cmdline_user_args()
	if "--lan-host" in args or "--lan-join-local" in args:
		show_page("online",false)
		link.connect_room(0 if "--lan-host" in args else 1)
	else:
		play_opening()


func play_opening() -> void:
	if intro or screen != "home":
		return
	page.hide()
	intro = Cinematic.new()
	$Menus.add_child(intro)
	intro.finished.connect(close_opening)
	intro.play(Cinematic.Shot.OPENING)


func close_opening() -> void:
	var animate := not intro.playing
	intro.hide()
	intro.queue_free()
	intro = null
	page.show()
	if animate:
		var delay := 0.0
		for item in page.get_children():
			if item is Button:
				var entry := item.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				entry.tween_property(item,"position:y",item.position.y,0.22).from(item.position.y+14).set_delay(delay)
				entry.tween_property(item,"modulate:a",1.0,0.2).from(0.0).set_delay(delay)
				delay += 0.025


func label(parent, value: String, rect: Rect2, px:=20, tint:=PAPER, align:=HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = value
	l.position = rect.position
	l.size = rect.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",bold if px>=24 else font)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",tint)
	l.add_theme_color_override("font_outline_color",Color("#100d20"))
	l.add_theme_constant_override("outline_size",3 if px>=20 else 2)
	parent.add_child(l)
	return l


func frame(rect: Rect2, tint:=Color("#bd955f"), parent=page):
	var f := Frame.new()
	f.panel = true
	f.accent = tint
	f.position = rect.position
	f.size = rect.size
	parent.add_child(f)
	return f


func button(value: String, rect: Rect2, callback: Callable, primary:=false, px:=20):
	var b := Frame.new()
	ButtonAudio.set_kind(b,ButtonAudio.Kind.BUTTON)
	b.primary = primary
	b.accent = GOLD if primary else Color("#b59060")
	b.position = rect.position
	b.size = rect.size
	b.accessibility_name = value
	page.add_child(b)
	var title := label(b,value,Rect2(0,-1,rect.size.x,rect.size.y),px,GOLD if primary else PAPER)
	if primary:
		title.add_theme_font_override("font",bold)
	b.pressed.connect(callback)
	return b


func nav(value: String, rect: Rect2, to: String, primary:=false):
	return button(value,rect,show_page.bind(to),primary)


func switch_music(target: Music) -> void:
	if target == _music_target:
		return
	# 若上一次切换尚未结束，以当前仍占主导的曲目为准。
	var previous: Music
	for player in [menu_music, street_music, battle_music]:
		if player != target and player.playing and (not previous or player.fade_level > previous.fade_level):
			previous = player
	_music_target = target
	var entering := target == battle_music
	var leaving := previous == battle_music
	var fade_out := TOWN_CROSSFADE
	var fade_in := TOWN_CROSSFADE
	var delay := 0.0
	if not previous:
		fade_in = OPENING_FADE
	elif entering:
		fade_out = TO_BATTLE_OUT
		delay = TO_BATTLE_DELAY
		fade_in = TO_BATTLE_IN
	elif leaving:
		fade_out = FROM_BATTLE_FADE
		delay = FROM_BATTLE_DELAY
		fade_in = FROM_BATTLE_FADE

	# 连续切换时取消所有旧计划，包括尚未开始的延迟播放。
	for player in [menu_music, street_music, battle_music]:
		if player != target:
			player.fade_out(fade_out if player == previous else 0.20, entering or leaving)
	target.fade_in(fade_in, delay, null if entering or leaving else previous)


func show_page(next: String, animate:=true) -> void:
	if intro:
		close_opening()
	if next == "cards" and screen not in ["cards","prepare"]:
		catalog_origin = screen
	if next == "home" and link.peer:
		link.stop()
	screen = next
	get_tree().paused = game != null and next != "battle" and not game.net
	if game and game.net:
		game.set_process_input(next == "battle")
	Engine.time_scale = SPEEDS[speed] if next == "battle" and not game.net else 1.0
	$Menus.visible = next != "battle"
	$Menus/Valley.visible = game == null
	# 只在切换地点时换曲。兵营、图鉴和暂停菜单沿用所在地点的音乐。
	if game == null:
		switch_music(menu_music)
	elif next in ["street","battle"]:
		switch_music(street_music if next == "street" else battle_music)
	$Menus/Shade.visible = next not in ["home","street"]
	for child in page.get_children():
		page.remove_child(child)
		child.queue_free()
	if transition:
		transition.kill()
	page.position.y = 0
	page.modulate.a = 1
	match next:
		"home": _court_pages.home()
		"street": street.build_menu()
		"drill_ground": _court_pages.drill_ground()
		"arcane_tower": _court_pages.arcane_tower()
		"online": link.lobby()
		"pause": _court_pages.pause_menu()
		"settings": _court_pages.settings()
		"cards":
			if game and catalog_origin == "battle":
				_match_catalog.cards()
			else:
				_card_catalog.cards()
		"prepare": _card_catalog.prepare()
		"guide": _court_pages.guide()
		"quit","leave","restart","retreat": _court_pages.confirm_page(next)
	if animate and next != "battle":
		transition = page.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		transition.tween_property(page,"position:y",0.0,0.18).from(10.0)
		transition.tween_property(page,"modulate:a",1.0,0.16).from(0.0)


func start(training := false, online := false, from_street := false, retry_deck: Array = []) -> void:
	drop_game()
	game = TRAINING.instantiate() if training else GAME.instantiate()
	if training:
		game.battle_requested.connect(start, CONNECT_DEFERRED)
	else:
		game.waiting_at_barracks = from_street and not online
		# 重试沿用本场卡组。此后点击“再来一局”时，仍从兵营读取最新卡组。
		game.selected_deck = (_card_catalog.counts if retry_deck.is_empty() else retry_deck).duplicate()
	if online:
		game.net = link
		game.local_team = link.team
	game.show_details = hints
	game.menu_requested.connect(pause_game)
	game.catalog_requested.connect(show_page.bind("cards"))
	game.card_pressed.connect($ButtonAudio.play_card)
	$Battle.add_child(game)
	if not training:
		game.match_starting.connect(_prepare_deck)
		if not online:
			street = game.west_street
			street.activate(self)
	_match_catalog = preload("res://scripts/court/catalog/card_catalog.gd").new(self)
	_match_catalog.load_cards(game,true)
	show_page("street" if game.waiting_at_barracks else "battle")


func _prepare_deck() -> void:
	game.selected_deck = _card_catalog.counts.duplicate()
	# 「再来一局」复用战场和图鉴，开局时才切换到最新保存的卡组。
	if _match_catalog:
		_match_catalog.counts = game.selected_deck.duplicate()


func drop_game() -> void:
	if game:
		if game.net:
			link.stop()
		$Battle.remove_child(game)
		game.queue_free()
		game = null
		street = null
		_match_catalog = null


func pause_game() -> void:
	if screen != "battle":
		return
	if game.stage == game.Stage.END:
		drop_game()
		show_page("home")
		return
	if game.grabbed >= 0:
		game.clear_selection()
		game.refresh_ui()
	show_page("leave" if game.net else "pause")


func back() -> void:
	match screen:
		"street":
			if game.waiting_at_barracks:
				drop_game()
				show_page("home")
			else:
				street.travel(false)
		"drill_ground","arcane_tower": show_page("street")
		"prepare":
			if street:
				game.selected_deck = _card_catalog.counts.duplicate()
				show_page("street")
			else:
				show_page("cards")
		"cards": show_page(catalog_origin)
		"battle": pause_game()
		"pause": show_page("battle")
		"leave": show_page("battle" if game.net else "pause")
		"home": show_page("quit")
		_: show_page("pause" if game else "home")


func _input(event: InputEvent) -> void:
	if intro:
		return
	if street and street.handle_camera_input(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()


func accept(which: String) -> void:
	match which:
		"restart":
			if street:
				start(false,false,false,game.mine.starting_counts)
			else:
				start(true)
		"retreat":
			if not street or screen != "retreat" or street.sliding:
				return
			await street.pan_to(true)
			# 镜头抵达后再释放本局，避免未完成的行动在下一场继续执行。
			start(false,false,true)
		"leave":
			drop_game()
			show_page("home")
		"quit":
			for player in [menu_music, street_music, battle_music]:
				player.shutdown()
			# Let the audio thread release the stream before the engine shuts down.
			await get_tree().create_timer(AudioServer.get_time_to_next_mix()).timeout
			await get_tree().process_frame
			get_tree().quit()


func change_setting(i: int, value: int) -> void:
	match i:
		0:
			fullscreen = bool(value)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		1: speed = value
		2:
			hints = bool(value)
			if game:
				game.show_details = hints
	show_page("settings",false)
	page.get_node("Choice%d_%d" % [i,value]).grab_focus()
	save_settings()


func set_music_volume(percent: int) -> void:
	menu_music.volume_percent = percent
	street_music.volume_percent = percent
	battle_music.volume_percent = percent


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game","speed",speed)
	cfg.set_value("game","fullscreen",fullscreen)
	cfg.set_value("game","hints",hints)
	cfg.set_value("audio","music_volume",menu_music.volume_percent)
	var saved := cfg.save(prefs_path)
	var warning := page.get_node_or_null("SaveWarning")
	if warning:
		warning.visible = saved != OK
