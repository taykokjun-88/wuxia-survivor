class_name GearScreen
extends RefCounted
## 装备界面（鼠标 + 手柄优先）：左 = 纸娃娃（立绘居中、五个槽位围着）；中 = 背包图标网格 + 分类 / 排序 / 管理；右 = 悬停（或手柄焦点）详情与对比。
## 状态都放在 GameHud（gear_equip / gear_discard / gear_tab / gear_sort / gear_view ……），这里只负责搭界面，
## 任何状态变化都调用 h._gear_refresh() 重建（和旧界面一样）。
##
## 操作：左键 / 手柄 A = 穿戴 / 卸下；右键 / 手柄 X = 锁定（防误售）；手柄 LB / RB = 切换分类页签；B / Esc = 返回。

const SLOT_POS := {
	"weapon": Vector2(0, 8), "coat": Vector2(0, 104), "pants": Vector2(0, 200),
	"charm": Vector2(306, 8), "boots": Vector2(306, 104),
}
const DOLL_TILE := 74.0
const BAG_TILE := 66.0
const SORTS := ["品级", "分数", "部位", "最新"]


static func item_icon(it: Dictionary, slot: String, school: String) -> Texture2D:
	var ic: Texture2D = null
	var icon_id := str(it.get("icon", ""))
	if icon_id != "":
		var parts := icon_id.split("/")
		if parts.size() == 2:
			if parts[0] == "gear_items" and school != "":            # 防具 / 饰品：同一件装备，每个职业有自己风格的一版（gear_items/<职业>_<部位>_<序号>）
				ic = Data.icon("gear_items", "%s_%s" % [school, parts[1]])
			if ic == null:
				ic = Data.icon(parts[0], parts[1])
	if ic == null and slot == "weapon" and school != "":
		ic = Data.icon("%s_weapons" % school, "w10")          # 传说武器的专属图标还没出：先用该职业的传说级旧图标顶着
	if ic == null and school != "":
		ic = Data.icon("gear", "%s_%s" % [school, slot])
	if ic == null:
		ic = Data.icon("gear", slot)
	return ic


static func _pts(code: String, sc: String) -> int:
	return Gear.item_score_of(code, Save.enh_level(code), sc, Save.last_starter(), Save.reforge_ver(code))


## 下一档推荐装备分：所有已开放地图里，比当前总分高的最低一档
static func next_recommend(total: int) -> Dictionary:
	var best_v := 1 << 30
	var best_name := ""
	for id in Data.maps:
		var m: Dictionary = Data.maps[id]
		if not bool(m.get("enabled", false)):
			continue
		var v := int((m.get("recommend", {}) as Dictionary).get("gear_score", 0))
		if v > total and v < best_v:
			best_v = v
			best_name = str(m["name"])
	if best_name == "":
		return {}
	return {"score": best_v, "map": best_name}


static func build(h: Object) -> void:
	if h.gear_panel:
		h.gear_panel.queue_free()
	var pb: Array = h._panel_box()
	h.gear_panel = pb[0]
	var box: VBoxContainer = pb[1]
	box.add_theme_constant_override("separation", 8)
	var sc := Save.school() if Save.school() != "" else "fist"
	var total := Gear.total_score(h.gear_equip, Save.enh(), sc, Save.last_starter(), Save.reforge())

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(top)
	top.add_child(h._char_sheet_tabs("gear"))
	var badge: Label = h._label("银两 %d" % Save.silver(), 15, Color("#ffe8a3"))
	badge.add_theme_constant_override("outline_size", 3)
	badge.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	top.add_child(badge)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 10)
	cols.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(cols)
	var first_tile: Array = []          # 用数组装，让下面的函数能写回
	cols.add_child(_doll(h, sc, total, first_tile))
	cols.add_child(_bag(h, sc, first_tile))
	cols.add_child(_detail_panel(h))

	h.gear_status = h._label("", 14, Color("#9ad0a0"))
	h.gear_status.custom_minimum_size = Vector2(0, 18)
	box.add_child(h.gear_status)
	box.add_child(_bottom(h))
	h.gear_first_tile = first_tile[0] if not first_tile.is_empty() else null
	detail(h, h.gear_view)


# ---------------------------------------------------------------------
# 纸娃娃
# ---------------------------------------------------------------------

