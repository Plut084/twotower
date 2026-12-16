extends Resource

enum { NONE = -1, GUARD, SUPPORT, DASH, FIRE, VOLLEY, BLESS, ICE, SUNDER, WOUND, GUST, ICE_ARMOR, LIGHTNING, SEAL, JUDGMENT, PIN, CLEANSE }
const PRAYER_HEAL := 9
const PRAYER_COST := 1
const WALL_BONUS := 5
const SHIELD_CAP := 20
const GUARD_SHIELD := 8
const ARMOR_SHIELD := 6
const LIGHTNING_BONUS := 5
const LIGHTNING_SPLASH := 6
const TITLES := ["坚守","援射","突进","烈焰","齐射","圣盾","霜刃","破盾令","禁疗","击退","冰甲","雷霆","封魔","圣裁","牵制","净化"]
const COLORS := [Color("#91caff"),Color("#ffd788"),Color("#8af9bf"),Color("#ff9255"),Color("#ffda76"),Color("#7fffb3"),Color("#89ebff"),Color("#ffb780"),Color("#bf92db"),Color("#8ce6d4"),Color("#b8caff"),Color("#d8a3ff"),Color("#cb95fa"),Color("#ffda73"),Color("#ffac72"),Color("#a3ffcb")]
@export_range(1,5) var command_cost := 1
@export_range(1,5) var dash_cost := 2
@export_range(1,99) var support_reduction := 8
@export_range(1,99) var fire_damage := 16
@export_range(1,99) var volley_damage := 8
@export_range(1,5) var freeze_duration := 1

static func troop_order(kind: int, rules) -> int:
	if kind < 3:
		return [GUARD,SUPPORT,PIN][kind]
	return [SUNDER,DASH,CLEANSE][kind - 3 - rules.spells.size()]

func describe(action: int) -> String:
	match action:
		SEAL: return "永久禁止目标接受新的法术附着。士兵指令和直接施法照常生效"
		JUDGMENT: return "对护盾值大于 0 的敌兵移除圣盾，并直接扣除等同护盾值的生命，保留护盾值"
		WOUND: return "下次主动攻击士兵后，使目标永久无法接受治疗"
		GUST: return "下次主动攻击士兵时将其向其城堡击退一格，背靠底线时本次伤害 +%d" % WALL_BONUS
		SUNDER: return "本阶段下次主动攻击士兵时，先清空目标护盾值并移除圣盾"
		GUARD: return "立即获得 %d 点护盾，可叠至 %d 点，保留至消耗" % [GUARD_SHIELD, SHIELD_CAP]
		ICE_ARMOR: return "立即获得 %d 点护盾。下次受到士兵主动攻击后，冻结攻击者 1 个行动阶段" % ARMOR_SHIELD
		LIGHTNING: return "下次主动攻击敌兵伤害 +%d。若耗尽护盾值，对其上下左右敌兵各造成 %d 点伤害" % [LIGHTNING_BONUS,LIGHTNING_SPLASH]
		BLESS: return "完全抵挡下一次伤害"
		SUPPORT: return "下次主动攻击遭到反击时，反击伤害最多减少 %d 点" % support_reduction
		PIN: return "下次主动攻击士兵后，目标下个行动阶段无法主动移动，仍可攻击和反击"
		CLEANSE: return "立即解除友军的冻结、定身、禁疗和封魔"
		DASH: return "立即移动 1 格，保留原移动次数"
		FIRE: return "下次主动攻击附加 %d 点火焰伤害" % fire_damage
		VOLLEY: return "下次攻击士兵，对目标同列的其他敌军造成 %d 点伤害" % volley_damage
		ICE: return "下次攻击士兵后冻结目标 %d 个行动阶段" % freeze_duration
	return ""

func order_cost(action: int) -> int:
	if action == CLEANSE:
		return 2
	return dash_cost if action == DASH else command_cost

func info(action: int, price: int) -> String:
	var prefix := "指令" if action <= DASH or action in [SUNDER,PIN,CLEANSE] else "友军附着"
	if action in [SEAL,JUDGMENT]:
		prefix = "敌军附着"
	return "%s %d 战势 · %s\n%s" % [prefix,price,TITLES[action],describe(action)]
