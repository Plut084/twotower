@tool
extends RefCounted

const PixelArt = preload("res://scripts/presentation/pixel_art.gd")

# 各兵种沿用战场原有的像素尺寸。按阵营缓存各部件，动作只改变拼接位置和角度。
static var _textures: Array[Dictionary] = [{}, {}]


static func _palette(team: int) -> Dictionary:
	return {
		"#": Color("#100f28"), "d": Color("#292947"), "v": Color("#424368"),
		"m": Color("#717eab"), "s": Color("#9cbfee"), "i": Color("#d0edff"), "w": Color("#fffbea"),
		"o": Color("#572739"), "r": Color("#a64934"), "t": Color("#ea8950"),
		"g": Color("#c27535"), "y": Color("#ffc854"), "l": Color("#fff19b"),
		"n": [Color("#1d2659"), Color("#501e45")][team], "b": PixelArt.TEAM_DEEP[team],
		"c": [Color("#237fc7"), Color("#d53b40")][team], "a": PixelArt.TEAM_COLOR[team],
		"u": [Color("#98f9ff"), Color("#ffae6d")][team],
	}


static func texture(rows: Array, team: int) -> Texture2D:
	var cache := _textures[team]
	var part: Texture2D = cache.get(rows)
	if part:
		return part
	var palette := _palette(team)
	var image := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var key: String = rows[y][x]
			if key != ".":
				image.set_pixel(x, y, palette[key])
	part = ImageTexture.create_from_image(image)
	cache[rows] = part
	return part

const HELM := [
	"......######.....",
	"....##ssssss#....",
	"...#ssiiiiiis#...",
	"..#siwwwiiiiis#..",
	".#siwwiiissssis#.",
	".#siwissmmmssss#.",
	"#siissmsiiwwwwii#",
	"#ssmmmy#########.",
	"#smmmyg#uu##uu##.",
	"#mmsmmg#ww##ww##.",
	".#mssmm#aa##aa##.",
	"..#mmssm#######..",
	"...#dmmssmsmsm#..",
	"....##dmmdmdm#...",
	"......#######....",
]

const PLUME := [
	"......########...",
	"....##caaaaaac#..",
	"...#cauuuuaaaac#.",
	"..#cuaaaaaccccy#.",
	".#caaacccbb##gyg#",
	"#caaccbb###..###.",
	"#cb#####.........",
	".##..............",
]

const TUNIC := [
	"...##########..",
	"..#aaacccccca#.",
	".#ssbbaaauuac#.",
	"#siissbaaaacbs#",
	"#issmmmbccbsim#",
	"#mmdmmmiisssm#.",
	".#bbm#ggyyggo#.",
	".#bcbcccyyca#..",
	".#bbcaaaccb#...",
	"..#########....",
]

const CAPE := [
	".........####.",
	"........#aaaa#",
	".......#auuac#",
	"......#auaacb#",
	".....#aaaacbb#",
	"....#caaccbbc#",
	"..##caacbbbbc#",
	".#caaacbbnbcc#",
	"#caaccbbnnbcb#",
	"#cbyyygbbnn##.",
	".##########...",
]

const BOOT := [
	"..####..",
	".#vmmv#.",
	".#mmssm#",
	"#vmmsms#",
	"#vddddv#",
	".######.",
]

const SHIELD := [
	"......#.......",
	"....##y##.....",
	"..##yylyy###..",
	".#yyyaaacyyg#.",
	"#lyaaccccccgy#",
	"#yuccbbbbbccg#",
	"#yacbbbbbbbcg#",
	"#ycbbbbbbbbcg#",
	"#gybbbbbbbbcg#",
	".#ybbbbbbbbg#.",
	".#gybbbbbbyg#.",
	"..#gybbbbgg#..",
	"...#gybbgg#...",
	"....#gygg#....",
	".....#gg#.....",
	"......##......",
]

const FIST := [
	".###.",
	"#iis#",
	"#msm#",
	".###.",
]