static func _panel_style(h: Object, border: Color, bg: Color, px: int = 8, py: int = 8) -> StyleBoxFlat:
	return h._loadout_card_style(border, bg, 1, px, py)


static func _doll(h: Object, sc: String, total: int, first_tile: Array) -> Control:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _panel_style(h, Color(0.82, 0.66, 0.26, 0.65), Color(0.08, 0.07, 0.06, 0.94), 8, 8))
	var root := Control.new()
	root.custom_minimum_size = Vector2(380, 548)
	pc.add_child(root)

	# 立绘居中（带金框）
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", h._loadout_card_style(Color(0.84, 0.68, 0.28, 0.78), Color(0.05, 0.045, 0.04, 0.98), 2, 0, 0))
	frame.position = Vector2(82, 0)
	frame.size = Vector2(216, 312)
	root.add_child(frame)
	var htex: Texture2D = h._school_portrait(sc)
	if htex == null:
		htex = h._load_tex("res://assets/char_select/%s.png" % sc)
	if htex != null:
		var clip := Control.new()                           # 裁剪容器：「铺满」模式的立绘会超出，必须在这里剪掉
		clip.position = Vector2(3, 3)
		clip.size = Vector2(210, 306)
		clip.clip_contents = true
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(clip)
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE          # 必须先设：否则 size 会被贴图自身尺寸撑大
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.texture = htex
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(tr)

	# 五个槽位
	for slot in Gear.slot_ids():
		var t := _slot_tile(h, sc, str(slot))
		t.position = SLOT_POS.get(str(slot), Vector2.ZERO)
		root.add_child(t)
		if first_tile.is_empty():
			first_tile.append(t)

	# 右下：装备总分徽章
	var sb := PanelContainer.new()
	sb.add_theme_stylebox_override("panel", _panel_style(h, Color(0.95, 0.78, 0.3, 0.7), Color(0.12, 0.09, 0.04, 0.95), 4, 4))
	sb.position = Vector2(306, 200)
	sb.size = Vector2(DOLL_TILE, DOLL_TILE)
	var sv := VBoxContainer.new()
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	sv.add_theme_constant_override("separation", 0)
	sb.add_child(sv)
	sv.add_child(h._label("总分", 12, Color("#cfc29a")))
	sv.add_child(h._label(str(total), 26, Color("#ffd866")))
	root.add_child(sb)

	# 立绘下：名字 + 推荐线 + 属性合计
	var cname := Save.char_name() if Save.char_name() != "" else str(Data.schools[sc]["name"])
	var nm: Label = h._label("%s · %s" % [cname, Data.schools[sc]["name"]], 17, Color("#ffe8a3"))
	nm.position = Vector2(0, 322)
	nm.size = Vector2(380, 24)
	root.add_child(nm)
	var rec := next_recommend(total)
	var bar_lbl: Label = h._label("下一档推荐 %d 分（%s）" % [int(rec["score"]), str(rec["map"])] if not rec.is_empty() else "已达到全部关卡的推荐装备分", 12, Color("#b8ad90"))
	bar_lbl.position = Vector2(0, 350)
	bar_lbl.size = Vector2(380, 18)
	root.add_child(bar_lbl)
	var pb := ProgressBar.new()
	pb.position = Vector2(20, 372)
	pb.size = Vector2(340, 12)
	pb.show_percentage = false
	pb.min_value = 0
	pb.max_value = float(int(rec["score"])) if not rec.is_empty() else 1.0
	pb.value = float(total) if not rec.is_empty() else 1.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#e8b949")
	fill.set_corner_radius_all(5)
	var bgs := StyleBoxFlat.new()
	bgs.bg_color = Color(0.12, 0.1, 0.07, 0.95)
	bgs.set_corner_radius_all(5)
	bgs.set_border_width_all(1)
	bgs.border_color = Color(0.5, 0.42, 0.22, 0.8)
	pb.add_theme_stylebox_override("fill", fill)
	pb.add_theme_stylebox_override("background", bgs)
	root.add_child(pb)

	var worn: Array = []
	for slot in Gear.slot_ids():
		if h.gear_equip.has(slot):
			var c := str(h.gear_equip[slot])
			worn.append(Gear.make(c, sc, Save.enh_level(c), Save.reforge_ver(c)))
	var tot: Array = []
	var bon := Gear.bonuses(worn)
	for k in bon["stats"]:
		tot.append(Gear.stat_text(str(k), float(bon["stats"][k])))
	var sp := PanelContainer.new()
	sp.add_theme_stylebox_override("panel", _panel_style(h, Color(0.45, 0.65, 0.48, 0.45), Color(0.06, 0.08, 0.06, 0.85), 8, 6))
	sp.position = Vector2(0, 394)
	sp.size = Vector2(380, 150)
	var sl: Label = h._label("已穿戴属性合计（%d / %d 件）\n" % [worn.size(), Gear.slot_ids().size()] + ("　".join(tot) if not tot.is_empty() else "还没有穿戴装备，点右边行囊里的装备即可穿上。"), 13, Color("#9ad0a0"))
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	sl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	sp.add_child(sl)
	root.add_child(sp)
	return pc


