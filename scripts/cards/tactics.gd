extends Resource

enum { NONE = -1, GUARD, SUPPORT, DASH, FIRE, VOLLEY, BLESS, ICE, SUNDER, WOUND, GUST }
const WALL_BONUS := 5
const GUARD_REDUCTION := 10
const TITLES := ["坚守","援射","突进","烈焰","齐射","圣盾","霜刃","破盾令","禁疗","击退"]
const COLORS := [Color("#91caff"),Color("#ffd788"),Color("#8af9bf"),Color("#ff9255"),Color("#ffda76"),Color("#7fffb3"),Color("#89ebff"),Color("#ffb780"),Color("#bf92db"),Color("#8ce6d4")]
@export_range(1,5) var command_cost := 1
@export_range(1,5) var dash_cost := 2
@export_range(1,99) var support_reduction := 8
@export_range(1,99) var fire_damage := 16
@export_range(1,99) var volley_damage := 8
@export_range(1,5) var freeze_duration := 1

func describe(action: int) -> String:
	match action:
		WOUND: return "下次主动攻击士兵后，使目标永久无法接受治疗"
		GUST: return "下次主动攻击士兵时将其向其城堡击退一格，背靠底线时本次伤害 +%d" % WALL_BONUS
		SUNDER: return "本阶段下次主动攻击士兵时，先移除目标的坚守或圣盾"
		GUARD: return "抵挡下一次伤害中的最多 %d 点" % GUARD_REDUCTION
		BLESS: return "完全抵挡下一次伤害"
		SUPPORT: return "下次主动攻击遭到反击时，反击伤害最多减少 %d 点" % support_reduction
		DASH: return "立即移动 1 格，保留原移动次数"
		FIRE: return "下次主动攻击附加 %d 点火焰伤害" % fire_damage
		VOLLEY: return "下次攻击士兵，对目标同列的其他敌军造成 %d 点伤害" % volley_damage
		ICE: return "下次攻击士兵后冻结目标 %d 个行动阶段" % freeze_duration
	return ""

func order_cost(action: int) -> int:
	return dash_cost if action == DASH else command_cost

func info(action: int, price: int) -> String:
	var prefix := "指令" if action <= DASH or action == SUNDER else ("满血附着" if action == BLESS else "友军附着")
	return "%s %d 战势 · %s\n%s" % [prefix,price,TITLES[action],describe(action)]
