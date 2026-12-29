extends SceneTree

const EffectText = preload("res://scripts/presentation/effect_text.gd")
const Icons = preload("res://scripts/presentation/effect_icons.gd")
const Spell = preload("res://scripts/cards/spell.gd")
const Tactics = preload("res://scripts/cards/tactics.gd")
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func visible_text(panel: Control) -> String:
	# 读取实际显示的文字，避免辅助朗读里的图标名称掩盖缺失的说明。
	var lines := PackedStringArray()
	for item in panel.find_children("*","Control",true,false):
		if item.is_visible_in_tree() and (item is Label or item is EffectText):
			lines.append(item.text)
	return "\n".join(lines).replace(" ","")


func has_preview(panel: Control) -> bool:
	var preview := panel.find_child("ActionPreview",true,false)
	return preview is Control and preview.is_visible_in_tree()


func check_layout(panel: Control, title: String) -> void:
	var bounds := panel.get_global_rect()
	var blocks: Array[Rect2] = []
	for child in panel.find_children("*","Control",true,false):
		if child.name in ["ActionPreview","SpellPreview"]:
			blocks.append(child.get_global_rect())
		elif not (child is Label or child is EffectText):
			continue
		else:
			# 预览内的飘字和拖动卡面跟随动作，单独验证小窗本身的位置。
			if child.find_parent("ActionPreview") or child.find_parent("SpellPreview"):
				continue
			var rect: Rect2 = child.get_global_rect()
			check(bounds.encloses(rect),title+" · 说明越出面板 "+child.text)
			if child is EffectText:
				check(child.fitted_points() >= 15,title+" · 说明字号过小 "+child.text)
			for block in blocks:
				check(not rect.intersects(block),title+" · 文字与其他区域重叠 "+child.text)
			blocks.append(rect)


func check_spell(panel: Control, item: Spell, title: String) -> void:
	var window = panel.find_child("SpellPreview",true,false)
	check(window != null and window.is_visible_in_tree(),title+" · 直接施法演示")
	if not window:
		return
	var count := 4 if item.uses_square() else (3 if item.effect == Spell.Effect.RAIN else 1)
	check(window.spell == item and window.fx.active == item and window.actors.size() == count,title+" · 法术和范围匹配")
	var time: float = window.elapsed
	await process_frame
	check(window.elapsed > time,title+" · 施法演示自动播放")
	window.elapsed = window.IMPACT
	window._advance()
	check(is_equal_approx(window.fx.progress,window.fx.IMPACT),title+" · 命中帧")
	window._process(window.LOOP-window.IMPACT+0.1)
	check(is_zero_approx(window.fx.progress),title+" · 下一轮重置")


func check_drag(window, kind: int, item, title: String) -> void:
	var fusion = window.fusion
	check(fusion != null,title+" · 预览展示拖牌")
	if not fusion:
		return
	window._advance(0.24)
	var from: Vector2 = fusion.start
	var price: int = item.attachment_price() if item is Spell else item.cost
	check(fusion.card.get_node("Cost").text == str(price),title+" · 拖动卡面费用")
	if item is Spell:
		check(fusion.portrait.icon == item.effect and fusion.portrait.position == from,title+" · 对应法术图标居中")
		check(window.actor.side == int(item.attaches_to_enemy()),title+" · 附着目标阵营")
	else:
		check(fusion.portrait.kind == kind,title+" · 对应士兵")
	var cursor: Vector2 = window.pointer.position
	window._advance(window.DROP-0.1)
	check(fusion.start.distance_to(fusion.target) < from.distance_to(fusion.target) and window.pointer.modulate.a > 0,title+" · 卡牌移向目标")
	check(window.pointer.position-cursor == (fusion.start-from).round(),title+" · 指针跟随卡牌")
	window._advance(lerpf(window.DROP,window.ABSORB,0.6))
	check(fusion.card.modulate.a == 0 and fusion.portrait.modulate.a > 0 and window.pointer.modulate.a == 0,title+" · 松手后图像从卡面分离")
	window._advance(window.ABSORB+0.05)
	check(fusion.burst > 0 and fusion.portrait.modulate.a == 0 and window.caption.modulate.a == 0,title+" · 吸收完成后才触发效果")
	if item is Spell:
		check(fusion.portrait.position == fusion.target and (window.actor.scale.x < 0) == item.attaches_to_enemy(),title+" · 图标吸入目标且保持朝向")
	window._advance(window.ABSORB+window.impact+0.25)
	check(not fusion.visible and window.caption.modulate.a > 0,title+" · 显示预览效果")
	window._advance(0.24)
	check(fusion.visible and fusion.burst < 0 and fusion.start == from and fusion.card.modulate.a == 1,title+" · 循环恢复手牌")