static func _slot_tile(h: Object, sc: String, slot: String) -> GearTile:
	var t := GearTile.new()
	t.custom_minimum_size = Vector2(DOLL_TILE, DOLL_TILE)
	t.size = Vector2(DOLL_TILE, DOLL_TILE)
	var sd := Gear.slot_def(slot)
	t.slot_name = str(sd["name"])
	if h.gear_equip.has(slot):
		var code := str(h.gear_equip[slot])
		_fill_tile(h, t, code, sc)
		t.equipped = false                          # 纸娃娃上不需要「穿」角标
		t.arrow = 0
		t.pressed.connect(func() -> void:
			h.gear_equip.erase(slot)
			h.gear_flash_code = ""
			Sfx.play("ui_back")
			h._gear_refresh())
	else:
		t.empty = true
		t.code = ""
		t.icon_tex = Data.icon("gear", "%s_%s" % [sc, slot]) if Data.icon("gear", "%s_%s" % [sc, slot]) != null else Data.icon("gear", slot)
		t.disabled = false
	_wire(h, t)
	if str(h.gear_flash_slot) == slot:
		t.start_flash.call_deferred()
	return t


static func _fill_tile(h: Object, t: GearTile, code: String, sc: String) -> void:
	var it := Gear.make(code, sc, Save.enh_level(code), Save.reforge_ver(code))
	t.code = code
	t.col = Color(str(it["color"]))
	t.rarity = int(it["rarity"])
	t.enh = int(it["enh"])
	t.icon_tex = item_icon(it, str(it["slot"]), sc)
	t.locked = Save.is_gear_locked(code)
	t.equipped = h.gear_equip.values().has(code)
	t.is_new = h.gear_new_set.has(code)
	t.selling = h.gear_discard.has(code)
	var slot := str(it["slot"])
	if not t.equipped and h.gear_equip.has(slot):
		var diff := _pts(code, sc) - _pts(str(h.gear_equip[slot]), sc)
		t.arrow = 1 if diff > 0 else (-1 if diff < 0 else 0)
	elif not t.equipped:
		t.arrow = 1


static func _wire(h: Object, t: GearTile) -> void:
	t.hovered_item.connect(func(c: String) -> void:
		if c != "":
			h.gear_view = c
			detail(h, c))
	t.alt_action.connect(func(c: String) -> void:
		if c == "":
			return
		var now_locked := Save.toggle_gear_lock(c)
		h.gear_view = c
		Sfx.play("ui_confirm")
		h._gear_refresh()
		h.set_gear_status("已锁定：不会被一键售卖或误售" if now_locked else "已解锁", false))
	t.tab_step.connect(func(d: int) -> void:
		var tabs := [""]
		tabs.append_array(Gear.slot_ids())
		var i := tabs.find(h.gear_tab)
		h.gear_tab = str(tabs[(i + d + tabs.size()) % tabs.size()])
		h._gear_refresh())


# ---------------------------------------------------------------------
# 背包
# ---------------------------------------------------------------------

