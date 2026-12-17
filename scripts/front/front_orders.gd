extends ColorRect

signal finished
signal tutorial_ready

enum { SUPPLY, RECRUIT, CAST, COMMAND, MOVE, ATTACK, SIEGE, COUNTER, HEAL }
enum {
	LIGHT = 4, MUD, LEVY, TURBULENCE,
	RESERVE, ASSAULT, PREPARE, RIPOSTE, AID, BREACH, REGROUP, HASTE,
	DESPERATE, FORTIFY, SHORTAGE, DRUM, MANA, HEAVY, CONSCRIPT, SACRIFICE,
	FOG, RAIN, BAN, SUN, DECAY, MORALE, WALL, ALONE,
	MULLIGAN, RESUPPLY, STOCKPILE, REDRAW, RECOVER, REVEAL, TRADE, ENLIST
}
const PERSONAL := [SUPPLY, RECRUIT, CAST, COMMAND, RESERVE, ASSAULT, PREPARE, RIPOSTE, AID, BREACH, REGROUP, HASTE,
	LIGHT,MUD,LEVY,TURBULENCE,DESPERATE,FORTIFY,SHORTAGE,DRUM,MANA,HEAVY,CONSCRIPT,SACRIFICE]
const FIELD := [FOG,RAIN,BAN,SUN,DECAY,MORALE,WALL,ALONE]
const INSTANT_WEIGHT := 30
const INSTANT := [MULLIGAN,RESUPPLY,STOCKPILE,REDRAW,RECOVER,REVEAL,TRADE,ENLIST]
const TITLES := [
	"补给令","征兵令","施法令","号令","轻装行军","泥泞道路","战时征调","魔力乱流",
	"进攻令","强袭令","备战令","反击令","急救令","破城令","整军令","急行令",
	"背水一战","坚壁清野","箭矢短缺","战鼓擂动","魔力充盈","重甲负担","战地征召","破釜沉舟",
	"浓雾弥漫","暴雨倾盆","魔法禁区","圣光普照","护甲崩坏","战意高昂","城防加固","孤军奋战",
	"重整旗鼓","紧急补给","粮草充足","弃旧迎新","战场回收","情报公开","资源互换","精兵征召"
]
const ACTIONS := ["主动抽牌","部署士兵","直接施法","下令或附着","普通移动","攻击士兵","攻城","反击","治疗"]
# 键表示触发行动，值为战势增减。战场军令不计次。
const MODIFIERS := [
	{SUPPLY:-1},{RECRUIT:-1},{CAST:-1},{COMMAND:-1},
	{MOVE:-1},{MOVE:1},{RECRUIT:-1,SUPPLY:1},{CAST:1,COMMAND:-1},
	{ATTACK:-1},{ATTACK:0},{RECRUIT:0},{COUNTER:0},{HEAL:0},{SIEGE:0},{RECRUIT:0},{MOVE:0},
	{ATTACK:0,SIEGE:0},{RECRUIT:1},{ATTACK:0,SIEGE:0},{RECRUIT:0},
	{CAST:-1,RECRUIT:1},{MOVE:1},{RECRUIT:-1},{SIEGE:0}
]
const DETAILS := [
	"主动攻击敌兵少耗 1 战势","主动攻击敌兵伤害 +5","新部署士兵获得 6 护盾","反击伤害 +6",
	"治疗量 +5，群疗只加给\n缺失生命最多的一人","攻城伤害 +8","部署后抽 1 张牌","普通移动距离 +1",
	"主动攻击伤害 +8\n此次受到的反击伤害 +5","部署多耗 1 战势\n新兵获得 10 护盾","距离 ≥2 格的主动攻击\n伤害 −6","新兵可立即普通移动\n仍不能攻击或祈愈",
	"直接施法 −1 战势\n或部署 +1 战势","有护盾的士兵普通移动\n多耗 1 战势，获得 5 护盾","部署少耗 1 战势\n新兵初始生命 −8","攻城伤害 +12\n随后攻击者失去 8 生命",
	"最大射程 −1，最低为 1\n含反击和祈愈","普通移动最多 1 格","禁止法术附着\n仍可直接施法和下令","所有治疗量 +3",
	"获得的护盾值减半\n向下取整","主动攻击伤害 +3","城堡受伤 −5，最低为 0","无相邻友军时\n攻击和反击伤害 +4",
	"双方可任选手牌换牌\n也可全部保留","双方各抽 2 张牌\n超出上限直接弃置","双方各自将手牌\n补至手牌上限","双方弃掉全部手牌\n再抽取等量的牌",
	"双方从弃牌堆随机取回\n至多 2 张，溢出弃置","双方展示全部手牌\n确认后重新隐藏","双方随机交换\n各自的 1 张手牌","双方从牌库随机抽取\n1 张士兵牌，溢出弃置"
]

