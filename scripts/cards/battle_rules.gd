extends Resource

const Spell = preload("res://scripts/cards/spell.gd")
const Tactics = preload("res://scripts/cards/tactics.gd")
@export_group("法术卡")
@export var spells: Array[Spell] = [
	preload("res://resources/spells/fireball.tres"), preload("res://resources/spells/arrow_rain.tres"),
	preload("res://resources/spells/holy_light.tres"), preload("res://resources/spells/frost.tres"),
	preload("res://resources/spells/thunder.tres"), preload("res://resources/spells/field_aid.tres"),
	preload("res://resources/spells/shatter.tres"), preload("res://resources/spells/crosswind.tres"),
	preload("res://resources/spells/holy_shield.tres")
]

@export_group("牌库")
# 回合开始先播放运输，抵达后再增加战势图标，不预加在下轮战势中。
@export var transport_enabled := false
const SOLDIERS := 9
const SPELLS := 6
const DECK_FILE := "user://deck.cfg"
@export_range(1, 8) var opening_hand := 5
@export_range(1, 8) var hand_limit := 8
@export var allow_mulligan := true
@export var recycle := true

@export_group("战势")
@export_range(1, 5) var supply_cost := 2

const AXEMAN = preload("res://resources/axeman.tres")

const CAVALRY = preload("res://resources/cavalry.tres")
const PRIEST = preload("res://resources/priest.tres")
const PORTER = preload("res://resources/porter.tres")
const EXTRA_TROOPS := [AXEMAN, CAVALRY, PRIEST, PORTER]
const EXTRA_NAMES := ["斧兵", "骑兵", "牧师", "辎重兵"]

func troop_name(kind: int) -> String:
	return EXTRA_NAMES[kind - 3 - spells.size()]

func ability(kind: int, detailed := false) -> String:
	if kind == 2:
		if detailed:
			return "[root]架枪 · 敌军进入相邻格时\n使其定身，本阶段内无法主动移动"
		return "架枪 · 敌军进入邻格时\n[root]定身至本阶段结束"
	if kind < 3 or is_spell(kind):
		return ""
	match EXTRA_TROOPS[kind - 3 - spells.size()]:
		AXEMAN: return "[sunder]破盾 · 主动攻击敌兵前\n清空护盾值与圣盾"
		CAVALRY:
			if detailed:
				return "[move]奔袭 · 普通移动 1–2 格\n可转向，不能穿过其他士兵"
			return "奔袭 · 普通移动 [move]1–2\n可转向，不可穿兵"
		PORTER:
			var ability := "运输 · 己方回合开始时获得 [momentum]1 战势" if transport_enabled else "不能主动攻击或反击"
			return ability + "\n被敌军击破时，敌方获得 [momentum]1 战势\n战势上限为 5 点"
		PRIEST:
			if detailed:
				return "祈愈 · 消耗 [momentum]%d 战势\n为射程内一名伤兵恢复 %d 点生命\n仅限其他友军，与攻击共用次数" % [Tactics.PRAYER_COST,Tactics.PRAYER_HEAL]
			return "祈愈 [cost]%d  其他友军 [heal]%d\n与攻击共用次数" % [Tactics.PRAYER_COST,Tactics.PRAYER_HEAL]
	return ""

func counts() -> Array:
	# 三个基础兵种、法术、斧兵、骑兵、牧师、辎重兵。未携带的卡仍保留索引。
	var amounts := [2, 2, 2]
	for spell in spells:
		amounts.append([2, 1, 1, 1, 1, 0, 0, 0, 0][spell.effect])
	amounts.append_array([1,1,1,0])
	return amounts


func is_spell(kind: int) -> bool:
	return kind >= 3 and kind < 3 + spells.size()


func limit(kind: int) -> int:
	return 2 if is_spell(kind) else 3


func total(deck: Array, magic: bool) -> int:
	var result := 0
	for i in deck.size():
		if is_spell(i) == magic:
			result += deck[i]
	return result


func valid(deck: Variant) -> bool:
	if not deck is Array or deck.size() != spells.size() + 3 + EXTRA_TROOPS.size():
		return false
	for i in deck.size():
		if not deck[i] is int or deck[i] < 0 or deck[i] > limit(i):
			return false
	return total(deck,false) == SOLDIERS and total(deck,true) == SPELLS


func load_deck(path := DECK_FILE) -> Array:
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		var saved = cfg.get_value("deck","counts",[])
		if saved is Array and saved.size() in [spells.size() + 4, spells.size() + 6]:
			# 旧版卡组按原索引保留，新增兵种默认不出战。
			while saved.size() < spells.size() + 3 + EXTRA_TROOPS.size():
				saved.append(0)
		if valid(saved):
			return saved
	return counts()


func save_deck(deck: Array, path := DECK_FILE) -> Error:
	if not valid(deck):
		return ERR_INVALID_DATA
	var cfg := ConfigFile.new()
	cfg.set_value("deck","counts",deck)
	return cfg.save(path)