static func _sorted(inv: Array, mode: int, sc: String) -> Array:
	var out := inv.duplicate()
	var order := Save.items()
	match mode:
		0:
			out.sort_custom(func(a, b) -> bool:
				var ra := int(Gear.parse(str(a))["rarity"])
				var rb := int(Gear.parse(str(b))["rarity"])
				if ra != rb:
					return ra > rb
				return _pts(str(a), sc) > _pts(str(b), sc))
		1:
			out.sort_custom(func(a, b) -> bool: return _pts(str(a), sc) > _pts(str(b), sc))
		2:
			var sl := Gear.slot_ids()
			out.sort_custom(func(a, b) -> bool:
				var sa := sl.find(str(Gear.parse(str(a))["slot"]))
				var sb := sl.find(str(Gear.parse(str(b))["slot"]))
				if sa != sb:
					return sa < sb
				return int(Gear.parse(str(a))["rarity"]) > int(Gear.parse(str(b))["rarity"]))
		_:
			out.sort_custom(func(a, b) -> bool: return order.rfind(a) > order.rfind(b))
	return out


static func _bag(h: Object, sc: String, first_tile: Array) -> Control:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _panel_style(h, Color(0.79, 0.64, 0.22, 0.58), Color(0.08, 0.07, 0.06, 0.94), 8, 8))
	pc.custom_minimum_size = Vector2(476, 564)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pc.add_child(v)

	var inv_all: Array = []
	for c in Save.items():
		inv_all.append(str(c))
	var sell_total := 0
	for scode in h.gear_discard:
		sell_total += Gear.discard_silver(int(Gear.parse(str(scode))["rarity"]))

	var head := HBoxContainer.new()
	var bag_t: Label = h._label("江湖行囊  %d / %d" % [inv_all.size(), int(Data.gear["inventory_max"])], 16, Color("#f08070") if h.gear_drop_mode else Color("#ffe8a3"))
	bag_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(bag_t)
	var hint_txt := "售卖模式：点装备加入待售" if h.gear_drop_mode else "左键穿戴 · 右键锁定"
	if h.gear_discard.size() > 0:
		hint_txt += " · 待售 %d 件（+%d 银）" % [h.gear_discard.size(), sell_total]
	var hint: Label = h._label(hint_txt, 12, Color("#f0a090") if h.gear_drop_mode else Color("#b8ad90"))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(hint)
	v.add_child(head)

	v.add_child(h._slot_tabs(inv_all, h.gear_tab, func(k: String) -> void:
		h.gear_tab = k
		h._gear_refresh(), 70, 30, 13))

	# 工具栏
	var tb := HBoxContainer.new()
	tb.add_theme_constant_override("separation", 6)
	tb.alignment = BoxContainer.ALIGNMENT_CENTER
	var b_sort: Button = h._button("排序：%s" % SORTS[h.gear_sort], Vector2(104, 30), 13)
	b_sort.pressed.connect(func() -> void:
		h.gear_sort = (h.gear_sort + 1) % SORTS.size()
		h._gear_refresh())
	var b_best: Button = h._button("一键最优", Vector2(94, 30), 13)
	b_best.pressed.connect(func() -> void:
		var n := auto_best(h, sc)
		h.gear_flash_slot = ""
		h._gear_refresh()
		h.set_gear_status("已换上 %d 件更好的装备" % n if n > 0 else "当前已经是最优搭配", n == 0))
	var b_sell: Button = h._button("售卖模式：%s" % ("开" if h.gear_drop_mode else "关"), Vector2(124, 30), 13)
	if h.gear_drop_mode:
		h._gear_card_apply_style(b_sell, Color("#e86a58"), Color(0.28, 0.10, 0.08, 0.94), 2)
	b_sell.pressed.connect(func() -> void:
		h.gear_drop_mode = not h.gear_drop_mode
		h._gear_refresh())
	var b_bulk: Button = h._button("一键售白/蓝", Vector2(110, 30), 13)
	b_bulk.pressed.connect(func() -> void:
		var added := 0
		for ci in Save.items():
			var cs := str(ci)
			if h.gear_discard.has(cs) or h.gear_equip.values().has(cs) or Save.is_gear_locked(cs):
				continue
			if int(Gear.parse(cs)["rarity"]) <= 1:
				h.gear_discard.append(cs)
				added += 1
		if added > 0:
			h.gear_drop_mode = true
		h._gear_refresh()
		if added == 0:
			h.set_gear_status("没有可一键售卖的普通 / 特别装备（已穿戴和已锁定的不会卖）", true))
	for b in [b_sort, b_best, b_sell, b_bulk]:
		tb.add_child(b)
	v.add_child(tb)

	# 图标网格
	var inv: Array = inv_all
	if h.gear_tab != "":
		inv = inv.filter(func(c: Variant) -> bool: return str(Gear.parse(str(c))["slot"]) == h.gear_tab)
	inv = _sorted(inv, h.gear_sort, sc)
	var scr := ScrollContainer.new()
	scr.custom_minimum_size = Vector2(458, 424)
	scr.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scr.follow_focus = true
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	scr.add_child(grid)
	v.add_child(scr)
	if inv.is_empty():
		var e: Label = h._label("行囊空空如也。击败关卡 Boss 即可掉落本流派的装备！" if h.gear_tab == "" else "该部位暂无库存装备。", 14, Color("#8d8670"))
		e.custom_minimum_size = Vector2(440, 100)
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(e)
	var focus_t: GearTile = null
	for c in inv:
		var cs := str(c)
		var t := GearTile.new()
		t.custom_minimum_size = Vector2(BAG_TILE, BAG_TILE)
		_fill_tile(h, t, cs, sc)
		_wire(h, t)
		t.pressed.connect(_item_click.bind(h, cs, sc))
		if h.gear_flash_code == cs:
			t.start_flash.call_deferred()
		if focus_t == null or cs == h.gear_view:
			focus_t = t                                     # 默认焦点：刚才选中的那件，没有就第一件
		grid.add_child(t)
	if focus_t != null:
		first_tile.clear()
		first_tile.append(focus_t)
	return pc


