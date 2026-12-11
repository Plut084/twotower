extends Resource

enum Effect { FIRE, RAIN, HEAL, FROST, THUNDER, FIELD_AID, SHATTER, WIND }
const TITLES := ["火球术", "箭雨", "圣光术", "冰冻术", "雷鸣击", "战地医援", "碎冰", "侧风"]
const TINTS := [Color("#ff8856"), Color("#ffd27b"), Color("#72f6ac"), Color("#80eaff"),
	Color("#d8a3ff"), Color("#a9ef75"), Color("#b8caff"), Color("#8ce6d4")]

@export var effect: Effect
@export_range(0, 20) var cost := 2
## -1 时，友军附着沿用直接施法的费用。
@export_range(-1, 20) var attachment_cost := -1
@export_range(0, 12) var copies := 1
## 基础伤害、治疗量或冻结持续时间，取决于法术效果。
@export_range(1, 999) var power := 15

func attachment_price() -> int:
	return cost if attachment_cost < 0 else attachment_cost

func attachment_action() -> int:
	const Tactics = preload("res://scripts/cards/tactics.gd")
	match effect:
		Effect.FIELD_AID: return Tactics.WOUND
		Effect.WIND: return Tactics.GUST
	return Tactics.FIRE + effect if effect <= Effect.FROST else Tactics.NONE

func supports_attachment() -> bool:
	return attachment_action() >= 0

func summary() -> String:
	if effect == Effect.WIND:
		return "上下平移 1 格"
	return ["伤害 %d", "整行伤害 %d", "治疗 %d", "冻结 %d 回合",
		"相邻伤害 %d", "田字格治疗 %d", "基础伤害 %d，冻结时翻倍"][effect] % power

func instruction() -> String:
	if effect == Effect.WIND:
		return "选中一名敌兵，再选择其正上方或正下方的相邻空格，将其移至该格"
	return [
		"选中一名敌军，造成 %d 点伤害",
		"选择敌方一行，亮牌后对行内每名敌军造成 %d 点伤害",
		"选择受伤友军，恢复最多 %d 点生命",
		"选中一名敌军，令其停止攻击 %d 回合",
		"选中一名敌军，对其及上下左右相邻的敌军各造成 %d 点伤害",
		"选田字格左上角，为四格内每名友军恢复最多 %d 点生命",
		"选中一名敌军，造成 %d 点伤害，目标处于冻结时伤害翻倍"
	][effect] % power

func heals() -> bool:
	return effect in [Effect.HEAL, Effect.FIELD_AID]

func hits_neighbors() -> bool:
	return effect == Effect.THUNDER

func damage_to(unit) -> int:
	return power * 2 if effect == Effect.SHATTER and unit.frozen > 0 else power

func accepts(slot, team: int) -> bool:
	if effect == Effect.RAIN:
		return slot.team != team
	if not slot.unit:
		return false
	if heals():
		return slot.unit.team == team and slot.unit.can_heal()
	return slot.unit.team != team
