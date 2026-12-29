extends Node

const PORT := 28761
const FIELDS := ["team","hp","shield","frozen","rooted","healing_blocked","sealed","frozen_during_attack","boon","lightning_move","lightning_attack"]
@onready var court = get_parent()
var game:
	get: return court.game
var peer: ENetMultiplayerPeer
var guest := 0
var team := 0
var guest_deck := []
var locked := false
var revision := 0
var phase := ""
var answers := {}
var notice: Label
var address: LineEdit
var room_buttons: Array[Button] = []
var deadline := 0
var report := ["",""]
var votes := ""

func _ready() -> void:
	multiplayer.connected_to_server.connect(joined)
	multiplayer.peer_disconnected.connect(disconnected)
	multiplayer.connection_failed.connect(failed)
	multiplayer.server_disconnected.connect(failed)

func lobby() -> void:
	const Icon = preload("res://scripts/court/ui/menu_icon.gd")
	court.frame(Rect2(204,92,872,536))
	Icon.add_to(court.page,Icon.FLAGS,Vector2(276,156),3)
	court.label(court.page,"局域网对战",Rect2(316,130,360,54),30,court.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	court.button("返回   Esc",Rect2(854,134,164,50),court.back,false,17)
	court._court_pages.divider(258,202,764)
	room_buttons.clear()
	for i in 2:
		var x := 258+404*i
		var tint: Color = court.BLUE if i==0 else court.RED
		var role := "蓝方  ·  房主先行" if i==0 else "红方  ·  加入对战"
		court.label(court.page,role,Rect2(x,226,360,42),22,tint)
		var caption := "创建房间" if i==0 else "加入房间"
		var button = court.button(caption,Rect2(x+28,375,304,56),connect_room.bind(i))
		button.accent = tint
		button.get_child(0).add_theme_font_override("font",court.bold)
		room_buttons.append(button)
	court.label(court.page,"创建后，把本机地址告诉对方。\n双方使用各自保存的卡组。",Rect2(258,277,360,78),17,court.MUTED)
	court.label(court.page,"房主 IPv4 地址",Rect2(690,267,304,32),16,court.MUTED,HORIZONTAL_ALIGNMENT_LEFT)
	address = LineEdit.new()
	address.placeholder_text = "同一台电脑双开可留空"
	address.accessibility_name = "房主 IPv4 地址"
	address.position = Vector2(690,304)
	address.size = Vector2(304,46)
	address.alignment = HORIZONTAL_ALIGNMENT_CENTER
	address.add_theme_font_override("font",court.font)
	address.add_theme_font_size_override("font_size",18)
	address.add_theme_color_override("font_color",court.PAPER)
	address.add_theme_color_override("font_placeholder_color",court.MUTED)
	for state in ["normal","focus","read_only"]:
		var input_style := StyleBoxFlat.new()
		input_style.bg_color = Color("#0a0f22")
		input_style.border_color = court.GOLD if state=="focus" else Color("#4f5977")
		input_style.set_border_width_all(2)
		address.add_theme_stylebox_override(state,input_style)
	address.text_submitted.connect(func(_ip: String): connect_room(1))
	court.page.add_child(address)
	court._court_pages.divider(258,466,764)
	notice = court.label(court.page,"请先创建房间，再从另一台设备或另一个窗口加入。",Rect2(258,480,764,66),17,court.BLUE)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	court.label(court.page,"局域网直连    ·    UDP %d" % PORT,Rect2(258,550,764,32),16,court.MUTED)


func _set_connecting(active: bool) -> void:
	address.editable = not active
	for i in room_buttons.size():
		var button := room_buttons[i]
		button.disabled = active
		button.get_child(0).text = ["等待对手加入…","连接中…"][i] if active and i==team else ["创建房间","加入房间"][i]
		button.modulate.a = 0.55 if active and i!=team else 1.0

func connect_room(role:int) -> void:
	if peer:
		return
	var ip := address.text.strip_edges()
	# Same-machine UDP can be filtered on a physical adapter. Keep it on loopback.
	if role and (ip.is_empty() or ip.to_lower() == "localhost" or ip in IP.get_local_addresses()):
		ip = "127.0.0.1"
		address.text = ip
	if role and (not ip.is_valid_ip_address() or ":" in ip):
		notice.add_theme_color_override("font_color",court.RED)
		notice.text = "请输入正确的房主 IPv4 地址"
		address.grab_focus()
		address.select_all()
		return
	team = role
	peer = ENetMultiplayerPeer.new()
	var error := peer.create_server(PORT,1) if role == 0 else peer.create_client(ip,PORT)
	if error != OK:
		peer = null
		notice.add_theme_color_override("font_color",court.RED)
		notice.text = "创建失败，UDP %d 可能已被占用。已有房间请直接加入。" % PORT if not role else "连接初始化失败，请检查地址"
		return
	multiplayer.multiplayer_peer = peer
	_set_connecting(true)
	notice.add_theme_color_override("font_color",court.BLUE)
	if role:
		notice.text = "正在连接本机房间…" if ip == "127.0.0.1" else "正在连接房主 %s…" % ip
		deadline = Time.get_ticks_msec()+10000
	else:
		var ips := PackedStringArray()
		for local in IP.get_local_addresses():
			if "." in local and ":" not in local and not local.begins_with("127.") and not local.begins_with("169.254."):
				ips.append(local)
		notice.text = "本机双开时，另一个窗口可留空加入。\n局域网地址    %s" % ["  /  ".join(ips.slice(0,3)) if not ips.is_empty() else "未检测到局域网地址"]

func _process(_delta:float) -> void:
	if deadline and Time.get_ticks_msec() > deadline:
		failed()

func stop() -> void:
	deadline = 0
	if peer:
		peer.close()
		peer = null
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	guest = 0
	guest_deck = []
	locked = false
	answers.clear()
	phase = ""
	revision = 0

func disconnected(id:int) -> void:
	if peer and (id == guest or id == 1):
		failed()

func failed() -> void:
	if not peer:
		return
	var was_playing:bool = game != null
	stop()
	if game:
		if game.stage == game.Stage.END:
			return
		court.drop_game()
		court.show_page("online")
	_set_connecting(false)
	notice.add_theme_color_override("font_color",court.RED)
	if was_playing:
		notice.text = "对方已离开或连接中断，可重新创建或加入房间"
	elif address.text == "127.0.0.1":
		notice.text = "未连接到本机房间，请先在另一个窗口创建房间"
	else:
		notice.text = "连接超时，请检查房主地址、网络及 UDP %d 端口" % PORT

func joined() -> void:
	notice.text = "已连接，正在同步卡组…"
	hello.rpc_id(1,court._card_catalog.counts)

@rpc("any_peer","reliable")
func hello(deck:Array) -> void:
	if not peer or team or guest or not court.rules.valid(deck):
		return
	guest = multiplayer.get_remote_sender_id()
	guest_deck = deck
	peer.refuse_new_connections = true
	start_guest.rpc_id(guest)
	court.start(false,true)
	game.card_discarded.connect(send_discard)
	print("LAN: blue ready")

func send_discard(owner:int,kind:int,point:Vector2) -> void:
	if peer:
		discard.rpc_id(guest,owner,kind,point)

@rpc("authority","reliable")
func discard(owner:int,kind:int,point:Vector2) -> void:
	if game:
		game.card_discarded.emit(owner,kind,point)

@rpc("authority","reliable")
func start_guest() -> void:
	deadline = 0
	locked = true
	court.start(false,true)

func submit(action:String,args:Array) -> void:
	if locked or not peer:
		return
	if action == "card":
		game._actions.remember_card(args[0])
	locked = true
	game.clear_selection()
	game._front_hud.refresh_ui()
	var o = game.orders
	if o.visible:
		o.consent.hide()
		o.decline.hide()
		o.proceed.hide()
		o.hint.text = "已确认，等待对方"
		o.instant.confirm.disabled = true
		o.instant.picking = false
		o.instant.note.text = "已确认，等待对方"
	if team:
		request.rpc_id(1,revision,action,args)
	else:
		accept(0,action,args)

@rpc("any_peer","reliable")
func request(version:int,action:String,args:Array) -> void:
	if not team and guest and multiplayer.get_remote_sender_id() == guest and version == revision:
		accept(1,action,args)

func accept(actor:int,action:String,args:Array) -> void:
	if answers.has(actor):
		return
	if phase == "play":
		if actor != game.side:
			return
		match action:
			"pass": game.change_side(game.pass_value)
			"draw":
				if game.can_draw(game.players[actor]):
					game.draw_for_momentum()
			"unit":
				if args.size() == 2 and valid_cell(args[0]) and args[1] is int and args[1] in range(19):
					var target = game.castles[1-actor] if args[1] == 18 else game.slots[args[1]]
					game._actions.order(game.slots[args[0]],target)
			"card": apply_card(actor,args)
		if phase == "play":
			# An invalid target must not leave the sender waiting.
			publish("play")
		return
	match phase:
		"opening","exchange":
			var player = game.players[actor]
			if action != "swap" or args.size() > player.exchange_limit():
				return
			var indices: Array[int] = []
			for i in args:
				if not i is int or i < 0 or i >= player.hand.size() or i in indices:
					return
				indices.append(i)
			answers[actor] = indices
		"vote":
			if action != "vote" or args.size() != 1 or not args[0] is bool:
				return
			answers[actor] = args[0]
		"reveal","result":
			if action != "ok":
				return
			answers[actor] = true
		_: return
	if answers.size() == 2:
		resolve_pair()

func valid_cell(index) -> bool:
	return index is int and index >= 0 and index < game.slots.size()

func apply_card(actor:int,args:Array) -> void:
	var hand = game.players[actor].hand
	if args.size() != 3 or not args[0] is int or args[0] < 0 or args[0] >= hand.size() or not valid_cell(args[1]):
		return
	var cell = game.slots[args[1]]
	var landing = game.slots[args[2]] if valid_cell(args[2]) else null
	if game.card_target(hand[args[0]],cell) and (not game.needs_landing(args[0],cell) or landing):
		game._actions.play_card(args[0],cell,landing)

func begin_orders() -> void:
	var o = game.orders
	var previous = o.dealt if o.active_round else []
	o.reset()
	report = ["",""]
	o.active_round = game.round_number
	o.dealt = o.draw_orders(previous)
	o.public_active = false
	publish("reveal")

func resolve_pair() -> void:
	var o = game.orders
	var instant = o.instant
	match phase:
		"opening","exchange":
			for i in 2:
				game.players[i].exchange(answers[i])
			game.swaps.clear()
			if phase == "opening":
				var kept:int = game.blue.hand.size()-answers[0].size()
				var drew:bool = game.draw_turn_card()
				game.stage = game.Stage.BATTLE
				game.handing_over = true
				publish("handover")
				game.animate_draw(kept)
				var battle = game
				await battle.banner.handover(0, battle.banner.handover_seconds, drew).finished
				if is_instance_valid(battle) and battle == game and peer:
					game.handing_over = false
					game.stage = game.Stage.PLAN
					publish("play")
			else:
				report = ["换牌 %d 张" % answers[0].size(),"换牌 %d 张" % answers[1].size()]
				publish("result")
		"reveal": publish("vote")
		"vote":
			votes = "蓝方%s   ·   红方%s" % ["同意" if answers[0] else "拒绝","同意" if answers[1] else "拒绝"]
			o.public_active = answers[0] and answers[1]
			var id:int = o.dealt[2]
			if o.public_active and id in o.INSTANT:
				if id == o.MULLIGAN:
					publish("exchange")
					return
				instant.kind = id
				if id == o.TRADE:
					instant.trade(false)
					report = ["交换 1 张","交换 1 张"]
				elif id != o.REVEAL:
					report = [instant.resolve(game.blue),instant.resolve(game.red)]
			publish("result")
		"result":
			o.finish_phase()


func publish_transition() -> bool:
	if not peer or game.orders.visible:
		return false
	var next:String = ["opening","play","busy","end"][game.stage]
	if game.handing_over:
		next = "handover"
	if next == phase:
		return false
	publish(next)
	return true

func publish(next:String) -> void:
	phase = next
	revision += 1
	answers.clear()
	locked = false
	game.clear_selection()
	game._front_hud.refresh_ui()
	show_phase()
	if phase == "end" and court.screen != "battle":
		court.show_page("battle")
	var o = game.orders
	var board := []
	for cell in game.slots:
		var u = cell.unit
		var data := {}
		if u:
			data.kind = cell.card_kind
			for key in FIELDS:
				data[key] = u.get(key)
			data.moved = game.moved.has(u)
			data.spent = game.spent_attack.get(u)
			data.new = game.newly_deployed.get(u)
		board.append(data)
	var visible_orders := [-1,-1,-1]
	if phase in ["vote","exchange","result"]:
		visible_orders = o.dealt.duplicate()
		if not o.public_active:
			visible_orders[2] = -1
	var expose:bool = phase == "result" and visible_orders[2] == o.REVEAL
	snapshot.rpc_id(guest,{
		"rev":revision,"phase":phase,"round":game.round_number,"side":game.side,
		"balance":game.balance,"overdraft":game.overdraft,"stage":game.stage,"cost":game.resolving_cost,
		"gain":game.resolving_gain,"transport":game.transport_gain,
		"siege":game.resolving_siege,"board":board,"hp":[game.castles[0].hp,game.castles[1].hp],
		"hand":game.red.hand,"deck":game.red.deck.size(),"discard":game.red.discard.size(),
		"opponent":game.blue.hand.size(),"pile":game.blue.deck.size(),
		"shown":game.blue.hand if expose else [],"available":o.available,"history":o.history.ids,
		"dealt":visible_orders,"votes":votes if phase == "result" else "","report":report if phase == "result" else []
	})

@rpc("authority","reliable")
func snapshot(state:Dictionary) -> void:
	if not team or not game or state.rev <= revision:
		return
	var first := revision == 0
	var replaced:int = game.swaps.size() if phase == "opening" else 0
	var before:int = game.red.hand.size()
	var previous_hand_size:int = game.players[state.side].hand.size()
	if first:
		print("LAN: red received match state")
	revision = state.rev
	phase = state.phase
	locked = false
	game.clear_selection()
	game.marked_cell = null
	game.marked_aid = null
	game.swaps.clear()
	game.round_number = state.round
	game.side = state.side
	game.balance = state.balance
	game.overdraft = state.overdraft
	game.stage = state.stage
	game.handing_over = phase == "handover"
	game.resolving_cost = state.cost
	game.resolving_gain = state.gain
	game.transport_gain = state.transport
	game.pending_transport = state.transport if game.handing_over else 0
	game.resolving_siege = state.siege
	game.red.hand.assign(state.hand)
	# Only sizes are sent for hidden piles. Remove any previous reveal before resizing.
	game.red.deck.clear()
	game.red.deck.resize(state.deck)
	game.red.discard.resize(state.discard)
	game.blue.hand.assign(state.shown)
	game.blue.hand.resize(state.opponent)
	game.blue.deck.clear()
	game.blue.deck.resize(state.pile)
	for i in 2:
		game.castles[i].hp = state.hp[i]
	game.moved.clear()
	game.spent_attack.clear()
	game.newly_deployed.clear()
	for i in game.slots.size():
		var cell = game.slots[i]
		var data = state.board[i]
		if cell.unit and (data.is_empty() or data.kind == cell.card_kind):
			var delta:int = (0 if data.is_empty() else data.hp) - cell.unit.hp
			if delta:
				game.effects.popup(cell.unit.global_position,"%+d" % delta,game.GOLD if delta < 0 else Color("#9effb9"),"damage" if delta < 0 else "heal")
		if data.is_empty():
			game.remove_unit(cell)
			continue
		if not cell.unit or cell.card_kind != data.kind or cell.unit.team != data.team:
			game.deploy(cell,data.kind,data.team)
		var u = cell.unit
		for key in FIELDS:
			u.set(key,data[key])
		u.refresh()
		if data.moved:
			game.moved[u] = true
		if data.spent != null:
			game.spent_attack[u] = data.spent
		if data.new != null:
			game.newly_deployed[u] = data.new
	var o = game.orders
	o.available = state.available
	o.history.ids = state.history
	o.dealt = state.dealt
	o.public_active = o.dealt[2] >= 0
	report = state.report
	votes = state.votes
	if phase == "end":
		if court.screen != "battle":
			court.show_page("battle")
		game.status.text = "蓝方获胜" if game.side == 0 else "红方获胜"
	show_phase()
	game.refresh_ui()
	o.history.sync_slots()
	if first or replaced or (state.hand.size() > before and phase != "result"):
		game.animate_draw(0 if first else before-replaced)
	if phase == "handover":
		game.show_transport()
		var drew:bool = game.players[game.side].hand.size() > previous_hand_size
		game.banner.handover(game.side, game.banner.handover_seconds, drew)

func show_phase() -> void:
	var o = game.orders
	var instant = o.instant
	var exchanged: int = instant.chosen.size()
	instant.clear()
	o.reset_cards()
	o.busy = false
	o.visible = phase in ["reveal","vote","exchange","result"]
	if not o.visible:
		return
	var immediate: bool = phase in ["exchange","result"] and o.public_active and o.dealt[2] in o.INSTANT
	var after_swap: bool = immediate and phase == "result" and o.dealt[2] == o.MULLIGAN
	o.heading.text = "第 %d 轮   ·   军令   ·   %s" % [game.round_number,"蓝方" if team == 0 else "红方"]
	o.consent.visible = phase == "vote"
	o.decline.visible = phase == "vote"
	o.proceed.visible = phase in ["reveal","result"]
	o.proceed.text = "确认翻牌" if phase == "reveal" else "准备行动"
	o.hint.text = "双方确认后翻开专属军令"
	o.public_footer.text = "双方同意后生效"
	o.public_footer.add_theme_color_override("font_color",o.TINTS[2])
	for i in 3:
		o.cards[i].modulate = Color.WHITE
		o.seals[i].text = "令"
		o.emblems[i].hide()
		o.faces[i].text = "等待揭晓" if i < 2 else "封存"
		if phase != "reveal" and (i < 2 or (o.public_active and (not immediate or after_swap))):
			o.reveal(i)
			o.cards[i].modulate = Color.WHITE
	if phase == "vote":
		o.prior_hand.assign(game.mine.hand)
		o.show_votes()
	elif immediate:
		o.present_instant(report if phase == "result" else [],after_swap,exchanged)
	elif phase == "result":
		o.hint.text = votes + ("   ·   公共军令生效" if o.public_active else "   ·   本轮封存")


# Only presentation is predicted. The next snapshot owns all rule changes.
@rpc("authority","reliable")
func cue(kind:String,index:int,dest:int,title:String,flag:bool,landing := -1) -> void:
	if not game or phase != "busy":
		return
	var actor := "蓝方" if game.side == 0 else "红方"
	if kind == "draw":
		game.banner.present(game.side,actor + title,0.72)
		return
	var origin = game.slots[index]
	if kind == "capture":
		game.show_capture(origin,flag,dest)
		return
	if kind == "card":
		var spell = game.types[dest]
		var token := revision
		await game._actions.present_card(dest,origin,title,flag).finished
		if not game or revision != token:
			return
		game._actions.clear_card_marker()
		if flag:
			game.magic.play(spell,game.affected_slots(spell,origin),game.side,game.slots[landing] if landing >= 0 else null)
		elif origin.unit:
			var action: int = game.effect_of(dest)
			if game.rules.is_spell(dest):
				origin.unit.motion.imbue(game.Tactics.COLORS[action])
			game.effects.popup_action(origin.to_global(Vector2(22,17)),action)
		return
	var target = game.slots[dest] if dest >= 0 else game.castles[1-game.side]
	if not origin.unit:
		return
	if kind == "move":
		game._actions.move_piece(origin,target,flag)
		return
	if kind == "pray":
		game.magic.play(preload("res://resources/spells/holy_light.tres"),[target],game.side,null,origin.unit)
		return
	var defender = target.unit if dest >= 0 else target
	if defender:
		var fx = game.effects
		var power: int = game.strike_power(origin.unit,target)
		var back: int = game.counter_power(origin,target) if flag else 0
		# 动作开始的快照仍带有护盾。先同步破盾表现，扣血仍由房主快照确认。
		if dest >= 0:
			game._actions.break_shields_before_strike(origin.unit,defender)
		fx.play(origin.unit,defender,power,flag,back,origin.unit.boon,true)