static func _item_click(h: Object, code: String, sc: String) -> void:
	var slot := str(Gear.parse(code)["slot"])
	h.gear_view = code
	h.gear_flash_code = ""
	h.gear_flash_slot = ""
	if h.gear_drop_mode:
		if h.gear_discard.has(code):
			h.gear_discard.erase(code)                      # 再点一下取消待售
		elif Save.is_gear_locked(code):
			h.set_gear_status("这件装备已锁定，不能出售（右键 / X 解锁）", true)
			return
		else:
			h.gear_discard.append(code)
			if h.gear_equip.get(slot, "") == code:
				h.gear_equip.erase(slot)
		Sfx.play("ui_click")
	else:
		if h.gear_discard.has(code):
			h.gear_discard.erase(code)
		elif h.gear_equip.get(slot, "") == code:
			h.gear_equip.erase(slot)                        # 已穿戴 → 卸下
			Sfx.play("ui_back")
		else:
			h.gear_equip[slot] = code
			h.gear_flash_slot = slot
			h.gear_flash_code = code
			var rr := int(Gear.parse(code)["rarity"])
			Sfx.play("chest_open" if rr >= 3 else "card_pick")
	h._gear_refresh()


## 每个部位换上分数最高的一件（不含待售、被锁定不影响穿戴）
static func auto_best(h: Object, sc: String) -> int:
	var changed := 0
	for slot in Gear.slot_ids():
		var best := ""
		var best_pts := -1
		for c in Save.items():
			var cs := str(c)
			if str(Gear.parse(cs)["slot"]) != str(slot) or h.gear_discard.has(cs):
				continue
			var p := _pts(cs, sc)
			if p > best_pts:
				best_pts = p
				best = cs
		if best == "":
			continue
		var cur := str(h.gear_equip.get(slot, ""))
		var cur_pts := _pts(cur, sc) if cur != "" else -1
		if best != cur and best_pts > cur_pts:
			h.gear_equip[slot] = best
			changed += 1
	return changed


# ---------------------------------------------------------------------
# 详情与对比
# ---------------------------------------------------------------------

static func _detail_panel(h: Object) -> Control:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _panel_style(h, Color(0.79, 0.64, 0.22, 0.58), Color(0.08, 0.07, 0.06, 0.96), 12, 10))
	pc.custom_minimum_size = Vector2(336, 564)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	pc.add_child(v)
	h.gear_detail = v
	return pc


static func _delta_text(key: String, dv: float) -> String:
	var info: Array = Gear.STAT_NAMES.get(key, [key, false])
	var sign_s := "+" if dv > 0.0 else "-"
	var a := absf(dv)
	if bool(info[1]):
		return "%s%.1f%%" % [sign_s, a * 100.0]
	return "%s%.1f" % [sign_s, a] if a < 10.0 else "%s%d" % [sign_s, int(round(a))]


