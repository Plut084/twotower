extends Node

const GAME = preload("res://scenes/front.tscn")
const TRAINING = preload("res://scenes/training.tscn")
const Frame = preload("res://scripts/court/court_frame.gd")
const GOLD := Color("#ffdc93")
const PAPER := Color("#fff0ce")
const MUTED := Color("#c4c1d2")
const BLUE := Color("#90ddff")
const SPEEDS := [0.6,0.8,1.2]
const PREFS := "user://court.cfg"
@onready var page = $Menus/Page
var game
var link = preload("res://scripts/court/duel.gd").new()
var screen := ""
var catalog_origin := "home"
var speed := 1
var fullscreen := false
var hints := true
var font := SystemFont.new()
var title_font := SystemFont.new()
var rules
var tactics
var handover_minimum: int
var pass_points: int
var transition: Tween

var _card_catalog := preload("res://scripts/court/card_catalog.gd").new(self)
var _match_catalog
var _court_pages := preload("res://scripts/court/court_pages.gd").new(self)


func _ready() -> void:
	link.name = "Duel"
	add_child(link)
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Noto Sans CJK SC","sans-serif"])
	title_font.font_names = PackedStringArray(["STZhongsong","SimSun","Noto Serif CJK SC","serif"])
	title_font.font_weight = 900
	$Menus/Valley/Sky.scale = Vector2(1280,720) / $Menus/Valley/Sky.texture.get_size()
	var model = GAME.instantiate()
	rules = model.rules
	tactics = model.tactics
	handover_minimum = model.minimum
	pass_points = model.pass_value
	_card_catalog.load_cards(model)
	model.free()
	var cfg := ConfigFile.new()
	if cfg.load(PREFS) == OK:
		speed = clampi(cfg.get_value("game","speed",1),0,2)
		hints = cfg.get_value("game","hints",true)
		fullscreen = cfg.get_value("game","fullscreen",false)
		if fullscreen:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	show_page("home")
	var args := OS.get_cmdline_user_args()
	if "--lan-host" in args or "--lan-join-local" in args:
		show_page("online",false)
		link.connect_room(0 if "--lan-host" in args else 1)


func label(parent, value: String, rect: Rect2, px:=20, tint:=PAPER, align:=HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = value
	l.position = rect.position
	l.size = rect.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",tint)
	l.add_theme_color_override("font_outline_color",Color("#100d20"))
	l.add_theme_constant_override("outline_size",4)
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
	b.primary = primary
	b.accent = GOLD if primary else Color("#b59060")
	b.position = rect.position
	b.size = rect.size
	b.accessibility_name = value
	page.add_child(b)
	label(b,value,Rect2(Vector2.ZERO,rect.size),px,GOLD if primary else PAPER)
	b.pressed.connect(callback)
	return b


func nav(value: String, rect: Rect2, to: String, primary:=false):
	return button(value,rect,show_page.bind(to),primary)


func show_page(next: String, animate:=true) -> void:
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
	$Menus/Shade.visible = next != "home"
	for child in page.get_children():
		page.remove_child(child)
		child.queue_free()
	if transition:
		transition.kill()
	page.position.y = 0
	page.modulate.a = 1
	match next:
		"home": _court_pages.home()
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
		"quit","leave","restart": _court_pages.confirm_page(next)
	if animate and next != "battle":
		transition = page.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		transition.tween_property(page,"position:y",0.0,0.18).from(10.0)
		transition.tween_property(page,"modulate:a",1.0,0.16).from(0.0)


func start(training := false, online := false) -> void:
	drop_game()
	game = TRAINING.instantiate() if training else GAME.instantiate()
	if training:
		game.battle_requested.connect(start, CONNECT_DEFERRED)
	else:
		game.selected_deck = _card_catalog.counts.duplicate()
	if online:
		game.net = link
		game.local_team = link.team
	game.show_details = hints
	game.menu_requested.connect(pause_game)
	game.catalog_requested.connect(show_page.bind("cards"))
	$Battle.add_child(game)
	_match_catalog = preload("res://scripts/court/card_catalog.gd").new(self)
	_match_catalog.load_cards(game,true)
	show_page("battle")


func drop_game() -> void:
	if game:
		if game.net:
			link.stop()
		$Battle.remove_child(game)
		game.queue_free()
		game = null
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
		"prepare": show_page("cards")
		"cards": show_page(catalog_origin)
		"battle": pause_game()
		"pause": show_page("battle")
		"leave": show_page("battle" if game.net else "pause")
		"home": show_page("quit")
		_: show_page("pause" if game else "home")


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()


func accept(which: String) -> void:
	match which:
		"restart": start(game.scene_file_path == TRAINING.resource_path)
		"leave":
			drop_game()
			show_page("home")
		"quit": get_tree().quit()


func change_setting(i: int) -> void:
	match i:
		0:
			fullscreen = not fullscreen
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		1: speed = (speed+1)%3
		2:
			hints = not hints
			if game:
				game.show_details = hints
	var cfg := ConfigFile.new()
	cfg.set_value("game","speed",speed)
	cfg.set_value("game","fullscreen",fullscreen)
	cfg.set_value("game","hints",hints)
	cfg.save(PREFS)
	show_page("settings",false)
