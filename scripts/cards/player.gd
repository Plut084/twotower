extends Node

signal recycled
signal overflowed(kind: int, index: int)

const Rules = preload("res://scripts/cards/battle_rules.gd")
var rules: Rules
var starting_counts: Array[int] = []
var deck: Array[int] = []
var hand: Array[int] = []
var discard: Array[int] = []

func reset(config: Rules, selected: Array = []) -> void:
	rules = config
	deck.clear()
	hand.clear()
	discard.clear()
	starting_counts.assign(selected if rules.valid(selected) else rules.counts())
	for kind in starting_counts.size():
		for copy in starting_counts[kind]:
			deck.append(kind)
	deck.shuffle()

func drawable_count() -> int:
	return deck.size() + (discard.size() if rules.recycle else 0)


func exchange_limit() -> int:
	return mini(hand.size(),drawable_count())


# 先取完整批牌，再处理入手与溢出，确保同一张牌不会在本批反复抽取。
func receive(batch: Array[int]) -> Array[int]:
	var kept := clampi(rules.hand_limit-hand.size(),0,batch.size())
	hand.append_array(batch.slice(0,kept))
	var excess := batch.slice(kept)
	discard.append_array(excess)
	for i in excess.size():
		overflowed.emit(excess[i],i)
	return excess


func draw_cards(count: int) -> Array[int]:
	var batch: Array[int] = []
	for i in count:
		if deck.is_empty() and rules.recycle and not discard.is_empty():
			deck.append_array(discard)
			discard.clear()
			deck.shuffle()
			recycled.emit()
		if deck.is_empty():
			break
		batch.append(deck.pop_back())
	return receive(batch)


func recover_cards(count: int) -> Array[int]:
	var batch: Array[int] = []
	for i in mini(count,discard.size()):
		batch.append(discard.pop_at(randi_range(0,discard.size()-1)))
	return receive(batch)


func troop_indices() -> Array:
	return range(deck.size()).filter(func(i): return not rules.is_spell(deck[i]))


func draw_troop() -> Array[int]:
	var candidates := troop_indices()
	if candidates.is_empty():
		return []
	var batch: Array[int] = [deck.pop_at(candidates.pick_random())]
	return receive(batch)


func redraw_hand() -> Array[int]:
	var count := hand.size()
	discard.append_array(hand)
	hand.clear()
	return draw_cards(count)


func exchange(indices: Array[int]) -> void:
	if indices.is_empty() or indices.size() > exchange_limit():
		return
	var held: Array[int] = []
	indices.sort()
	for i in range(indices.size() - 1, -1, -1):
		held.append(hand.pop_at(indices[i]))
	draw_cards(held.size())
	deck.append_array(held)
	deck.shuffle()