func check_flame(parent: Control, price: int, title: String) -> void:
	var icon := parent.get_node_or_null("CostFlame") as TextureRect
	var number := parent.get_node_or_null("Cost") as Label
	check(icon and icon.texture == Icons.texture("momentum") and icon.mouse_filter == Control.MOUSE_FILTER_IGNORE,title+" · 蓝焰不遮挡交互")
	check(number and number.text == str(price),title+" · 战势数字")
	if icon and number:
		var center := number.get_rect().get_center()
		check(icon.get_rect().has_point(center) and center.x == icon.get_rect().get_center().x,title+" · 费用位于焰心")


func check_base_cost(cards, index: int, copy: String) -> void:
	var title: String = cards.names[index]
	var ability: String = cards.court.rules.ability(index,true).replace(" ","")
	if not ability.is_empty():
		check(ability in copy,title+" · 保留技能效果及其消耗")
		copy = copy.replace(ability,"")
	check(copy.count("[momentum]") == 1 and "[momentum]%d战势" % cards.data[index].cost in copy and "[cost]" not in copy,title+" · 只标一次卡牌基础战势")


func check_card(cards, i: int) -> void:
	cards.tiles[i].pressed.emit()
	var panel: Control = cards.detail_panel
	var title: String = cards.names[i]
	var item = cards.data[i]
	var tile: Button = cards.tiles[i]
	check_flame(tile,item.cost,title)
	var category := "法术" if item is Spell else "士兵"
	check(category in visible_text(tile).split("\n") and "携带" not in tile.accessibility_description,title+" · 小卡只标类别，不显示携带张数")
	check(not tile.has_node("ActionType") and not tile.has_node("ActionIcon"),title+" · 一览小卡隐藏指令与附着角标")
	var base := panel.get_node_or_null("BaseTab") as Button
	var action := panel.get_node_or_null("ActionTab") as Button
	if not base or not action:
		check(false,title+" · 缺少详情页签")
		return
	check(base.accessibility_name == ("直接施法" if item is Spell else "基础部署"),title+" · 基础页签")
	check(action.accessibility_name == ("附着预览" if item is Spell else "指令预览"),title+" · 预览页签")
	var stats := visible_text(panel)
	check(not has_preview(panel) and title in stats,title+" · 选牌默认打开基础页")
	check("[cards]" not in stats and "出战" not in stats and "携带" not in stats,title+" · 隐藏详情牌数")
	check_base_cost(cards,i,stats)
	if item is Spell:
		check("伤害" in stats or "治疗" in stats or "冻结" in stats or "位移" in stats or "圣盾" in stats,title+" · 直接施法文字")
		check("施法范围" in stats and item.card_range().replace(" ","") in stats and item.instruction().replace(" ","") in stats,title+" · 独立显示范围与完整效果")
		await check_spell(panel,item,title)
	else:
		if item.attack == 0:
			check("无法攻击或反击" in stats and "0格" not in stats,title+" · 不显示攻击距离")
		else:
			check("射程" in stats and cards.ranges[i]+"格" in stats,title+" · 射程文字和格数")
		check(str(item.attack) in stats and str(item.max_hp) in stats,title+" · 部署攻击和生命数值")
		await process_frame
	check_layout(panel,title)
	action.pressed.emit()
	await process_frame
	check_layout(panel,title)
	var id: int = cards.actions[i]
	var effect := visible_text(cards.detail_panel)
	check(Tactics.action_target(id) in effect and cards.court.tactics.describe(id).replace(" ","") in effect,title+" · 完整目标与效果")
	check(not panel.find_child("SpellPreview",true,false),title+" · 切换后清理直接施法演示")
	check(has_preview(cards.detail_panel),title+" · 动画小窗")
	var window = cards.detail_panel.find_child("ActionPreview",true,false)
	if window:
		var t: float = window.elapsed
		await process_frame
		check(window.action == id and window.elapsed > t,title+" · 对应动画播放中")
		check_drag(window,i,item,title)
	check(Tactics.TITLES[id] in effect and "[momentum]" not in effect and "[cost]" not in effect,title+" · 指令与附着预览不重复标费")
	if id == Tactics.GUARD:
		check("护盾" in effect and str(Tactics.GUARD_SHIELD) in effect,title+" · 护盾文字和数值")
	elif id == Tactics.SUPPORT:
		check("射程" in effect and "+1" in effect,title+" · 援射效果")