static func description(id: int) -> String:
	if id >= RESERVE:
		return DETAILS[id-RESERVE]
	var lines := PackedStringArray()
	for action in MODIFIERS[id]:
		lines.append("%s %+d 战势" % [ACTIONS[action],MODIFIERS[id][action]])
	return "\n".join(lines)


const TINTS := [Color("#93dffa"), Color("#ffa98f"), Color("#ebc481")]

var instant := preload("res://scripts/front/instant_orders.gd").new()
var prior_hand: Array[int] = []
var flare := Node2D.new()
var public_footer: Label
var dealt := [SUPPLY, RECRUIT, LIGHT]
var available := [[], []]
var red_agrees := false
var decided := false
var public_active := false
var faces: Array[Label] = []
var consent: Button
var decline: Button
var proceed: Button
var cards: Array[Panel] = []
const Emblem = preload("res://scripts/presentation/order_emblem.gd")
var emblems: Array[Node2D] = []
var history := preload("res://scripts/front/order_history.gd").new()
var active_round := 0
var seals: Array[Label] = []
var heading: Label
var hint: Label
var sequence: Tween
var busy := false


func ornament(panel: Panel, tint: Color) -> void:
	panel.draw_rect(Rect2(8,8,262,304),Color(tint,0.38),false,2)
	panel.draw_rect(Rect2(12,12,254,45),tint.darkened(0.68))
	panel.draw_rect(Rect2(12,58,254,2),tint)
	for x in [10,268]:
		for y in [10,310]:
			panel.draw_rect(Rect2(x-7,y-7,14,14),Color("#382437"))
			panel.draw_rect(Rect2(x-4,y-4,8,8),Color("#ffd688"))
	for y in range(61,169,4):
		var half := 46 if y < 145 else (169-y)*2
		panel.draw_rect(Rect2(139-half,y,half*2,4),tint.darkened(0.43))
		panel.draw_rect(Rect2(144-half,y,maxi(0,half*2-10),4),tint.darkened(0.67))
	for side in [-1,1]:
		for j in 5:
			panel.draw_rect(Rect2(136+side*(59+j*8),110-j*5,6,18-j*2),Color(tint,0.6-j*0.08))
	panel.draw_rect(Rect2(26,262,226,2),Color(tint,0.4))


func card_label(front, panel: Panel, value: String, y: int, height: int, points: int, tint: Color) -> Label:
	var label := add_label(front,value,Rect2(0,y,278,height),points,tint)
	label.reparent(panel,false)
	return label


