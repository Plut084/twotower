extends "res://scripts/presentation/hud/order_emblem.gd"

const SWORDS := "h.............h/hls.........slh/.lhs.......shl/..shs.....shs/...shs...shs/....lhs.shl/.....ldshl/..h...shs...h/..gy.shsdl.yg/...gyhl.lhyg/...bgy...ygr/..bm.gy.yg.ro/.yb...g.g...ry/gg...........gg"
const FLAGS := ".h...........h/gyg.........gyg/.yllmb...oorrg/.ymlhmb.rohroy/.gmhhhb.rhhhog/.gmbhbb.rrhrrg/.gbbmb...rrrwg/.g..db...wr..g/.g...........g/.g...........g/.y...........y/gyg.........gyg"
const BOOK := ".hhhhh...hhhhh/lhhhhhl.lhhhhlm/lhhhhhlslhhhhlm/lhdddhlslhdddlm/lhhhhhlslhhhhlm/lhddhhlslhddhlm/lhhhhhlslhhhhlm/lhdddhlslhdddlm/lhhhhllslhhhhlm/sssssllrlsssssm/gyyyyyrrryyyygw/......r.r"
const GEAR := ".....hhl/..hh.hll.ll/.hllhllllllm/.hlllhhllmlm/..llsgggsmm/hhllg...gsmmm/hlllg...ymmmm/llmsg...ylmmd/..mmlyyylmm/.llmmlhlmmmd/.lmmmlmmmmmd/..mm.mmm.md/.....mmd"
const DOOR := ".hyyyyyyg/hyggggggyg/ygllmmbbwg/ygllmmddwg..h/ygllm.......yh/yglmdhhhhhhhyyh/yglmdyyyyyyyyyyg/yglmdgggggggyyg/ygmmd.......yg/ygmmmbddwg..g/ygmmbbddwg/ygmmbbddwg/gyyyyyyygg"
const PAUSE := "hhy..hhy/hyg..hyg/hyg..hyg/hyg..hyg/yyg..yyg/yyg..yyg/yyg..yyg/yyg..yyg/ggw..ggw"

var pattern: String
var hue: Color


static func add_to(parent: Node, art: String, center: Vector2, pixel := 2, tint := Color("#79caff")) -> void:
	var icon = new()
	icon.pattern = art
	icon.hue = tint
	icon.position = center.round()
	icon.scale = Vector2.ONE * pixel
	parent.add_child(icon)


func _draw() -> void:
	draw_pattern(pattern,hue)
