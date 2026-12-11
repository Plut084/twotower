extends ColorRect

signal finished

enum { SUPPLY, RECRUIT, CAST, COMMAND, MOVE }
const PERSONAL := [SUPPLY, RECRUIT, CAST, COMMAND]
const TITLES := ["补给令", "征兵令", "施法令", "号令", "轻装行军", "泥泞道路", "战时征调", "魔力乱流"]
const ACTIONS := ["主动抽牌", "部署士兵", "直接施法", "下令或附着", "普通移动"]
const MODIFIERS := [
	{SUPPLY: -1}, {RECRUIT: -1}, {CAST: -1}, {COMMAND: -1},
	{MOVE: -1}, {MOVE: 1}, {RECRUIT: -1, SUPPLY: 1}, {CAST: 1, COMMAND: -1}
]
const TINTS := [Color("#93dffa"), Color("#ffa98f"), Color("#ebc481")]

var dealt := [0, 1, 2]
var available := [[], []]
var red_agrees := false
var decided := false
var public_active := false
var faces: Array[Label] = []
var consent: Button
var decline: Button
var proceed: Button
var summary: Label


func build(front) -> void:
	color = Color("#111726f5")
	size = Vector2(1280, 720)
	z_index = 20
	hide()
	summary = front.caption("", Rect2(170,149,940,27),15,front.GOLD)
	add_label(front,"军令",Rect2(240,75,800,64),36,front.GOLD)
	add_label(front,"公共军令可能加费或减费。每方首次执行牌面任一行动时生效。",Rect2(240,145,800,42),19,front.PAPER)
	for i in 3:
		var panel := Panel.new()
		panel.position = Vector2(202 + i * 298, 225)
		panel.size = Vector2(278,205)
		panel.add_theme_stylebox_override("panel",front.button_style(Color("#202b3e"),TINTS[i]))
		add_child(panel)
		add_label(front,["蓝方专属","红方专属","双方公共"][i],Rect2(panel.position+Vector2(0,16),Vector2(278,36)),19,TINTS[i])
		faces.append(add_label(front,"",Rect2(panel.position+Vector2(0,62),Vector2(278,116)),22,front.PAPER))
	consent = front.make_button("同意翻牌",Rect2(425,490,200,52))
	decline = front.make_button("拒绝翻牌",Rect2(655,490,200,52))
	proceed = front.make_button("开始行动",Rect2(540,490,200,52))
	for button in [consent,decline,proceed]:
		button.reparent(self,false)
	consent.pressed.connect(vote.bind(true))
	decline.pressed.connect(vote.bind(false))
	proceed.pressed.connect(close_phase)


func add_label(front, value:String, rect:Rect2, font_size:int, tint:Color) -> Label:
	var label: Label = front.caption(value,rect,font_size,tint)
	label.reparent(self,false)
	return label


func reset() -> void:
	available = [[], []]
	hide()
	summary.text = ""


func deal(front) -> void:
	var pool := PERSONAL.duplicate()
	pool.shuffle()
	dealt = [pool.pop_back(), pool.pop_back()]
	pool.append_array(range(PERSONAL.size(), TITLES.size()))
	dealt.append(pool.pick_random())
	available = [[dealt[0]], [dealt[1]]]
	# 红方只根据公开局势投票。落后时愿意增加变化，领先时倾向保守。
	var hp_gap: int = front.castles[1].hp - front.castles[0].hp
	red_agrees = randf() < (0.8 if hp_gap < 0 else (0.4 if hp_gap > 0 else 0.65))
	decided = false
	public_active = false
	for i in 2:
		faces[i].text = face_text(dealt[i])
	faces[2].text = "封存\n双方同意后揭晓"
	consent.show()
	decline.show()
	proceed.hide()
	show()


func face_text(id:int) -> String:
	var lines := PackedStringArray([TITLES[id]])
	for action in MODIFIERS[id]:
		lines.append("%s %+d 战势" % [ACTIONS[action], MODIFIERS[id][action]])
	return "\n".join(lines)


func vote(agree:bool) -> void:
	if decided or not visible:
		return
	decided = true
	public_active = agree and red_agrees
	if public_active:
		for team_orders in available:
			team_orders.append(dealt[2])
		faces[2].text = face_text(dealt[2])
	else:
		faces[2].text = "本轮封存\n蓝方%s · 红方%s" % ["同意" if agree else "拒绝","同意" if red_agrees else "拒绝"]
	consent.hide()
	decline.hide()
	proceed.show()
	update_summary()


func close_phase() -> void:
	if visible and decided:
		hide()
		finished.emit()


func update_summary() -> void:
	var lines := PackedStringArray()
	for team in 2:
		var names := PackedStringArray()
		for id in available[team]:
			names.append(TITLES[id])
		lines.append("%s方 · %s" % ["蓝" if team == 0 else "红", "已用完" if names.is_empty() else "、".join(names)])
	summary.text = "本轮待触发军令     " + "      /      ".join(lines)


func price(base:int, team:int, action:int) -> int:
	var total := base
	for id in available[team]:
		total += int(MODIFIERS[id].get(action, 0))
	return maxi(0,total)


func consume(team:int, action:int) -> void:
	var changed := false
	for id in available[team].duplicate():
		if MODIFIERS[id].has(action):
			available[team].erase(id)
			changed = true
	if changed:
		update_summary()
