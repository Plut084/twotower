extends Node2D

const TINTS := [Color("#e7ac58"),Color("#68b9ec"),Color("#be8df2"),Color("#ed7370"),Color("#86d3ad"),Color("#bf9678"),Color("#ecc569"),Color("#6cd8de"),
	Color("#ef784f"),Color("#ffa140"),Color("#74bdf2"),Color("#ee8e7a"),Color("#5edba0"),Color("#f59662"),Color("#ffd479"),Color("#6fd5ae"),
	Color("#e94f62"),Color("#6bacdf"),Color("#d1a572"),Color("#ff8460"),Color("#bd8df9"),Color("#87aecb"),Color("#f6bb6b"),Color("#ff6751"),
	Color("#b6cedb"),Color("#629de9"),Color("#e388db"),Color("#ffd461"),Color("#87b5bd"),Color("#f56c50"),Color("#8cc9ea"),Color("#e6b474"),
	Color("#59cec8"),Color("#ffb853"),Color("#ffdb6b"),Color("#b78af4"),Color("#85cd90"),Color("#66c4fa"),Color("#ff9761"),Color("#eb9252")]
# 每行用 / 分隔像素行。深浅三色随军令变化，金属、木材与宝石共用调色板。
const ART := [
	# 补给令 · 粮袋
	"....lh.glm/....lmylmd/.....wmdw/....ygyggg/...hllymlld/..hlllmmlmmd/.hlmmggggmmmd/.llmgyyyygmmd/.lmmgyhhygmdd/.mmmdgyygdmdd/.lmmmddddmmdv/..dmmlmmmdvv/...vddddddv",
	# 征兵令 · 羽盔
	".....rrrrre/...roorrrree/..ror....reee/..re......ree/..e..yygg..re/....hlhlmmd/...hlllmmlmd/..phlmmmlmmdv/..hllyyyyyyyg/..mlmgwkkgygg/..mmv.hhkg/..mdv.wskg/..ldn..sgg/..dd...gg",
	# 施法令 · 星杖
	".........h/........hpm/...y...hpmlm/..yhy.hplmmdv/...g...lmmdv/......y.dmddg/......gygvgw/.......yygg..y/......gsg...yhy/.....gyg.....g/....gwg/...gsg/..gyg/.hyw/.gg",
	# 号令 · 军旗
	"..h/.ygy/..ghllll/..ylmmmllmmmd/..ylmhmmmlmdd/..ylhyhmmmd/..ylmhmmmdl/..ylmmmmdlmm/..gwdddmmlmmd/..g....ddddv/..g/..w/..g/.ygg",
	# 轻装行军 · 翼靴
	"hhhhhl/..llmlhhl/..hhhhmmlld/.lllmllmmlgyg/...hhhlmyyhmd/....llgywmmdv/.....lymmmdv/......ygggmd/.....wyhhyg/.....gmgywmmd/.....yllmmmdgd/.....wggggggww",
	# 泥泞道路 · 泥脚印
	"..hll/...lmm...h/..hlmm..hlm/..lmmd...d/..mmd/...dv....llm/..hml...hlmmv/..mmd...lmmmvv/...d....mmmdv/.m...d..dmmv/...mm....vv/lmmd...lhm..md/.dv..ddmmmdddv",
	# 战时征调 · 金币与征调书
	"..hhhhhhhhhh/.hyyyyyyyyyyg/.gwwwwwwwwwgg/..hllllllly/..hlwwwllly/..hllllllly/..hlwwwwlgggg/..hlllllgyyyyg/..hlwwgyyhymyg/.gyyyygyyhmymyg/.hyyyygyymgyyyw/..ggggwgyyyygw/........ggggg",
	# 魔力乱流 · 漩涡
	"....lphllll/..lphhllmmmd/.lplmm...lmmd/.hlm..lpl..dd/lhm..lphpll.d/lm..lpm..lm.m/lm..lm.y..m.m/.m..lm.g..m.m/.m..lmm..mm.lm/.md...mmmd.mhl/..dd......lhl/...dmmmmmllm/.....dmmmd",
	# 进攻令 · 直剑
	"...........h/..........has/.........hasn/........hasn/.......hasn/..y...hasn/..hy.hasn/...yghsn/....ygy/...wbyyg/..wg..hg/.yg....g/gg",
	# 强袭令 · 爆裂
	"......h.....m/.l....hl...om/.om..hlm..om/..ym.lymmlom/..lyohyyyymd/..moyyhhyym...l/lloyyhhhyyoolm/..moyhhhylmd/..lmyyyyllm/.om.molm.mom/.d..ml.m..md/...lm......d",
	# 备战令 · 护盾
	"......hy/...yyyhyyyg/.yyhlhllmlgg/.yghlhlmlmgd/.ygllhlmmmgw/.ygmmhlmmdgw/.ygmmhlmmdgw/.ygmmhlmddgw/..ygmhlmdgw/..ygmhlmdgw/...ygmldgw/....ygmgw/.....ygw/......w",
	# 反击令 · 回转箭头
	".....l/....hl/...hlm/..hplllllll/.hllmmmmmmmlm/hllmmddddmmmlm/.lmmm......mlm/..lmmm.....mmd/...mmd.....mmd/....md....mmd/.....d..mmmd/.......mmmd/......mdd",
	# 急救令 · 药箱
	"....hyyygg/....g....w/..pllllllllm/.hlmmmmmmmllm/hymlmhhmmmllym/lymmlhhmmmllgd/gwmhhhhhhmmdwd/lmmhhhhhhmmmmd/lmmmlhhmmmmmmd/lmmmlhhmmmmmmd/mgddddddddddgv/.vddddddddddv",
	# 破城令 · 开裂城塔
	".ha..ha..ha/.as..as..as/.ssnsssnsss/..nnnr.nnn/..asr.sssn/..sr..ansn/..ssro..ss/..asssr.ss/..nssr.asn/.assr..nsnn/.ssr..asssn/asn..ssssssn/ggg..ggggggg",
	# 整军令 · 叠牌
	"....yhhhhhhyyg/....ysssssssdg/..yhhhhhhyyg.g/..hassssssdgwg/hyyyyyyyyg.g.g/hgwwwwwwgg.g.g/hgwgyygwgg.g.g/hgwyhhywgg.ggw/hgwgyygwgg.gw/hgwwwwwwgg/hyyyyyyyyg/gggggggggw",
	# 急行令 · 双箭头
	"hl.....hl/hlm....hlm/.hlm....hlm/..hlm....hlm/...hlm....hlm/....hlm....hlm/....lmd....lmd/...lmd....lmd/..lmd....lmd/.lmd....lmd/lmd....lmd/md.....md",
	# 背水一战 · 逆浪
	"......h/.....hyl/....hyyyl/...hylhlyl/..hlyhhhlyl/.....hlm/.....lmm/.....lmd/.ab..lmd..ab/hhab.....hhbb/abbhbbbaahbbn/.nbbaahhbbbn/..nnnbbbnn",
	# 坚壁清野 · 木栅栏
	"..h....h....h/.ygg..ygg..ygg/.gwg..gwg..gwg/.gwk..gwk..gwk/llhllllhllllhll/mdyddddyddddydm/.gwk..gwk..gwk/.gwk..gwk..gwk/llhllllhllllhll/mdyddddyddddydm/.gwk..gwk..gwk/.wwk..wwk..wwk",
	# 箭矢短缺 · 断箭
	".........hhhhh/..........ahs/..........hasn/.........yg.sn/........yg..sn/.......yg....n/..r..r/...r..o.r/....rr.r/...g.r/..yg..r/.hygg/lyg..g/mg",
	# 战鼓擂动 · 战鼓
	".hy........hy/..yg......yg/...wg....gw/....ww..ww/..hhhhhhaaaa/.hlyyyyyyyyyg/.gwwwwwwwwwww/.rhyrrhyrrhyr/.ryorryorryor/.yrryyrryyrry/.ereeeereeeer/.yygyyygyyygy/..gggggggggg",
	# 魔力充盈 · 药瓶
	".....yygg/.....ggww/....haaaas/.....a..n/....hs..sn/...ha....sn/..hsplllllsn/.hsmmmlhlmmsn/.hsmlmhhlmmdn/.hshmmmmmmmdn/.nsmmmmmllmdn/..nsllllllsn/...nnnnnnn",
	# 重甲负担 · 铠甲
	".lll......lll/hhllm....mllpp/hlmmdyyyygdmlh/mmlllmggmllldd/dnnhllmlllhmnd/..mmlhmmhlmd/..nmdlhhlmdn/...nmmllmdn/...nndmmdnn/...gyyygggg/...mggggmmn/..mmdn..nmdn/..dn......nd",
	# 战地征召 · 号角
	"...........hy/..........hyg/.........hygg/.......hyygyg/..hhhhhyyggyg/hyyyyyyggwwyg/ggggggwwwwwyg/..wwwwww..wgg/....rrr....wg/....ror/....rer/....e.r",
	# 破釜沉舟 · 燃烧的铁釜
	"......o/......hy..o/...o..hhy.ym/..mo.ohyyhym/..ommyhhyomd/..lmhyyyyhm/.aaassssssssn/hnnnnnnnnnnnnh/h.nasssd.ssn.h/.ndsss..ssndn/..nsnnr.ssnn/..nnss.ssnnn/...nnn.nnnn/..nn......nn",
	# 浓雾弥漫 · 雾带
	".....hhhh/....hplllm/..hhllllllmm/.pllllllllmmm/.mmmmmmmddddm/./hhhhhllllm/......llllmmmd/./..llllmmmmmd/mmmmmmmd..mmm",
	# 暴雨倾盆 · 雨云
	".....aaas/....ahhhhs/..aahhssssn/.ahhsssssssn/hhssssssnsssn/ssssssnnnnnnn/.nnnnnnnnnnn/...l...l...l/..hl..hl..hl/.hm..hm..hm/....l...l...l/...hl..hl..hl/..md..md..md",
	# 魔法禁区 · 封印
	"....oorrrr/..orr....rrr/.or...p...rre/.r...hpl.rr.e/or..hplmrr..re/r..hplmrrlm..e/r...lmrrlm...e/r....rrlm....e/r...rrlm.....e/rr.rr.m.....ee/.rrr........e/.rr........ee/..rrr....eee/....eeeeee",
	# 圣光普照 · 太阳
	"......hy/.h....yy....h/..y........y/...y.hhhh.y/....hyyyyl/...hyyhhhyl/hy.hyyhhyyg.yy/yy.hyyhyyyg.yg/...hyyyyyyg/....lyyyyg/...y.gggg.y/..y........y/.y....yy....y/......yg",
	# 护甲崩坏 · 碎盾
	".....hs..as/..hhhs..llss/hhlls..lllmss/hlllm..lllmns/hllm....lmmns/hlmmrrr..mmns/hmmmmorr..mns/.hmmdrr..mns/.hmmrr..mmns/..hmr..mmns/...n..mmds/.....dddn/......nn",
	# 战意高昂 · 火焰
	".......h/......ho/.....hoym/.....loym..o/...o.oyyym.oo/..olmyyyoloom/.hoyyyhhyommm/.oyyyhhhyylmm/hoyyhhhhhyomm/hoyyyhhhyylmm/.loyyyyyoomm/.mmlooyyoomm/...mmmmmmd",
	# 城防加固 · 城门
	"ha..ha..ha..ha/as..as..as..as/hssssssnsssssn/nnnnsnnnnnsnnn/.yygyyygyyygg/.slnssnsssnss/.assahhhhasns/.ssslyyyylsss/.ashywggwyass/.snhgwggwgsns/.assggyyggsas/.sssgwggwgssn/hssngwggwgnssn",
	# 孤军奋战 · 独行者
	".....hyyy/....yggggg/....gkkkkg/....gyhhyg/.....gggg..h/..rrrrgggr.a/.roosyyyys.a/ror.sggggs.s/rr..aggggs.n/e..rewkkwgyyy/..rrrsggs..g/.re..s..s/....sn..sn/...gww..gww",
	# 重整旗鼓 · 双向环箭
	"...hllll..h/..hlmmmmlll/.lm....lllm/lm......lmm/lm.....mmmd/md/dd........lm/lllm.....lm/lmm......lm/lmmm....lm/lmmmddmmdm/m..ddddd",
	# 紧急补给 · 双箱
	".....hyyyyg/....hyyyggg/...hyyyyggg/...gwwywwgg/hhyhhyygwwg/hyyyygggkwg/gyygygggggg/gwwywwkg/gwgygwkg/gggygggg/wwwwwwww",
	# 粮草充足 · 麦穗
	".....h/....hyl/.h..lym..h/.hy..m..hy/.myg.m.hyg/..mygmlyg/h..gmmmg..h/hy...m...hy/.yg..m..hy/..yg.m.ly/...ggmgg/.....m/.....d",
	# 弃旧迎新 · 旋转卡片
	"...hhhhh/...hlmmh..y/...hlmmh.yhy/h..hdddh..y/l..hhhhh..g/m.........g/d..hhhhh..g/y..habsh..g/yy.hbbbh/..ghsssh/...ggggg",
	# 战场回收 · 箱与向上箭头
	".....h/....hlm/...hllmm/..hlllmmm/....llm/....lmd/yg..lmd..yg/hyyyyyyyyyg/gwwgyyygwwg/ggwgwgwgwgg/gygggygggyg/wwwwwwwwwww",
	# 情报公开 · 眼睛
	"......h/..h...l...h/...l.....l/....lllll/..lhhhhhhhm/.lhhhabbhhhm/lhhhbhkkbhhhm/.mhhbbkkbhhm/..mhhbbbhhm/....mmmmm/......d",
	# 资源互换 · 双色箭头
	"........a/........aa/haaaaaaaaab/hbbbbbbbbbbb/........bbb/........bn/........n/...h/..ho/.hooooooooor/rrrrrrrrrrre/.rer/..er/...e",
	# 精兵征召 · 金星头盔
	".....h/....hyy/..hyyyyyg/....ygy/...y...g/..hassssn/...sahhss/.haasssssn/hsssslssssn/ssyyhyyygsn/sn..ggg..sn/sn...g...sn/.n...g...n"
]
const FIXED := {
	"h":Color("#fff9db"),"y":Color("#ffcf58"),"g":Color("#bf7335"),"w":Color("#774338"),
	"s":Color("#91b4d9"),"b":Color("#439cfa"),"r":Color("#f34956"),"o":Color("#ff9235"),
	"a":Color("#d2e9ff"),"n":Color("#496488"),"k":Color("#372238"),"e":Color("#9c314a")
}
const INK := Color("#0a0b20")
static var _patterns := {}

