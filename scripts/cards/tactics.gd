extends Resource

enum { NONE = -1, GUARD, SUPPORT, DASH, FIRE, VOLLEY, BLESS, ICE, SUNDER, WOUND, GUST, ICE_ARMOR, LIGHTNING, SEAL, JUDGMENT, PIN, CLEANSE, TRANSFER }
const TRANSFER_GAIN := 3
const MOMENTUM_CAP := 5
const PRAYER_HEAL := 9
const PRAYER_COST := 1
# 下次主动攻击（含攻城）时消耗。雷霆的移动与攻击强化分别记录。
const ATTACK_BOONS := [ICE,FIRE,VOLLEY,GUST,SUPPORT,PIN,SUNDER]
const WALL_BONUS := 8
const SHIELD_CAP := 20
const GUARD_SHIELD := 12
const DASH_SHIELD := 4
const ARMOR_SHIELD := 6
const LIGHTNING_BONUS := 6
const LIGHTNING_SHIELD := 4
const TITLES := ["坚守","援射","突进","烈焰","齐射","圣盾","霜刃","破盾令","禁疗","击退","冰甲","雷霆","封魔","圣裁","牵制","净化","物资转交"]
const ACTION_ICONS := {
	GUARD:"shield", SUPPORT:"range", DASH:"move", FIRE:"fire",
	VOLLEY:"volley", BLESS:"ward", ICE:"frost", SUNDER:"sunder",
	WOUND:"wound", GUST:"gust", ICE_ARMOR:"ice_armor", LIGHTNING:"bolt",
	SEAL:"seal", JUDGMENT:"judgment", PIN:"root", CLEANSE:"cleanse", TRANSFER:"momentum"
}
const COLORS := [Color("#91caff"),Color("#ffd788"),Color("#8af9bf"),Color("#ff9255"),Color("#ffda76"),Color("#7fffb3"),Color("#89ebff"),Color("#ffb780"),Color("#bf92db"),Color("#8ce6d4"),Color("#b8caff"),Color("#d8a3ff"),Color("#cb95fa"),Color("#ffda73"),Color("#ffac72"),Color("#a3ffcb"),Color("#ffcd6b")]
@export_range(1,5) var command_cost := 2
@export_range(1,5) var dash_cost := 3
@export_range(1,99) var fire_damage := 12
@export_range(1,99) var volley_damage := 7
@export_range(1,5) var freeze_duration := 1

static func troop_order(kind: int, rules) -> int:
	if kind < 3:
		return [GUARD,SUPPORT,PIN][kind]
	return [SUNDER,DASH,CLEANSE,TRANSFER][kind - 3 - rules.spells.size()]

static func action_target(action: int) -> String:
	match action:
		JUDGMENT: return "一名有护盾值或圣盾的敌军"
		WOUND, SEAL: return "一名敌军"
		TRANSFER: return "一名可普通移动的友军"
		CLEANSE: return "一名有负面状态的友军"
		DASH: return "一名可行动且未定身的友军"
		GUARD: return "一名护盾未满的友军"
	return "一名没有强化效果的友军"

# 按触发顺序分行，详情、备战和场上悬停共用同一份规则说明。
func describe(action: int, applied := false) -> String:
	match action:
		SEAL: return "永久禁止目标接受新的法术附着\n士兵指令和直接施法仍然生效\n可用净化解除封魔"
		JUDGMENT: return "先移除目标的圣盾和全部护盾值\n再造成等同于原护盾值的伤害\n只有圣盾时不会造成伤害"
		WOUND: return "目标永久无法接受治疗\n可用净化解除禁疗"
		GUST: return "下次主动攻击将敌兵击退 1 格\n后格被占或已到底线时\n改为额外造成 %d 点伤害" % WALL_BONUS
		SUNDER: return "下次主动攻击前\n先移除敌兵的圣盾并清空护盾值"
		GUARD: return "立即获得 %d 点护盾，最多 %d 点\n护盾优先抵挡伤害，保留至耗尽" % [GUARD_SHIELD,SHIELD_CAP]
		ICE_ARMOR:
			var gain := "" if applied else "立即获得 %d 点护盾\n" % ARMOR_SHIELD
			return gain + "下次受到敌兵主动攻击后\n冻结攻击者 1 个行动阶段"
		LIGHTNING: return "下次普通移动免费，距离 +1 格\n下次主动攻击伤害 +%d\n仅首次触发时获得 %d 点护盾" % [LIGHTNING_BONUS,LIGHTNING_SHIELD]
		BLESS: return "完全抵挡下一次伤害，随后消失"
		SUPPORT: return "下次主动攻击的最大射程 +1 格"
		PIN: return "下次主动攻击命中敌兵后\n使其在下个行动阶段定身\n定身期间无法主动移动"
		TRANSFER: return "消耗目标本阶段的普通移动次数\n立即回复 %d 战势，最多持有 %d 点" % [TRANSFER_GAIN,MOMENTUM_CAP]
		CLEANSE: return "立即解除以下负面状态\n冻结、定身、禁疗和封魔"
		DASH: return "立即移动 1–2 格至可达空格\n获得 %d 点护盾，保留普通移动次数\n本阶段已主动攻击的士兵无法突进" % DASH_SHIELD
		FIRE: return "下次主动攻击额外造成 %d 点伤害\n伤害结算后解除目标的冻结" % fire_damage
		VOLLEY: return "下次主动攻击敌兵时\n对同列其他敌军各造成 %d 点伤害" % volley_damage
		ICE: return "下次主动攻击后\n冻结目标敌兵 %d 个行动阶段\n冻结期间无法移动、攻击或反击" % freeze_duration
	return ""