static func _row(h: Object, left: String, right: String, col: Color, delta: String = "", dcol: Color = Color.WHITE) -> Control:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var l: Label = h._label(left, 15, Color("#cfc6ae"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	var rv: Label = h._label(right, 15, col)
	rv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(rv)
	var d: Label = h._label(delta, 14, dcol)
	d.custom_minimum_size = Vector2(70, 0)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(d)
	return r


static func detail(h: Object, code: String) -> void:
	var v: VBoxContainer = h.gear_detail
	if v == null or not is_instance_valid(v):
		return
	for ch in v.get_children():
		ch.queue_free()
	var sc := Save.school() if Save.school() != "" else "fist"
	if code == "" or Gear.parse(code).is_empty():
		var t: Label = h._label("装备详情", 20, Color("#ffe8a3"))
		v.add_child(t)
		var tip: Label = h._label("把鼠标移到装备上，或用手柄方向键选中，这里会显示属性，并和你已穿戴的同部位装备对比。\n\n绿色 ↑ = 比现在好，红色 ↓ = 比现在差。", 14, Color("#9a927c"))
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tip.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		tip.custom_minimum_size = Vector2(300, 0)
		v.add_child(tip)
		_controls_hint(h, v)
		return
	var it := Gear.make(code, sc, Save.enh_level(code), Save.reforge_ver(code))
	var col := Color(str(it["color"]))
	var slot := str(it["slot"])
	var worn_code := str(h.gear_equip.get(slot, ""))
	var is_worn := worn_code == code
	var worn: Dictionary = {}
	if worn_code != "" and not is_worn:
		worn = Gear.make(worn_code, sc, Save.enh_level(worn_code), Save.reforge_ver(worn_code))
	var pts := _pts(code, sc)

	# 标题：图标 + 名字
	var hd := HBoxContainer.new()
	hd.add_theme_constant_override("separation", 10)
	var ico := GearTile.new()
	ico.custom_minimum_size = Vector2(64, 64)
	ico.focus_mode = Control.FOCUS_NONE
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill_tile(h, ico, code, sc)
	ico.equipped = false
	ico.is_new = false
	ico.arrow = 0
	ico.selling = false
	hd.add_child(ico)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 2)
	var nm: Label = h._label(str(it["name"]), 21, col)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nm.add_theme_constant_override("outline_size", 4)
	nm.add_theme_color_override("font_outline_color", Color(col.darkened(0.7), 0.9))
	tv.add_child(nm)
	var sub_txt := "%s · %s" % [it["slot_name"], it["rarity_name"]]
	if int(it["enh"]) > 0:
		sub_txt += " · 强化 +%d" % int(it["enh"])
	var sub: Label = h._label(sub_txt, 13, Color("#b8ad90"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tv.add_child(sub)
	var tags: Array = []
	if is_worn:
		tags.append("已穿戴")
	if Save.is_gear_locked(code):
		tags.append("已锁定")
	if h.gear_discard.has(code):
		tags.append("待售")
	if h.gear_new_set.has(code):
		tags.append("新获得")
	if not tags.is_empty():
		var tg: Label = h._label("　".join(tags), 12, Color("#ffd866"))
		tg.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tv.add_child(tg)
	hd.add_child(tv)
	v.add_child(hd)
	v.add_child(HSeparator.new())

	# 总评：分数与对比
	var score_txt := "%d 分" % pts
	var cmp_txt := ""
	var cmp_col := Color("#cfc6ae")
	if is_worn:
		cmp_txt = "当前穿戴"
	elif worn_code != "":
		var diff := pts - _pts(worn_code, sc)
		if diff > 0:
			cmp_txt = "比身上的 +%d 分 ↑" % diff
			cmp_col = Color("#8dff9c")
		elif diff < 0:
			cmp_txt = "比身上的 %d 分 ↓" % diff
			cmp_col = Color("#ff8f7e")
		else:
			cmp_txt = "与身上的持平"
	else:
		cmp_txt = "该部位空着，穿上 +%d 分 ↑" % pts
		cmp_col = Color("#8dff9c")
	var sr := HBoxContainer.new()
	var s1: Label = h._label(score_txt, 24, Color("#ffd866"))
	sr.add_child(s1)
	var s2: Label = h._label(cmp_txt, 14, cmp_col)
	s2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sr.add_child(s2)
	v.add_child(sr)

	# 属性逐条对比
	var keys := {}
	for k in it["stats"]:
		keys[k] = true
	for k in worn.get("stats", {}):
		keys[k] = true
	for k in keys:
		var cur := float(it["stats"].get(k, 0.0))
		var old := float(worn.get("stats", {}).get(k, 0.0))
		var info: Array = Gear.STAT_NAMES.get(str(k), [str(k), false])
		var val_txt := Gear.stat_text(str(k), cur).replace("%s " % info[0], "") if cur > 0.0 else "—"
		var dtxt := ""
		var dcol := Color.WHITE
		if not worn.is_empty():
			var dv := cur - old
			if absf(dv) >= 0.0005:
				dtxt = _delta_text(str(k), dv) + (" ↑" if dv > 0.0 else " ↓")
				dcol = Color("#8dff9c") if dv > 0.0 else Color("#ff8f7e")
		v.add_child(_row(h, str(info[0]), val_txt, Color("#f3ead2") if cur > 0.0 else Color("#6f685a"), dtxt, dcol))

	# 独门词条（传说武器）
	if it.has("unique"):
		v.add_child(HSeparator.new())
		var un: Label = h._label("◆ 独门 · %s" % str(it["unique"]["name"]), 16, Color("#ff9a4a"))
		un.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(un)
		var ut: Label = h._label(str(it["unique"]["text"]), 14, Color("#ffd8a8"))
		ut.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ut.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		ut.custom_minimum_size = Vector2(300, 0)
		v.add_child(ut)
		if str(it["unique"]["lore"]) != "":
			var ul: Label = h._label("「%s」" % str(it["unique"]["lore"]), 12, Color("#9a8a6a"))
			ul.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ul.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			ul.custom_minimum_size = Vector2(300, 0)
			v.add_child(ul)
	# 特殊词条
	if not (it["affixes"] as Array).is_empty():
		v.add_child(HSeparator.new())
		for a in it["affixes"]:
			var al: Label = h._label("★ " + str(a["text"]), 14, Color("#ffd866"))
			al.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			al.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			al.custom_minimum_size = Vector2(300, 0)
			v.add_child(al)
		var rf: Label = h._label("词条可在铁匠铺洗练", 11, Color("#9a927c"))
		rf.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(rf)
	if h.gear_drop_mode and not h.gear_discard.has(code):
		var sv := Gear.discard_silver(int(it["rarity"]))
		var sl: Label = h._label("售出可得 %d 银两" % sv, 13, Color("#f0a090"))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(sl)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	_controls_hint(h, v)


static func _controls_hint(h: Object, v: VBoxContainer) -> void:
	var hint: Label = h._label("鼠标：左键穿戴 / 卸下　右键锁定\n手柄：A 穿戴 / 卸下　X 锁定　LB / RB 切页签　B 返回", 11, Color("#8d8670"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(300, 0)
	v.add_child(hint)


# ---------------------------------------------------------------------
# 底栏
# ---------------------------------------------------------------------

static func _bottom(h: Object) -> Control:
	var sell_total := 0
	for scode in h.gear_discard:
		sell_total += Gear.discard_silver(int(Gear.parse(str(scode))["rarity"]))
	var btns: HBoxContainer = h._center_row(14)
	var save: Button = h._button("保存装备%s" % ("（+%d 银）" % sell_total if sell_total > 0 else ""), Vector2(210 if sell_total > 0 else 176, 42), 18)
	save.add_theme_color_override("font_color", Color("#fff6da"))
	h._gear_card_apply_style(save, Color("#e8b949"), Color("#7c241b"), 2)
	save.pressed.connect(func() -> void: h.gear_saved.emit(h.gear_equip.duplicate(), h.gear_discard.duplicate()))
	var cancel: Button = h._button("返回  [Esc]", Vector2(150, 42), 16)
	cancel.pressed.connect(func() -> void: h.modal_closed.emit())
	btns.add_child(save)
	btns.add_child(cancel)
	return btns
