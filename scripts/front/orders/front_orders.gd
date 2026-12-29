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
const ACTIONS := ["主动抽牌","部署士兵","直接施法","指令或附着","普通移动","主动攻击敌兵","攻城","反击","治疗"]
# 键表示触发行动，值为战势增减。战场军令不计次。
const MODIFIERS := [
	{SUPPLY:-1},{RECRUIT:-1},{CAST:-1},{COMMAND:-1},
	{MOVE:-1},{MOVE:1},{RECRUIT:-1,SUPPLY:1},{CAST:1,COMMAND:-1},
	{ATTACK:-1},{ATTACK:0},{RECRUIT:0},{COUNTER:0},{HEAL:0},{SIEGE:0},{RECRUIT:0},{MOVE:0},
	{ATTACK:0,SIEGE:0},{RECRUIT:1},{ATTACK:0,SIEGE:0},{RECRUIT:0},
	{CAST:-1,RECRUIT:1},{MOVE:1},{RECRUIT:-1},{SIEGE:0}
]
const DETAILS := {
	RESERVE: "主动攻击敌兵 [cost]消耗 −1\n当前已为 0，不返还战势",
	ASSAULT: "主动攻击敌兵时\n[damage]伤害 +5",
	PREPARE: "部署士兵时\n新兵 [shield]护盾 +6",
	RIPOSTE: "反击 [damage]伤害 +6",
	AID: "[heal]治疗量 +5\n群疗只加给失血最多者",
	BREACH: "攻城 [damage]伤害 +8",
	REGROUP: "部署士兵后抽 [cards]1 张牌",
	HASTE: "普通移动 [move]距离 +1 格",
	DESPERATE: "主动攻击 [damage]伤害 +8\n所受反击 [damage]伤害 +5",
	FORTIFY: "部署 [cost]战势消耗 +1\n新兵 [shield]护盾 +10",
	SHORTAGE: "主动攻击距离至少 2 格时\n[damage]伤害 −6",
	DRUM: "新兵可立即普通移动\n不能攻击或祈愈",
	HEAVY: "有护盾值的士兵普通移动时\n[cost]战势消耗 +1  [shield]护盾 +5",
	CONSCRIPT: "部署 [cost]战势消耗 −1\n新兵 [hp]生命 −8",
	SACRIFICE: "攻城 [damage]伤害 +12\n随后自身 [hp]生命 −8",
	FOG: "攻击、反击和祈愈\n最大[range]射程 −1，最低 1 格",
	RAIN: "普通移动最多 [move]1 格\n优先于移动距离加成",
	BAN: "[seal]禁止新法术附着\n仍可直接施法和下令",
	SUN: "所有 [heal]治疗量 +3",
	DECAY: "新获得的 [shield]护盾减半\n向下取整",
	MORALE: "主动攻击 [damage]伤害 +3",
	WALL: "城堡所受 [damage]伤害 −5\n最低为 0",
	ALONE: "上下左右无友军时\n攻击和反击 [damage]伤害 +4",
	MULLIGAN: "双方可换牌或全部保留\n补牌后将换出的牌洗回牌库",
	RESUPPLY: "双方各抽 [cards]2 张牌\n超出手牌上限的牌弃置",
	STOCKPILE: "双方各自抽牌\n补至手牌上限",
	REDRAW: "双方弃掉全部手牌\n再各自抽取等量的牌",
	RECOVER: "双方随机取回至多 [cards]2 张弃牌\n超出手牌上限的牌弃置",
	REVEAL: "双方展示全部手牌\n确认后隐藏",
	TRADE: "双方各随机选 [cards]1 张手牌\n与对方交换",
	ENLIST: "双方从各自牌库随机抽取\n[cards]1 张士兵牌，满手则弃置"
}

static func description(id: int) -> String:
	if DETAILS.has(id):
		return DETAILS[id]
	var lines := PackedStringArray()
	for action in MODIFIERS[id]:
		lines.append("%s [cost]战势消耗 %+d" % [ACTIONS[action],MODIFIERS[id][action]])
	return "\n或 ".join(lines)


const TINTS := [Color("#93dffa"), Color("#ffa98f"), Color("#ebc481")]

var instant := preload("res://scripts/front/orders/instant_orders.gd").new()
var prior_hand: Array[int] = []
var flare := Node2D.new()
var public_footer: Label
var dealt := [SUPPLY, RECRUIT, LIGHT]
var available := [[], []]
var red_agrees := false
var decided := false
var public_active := false
const EffectText = preload("res://scripts/presentation/effect_text.gd")
var faces: Array[EffectText] = []
var consent: Button
var decline: Button
var proceed: Button
var cards: Array[Panel] = []
const Emblem = preload("res://scripts/presentation/hud/order_emblem.gd")
var emblems: Array[Node2D] = []
var history := preload("res://scripts/front/orders/order_history.gd").new()
var active_round := 0
var seals: Array[Label] = []
var heading: Label
var hint: Label
var steps: Array[Label] = []
var sequence: Tween
var busy := false
const GOLD := Color("#ffdb8e")
const MUTED := Color("#a2aabe")
const CARD_ORIGIN := Vector2(192,168)
const CARD_SPACING := 309