func build(front) -> void:
	net = front.net
	color = Color("#111726f5")
	size = Vector2(1280, 720)
	z_index = 20
	hide()
	history.build(front,self)
	visibility_changed.connect(history.sync_slots)
	heading = add_label(front,"",Rect2(240,40,800,64),36,front.GOLD)
	hint = add_label(front,"",Rect2(100,508,1080,40),19,front.GOLD)
	for i in 3:
		var panel := Panel.new()
		panel.position = Vector2(192 + i * 309, 168)
		panel.size = Vector2(278,320)
		panel.pivot_offset = panel.size / 2
		var style: StyleBoxFlat = front.button_style(Color("#100f24").lerp(TINTS[i],0.065),TINTS[i])
		style.shadow_size = 10
		style.shadow_offset = Vector2(0,6)
		panel.add_theme_stylebox_override("panel",style)
		add_child(panel)
		cards.append(panel)
		emblems.append(Emblem.place(panel,0,Vector2(139,111),4))
		panel.draw.connect(ornament.bind(panel,TINTS[i]))
		card_label(front,panel,["蓝方专属","红方专属","双方公共"][i],14,42,20,TINTS[i])
		seals.append(card_label(front,panel,"令",76,64,38,TINTS[i]))
		faces.append(card_label(front,panel,"",168,92,19,front.PAPER))
		var footer := card_label(front,panel,["仅蓝方生效","仅红方生效","双方同意后生效"][i],264,42,15,TINTS[i])
		if i == 2:
			public_footer = footer
	consent = front.make_button("同意翻牌",Rect2(425,570,200,52))
	decline = front.make_button("拒绝翻牌",Rect2(655,570,200,52))
	proceed = front.make_button("开始行动",Rect2(540,570,200,52))
	for button in [consent,decline,proceed]:
		button.reparent(self,false)
	for button in [consent,proceed]:
		button.add_theme_stylebox_override("normal",front.button_style(Color("#64462c"),front.GOLD))
		button.add_theme_stylebox_override("hover",front.button_style(Color("#885d32"),front.PAPER))
	consent.pressed.connect(vote.bind(true))
	decline.pressed.connect(vote.bind(false))
	proceed.pressed.connect(confirm_phase)
	add_child(flare)
	flare.draw.connect(draw_flare)
	flare.hide()
	add_child(instant)
	instant.setup(front,self)
	instant.completed.connect(close_phase)


func add_label(front, value:String, rect:Rect2, font_size:int, tint:Color) -> Label:
	var label: Label = front.caption(value,rect,font_size,tint)
	label.reparent(self,false)
	return label


func reset_cards() -> void:
	if sequence:
		sequence.kill()
	flare.hide()
	heading.modulate = Color.WHITE
	hint.modulate = Color.WHITE
	for i in cards.size():
		cards[i].position = Vector2(192+i*309,168)
		cards[i].scale = Vector2.ONE
		cards[i].modulate = Color.WHITE


func reset() -> void:
	reset_cards()
	instant.clear()
	history.clear()
	active_round = 0
	available = [[], []]
	hide()
	if sequence:
		sequence.kill()
	busy = false


var net
var teaching := false


func draw_orders(previous: Array) -> Array:
	var pool := PERSONAL.filter(func(id): return id not in previous)
	pool.shuffle()
	var choices := INSTANT.filter(func(id): return id not in previous and instant.eligible(id))
	if choices.is_empty() or randi_range(1,100) > INSTANT_WEIGHT:
		choices = FIELD.filter(func(id): return id not in previous)
	return [pool[0],pool[1],choices.pick_random()]


