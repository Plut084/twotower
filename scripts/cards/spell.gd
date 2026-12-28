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

func card_range(compact := false) -> String:
	match effect:
		Effect.RAIN: return "敌方整行" if compact else "敌方整行（横向 3 格）"
		Effect.THUNDER: return "敌军 2×2" if compact else "2×2 田字格内的敌军"
		Effect.FIELD_AID: return "友军 2×2" if compact else "2×2 田字格内的受伤友军"
		Effect.HEAL: return "受伤友军" if compact else "一名受伤友军"
		Effect.HOLY_SHIELD: return "友军单体" if compact else "一名没有强化效果的友军"
	return "敌军单体" if compact else "一名敌军"

func catalog_value() -> String:
	match effect:
		Effect.HEAL, Effect.FIELD_AID: return "[heal]治疗 %d" % power
		Effect.FROST: return "[frost]冻结 %d 阶段" % power
		Effect.WIND: return "[shift]位移 1 格"
		Effect.HOLY_SHIELD: return "[ward]圣盾 1 次"
	return "[damage]伤害 %d" % power

func card_preview(detailed := false) -> String:
	if detailed:
		return card_range(true) + "  " + primary_effect()
	match effect:
		Effect.RAIN: return "整行  [damage]%d" % power
		Effect.THUNDER: return "2×2  [damage]%d" % power
		Effect.FIELD_AID: return "2×2  [heal]%d" % power
		Effect.HEAL: return "[heal]%d" % power
		Effect.FROST: return "[frost]%d 阶段" % power
		Effect.WIND: return "[shift]1 格"
		Effect.HOLY_SHIELD: return "[ward]1 次"
	return "[damage]%d" % power

func primary_effect() -> String:
	match effect:
		Effect.RAIN, Effect.THUNDER: return "每名敌军受到 %d 点伤害" % power
		Effect.FIELD_AID: return "每名受伤友军最多恢复 %d 点生命" % power
		Effect.HEAL: return "治疗目标，恢复 %d 点生命" % power
		Effect.FROST: return "冻结目标 %d 个行动阶段" % power
		Effect.WIND: return "使目标向上或向下位移 1 格"
		Effect.HOLY_SHIELD: return "为目标施加圣盾"
	return "对目标造成 %d 点伤害" % power

func card_condition() -> String:
	match effect:
		Effect.FIRE: return "伤害结算后解除目标的冻结"
		Effect.HEAL: return "溢出的治疗量转为最多 5 点护盾"
		Effect.FROST: return "冻结期间无法移动、攻击或反击"
		Effect.THUNDER: return "有护盾值的敌军额外受到 2 点伤害"
		Effect.SHATTER: return "目标已冻结时，伤害翻倍至 %d 点" % (power*2)
		Effect.WIND: return "选中敌军后，再选上下相邻的空格"
		Effect.HOLY_SHIELD: return "完全抵挡下一次伤害，随后消失"
		Effect.FIELD_AID: return "溢出的治疗量不会转化为护盾"
	return ""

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
	var condition := card_condition()
	return primary_effect() if condition.is_empty() else primary_effect() + "\n" + condition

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
