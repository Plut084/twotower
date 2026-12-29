extends "res://scripts/front/front.gd"

signal battle_requested

const Lessons = preload("res://scripts/training/training_lessons.gd")

@onready var briefing = $HUD/Briefing
@onready var coach = $HUD/Coach
@onready var beacon = $HUD/Beacon
@onready var mask: ColorRect = $HUD/FocusMask
var lesson := 0

var _training_overlay := preload("res://scripts/training/training_overlay.gd").new(self)


func build_hud() -> void:
	super.build_hud()
	_training_overlay.build_hud()
	orders.tutorial_ready.connect(_training_overlay.show_info.bind(true,4))


func begin_match() -> void:
	lesson = Lessons.Lesson.KEEP
	# 从牌库中取出并按发牌顺序置顶，保持每张卡的归属与数量。
	for player in players:
		var opening_cards := [0,1,types.find(Rules.CAVALRY),5,3,3] if player == blue else [0,1,2,3]
		for kind in opening_cards:
			player.deck.erase(kind)
		opening_cards.reverse()
		player.deck.append_array(opening_cards)
	castles[1].hp = types[0].attack + tactics.fire_damage
	super.begin_match()
	_training_overlay.show_info(true,0)


func begin_orders() -> void:
	orders.reset()
	if lesson == Lessons.Lesson.MARCH:
		orders.deal(self,true)
		await orders.finished


func replay() -> void:
	battle_requested.emit()


func can_confirm_lesson() -> bool:
	if stage == Stage.EXCHANGE:
		return lesson == Lessons.Lesson.KEEP and swaps == [3]
	return stage == Stage.PLAN and lesson in [Lessons.Lesson.YIELD_DRAW,Lessons.Lesson.PASS,Lessons.Lesson.REGROUP,Lessons.Lesson.YIELD_DASH]


func confirm() -> void:
	if briefing.visible or not can_confirm_lesson():
		return
	lesson += 1
	super.confirm()
	if lesson == Lessons.Lesson.DEPLOY:
		# 首回合可能已经自动抽到第二张火球术。
		if 3 in blue.deck:
			blue.deck.erase(3)
			blue.deck.append(3)
		status.text = "圣光术已换成火球术，换牌不消耗战势。"


func buy_card() -> void:
	if not briefing.visible and lesson == Lessons.Lesson.DRAW:
		super.buy_card()


func commit(cost: int) -> void:
	if side == 0:
		lesson += 1
	var before := balance
	super.commit(cost)
	if lesson == Lessons.Lesson.DRAW and side == 0 and balance != before and stage == Stage.PLAN:
		_training_overlay.show_info(true,3)


func choose_enemy_action() -> Dictionary:
	if lesson == Lessons.Lesson.MARCH and army(1).is_empty():
		return {"card":red.hand.find(0),"cell":slots[13]}
	if lesson == Lessons.Lesson.STRIKE:
		if slots[13].unit:
			return {"origin":slots[13],"cell":slots[12]}
		if can_strike(slots[12],slots[5]):
			return {"origin":slots[12],"cell":slots[5]}
	return {}


func refresh_ui() -> void:
	super.refresh_ui()
	if stage == Stage.EXCHANGE:
		status.hide()
	_training_overlay.warning = 0
	coach.visible = stage != Stage.END
	if stage == Stage.END:
		result_title.text = "演练完成"
		result_body.text = "已攻破红堡  ·  现在可以自由搭配手牌了"
		return
	advance.disabled = advance.disabled or not can_confirm_lesson()
	supply_button.disabled = supply_button.disabled or lesson != Lessons.Lesson.DRAW
	for button in [advance,supply_button]:
		button.modulate = Color("#9494a8") if button.disabled else Color.WHITE
	for i in cards.size():
		if stage == Stage.PLAN and blue.hand[i] != Lessons.STEPS[lesson][3]:
			cards[i].modulate = Color("#8586a2")
	_training_overlay.update_coach()


func inspect_piece(_index: int, _cell) -> void:
	details.hide()


func update_forecast(point: Vector2, over_card: int, cell) -> void:
	if stage == Stage.PLAN:
		if (over_card >= 0 and blue.hand[over_card] != Lessons.STEPS[lesson][3]) or (advance.disabled and advance.get_global_rect().has_point(point)):
			gauge.clear_preview()
			return
	super.update_forecast(point,over_card,cell)


func goal():
	if dash_origin:
		return slots[13]
	var index: int = Lessons.STEPS[lesson][5]
	return slots[index] if index >= 0 else null


func valid_destination(cell) -> bool:
	return stage == Stage.PLAN and cell != null and cell == goal() and super.valid_destination(cell)


func _process(delta: float) -> void:
	super._process(delta)
	_training_overlay.update(delta)


func _input(event: InputEvent) -> void:
	if not briefing.visible and orders.history.handles_pointer(event) and grabbed < 0:
		return
	if briefing.visible:
		if event is InputEventMouseButton and not briefing.get_global_rect().has_point(event.position) and not restart.get_global_rect().has_point(event.position):
			get_viewport().set_input_as_handled()
		return
	if coach.visible and _training_overlay.more.visible and event is InputEventMouseButton and not dragging and _training_overlay.more.get_global_rect().has_point(event.position) and grabbed < 0:
		return
	if stage not in [Stage.PLAN,Stage.EXCHANGE] or event is not InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		super._input(event)
		return
	if not event.pressed:
		var missed := dragging and not valid_destination(slot_at(event.position))
		super._input(event)
		if missed:
			_training_overlay.warn_player()
		return
	if restart.get_global_rect().has_point(event.position):
		return
	if _training_overlay.focus_box().has_point(event.position) and _training_overlay.focus_box().has_area():
		super._input(event)
		return
	# 两张火球术均可使用。
	for i in cards.size():
		if cards[i].visible and hand_hitbox(i).has_point(event.position) and blue.hand[i] == Lessons.STEPS[lesson][3]:
			super._input(event)
			return
	get_viewport().set_input_as_handled()
	_training_overlay.warn_player()
