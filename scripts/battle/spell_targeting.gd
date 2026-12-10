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
	if spell.effect != battle.Effect.RAIN:
		return [slot]
	var start: int = slot.team * 9 + (slot.get_index() / 3) * 3
	return battle.slots.slice(start, start + 3)


func queue_cast(side: int, kind: int, slot) -> void:
	var spell: Spell = battle.types[kind]
	# 单体法术绑定单位，箭雨锁定阵地上的一行。
	var anchor = slot if spell.effect == battle.Effect.RAIN else slot.unit
	battle.casts[side].append({"side":side, "kind":kind, "anchor":anchor})


func cast_cells(cast: Dictionary) -> Array:
	var spell: Spell = battle.types[cast.kind]
	var slot = cast.anchor if spell.effect == battle.Effect.RAIN else cast.anchor.get_parent()
	return battle.affected_slots(spell, slot)


func refresh_markers() -> void:
	battle.magic.markers.clear()
	if battle.stage == battle.Stage.PLAN:
		for cast in battle.casts[0]:
			for slot in cast_cells(cast):
				battle.magic.markers.append({"slot":slot, "effect":battle.types[cast.kind].effect})
	battle.magic.queue_redraw()
