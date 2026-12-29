extends "res://scripts/presentation/pixel_art.gd"

var hp: int
const Stats = preload("res://scripts/cards/stats.gd")
const Icons = preload("res://scripts/presentation/effect_icons.gd")
var stats: Stats
var team: int
var frozen := 0
var rooted := false
var healing_blocked := false
var sealed := false
var shield := 0
var frozen_during_attack := false
@onready var motion = $Skeleton2D

func has_debuff() -> bool:
	return rooted or frozen > 0 or healing_blocked or sealed

func cleanse() -> void:
	rooted = false
	frozen = 0
	frozen_during_attack = false
	healing_blocked = false
	sealed = false
	refresh()

func can_heal() -> bool:
	return not healing_blocked and hp < stats.max_hp
const Tactics = preload("res://scripts/cards/tactics.gd")
var boon := Tactics.NONE
var lightning_move := false
var lightning_attack := false

func set_boon(action: int) -> void:
	boon = action
	lightning_move = action == Tactics.LIGHTNING
	lightning_attack = action == Tactics.LIGHTNING and stats.attack > 0
	queue_redraw()

func lightning_shield_ready() -> bool:
	# 辎重兵只获得移动强化，移动后照常加盾并释放附着位。
	return lightning_move and (lightning_attack or stats.attack == 0)


func trigger_lightning(attack: bool, amount: int) -> void:
	if lightning_shield_ready():
		add_shield(amount)
	if attack:
		lightning_attack = false
	else:
		lightning_move = false
	if not lightning_attack and not lightning_move:
		set_boon(Tactics.NONE)


func breaks_shield() -> bool:
	return stats == preload("res://resources/axeman.tres") or boon == Tactics.SUNDER

func shielded() -> bool:
	return shield > 0 or boon == Tactics.BLESS

func shield_gain(amount: int) -> int:
	return mini(amount, Tactics.SHIELD_CAP - shield)

func add_shield(amount: int) -> void:
	shield += shield_gain(amount)
	refresh()

func strip_shields() -> void:
	shield = 0
	if boon == Tactics.BLESS:
		set_boon(Tactics.NONE)
	refresh()

func shield_after(amount: int) -> int:
	return shield if boon == Tactics.BLESS else maxi(0, shield - amount)

func incoming(amount: int) -> int:
	return 0 if boon == Tactics.BLESS else maxi(0, amount - shield)

func take_damage(amount: int) -> void:
	if amount <= 0:
		return
	hp = maxi(0, hp - incoming(amount))
	shield = shield_after(amount)
	if boon == Tactics.BLESS:
		set_boon(Tactics.NONE)

func setup(kind: int, side: int, data: Resource) -> void:
	stats = data
	team = side
	hp = stats.max_hp
	texture_filter = TEXTURE_FILTER_NEAREST
	$Vitals.font = $Vitals.get_theme_default_font()
	$Vitals.points = 13
	$Vitals.alignment = HORIZONTAL_ALIGNMENT_CENTER
	motion.setup(kind, team)
	refresh()

func refresh() -> void:
	motion.set_frozen(frozen > 0)
	$Vitals.tint = Color("#ffac8f") if hp * 3 <= stats.max_hp else Color("#f4f9ff")
	$Vitals.text = "[hp]%d [shield]%d" % [hp,shield] if shield > 0 else "[hp]%d/%d" % [hp,stats.max_hp]
	queue_redraw()

func fall() -> void:
	$Vitals.hide()
	queue_redraw()
	motion.fall()

func draw_status(key: String, x: int, y: int, side := 10) -> void:
	block(x+1,y,side-2,side,INK)
	block(x,y+1,side,side-2,INK)
	draw_texture_rect(Icons.texture(key),Rect2(x,y,side,side),false)

func _draw() -> void:
	if hp <= 0:
		return
	# 左侧为减益，右侧为增益和行动标记。四种减益同时生效时仍避开血条。
	if boon != Tactics.NONE:
		draw_status(Tactics.ACTION_ICONS[boon],13,-27)
	var debuffs: Array[String] = []
	if sealed:
		debuffs.append("seal")
	if healing_blocked:
		debuffs.append("wound")
	if frozen > 0:
		debuffs.append("frost")
	if rooted:
		debuffs.append("root")
	var side := 8 if debuffs.size() == 4 else 9 if debuffs.size() == 3 else 10
	for i in debuffs.size():
		draw_status(debuffs[i],-23,-27+i*side,side)
	if rooted:
		block(-10,-3,20,2,GOLD)
		for x in [-10,7]:
			block(x,-5,3,5,GOLD)
	if frozen > 0:
		for x in [-10,-6,7,11]:
			diamond(x,-4,3,6,Color("#438ddb"))
			diamond(x,-5,2,5,Color("#b1fbff"))
	block(-17, 2, 34, 4, INK)
	if shield > 0:
		block(-17,0,34,3,INK)
		block(-16,1,roundi(32.0*shield/Tactics.SHIELD_CAP),1,Color("#96efff"))
	if stats:
		var width := maxi(1, roundi(32.0 * hp / stats.max_hp)) if hp > 0 else 0
		block(-16, 3, width, 2, TEAM_COLOR[team] if hp * 3 > stats.max_hp else Color("#ffb457"))
		block(-16, 3, width, 1, Color("#ffffff4d"))