func deal(front, tutorial := false) -> void:
	var previous := dealt if active_round > 0 else []
	reset()
	public_footer.text = "双方同意后生效"
	public_footer.add_theme_color_override("font_color",TINTS[2])
	active_round = front.round_number
	teaching = tutorial
	dealt = draw_orders(previous)
	prior_hand.assign(front.mine.hand)

	# 红方只根据公开局势投票。落后时愿意增加变化，领先时倾向保守。
	var hp_gap: int = front.castles[1].hp - front.castles[0].hp
	red_agrees = randf() < (0.8 if hp_gap < 0 else (0.4 if hp_gap > 0 else 0.65))
	if teaching:
		dealt = [COMMAND, CAST, RAIN]
		red_agrees = true
	decided = false
	public_active = false
	if sequence:
		sequence.kill()
	busy = true
	heading.text = "第 %d 轮   ·   军令" % front.round_number
	hint.text = "点击「确认翻牌」。" if teaching else "确认后，双方同时翻开专属军令。"
	consent.hide()
	decline.hide()
	proceed.hide()
	show()
	modulate.a = 0
	sequence = create_tween()
	sequence.tween_property(self,"modulate:a",1.0,0.26)
	sequence.parallel().tween_property(heading,"position:y",40.0,0.32).from(20.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for i in 3:
		emblems[i].hide()
		seals[i].text = "令"
		faces[i].text = "等待揭晓" if i < 2 else "封存"
		cards[i].modulate = Color.WHITE
		cards[i].scale = Vector2.ONE
		var target := Vector2(192 + i*309,168)
		cards[i].position = target + Vector2((i-1)*84,64)
		cards[i].modulate.a = 0
		var delay := 0.07*i
		sequence.parallel().tween_property(cards[i],"position",target,0.34).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		sequence.parallel().tween_property(cards[i],"modulate:a",1.0,0.22).set_delay(delay)
	sequence.tween_callback(show_confirmation)


func show_confirmation() -> void:
	busy = false
	proceed.text = "确认翻牌"
	proceed.show()


func confirm_phase() -> void:
	if net:
		net.submit("ok",[])
		return
	if busy or not visible or not proceed.visible:
		return
	if decided:
		close_phase()
		return
	busy = true
	proceed.hide()
	hint.text = ""
	sequence = create_tween()
	flip([0,1])
	sequence.tween_callback(ready_to_vote)


func ready_to_vote() -> void:

	busy = false
	if teaching:
		hint.text = ""
		tutorial_ready.emit()
		return
	show_votes()


func show_votes() -> void:
	hint.text = "是否揭晓公共军令？双方同意后才会生效。"
	consent.show()
	decline.show()


func reveal(i: int) -> void:
	if i == 2:
		public_footer.text = "战场军令 · 持续整轮"
		if dealt[i] in INSTANT:
			public_footer.text = "即时军令 · 立即结算"
			public_footer.add_theme_color_override("font_color",Color("#ff994d"))
	seals[i].text = ""
	emblems[i].kind = dealt[i]
	emblems[i].queue_redraw()
	emblems[i].show()
	faces[i].text = face_text(dealt[i])
	cards[i].modulate = Color(1.6,1.5,1.25)


func flip(indices: Array) -> void:
	for i in indices:
		sequence.parallel().tween_property(cards[i],"scale",Vector2(0.012,1.07),0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for i in indices:
		sequence.parallel().tween_callback(reveal.bind(i)).set_delay(0.13)
		sequence.parallel().tween_property(cards[i],"scale",Vector2.ONE,0.22).from(Vector2(0.012,1.07)).set_delay(0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		sequence.parallel().tween_property(cards[i],"modulate",Color.WHITE,0.24).from(Color(1.6,1.5,1.25)).set_delay(0.13)


func face_text(id:int) -> String:
	return TITLES[id] + "\n" + description(id)


func vote(agree:bool) -> void:
	if net:
		net.submit("vote",[agree])
		return
	if not consent.visible or busy or decided or not visible:
		return
	decided = true
	busy = true
	sequence = create_tween()
	hint.text = "蓝方%s   ·   红方%s" % ["同意" if agree else "拒绝","同意" if red_agrees else "拒绝"]
	public_active = agree and red_agrees
	if public_active and dealt[2] in INSTANT:
		consent.hide()
		decline.hide()
		present_instant()
		return
	elif public_active:
		flip([2])
	else:
		seals[2].text = "封"
		faces[2].text = "本轮封存"
		sequence.tween_property(cards[2],"scale",Vector2.ONE*0.94,0.09)
		sequence.parallel().tween_property(cards[2],"modulate",Color("#999ca8"),0.2)
		sequence.tween_property(cards[2],"scale",Vector2.ONE,0.12)
	consent.hide()
	decline.hide()
	sequence.tween_callback(vote_complete)


func vote_complete() -> void:
	proceed.text = "开始行动"
	busy = false
	proceed.show()


func draw_flare() -> void:
	for i in 24:
		var angle := TAU*i/24
		var pos := Vector2(cos(angle)*204,sin(angle)*232)
		var radius := 6 if i%3 == 0 else 3
		flare.draw_rect(Rect2(pos-Vector2.ONE*radius,Vector2.ONE*radius*2),GOLD_FX)
		flare.draw_line(pos*0.88,pos*0.94,GOLD_FX,2)


const GOLD_FX := Color("#ffce70")
const DOCK := Vector2(76,188)


func present_instant(report := [], after_swap := false, exchanged := 0) -> void:
	busy = true
	proceed.hide()
	var card := cards[2]
	if after_swap:
		card.position = DOCK
		heading.modulate.a = 0
		hint.modulate.a = 0
		for i in 2:
			cards[i].modulate.a = 0
		instant.start(dealt[2],report,exchanged)
		return
	if sequence:
		sequence.kill()
	sequence = create_tween()
	hint.text = "双方同意   ·   揭晓公共军令"
	sequence.tween_property(card,"position",Vector2(501,180),0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for item in [cards[0],cards[1],hint,heading]:
		sequence.parallel().tween_property(item,"modulate:a",0.0,0.23)
	sequence.tween_property(card,"scale",Vector2(0.015,1.16),0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	sequence.tween_callback(reveal.bind(2))
	sequence.tween_property(card,"scale",Vector2.ONE*1.16,0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sequence.parallel().tween_property(card,"modulate",Color.WHITE,0.32)
	sequence.tween_interval(0.62)
	flare.position = Vector2(640,340)
	sequence.tween_callback(flare.show)
	sequence.tween_property(flare,"scale",Vector2.ONE*1.5,0.42).from(Vector2.ONE*0.86).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	sequence.parallel().tween_property(flare,"modulate:a",0.0,0.42).from(1.0)
	sequence.parallel().tween_property(card,"modulate",Color(1.45,1.31,1.12),0.12)
	sequence.tween_callback(flare.hide)
	sequence.tween_property(card,"position",DOCK,0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	sequence.parallel().tween_property(card,"scale",Vector2.ONE,0.36)
	sequence.parallel().tween_property(card,"modulate",Color.WHITE,0.28)
	sequence.tween_callback(instant.start.bind(dealt[2],report,exchanged))


func close_phase() -> void:
	if visible and decided and not busy:
		busy = true
		proceed.hide()
		sequence = create_tween()
		sequence.tween_property(self,"modulate:a",0.0,0.32).set_trans(Tween.TRANS_SINE)
		for i in cards.size():
			var exit := cards[i].position + Vector2((i-1)*88,-64)
			sequence.parallel().tween_property(cards[i],"position",exit,0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		sequence.tween_callback(finish_phase)


func finish_phase() -> void:
	hide()
	instant.clear()
	available = [[dealt[0]], [dealt[1]]]
	if public_active and dealt[2] in FIELD:
		for team_orders in available:
			team_orders.append(dealt[2])
	history.ids = [dealt[0],dealt[1],dealt[2] if public_active else -1]
	history.sync_slots()
	finished.emit()


func active(team: int, id: int) -> bool:
	return id in available[team]


func triggers(id: int, action: int, qualified: bool) -> bool:
	return id < MODIFIERS.size() and MODIFIERS[id].has(action) and (qualified or id not in [HEAVY,SHORTAGE])


func price(base:int, team:int, action:int, qualified := false) -> int:
	var total := base
	for id in available[team]:
		if triggers(id,action,qualified):
			total += int(MODIFIERS[id][action])
	return maxi(0,total)


func consume(team:int, action:int, qualified := false) -> void:
	var changed := false
	for id in available[team].duplicate():
		if triggers(id,action,qualified):
			available[team].erase(id)
			changed = true
	if changed:
		history.sync_slots()
