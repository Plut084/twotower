extends Resource

@export_range(0, 20) var cost := 2

@export_range(0, 9999) var attack := 10
@export_range(1, 9999) var max_hp := 30


func card_preview(reach := "", current_hp := -1) -> String:
	var hp := str(max_hp) if current_hp < 0 else "%d/%d" % [current_hp,max_hp]
	if attack == 0 and not reach.is_empty():
		return "[hp]%s    无法攻击" % hp
	if reach.is_empty():
		return "[attack]%d   [hp]%s" % [attack,hp]
	return "[attack]%d    [hp]%s    [range]射程 %s 格" % [attack,hp,reach]