const MITT := [
	".###.",
	"#ttr#",
	"#rrr#",
	".###.",
]

const SWORD := [
	".....#.....",
	"....#w#....",
	"...#iwi#...",
	"...#iws#...",
	"..#iwwis#..",
	"..#wwiss#..",
	"..#wiiss#..",
	"..#wiiss#..",
	"..#wiiss#..",
	"..#wiwis#..",
	"..#wwiss#..",
	"..#wiiss#..",
	".##wissm##.",
	"#y##sim##y#",
	"#lyyyyyyyl#",
	".#ggcacgg#.",
	"..##gyg##..",
	"....#o#....",
	"....#o#....",
	"....#o#....",
	"...#gyg#...",
	"....#y#....",
	".....#.....",
]

const SPANGEN := [
	".......##........",
	"......#yy#.......",
	"....##gllg##.....",
	"...#siwsyiis#....",
	"..#siwwsyiiis#...",
	".#siwiisyisssm#..",
	".#mmsssmysmmmm##.",
	"#mggoooooooooogg#",
	".#mm###uu##uu###.",
	".#ms###ww##ww##..",
	".#mm###aa##aa##..",
	"..#m#bcccccccb#..",
	"...##baauuuac#...",
	".....#ccaaac#....",
	"......######.....",
]

const TUFT := [
	"...####..",
	"..#aaaa#.",
	".#aaauua#",
	".#caauac#",
	".#caaacb#",
	"#cbcacb#.",
	"#b#bcc#..",
	".#.###...",
]

const LANCE := [
	"...#....",
	"..#i#...",
	"..#wi#..",
	".#iwis#.",
	"#iwwiss#",
	".#iwsm#.",
	"..#sm#..",
	".#gyyg#.",
	"..#to#..",
	"..#to#..",
	"..#to#..",
	"..#to#..",
	"..#to#..",
	"..#to#..",
	"..#to#..",
	"..#to#..",
	"..#ro#..",
	"..#ro#..",
	"..#ro#..",
	"..#ro#..",
	"..#ro#..",
	"..#ro#..",
	".#gyyg#.",
	"..#gg#..",
	"...##...",
]

const PENNANT := [
	"....###.",
	"...#acc#",
	".##auac#",
	"#caauac#",
	".#ccbc#.",
	"..#bb#..",
	"...##...",
]

const COWL := [
	".....########.....",
	"...##ccaaaacc#....",
	"..#ccauuuuaaac#...",
	".#cauuaaaaaauac#..",
	"#caauaaaccccaauc#.",
	"#caccccaauuuuaaac#",
	"#bcbbcaaaccccccb#.",
	".#bbcaa#########..",
	".#bcaa##uu##uu##..",
	".#bcaac#ww##ww##..",
	"..#bcbc#aa##aa##..",
	"..#nbcccbcccccb#..",
	"...#bcaaaaauua#...",
	"....##bcccaaa#....",
	"......#######.....",
]

const SCARF := [
	"......#####.",
	"...###cccaa#",
	".##cauuuaa#.",
	"#auuuaacc#..",
	"#aaaaccb#...",
	"#ccb####....",
	".###........",
]

const JERKIN := [
	"...########..",
	"..#aacccaaa#.",
	".#cauuaaccc#.",
	"#ccaaacccyyg#",
	"#ygcccbbyygo#",
	"#ygorrrgygro#",
	".#roorgygro#.",
	".#boryygrro#.",
	".#cccaaaccc#.",
	".#bbaaacbb#..",
	"..########...",
]

const QUIVER := [
	".#.......",
	"#i#..##..",
	"#wi##ii#.",
	"#ii##wi#.",
	".#s##si#.",
	"..#t#t#..",
	"..#t#t##.",
	".#gyyyyg#",
	".#orrrro#",
	".#orrro#.",
	".#orrro#.",
	"..#oro#..",
	"...###...",
]

const ARROW := [
	".............##...",
	"..###########yi##.",
	".#wwwwwwwwwwywwis#",
	"..###########gs##.",
	".............##...",
]