func show_step(index: int) -> void:
	for i in steps.size():
		steps[i].add_theme_color_override("font_color",GOLD if i == index else MUTED)


func ornament(panel: Panel, tint: Color) -> void:
	# 旗面衬托军令图案，底部分隔线留给触发条件。
	panel.draw_rect(Rect2(2,2,274,56),Color(tint,0.1))
	panel.draw_rect(Rect2(91,58,96,80),Color(tint,0.12))
	for row in 6:
		panel.draw_rect(Rect2(91+row*8,138+row*4,96-row*16,4),Color(tint,0.12))
	panel.draw_rect(Rect2(24,262,230,1),Color(tint,0.28))


func card_label(front, panel: Panel, value: String, y: int, height: int, points: int, tint: Color) -> Label:
	var label := add_label(front,value,Rect2(0,y,278,height),points,tint)
	label.reparent(panel,false)
	return label


func build(front) -> void:
	net = front.net
	color = Color("#0d1024f7")
	size = Vector2(1280, 720)
	z_index = 20
	hide()
	history.build(front,self)
	visibility_changed.connect(history.sync_slots)
	heading = add_label(front,"",Rect2(240,40,800,64),34,GOLD)
	for i in 3:
		var step: Label = front.caption(["专属翻牌","公共表决","确认军令"][i],Rect2(184+i*156,64,120,36),17,MUTED)
		step.reparent(heading,false)
		steps.append(step)
	hint = add_label(front,"",Rect2(100,512,1080,40),19,front.PAPER)
	for i in 3:
		var panel := Panel.new()
		panel.position = CARD_ORIGIN + Vector2(i * CARD_SPACING,0)
		panel.size = Vector2(278,320)
		panel.pivot_offset = panel.size / 2
		var style: StyleBoxFlat = front.button_style(Color("#10132a").lerp(TINTS[i],0.045),TINTS[i])
		style.set_border_width_all(2)
		style.shadow_size = 5
		style.shadow_offset = Vector2(0,4)
		panel.add_theme_stylebox_override("panel",style)
		add_child(panel)
		cards.append(panel)
		emblems.append(Emblem.place(panel,0,Vector2(139,106),4))
		panel.draw.connect(ornament.bind(panel,TINTS[i]))
		card_label(front,panel,["蓝方专属","红方专属","双方公共"][i],14,42,20,TINTS[i])
		seals.append(card_label(front,panel,"令",72,64,38,TINTS[i]))
		faces.append(EffectText.place(panel,Rect2(15,164,248,96),front._battle_hud.font,"",19,front.PAPER))
		var footer := card_label(front,panel,"本轮首次满足条件时触发" if i < 2 else "双方同意后生效",267,42,16,TINTS[i])
		if i == 2:
			public_footer = footer
	consent = front.make_button("同意翻牌",Rect2(414,570,212,58))
	decline = front.make_button("拒绝翻牌",Rect2(654,570,212,58))
	proceed = front.make_button("开始行动",Rect2(514,570,252,58))
	for button in [consent,decline,proceed]:
		button.reparent(self,false)
		button.add_theme_font_size_override("font_size",20)
		front.decorate(button,button != decline)
	consent.pressed.connect(vote.bind(true))
	decline.pressed.connect(vote.bind(false))
	proceed.pressed.connect(confirm_phase)
	add_child(flare)
	flare.draw.connect(draw_flare)
	flare.hide()
	add_child(instant)
	instant.setup(front,self)
	front.decorate(instant.confirm,true)
	instant.confirm.add_theme_font_size_override("font_size",19)
	instant.completed.connect(close_phase)


func add_label(front, value:String, rect:Rect2, font_size:int, tint:Color) -> Label:
	var label: Label = front.caption(value,rect,font_size,tint)
	label.reparent(self,false)
	return label


func reset_cards() -> void:
	if sequence:
		sequence.kill()
	flare.hide()
	show_step(0)
	heading.modulate = Color.WHITE
	hint.modulate = Color.WHITE
	for i in cards.size():
		cards[i].position = CARD_ORIGIN + Vector2(i * CARD_SPACING,0)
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
	hint.text = "先翻开专属军令，再表决公共军令。"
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
		var target := CARD_ORIGIN + Vector2(i * CARD_SPACING,0)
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
	show_step(1)
	hint.text = "是否翻开公共军令？一方拒绝即封存。"
	consent.show()
	decline.show()


func reveal(i: int) -> void:
	if i == 2 or (net and net.phase == "result"):
		show_step(2)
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
	show_step(2)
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
		public_footer.text = "本轮无公共效果"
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