func order_cost(action: int) -> int:
	if action == TRANSFER:
		return preload("res://resources/porter.tres").cost
	if action == CLEANSE:
		return 2
	return dash_cost if action == DASH else command_cost

static func action_type(action: int) -> String:
	if action in [GUARD,SUPPORT,PIN,SUNDER,DASH,CLEANSE,TRANSFER]:
		return "command"
	if action in [SEAL,JUDGMENT,WOUND]:
		return "curse"
	return "attach"

static func action_title(action: int) -> String:
	return "[%s]%s" % [ACTION_ICONS[action],TITLES[action]]

static func action_header(action: int) -> String:
	var key := action_type(action)
	var label: String = {"command":"指令","attach":"友军附着","curse":"敌军附着"}[key]
	return "%s   %s" % [label,TITLES[action]]

static func card_action_header(action: int, direct_cost: int, alternative_cost: int) -> String:
	var title := action_header(action)
	# Orders may modify just one use of a card.
	if alternative_cost != direct_cost:
		title += "   [cost]%d" % alternative_cost
	return title


func card_effect(action: int, applied := false) -> String:
	var trigger := "下次主动攻击\n" if action in ATTACK_BOONS else ""
	match action:
		GUARD: return "立即 [shield]护盾 +%d  ·  上限 %d\n保留至耗尽" % [GUARD_SHIELD,SHIELD_CAP]
		SUPPORT: return trigger + "最大[range]射程 +1 格"
		PIN: return trigger + "敌兵下个行动阶段 [root]定身"
		SUNDER: return trigger + "[sunder]先清空敌兵护盾值与圣盾"
		DASH: return "立即[move]移动 1–2 格  [shield]护盾 +%d\n保留普通移动次数，主动攻击后禁用" % DASH_SHIELD
		TRANSFER: return "消耗本阶段[move]普通移动次数\n立即回复 [momentum]%d 战势" % TRANSFER_GAIN
		CLEANSE: return "解除 [frost]冻结  [root]定身\n[wound]禁疗  [seal]封魔"
		FIRE: return trigger + "[damage]伤害 +%d  ·  结算后解冻" % fire_damage
		VOLLEY: return trigger + "同列其余敌军各受 %d 点伤害" % volley_damage
		ICE: return trigger + "[frost]冻结敌兵 %d 个行动阶段" % freeze_duration
		GUST: return trigger + "[gust]击退敌兵 1 格\n无退路改为伤害 +%d" % WALL_BONUS
		ICE_ARMOR:
			var gain := "" if applied else "立即[shield]护盾 +%d\n" % ARMOR_SHIELD
			return gain + "下次受主动攻击后\n[frost]冻结攻击者 1 个行动阶段"
		LIGHTNING: return "下次普通移动免费且 +1 格\n下次主动攻击伤害 +%d\n首次触发护盾 +%d" % [LIGHTNING_BONUS,LIGHTNING_SHIELD]
		WOUND: return "[wound]永久禁疗  ·  可净化"
		SEAL: return "[seal]永久禁止新法术附着\n仍可接受指令与直接施法"
		JUDGMENT: return "[sunder]清空护盾值与圣盾\n[damage]伤害 = 原护盾值"
		BLESS: return "[ward]完全抵挡下次伤害"
	return ""