func check_draft(cards) -> void:
	cards.open_prepare()
	var checked := 0
	for label in cards.court.page.find_children("*","Label",true,false):
		var i: int = cards.names.find(label.text)
		if i < 0:
			continue
		var hover := label.get_parent() as Control
		check_flame(hover,cards.data[i].cost,"备战")
		check(not hover.has_node("ActionType") and not hover.has_node("ActionIcon"),"备战卡面不显示角标")
		hover.mouse_entered.emit()
		var detail := hover.get_parent().get_node_or_null("CardDetail") as Control
		check(detail and detail.is_visible_in_tree(),"备战悬停显示详情")
		if not detail:
			continue
		var copy := visible_text(detail)
		check_base_cost(cards,i,copy)
		var id: int = cards.actions[i]
		check(Tactics.action_header(id).replace(" ","") in copy and "[command]" not in copy,"备战悬停以文字展示指令")
		check(cards.court.tactics.describe(id).replace(" ","") in copy,label.text+" · 备战完整效果")
		if cards.data[i] is Spell:
			check(cards.data[i].card_range().replace(" ","") in copy and cards.data[i].instruction().replace(" ","") in copy,label.text+" · 备战施法说明")
		check_layout(detail,label.text)
		hover.mouse_exited.emit()
		check(detail and not detail.visible,"移出后关闭备战详情")
		checked += 1
	check(checked == cards.data.size(),"遍历全部备战卡名")


func run() -> void:
	check(Icons.texture("attack") == Icons.texture("damage"),"攻击和伤害共用剑图标")
	check(Icons.texture("cost") == Icons.texture("momentum"),"战势消耗统一使用蓝色火焰")
	check(Icons.ICONS["momentum"][2] != Icons.ICONS["fire"][2],"战势与火球术的轮廓不同")
	var court = preload("res://scenes/court.tscn").instantiate()
	root.add_child(court)
	var cards = court._card_catalog
	for category in [1,2]:
		cards.filter_cards(category)
		for i in cards.tiles:
			await check_card(cards,i)
		var base := cards.detail_panel.get_node_or_null("BaseTab") as Button
		if base:
			base.pressed.emit()
			check(not has_preview(cards.detail_panel),"返回基础页隐藏动画")
	cards.filter_cards(3)
	check(not cards.detail_panel.has_node("ActionTab") and "生效时机" in visible_text(cards.detail_panel),"军令保留生效时机")
	check_draft(cards)
	court.start()
	court.show_page("cards",false)
	var match_cards = court._match_catalog
	match_cards.filter_cards(1)
	await check_card(match_cards,match_cards.chosen)
	match_cards.filter_cards(2)
	await check_card(match_cards,match_cards.chosen)
	check(paused,"浏览指令不解除对战暂停")
	court.back()
	check(not paused,"关闭一览后恢复对战")
	court.free()
	await create_timer(0.25,true,false,true).timeout
	print("Card catalog failures: ",failures)
	quit(failures)