var kind := 0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func place(parent: Node, id: int, center: Vector2, pixel: int):
	var emblem = new()
	emblem.kind = id
	emblem.position = center.round()
	emblem.scale = Vector2.ONE * pixel
	parent.add_child(emblem)
	return emblem

func _draw() -> void:
	draw_pattern(ART[kind],TINTS[kind])


func draw_pattern(art: String, tint: Color) -> void:
	# 图鉴、主菜单和战场共享纹样。固定逻辑尺寸，放大的军令用半格描边。
	var key := art+tint.to_html()
	if not _patterns.has(key):
		_patterns[key] = pixel_texture(art,tint)
	var texture: Texture2D = _patterns[key]
	var extent := texture.get_size()*0.5
	draw_texture_rect(texture,Rect2(-(extent*0.5).floor(),extent),false)


static func pixel_texture(art: String, tint: Color, small := false) -> Texture2D:
	var palette := FIXED.duplicate()
	palette.merge({"p":tint.lightened(0.74),"l":tint.lightened(0.35),"m":tint,
		"d":tint.lerp(INK,0.36),"v":tint.lerp(INK,0.63)})
	var rows := art.split("/")
	var width := 0
	for row in rows:
		width = maxi(width,row.length())
	var extent := Vector2i(16,16) if small else Vector2i(width+2,rows.size()+2)
	var offset := (extent-Vector2i(width,rows.size()))/2
	var step := 1 if small else 2
	var image := Image.create(extent.x*step,extent.y*step,false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var key := rows[y][x]
			if key == ".":
				continue
			var origin := (Vector2i(x,y)+offset)*step
			image.fill_rect(Rect2i(origin,Vector2i.ONE*step).grow(1),INK)
	# 从左上方打光。只在材质边缘画亮边，保留内部大片纯色。
	for y in rows.size():
		var above := rows[y-1] if y else ""
		var below := rows[y+1] if y+1 < rows.size() else ""
		for x in rows[y].length():
			var key := rows[y][x]
			if key == ".":
				continue
			var origin := (Vector2i(x,y)+offset)*step
			var color: Color = palette[key]
			var top := x >= above.length() or above[x] == "."
			var left := x == 0 or rows[y][x-1] == "."
			var right := x+1 >= rows[y].length() or rows[y][x+1] == "."
			var bottom := x >= below.length() or below[x] == "."
			var sun := 0.12 - (0.10*x/width + 0.17*y/rows.size())
			color = color.lerp(Color.WHITE,sun) if sun>0 else color.lerp(INK,-sun)
			if small:
				if bottom and not top:
					color = color.lerp(INK,0.18)
				elif top or left:
					color = color.lightened(0.10)
				image.set_pixelv(origin,color)
				continue
			var rim := color.lightened(0.35)
			var shade := color.lerp(INK,0.32)
			image.set_pixelv(origin,rim if top or left else color)
			image.set_pixelv(origin+Vector2i.RIGHT,rim if top else (shade if right else color))
			image.set_pixelv(origin+Vector2i.DOWN,shade if bottom else (rim if left else color))
			image.set_pixelv(origin+Vector2i.ONE,shade if bottom or right else color)
	return ImageTexture.create_from_image(image)
