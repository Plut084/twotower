extends RefCounted

const Emblem = preload("res://scripts/presentation/hud/order_emblem.gd")

# 每枚图标使用 14×14 的画心，外围留 1 像素描边。名称用于辅助朗读。
const SWORD := [Color("#7fbde8"),
	"...........phh/..........phhs/.........phhsn/........phhsn/.......phhsn/..y...phhsn/..hy.phhsn/...hyhhsn/....hyhng/...wybyg/..wgw.hy/lygw...yg/hyw.....y/gg"]
# 战势与战势消耗共用蓝色三股火焰，和橙红色火球术区分。
const MOMENTUM := ["战势", Color("#2cceff"),
	".......m/......lm/.....lmb/...m.lmbb..m/..lm.lmmb..lm/..lmblplmb.lm/.lmmbppplmblmb/.lmmlpaplmmmb/.lmlpahaplmmb/.lmpahhhapmmb/.bmlahhhalmbb/..bmlaaalmbb/...bbmmmbbb/.....bbbb"]
const ICONS := {
	"attack": ["攻击"] + SWORD,
	"damage": ["伤害"] + SWORD,
	"hp": ["生命", Color("#f6425d"),
		"..lll....lll/.lpppl..llllm/lphhplllmmmmdv/lhhplllmmmmmdv/lpplllmmmmmmdv/llmlmmmmmmmmdv/lmmmmmmmmmmddv/.mmmmmmmmmddv/..mmmmmmmddv/...mmmmmddv/....mmmddv/.....mddv/......dv"],
	"range": ["射程", Color("#58d9ff"),
		"......hh/....llhhll/..llmmhhmmll/..lm..mm..ml/.lm........ml/.lm...yy...ml/hhmm.yhhy.mmhh/hhmm.yhhy.mmhh/.lm...yy...ml/.lm........ml/..lm..mm..ml/..llmmhhmmll/....llhhll/......hh"],
	"cost": MOMENTUM,
	"momentum": MOMENTUM,
	"shield": ["护盾", Color("#4195ee"),
		"......ph/....plhhll/..phhhlllmlm/phlllpmmddllmd/lhlmhpmlmdmmdv/lmlhpmmlmdmmdv/lmhpmmmlmdmmdv/lmmmmmmldmmmdv/.lmmmmmldmmdv/.lmmmmmldmmdv/..lmmmmldmdv/...lmmmlddv/....lmmlvv/......md"],
	"heal": ["治疗", Color("#39e89d"),
		".....llll/.....lhpm/.....lpmm/.....lpmm/.....lpmm/llllllpmlllllm/lhhpppppppppmm/lpmmmmmmmmmmmd/mmmmmmpmmmmmmd/.....lpmm/.....lpmm/.....lpmm/.....lmmm/.....mmmd"],
	"ward": ["圣盾", Color("#ffa721"),
		"......hh/....hyyyyh/..hyygddgyyy/hyygddhhddggyy/yggdddhhdddgym/ygddhhhhhhddym/ygddhhhhhhddym/ygddddhhdddgym/.ygdddhhddgym/.ygdddhhddgym/..ygdddddgym/...yggddggm/....yyggym/......yy"],
	"frost": ["冻结", Color("#48daff"),
		"......ll/...l..hh..l/.l..llhhll..l/.pl..lhhl..lp/llph..hh..hpll/..llhhhhhhll/....lhpphl/....lhpphl/..llhhhhhhll/llph..hh..hpll/.pl..lhhl..lp/.l..llhhll..l/...l..hh..l/......ll"],
	"bolt": ["雷霆", Color("#b487ff"),
		".......lllm/......lphm/.....lphm/....lphm/...lphm/..lphmllplllm/.lphhhhhhhmlm/lmmmmmmphmmd/......phmmd/.....phmmd/....phmmd/...phmmd/..phmd/..md"],
	"root": ["定身", Color("#ee9945"),
		".....plll/....pymmmm/...py....lm/..py......lm/..py......lm/..lm......dm/.hlyyyyyyyyyl/.lyllmmmmmmmd/.lmmmkkkkmmmd/.lmmmkkkkmmmd/.lmmmdkkdmmmd/.lmmmdkkdmmmd/.lmmmmmdddddd/..dddddddddd"],
	"move": ["移动", Color("#41e7c1"),
		"hl....hl/hpl...hpl/.hpl...hpl/..hpl...hpl/...hpl...hpl/...lhpl..lhpl/...lhpm..lhpm/...lpmd..lpmd/..lpmd..lpmd/.lpmd..lpmd/lpmd..lpmd/lmd...lmd"],
	"shift": ["上下位移", Color("#43edc0"),
		"......hh/.....lhhl/....lhhhhl/...lhhllhhl/..lhlmppmlhl/.....lpmd/.....lpmd/.....lpmd/.....lpmd/..lmmlpmlmmd/...lmmpmmmd/....lmmmd/.....lmd/......d"],
	"cards": ["卡牌", Color("#e7aa62"),
		"....lpppppppl/...lygggggggym/...lglppppllgm/.llllllllymmlm/hyyyyyyyygmmym/hymddddmygmmym/hymmyymmygmmym/hymyhhymygmmym/hymmyymmygmmym/hymddddmygdddm/hyyyyyyyyg/lggggggggg"],
	"command": ["指令", Color("#ffb43b"),
		".hl/lyy/.ghyyyy/.yhpllmyyyyyl/.yhllhlllmmlly/.yhlhhhllmmmy/.yhhlhhhlmmm/.yhlhhhllmdd/.yhllhllmmmmd/.ygmmmgdddmmmd/.yg.......ddd/.yg/.yg/.gg"],
	"attach": ["友军附着", Color("#35ebc7"),
		"........llll/..h....lhhhmm/.hhh..lh...lmm/..h..lm.....hm/.....lm..p..hm/.....d..phl.mm/...lll.phl.mm/..mml.phl.mm/.ml..phl.dd/lm..phl..d/hm.....lm/hml...lm/.mmmmmm/..dddd"],
	"curse": ["敌军附着", Color("#ff567c"),
		"..llll/.llhhml/pl...lml..rrrr/hm....lml.rrrr/hm..h..lm/lm.lhp..d/.mm.lhp.lll/..mm.lhp.llm/...dd.lhp..lm/....d..lhp..md/.....lm.....md/......lm...lmd/.......mmmmmd/........dddd"],
	"volley": ["齐射", Color("#ffc863"),
		"...h.........h/..yh........yh/..yg....h...yg/..y....yh...y/.hy....yg..hy/.yg....y...yg/.y....hy...y/.h....yg...h/phh...y...phh/hhyg..h...hhyg/hy...phh..hy/h....hhyg.h/.....hy/.....h"],
	"sunder": ["破盾", Color("#7eb7fa"),
		".....p..lp/...plm..llld/.phlm..r.mmlmd/phllm.r..mdmdv/lhlm.rr.mmdmdv/lmm.rrr..mmddv/lm.rrrrr.mddmv/lm...rr..mmdmv/.lm.rr..lmdmd/.ll.rr.mmdmd/..lr..mmddd/..r..lmddd/....llmd/......d"],
	"ice_armor": ["冰甲", Color("#969aff"),
		"......hp/....lpplll/..llmdhhddll/llmhmdhhdmhmll/lmdphdhhdhpdml/lmdmlhhhhlmdmv/lmdmhhllhhmdmv/.mdmhhllhhmdv/.mdmlhhhhlmdv/..mphdhhdhpd/..dhmdhhdmhd/...dmmlhmdv/....dmhhmv/......md"],
	"seal": ["封魔", Color("#d47cff"),
		"....llllll/..llppppppll/.lmm..lm..rre/.pm...hm.rrdm/lp...hhhrre.ml/lp...lhrrl..ml/lmlhlhrrhhlhml/lmlhlrrlhhlhml/lm..rrhhl...ml/lm.rrhhh....ml/.mrr..hm...md/.rrm..lm..mmd/..ddmmmmmmd/....dddddd"],
	"wound": ["禁疗", Color("#f18db5"),
		".....llll...rr/.....lhhm..rhr/.....lhhm.rhr/.....lhh.rhr/.....lh.rhr/llllll.rhr.llm/lpppp.rhr.lhpm/lppp.rhr.lhppm/mmm.rhr.lmmmmm/...rhr.ppm/..rhr.lhm/.rhr.lphm/rhr..lppm/rr...mmmd"],
	"judgment": ["圣裁", Color("#ffb83d"),
		"......hy/..h...hy...h/..y...hy...y/..yyyyhyyyyy/.yg...hy...gy/.g.g..hy..g.g/g...g.hy.g...g/hyyyl.hy.lyyyh/gyyyg.hy.gyyyg/.ggg..hy..ggg/......hy/......hy/.....lyyg/...hyyyyyyg"],
	"gust": ["击退", Color("#58e9cc"),
		"........h/........ph/.llll...lph/.........lph/..hhhhhhhhpph/..ppppppppppph/..mmmmmmmmmlmd/........mlmd/llll.....md/........md"],
	"cleanse": ["净化", Color("#69fadb"),
		".....h/.....p.....h/....lpl...php/....lhl....h/...lmhlm/..llhhhll/hpphhhhhpph/..llhhhll/...lmhlm...l/....lhl...lhl/....lpl..lhhhl/.....p....lhl/.....h.....l"],
	"fire": ["烈焰", Color("#ff6233"),
		".......y/......hy/.....lym/..m..lyym/..lm.lyyym..m/..lmmyyyyym.mm/.lmyoyhyymmmm/lmyoyhhhyymmmd/lmyohhhhhyymmd/lmyoyhhhhyymmd/.mmyyhhhyyymd/.mmmyyyoyymmd/..dmmyyyymmd/....dddddd"],
	"counter": ["反击", Color("#ffb980"), Emblem.ART[11]],
}

