extends Node

signal recycled
signal overflowed(kind: int, index: int)

const Rules = preload("res://scripts/cards/battle_rules.gd")
var rules: Rules
var starting_counts: Array[int] = []
var deck: Array[int] = []
var hand: Array[int] = []
var discard: Array[int] = []
var ap := 0
var base := 0
var reserve := 0
var supplies := 0
var overflow := 0

func reset(config: Rules) -> void:
	rules = config
	deck.clear()
	hand.clear()
	discard.clear()
	ap = 0
	starting_counts.assign(rules.counts())
	for kind in starting_counts.size():
		for copy in starting_counts[kind]:
			deck.append(kind)
	deck.shuffle()

func begin_round(number: int) -> void:
	base = mini(rules.base_cap, rules.starting_ap + (number - 1) * rules.growth)
	reserve = mini(ap, rules.reserve_cap)
	ap = base + reserve
	supplies = 0
	overflow = 0
	draw_cards(mini(rules.opening_hand, rules.hand_limit) if number == 1 else rules.draw_per_round)

func draw_cards(count: int) -> void:
	# 本次溢出的牌在抽取结束后再进入弃牌堆。
	var excess: Array[int] = []
	for i in count:
		if deck.is_empty() and rules.recycle:
			deck.append_array(discard)
			discard.clear()
			deck.shuffle()
			if not deck.is_empty():
				recycled.emit()
		if deck.is_empty():
			break
		var kind: int = deck.pop_back()
		if hand.size() < rules.hand_limit:
			hand.append(kind)
		else:
			excess.append(kind)
	discard.append_array(excess)
	overflow += excess.size()
	for i in excess.size():
		overflowed.emit(excess[i], i)

func exchange(indices: Array[int]) -> void:
	var held: Array[int] = []
	indices.sort()
	for i in range(indices.size() - 1, -1, -1):
		held.append(hand.pop_at(indices[i]))
	draw_cards(held.size())
	deck.append_array(held)
	deck.shuffle()

func can_supply(reserved_spaces: int) -> bool:
	return supplies < rules.supply_limit and ap >= rules.supply_cost \
		and hand.size() + reserved_spaces < rules.hand_limit \
		and (not deck.is_empty() or (rules.recycle and not discard.is_empty()))

func supply(reserved_spaces: int) -> bool:
	if not can_supply(reserved_spaces):
		return false
	supplies += 1
	ap -= rules.supply_cost
	draw_cards(1)
	return true
