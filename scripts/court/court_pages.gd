extends RefCounted

const Controller = preload("res://scripts/court/court.gd")

var court: Controller


func _init(scene: Controller) -> void:
	court = scene


func home() -> void:
	var title := court.label(court.page,"双 堡 对 阵",Rect2(218,68,844,132),94,court.GOLD)
	title.add_theme_font_override("font",court.title_font)
	title.add_theme_constant_override("outline_size",16)
	title.add_theme_color_override("font_shadow_color",Color("#672f27"))
	title.add_theme_constant_override("shadow_offset_y",8)
	title.add_theme_constant_override("shadow_outline_size",14)
	court.label(court.page,"━━  ◆    T W I N    K E E P    ◆  ━━",Rect2(350,202,580,36),20,court.PAPER)
	court.button("开 始 对 战",Rect2(474,268,332,66),court.start,true,25)
	court.nav("联 机 对 战",Rect2(490,610,300,56),"online",true)
	var lesson = court.button("新 手 教 程",Rect2(490,346,300,56),court.start.bind(true))
	lesson.accent = court.BLUE
	court.nav("卡 牌 一 览",Rect2(490,412,300,56),"cards")
	court.nav("对 战 指 南",Rect2(490,478,300,56),"guide")
	court.nav("游 戏 设 置",Rect2(490,544,300,56),"settings")
	court.button("退出游戏",Rect2(1102,658,154,46),court.show_page.bind("quit"),false,17)


func pause_menu() -> void:
	court.frame(Rect2(405,58,470,604))
	court.label(court.page,"战 局 暂 停",Rect2(410,91,460,51),32,court.GOLD)
	court.label(court.page,"第 %d 轮   ◆   %s   ·   战势 %d" % [court.game.round_number,"蓝方" if court.game.side == 0 else "红方",court.game.balance],Rect2(420,146,440,32),17,court.MUTED)
	var items := ["继续对战","卡牌一览","对战指南","游戏设置","重新开局","返回主菜单"]
	if court.game.scene_file_path == court.TRAINING.resource_path:
		items[0] = "继续教程"
		items[4] = "重新演练"
	for i in items.size():
		court.nav(items[i],Rect2(478,201+i*70,324,54),["battle","cards","guide","settings","restart","leave"][i],i==0)


func confirm_page(which: String) -> void:
	court.frame(Rect2(374,222,532,276))
	var question := {"quit":"退出游戏？","leave":"返回主菜单？","restart":"重新开局？"}
	var warning := "当前对局的进度将会丢失。"
	if which == "leave" and court.game.net:
		question.leave = "退出联机对战？"
		warning = "对战仍在进行，退出将结束双方的对局。"
	court.label(court.page,question[which],Rect2(390,260,500,54),29,court.GOLD)
	court.label(court.page,"感谢游玩《双堡对阵》" if which == "quit" else warning,Rect2(390,319,500,38),19,court.MUTED)
	court.button("取消",Rect2(422,392,202,55),court.back)
	court.button("确定",Rect2(656,392,202,55),court.accept.bind(which),true)


func heading(title: String) -> void:
	court.frame(Rect2(74,42,1132,636))
	court.label(court.page,title,Rect2(119,76,600,54),32,court.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	court.button("返回   Esc",Rect2(987,78,168,50),court.back,false,17)


func settings() -> void:
	court.frame(Rect2(254,106,772,508))
	court.label(court.page,"游 戏 设 置",Rect2(264,143,752,52),32,court.GOLD)
	var speed_label := "%s  ×%.1f" % [["慢速","标准","快速"][court.speed],court.SPEEDS[court.speed]]
	var values := [["窗口模式","全屏模式"][int(court.fullscreen)],speed_label,"开启" if court.hints else "关闭"]
	for i in 3:
		var y := 228 + 88*i
		court.label(court.page,["显示模式","战斗速度","悬停详情"][i],Rect2(320,y,360,32),21,court.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
		court.label(court.page,["切换窗口与全屏显示","调整战斗动画和对手行动节奏","查看手牌与场上单位的详细信息"][i],Rect2(320,y+33,375,24),15,court.MUTED,HORIZONTAL_ALIGNMENT_LEFT)
		court.button("‹    %s    ›" % values[i],Rect2(720,y,234,56),court.change_setting.bind(i))
	court.button("返回   Esc",Rect2(510,515,260,54),court.back,true)


func guide() -> void:
	heading("对 战 指 南")
	var chapters := [
		["攻破城堡","你率领蓝方。向右推进，将红方城堡生命降至 0 即可获胜。"],
		["争夺战势","战势归零仍可行动。越过零点后换手，对手获得越线点数，至少 %d 点。" % court.handover_minimum],
		["抽牌与换牌","开局选牌可更换。抽 1 张消耗 %d 战势，上限 %d 张。空手接权免费补 1 张。" % [clampi(court.rules.supply_cost,1,5),court.rules.hand_limit]],
		["部署与行军","部署在己方后两列，须与敌兵至少相隔 2 格（按横竖步数）。新兵下次接权可移动、攻击各一次。"],
		["攻击与反击","点击己方单位再选目标。射程内会免费反击，伤害同时结算。冻结可阻止反击。"],
		["战术指令","坚守和援射花 %d 战势，突进花 %d 战势并需选落点。右键取消，主动让权给对方 %d 点。" % [court.tactics.command_cost,court.tactics.dash_cost,court.pass_points]],
		["法术附着","直施和附着分别计费，指向目标可预览。圣光术禁疗，战地医援封魔，圣盾术圣裁。封魔永久阻止新法术附着，仍可接受士兵指令。"],
		["军令翻牌","双方各抽一张专属军令。公共位须双方同意，战场军令持续整轮，即时军令立即结算。"]]
	for i in chapters.size():
		var y := 142 + i*63
		court.label(court.page,"◆  "+chapters[i][0],Rect2(122,y,190,54),21,court.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
		court.label(court.page,chapters[i][1],Rect2(305,y,868,54),17,court.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