static var textures := {}


static func texture(key: String) -> Texture2D:
	# 攻击力与伤害共用剑图标，朗读时仍区分两种含义。
	if key == "damage":
		key = "attack"
	elif key == "cost":
		key = "momentum"
	if textures.has(key):
		return textures[key]
	var entry: Array = ICONS[key]
	textures[key] = Emblem.pixel_texture(entry[2],entry[1],true)
	return textures[key]


static func place(parent: Node, key: String, rect: Rect2) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture(key)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = rect.position
	icon.size = rect.size
	icon.accessibility_name = ICONS[key][0]
	parent.add_child(icon)
	return icon


static func cost_badge(parent: Control, price: int, rect: Rect2, font: Font, points: int) -> void:
	place(parent,"cost",rect).name = "CostFlame"
	# 数字对齐焰心。战斗中的选目标、减费和融合动画会直接更新 Cost。
	var value := Label.new()
	value.name = "Cost"
	value.text = str(price)
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.position = rect.position + Vector2(0,roundf(rect.size.y*0.07))
	value.size = rect.size
	value.add_theme_font_override("font",font)
	value.add_theme_font_size_override("font_size",points)
	value.add_theme_color_override("font_color",Color("#08132d"))
	value.add_theme_color_override("font_outline_color",Color("#e5ffff"))
	value.add_theme_constant_override("outline_size",2)
	parent.add_child(value)
