extends RefCounted

const Controller = preload("res://scripts/battle/battlefield.gd")
const Spell = preload("res://scripts/cards/spell.gd")

var battle: Controller


func _init(scene: Controller) -> void:
	battle = scene


func selected_spell() -> Spell:
	if battle.selected < 0:
		return null
	return battle.types[battle.blue.hand[battle.selected]] as Spell


func affected_slots(spell: Spell, slot) -> Array:
	if spell.effect == battle.Effect.FIELD_AID:
		var corner := board_position(slot)
		var square := battle.slots.filter(func(cell):
			var offset := board_position(cell) - corner
			return offset.x in [0,1] and offset.y in [0,1]
		)
		return square if square.size() == 4 else []
	if spell.hits_neighbors():
		var team: int = slot.unit.team if spell.heals() else 1 - slot.unit.team
		var center := board_position(slot)
		return battle.slots.filter(func(cell):
			var offset := (board_position(cell) - center).abs()
			return offset.x + offset.y <= 1 and spell.accepts(cell, team)
		)
	if spell.effect != battle.Effect.RAIN:
		return [slot]
	var start: int = slot.team * 9 + (slot.get_index() / 3) * 3
	return battle.slots.slice(start, start + 3)


func board_position(slot) -> Vector2i:
	return Vector2i(slot.team * 3 + slot.get_index() % 3, slot.get_index() / 3)


func queue_cast(side: int, kind: int, slot) -> void:
	var spell: Spell = battle.types[kind]
	# 单体法术绑定单位，箭雨锁定阵地上的一行。
	var anchor = slot if spell.effect in [battle.Effect.RAIN,battle.Effect.FIELD_AID] else slot.unit
	battle.casts[side].append({"side":side, "kind":kind, "anchor":anchor})


func cast_cells(cast: Dictionary) -> Array:
	var spell: Spell = battle.types[cast.kind]
	var slot = cast.anchor if spell.effect in [battle.Effect.RAIN,battle.Effect.FIELD_AID] else cast.anchor.get_parent()
	return battle.affected_slots(spell, slot)


func refresh_markers() -> void:
	battle.magic.markers.clear()
	if battle.stage == battle.Stage.PLAN:
		for cast in battle.casts[0]:
			for slot in cast_cells(cast):
				battle.magic.markers.append({"slot":slot, "effect":battle.types[cast.kind].effect})
	battle.magic.queue_redraw()
