extends Resource

enum Effect { FIRE, RAIN, HEAL, FROST }
const TITLES := ["火球术", "箭雨", "圣光术", "冰冻术"]
const TINTS := [Color("#ff8856"), Color("#ffd27b"), Color("#72f6ac"), Color("#80eaff")]

@export var effect: Effect
@export_range(0, 20) var cost := 2
## -1 时，友军附着沿用直接施法的费用。
@export_range(-1, 20) var attachment_cost := -1
@export_range(0, 12) var copies := 1
## 火球、箭雨为伤害，圣光为恢复量，冰冻为持续回合。
@export_range(1, 999) var power := 15

func attachment_price() -> int:
	return cost if attachment_cost < 0 else attachment_cost

func summary() -> String:
	return ["伤害 %d", "整行伤害 %d", "治疗 %d", "冻结 %d 回合"][effect] % power

func instruction() -> String:
	return [
		"选中一名敌军，造成 %d 点伤害",
		"选择敌方一行，亮牌后对行内每名敌军造成 %d 点伤害",
		"选择受伤友军，恢复最多 %d 点生命",
		"选中一名敌军，令其停止攻击 %d 回合"
	][effect] % power

func accepts(slot, team: int) -> bool:
	if effect == Effect.HEAL:
		return slot.team == team and slot.unit != null and slot.unit.hp < slot.unit.stats.max_hp
	return slot.team != team and (effect == Effect.RAIN or slot.unit != null)
