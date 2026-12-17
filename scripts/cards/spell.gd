extends Resource

enum Effect { FIRE, RAIN, HEAL, FROST, THUNDER, FIELD_AID, SHATTER, WIND, HOLY_SHIELD }
const TITLES := ["火球术", "箭雨", "圣光术", "冰冻术", "雷鸣击", "战地医援", "碎冰", "侧风", "圣盾术"]
const TINTS := [Color("#ff8856"), Color("#ffd27b"), Color("#72f6ac"), Color("#80eaff"),
	Color("#d8a3ff"), Color("#a9ef75"), Color("#b8caff"), Color("#8ce6d4"), Color("#ffdd88")]

@export var effect: Effect
@export_range(0, 20) var cost := 2
## -1 时，附着沿用直接施法的费用。
@export_range(-1, 20) var attachment_cost := -1
## 基础伤害、治疗量或冻结持续时间，取决于法术效果。
@export_range(1, 999) var power := 15

func attachment_price() -> int:
	return cost if attachment_cost < 0 else attachment_cost

func attachment_action() -> int:
	const Tactics = preload("res://scripts/cards/tactics.gd")
	match effect:
		Effect.HEAL: return Tactics.WOUND
		Effect.HOLY_SHIELD: return Tactics.JUDGMENT
		Effect.SHATTER: return Tactics.ICE_ARMOR
		Effect.THUNDER: return Tactics.LIGHTNING
		Effect.FIELD_AID: return Tactics.SEAL
		Effect.WIND: return Tactics.GUST
	return Tactics.FIRE + effect if effect <= Effect.FROST else Tactics.NONE

func attaches_to_enemy() -> bool:
	return effect in [Effect.HEAL, Effect.FIELD_AID, Effect.HOLY_SHIELD]

func supports_attachment() -> bool:
	return attachment_action() >= 0

func card_preview() -> String:
	if effect == Effect.HOLY_SHIELD:
		return "抵挡 1 次"
	if effect == Effect.WIND:
		return "位移 1 格"
	return ["伤害", "整行伤害", "治疗", "冻结", "范围伤害", "群疗", "伤害"][effect] + " " + str(power)

func summary() -> String:
	if effect == Effect.HOLY_SHIELD:
		return "圣盾抵挡下次伤害"
	if effect == Effect.WIND:
		return "上下平移 1 格"
	if effect == Effect.FIRE:
		return "伤害 %d，结算后解冻" % power
	return ["伤害 %d", "整行伤害 %d", "治疗 %d", "冻结 %d 个行动阶段",
		"田字格伤害 %d，有护盾值时 +2", "田字格治疗 %d", "基础伤害 %d，冻结时翻倍"][effect] % power

func instruction() -> String:
	if effect == Effect.HOLY_SHIELD:
		return "为一名友军施加圣盾，完全抵挡下一次伤害"
	if effect == Effect.WIND:
		return "选中一名敌兵，再选择其正上方或正下方的相邻空格，将其移至该格"
	return [
		"对一名敌军造成 %d 点伤害，结算后解除其冻结",
		"选择敌方一行，对行内每名敌军造成 %d 点伤害",
		"为伤兵恢复 %d 点生命，溢出部分转为最多 5 点护盾",
		"选中一名敌军，使其冻结 %d 个行动阶段",
		"选择田字格范围，对四格内每名敌军各造成 %d 点伤害，目标有护盾值时伤害 +2",
		"选择田字格范围，为四格内每名友军恢复最多 %d 点生命",
		"选中一名敌军，造成 %d 点伤害，目标处于冻结时伤害翻倍"
	][effect] % power

func overflow_shield(unit, amount := -1, decay := false) -> int:
	if effect != Effect.HEAL or not unit.can_heal():
		return 0
	var excess := clampi((power if amount < 0 else amount) - (unit.stats.max_hp - unit.hp), 0, 5)
	return unit.shield_gain(excess / 2 if decay else excess)

func heals() -> bool:
	return effect in [Effect.HEAL, Effect.FIELD_AID]

func uses_square() -> bool:
	return effect in [Effect.THUNDER,Effect.FIELD_AID]

func damage_to(unit) -> int:
	if effect == Effect.THUNDER and unit.shield > 0:
		return power + 2
	return power * 2 if effect == Effect.SHATTER and unit.frozen > 0 else power

func accepts(slot, team: int) -> bool:
	if effect == Effect.RAIN:
		return slot.team != team
	if not slot.unit:
		return false
	if effect == Effect.HOLY_SHIELD:
		return slot.unit.team == team and slot.unit.boon == preload("res://scripts/cards/tactics.gd").NONE
	if heals():
		return slot.unit.team == team and slot.unit.can_heal()
	return slot.unit.team != team