const BOW_LIMB := [
	".#.......",
	"#l##.....",
	"#yly#....",
	".#gly#...",
	"..#gly#..",
	"...#gly#.",
	"....#gyg#",
	"....#gyg#",
	"....#yg#.",
	"....#go#.",
	".....##..",
]

const HORNED_HELM := [
	".#.......###.......#.",
	"#w#....##yyy##....#w#",
	"#lw##.#sssysss#.##wl#",
	".#lwi#msisysssm#iwl#.",
	".#lywimsssyssmmilgl#.",
	"..#gyyssmmyymmssyyg#.",
	"...#ggcaaauuaaacg##..",
	"....#baaaaccccaab#...",
	"....##t##uu##uu#t#...",
	"....##r##ww##ww#r#...",
	"....#rr##ll##ll#r#...",
	"....#rtttrrrrtttr#...",
	"....#rtttyttyyttr#...",
	".....#trroooorrt#....",
	".....#orrttttrro#....",
	"......#ottrrtro#.....",
	".......##rttr##......",
	".........####........",
]

const FURS := [
	"...############..",
	"..#wiiiisiiiiiw#.",
	".#wiwwiiissiwii#.",
	"#iwiswsssssiwisw#",
	"#issmismmsismsss#",
	".#myyggggrrgym##.",
	".#ygrrooggggro#..",
	".#ttrrgoogygoo#..",
	".#rrrogggyggo#...",
	"..#ooccaaccco#...",
	"..#bbbaaacbb#....",
	"...#########.....",
]

const AXE := [
	".....#....#..",
	"....#g#..#i#.",
	"...##y###ww#.",
	"..#ssyysswi#.",
	".#swsssiiwis#",
	".#sismmmmiws#",
	".#mmyyymmiwi#",
	".#mgyaygmiwi#",
	"..##gygmsiwi#",
	"....#gmmsiwi#",
	"....#o##siws#",
	"....#o##wis#.",
	".....#.#wi#..",
	".......#i#...",
	"........#....",
]

const ROBE := [
	"...#########....",
	"..#iiwwwwwii#...",
	".#siwwllggwis#..",
	".#iiwggaaggyi#..",
	"#iwigaaaacgyi#..",
	"#iwwigaaacyiw#..",
	"#siwlgauacgii#..",
	".#simgauacgiis#.",
	".#siwgauacgwis#.",
	"#siwwgcaacgwwis#",
	"#syyyyggggyyyys#",
	"#glllyyyyyyllyg#",
	".##############.",
]

const HOOD := [
	"........#.........",
	"......##y###......",
	".....#gyllyg#.....",
	"....#gyiwiiyg#....",
	"...#yiwgaagwiy#...",
	"..#yiwgaauagwiy#..",
	".#siwwigccgiwwis#.",
	".#iwwiyyyyyygiis#.",
	"#siwig######ggism#",
	"#swig##uu##uu#gim#",
	"#siig##ww##ww#gim#",
	"#siig##aa##aa#gsm#",
	".#ssig#######gms#.",
	"..#msiyyyyyygmm#..",
	"...##smmbbbmm##...",
	".....########.....",
]

const SLEEVE := [
	"...####..",
	"..#iwwi#.",
	".#iwwiig#",
	"#siwiigy#",
	"#siisgyg#",
	".#msgyg#.",
	"..#ggg#..",
	"...###...",
]

const SCEPTER := [
	".....#.....",
	"....#y#....",
	"...#yly#...",
	"..#ycwcy#..",
	".#yccwccy#.",
	"#ylwwwwwly#",
	".#yccwccy#.",
	"..#ycwcy#..",
	"...#gyg#...",
	"..#ylyyg#..",
	"...#gyg#...",
	"...#gt#....",
	"...#gt#....",
	"...#gt#....",
	"...#gt#....",
	"...#gt#....",
	"...#gt#....",
	"...#gt#....",
	"...#gt#....",
	"...#gt#....",
	"...#gy#....",
	"...#gg#....",
	"....##.....",
]

