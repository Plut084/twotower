extends SceneTree

var court
var role := 0
var played := false
var last := -1
var moved := false
var drew := false
var last_preview := -1

func _initialize():
	run.call_deferred()

func run():
	role = int(OS.get_cmdline_user_args()[0])
	court = load("res://scenes/court.tscn").instantiate()
	root.add_child(court)
	court.show_page("online")
	var link = court.link
	link.address.text = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 and OS.get_cmdline_user_args()[1] != "leave" else "127.0.0.1"
	link.connect_room(role)
	Engine.time_scale = 5
	while Time.get_ticks_msec() < 18000:
		await process_frame
		if "leave" in OS.get_cmdline_user_args():
			if court.game and role and link.phase == "opening":
				court.accept("leave")
				assert(court.screen == "home" and not link.peer)
				print("EXIT_OK")
				quit()
				return
			if not role and not link.peer and court.screen == "online":
				assert(not court.game and link.address.editable)
				print("DISCONNECT_OK")
				quit()
				return
		if not court.game or link.locked or last == link.revision:
			continue
		var g = court.game
		var o = g.orders
		if o.busy:
			continue
		last = link.revision
		print(last," ",link.phase," ",g.side," ",g.balance," ",g.mine.hand," ",g.army(0).size(),"/",g.army(1).size())
		Engine.time_scale = 5
		match link.phase:
			"opening":
				if role:
					g.swaps.append(0)
				g.confirm()
				g.confirm()
			"handover":
				if g.round_number == 1:
					assert(g.players[g.side].hand.size() == g.rules.opening_hand + 1, "双方同步首回合补牌")
				if last_preview >= 0:
					assert(g.overdraft == 0 and g.balance == last_preview + g.pass_value + g.transport_gain, "接权时结算蓄势、基础恢复和运输")
					assert(g.gauge.points + g.pending_transport == g.balance, "物资抵达前不增加可用火种")
			"play":
				last_preview = g.gauge.incoming
				assert(g.gauge.points == g.balance and g.gauge.used == g.overdraft)
				if g.round_number == 1 and not role and not played:
					g.deploy(g.slots[4],0)
					g.slots[4].unit.set_boon(g.Tactics.SUNDER)
					g.slots[4].unit.add_shield(13)
					g.deploy(g.slots[13],0)
					g.slots[13].unit.set_boon(g.Tactics.BLESS)
					g.slots[13].unit.add_shield(8)
					g.deploy(g.slots[7],15,0)
					g.deploy(g.slots[8],0)
					g.slots[8].unit.set_boon(g.Tactics.LIGHTNING)
					g.slots[8].unit.trigger_lightning(false,4)
				if g.round_number >= 2:
					assert(g.slots[7].unit.stats == g.Rules.PORTER)
					assert(g.gauge.incoming == g.overdraft, "联机蓄势不提前计入基础恢复")
					assert(g.slots[8].unit.lightning_attack and not g.slots[8].unit.lightning_move and g.slots[8].unit.shield==4)
					assert(g.slots[4].unit.boon == g.Tactics.SUNDER and g.slots[4].unit.shield == 13)
					assert(g.slots[13].unit.boon == g.Tactics.BLESS and g.slots[13].unit.shield == 8)
				if g.side != role:
					assert(g.advance.disabled)
					continue
				assert(g.can_input() and not g.advance.disabled)
				if g.round_number >= 3:
					if not role:
						g.deploy(g.slots[6],0,1)
						g.deploy(g.slots[5],0,0)
						g.slots[5].unit.set_boon(g.Tactics.BLESS)
						g.slots[5].unit.add_shield(12)
						g.deploy(g.slots[12],12,1)
						g.deploy(g.slots[15],14,1)
						g.castles[0].hp = 1
						g.confirm()
					else:
						var attacker = g.slots[12]
						var priest = g.slots[15]
						if not g.spent_attack.has(attacker.unit):
							assert(g.can_step(attacker,g.slots[9]))
							g.order(attacker,g.slots[5])
							continue
						assert(not g.can_step(attacker,g.slots[9]) and not g.card_target(13,attacker))
						if not g.spent_attack.has(priest.unit):
							var fx = g.get_node("PixelField/Effects")
							var defender = g.slots[5].unit
							assert(fx.weapon == attacker.card_kind and not fx.blocked, "客端斧兵破盾应播放命中动画")
							assert(not defender.shielded() and defender.hp < defender.stats.max_hp, "破盾后应同步实际扣血")
							assert(g.balance == g.pass_value and g.can_pray(priest,attacker))
							g.order(priest,attacker)
							continue
						assert(g.balance == g.pass_value-g.Tactics.PRAYER_COST and g.can_step(priest,g.slots[16]))
						assert(g.can_strike(g.slots[6],g.castles[0]))
						g.order(g.slots[6],g.castles[0])
					continue
				if g.round_number == 2 and not moved:
					moved = true
					var origin = g.slots[11 if role else 0]
					var dest = g.slots[10 if role else 1]
					if g.can_step(origin,dest):
						g.order(origin,dest)
						continue
				if played and not drew:
					drew = true
					g.buy_card()
					continue
				if not played:
					played = true
					for i in g.mine.hand.size():
						if not g.rules.is_spell(g.mine.hand[i]):
							g.play_card(i,g.slots[0 if role == 0 else 11])
							break
					if last == link.revision and not link.locked:
						g.buy_card()
				else:
					g.confirm()
			"end":
				assert(g.result.visible and g.result_title.text == "红方获胜")
				assert(g.castles[0].hp == 0 and not g.can_input())
				var ending = g._front_hud.ending
				assert(ending.shot == (ending.Shot.VICTORY if role == 1 else ending.Shot.DEFEAT))
				assert(ending.scene.guard.side == role and ending.scene.standard.team == role)
				assert(ending.scene.standard.fallen == (role == 0))
				assert(not g.result.find_child("PlayAgain",true,false).visible)
				await create_timer(1.0 if role else 2.0).timeout
				print("DUEL_OK")
				quit()
				return
			"reveal":
				if not role:
					o.dealt[2] = o.MULLIGAN
				o.confirm_phase()
			"vote": o.vote(g.round_number == 2)
			"exchange":
				if not g.mine.hand.is_empty():
					o.instant.toggle(0)
				o.instant.advance()
			"result":
				if o.instant.visible:
					o.instant.advance()
				else:
					o.confirm_phase()
	print("DUEL_TIMEOUT ",link.phase," ",link.locked)
	quit(1)
