extends Resource

const Spell = preload("res://scripts/cards/spell.gd")
@export_group("法术卡")
@export var spells: Array[Spell] = [
	preload("res://resources/spells/fireball.tres"), preload("res://resources/spells/arrow_rain.tres"),
	preload("res://resources/spells/holy_light.tres"), preload("res://resources/spells/frost.tres"),
	preload("res://resources/spells/thunder.tres"), preload("res://resources/spells/field_aid.tres"),
	preload("res://resources/spells/shatter.tres")
]

@export_group("牌库")
@export_range(1, 30) var swordsman_count := 6
@export_range(1, 30) var archer_count := 6
@export_range(1, 30) var spearman_count := 6
@export_range(1, 8) var opening_hand := 5
@export_range(1, 8) var draw_per_round := 2
@export_range(1, 8) var hand_limit := 8
@export var allow_mulligan := true
@export var recycle := true

@export_group("行动力")
@export_range(1, 20) var starting_ap := 3
@export_range(0, 10) var growth := 1
@export_range(1, 20) var base_cap := 8
@export_range(0, 10) var reserve_cap := 2
@export_range(0, 20) var supply_cost := 2
@export_range(0, 8) var supply_limit := 1
@export_range(0, 20) var move_cost := 1

@export_group("布阵")
## 0 表示不限时。
@export_range(0, 300) var seconds := 0
@export var allow_undo := true
@export var attack_on_arrival := true

var axeman_count := 0
const AXEMAN = preload("res://resources/axeman.tres")

func counts() -> Array:
	var amounts := [swordsman_count, archer_count, spearman_count]
	for spell in spells:
		amounts.append(spell.copies if spell else 0)
	if axeman_count > 0:
		amounts.append(axeman_count)
	return amounts
