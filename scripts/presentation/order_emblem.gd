extends Node2D

const TINTS := [Color("#e7ac58"),Color("#68b9ec"),Color("#be8df2"),Color("#ed7370"),Color("#86d3ad"),Color("#bf9678"),Color("#ecc569"),Color("#6cd8de"),
	Color("#ef784f"),Color("#ffa140"),Color("#74bdf2"),Color("#ee8e7a"),Color("#5edba0"),Color("#f59662"),Color("#ffd479"),Color("#6fd5ae"),
	Color("#e94f62"),Color("#6bacdf"),Color("#d1a572"),Color("#ff8460"),Color("#bd8df9"),Color("#87aecb"),Color("#f6bb6b"),Color("#ff6751"),
	Color("#b6cedb"),Color("#629de9"),Color("#e388db"),Color("#ffd461"),Color("#87b5bd"),Color("#f56c50"),Color("#8cc9ea"),Color("#e6b474"),
	Color("#59cec8"),Color("#ffb853"),Color("#ffdb6b"),Color("#b78af4"),Color("#85cd90"),Color("#66c4fa"),Color("#ff9761"),Color("#eb9252")]
# 每行用 / 分隔像素行。深浅三色随军令变化，金属、木材与宝石共用调色板。
const ART := [
	# 补给令 · 粮袋
	"....hlhhlh/....lmmmlm/.....dmmd/....gggggg/...lhlllllm/..lhllllllmm/.lhllggggllmm/.lllggyygglmm/.lllgyhhygllm/.mllygyygllmm/.mlllggggllmm/..mmlllllmmm/...dddddddd",
	# 征兵令 · 羽盔
	".....rrrrrr/...rrrooorrr/..rroo....rrr/..ro.......rr/..r..gggg...r/....hlllllm/...hllmmmmlm/..hllmmmmmmmd/..llllggggggg/..mmmdggggggg/..mmd....g/..mmd.hh.g/..mmd.ml.g/..dd..mm",
	# 施法令 · 星杖
	".........h/........hlm/...y...hllmm/..yyy.hllmmmd/...y...hlmmd/......g.mmd.g/......gggdgg/.......gggg..y/......gwg...yyy/.....gwg.....y/....gwg/...gwg/..gwg/.yyg/.gg",
	# 号令 · 军旗
	"..y/.ygy/..glllll/..glmmmmllmmm/..glmhmmmmmmd/..glhhhmmmd/..glmhmmmmd/..gmmmmmmmmd/..gddddmmmmmd/..w....ddddd/..w/..w/..g/.ygy",
	# 轻装行军 · 翼靴
	"hhhhhh/..hllllhh/..hhlllllh/.hhhhlmmmmdgg/..hlllllmggmd/...hhhlmggmmd/.....hlgmmmd/......gmmmd/.....wggggg/.....wggwwww/.....wwwwwwgg/.....ddddddddd",
	# 泥泞道路 · 泥脚印
	"..lll/...llm...l/..llmm..lll/..llmm...l/..mmm/...dd....llm/..lll...hllmm/..mmm...hllmm/........llmmm/.m......mmm/...mm...dd/lllm...lll..mm/.dd....mmmllmm",
	# 战时征调 · 金币与征调书
	"..hhhhhhhhhh/.hyyyyyyyyyyg/.hggggggggggg/..hyllllllg/..hywwwwlyg/..hyyyyyyyg/..hywwwyygggg/..hyyyyygyyyyg/..hywwgyyhyyyg/.ggggggyyhhyyyg/.hyyyygyyhhyyyg/..ggggggyyyyyg/........ggggg",
	# 魔力乱流 · 漩涡
	"....lllllll/..llhhllllmm/.lhhmm...llmm/.lhm..lll..mm/lhm..lhhhll.m/lm..lhm..ll.m/lm..lm.y..l.m/.m..lm.y..l.l/.m..lll..lm.hl/.mm...lllm.mhl/..mm......mhl/...mmmmmmlll/.....lllll",
	# 进攻令 · 直剑
	"...........h/..........hhs/.........hhss/........hhss/.......hhss/..g...hhss/..yg.hhss/...yghss/....ygg/...wgygg/..wg..yg/.yg....g/gy",
	# 强袭令 · 爆裂
	"......h.....m/.l....hl...lm/.lm..hlm..lm/..lm.hlmmllm/..lllhyyylmm/..mlyyhhylm...l/lllyyhhhyyllll/..mlyhhhylmm/..lmyyyyllm/.lm.mllm.mlm/.m..ml.m..mm/...lm......m",
	# 备战令 · 护盾
	"......yy/...yyyhgyyy/.yyhllllllgy/.yglllhlllmg/.yglmmhmmmmg/.yglmmhmmmmg/.yglmmhmmmmg/.ygmmmhmmdmg/..ygmmhmmdg/..ygmmhmdgg/...ygmhddg/....ygmdg/.....ygg/......g",
	# 反击令 · 回转箭头
	".....h/....hh/...hhl/..hhlllllll/.hhlllllllllm/hhllmmmmmmmmlm/.llmmm.....mlm/..lmmm.....mlm/...lmm.....mlm/....mm....mlm/.....m..mlllm/.......mllmm/......mmm",
	# 急救令 · 药箱
	"....gggggg/....g....g/..llllllllll/.hllllllllllm/hmmmmhhmmmmmmh/lmmmmhhmmmmmml/lmmhhhhhhmmmml/lmmhhhhhhmmmml/lmmmmhhmmmmmml/lmmmmhhmmmmmml/mddddddddddddm/.mmmmmmmmmmmm",
	# 破城令 · 开裂城塔
	".ss..ss..ss/.hh..hh..hh/.ssssssssss/..sssr.sss/..ssr.ssss/..sr..ssss/..ssrr..ss/..ssssr.ss/..sssr.sss/.sssr..ssss/.ssr..sssss/ssr...ssssss/gggg..gggggg",
	# 整军令 · 叠牌
	"....mmmmmmmmmm/....mhhhhhhhhm/..gggggggggg.m/..gyyyyyyyyg.m/llllllllll.g.m/lhhhhhhhhl.g.m/lhlyyyylhl.g.m/lhlyggylhl.gmm/lhlyggylhl.gg/lhlyyyylhl/lhhhhhhhhl/lmmmmmmmml",
	# 急行令 · 双箭头
	"hh.....hh/hhl....hhl/.hhl....hhl/..hhl....hhl/...hhl....hhl/....hhl....hhl/....llm....llm/...llm....llm/..llm....llm/.llm....llm/llm....llm/mm.....mm",
	# 背水一战 · 逆浪
	"......h/.....hhl/....hhyyl/...hhyhyyl/..hyyhhhyyl/.....lhm/.....lhm/.....lhm/.bb..mmm..bb/hhbb.....hhbb/bbhhbbbhhhbbb/.bbbhhhhbbbb/..bbbbbbbb",
	# 坚壁清野 · 木栅栏
	"..y....y....y/.ygy..ygy..ygy/.ggg..ggg..ggg/.gwg..gwg..gwg/lllllllllllllll/mhmmmmmhmmmmmhm/.gwg..gwg..gwg/.gwg..gwg..gwg/lllllllllllllll/mhmmmmmhmmmmmhm/.gwg..gwg..gwg/.www..www..www",
	# 箭矢短缺 · 断箭
	".........hhhhh/..........hssh/..........hssh/.........g.hsh/........g...hh/.......g.....h/....r/...rr.rr/....rr.r/.....r/...g..r/.lg/lgm/mm",
	# 战鼓擂动 · 战鼓
	".yy........yy/..yg......gy/...wg....gw/....ww..ww/..hhhhhhhhhh/.hyyyyyyyyyyh/.gggggggggggg/.rlyrrlyrrlyr/.rylrrylrrylr/.yrryyrryyrry/.rrrrrrrrrrrr/.gggggggggggg/..yyyyyyyyyy",
	# 魔力充盈 · 药瓶
	".....gggg/.....wwww/....hhhhhh/.....s..s/....hs..ss/...hs....ss/..hsllllllss/.hsmmmmhlmmss/.hsmmmhhlmmms/.hsmhmmmmmmms/.hsmmmmmllmms/..ssllllllss/...ssssssss",
	# 重甲负担 · 铠甲
	".lll......lll/hhllm....mllhh/hlllmggggmlllh/mmllllggllllmm/dmmhllllllhmmd/..mmlhmmhlmm/..mmmlhhlmmm/...mmllllmm/...dmmmmmmd/...gggyyggg/...mmmggmmm/..mmmddddmmm/..dd......dd",
	# 战地征召 · 号角
	"...........yy/..........ygy/.........yggy/.......yygggy/..yyyyyyggggy/ggyyyyggggggy/ggggggggwwwgy/..wwwwww..wgy/....rrr....wy/....ror/....ror/....r.r",
	# 破釜沉舟 · 燃烧的铁釜
	"......l/......hl..l/...l..hhl.lm/..lm.lhylhlm/..lllhyyhllm/..lmhyyyyhm/.ssssssssssss/hhddddddddddhh/h.dssssd.ssd.h/.sdsssd.ssdds/..dssssd.sdd/..ddssd.sddd/...ddd.dddd/..ss......ss",
	# 浓雾弥漫 · 雾带
	".....hhhh/....hllllh/..hhllllllhh/.hllllllllllh/.mmmmmmmmmmmm/./hhhhhhhhhh/......llllllll/./..llllllllll/mmmmmmm...mmm",
	# 暴雨倾盆 · 雨云
	".....ssss/....shhhhs/..sshhsssss/.shhssssssss/hhsssssssssss/sssssssssssss/.ddddddddddd/...l...l...l/..hl..hl..hl/.hm..hm..hm/....l...l...l/...hl..hl..hl/..hm..hm..hm",
	# 魔法禁区 · 封印
	"....rrrrrr/..rrr....rrr/.rr...l...rrr/.r...hlm.rr.r/rr..hlmmrr..rr/r..hlmmrrlm..r/r...lmrrlm...r/r....rrlm....r/r...rrlm.....r/rr.rr.m.....rr/.rrr........r/.rr........rr/..rrr....rrr/....rrrrrr",
	# 圣光普照 · 太阳
	"......yy/.y....yy....y/..y........y/...y.hhhh.y/....hyyyyl/...hyyyyyyl/yy.hyyhhyyl.yy/yy.hyyhhyyl.yy/...hyyyyyyl/....lyyyyl/...y.llll.y/..y........y/.y....yy....y/......yy",
	# 护甲崩坏 · 碎盾
	".....hs..ss/..hhhs..ssss/hhlls..llllss/hlllm..llllms/hllm....llmms/hlmmrrr..mmms/hmmmmmrr..mms/.hmmmrr..mms/.hmmrr..mmms/..hmr..mmms/...s..mmms/.....ddds/......ds",
	# 战意高昂 · 火焰
	".......h/......hl/.....hhlm/.....hllm..l/...l.hlllm.ll/..llmllhllllm/.hllmlhhlmlmm/.hlllhyyhllmm/hlllhyyyyhlmm/hlllhyyhyhlmm/.lllhhhhhhmm/.mmllhhhhmmm/...mmmmmmm",
	# 城防加固 · 城门
	"ss..ss..ss..ss/hh..hh..hh..hh/hsssssssssssss/ssssssssssssss/.gggggggggggg/.slssssssssls/.sssshhhhssss/.ssshgggghsss/.sssgwggwgsss/.sssgwggwgsss/.sssggyyggsss/.sssgwggwgsss/hsssgwggwgsssh",
	# 孤军奋战 · 独行者
	".....yyyy/....yggggg/....gddddg/....gyhhyd/.....gggg..h/..rrrrgggr.h/.rrrsyyyys.h/rrr.sggggs.h/rr..sggggs.g/r..rrwwwwgyyy/..rrrsggs..g/.rr..s..s/....ss..ss/...www..www",
	# 重整旗鼓 · 双向环箭
	"...hllll..l/..hmmmmmlll/.lm....llll/lm......lll/lm.....llll/md/dd........dm/llll.....dm/lll......dm/llll....dm/lllmmmmmd/l..ddddd",
	# 紧急补给 · 双箱
	".....hyyyyg/....hyyyygg/...hyyyyggg/...gwwywwgg/hyyyyyygwwg/yyyyygggwwg/gwwywwggggg/gwwywwgg/gwwywwgg/gggygggg/wwwwwww",
	# 粮草充足 · 麦穗
	".....h/....hyl/.h..lym..h/.yl..m..ly/.myl.m.lym/..mylmlym/h..dmmmd..h/yl...m...ly/.yl..m..ly/..yl.m.ly/...mmmmm/.....m/.....d",
	# 弃旧迎新 · 旋转卡片
	"...hhhhh/...hlmmh..y/...hlmmh.yyy/h..hdddh..y/l..hhhhh..g/m.........g/d..hhhhh..g/y..hbbbh..g/yy.hbbbh/..ghsssh/...hhhhh",
	# 战场回收 · 箱与向上箭头
	".....h/....hlm/...hllmm/..hlllmmm/....llm/....llm/gg..lld..gg/gyyyyyyyyyg/gwwwwywwwwg/gwwwwywwwwg/gggggyggggg/wwwwwwwwwww",
	# 情报公开 · 眼睛
	"......h/..h...l...h/...l.....l/....lllll/..lhhhhhhhm/.lhhhbbbhhhm/lhhhbbddbhhhm/.mhhbbddbhhm/..mhhbbbhhm/....mmmmm/......d",
	# 资源互换 · 双色箭头
	"........b/........bb/hbbbbbbbbbb/bbbbbbbbbbbb/........bbb/........bb/........b/...r/..rr/.rrrrrrrrrrh/rrrrrrrrrrrr/.rrr/..rr/...r",
	# 精兵征召 · 金星头盔
	".....y/....yyy/..yyyyyyy/....ygy/...y...y/..hssssss/...sshhss/.hssssssss/hssssssssss/ssggyyyygss/ss..ggg..ss/ss...g...ss/.s...g...s"
]
const FIXED := {
	"h":Color("#fff9db"),"y":Color("#ffcf50"),"g":Color("#c67a32"),"w":Color("#734138"),
	"s":Color("#91b4d9"),"b":Color("#439cfa"),"r":Color("#ef4655"),"o":Color("#ff9235")
}

var kind := 0

static func place(parent: Node, id: int, center: Vector2, pixel: int):
	var emblem = new()
	emblem.kind = id
	emblem.position = center.round()
	emblem.scale = Vector2.ONE * pixel
	parent.add_child(emblem)
	return emblem

func _draw() -> void:
	var tint: Color = TINTS[kind]
	var palette := FIXED.duplicate()
	palette["l"] = tint.lightened(0.35)
	palette["m"] = tint
	palette["d"] = tint.darkened(0.46)
	var rows: PackedStringArray = ART[kind].split("/")
	var width := 0
	for row in rows:
		width = maxi(width,row.length())
	var origin := Vector2(-floori(width*0.5),-floori(rows.size()*0.5))
	for outline in [true,false]:
		for y in rows.size():
			for x in rows[y].length():
				var key := rows[y][x]
				if key == ".":
					continue
				var tile := Rect2(origin+Vector2(x,y),Vector2.ONE)
				if outline:
					draw_rect(tile.grow(1),Color("#0e0b20"))
				else:
					draw_rect(tile,palette[key])