const STEED := [
	"....................#...#.....",
	"..................##t#.#r#....",
	".................#o#rt#rr#....",
	"................#ooorttrrr#...",
	"....###.......##ooccaaaaart#..",
	"..##rrr#######ooocayyygggrt#..",
	".#rrtttrryyyyyroocayrw##grt#..",
	".#rtttrryaaaaayoccagrr##gyrr#.",
	"#rtttrryauuuuaayccagttrrrggro#",
	"#rrrtrryaaayaccycbbggrrrrydoo#",
	"#rrrrooycclylccybbgygyyyygrrd#",
	"#orrrroycccyccyggorrro##oggo#.",
	"#oo##ooggycccygg#oo#oo#.####..",
	".##..##gggyyygg#.##.##........",
	".......########...............",
]

const TAIL := [
	"....####..",
	"..##oooo#.",
	".#orttrro#",
	"#orttrro#.",
	"#orrroo#..",
	"#rroo##...",
	"#roo#.....",
	"#o##......",
	".#........",
]

const HOOF := [
	"..##..",
	".#rr#.",
	".#rr#.",
	".#yy#.",
	".#vmm#",
	".#ddd#",
	"..###.",
]

const RIDER := [
	"...#######.",
	"..#cccacca#",
	".#issbacbs#",
	"#siismbbsm#",
	"#mmmyyggg#.",
	".#rryggo#..",
	"..#msm##...",
	"..#sssm#...",
	"..#mmmm#...",
	"..#ddddd#..",
	"...#####...",
]

const CASQUE := [
	"....####....",
	"...#ssss#...",
	"..#iwwiis#..",
	".#iwisissm#.",
	"#siismiiiii#",
	"#smmy#######",
	"#mmsy#u##u##",
	".#mms#w##w##",
	"..#mssmmmm#.",
	"...#ddmmm#..",
	"....#####...",
]

const FEATHER := [
	"w...",
	"iwl.",
	".ily",
	"..yy",
	"...g",
]

const WINGS := [
	"...l...",
	"..yyy..",
	"ua.w.au",
	".awwwa.",
	"..uwu..",
	"...w...",
	"...i...",
]

const FLAME := [
	"....l..",
	"...yl..",
	".y.yly.",
	".ylyyly",
	"yylwwly",
	".ylwly.",
	"..yyy..",
]

# 辎重兵的卷毯、背架和提灯分开绘制，便于行走时错开摆动。
const PACK := [
	".############.",
	"#yyylyyyyyyyg#",
	"#gorroogyroog#",
	"#gtttrogyrttg#",
	"#grrrrogyrrog#",
	"#gyyyggyygyyg#",
	"#oggggillsygo#",
	"#rtttrgyygrtr#",
	"#rytrrogyortr#",
	"#grtrrogyrrog#",
	"#ygggggyggggg#",
	"#ooooooorooo#.",
	".###########..",
]

const BEDROLL := [
	"..##########..",
	".#aaauuyuaay#.",
	"#auuacaycccyb#",
	"#acbucbybbbyb#",
	"#bacacngbbbg#.",
	".#bbbnn####...",
	"..####........",
]

const PORTER_CAP := [
	".....#######......",
	"...##caaauua#.....",
	"..#ccuuaaaaca#....",
	".#bcaaccccbcca#...",
	".#bgyllyyyyyyg#...",
	"#nrooogggrrrrro##.",
	"#gyyyllllyyyyyyyg#",
	".#ggoo###########.",
	".#bbcb##uu##uu##..",
	"..#bca##ww##ww##..",
	"..#bcca#aa##aa##..",
	"...#bcca######c#..",
	"....#caaauuuac#...",
	".....##ccaaa#.....",
	".......#####......",
]

const LANTERN := [
	"..###..",
	".#g.y#.",
	".#g.y#.",
	"##yyy##",
	"#oggyg#",
	"#gywly#",
	"#ylwly#",
	"#gllgy#",
	"#oggyo#",
	".#####.",
]
