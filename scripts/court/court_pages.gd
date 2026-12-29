extends RefCounted

const Controller = preload("res://scripts/court/court.gd")
const Mark = preload("res://scripts/presentation/cinematics/title_mark.gd")
const Icon = preload("res://scripts/court/ui/menu_icon.gd")
const VolumeSlider = preload("res://scripts/court/ui/volume_slider.gd")
const Emblem = preload("res://scripts/presentation/hud/order_emblem.gd")
const EffectText = preload("res://scripts/presentation/effect_text.gd")
const EffectIcons = preload("res://scripts/presentation/effect_icons.gd")

var court: Controller
var _dragging_volume := false


func _init(scene: Controller) -> void:
	court = scene


func divider(x: int, y: int, width: int, tint := Color("#55445a")) -> void:
	var rule := ColorRect.new()
	rule.color = tint
	rule.position = Vector2(x,y)
	rule.size = Vector2(width,1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	court.page.add_child(rule)


func _entry(title: String, art: String, rect: Rect2, action: Callable, hero := false) -> void:
	var compact := rect.size.x < 250
	var px := 28 if hero else (18 if compact else 22)
	var item = court.button(title,rect,action,hero,px)
	var text: Label = item.get_child(0)
	var offset := 34 if compact else (53 if hero else 44)
	text.position.x = offset
	text.size.x -= offset
	var cx := rect.size.x/2 - (px*title.length()+offset)/2 + 14
	Icon.add_to(item,art,Vector2(cx,rect.size.y/2-2),3 if hero else 2)
	if hero:
		item.hero = true
		text.add_theme_color_override("font_color",Color("#3a1b25"))
		text.add_theme_constant_override("outline_size",0)
	elif not compact:
		text.add_theme_font_override("font",court.bold)


func home() -> void:
	var title := Mark.new()
	title.position = Mark.HOME
	court.page.add_child(title)
	_entry("开始对战",Icon.SWORDS,Rect2(441,259,398,78),court.start.bind(false,false,true),true)
	_entry("联机对战",Icon.FLAGS,Rect2(452,351,376,62),court.show_page.bind("online"))
	_entry("新手教程",Icon.BOOK,Rect2(452,425,376,62),court.start.bind(true))
	_entry("卡牌一览",Emblem.ART[14],Rect2(452,506,182,60),court.show_page.bind("cards"))
	_entry("对战指南",Emblem.ART[6],Rect2(646,506,182,60),court.show_page.bind("guide"))
	_entry("游戏设置",Icon.GEAR,Rect2(468,654,164,50),court.show_page.bind("settings"))
	_entry("退出游戏",Icon.DOOR,Rect2(648,654,164,50),court.show_page.bind("quit"))


func drill_ground() -> void:
	_study_page("演武场","士兵指令","command",Rect2(125,102,94,129),Color("#d99952"))


func arcane_tower() -> void:
	_study_page("秘法塔","法术附着","attach",Rect2(240,107,77,124),Color("#ad8bdf"))


func _study_page(title: String, subject: String, key: String, region: Rect2, accent: Color) -> void:
	var panel = court.frame(Rect2(300,190,680,340),accent)
	var building := Sprite2D.new()
	building.texture = preload("res://assets/textures/west_street.png")
	building.region_enabled = true
	building.region_rect = region
	building.scale = Vector2(2,2)
	building.position = Vector2(133,170)
	panel.add_child(building)
	court.label(panel,title,Rect2(260,36,350,52),32,court.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	court.label(panel,"研习暂未开放",Rect2(260,90,350,32),18,court.MUTED,HORIZONTAL_ALIGNMENT_LEFT)
	var row = court.frame(Rect2(260,143,366,60),EffectIcons.ICONS[key][1],panel)
	EffectIcons.place(row,key,Rect2(18,10,40,40))
	court.label(row,subject,Rect2(76,0,270,60),21,court.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	court.button("返回后街  Esc",Rect2(560,434,366,56),court.back,true)


func pause_menu() -> void:
	var game = court.game
	var training: bool = game.scene_file_path == court.TRAINING.resource_path
	court.frame(Rect2(376,70,528,580))
	Icon.add_to(court.page,Icon.PAUSE,Vector2(553,136),3)
	court.label(court.page,"演练暂停" if training else "战局暂停",Rect2(573,106,180,58),32,court.GOLD)
	var summary := "第 %d 轮    ·    %s    ·    战势 %d" % [game.round_number,"蓝方" if game.side == 0 else "红方",game.balance]
	court.label(court.page,summary,Rect2(396,166,488,34),18,court.BLUE if game.side==0 else court.RED)
	court.nav("继续教程" if training else "继续对战",Rect2(434,244,412,62),"battle",true)
	court.nav("卡牌一览",Rect2(434,324,198,54),"cards")
	court.nav("对战指南",Rect2(648,324,198,54),"guide")
	court.nav("游戏设置",Rect2(434,392,412,54),"settings")
	divider(434,470,412)
	if court.street:
		court.nav("重新开始本场战斗",Rect2(434,494,198,50),"restart")
		court.nav("退出并返回后街",Rect2(648,494,198,50),"retreat")
	else:
		court.nav("重新演练" if training else "重新开局",Rect2(434,494,412,50),"restart")
	court.nav("返回主菜单",Rect2(434,556,412,50),"leave")


func confirm_page(which: String) -> void:
	var title := {"quit":"退出游戏","leave":"返回主菜单","restart":"重新开局"}
	var warning := "当前对局的进度将会丢失。"
	if which == "retreat":
		title.retreat = "退出并返回后街"
		warning = "本局进度将丢失。回到后街后可重新备战。"
	elif which == "restart" and court.street:
		title.restart = "重新开始"
		warning = "清空本局进度，沿用本场卡组，从第 1 轮重新发牌。"
	elif which == "leave" and court.game.net:
		title.leave = "退出联机对战"
		warning = "对战仍在进行，退出将结束双方的对局。"
	elif which == "restart" and court.game.scene_file_path == court.TRAINING.resource_path:
		title.restart = "重新演练"
		warning = "教程将从第一步重新开始。"
	court.frame(Rect2(350,210,580,300))
	court.label(court.page,title[which]+"？",Rect2(350,247,580,56),30,court.GOLD)
	court.label(court.page,"感谢游玩《双堡对阵》" if which == "quit" else warning,Rect2(380,310,520,42),19,court.MUTED)
	court.button("取消",Rect2(402,398,228,58),court.back)
	court.button(title[which],Rect2(650,398,228,58),court.accept.bind(which),true)


func heading(title: String) -> void:
	court.frame(Rect2(74,42,1132,636))
	var icon := 6 if court.screen=="guide" else (10 if court.screen=="prepare" else 14)
	Emblem.place(court.page,icon,Vector2(137,101),3)
	court.label(court.page,title,Rect2(174,74,368,54),30,court.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	court.button("返回   Esc",Rect2(987,78,168,50),court.back,false,17)
	divider(116,138,1048)


func settings() -> void:
	court.frame(Rect2(194,66,892,588))
	Icon.add_to(court.page,Icon.GEAR,Vector2(267,132),3)
	court.label(court.page,"游戏设置",Rect2(306,104,320,54),30,court.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	court.button("返回   Esc",Rect2(866,108,164,50),court.back,false,17)
	divider(246,176,788)
	var modes := [["窗口","全屏"],["慢速","标准","快速"],["关闭","开启"]]
	var selected := [int(court.fullscreen),court.speed,int(court.hints)]
	var descriptions := ["","影响动画和对手行动节奏","指向手牌或士兵时显示详情"]
	for i in modes.size():
		var y := 195 + 105*i
		var name: String = ["显示模式","战斗速度","悬停详情"][i]
		court.label(court.page,name,Rect2(254,y,300,70 if i==0 else 36),22,court.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
		if i > 0:
			court.label(court.page,descriptions[i],Rect2(254,y+39,300,28),16,court.MUTED,HORIZONTAL_ALIGNMENT_LEFT)
		var step: int = 456/modes[i].size()
		for j in modes[i].size():
			var label: String = modes[i][j]
			if i==1:
				label += " ×%.1f" % court.SPEEDS[j]
			var option = court.button(label,Rect2(586+step*j,y+6,step-12,58),court.change_setting.bind(i,j),j==selected[i],18)
			option.accessibility_name = name + " " + label + (" 已选中" if j==selected[i] else "")
			option.name = "Choice%d_%d" % [i,j]
			option.choice = true
		divider(246,y+87,788,Color("#2e334c"))
	_music_setting(510)
	var warning := court.label(court.page,"设置已生效，但未能保存到本机",Rect2(400,592,480,30),16,court.RED)
	warning.name = "SaveWarning"
	warning.hide()


func _music_setting(y: int) -> void:
	court.label(court.page,"音乐音量",Rect2(254,y,300,36),22,court.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	court.label(court.page,"开场、主菜单、后街与战斗",Rect2(254,y+39,300,28),16,court.MUTED,HORIZONTAL_ALIGNMENT_LEFT)
	var slider := VolumeSlider.new()
	slider.name = "MusicVolume"
	slider.accessibility_name = "音乐音量"
	slider.position = Vector2(586,y+6)
	slider.size = Vector2(352,58)
	slider.value = court.menu_music.volume_percent
	court.page.add_child(slider)
	var readout := court.label(court.page,"%d%%" % slider.value,Rect2(944,y,86,70),22,court.GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	slider.value_changed.connect(func(value: float):
		court.set_music_volume(roundi(value))
		readout.text = "%d%%" % value
		if not _dragging_volume:
			court.save_settings()
	)
	slider.drag_started.connect(func(): _dragging_volume = true)
	slider.drag_ended.connect(_finish_volume_drag.unbind(1))
	slider.tree_exiting.connect(_finish_volume_drag)


func _finish_volume_drag() -> void:
	if _dragging_volume:
		_dragging_volume = false
		court.save_settings()


func guide() -> void:
	heading("对战指南")
	var chapters := [
		[30,"攻破城堡","单人对战中你率领蓝方，从左向右进攻。将红方城堡生命降至 0 即可获胜。"],
		[38,"争夺战势","两军共用均衡之火。战势不足时最多借 %d 团。每借一团，敌军下轮就多 1 点战势来反攻。\n中央火炬借火后熄灭，换手时重燃。轮到你时恢复 %d 点战势，算上运输最多 5 点。" % [court.overdraft_limit,court.pass_points]],
		[14,"抽牌与换牌","开局点选要换掉的牌，再确认。从首回合起，每次轮到你行动时自动免费补 1 张。\n主动抽 1 张消耗 %d 战势。手牌上限 %d 张，满手时跳过自动补牌。" % [clampi(court.rules.supply_cost,1,5),court.rules.hand_limit]],
		[4,"部署与行军","将士兵放在己方后两列，按横竖步数计算，须距敌军至少 2 格。\n新兵下次接权后可行动。每阶段可先移动再攻击，各一次。主动攻击后本阶段不能再移动或突进。"],
		[8,"攻击与反击","点击己方士兵，再选目标。主动攻击敌兵和攻城都不消耗战势。\n若你在对方射程内，对方会免费反击，双方伤害同时结算。冻结的士兵无法反击。"],
		["command","战术指令","将士兵卡拖到友军身上下令。每张牌的两种用法基础消耗相同，军令可单独调整其中一种。\n[shield]坚守增加护盾，[range]援射增加射程，[move]突进还需选择落点。右键可取消选择。"],
		["attach","法术附着","法术卡可直接施法或附着。除 [attach]友军附着外，还有三种 [curse]敌军附着。\n圣光术 [wound]禁疗、战地医援 [seal]封魔、圣盾术 [judgment]圣裁。封魔阻止新的法术附着，士兵指令照常生效。"],
		[3,"军令翻牌","双方各抽一张专属军令。公共军令须双方同意，战场军令持续整轮，即时军令立即结算。"]]
	for i in chapters.size():
		var y := 148+i*62
		court.label(court.page,chapters[i][1],Rect2(178,y,130,62),20,court.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
		var bounds := Rect2(326,y,838,62)
		if chapters[i][0] is String:
			EffectText.Icons.place(court.page,chapters[i][0],Rect2(125,y+15,32,32))
			EffectText.place(court.page,bounds,court.font,chapters[i][2],17,court.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
		else:
			Emblem.place(court.page,chapters[i][0],Vector2(141,y+31),2)
			var copy := court.label(court.page,chapters[i][2],bounds,17,court.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
			copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			copy.add_theme_constant_override("line_spacing",1)
		if i<chapters.size()-1:
			divider(116,y+61,1048,Color("#292e47"))
