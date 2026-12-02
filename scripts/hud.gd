class_name GameHud
extends CanvasLayer
## HUD：状态条、技能槽、计时、Boss 血条；以及开局选择/升级选择/结算浮层。全部由代码构建。

signal choice_selected(index: int)
signal reroll_requested
signal loadout_confirmed(starter_id: String, qinggong_id: String)
signal character_created(school_id: String, char_name: String)
signal char_chosen(id: String)
signal char_create_requested
signal char_delete_requested(id: String)
signal chars_back_requested
signal create_back_requested
signal auth_submitted(mode: String, nick: String, pin: String, code: String)
signal end_continue_requested
signal epilogue_skip_requested
signal board_open_requested
signal board_kind_requested(kind: String)
signal feedback_open_requested
signal feedback_submitted(type: String, comment: String)
signal account_requested
signal modal_closed
signal loadout_cancelled
signal pause_resume
signal pause_abandon
signal pause_guide
signal pause_settings
signal dialog_option(index: int)
signal meta_open_requested
signal meta_saved(alloc: Dictionary)
signal talents_open_requested
signal talents_saved(talents: Dictionary)
signal gear_open_requested
signal gear_saved(equip: Dictionary, discard: Array)
signal enhance_requested(code: String)
signal reforge_requested(code: String)
signal town_quick_action(action: String)

var world: GameWorld
var canvas: Control
var overlay: Control
var overlay_title: Label
var overlay_body: Label
var stats_chart_panel: PanelContainer
var overlay_dim: ColorRect
var end_bg: TextureRect               # 结算插画（按流派 / 胜负）
var pause_box: VBoxContainer         # 暂停菜单：继续 / 放弃本局
var pause_confirm: HBoxContainer
var pause_main: HBoxContainer
var levelup_panel: Control
var choice_title: Label
var choice_buttons: Array[Button] = []
var choice_cards: Array[Dictionary] = []
var choice_unlock_ms: int = 0       # 触屏弹出选卡后短暂防误触锁（避免拖动摇杆的拇指瞬间误点）
var reroll_btn: Button
var loadout_panel: Control
var create_panel: Control
var create_portrait: TextureRect
var create_preview: SpritePreview
var create_desc: Label
var sel_school := "fist"
var create_name: LineEdit
var create_status: Label
var create_can_back := false
var chars_panel: Control
var chars_list: Array = []
var chars_sel := 0
var chars_status: Label
var chars_confirm: Control
var auth_panel: Control
var auth_mode := "login"
var auth_nick: LineEdit
var auth_pin: LineEdit
var auth_code: LineEdit
var auth_status: Label
var auth_submit_btn: Button
var auth_busy := false
var board_panel: Control
var board_kind := "score"
var board_group_only := false
var board_map := ""                    # 排行榜按地图筛选；空 = 全部地图
var board_grid: GridContainer
var board_status: Label
var feedback_panel: Control
var meta_panel: Control
var loadout_map := "black_wind"      # 本次要出发的地图
var dialog_panel: Control
var dialog_count := 0
var guide_panel: Control
var guide_cat := "play"
var guide_index := 0
static var touch_mode := false      # 触屏设备：提示文字里的「按 E / 空格 / Tab」换成触控按键说法
const TALENT_INFO_LINES := 2        # 天赋页说明框最多 2 行（制作人实测：3 行会让整页超过 720）
const TALENT_INFO_H := 70.0         # 天赋页说明框固定高度：装得下 3 行 15 号字，整页不超过 720
var end_box: HBoxContainer
var end_continue_btn: Button
var end_board_btn: Button
var town_layer: Control
var hud_expanded := false          # 局内左侧信息栏：收起（只显示图标）/ 展开（图标 + 名称 + 等级）
var meta_work: Dictionary = {}
var meta_status: Label
var talents_panel: Control
var talents_work: Dictionary = {}
var talents_status: Label
var talents_tree: TalentTree
var talents_info_points: Label
var talents_info_node: Label
var gear_panel: Control
var gear_equip: Dictionary = {}
var gear_discard: Array = []
var gear_drop_mode := false
var gear_tab := ""                 # 背包分类：""=全部 / weapon / coat / pants / boots / charm
var smith_tab := ""
var smith_mode := "enhance"
var gear_status: Label
var gear_sort := 0                # 背包排序：0 品级 / 1 分数 / 2 部位 / 3 最新
var gear_view := ""               # 详情面板当前看的装备编码
var gear_new_set: Array = []       # 本次打开界面时「新获得」的装备编码
var gear_flash_slot := ""          # 刚穿上的部位 / 编码：重建界面后闪一下
var gear_flash_code := ""
var gear_detail: VBoxContainer
var gear_first_tile: Control
var smith_panel: Control
var smith_status: Label
var alchemy_panel: Control
var alchemy_tab := "pills"
var alchemy_status: Label
var trials_panel: Control
var trials_status: Label
var qg_shop_panel: Control
var settings_panel: Control
var _dlg_body: Label = null
var _dlg_full := ""
var _dlg_shown := 0.0
var _banter_panel: PanelContainer = null
## 局内对话框的位置（画布固定 1280×720）：左下角；宽不超过屏幕 35%（448），右缘还要让开屏幕下方居中的职业气条（从 x=442 起）
const BANTER_X := 12.0
const BANTER_W := 424.0
const BANTER_TEXT_W := 320.0
const BANTER_BOTTOM := 48.0             # 离屏幕底：让开最下面一行轻功 / 爆发提示
const BANTER_BOTTOM_TOUCH := 214.0      # 触屏：整个放到左下虚拟摇杆的上方
var _banter_q: Array = []
var _banter_t := 0.0
var _boss_intro_layer: Control = null
var _boss_intro_t := 0.0
var _boss_intro_dur := 1.4
var feedback_type: OptionButton
var feedback_text: TextEdit
var feedback_status: Label
var end_base := ""
const FEEDBACK_TYPES := ["bug", "balance", "idea", "other"]
var school := "fist"          # 当前角色的流派
var sel_starter := "chain_fist"
var sel_qg := "dash"
var sel_xinfa := ""
var diff := {"count": 100, "hp": 100, "speed": 100}     # 难度（百分比，100 ~ 300，步长 10）
var streak_draw_count := 0    # 连斩大字完整画出来的次数（测试用：画图代码中途报错时这里不会涨）


func setup(w: GameWorld) -> void:
	world = w
	var ui: Variant = Save.data.get("ui", {})
	hud_expanded = ui is Dictionary and bool((ui as Dictionary).get("hud_expanded", false))
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_hud)
	add_child(canvas)
	_build_overlay()
	_build_levelup()


func _process(dt: float) -> void:
	if canvas:
		canvas.queue_redraw()
	if _dlg_body != null and is_instance_valid(_dlg_body) and _dlg_shown < float(_dlg_full.length()):
		_dlg_shown = minf(float(_dlg_full.length()), _dlg_shown + 56.0 * dt)
		_dlg_body.visible_characters = int(_dlg_shown)
	if _banter_t > 0.0:
		_banter_t -= dt
		if _banter_panel != null and is_instance_valid(_banter_panel):
			_banter_panel.modulate.a = clampf(_banter_t / 0.35, 0.0, 1.0)
		if _banter_t <= 0.0:
			_show_next_banter()
	if _boss_intro_t > 0.0:
		_boss_intro_t -= dt
		if _boss_intro_layer != null and is_instance_valid(_boss_intro_layer):
			var p := clampf(1.0 - _boss_intro_t / maxf(0.1, _boss_intro_dur), 0.0, 1.0)
			var fade := clampf(p / 0.16, 0.0, 1.0) * clampf((1.0 - p) / 0.22, 0.0, 1.0)
			_boss_intro_layer.modulate.a = fade
		if _boss_intro_t <= 0.0:
			hide_boss_intro()


# ---------------------------------------------------------------------
# 浮层
# ---------------------------------------------------------------------

## 标题封面（水墨武侠 16:9）：登录 / 创建角色界面的背景，铺在压暗层下面
func _add_cover(panel: Control, dim_alpha: float = 0.5) -> void:
	var tex := _load_tex("res://assets/ui/screens/title_cover.jpg")
	if tex == null:
		return
	var tr := TextureRect.new()
	tr.texture = tex
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(tr)
	panel.move_child(tr, 0)
	if panel.get_child_count() > 1 and panel.get_child(1) is ColorRect:
		(panel.get_child(1) as ColorRect).color = Color(0.03, 0.04, 0.07, dim_alpha)


func _dim() -> ColorRect:
	var dim := ColorRect.new()
	# 局内（能看到游戏画面）只压暗一点；村子 / 开局界面里背后的画面很杂，压深一些
	var a := 0.62 if (world != null and world.visible) else 0.92
	dim.color = Color(0.05, 0.05, 0.08, a)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return dim


func _label(text: String, size: int, color: Color = Color("#f3ead2")) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _build_overlay() -> void:
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.visible = false
	add_child(overlay)
	end_bg = TextureRect.new()
	end_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	end_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	end_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	end_bg.visible = false
	overlay.add_child(end_bg)
	overlay_dim = _dim()
	overlay.add_child(overlay_dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)
	overlay_title = _label("", 56)
	box.add_child(overlay_title)
	overlay_body = _label("", 22)
	for l: Label in [overlay_title, overlay_body]:      # 描边：压在明亮的结算插画上也看得清
		l.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 0.95))
		l.add_theme_constant_override("outline_size", 8)
	box.add_child(overlay_body)
	stats_chart_panel = PanelContainer.new()
	var sc_st := StyleBoxFlat.new()
	sc_st.bg_color = Color(0.08, 0.06, 0.05, 0.88)
	sc_st.border_color = Color(0.79, 0.64, 0.16, 0.85)
	sc_st.set_border_width_all(2)
	sc_st.set_corner_radius_all(10)
	sc_st.set_content_margin_all(14)
	stats_chart_panel.add_theme_stylebox_override("panel", sc_st)
	stats_chart_panel.visible = false
	box.add_child(stats_chart_panel)
	pause_box = VBoxContainer.new()
	pause_box.add_theme_constant_override("separation", 12)
	pause_box.visible = false
	box.add_child(pause_box)
	pause_main = _center_row(12)
	var resume := _button("继续  [Esc]", Vector2(180, 48), 19)
	resume.pressed.connect(func(): pause_resume.emit())
	var pguide := _button("江湖手札", Vector2(160, 48), 19)
	pguide.pressed.connect(func(): pause_guide.emit())
	var quit := _button("放弃本局", Vector2(160, 48), 19)
	quit.pressed.connect(func():
		pause_main.visible = false
		pause_confirm.visible = true
		stats_chart_panel.visible = false
		overlay_body.text = "确定放弃？本局按阵亡结算（得分和修为照常计算），然后返回村子")
	var pset := _button("系统设置", Vector2(160, 48), 19)
	pset.pressed.connect(func(): pause_settings.emit())
	pause_main.add_child(resume)
	pause_main.add_child(pguide)
	pause_main.add_child(pset)
	pause_main.add_child(quit)
	pause_box.add_child(pause_main)
	pause_confirm = _center_row(16)
	pause_confirm.visible = false
	var yes := _button("确定放弃", Vector2(220, 48), 20)
	yes.pressed.connect(func(): pause_abandon.emit())
	var no := _button("再打一会儿", Vector2(220, 48), 20)
	no.pressed.connect(func():
		pause_confirm.visible = false
		pause_main.visible = true
		overlay_body.text = "点下方「继续」返回战斗" if touch_mode else "按 Esc 继续"
		_populate_stats_chart(world))
	pause_confirm.add_child(yes)
	pause_confirm.add_child(no)
	pause_box.add_child(pause_confirm)
	# 结算页的按钮（触屏没有 Enter / R / B 键）
	end_box = _center_row(16)
	end_box.visible = false
	end_continue_btn = _button("回小镇  [Enter]", Vector2(220, 52), 22)
	end_continue_btn.pressed.connect(func() -> void: end_continue_requested.emit())
	end_board_btn = _button("排行榜  [B]", Vector2(200, 52), 20)
	end_board_btn.pressed.connect(func() -> void: board_open_requested.emit())
	end_box.add_child(end_continue_btn)
	end_box.add_child(end_board_btn)
	box.add_child(end_box)


func _build_levelup() -> void:
	levelup_panel = Control.new()
	levelup_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	levelup_panel.visible = false
	add_child(levelup_panel)
	levelup_panel.add_child(_dim())
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	levelup_panel.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)
	choice_title = _label("", 28)
	choice_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(choice_title)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	for i in 3:
		var b := Button.new()
		b.custom_minimum_size = Vector2(360, 410)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			if Time.get_ticks_msec() >= choice_unlock_ms:
				choice_selected.emit(i))
		row.add_child(b)
		var pad := MarginContainer.new()
		pad.set_anchors_preset(Control.PRESET_FULL_RECT)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_theme_constant_override("margin_left", 16)
		pad.add_theme_constant_override("margin_right", 16)
		pad.add_theme_constant_override("margin_top", 14)
		pad.add_theme_constant_override("margin_bottom", 14)
		b.add_child(pad)
		var cv := VBoxContainer.new()
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_theme_constant_override("separation", 10)
		pad.add_child(cv)
		var badge := Label.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_theme_font_size_override("font_size", 14)
		cv.add_child(badge)
		var icon_wrap := CenterContainer.new()
		icon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(icon_wrap)
		var icon_frame := PanelContainer.new()
		icon_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_frame.custom_minimum_size = Vector2(80, 80)
		icon_wrap.add_child(icon_frame)
		var icon_tr := TextureRect.new()
		icon_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_tr.custom_minimum_size = Vector2(68, 68)
		icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_frame.add_child(icon_tr)
		var ttl := Label.new()
		ttl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ttl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ttl.add_theme_font_size_override("font_size", 21)
		ttl.add_theme_constant_override("outline_size", 2)
		ttl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		cv.add_child(ttl)
		var sep := ColorRect.new()
		sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sep.custom_minimum_size = Vector2(0, 2)
		sep.color = Color("#a8895a", 0.55)
		cv.add_child(sep)
		var desc := RichTextLabel.new()
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc.bbcode_enabled = true
		desc.scroll_active = false
		desc.fit_content = false
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("normal_font_size", 15)
		desc.add_theme_color_override("default_color", Color("#f2ead5"))
		desc.add_theme_constant_override("line_separation", 4)
		cv.add_child(desc)
		var hint_lbl := Label.new()
		hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint_lbl.add_theme_font_size_override("font_size", 13)
		hint_lbl.add_theme_color_override("font_color", Color("#f2c864"))
		hint_lbl.visible = false
		cv.add_child(hint_lbl)
		var syn_row := HFlowContainer.new()
		syn_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		syn_row.alignment = FlowContainer.ALIGNMENT_CENTER
		syn_row.add_theme_constant_override("h_separation", 6)
		syn_row.add_theme_constant_override("v_separation", 4)
		syn_row.visible = false
		cv.add_child(syn_row)
		var foot := Label.new()
		foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		foot.add_theme_font_size_override("font_size", 14)
		foot.add_theme_color_override("font_color", Color("#c2b393"))
		foot.text = "按 [%d] 选取" % (i + 1)
		cv.add_child(foot)
		choice_buttons.append(b)
		choice_cards.append({
			"badge": badge, "icon_wrap": icon_wrap, "icon_frame": icon_frame, "icon": icon_tr,
			"title": ttl, "sep": sep, "desc": desc, "hint": hint_lbl, "syn_row": syn_row, "foot": foot,
		})
	reroll_btn = _button("另觅机缘", Vector2(280, 44), 18)        # 重抽 3 张升级卡（局外每 5 级 +3 次）
	reroll_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	reroll_btn.add_theme_stylebox_override("normal", _choice_style(Color("#a8895a"), false))
	reroll_btn.add_theme_stylebox_override("hover", _choice_style(Color("#d9b46a"), true))
	reroll_btn.add_theme_stylebox_override("disabled", _choice_style(Color("#4a4338"), false))
	reroll_btn.pressed.connect(func() -> void: reroll_requested.emit())
	box.add_child(reroll_btn)


func _panel_box() -> Array:
	var panel := Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.visible = false
	add_child(panel)
	panel.add_child(_dim())
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	return [panel, box]


## 流派介绍 + 流派特色
func _school_text(id: String) -> String:
	var sd: Dictionary = Data.schools[id]
	var t := ""
	if str(sd.get("story", "")) != "":
		t = "【身世】\n" + str(sd["story"]) + "\n\n【流派】\n"
	t += str(sd["desc"])
	if str(sd.get("passive_text", "")) != "":
		t += "\n特色："
		for part in str(sd["passive_text"]).split("；"):      # 每一条特色单独一行，好读
			if part.strip_edges() != "":
				t += "\n· " + part.strip_edges()
	return t


## 创建角色（只在第一次进入游戏时出现）：选择武学流派
func _school_portrait(school_id: String) -> Texture2D:
	var path := str(Data.schools[school_id].get("portrait", ""))
	if path != "" and ResourceLoader.exists(path):
		return load(path)
	return null


func _default_char_name(school_id: String) -> String:
	return "无名" + str(Data.schools[school_id]["name"])


func _on_school_selected(id: String) -> void:
	if create_name != null and (create_name.text == _default_char_name(sel_school) or create_name.text == ""):
		create_name.text = _default_char_name(id)          # 没自己改过名字就跟着流派换
	sel_school = id
	if create_portrait:
		create_portrait.texture = _school_portrait(id)
	if create_preview:
		create_preview.setup(id)
	if create_desc:
		create_desc.text = _school_text(id)


## 创建角色（只在第一次进入游戏时出现）：立绘 + 选择流派 + 像素形象预览
func _build_create() -> void:
	if create_panel:
		create_panel.queue_free()
	var pb := _panel_box()
	create_panel = pb[0]
	_add_cover(create_panel, 0.62)
	var box: VBoxContainer = pb[1]
	box.add_theme_constant_override("separation", 6)
	box.add_child(_label("创建角色", 38))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	box.add_child(row)

	# 左：立绘
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#10141a")
	sb.border_color = Color("#c9a227")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(4)
	frame.add_theme_stylebox_override("panel", sb)
	create_portrait = TextureRect.new()
	create_portrait.custom_minimum_size = Vector2(390, 520)
	create_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	create_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	create_portrait.texture = _school_portrait(sel_school)
	frame.add_child(create_portrait)
	row.add_child(frame)

	# 右：流派 + 像素形象 + 创建
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(560, 0)
	right.add_theme_constant_override("separation", 8)
	row.add_child(right)
	var hint := _label("选择你的武学流派和名字。流派创建后不可更改（想换流派就再建一个角色）。", 16, Color("#cfc6ae"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(560, 0)
	right.add_child(hint)
	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 10)
	nrow.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_child(nrow)
	nrow.add_child(_label("角色名", 20))
	create_name = LineEdit.new()
	create_name.placeholder_text = "2~12 个字：中文、字母、数字"
	create_name.max_length = 12
	create_name.custom_minimum_size = Vector2(300, 42)
	create_name.add_theme_font_size_override("font_size", 20)
	create_name.text = _default_char_name(sel_school)
	create_name.text_submitted.connect(func(_t: String) -> void: confirm_create())
	WebInput.attach(create_name, "角色名（2~12 个字）")
	nrow.add_child(create_name)
	var srow := _center_row(10)
	srow.custom_minimum_size = Vector2(560, 56)
	right.add_child(srow)
	var group := ButtonGroup.new()
	for id in Data.schools:
		if not Entitlements.school_owned(str(id)):
			continue                                   # 没买 DLC：创建角色里不出现该职业
		var sd: Dictionary = Data.schools[id]
		var enabled := bool(sd["enabled"])
		var b := Button.new()
		b.text = "%s\n%s" % [sd["name"], "可选" if enabled else "敬请期待"]
		b.custom_minimum_size = Vector2(128, 56)
		b.disabled = not enabled
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = id == sel_school
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(_on_school_selected.bind(id))
		srow.add_child(b)
	# 流派介绍：固定大小的滚动框（内容长也不会被截断，鼠标滚轮 / 拖动滚动；换职业文字长短不同也不会让框移动）
	var desc_scroll := ScrollContainer.new()
	desc_scroll.custom_minimum_size = Vector2(560, 198)
	desc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(desc_scroll)
	create_desc = _label(_school_text(sel_school), 14, Color("#f3ead2"))
	create_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	create_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	create_desc.custom_minimum_size = Vector2(540, 0)
	create_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_scroll.add_child(create_desc)
	create_preview = SpritePreview.new()
	create_preview.custom_minimum_size = Vector2(560, 204)
	create_preview.setup(sel_school)
	right.add_child(create_preview)
	create_status = _label("", 16, Color("#f08070"))
	create_status.custom_minimum_size = Vector2(0, 22)
	right.add_child(create_status)
	var ok := _button("创建角色  [Enter]", Vector2(260, 48), 22)
	ok.pressed.connect(confirm_create)
	var brow := _center_row(14)
	if create_can_back:
		var back := _button("返回选人", Vector2(150, 48), 18)
		back.pressed.connect(func() -> void: create_back_requested.emit())
		brow.add_child(back)
	brow.add_child(ok)
	right.add_child(brow)


## 每局开局：左边是关卡（背景 + Boss + 会出现的怪物），右边是起手招式 / 轻功 / 难度
func _loadout_card_style(border: Color = Color(0.79, 0.64, 0.22, 0.58), bg: Color = Color(0.09, 0.08, 0.07, 0.92), bw: int = 1, pad_x: int = 10, pad_y: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(7)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _build_loadout() -> void:
	if loadout_panel:
		loadout_panel.queue_free()
	var pb := _panel_box()
	loadout_panel = pb[0]
	var outer: VBoxContainer = pb[1]
	outer.add_theme_constant_override("separation", 8)

	# 全屏淡墨关卡画卷底衬（位于中心内容之后、暗幕之上）
	var m_cur: Dictionary = Data.maps[loadout_map]
	var bg_tex := _load_tex(str(m_cur.get("banner", "")))
	if bg_tex != null:
		var wash := TextureRect.new()
		wash.set_anchors_preset(Control.PRESET_FULL_RECT)
		wash.texture = bg_tex
		wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		wash.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		wash.modulate = Color(0.32, 0.28, 0.24, 0.26)
		wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		loadout_panel.add_child(wash)
		loadout_panel.move_child(wash, 1)

	# -----------------------------------------------------------------
	# 1. 顶栏：江湖出征 + 关卡直切标签 + 战力银两徽章（高 44px）
	# -----------------------------------------------------------------
	var top_pc := PanelContainer.new()
	top_pc.add_theme_stylebox_override("panel", _loadout_card_style(Color(0.82, 0.66, 0.26, 0.65), Color(0.08, 0.07, 0.06, 0.94), 1, 14, 5))
	top_pc.custom_minimum_size = Vector2(1236, 44)
	outer.add_child(top_pc)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top_pc.add_child(top)
	var hdr := _label("〔 江湖出征 〕", 20, Color("#ffe8a3"))
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	top.add_child(hdr)

	var lv_now := int(Meta.progress(Save.meta_exp())["level"])
	var stage_row := HBoxContainer.new()
	stage_row.add_theme_constant_override("separation", 6)
	stage_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(stage_row)
	for mid in Data.maps:
		var md: Dictionary = Data.maps[mid]
		if not bool(md.get("enabled", false)):
			continue
		var mid_s := str(mid)
		var unlocked := lv_now >= int(md["min_meta_level"]) and Save.map_unlocked(mid_s)
		var short_name := str(md["name"]).split("·")[0]
		var cleared := Save.is_cleared(mid_s)
		var sb_btn := _button(("%s%s" % ["● " if cleared else "", short_name]) if unlocked else ("未解锁 · %s" % short_name), Vector2(138, 30), 14)
		sb_btn.toggle_mode = true
		sb_btn.button_pressed = (mid_s == loadout_map)
		sb_btn.disabled = not unlocked
		if mid_s == loadout_map:
			sb_btn.add_theme_color_override("font_color", Color("#ffe89c"))
		elif not unlocked:
			sb_btn.add_theme_color_override("font_color", Color("#7c7464"))
		sb_btn.pressed.connect(func():
			if mid_s != loadout_map:
				loadout_map = mid_s
				_build_loadout()
				loadout_panel.visible = true)
		stage_row.add_child(sb_btn)

	var gscore := Gear.total_score(Save.equip(), Save.enh(), school, Save.last_starter(), Save.reforge())
	var top_stat := _label("Lv.%d　·　战力 %d　·　银两 %d" % [lv_now, gscore, Save.silver()], 14, Color("#e2d4b0"))
	top_stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(top_stat)

	# -----------------------------------------------------------------
	# 2. 主体三栏：左 侠客立绘卡(236) | 中 关卡画卷+强敌立绘廊(448) | 右 武学与难度(528)
	# -----------------------------------------------------------------
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	cols.alignment = BoxContainer.ALIGNMENT_CENTER
	outer.add_child(cols)

	# === 左栏：侠客大立绘 + 随身药葫芦/出征丹 ===
	var hero_col := VBoxContainer.new()
	hero_col.add_theme_constant_override("separation", 8)
	hero_col.custom_minimum_size = Vector2(236, 566)
	cols.add_child(hero_col)

	var hcard := PanelContainer.new()
	hcard.add_theme_stylebox_override("panel", _loadout_card_style(Color(0.84, 0.68, 0.28, 0.72), Color(0.08, 0.07, 0.06, 0.94), 2, 4, 4))
	hcard.custom_minimum_size = Vector2(236, 366)
	hero_col.add_child(hcard)
	var hbox := Control.new()
	hbox.custom_minimum_size = Vector2(224, 354)
	hbox.clip_contents = true
	hcard.add_child(hbox)
	var htex := _school_portrait(school)
	if htex == null:
		htex = _load_tex("res://assets/char_select/%s.png" % school)
	if htex != null:
		var htr := TextureRect.new()
		htr.set_anchors_preset(Control.PRESET_FULL_RECT)
		htr.texture = htex
		htr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		htr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		htr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		hbox.add_child(htr)
	# 立绘底部墨影名牌
	var hscrim := ColorRect.new()
	hscrim.color = Color(0.05, 0.04, 0.03, 0.80)
	hscrim.position = Vector2(0, 272)
	hscrim.size = Vector2(224, 82)
	hbox.add_child(hscrim)
	var cname := Save.char_name() if Save.char_name() != "" else str(Data.schools[school]["name"])
	var h_nm := _label(cname, 20, Color("#ffe8a3"))
	h_nm.position = Vector2(8, 278)
	h_nm.size = Vector2(208, 26)
	hbox.add_child(h_nm)
	var h_sc := _label("%s · %s" % [Data.schools[school]["name"], Story.honorific(school, Save.is_cleared("taohua"))], 13, Color("#dfd4b8"))
	h_sc.position = Vector2(8, 306)
	h_sc.size = Vector2(208, 20)
	hbox.add_child(h_sc)
	var h_lv := _label("局外 Lv.%d　|　装备 %d 分" % [lv_now, gscore], 12, Color("#9fd8a8"))
	h_lv.position = Vector2(8, 328)
	h_lv.size = Vector2(208, 18)
	hbox.add_child(h_lv)

	# 左栏下方：随身药葫芦与出征丹卡片
	var al_pc := PanelContainer.new()
	al_pc.add_theme_stylebox_override("panel", _loadout_card_style(Color(0.55, 0.68, 0.45, 0.62), Color(0.08, 0.09, 0.07, 0.92), 1, 10, 8))
	al_pc.custom_minimum_size = Vector2(236, 192)
	hero_col.add_child(al_pc)
	var al_v := VBoxContainer.new()
	al_v.add_theme_constant_override("separation", 6)
	al_pc.add_child(al_v)
	al_v.add_child(_label("随身携行 · 丹药葫芦", 15, Color("#c9a227")))
	var al_gourd_lbl := _label("", 13, Color("#9fd8a8"))
	al_gourd_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	al_gourd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	al_v.add_child(al_gourd_lbl)
	var al_pill_lbl := _label("", 13, Color("#f2d488"))
	al_pill_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	al_pill_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	al_v.add_child(al_pill_lbl)
	var al_btns := HBoxContainer.new()
	al_btns.add_theme_constant_override("separation", 6)
	al_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	var al_brew_btn := _button("换药酒", Vector2(102, 28), 12)
	var al_pill_btn := _button("换出征丹", Vector2(102, 28), 12)
	al_btns.add_child(al_brew_btn)
	al_btns.add_child(al_pill_btn)
	al_v.add_child(al_btns)
	var ctrl_hint := _label("WASD 移动 · 空格 轻功\nE 真气爆发 · Q 饮药葫芦", 11, Color("#9a927c"))
	ctrl_hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ctrl_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	al_v.add_child(ctrl_hint)

	var upd_al := func():
		var al := Save.alchemy()
		var gdef := Alchemy.gourd_level_def(int(al["gourd_lv"]))
		var bdef := Alchemy.brew_def(str(al["gourd_brew"]))
		var ap := str(al.get("active_pill", ""))
		var p_txt := "%s（余 %d）" % [Alchemy.pill_name(ap), int((al["pills"] as Dictionary).get(ap, 0))] if ap != "" else "未携带"
		al_gourd_lbl.text = "药葫芦：Lv.%d %s\n%d口 · %s" % [int(al["gourd_lv"]), str(gdef["name"]), int(gdef["charges"]), str(bdef["name"])]
		al_pill_lbl.text = "出征丹：%s" % p_txt
		al_pill_btn.disabled = (al["pills"] as Dictionary).is_empty()
		al_brew_btn.disabled = (al["unlocked_brews"] as Array).size() <= 1
	al_pill_btn.pressed.connect(func():
		var al := Save.alchemy()
		var keys: Array = [""]
		for k in (al["pills"] as Dictionary).keys():
			if int((al["pills"] as Dictionary)[k]) > 0:
				keys.append(str(k))
		var idx := keys.find(str(al.get("active_pill", "")))
		Save.set_active_pill(str(keys[(idx + 1) % keys.size()]))
		upd_al.call())
	al_brew_btn.pressed.connect(func():
		var al := Save.alchemy()
		var ub: Array = al["unlocked_brews"]
		if ub.size() > 1:
			var idx := ub.find(str(al["gourd_brew"]))
			Save.unlock_or_select_brew(str(ub[(idx + 1) % ub.size()]))
			upd_al.call())
	upd_al.call()

	# === 中栏：关卡画卷 + 4 大强敌高清立绘廊 + 关内喽啰 ===
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 8)
	mid.custom_minimum_size = Vector2(448, 566)
	cols.add_child(mid)
	_build_stage_info(mid)

	# === 右栏：起手招式 / 轻功 / 初始心法 / 难度调节 ===
	var right_pc := PanelContainer.new()
	right_pc.add_theme_stylebox_override("panel", _loadout_card_style(Color(0.79, 0.64, 0.22, 0.58), Color(0.09, 0.08, 0.07, 0.93), 1, 12, 8))
	right_pc.custom_minimum_size = Vector2(528, 566)
	cols.add_child(right_pc)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	right_pc.add_child(box)

	# 起手招式（仅展示已解锁起手；剑侠需通关任意关卡触发自悟剧情后解锁「无迹九变剑」）
	var starters := Save.unlocked_starters(school)
	if not starters.has(sel_starter) and not starters.is_empty():
		sel_starter = str(starters[0])
	var sh_l := _label("起手招式（%d 选 1）" % starters.size(), 15, Color("#e8c468"))
	sh_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(sh_l)
	var sgroup := ButtonGroup.new()
	for id in starters:
		var sd: Dictionary = Data.skills[id]
		var b := Button.new()
		b.text = "%s　【%s】\n%s" % [sd["name"], Data.tags_text(id), sd["desc"]]
		b.icon = Data.icon("skills", id)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width", 36)
		b.add_theme_constant_override("h_separation", 8)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.clip_text = true
		b.custom_minimum_size = Vector2(502, 48)
		b.toggle_mode = true
		b.button_group = sgroup
		b.button_pressed = id == sel_starter
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func(): sel_starter = id)
		box.add_child(b)
	if school == "sword" and not Save.dugu_unlocked():
		var hint_dg := _label("★ 隐藏起手「？？？」：以剑侠通关任意关卡后，回村触发竹林夜悟奇遇自行领悟", 12, Color("#d8b86a"))
		hint_dg.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		box.add_child(hint_dg)

	# 轻功（仅展示已学会的轻功；初始仅「冲刺」，武馆可银两研习 3 门，隐藏剧情习得 2 门）
	var unlocked_qg := Save.unlocked_qinggong()
	if not unlocked_qg.has(sel_qg):
		sel_qg = "dash"
	var qh_l := _label("轻功身法（已习得 %d/%d · 武馆可研习进阶轻功）" % [unlocked_qg.size(), Data.qinggong.size()], 15, Color("#e8c468"))
	qh_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(qh_l)
	var grid := GridContainer.new()
	grid.columns = 2 if unlocked_qg.size() > 1 else 1
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	var qgroup := ButtonGroup.new()
	for id in unlocked_qg:
		var qd: Dictionary = Data.qinggong[id]
		var b := Button.new()
		b.text = "%s　%s" % [qd["name"], qd["desc"]]
		b.icon = Data.icon("qinggong", id)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width", 26)
		b.add_theme_constant_override("h_separation", 5)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(502 if unlocked_qg.size() == 1 else 248, 38)
		b.toggle_mode = true
		b.button_group = qgroup
		b.button_pressed = id == sel_qg
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 11)
		b.pressed.connect(func(): sel_qg = id)
		grid.add_child(b)

	# 初始心法（可选 1 本，自带 1 级入局）
	var xh_l := _label("初始心法（可选 1 本，自带 1 级入局）", 15, Color("#e8c468"))
	xh_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(xh_l)
	var xgrid := GridContainer.new()
	xgrid.columns = 6
	xgrid.add_theme_constant_override("h_separation", 4)
	xgrid.add_theme_constant_override("v_separation", 4)
	box.add_child(xgrid)
	var xgroup := ButtonGroup.new()
	var xinfo_pc := PanelContainer.new()
	xinfo_pc.add_theme_stylebox_override("panel", _loadout_card_style(Color(0.55, 0.45, 0.25, 0.45), Color(0.06, 0.05, 0.04, 0.88), 1, 8, 3))
	xinfo_pc.custom_minimum_size = Vector2(502, 30)
	var xinfo := _label("", 12, Color("#dfd6be"))
	xinfo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	xinfo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	xinfo_pc.add_child(xinfo)
	var upd_xinfo := func() -> void:
		if sel_xinfa == "" or not Data.xinfa.has(sel_xinfa):
			xinfo.text = "当前：不带初始心法（局内前 3 次升级（前 4 级）保底出现心法卡）"
		else:
			var xd: Dictionary = Data.xinfa[sel_xinfa]
			xinfo.text = "【%s·%s】%s" % [xd["name"], "阳" if str(xd.get("yy", "")) == "yang" else "阴", str(xd["desc"])]
	var x_none := Button.new()
	x_none.text = "随机"
	x_none.custom_minimum_size = Vector2(80, 28)
	x_none.toggle_mode = true
	x_none.button_group = xgroup
	x_none.button_pressed = sel_xinfa == ""
	x_none.focus_mode = Control.FOCUS_NONE
	x_none.add_theme_font_size_override("font_size", 11)
	x_none.pressed.connect(func():
		sel_xinfa = ""
		upd_xinfo.call())
	xgrid.add_child(x_none)
	for xid in Data.xinfa:
		var xd: Dictionary = Data.xinfa[xid]
		var xb := Button.new()
		xb.text = "%s%s" % [str(xd["name"]).substr(0, 2), "阳" if str(xd.get("yy", "")) == "yang" else "阴"]
		xb.icon = Data.icon("xinfa", xid)
		xb.expand_icon = true
		xb.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		xb.add_theme_constant_override("icon_max_width", 18)
		xb.add_theme_constant_override("h_separation", 3)
		xb.custom_minimum_size = Vector2(80, 28)
		xb.toggle_mode = true
		xb.button_group = xgroup
		xb.button_pressed = xid == sel_xinfa
		xb.focus_mode = Control.FOCUS_NONE
		xb.add_theme_font_size_override("font_size", 11)
		xb.pressed.connect(func():
			sel_xinfa = xid
			upd_xinfo.call())
		xgrid.add_child(xb)
	upd_xinfo.call()
	box.add_child(xinfo_pc)

	# 难度调节：三个滑条（100% ~ 300%）
	_load_difficulty()
	var diff_pc := PanelContainer.new()
	diff_pc.add_theme_stylebox_override("panel", _loadout_card_style(Color(0.55, 0.45, 0.25, 0.45), Color(0.06, 0.05, 0.04, 0.85), 1, 10, 6))
	box.add_child(diff_pc)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 4)
	diff_pc.add_child(dv)
	var dh_row := HBoxContainer.new()
	var dh_l := _label("难度调节（100% = 标准）", 14, Color("#e8c468"))
	dh_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	dh_row.add_child(dh_l)
	var sum_lbl := _label("", 12, Color("#9fd8a8"))
	sum_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dh_row.add_child(sum_lbl)
	dv.add_child(dh_row)
	var drow := _center_row(12)
	var upd := func():
		var avg := (float(diff["count"]) + float(diff["hp"]) + float(diff["speed"])) / 300.0
		var rew := ""
		if avg > 1.0:
			rew = "　修为+%d%% · 银两↑ · 掉宝↑" % int(round((avg - 1.0) * float(Data.difficulty["exp_meta"]) * 100.0))
			if float(Data.difficulty["exp_in_run"]) > 0.0:      # 局内经验补贴默认关闭（0），开着才显示
				rew = "　经验+%d%% · %s" % [int(round((avg - 1.0) * float(Data.difficulty["exp_in_run"]) * 100.0)), rew.substr(1)]
		sum_lbl.text = "综合 ×%.1f%s" % [avg, rew]
	for spec in [["count", "怪物数量"], ["hp", "怪物血量"], ["speed", "移动速度"]]:
		var key: String = spec[0]
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		var val := _label("%s %d%%" % [spec[1], int(diff[key])], 13, Color("#f3ead2"))
		col.add_child(val)
		var sl := HSlider.new()
		sl.min_value = 100
		sl.max_value = 300
		sl.step = 10
		sl.value = int(diff[key])
		sl.custom_minimum_size = Vector2(150, 20)
		sl.focus_mode = Control.FOCUS_NONE
		var track := StyleBoxFlat.new()
		track.bg_color = Color("#4a4438")
		track.set_corner_radius_all(3)
		track.content_margin_top = 4
		track.content_margin_bottom = 4
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("#c9a227")
		fill.set_corner_radius_all(3)
		sl.add_theme_stylebox_override("slider", track)
		sl.add_theme_stylebox_override("grabber_area", fill)
		sl.add_theme_stylebox_override("grabber_area_highlight", fill)
		sl.value_changed.connect(func(v: float):
			diff[key] = int(v)
			val.text = "%s %d%%" % [spec[1], int(v)]
			upd.call())
		col.add_child(sl)
		drow.add_child(col)
	dv.add_child(drow)
	upd.call()

	# -----------------------------------------------------------------
	# 3. 底栏：主操作按钮（高 48px）
	# -----------------------------------------------------------------
	var start := Button.new()
	start.text = "开始闯荡  [Enter]"
	start.custom_minimum_size = Vector2(280, 46)
	start.focus_mode = Control.FOCUS_NONE
	start.add_theme_font_size_override("font_size", 21)
	start.add_theme_color_override("font_color", Color("#fff6da"))
	var st_norm := _loadout_card_style(Color("#e8b949"), Color("#7c241b"), 2, 14, 6)
	var st_hov := _loadout_card_style(Color("#ffe27a"), Color("#992e22"), 2, 14, 6)
	start.add_theme_stylebox_override("normal", st_norm)
	start.add_theme_stylebox_override("hover", st_hov)
	start.add_theme_stylebox_override("pressed", st_hov)
	start.pressed.connect(func() -> void: Sfx.play("ui_confirm", 0.04, -3.0))
	start.pressed.connect(confirm_loadout)
	var back := _button("返回村子  [Esc]", Vector2(180, 46), 17)
	back.pressed.connect(func(): loadout_cancelled.emit())
	var srow := HBoxContainer.new()
	srow.alignment = BoxContainer.ALIGNMENT_CENTER
	srow.add_theme_constant_override("separation", 18)
	srow.add_child(start)
	srow.add_child(back)
	outer.add_child(srow)


# ---------------------------------------------------------------------
# 关卡信息：横幅画卷 + 4 大强敌高清立绘廊 + 关内喽啰
# ---------------------------------------------------------------------

var _stage_earts: EnemyArt = null


func _stage_art() -> EnemyArt:
	if _stage_earts == null:
		_stage_earts = EnemyArt.new()
		_stage_earts.load_dir("res://assets/enemies")
	return _stage_earts


var _tex_cache: Dictionary = {}

## 局内左上角紧凑 HUD：每套职业框里「圆章 / 气血槽 / 内力槽」的位置，单位 = 贴图原始像素（宽 540）。
## c = (圆心 x, 圆心 y, 内圈半径)，hp / mp = 槽的矩形。五套框的高度各不相同（180 / 219 / 183 / 184 / 138）。
const HUD_COMPACT := {
	"fist": {"c": Vector3(90, 90, 58), "hp": Rect2(205, 52, 285, 30), "mp": Rect2(205, 94, 285, 30)},
	"sword": {"c": Vector3(52, 92, 42), "hp": Rect2(125, 56, 345, 36), "mp": Rect2(125, 100, 345, 36)},
	"blade": {"c": Vector3(75, 100, 52), "hp": Rect2(170, 64, 310, 32), "mp": Rect2(170, 104, 310, 32)},
	"spear": {"c": Vector3(95, 92, 50), "hp": Rect2(172, 52, 310, 34), "mp": Rect2(172, 96, 310, 34)},
	"dugu": {"c": Vector3(68, 66, 34), "hp": Rect2(120, 38, 225, 24), "mp": Rect2(120, 66, 225, 24)},
}


## 展开模式的竖长卷轴框：t = 顶部冠饰高度、b = 底部饰边高度、l = 左右边框厚度（贴图原始像素，图宽 580）。
## 画法：上下两段按横向比例原样贴，中间拉伸；内容整体平移到冠饰下面、边框里面。
const HUD_EXPANDED := {
	"fist": {"t": 130.0, "b": 45.0, "l": 55.0},
	"sword": {"t": 100.0, "b": 180.0, "l": 62.0},
	"blade": {"t": 150.0, "b": 110.0, "l": 85.0},
	"spear": {"t": 120.0, "b": 90.0, "l": 85.0},
	"dugu": {"t": 120.0, "b": 75.0, "l": 45.0},
}


## 贴图像素矩形 → 屏幕矩形
func _rs(r: Rect2, org: Vector2, k: float) -> Rect2:
	return Rect2(org + r.position * k, r.size * k)


## 嵌在框内槽位里的细条（字号随槽高）
func _bar_in(r: Rect2, ratio: float, color: Color, label: String) -> void:
	var font := ThemeDB.fallback_font
	canvas.draw_rect(r, Color(0.05, 0.05, 0.06, 0.65))
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(ratio, 0.0, 1.0), r.size.y)), color)
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(ratio, 0.0, 1.0), r.size.y * 0.35)), Color(1, 1, 1, 0.16))
	canvas.draw_rect(r, Color(0, 0, 0, 0.8), false, 1.2)
	var fs := clampi(int(r.size.y) - 3, 9, 14)
	canvas.draw_string_outline(font, r.position + Vector2(6.0, r.size.y * 0.5 + float(fs) * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8.0, fs, 3, Color(0, 0, 0, 0.8))
	canvas.draw_string(font, r.position + Vector2(6.0, r.size.y * 0.5 + float(fs) * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8.0, fs, Color.WHITE)


## 带缓存：HUD 每帧都会调用，不缓存的话每帧重新加载一遍，职业 HUD 框会画成空白并拖慢帧率
func _load_tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	_tex_cache[path] = t
	return t


## 怪物 / Boss 的图：优先高清立绘（assets/maps/<地图>/portrait_<id>.png，线性平滑采样），其次像素精灵第一帧（邻近锐利采样），最后是色块占位
func _monster_icon(map_id: String, id: String, size: Vector2, cover: bool = false) -> Control:
	var tex := _load_tex("res://assets/maps/%s/portrait_%s.png" % [map_id, id])
	var is_portrait := tex != null
	if tex == null:
		var ea := _stage_art()
		var akey := id
		if not ea.has(akey) and Data.enemies.has(id) and ea.has(str(Data.enemies[id].get("art", ""))):
			akey = str(Data.enemies[id]["art"])
		if ea.has(akey):
			var d: Dictionary = ea.sprites[akey]
			var at := AtlasTexture.new()
			at.atlas = d["tex"]
			at.region = Rect2(0, 0, int(d["w"]), int(d["h"]))
			tex = at
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = size
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if (cover and is_portrait) else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if (is_portrait or tex.get_width() > 160) else CanvasItem.TEXTURE_FILTER_NEAREST
		return tr
	# 没有素材：用敌人的代表色画一个剪影圆
	var col := Color("#6b5a48")
	if Data.enemies.has(id):
		col = Color(str(Data.enemies[id]["color"]))
	elif id == "elite":
		col = Color("#c9a227")
	var holder := Control.new()
	holder.custom_minimum_size = size
	var d2 := minf(size.x, size.y) * 0.8
	var ph := Panel.new()
	ph.size = Vector2(d2, d2)
	ph.position = (size - ph.size) * 0.5
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col, 0.85)
	sb.set_corner_radius_all(int(d2 * 0.5))
	sb.set_border_width_all(2)
	sb.border_color = Color("#1d1d1d")
	ph.add_theme_stylebox_override("panel", sb)
	var q := _label("?", int(d2 * 0.5), Color("#f3ead2"))
	q.set_anchors_preset(Control.PRESET_FULL_RECT)
	q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ph.add_child(q)
	holder.add_child(ph)
	return holder


func _build_stage_info(mid: VBoxContainer) -> void:
	var m: Dictionary = Data.maps[loadout_map]
	# 1. 关卡画卷横幅（448 × 206）
	var bframe := PanelContainer.new()
	bframe.add_theme_stylebox_override("panel", _loadout_card_style(Color(0.84, 0.68, 0.28, 0.72), Color(0.06, 0.05, 0.04, 0.96), 2, 3, 3))
	bframe.custom_minimum_size = Vector2(448, 206)
	mid.add_child(bframe)
	var banner := Control.new()
	banner.custom_minimum_size = Vector2(438, 196)
	banner.clip_contents = true
	bframe.add_child(banner)
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var full := _load_tex(str(m.get("banner", "")))
	if full != null:
		bg.texture = full
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	else:
		bg.texture = _load_tex("res://assets/maps/%s/ground_0.png" % loadout_map)
		bg.stretch_mode = TextureRect.STRETCH_TILE
	banner.add_child(bg)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.04, 0.03, 0.02, 0.48)
	banner.add_child(shade)
	var logo := _load_tex("res://assets/maps/%s/title_logo.png" % loadout_map)
	if logo != null:
		var lg := TextureRect.new()
		lg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		lg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		lg.texture = logo
		lg.custom_minimum_size = Vector2(210, 52)
		lg.size = Vector2(210, 52)
		lg.position = Vector2(12, 8)
		banner.add_child(lg)
	else:
		var title := _label(str(m["name"]), 28, Color("#ffe8a3"))
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.position = Vector2(14, 10)
		banner.add_child(title)
	var stars := _label("★".repeat(int(m["stars"])) + "☆".repeat(maxi(0, 5 - int(m["stars"]))), 18, Color("#e8b949"))
	stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	stars.position = Vector2(14, 62)
	banner.add_child(stars)
	var desc := _label(str(m["desc"]), 13, Color("#eee5ce"))
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size = Vector2(410, 52)
	desc.position = Vector2(14, 88)
	banner.add_child(desc)
	var rec_row := HBoxContainer.new()
	rec_row.add_theme_constant_override("separation", 12)
	rec_row.position = Vector2(14, 156)
	banner.add_child(rec_row)
	for r in Save.recommend_status(loadout_map):
		var rl := _label("%s %s" % ["●" if bool(r["ok"]) else "×", r["label"]], 13, Color("#9ad0a0") if bool(r["ok"]) else Color("#f0c050"))
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		rec_row.add_child(rl)

	# 拆分：强敌头目（含高清立绘） vs 关内喽啰（像素精灵）
	var bosses: Array = []
	var mobs: Array = []
	for mon in m.get("monsters", []):
		var mid_id := str(mon["id"])
		if mid_id.find("boss") >= 0 or mid_id.find("mini") >= 0:
			bosses.append(mon)
		else:
			mobs.append(mon)

	# 2. 强敌立绘廊（3 精英头目 + 1 关底霸主，大尺寸高清立绘）
	var bh_l := _label("关卡强敌 · 头目立绘", 15, Color("#e8c468"))
	bh_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	mid.add_child(bh_l)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 6)
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_child(brow)
	for bi in bosses.size():
		var bd: Dictionary = bosses[bi]
		var bid := str(bd["id"])
		var is_final := bid == "boss" or bid.ends_with("_boss")
		var cw := 130 if is_final else 100
		var bcard := PanelContainer.new()
		bcard.add_theme_stylebox_override("panel", _loadout_card_style(
			Color("#d95342") if is_final else Color("#8a6f3a"),
			Color(0.14, 0.06, 0.05, 0.94) if is_final else Color(0.09, 0.08, 0.07, 0.92),
			2 if is_final else 1, 4, 4))
		bcard.custom_minimum_size = Vector2(cw, 200)
		var bv := VBoxContainer.new()
		bv.add_theme_constant_override("separation", 3)
		bcard.add_child(bv)
		var pwrap := Control.new()
		pwrap.custom_minimum_size = Vector2(cw - 10, 140)
		pwrap.clip_contents = true
		var pic := _monster_icon(loadout_map, bid, Vector2(cw - 10, 140), true)
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pwrap.add_child(pic)
		if is_final:
			var badge := PanelContainer.new()
			badge.add_theme_stylebox_override("panel", _loadout_card_style(Color("#ff9078"), Color(0.68, 0.14, 0.10, 0.92), 1, 5, 1))
			badge.position = Vector2(3, 3)
			badge.add_child(_label("关底霸主", 10, Color("#fff5dc")))
			pwrap.add_child(badge)
		bv.add_child(pwrap)
		var nm := _label(str(bd["name"]), 13 if is_final else 12, Color("#ffe49e") if is_final else Color("#f3ead2"))
		nm.clip_text = true
		bv.add_child(nm)
		var tg := _label(str(bd["tag"]), 10, Color("#d89a88") if is_final else Color("#b8ad90"))
		tg.clip_text = true
		bv.add_child(tg)
		brow.add_child(bcard)

	# 3. 关内喽啰（紧凑横向陈列）
	var mh_l := _label("关内喽啰", 14, Color("#b8ad90"))
	mh_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	mid.add_child(mh_l)
	var m_pc := PanelContainer.new()
	m_pc.add_theme_stylebox_override("panel", _loadout_card_style(Color(0.45, 0.39, 0.28, 0.50), Color(0.08, 0.07, 0.06, 0.88), 1, 6, 5))
	m_pc.custom_minimum_size = Vector2(448, 92)
	mid.add_child(m_pc)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 4)
	mrow.alignment = BoxContainer.ALIGNMENT_CENTER
	m_pc.add_child(mrow)
	for mon in mobs:
		var md: Dictionary = mon
		var mv := VBoxContainer.new()
		mv.add_theme_constant_override("separation", 2)
		mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ic_c := CenterContainer.new()
		ic_c.add_child(_monster_icon(loadout_map, str(md["id"]), Vector2(44, 44)))
		mv.add_child(ic_c)
		var nm := _label(str(md["name"]), 11, Color("#e8dfc8"))
		nm.clip_text = true
		mv.add_child(nm)
		var tg := _label(str(md["tag"]), 10, Color("#9e947e"))
		tg.clip_text = true
		mv.add_child(tg)
		mrow.add_child(mv)



func confirm_create() -> void:
	var nm := create_name.text.strip_edges() if create_name != null else _default_char_name(sel_school)
	var re := RegEx.new()
	re.compile("^[一-龥A-Za-z0-9_\\-·]{2,12}$")
	if re.search(nm) == null:
		set_create_status("角色名要 2~12 个字：中文、字母、数字、下划线")
		return
	set_create_status("")
	character_created.emit(sel_school, nm)


func set_create_status(msg: String) -> void:
	if create_status:
		create_status.text = msg


## 难度百分比 → 倍率
func difficulty_factors() -> Dictionary:
	return {"count": float(diff["count"]) / 100.0, "hp": float(diff["hp"]) / 100.0, "speed": float(diff["speed"]) / 100.0}


func _load_difficulty() -> void:
	var ui: Variant = Save.data.get("ui", {})
	if ui is Dictionary and (ui as Dictionary).get("difficulty") is Dictionary:
		var d: Dictionary = (ui as Dictionary)["difficulty"]
		for k in ["count", "hp", "speed"]:
			diff[k] = clampi(int(round(float(d.get(k, 100)) / 10.0)) * 10, 100, 300)


func _save_difficulty() -> void:
	var ui: Variant = Save.data.get("ui", {})
	if not ui is Dictionary:
		ui = {}
	(ui as Dictionary)["difficulty"] = diff.duplicate()
	Save.data["ui"] = ui
	Save.save_data()


func confirm_loadout() -> void:
	_save_difficulty()
	loadout_confirmed.emit(sel_starter, sel_qg)


func show_create(can_back: bool = false) -> void:
	create_can_back = can_back
	_build_create()
	create_panel.visible = true
	overlay.visible = false


func hide_create() -> void:
	if create_panel:
		create_panel.visible = false


# ---------------------------------------------------------------------
# 选人界面（登录后 / 单机启动时）：最多 5 个角色，每个有职业头像、名字、局外等级；可以删除
# ---------------------------------------------------------------------

## 选人界面里的角色全身像：assets/char_select/<流派>.png（Gemini 出的高清全身 sprite 放这里即可替换，透明底）；没有就用立绘占位
func select_sprite_of(school_id: String) -> Texture2D:
	var path := "res://assets/char_select/%s.png" % school_id
	if ResourceLoader.exists(path):
		return load(path)
	return _school_portrait(school_id)


func show_chars(list_all: Array, selected_id: String = "", online: bool = false) -> void:
	var list: Array = []
	for c in list_all:
		if Entitlements.school_owned(str((c as Dictionary).get("school", ""))):      # 没买对应 DLC 的职业：角色隐藏（存档不删）
			list.append(c)
	chars_list = list
	chars_sel = 0
	for i in list.size():
		if str(list[i]["id"]) == selected_id:
			chars_sel = i
	_build_chars(online)
	chars_panel.visible = true
	overlay.visible = false


func hide_chars() -> void:
	if chars_panel:
		chars_panel.visible = false


func chars_move(d: int) -> void:
	if chars_list.is_empty():
		return
	chars_sel = posmod(chars_sel + d, chars_list.size())
	_build_chars(chars_online)
	chars_panel.visible = true


func chars_selected_id() -> String:
	if chars_list.is_empty():
		return ""
	return str(chars_list[clampi(chars_sel, 0, chars_list.size() - 1)]["id"])


func set_chars_status(msg: String, is_error: bool = false) -> void:
	if chars_status:
		chars_status.text = msg
		chars_status.add_theme_color_override("font_color", Color("#f08070") if is_error else Color("#9ad0a0"))


var chars_online := false


func _char_card_style(selected: bool, empty: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.09, 0.11, 0.82) if not empty else Color(0.07, 0.07, 0.08, 0.55)
	sb.border_color = Color("#e8c15a") if selected else (Color("#4a4338") if empty else Color("#8d7a4a"))
	sb.set_border_width_all(3 if selected else 2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(10)
	return sb


func _build_chars(online: bool) -> void:
	chars_online = online
	if chars_panel:
		chars_panel.queue_free()
	var pb := _panel_box()
	chars_panel = pb[0]
	_add_cover(chars_panel, 0.7)
	var box: VBoxContainer = pb[1]
	box.add_theme_constant_override("separation", 14)
	box.add_child(_label("选择角色", 40))
	box.add_child(_label("每个账号最多 %d 个角色。局外等级、天赋、装备、银两和通关进度都是角色自己的。" % Save.MAX_CHARS, 16, Color("#cfc6ae")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	for i in Save.MAX_CHARS:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(228, 458)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(v)
		if i < chars_list.size():
			var c: Dictionary = chars_list[i]
			card.add_theme_stylebox_override("panel", _char_card_style(i == chars_sel, false))
			var av := TextureRect.new()
			av.texture = select_sprite_of(str(c["school"]))
			av.custom_minimum_size = Vector2(206, 258)
			av.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			av.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			av.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(av)
			var nm := _label(str(c["name"]), 22)
			nm.custom_minimum_size = Vector2(200, 0)
			nm.clip_text = true
			v.add_child(nm)
			var sd: Dictionary = Data.schools.get(str(c["school"]), {"name": "？"})
			v.add_child(_label("%s　局外 Lv%d" % [sd["name"], int(c["level"])], 16, Color("#e8c15a")))
			var enter := _button("进入游戏", Vector2(180, 42), 20)
			var cid := str(c["id"])
			enter.pressed.connect(func() -> void: char_chosen.emit(cid))
			v.add_child(enter)
			var del := _button("删除角色", Vector2(180, 34), 15)
			var cname := str(c["name"])
			del.pressed.connect(func() -> void: _confirm_delete_char(cid, cname))
			v.add_child(del)
		else:
			card.add_theme_stylebox_override("panel", _char_card_style(false, true))
			v.add_child(_label("空位", 18, Color("#6d6858")))
			if i == chars_list.size():
				var add := _button("+ 创建角色", Vector2(180, 56), 20)
				add.pressed.connect(func() -> void: char_create_requested.emit())
				v.add_child(add)
		row.add_child(card)
	chars_status = _label("", 16, Color("#cfc6ae"))
	chars_status.custom_minimum_size = Vector2(0, 22)
	box.add_child(chars_status)
	var brow := _center_row(16)
	brow.add_child(_label("← → 选择，Enter 进入", 15, Color("#8d8670")))
	if online:
		var out := _button("退出登录", Vector2(160, 42), 18)
		out.pressed.connect(func() -> void: chars_back_requested.emit())
		brow.add_child(out)
	box.add_child(brow)


func _confirm_delete_char(id: String, nm: String) -> void:
	if chars_confirm:
		chars_confirm.queue_free()
	chars_confirm = Control.new()
	chars_confirm.set_anchors_preset(Control.PRESET_FULL_RECT)
	chars_panel.add_child(chars_confirm)
	chars_confirm.add_child(_dim())
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	chars_confirm.add_child(center)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _char_card_style(true, false))
	center.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	pc.add_child(v)
	var l1 := _label("确定删除「%s」？" % nm, 26, Color("#f08070"))
	v.add_child(l1)
	var l2 := _label("这个角色的局外等级、天赋、装备、银两和通关进度都会一起消失，无法恢复。", 17)
	l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l2.custom_minimum_size = Vector2(520, 0)
	v.add_child(l2)
	var row := _center_row(20)
	var yes := _button("确定删除", Vector2(170, 46), 20)
	yes.pressed.connect(func() -> void:
		chars_confirm.queue_free()
		chars_confirm = null
		char_delete_requested.emit(id))
	var no := _button("取消", Vector2(170, 46), 20)
	no.pressed.connect(func() -> void:
		chars_confirm.queue_free()
		chars_confirm = null)
	row.add_child(no)
	row.add_child(yes)
	v.add_child(row)


func show_loadout(school_id: String, map_id: String = "black_wind") -> void:
	loadout_map = map_id
	school = school_id
	var starters: Array = Save.unlocked_starters(school)
	if not starters.has(sel_starter) and not starters.is_empty():
		sel_starter = str(starters[0])
	_build_loadout()
	loadout_panel.visible = true
	overlay.visible = false


func hide_loadout() -> void:
	if loadout_panel:
		loadout_panel.visible = false


# ---------------------------------------------------------------------
# 账号 / 排行榜 / 反馈（需要在线服务；api_url 为空时这些界面不会出现）
# ---------------------------------------------------------------------

## 登录界面的古风素材（assets/ui/login/*.png，九宫格拉伸）；缺图时返回 null，调用方保持原来的样式
## 致谢：登录界面和小镇菜单里都能打开；数据在 data/credits.json（和 docs/credits.md 同步维护）
var credits_panel: Control = null


func show_credits() -> void:
	if credits_panel != null:
		credits_panel.queue_free()
	var pb := _panel_box()
	credits_panel = pb[0]
	credits_panel.visible = true
	credits_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	move_child(credits_panel, get_child_count() - 1)
	var box: VBoxContainer = pb[1]
	box.add_child(_label("致谢", 40))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(900, 470)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var inner := VBoxContainer.new()
	inner.custom_minimum_size = Vector2(880, 0)
	inner.add_theme_constant_override("separation", 6)
	sc.add_child(inner)
	var js: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/credits.json")) if FileAccess.file_exists("res://data/credits.json") else []
	for sec in (js if js is Array else []):
		var h := _label(str(sec["title"]), 22, Color("#e6c65a"))
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		inner.add_child(h)
		for ln in sec["lines"]:
			var l := _label("· " + str(ln), 16, Color("#f3ead2"))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(860, 0)
			inner.add_child(l)
	box.add_child(sc)
	var back := _button("返回  [Esc]", Vector2(180, 46), 18)
	back.pressed.connect(hide_credits)
	var row := _center_row()
	row.add_child(back)
	box.add_child(row)


func hide_credits() -> void:
	if credits_panel != null:
		credits_panel.queue_free()
		credits_panel = null


func _input(event: InputEvent) -> void:
	if credits_panel != null and event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.keycode == KEY_ENTER):
		hide_credits()
		get_viewport().set_input_as_handled()


func _login_box(name: String, margin: Array) -> StyleBoxTexture:
	var tex := _load_tex("res://assets/ui/login/%s.png" % name)
	if tex == null:
		return null
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margin[0]
	sb.texture_margin_top = margin[1]
	sb.texture_margin_right = margin[2]
	sb.texture_margin_bottom = margin[3]
	sb.content_margin_left = margin[0]
	sb.content_margin_right = margin[2]
	sb.content_margin_top = margin[1] * 0.6
	sb.content_margin_bottom = margin[3] * 0.6
	return sb


func _skin_button(b: Button) -> void:
	var n := _login_box("btn_normal", [34, 14, 34, 14])
	if n == null:
		return
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", _login_box("btn_hover", [34, 14, 34, 14]))
	b.add_theme_stylebox_override("pressed", _login_box("btn_pressed", [34, 14, 34, 14]))
	b.add_theme_stylebox_override("focus", _login_box("btn_hover", [34, 14, 34, 14]))
	b.add_theme_color_override("font_color", Color("#f3ead2"))
	b.add_theme_color_override("font_hover_color", Color("#fff2c0"))
	b.add_theme_color_override("font_pressed_color", Color("#e6c65a"))


func _skin_input(le: LineEdit) -> void:
	var n := _login_box("input", [12, 10, 12, 10])
	if n == null:
		return
	le.add_theme_stylebox_override("normal", n)
	le.add_theme_stylebox_override("focus", n)
	le.add_theme_color_override("font_color", Color("#f3ead2"))
	le.add_theme_color_override("font_placeholder_color", Color("#8a8070"))


func _button(text: String, size: Vector2, font_size: int = 20) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	var sid := "ui_back" if text.begins_with("返回") else ("ui_confirm" if (text.begins_with("保存") or text.begins_with("确定") or text.begins_with("开始")) else "ui_click")
	b.pressed.connect(func() -> void: Sfx.play(sid, 0.04, -3.0))
	return b


func _field(placeholder: String, secret: bool, max_len: int) -> LineEdit:
	var le := LineEdit.new()
	le.placeholder_text = placeholder
	le.secret = secret
	le.secret_character = "*"   # 默认的 • 不在自带字库里，会显示成方块
	le.max_length = max_len
	le.custom_minimum_size = Vector2(380, 46)
	le.add_theme_font_size_override("font_size", 20)
	le.text_submitted.connect(func(_t: String): _submit_auth())
	WebInput.attach(le, placeholder)   # 平板 / 手机网页版：弹出页面输入框以便出现系统键盘
	return le


func _center_row(sep: int = 12) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", sep)
	return row


func show_message(text: String) -> void:
	overlay_title.text = "群侠千招"
	overlay_body.text = text
	overlay.visible = true


func _build_auth(prefill: String) -> void:
	if auth_panel:
		auth_panel.queue_free()
	var pb := _panel_box()
	auth_panel = pb[0]
	_add_cover(auth_panel, 0.4)
	var auth_box := auth_panel.get_child(auth_panel.get_child_count() - 1) as Control
	auth_box.anchor_left = 0.57       # 新封面：四位主角占左边约 58%，表单放右侧
	auth_box.anchor_right = 1.0
	var box: VBoxContainer = pb[1]
	var logo_tex := _load_tex("res://assets/ui/login/logo.png")
	var ver := _label("V%s" % str(ProjectSettings.get_setting("application/config/version", "0")), 22, Color("#e6c65a"))
	var ah := _label("请登录。还没有账号？点「注册」，需要管理员给你的邀请码", 18, Color("#f3ead2"))
	for l: Label in [ver, ah]:       # 封面偏亮：加深色描边
		l.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 0.95))
		l.add_theme_constant_override("outline_size", 8)
	if logo_tex != null:                # 古风卷轴字标：标题压在卷轴中央的留白上
		var lg := TextureRect.new()
		lg.texture = logo_tex
		lg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lg.custom_minimum_size = Vector2(520, 190)
		lg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var at2 := _label("群侠千招", 46, Color("#7a1a14"))
		at2.set_anchors_preset(Control.PRESET_FULL_RECT)
		at2.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		at2.add_theme_color_override("font_outline_color", Color(1, 0.95, 0.85, 0.9))
		at2.add_theme_constant_override("outline_size", 4)
		lg.add_child(at2)
		box.add_child(lg)
	else:
		var at := _label("群侠千招", 52)
		at.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 0.95))
		at.add_theme_constant_override("outline_size", 8)
		box.add_child(at)
	box.add_child(ver)
	box.add_child(ah)
	var mode_row := _center_row(10)
	box.add_child(mode_row)
	var group := ButtonGroup.new()
	for m in [["login", "登录"], ["register", "注册"]]:
		var b := _button(m[1], Vector2(150, 44))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = auth_mode == m[0]
		b.pressed.connect(func(): auth_mode = m[0]; _refresh_auth())
		_skin_button(b)
		mode_row.add_child(b)
	auth_nick = _field("昵称（2–12 个字）", false, 12)
	auth_nick.text = prefill
	auth_pin = _field("PIN（4–8 位数字）", true, 8)
	auth_code = _field("邀请码（注册必填，找管理员要）", false, 12)
	for f in [auth_nick, auth_pin, auth_code]:
		_skin_input(f)
		var r := _center_row()
		r.add_child(f)
		box.add_child(r)
	auth_status = _label("", 16, Color("#f08070"))
	auth_status.custom_minimum_size = Vector2(0, 24)
	box.add_child(auth_status)
	var btns := _center_row(16)
	auth_submit_btn = _button("登录", Vector2(260, 50), 22)
	auth_submit_btn.pressed.connect(_submit_auth)
	_skin_button(auth_submit_btn)
	btns.add_child(auth_submit_btn)
	var seal_tex := _load_tex("res://assets/ui/login/seal.png")
	if seal_tex != null:
		var sl := TextureRect.new()
		sl.texture = seal_tex
		sl.custom_minimum_size = Vector2(56, 56)
		sl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sl.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btns.add_child(sl)
	box.add_child(btns)
	var cr := _button("致谢", Vector2(120, 36), 15)
	cr.pressed.connect(show_credits)
	var cr_row := _center_row()
	cr_row.add_child(cr)
	box.add_child(cr_row)
	_refresh_auth()


func _refresh_auth() -> void:
	auth_code.get_parent().visible = auth_mode == "register"
	auth_submit_btn.text = "注册并进入" if auth_mode == "register" else "登录"
	auth_status.text = ""


func _submit_auth() -> void:
	if auth_busy:
		return
	var n := auth_nick.text.strip_edges()
	var pin := auth_pin.text
	if n.length() < 2:
		return set_auth_status("昵称至少 2 个字", true)
	if pin.length() < 4 or not pin.is_valid_int():
		return set_auth_status("PIN 要是 4–8 位数字", true)
	if auth_mode == "register" and auth_code.text.strip_edges() == "":
		return set_auth_status("请填写邀请码", true)
	auth_submitted.emit(auth_mode, n, pin, auth_code.text.strip_edges())


func set_auth_status(msg: String, is_error: bool) -> void:
	if auth_status:
		auth_status.text = msg
		auth_status.add_theme_color_override("font_color", Color("#f08070") if is_error else Color("#cfc6ae"))


func set_auth_busy(busy: bool) -> void:
	auth_busy = busy
	if auth_submit_btn:
		auth_submit_btn.disabled = busy


func show_auth(prefill: String = "") -> void:
	_build_auth(prefill)
	auth_panel.visible = true
	overlay.visible = false
	(auth_pin if prefill != "" else auth_nick).call_deferred("grab_focus")


func hide_auth() -> void:
	if auth_panel:
		auth_panel.visible = false


func _cell(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", color)
	return l


func _commas(n: int) -> String:
	var t := str(absi(n))
	var out := ""
	for i in t.length():
		if i > 0 and (t.length() - i) % 3 == 0:
			out += ","
		out += t[i]
	return ("-" if n < 0 else "") + out


func _board_value(kind: String, v: float) -> String:
	match kind:
		"speed": return "%d:%02d" % [int(v / 60.0), int(v) % 60]
		"level": return "Lv%d" % int(v)
	return _commas(int(v))


func _build_board() -> void:
	if board_panel:
		board_panel.queue_free()
	var pb := _panel_box()
	board_panel = pb[0]
	var box: VBoxContainer = pb[1]
	box.add_theme_constant_override("separation", 10)
	box.add_child(_label("排行榜", 44))
	var tabs := _center_row(10)
	box.add_child(tabs)
	var mgroup := ButtonGroup.new()
	var map_row := _center_row(8)
	var map_opts: Array = [["", "全部地图"]]
	for mid in Data.maps:
		if bool(Data.maps[mid].get("enabled", false)):
			map_opts.append([str(mid), str(Data.maps[mid]["name"])])
	for mo in map_opts:
		var mb := _button(str(mo[1]), Vector2(130, 36), 16)
		mb.toggle_mode = true
		mb.button_group = mgroup
		mb.button_pressed = board_map == str(mo[0])
		mb.pressed.connect(func(): board_map = str(mo[0]); board_kind_requested.emit(board_kind))
		map_row.add_child(mb)
	box.add_child(map_row)
	var group := ButtonGroup.new()
	if Net.group_name != "":
		var scope := CheckButton.new()
		scope.text = "仅看本群（%s）" % Net.group_name
		scope.button_pressed = board_group_only
		scope.focus_mode = Control.FOCUS_NONE
		scope.add_theme_font_size_override("font_size", 16)
		scope.toggled.connect(func(on: bool): board_group_only = on; board_kind_requested.emit(board_kind))
		var scope_row := _center_row()
		scope.custom_minimum_size = Vector2(320, 0)
		scope_row.add_child(scope)
		box.add_child(scope_row)
	for k in [["score", "总分榜"], ["speed", "最快通关"], ["level", "最高等级"]]:
		var b := _button(k[1], Vector2(150, 42))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = board_kind == k[0]
		b.pressed.connect(func(): board_kind = k[0]; board_kind_requested.emit(k[0]))
		tabs.add_child(b)
	board_status = _label("", 16, Color("#cfc6ae"))
	box.add_child(board_status)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(660, 390)
	box.add_child(scroll)
	board_grid = GridContainer.new()
	board_grid.columns = 4
	board_grid.add_theme_constant_override("h_separation", 40)
	board_grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(board_grid)
	var btns := _center_row(16)
	var refresh := _button("刷新", Vector2(130, 42), 18)
	refresh.pressed.connect(func(): board_kind_requested.emit(board_kind))
	var close := _button("关闭  [Esc]", Vector2(150, 42), 18)
	close.pressed.connect(func(): modal_closed.emit())
	btns.add_child(refresh)
	btns.add_child(close)
	box.add_child(btns)


func show_board() -> void:
	_build_board()
	board_status.text = "加载中…"
	board_panel.visible = true


func hide_board() -> void:
	if board_panel:
		board_panel.visible = false


func update_board(kind: String, res: Dictionary) -> void:
	if board_grid == null or kind != board_kind:
		return
	for c in board_grid.get_children():
		c.queue_free()
	if not bool(res.get("ok", false)):
		board_status.text = str(res.get("msg", "加载失败"))
		return
	var titles := {"score": "得分", "speed": "用时", "level": "等级"}
	for h in ["名次", "角色", titles[kind], "流派"]:
		board_grid.add_child(_cell(h, Color("#c9a227")))
	for r in res["rows"]:
		var mine := Net.nick != "" and str(r.get("owner", r["nick"])).to_lower() == Net.nick.to_lower()
		var col := Color("#f0c050") if mine else Color("#f3ead2")
		var sch := str(r.get("school", ""))
		board_grid.add_child(_cell("%d" % int(r["rank"]), col))
		board_grid.add_child(_cell(str(r["nick"]), col))
		board_grid.add_child(_cell(_board_value(kind, float(r["value"])), col))
		board_grid.add_child(_cell(str(Data.schools[sch]["name"]) if Data.schools.has(sch) else "", col))
	var me: Variant = res.get("me")
	if (res["rows"] as Array).is_empty():
		board_status.text = "这张地图还没有人上榜，来当第一个吧" if board_map != "" else "还没有人上榜，来当第一个吧"
	elif me is Dictionary:
		board_status.text = "我的名次：第 %d 名（%s）　共 %d 人上榜" % [int(me["rank"]), _board_value(kind, float(me["value"])), int(res["total"])]
	elif Net.logged_in():
		board_status.text = "你还没有这个榜的成绩　共 %d 人上榜" % int(res["total"])
	else:
		board_status.text = "游客不在榜上，登录后成绩才会上榜　共 %d 人上榜" % int(res["total"])


func _build_feedback() -> void:
	if feedback_panel:
		feedback_panel.queue_free()
	var pb := _panel_box()
	feedback_panel = pb[0]
	var box: VBoxContainer = pb[1]
	box.add_child(_label("给我们反馈", 44))
	box.add_child(_label("Bug、太难或太简单、想要的功能……都可以写", 18, Color("#cfc6ae")))
	var row := _center_row()
	feedback_type = OptionButton.new()
	feedback_type.custom_minimum_size = Vector2(300, 44)
	feedback_type.add_theme_font_size_override("font_size", 20)
	for t in ["Bug / 卡住了", "难度 / 平衡", "建议 / 想法", "其他"]:
		feedback_type.add_item(t)
	row.add_child(feedback_type)
	box.add_child(row)
	feedback_text = TextEdit.new()
	feedback_text.custom_minimum_size = Vector2(600, 150)
	feedback_text.placeholder_text = "写在这里（最多 500 字）"
	feedback_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	feedback_text.add_theme_font_size_override("font_size", 20)
	box.add_child(feedback_text)
	feedback_status = _label("", 16, Color("#cfc6ae"))
	feedback_status.custom_minimum_size = Vector2(0, 24)
	box.add_child(feedback_status)
	var btns := _center_row(16)
	var send := _button("发送", Vector2(160, 46), 22)
	send.pressed.connect(func():
		var t := feedback_text.text.strip_edges()
		if t.length() < 2:
			set_feedback_status("请写点内容", true)
		else:
			feedback_submitted.emit(FEEDBACK_TYPES[feedback_type.selected], t.substr(0, 500)))
	var cancel := _button("取消  [Esc]", Vector2(160, 46), 18)
	cancel.pressed.connect(func(): modal_closed.emit())
	btns.add_child(send)
	btns.add_child(cancel)
	box.add_child(btns)


func show_feedback() -> void:
	_build_feedback()
	feedback_panel.visible = true
	feedback_text.call_deferred("grab_focus")


func hide_feedback() -> void:
	if feedback_panel:
		feedback_panel.visible = false


func set_feedback_status(msg: String, is_error: bool) -> void:
	if feedback_status:
		feedback_status.text = msg
		feedback_status.add_theme_color_override("font_color", Color("#f08070") if is_error else Color("#9ad0a0"))


# ---------------------------------------------------------------------
# 角色成长：修为 / 等级 / 五种属性点分配
# ---------------------------------------------------------------------

func show_meta() -> void:
	meta_work = Save.meta_alloc()
	_build_meta()
	meta_panel.visible = true


func hide_meta() -> void:
	if meta_panel:
		meta_panel.visible = false


func set_meta_status(msg: String, is_error: bool) -> void:
	if meta_status:
		meta_status.text = msg
		meta_status.add_theme_color_override("font_color", Color("#f08070") if is_error else Color("#9ad0a0"))


func _meta_add(attr_id: String, delta: int, free_pts: int) -> void:
	var cur := int(meta_work[attr_id])
	var d := clampi(delta, -cur, mini(free_pts, Meta.ATTR_CAP - cur)) if delta > 0 else maxi(delta, -cur)
	meta_work[attr_id] = cur + d
	_build_meta()
	meta_panel.visible = true


## 角色状态中心统一 3 标签顶栏：属性状态 / 门派天赋 / 装备整备（任意页面一键秒切）
func _char_sheet_tabs(active: String) -> HBoxContainer:
	var exp := Save.meta_exp() if not Net.logged_in() else Net.exp
	var level := int(Meta.progress(exp)["level"])
	var sc_id := Save.school() if Save.school() != "" else "fist"
	var free_attr := maxi(0, Meta.points_total(level) - Meta.points_used(Save.meta_alloc()))
	var free_tal := maxi(0, Talents.total_points(level) - Talents.spent(Save.meta_talents(), sc_id))
	var gscore := Gear.total_score(Save.equip(), Save.enh(), sc_id, Save.last_starter(), Save.reforge())
	var row := _center_row(12)
	var specs := [
		["meta", "属性状态" + (" (+%d)" % free_attr if free_attr > 0 else ""), func(): meta_open_requested.emit()],
		["talents", "门派天赋" + (" (+%d)" % free_tal if free_tal > 0 else ""), func(): talents_open_requested.emit()],
		["gear", "装备整备（%d分）" % gscore, func(): gear_open_requested.emit()],
	]
	for sp in specs:
		var k: String = sp[0]
		var b := _button(str(sp[1]), Vector2(204, 34), 16)
		b.toggle_mode = true
		b.button_pressed = (active == k)
		if active == k:
			b.add_theme_color_override("font_color", Color("#ffe89c"))
		var cb: Callable = sp[2]
		b.pressed.connect(func():
			if active != k:
				cb.call())
		row.add_child(b)
	return row


func _build_meta() -> void:
	if meta_panel:
		meta_panel.queue_free()
	var pb := _panel_box()
	meta_panel = pb[0]
	var box: VBoxContainer = pb[1]
	box.add_theme_constant_override("separation", 10)
	var exp := Save.meta_exp() if not Net.logged_in() else Net.exp
	var mp := Meta.progress(exp)
	var level: int = mp["level"]
	var sc_id := Save.school() if Save.school() != "" else "fist"
	var free_pts := Meta.points_total(level) - Meta.points_used(meta_work)

	box.add_child(_char_sheet_tabs("meta"))

	# 双栏布局：左 = 侠客名片 + 实时总战力，右 = 五维属性精修
	var cols := HBoxContainer.new()
	cols.alignment = BoxContainer.ALIGNMENT_CENTER
	cols.add_theme_constant_override("separation", 18)
	box.add_child(cols)

	# ---- 左栏：侠客立绘 + 等级修为 + 实时总属性 ----
	var left_pc := PanelContainer.new()
	var lst := StyleBoxFlat.new()
	lst.bg_color = Color(0.10, 0.08, 0.07, 0.92)
	lst.border_color = Color(0.79, 0.64, 0.22, 0.65)
	lst.set_border_width_all(1)
	lst.set_corner_radius_all(8)
	lst.set_content_margin_all(14)
	left_pc.add_theme_stylebox_override("panel", lst)
	left_pc.custom_minimum_size = Vector2(300, 0)
	cols.add_child(left_pc)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	left_pc.add_child(lv)

	var htex := _load_tex("res://assets/char_select/%s.png" % sc_id)
	if htex != null:
		var hc := CenterContainer.new()
		var tr := TextureRect.new()
		tr.texture = htex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(148, 174)
		hc.add_child(tr)
		lv.add_child(hc)

	var cname := Save.char_name() if Save.char_name() != "" else str(Data.schools.get(sc_id, {}).get("name", "少侠"))
	var stitle := Story.honorific(sc_id, Save.is_cleared("taohua"))
	lv.add_child(_label(cname, 24, Color("#ffe8a3")))
	lv.add_child(_label("%s　·　局外 Lv %d%s" % [stitle, level, "（满级）" if level >= Meta.MAX_LEVEL else ""], 15, Color("#d8c8a0")))

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(260, 14)
	bar.max_value = maxf(1.0, float(mp["need"]))
	bar.value = float(mp["into"]) if level < Meta.MAX_LEVEL else bar.max_value
	bar.show_percentage = false
	lv.add_child(bar)
	lv.add_child(_label(("修为 %s / %s" % [_commas(mp["into"]), _commas(mp["need"])]) if level < Meta.MAX_LEVEL else "修为已满", 13, Color("#b8ad94")))

	# 实时总属性卡（汇总属性点 + 装备 + 洗髓仙丹）
	var mstat := Meta.stats_for(meta_work)
	var perm := Alchemy.perm_stats(Save.alchemy())
	var gscore := Gear.total_score(Save.equip(), Save.enh(), sc_id, Save.last_starter(), Save.reforge())
	var sgrid := GridContainer.new()
	sgrid.columns = 2
	sgrid.add_theme_constant_override("h_separation", 8)
	sgrid.add_theme_constant_override("v_separation", 6)
	var hp_add := float(mstat.get("max_hp", 0.0)) + float(perm.get("max_hp", 0.0))
	var dmg_add := (float(mstat.get("damage_pct", 0.0)) + float(perm.get("damage_pct", 0.0))) * 100.0
	var crit_add := (float(mstat.get("crit_chance", 0.0)) + float(perm.get("crit_chance", 0.0))) * 100.0
	var spd_add := (float(mstat.get("speed_pct", 0.0)) + float(perm.get("speed_pct", 0.0))) * 100.0
	var arm_add := float(mstat.get("armor", 0.0)) + float(perm.get("armor", 0.0))
	var dodge_add := float(mstat.get("dodge_chance", 0.0)) * 100.0
	sgrid.add_child(_stats_pill("气血加成", "+%.0f" % hp_add, Color("#7ee098")))
	sgrid.add_child(_stats_pill("伤害加成", "+%.1f%%" % dmg_add, Color("#ff9c70")))
	sgrid.add_child(_stats_pill("暴击率", "+%.1f%%" % crit_add, Color("#ffd866")))
	sgrid.add_child(_stats_pill("身法移速", "+%.1f%%" % spd_add, Color("#8ad8ff")))
	sgrid.add_child(_stats_pill("护甲 / 闪避", "+%.1f / %.1f%%" % [arm_add, dodge_add], Color("#c8c0ff")))
	sgrid.add_child(_stats_pill("装备总分", "%d 分" % gscore, Color("#f0c050")))
	lv.add_child(sgrid)

	# ---- 右栏：五维属性精修 ----
	var right_pc := PanelContainer.new()
	right_pc.add_theme_stylebox_override("panel", lst)
	right_pc.custom_minimum_size = Vector2(670, 0)
	cols.add_child(right_pc)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right_pc.add_child(rv)

	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 16)
	var rtitle := _label("五维属性精修", 24, Color("#ffe8a3"))
	rtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	rh.add_child(rtitle)
	var fpts_l := _label("未分配属性点：%d" % free_pts, 20, Color("#9ad0a0") if free_pts > 0 else Color("#cfc6ae"))
	fpts_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fpts_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rh.add_child(fpts_l)
	rv.add_child(rh)

	for a in Meta.ATTRS:
		var id: String = a["id"]
		var pts := int(meta_work[id])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var nm := _label(str(a["name"]), 20)
		nm.custom_minimum_size = Vector2(54, 0)
		row.add_child(nm)
		var pbar := ProgressBar.new()
		pbar.custom_minimum_size = Vector2(126, 16)
		pbar.max_value = Meta.ATTR_CAP
		pbar.value = pts
		pbar.show_percentage = false
		var pc := CenterContainer.new()
		pc.add_child(pbar)
		row.add_child(pc)
		var val := _label(str(pts), 20, Color("#ffd866"))
		val.custom_minimum_size = Vector2(36, 0)
		row.add_child(val)
		for spec in [["−", -1], ["+", 1], ["+5", 5]]:
			var d: int = spec[1]
			var bt := _button(str(spec[0]), Vector2(44, 34), 17)
			bt.disabled = (d < 0 and pts <= 0) or (d > 0 and (free_pts <= 0 or pts >= Meta.ATTR_CAP))
			bt.pressed.connect(_meta_add.bind(id, d, free_pts))
			row.add_child(bt)
		var fx := _label(Meta.effect_text(id, pts), 14, Color("#dfd6be"))
		fx.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		fx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(fx)
		rv.add_child(row)

	var tip := _label("收益递减规则：前 30 点满效，31~60 点 60%，61~99 点 30%。随时可免费洗点重配。", 14, Color("#9a927c"))
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	rv.add_child(tip)
	meta_status = _label("", 15, Color("#9ad0a0"))
	meta_status.custom_minimum_size = Vector2(0, 22)
	rv.add_child(meta_status)

	var btns := _center_row(14)
	var reset := _button("全部重置", Vector2(140, 42), 17)
	reset.pressed.connect(func():
		meta_work = Meta.clean_alloc({})
		_build_meta()
		meta_panel.visible = true)
	var save := _button("保存加点", Vector2(160, 42), 20)
	save.pressed.connect(func(): meta_saved.emit(meta_work.duplicate()))
	var cancel := _button("返回  [Esc]", Vector2(150, 42), 17)
	cancel.pressed.connect(func(): modal_closed.emit())
	btns.add_child(reset)
	btns.add_child(save)
	btns.add_child(cancel)
	rv.add_child(btns)


# ---------------------------------------------------------------------
# 天赋树
# ---------------------------------------------------------------------

func show_talents() -> void:
	talents_work = Save.meta_talents()
	_build_talents()
	talents_panel.visible = true


func hide_talents() -> void:
	if talents_panel:
		talents_panel.visible = false


func set_talents_status(msg: String, is_error: bool) -> void:
	if talents_status:
		talents_status.text = msg
		talents_status.add_theme_color_override("font_color", Color("#f08070") if is_error else Color("#9ad0a0"))


func _build_talents() -> void:
	if talents_panel:
		talents_panel.queue_free()
	var pb := _panel_box()
	talents_panel = pb[0]
	var box: VBoxContainer = pb[1]
	box.add_theme_constant_override("separation", 2)     # 整页高度要压在 720 以内
	var level := Meta.level_of(Save.meta_exp())
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(top)
	top.add_child(_char_sheet_tabs("talents"))
	talents_info_points = _label("", 15, Color("#9ad0a0"))
	talents_info_points.add_theme_constant_override("outline_size", 3)
	talents_info_points.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	top.add_child(talents_info_points)
	var grid := Talents.has_tree(Save.school())        # 有按流派的 三系连线新树（武者）就用新树
	var tree: TalentTree = TalentGrid.new() if grid else TalentTree.new()
	var tsize: Vector2 = TalentGrid.grid_size() if grid else TalentTree.tree_size()
	tree.work = talents_work
	tree.level = level
	tree.school = Save.school()
	tree.custom_minimum_size = tsize
	box.add_child(tree)
	talents_tree = tree
	var info_panel := PanelContainer.new()
	info_panel.custom_minimum_size = Vector2(tsize.x, TALENT_INFO_H)     # 高度固定：整列是居中摆的，说明框一变高，天赋树就跟着上下跳
	var isb := StyleBoxFlat.new()
	isb.bg_color = Color(0.06, 0.05, 0.04, 0.96)
	isb.border_color = Color("#b89452")
	isb.set_border_width_all(2)
	isb.set_corner_radius_all(6)
	isb.content_margin_left = 14
	isb.content_margin_right = 14
	isb.content_margin_top = 2
	isb.content_margin_bottom = 2
	info_panel.add_theme_stylebox_override("panel", isb)
	box.add_child(info_panel)
	talents_info_node = Label.new()
	talents_info_node.size_flags_vertical = Control.SIZE_FILL             # Label 默认垂直收缩到最小高度；开了 clip_text 后最小高度几乎为 0，不撑满说明框文字就显示不出来
	talents_info_node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	talents_info_node.clip_text = true                                   # 文字多少不影响说明框尺寸；超过 3 行的部分用省略号截掉
	talents_info_node.max_lines_visible = TALENT_INFO_LINES
	talents_info_node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	talents_info_node.add_theme_font_size_override("font_size", 15)
	talents_info_node.add_theme_color_override("font_color", Color("#fff9eb"))
	talents_info_node.add_theme_constant_override("outline_size", 2)
	talents_info_node.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	talents_info_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	talents_info_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info_panel.add_child(talents_info_node)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(bottom)
	talents_status = _label("", 15, Color("#e6dec8"))
	talents_status.add_theme_constant_override("outline_size", 2)
	talents_status.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	talents_status.custom_minimum_size = Vector2(240, 20)
	bottom.add_child(talents_status)
	var reset := _button("全部重置", Vector2(126, 38), 16)
	reset.pressed.connect(func():
		tree.work.clear()
		tree.changed.emit()
		tree.queue_redraw())
	var minus := CheckButton.new()
	minus.text = "减点模式"
	minus.focus_mode = Control.FOCUS_NONE
	minus.add_theme_font_size_override("font_size", 15)
	minus.toggled.connect(func(on: bool): tree.remove_mode = on)
	var save := _button("保存天赋", Vector2(148, 38), 19)
	save.pressed.connect(func(): talents_saved.emit(tree.work.duplicate()))
	var cancel := _button("返回  [Esc]", Vector2(142, 38), 16)
	cancel.pressed.connect(func(): modal_closed.emit())
	bottom.add_child(reset)
	bottom.add_child(minus)
	bottom.add_child(save)
	bottom.add_child(cancel)
	tree.changed.connect(_talents_refresh)
	tree.hovered.connect(func(_id: String): _talents_refresh())
	_talents_refresh()


func _talents_refresh() -> void:
	if talents_tree == null:
		return
	var work := talents_tree.work
	var level := talents_tree.level
	var sc := Save.school()
	var free_pts := Talents.total_points(level) - Talents.spent(work, sc)
	if Talents.has_tree(sc):
		talents_info_points.text = "可用天赋点：%d / %d（满 99 点开极意）" % [free_pts, Talents.total_points(level)]
	else:
		talents_info_points.text = "可用天赋点：%d / %d（满 99 点开极）" % [free_pts, Talents.total_points(level)]
	talents_info_points.add_theme_color_override("font_color", Color("#9ad0a0") if free_pts > 0 else Color("#cfc6ae"))
	talents_info_node.text = talents_tree.info_text(talents_tree.hover_id)


# ---------------------------------------------------------------------
# 装备
# ---------------------------------------------------------------------

func show_gear() -> void:
	gear_equip = Save.equip()
	gear_discard = []
	gear_drop_mode = false
	gear_view = ""
	gear_flash_slot = ""
	gear_flash_code = ""
	gear_new_set = Save.mark_gear_seen()
	_build_gear()
	gear_panel.visible = true
	_gear_focus.call_deferred()


## 手柄 / 键盘：让第一个格子拿到焦点，方向键才能直接用
func _gear_focus() -> void:
	if gear_first_tile != null and is_instance_valid(gear_first_tile) and gear_panel != null and gear_panel.visible:
		gear_first_tile.grab_focus()


func hide_gear() -> void:
	if gear_panel:
		gear_panel.visible = false


func set_gear_status(msg: String, is_error: bool) -> void:
	if gear_status:
		gear_status.text = msg
		gear_status.add_theme_color_override("font_color", Color("#f08070") if is_error else Color("#9ad0a0"))


## 背包分类页签：全部 / 武器 / 上衣 / 下半身 / 鞋子 / 配饰（括号里是该类件数）
func _slot_tabs(codes: Array, current: String, on_pick: Callable, btn_w: int = 132, btn_h: int = 36, fsize: int = 16) -> HBoxContainer:
	var row := _center_row(6)
	var counts := {}
	for c in codes:
		var sl := str(Gear.parse(str(c)).get("slot", ""))
		counts[sl] = int(counts.get(sl, 0)) + 1
	var defs: Array = [["", "全部", codes.size()]]
	for slot in Gear.slot_ids():
		defs.append([slot, str(Gear.slot_def(slot)["name"]), int(counts.get(slot, 0))])
	for dd in defs:
		var b := _button("%s(%d)" % [dd[1], dd[2]] if btn_w < 120 else "%s（%d）" % [dd[1], dd[2]], Vector2(btn_w, btn_h), fsize)
		b.toggle_mode = true
		b.button_pressed = current == str(dd[0])
		if b.button_pressed:
			b.add_theme_color_override("font_color", Color("#ffe89c"))
		var key := str(dd[0])
		b.pressed.connect(func() -> void: on_pick.call(key))
		row.add_child(b)
	return row


func _gear_refresh() -> void:
	_build_gear()
	gear_panel.visible = true
	_gear_focus.call_deferred()


func _gear_item_click(code: String) -> void:
	var slot := str(Gear.parse(code)["slot"])
	if gear_drop_mode:
		gear_discard.append(code)
		if gear_equip.get(slot, "") == code:
			gear_equip.erase(slot)
	else:
		gear_equip[slot] = code
	_gear_refresh()


func _slot_icon(bt: Button, slot: String, icon_id: String = "") -> void:
	var ic: Texture2D = GearScreen.item_icon({"icon": icon_id}, slot, Save.school())      # 与装备界面同一套取图规则（职业风格版优先，缺失回退旧图）
	if ic != null:
		bt.icon = ic
		bt.expand_icon = true
		bt.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		bt.add_theme_constant_override("icon_max_width", 38)
		bt.add_theme_constant_override("h_separation", 8)


func _gear_card_apply_style(bt: Button, border_col: Color, tint_bg: Color, bw: int = 1) -> void:
	var norm := _loadout_card_style(Color(border_col, 0.72), tint_bg, bw, 8, 5)
	var hov := _loadout_card_style(Color(border_col, 1.0), tint_bg.lightened(0.08), bw, 8, 5)
	bt.add_theme_stylebox_override("normal", norm)
	bt.add_theme_stylebox_override("hover", hov)
	bt.add_theme_stylebox_override("pressed", hov)


func _gear_button(code: String, w_min: int, h_min: int, compact: bool = false) -> Button:
	var rf := Save.reforge_ver(code)
	var it := Gear.make(code, Save.school(), Save.enh_level(code), rf)
	var bt := Button.new()
	bt.custom_minimum_size = Vector2(w_min, h_min)
	bt.focus_mode = Control.FOCUS_NONE
	bt.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bt.add_theme_font_size_override("font_size", 12)
	var pts := Gear.item_score_of(code, Save.enh_level(code), Save.school(), Save.last_starter(), rf)
	var full := "【%s】%s（%s）　%d 分\n%s" % [it["rarity_name"], it["name"], it["slot_name"], pts, Gear.describe(it)]
	var second := Gear.describe(it)
	if compact:
		var aff: Array = []
		for a in it["affixes"]:
			aff.append("★" + str(a["text"]))
		second = "　".join(aff) if not aff.is_empty() else Gear.describe(it)
	bt.text = "【%s】%s　%d分\n%s" % [it["rarity_name"], it["name"], pts, second] if compact else "【%s】%s（%s） %d分\n%s" % [it["rarity_name"], it["name"], it["slot_name"], pts, Gear.describe(it)]
	bt.tooltip_text = full
	bt.clip_text = true
	_slot_icon(bt, str(it["slot"]), str(it.get("icon", "")))
	var col := Color(str(it["color"]))
	bt.add_theme_color_override("font_color", col)
	bt.add_theme_color_override("font_hover_color", col.lightened(0.12))
	var bg := Color(0.09, 0.08, 0.07, 0.92).lerp(col, 0.08)
	_gear_card_apply_style(bt, col, bg, 1)
	return bt


func _build_gear() -> void:
	GearScreen.build(self)


# ---------------------------------------------------------------------
# 铁匠铺：强化装备 / 洗练词条（消耗银两）
# ---------------------------------------------------------------------

func show_smith(msg: String = "") -> void:
	if smith_panel:
		smith_panel.queue_free()
	var pb := _panel_box()
	smith_panel = pb[0]
	var box: VBoxContainer = pb[1]
	box.add_theme_constant_override("separation", 8)
	box.add_child(_label("铁匠铺 · %s" % ("强化装备" if smith_mode == "enhance" else "洗练词条"), 34))
	var mrow := _center_row(12)
	var b_enh := _button("强化装备（升属性）", Vector2(210, 38), 16)
	b_enh.toggle_mode = true
	b_enh.button_pressed = smith_mode == "enhance"
	b_enh.pressed.connect(func():
		smith_mode = "enhance"
		show_smith())
	var b_ref := _button("洗练词条（重随 ★ 词条）", Vector2(230, 38), 16)
	b_ref.toggle_mode = true
	b_ref.button_pressed = smith_mode == "reforge"
	b_ref.pressed.connect(func():
		smith_mode = "reforge"
		show_smith())
	mrow.add_child(b_enh)
	mrow.add_child(b_ref)
	box.add_child(mrow)
	if smith_mode == "enhance":
		box.add_child(_label("银两 %d　　每强化一级，装备的基础 / 副属性 +%d%%（特殊词条不变），最高 +%d。稀有度越高越贵。" % [
			Save.silver(), int(round(float(Data.gear["enhance"]["bonus"]) * 100.0)), Gear.enhance_max()], 15, Color("#c9a227")))
	else:
		box.add_child(_label("银两 %d　　仅「稀有 / 传说」装备可洗练：消耗银两重随全部 ★ 特殊词条，保留基础属性、副属性与强化等级。" % Save.silver(), 15, Color("#9fd8e8")))
	var worn := Save.equip()
	var inv: Array = Save.items()
	if smith_mode == "reforge":
		inv = inv.filter(func(c) -> bool: return int(Gear.parse(str(c))["rarity"]) >= 2)
	inv.sort_custom(func(a, b):
		var wa := 1 if worn.values().has(a) else 0
		var wb := 1 if worn.values().has(b) else 0
		if wa != wb:
			return wa > wb
		return int(Gear.parse(a)["rarity"]) > int(Gear.parse(b)["rarity"]))
	box.add_child(_slot_tabs(inv, smith_tab, func(k: String) -> void:
		smith_tab = k
		show_smith()))
	if smith_tab != "":
		inv = inv.filter(func(c) -> bool: return str(Gear.parse(str(c))["slot"]) == smith_tab)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1210, 308)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	sc.add_child(grid)
	box.add_child(sc)
	if inv.is_empty():
		var empty_txt := "背包里还没有装备。通关一次（击败大 Boss）就会掉落。" if smith_mode == "enhance" else "还没有带特殊词条的「稀有 / 传说」装备可洗练。"
		grid.add_child(_label(empty_txt if smith_tab == "" else "这一类还没有符合条件的装备。", 16, Color("#8d8670")))
	for c in inv:
		var code := str(c)
		var lv := Save.enh_level(code)
		var rf := Save.reforge_ver(code)
		var it := Gear.make(code, Save.school(), lv, rf)
		var pc := Gear.parse(code)
		var bt := Button.new()
		bt.custom_minimum_size = Vector2(596, 66)
		bt.focus_mode = Control.FOCUS_NONE
		bt.add_theme_font_size_override("font_size", 13)
		bt.clip_text = true
		var head := "%s【%s】%s（%s）" % ["[已穿] " if worn.values().has(code) else "", it["rarity_name"], it["name"], it["slot_name"]]
		var next := ""
		if smith_mode == "enhance":
			if lv >= Gear.enhance_max():
				next = "已强化到顶"
				bt.disabled = true
			else:
				var cost := Gear.enhance_cost(int(pc["rarity"]), lv)
				next = "强化到 +%d：%d 银两" % [lv + 1, cost]
				if Save.silver() < cost:
					next += "（银两不够）"
					bt.disabled = true
			bt.text = "%s\n%s\n%s" % [head, Gear.describe(it), next]
			bt.pressed.connect(func(): enhance_requested.emit(code))
		else:
			var rcost := Gear.reforge_cost(int(pc["rarity"]), rf)
			var aff_list: Array = []
			for a in it["affixes"]:
				aff_list.append("★" + str(a["text"]))
			next = "洗练词条：%d 银两%s" % [rcost, "（已洗 %d 次）" % rf if rf > 0 else ""]
			if Save.silver() < rcost:
				next += "（银两不够）"
				bt.disabled = true
			bt.text = "%s\n%s\n%s" % [head, "　".join(aff_list), next]
			bt.pressed.connect(func(): reforge_requested.emit(code))
		_slot_icon(bt, str(it["slot"]), str(it.get("icon", "")))
		var col := Color(str(it["color"]))
		bt.add_theme_color_override("font_color", col)
		bt.add_theme_color_override("font_hover_color", col)
		bt.add_theme_color_override("font_disabled_color", col.darkened(0.25))
		grid.add_child(bt)
	smith_status = _label(msg, 16, Color("#9ad0a0"))
	smith_status.custom_minimum_size = Vector2(0, 22)
	box.add_child(smith_status)
	var back := _button("返回  [Esc]", Vector2(180, 44), 18)
	back.pressed.connect(func(): modal_closed.emit())
	var brow := _center_row()
	brow.add_child(back)
	box.add_child(brow)
	smith_panel.visible = true


func set_smith_status(msg: String, is_error: bool) -> void:
	if smith_status:
		smith_status.text = msg
		smith_status.add_theme_color_override("font_color", Color("#f08070") if is_error else Color("#9ad0a0"))


func hide_smith() -> void:
	if smith_panel:
		smith_panel.visible = false


# ---------------------------------------------------------------------
# 竹溪村药铺：出征丹药 / 随身药葫芦 / 炼丹炉（A + B + C）
# ---------------------------------------------------------------------

func hide_alchemy() -> void:
	if alchemy_panel:
		alchemy_panel.visible = false


func show_alchemy(msg: String = "", is_err: bool = false) -> void:
	if alchemy_panel:
		alchemy_panel.queue_free()
	var pb := _panel_box()
	alchemy_panel = pb[0]
	var box: VBoxContainer = pb[1]
	box.add_theme_constant_override("separation", 8)
	var al := Save.alchemy()
	var herbs: Dictionary = al["herbs"]
	box.add_child(_label("竹溪村药铺　　银两 %d" % Save.silver(), 34))

	# 三大页签
	var trow := _center_row(12)
	for td in [["pills", "出征丹药（战前携带）"], ["gourd", "随身药葫芦（Q 键饮用）"], ["furnace", "炼丹炉（采药炼仙丹）"]]:
		var tid: String = td[0]
		var tb := _button(str(td[1]), Vector2(240, 38), 16)
		tb.toggle_mode = true
		tb.button_pressed = alchemy_tab == tid
		tb.pressed.connect(func():
			alchemy_tab = tid
			show_alchemy())
		trow.add_child(tb)
	box.add_child(trow)

	# 6 味草药库存条
	var hrow := _center_row(8)
	var hdefs: Dictionary = Data.alchemy.get("herbs", {})
	for hid in hdefs:
		var hd: Dictionary = hdefs[hid]
		var cnt := int(herbs.get(hid, 0))
		var hl := _label("%s ×%d" % [str(hd["name"]), cnt], 13, Color(str(hd["color"])) if cnt > 0 else Color("#7d7668"))
		hrow.add_child(hl)
	box.add_child(hrow)

	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1180, 360)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	sc.add_child(body)
	box.add_child(sc)

	match alchemy_tab:
		"pills":
			var ap := str(al.get("active_pill", ""))
			body.add_child(_label("药囊存货（每局限带 1 颗出征，点击勾选 / 取消携带；当前携带：%s）" % Alchemy.pill_name(ap), 15, Color("#e8c468")))
			var ps: Dictionary = al["pills"]
			if ps.is_empty():
				body.add_child(_label("药囊空空如也。可在下方直接花银两购买，或去「炼丹炉」用草药炼制（15% 概率出极品丹！）。", 14, Color("#9a9280")))
			else:
				var pgrid := GridContainer.new()
				pgrid.columns = 2
				pgrid.add_theme_constant_override("h_separation", 10)
				pgrid.add_theme_constant_override("v_separation", 8)
				for pk in ps:
					var pks := str(pk)
					var cnt := int(ps[pks])
					if cnt <= 0:
						continue
					var on := pks == ap
					var b := Button.new()
					b.custom_minimum_size = Vector2(565, 58)
					b.focus_mode = Control.FOCUS_NONE
					b.add_theme_font_size_override("font_size", 13)
					b.alignment = HORIZONTAL_ALIGNMENT_LEFT
					b.text = "%s%s（余 %d 颗）\n%s" % ["【已携带】" if on else "", Alchemy.pill_name(pks), cnt, Alchemy.pill_desc(pks)]
					if on:
						b.modulate = Color(0.80, 1.0, 0.84)
					var ptex := _load_tex("res://assets/pickups/jar.png")
					if ptex != null:
						b.icon = ptex
						b.expand_icon = true
						b.add_theme_constant_override("icon_max_width", 34)
					b.pressed.connect(func():
						Save.set_active_pill("" if on else pks)
						show_alchemy("已取消携带出征丹" if on else "已装入「%s」，下局出发自动生效！" % Alchemy.pill_name(pks)))
					pgrid.add_child(b)
				body.add_child(pgrid)
			body.add_child(_label("药师现售（银两直接购买普通版；想要省银两或拼「极品丹」请去炼丹炉）", 15, Color("#9fd8e8")))
			var bgrid := GridContainer.new()
			bgrid.columns = 2
			bgrid.add_theme_constant_override("h_separation", 10)
			bgrid.add_theme_constant_override("v_separation", 8)
			var pdefs: Dictionary = Data.alchemy.get("pills", {})
			for pid in pdefs:
				var pd: Dictionary = pdefs[pid]
				var cost := int(pd["buy_cost"])
				var b2 := Button.new()
				b2.custom_minimum_size = Vector2(565, 58)
				b2.focus_mode = Control.FOCUS_NONE
				b2.add_theme_font_size_override("font_size", 13)
				b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b2.text = "购买 %s　[%d 银两]\n%s" % [str(pd["name"]), cost, str(pd["desc"])]
				b2.disabled = Save.silver() < cost
				var col := Color(str(pd["color"]))
				b2.add_theme_color_override("font_color", col)
				b2.add_theme_color_override("font_hover_color", col)
				b2.pressed.connect(func():
					var res := Save.buy_pill(str(pid))
					Sfx.play("gear_upgrade" if bool(res["ok"]) else "gear_fail")
					show_alchemy(str(res["msg"]), not bool(res["ok"])))
				bgrid.add_child(b2)
			body.add_child(bgrid)

		"gourd":
			var lv := int(al["gourd_lv"])
			var levels: Array = Data.alchemy.get("gourd", {}).get("levels", [])
			var cur_g := Alchemy.gourd_level_def(lv)
			body.add_child(_label("当前葫芦：Lv%d「%s」（每局自动灌满 %d 口，战斗中按 Q 键或点右下角葫芦饮用，冷却 12 秒）" % [
				lv, str(cur_g["name"]), int(cur_g["charges"])], 16, Color("#e8c468")))
			if lv < levels.size():
				var nxt: Dictionary = levels[lv]
				var up_btn := _button("升级至 Lv%d「%s」（每局 %d 口） — 消耗：%s" % [
					lv + 1, str(nxt["name"]), int(nxt["charges"]),
					Alchemy.format_recipe(nxt.get("recipe", {}), herbs, int(nxt.get("silver", 0)))], Vector2(900, 48), 15)
				var can_up := Save.silver() >= int(nxt.get("silver", 0)) and Alchemy.has_recipe(herbs, nxt.get("recipe", {}))
				up_btn.disabled = not can_up
				up_btn.pressed.connect(func():
					var res := Save.upgrade_gourd()
					Sfx.play("gear_upgrade" if bool(res["ok"]) else "gear_fail")
					show_alchemy(str(res["msg"]), not bool(res["ok"])))
				var urow := _center_row()
				urow.add_child(up_btn)
				body.add_child(urow)
			else:
				body.add_child(_label("★ 药葫芦已达最高境界「紫金仙葫」（每局 3 口）！", 15, Color("#ffe066")))
			body.add_child(_label("药酒配方（解锁后可随时免费切换装填）", 15, Color("#9fd8e8")))
			var brews: Dictionary = Data.alchemy.get("gourd", {}).get("brews", {})
			var ub: Array = al["unlocked_brews"]
			var cur_b := str(al["gourd_brew"])
			var ggrid := GridContainer.new()
			ggrid.columns = 2
			ggrid.add_theme_constant_override("h_separation", 10)
			ggrid.add_theme_constant_override("v_separation", 8)
			for bid in brews:
				var bd: Dictionary = brews[bid]
				var owned := ub.has(str(bid))
				var active := cur_b == str(bid)
				var bb := Button.new()
				bb.custom_minimum_size = Vector2(565, 66)
				bb.focus_mode = Control.FOCUS_NONE
				bb.add_theme_font_size_override("font_size", 13)
				bb.alignment = HORIZONTAL_ALIGNMENT_LEFT
				var tag := "【当前装填】" if active else ("【已解锁 · 点击换装】" if owned else "【解锁：%s】" % Alchemy.format_recipe(bd.get("recipe", {}), herbs, int(bd.get("silver", 0))))
				bb.text = "%s %s\n%s" % [tag, str(bd["name"]), str(bd["desc"])]
				if active:
					bb.modulate = Color(0.80, 1.0, 0.84)
				if not owned:
					bb.disabled = Save.silver() < int(bd.get("silver", 0)) or not Alchemy.has_recipe(herbs, bd.get("recipe", {}))
				var gtex := _load_tex("res://assets/pickups/gourd.png")
				if gtex != null:
					bb.icon = gtex
					bb.expand_icon = true
					bb.add_theme_constant_override("icon_max_width", 36)
				var col := Color(str(bd["color"]))
				bb.add_theme_color_override("font_color", col)
				bb.add_theme_color_override("font_hover_color", col)
				bb.pressed.connect(func():
					var res := Save.unlock_or_select_brew(str(bid))
					Sfx.play("gear_upgrade" if bool(res["ok"]) else "gear_fail")
					show_alchemy(str(res["msg"]), not bool(res["ok"])))
				ggrid.add_child(bb)
			body.add_child(ggrid)

		"furnace":
			body.add_child(_label("炼制出征丹（15% 概率丹炉暴击，产出效果更强的「极品丹」！）", 15, Color("#e8c468")))
			var fgrid := GridContainer.new()
			fgrid.columns = 2
			fgrid.add_theme_constant_override("h_separation", 10)
			fgrid.add_theme_constant_override("v_separation", 8)
			var pdefs2: Dictionary = Data.alchemy.get("pills", {})
			for pid in pdefs2:
				var pd: Dictionary = pdefs2[pid]
				var rec: Dictionary = pd.get("recipe", {})
				var cost := int(pd["craft_cost"])
				var fb := Button.new()
				fb.custom_minimum_size = Vector2(565, 62)
				fb.focus_mode = Control.FOCUS_NONE
				fb.add_theme_font_size_override("font_size", 13)
				fb.alignment = HORIZONTAL_ALIGNMENT_LEFT
				fb.text = "炼制 %s　[%s]\n%s" % [str(pd["name"]), Alchemy.format_recipe(rec, herbs, cost), str(pd["desc"])]
				fb.disabled = Save.silver() < cost or not Alchemy.has_recipe(herbs, rec)
				var col := Color(str(pd["color"]))
				fb.add_theme_color_override("font_color", col)
				fb.add_theme_color_override("font_hover_color", col)
				fb.pressed.connect(func():
					var res := Save.craft_pill(str(pid))
					Sfx.play("level_up" if bool(res.get("crit", false)) else ("gear_upgrade" if bool(res["ok"]) else "gear_fail"))
					show_alchemy(str(res["msg"]), not bool(res["ok"])))
				fgrid.add_child(fb)
			body.add_child(fgrid)

			body.add_child(_label("炼服永久「洗髓仙丹」（集齐跨关珍稀药材炼成，每种限服 3 颗，永久强化根基）", 15, Color("#d8a4ff")))
			var xgrid := GridContainer.new()
			xgrid.columns = 3
			xgrid.add_theme_constant_override("h_separation", 10)
			xgrid.add_theme_constant_override("v_separation", 8)
			var perm_defs: Dictionary = Data.alchemy.get("perm_pills", {})
			var eaten: Dictionary = al["perm_eaten"]
			for ppid in perm_defs:
				var pd: Dictionary = perm_defs[ppid]
				var cur := int(eaten.get(ppid, 0))
				var mx := int(pd.get("max_eat", 3))
				var rec: Dictionary = pd.get("recipe", {})
				var cost := int(pd["craft_cost"])
				var xb := Button.new()
				xb.custom_minimum_size = Vector2(374, 78)
				xb.focus_mode = Control.FOCUS_NONE
				xb.add_theme_font_size_override("font_size", 12)
				xb.alignment = HORIZONTAL_ALIGNMENT_LEFT
				var st_s := "已服满 %d/%d" % [cur, mx] if cur >= mx else "已服 %d/%d · %s" % [cur, mx, Alchemy.format_recipe(rec, herbs, cost)]
				xb.text = "%s（%s）\n%s" % [str(pd["name"]), st_s, str(pd["desc"])]
				xb.disabled = cur >= mx or Save.silver() < cost or not Alchemy.has_recipe(herbs, rec)
				var col := Color(str(pd["color"]))
				xb.add_theme_color_override("font_color", col)
				xb.add_theme_color_override("font_hover_color", col)
				xb.pressed.connect(func():
					var res := Save.craft_and_eat_perm(str(ppid))
					Sfx.play("level_up" if bool(res["ok"]) else "gear_fail")
					show_alchemy(str(res["msg"]), not bool(res["ok"])))
				xgrid.add_child(xb)
			body.add_child(xgrid)

	alchemy_status = _label(msg, 15, Color("#f08070") if is_err else Color("#9ad0a0"))
	alchemy_status.custom_minimum_size = Vector2(0, 22)
	box.add_child(alchemy_status)
	var back := _button("返回  [Esc]", Vector2(180, 44), 18)
	back.pressed.connect(func(): modal_closed.emit())
	var brow := _center_row()
	brow.add_child(back)
	box.add_child(brow)
	alchemy_panel.visible = true


# ---------------------------------------------------------------------
# 小镇：对话框 / 茶馆老包图鉴 / 村子 HUD
# ---------------------------------------------------------------------

## NPC 对话（双立绘剧场 + 打字机）：options 里每项 {label, enabled?}；数字键 1~9 或点击选择
func show_dialog(title: String, text: String, options: Array, portrait: Texture2D = null) -> void:
	hide_dialog()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	dialog_panel = root
	add_child(root)

	# 轻压暗背景（保留竹溪村 / 战场实景透出；点击任意处可瞬间补全打字机）
	var veil := ColorRect.new()
	veil.color = Color(0.03, 0.02, 0.02, 0.44)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			finish_dialog_typewriter())
	root.add_child(veil)

	# 左侧主角半身立绘（在对话框后方偏左，略微压暗以突出说话方）
	var hero_tex := _load_tex("res://assets/char_select/%s.png" % Save.school())
	if hero_tex != null:
		var htr := TextureRect.new()
		htr.texture = hero_tex
		htr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		htr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		htr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		htr.position = Vector2(28, 170)
		htr.size = Vector2(230, 320)
		htr.modulate = Color(0.76, 0.72, 0.68, 0.92) if portrait != null else Color(1, 1, 1, 0.96)
		root.add_child(htr)

	# 右侧 NPC / Boss 立绘（高亮突出）
	if portrait != null:
		var ntr := TextureRect.new()
		ntr.texture = portrait
		ntr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ntr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ntr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if portrait.get_width() <= 160 else CanvasItem.TEXTURE_FILTER_LINEAR
		ntr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ntr.position = Vector2(1008, 155)
		ntr.size = Vector2(244, 330)
		root.add_child(ntr)

	# 底部居中剧场对话框（贴底向上自适应，长选项列表自动滚动不溢出）
	var anchor := VBoxContainer.new()
	anchor.set_anchors_preset(Control.PRESET_FULL_RECT)
	anchor.alignment = BoxContainer.ALIGNMENT_END
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(anchor)

	var mg := MarginContainer.new()
	mg.add_theme_constant_override("margin_left", 110)
	mg.add_theme_constant_override("margin_right", 110)
	mg.add_theme_constant_override("margin_bottom", 18)
	mg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor.add_child(mg)

	var frame := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.06, 0.05, 0.94)
	st.border_color = Color(0.79, 0.64, 0.22, 0.92)
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.content_margin_left = 24
	st.content_margin_right = 24
	st.content_margin_top = 16
	st.content_margin_bottom = 16
	frame.add_theme_stylebox_override("panel", st)
	frame.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			finish_dialog_typewriter())
	mg.add_child(frame)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	frame.add_child(box)

	# 铭牌行
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	var badge := PanelContainer.new()
	var bst := StyleBoxFlat.new()
	bst.bg_color = Color(0.36, 0.14, 0.10, 0.95)
	bst.border_color = Color(0.84, 0.68, 0.25, 0.9)
	bst.set_border_width_all(1)
	bst.set_corner_radius_all(6)
	bst.content_margin_left = 14
	bst.content_margin_right = 14
	bst.content_margin_top = 4
	bst.content_margin_bottom = 4
	badge.add_theme_stylebox_override("panel", bst)
	var tlbl := _label(title, 22, Color("#ffe8a3"))
	badge.add_child(tlbl)
	head.add_child(badge)
	var skip_hint := _label("点击 / 按数字键选择", 14, Color("#a89b82"))
	skip_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(skip_hint)

	# 正文（打字机逐字浮现）
	var body := Label.new()
	body.text = text
	body.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	body.custom_minimum_size = Vector2(980, 52)
	body.add_theme_font_size_override("font_size", 20)
	body.add_theme_color_override("font_color", Color("#f5edd8"))
	body.add_theme_constant_override("line_separation", 4)
	body.visible_characters = 0
	box.add_child(body)
	_dlg_body = body
	_dlg_full = text
	_dlg_shown = 0.0

	# 选项区（超过 3 条时放入限高滚动区，防止超出屏幕）
	dialog_count = options.size()
	var opt_box := VBoxContainer.new()
	opt_box.add_theme_constant_override("separation", 7)
	for i in options.size():
		var o: Dictionary = options[i]
		var lbl_txt := "[%d] %s" % [i + 1, str(o["label"])]
		var h_btn := 56 if lbl_txt.contains("\n") else 42
		var bt := _button(lbl_txt, Vector2(980, h_btn), 18)
		bt.disabled = not bool(o.get("enabled", true))
		bt.pressed.connect(func(): dialog_option.emit(i))
		opt_box.add_child(bt)
	if options.size() > 3:
		var sc := ScrollContainer.new()
		sc.custom_minimum_size = Vector2(996, 176)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.add_child(opt_box)
		box.add_child(sc)
	else:
		box.add_child(opt_box)
	dialog_panel.visible = true


## 若打字机尚未播完，瞬间补全并返回 true；已播完则返回 false
func finish_dialog_typewriter() -> bool:
	if _dlg_body != null and is_instance_valid(_dlg_body) and _dlg_shown < float(_dlg_full.length()):
		_dlg_shown = float(_dlg_full.length())
		_dlg_body.visible_characters = -1
		return true
	return false


func hide_dialog() -> void:
	if dialog_panel:
		dialog_panel.queue_free()
		dialog_panel = null
	_dlg_body = null
	_dlg_full = ""
	_dlg_shown = 0.0
	dialog_count = 0


# ---------------------------------------------------------------------
# 局内非阻塞对话条（Banter）& 大 Boss 电影级登场横幅
# ---------------------------------------------------------------------

func push_banter(speaker: String, text: String, portrait_path: String = "", color: Color = Color("#f7eed8")) -> void:
	if text == "":
		return
	if _banter_q.size() >= 3:
		_banter_q.pop_front()
	_banter_q.append({"speaker": speaker, "text": text, "portrait": portrait_path, "color": color})
	if _banter_t <= 0.0:
		_show_next_banter()


func _show_next_banter() -> void:
	if _banter_panel != null and is_instance_valid(_banter_panel):
		_banter_panel.queue_free()
		_banter_panel = null
	if _banter_q.is_empty():
		_banter_t = 0.0
		return
	var item: Dictionary = _banter_q.pop_front()
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.04, 0.03, 0.78)          # 半透明：压在左下角也看得见脚下的战场
	st.border_color = Color("#f0c654", 0.9)
	st.border_width_left = 5
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.set_corner_radius_all(8)
	st.content_margin_left = 10
	st.content_margin_right = 12
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 8
	pc.add_theme_stylebox_override("panel", st)
	# 左下角，底边固定、行数多了向上长；不挡中央战斗、顶部首领血条和右下按钮
	var bottom := BANTER_BOTTOM_TOUCH if touch_mode else BANTER_BOTTOM
	pc.anchor_top = 1.0
	pc.anchor_bottom = 1.0
	pc.offset_left = BANTER_X
	pc.offset_right = BANTER_X + BANTER_W
	pc.offset_top = -bottom
	pc.offset_bottom = -bottom
	pc.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pc.custom_minimum_size = Vector2(BANTER_W, 76)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	pc.add_child(row)

	var ppath := str(item.get("portrait", ""))
	var ptex := _load_tex(ppath) if ppath != "" else null
	if ptex != null:
		var pbox := PanelContainer.new()
		pbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pbox.add_theme_stylebox_override("panel", _loadout_card_style(Color("#e8b949"), Color(0.10, 0.08, 0.06, 0.95), 2, 2, 2))
		var tr := TextureRect.new()
		tr.texture = ptex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if ptex.get_width() > 160 else CanvasItem.TEXTURE_FILTER_NEAREST
		tr.custom_minimum_size = Vector2(56, 56)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pbox.add_child(tr)
		pbox.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(pbox)

	var col_v := VBoxContainer.new()
	col_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_v.add_theme_constant_override("separation", 4)
	var spk_txt := str(item.get("speaker", ""))
	var spk := _label("【剧情】" + (spk_txt if spk_txt != "" else "江湖传闻"), 15, Color("#ffe47a"))
	spk.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	spk.add_theme_constant_override("outline_size", 3)
	spk.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	spk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_v.add_child(spk)
	var line := Label.new()
	line.text = str(item.get("text", ""))
	line.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY         # 中文整句没有空格，按任意字断行
	line.custom_minimum_size = Vector2(BANTER_TEXT_W, 0)
	line.add_theme_font_size_override("font_size", 17)
	line.add_theme_color_override("font_color", item.get("color", Color("#fff9e8")))
	line.add_theme_constant_override("outline_size", 3)
	line.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_v.add_child(line)
	row.add_child(col_v)

	add_child(pc)
	_banter_panel = pc
	Sfx.play("ui_hover", 0.03, -6.0)
	_banter_t = clampf(4.4 + float(line.text.length()) * 0.075, 5.0, 7.6)


func clear_banter() -> void:
	_banter_q.clear()
	_banter_t = 0.0
	if _banter_panel != null and is_instance_valid(_banter_panel):
		_banter_panel.queue_free()
		_banter_panel = null


func show_boss_intro(boss_name: String, subtitle: String, portrait_path: String, quote: String, dur: float = 1.4) -> void:
	hide_boss_intro()
	_boss_intro_dur = maxf(0.45, dur)
	_boss_intro_t = _boss_intro_dur
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_intro_layer = root
	add_child(root)

	# 上下宽银幕电影黑边
	for y_pos in [0.0, 642.0]:
		var bar := ColorRect.new()
		bar.color = Color(0.03, 0.02, 0.02, 0.92)
		bar.position = Vector2(0, y_pos)
		bar.size = Vector2(1280, 78)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(bar)

	# 中央朱红水墨横幅
	var banner := PanelContainer.new()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bst := StyleBoxFlat.new()
	bst.bg_color = Color(0.16, 0.05, 0.04, 0.92)
	bst.border_color = Color(0.86, 0.67, 0.24, 0.95)
	bst.border_width_top = 3
	bst.border_width_bottom = 3
	bst.content_margin_left = 110
	bst.content_margin_right = 110
	bst.content_margin_top = 18
	bst.content_margin_bottom = 18
	banner.add_theme_stylebox_override("panel", bst)
	banner.position = Vector2(0, 232)
	banner.size = Vector2(1280, 236)
	root.add_child(banner)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 34)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(hbox)

	var ptex := _load_tex(portrait_path) if portrait_path != "" else null
	if ptex != null:
		var tr := TextureRect.new()
		tr.texture = ptex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(192, 192)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(tr)

	var txt_col := VBoxContainer.new()
	txt_col.alignment = BoxContainer.ALIGNMENT_CENTER
	txt_col.add_theme_constant_override("separation", 8)
	txt_col.custom_minimum_size = Vector2(420, 0)
	txt_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(txt_col)

	var sub_l := _label(subtitle, 19, Color("#e8c870"))
	sub_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_col.add_child(sub_l)
	var name_l := _label(boss_name, 46, Color("#fff2cc"))
	name_l.add_theme_color_override("font_outline_color", Color("#5c160e"))
	name_l.add_theme_constant_override("outline_size", 8)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_col.add_child(name_l)
	var sk := _label("按空格 / 回车跳过", 14, Color("#c8b090"))
	sk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_col.add_child(sk)

	# 首领的登场台词走左下角对话框（横幅只放 1 秒左右，台词留在对话框里看得完）。顶掉还没放完的旧对话
	if quote != "":
		clear_banter()
		push_banter(boss_name, quote, portrait_path, Color("#ffd88a"))


func hide_boss_intro() -> void:
	_boss_intro_t = 0.0
	if _boss_intro_layer != null and is_instance_valid(_boss_intro_layer):
		_boss_intro_layer.queue_free()
		_boss_intro_layer = null


func boss_intro_active() -> bool:
	return _boss_intro_t > 0.0


## 茶馆老包的图鉴：上面四个分类，左边条目，右边详情
func show_guide(cat: String = "play", index: int = 0) -> void:
	guide_cat = cat
	guide_index = index
	_build_guide()
	guide_panel.visible = true


func hide_guide() -> void:
	if guide_panel:
		guide_panel.visible = false


func _guide_entry_tex(e: Dictionary) -> Texture2D:
	var kind := str(e.get("icon_kind", ""))
	if kind != "":
		var ic := Data.icon(kind, str(e.get("icon_id", "")))
		if ic != null:
			return ic
	var p := str(e.get("icon_path", ""))
	if p != "":
		return _load_tex(p)
	return null


func _format_guide_bbcode(raw: String) -> String:
	var lines := raw.split("\n")
	var out: PackedStringArray = []
	var headers := ["键鼠操作：", "触屏 / iPad 操作：", "界面提示：", "小村设施与剧情：", "修为与等级：", "属性与天赋", "装备与银两",
		"获得方式：", "基础：", "特色：", "专属强化", "催动", "可抽到的升级方向：", "标签机制", "同修招式", "每份强度的被动属性：", "标签加成：", "内力属性：", "合璧：", "被动：", "强化的品质：",
		"奇门八卦阵：", "蓄劲：", "刀魂", "格挡：", "枪路", "棍路", "隐藏武功", "真气爆发"]
	for line in lines:
		var s := str(line)
		var matched := false
		for h in headers:
			if s.begins_with(h):
				var cut := s.find("：")
				if cut > 0:
					s = "[color=#e8c468][b]%s[/b][/color]%s" % [s.substr(0, cut + 1), s.substr(cut + 1)]
					matched = true
					break
		if not matched and s.begins_with("· "):
			var cut2 := s.find("：")
			if cut2 > 2 and cut2 < 24:
				s = "[color=#9fd8e8][b]%s[/b][/color]%s" % [s.substr(0, cut2 + 1), s.substr(cut2 + 1)]
			else:
				s = "[color=#9fd8e8]·[/color] " + s.substr(2)
		elif not matched and s.begins_with("  · "):
			var cut3 := s.find("：")
			if cut3 > 4:
				s = "  [color=#e8c468]· %s[/color]%s" % [s.substr(4, cut3 - 3), s.substr(cut3 + 1)]
		out.append(s)
	return "\n".join(out)


func _build_guide() -> void:
	if guide_panel:
		guide_panel.queue_free()
	var pb := _panel_box()
	guide_panel = pb[0]
	var box: VBoxContainer = pb[1]
	box.add_theme_constant_override("separation", 8)
	box.add_child(_label("江湖手札", 38))
	var tabs := _center_row(10)
	for c in Guide.CATEGORIES:
		var cid: String = c[0]
		var bt := _button(str(c[1]), Vector2(120, 40), 18)
		bt.toggle_mode = true
		bt.button_pressed = cid == guide_cat
		bt.pressed.connect(func(): show_guide(cid, 0))
		tabs.add_child(bt)
	box.add_child(tabs)
	var entries := Guide.entries(guide_cat)
	guide_index = clampi(guide_index, 0, maxi(0, entries.size() - 1))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	box.add_child(hb)
	var left := ScrollContainer.new()
	left.custom_minimum_size = Vector2(300, 470)
	left.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 4)
	left.add_child(lv)
	hb.add_child(left)
	for i in entries.size():
		var e: Dictionary = entries[i]
		var b2 := Button.new()
		b2.text = str(e["title"])
		b2.custom_minimum_size = Vector2(280, 40)
		b2.focus_mode = Control.FOCUS_NONE
		b2.toggle_mode = true
		b2.button_pressed = i == guide_index
		b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b2.add_theme_font_size_override("font_size", 17)
		var ic := _guide_entry_tex(e)
		if ic != null:
			b2.icon = ic
			b2.expand_icon = true
			b2.add_theme_constant_override("icon_max_width", 28)
		b2.pressed.connect(func(): show_guide(guide_cat, i))
		lv.add_child(b2)
	var right := ScrollContainer.new()
	right.custom_minimum_size = Vector2(640, 470)
	right.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hb.add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right.add_child(rv)
	if not entries.is_empty():
		var cur: Dictionary = entries[guide_index]
		# 顶部图文头栏：左侧带框图标 + 右侧大标题与副标题
		var hdr := HBoxContainer.new()
		hdr.add_theme_constant_override("separation", 12)
		var htex := _guide_entry_tex(cur)
		if htex != null:
			var frame := PanelContainer.new()
			var fst := StyleBoxFlat.new()
			fst.bg_color = Color(0.11, 0.09, 0.07, 0.92)
			fst.border_color = Color("#c9a227")
			fst.set_border_width_all(2)
			fst.set_corner_radius_all(8)
			fst.set_content_margin_all(4)
			frame.add_theme_stylebox_override("panel", fst)
			var tr := TextureRect.new()
			tr.texture = htex
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.custom_minimum_size = Vector2(56, 56)
			frame.add_child(tr)
			hdr.add_child(frame)
		var tbox := VBoxContainer.new()
		tbox.alignment = BoxContainer.ALIGNMENT_CENTER
		tbox.add_theme_constant_override("separation", 2)
		var title := Label.new()
		title.text = str(cur["title"])
		title.add_theme_font_size_override("font_size", 26)
		title.add_theme_color_override("font_color", Color("#e8c468"))
		tbox.add_child(title)
		var sub_txt := str(cur.get("subtitle", ""))
		if sub_txt != "":
			var sub := Label.new()
			sub.text = sub_txt
			sub.add_theme_font_size_override("font_size", 14)
			sub.add_theme_color_override("font_color", Color("#9fd8e8"))
			tbox.add_child(sub)
		hdr.add_child(tbox)
		rv.add_child(hdr)
		# 图文插画 / 联动徽章区（支持立绘、拾取物、NPC、以及点击跳转同修招式/心法）
		var gallery: Array = cur.get("gallery", [])
		if not gallery.is_empty():
			var flow := HFlowContainer.new()
			flow.custom_minimum_size = Vector2(616, 0)
			flow.add_theme_constant_override("h_separation", 8)
			flow.add_theme_constant_override("v_separation", 8)
			for g in gallery:
				var gtex := _load_tex(str(g.get("path", "")))
				if gtex == null:
					continue
				var sz := int(g.get("size", 60))
				var card := PanelContainer.new()
				var cst := StyleBoxFlat.new()
				cst.bg_color = Color(0.10, 0.09, 0.08, 0.88)
				cst.border_color = Color(0.78, 0.63, 0.22, 0.55)
				cst.set_border_width_all(1)
				cst.set_corner_radius_all(6)
				cst.set_content_margin_all(6)
				card.add_theme_stylebox_override("panel", cst)
				var cv := VBoxContainer.new()
				cv.alignment = BoxContainer.ALIGNMENT_CENTER
				cv.add_theme_constant_override("separation", 3)
				var gtr := TextureRect.new()
				gtr.texture = gtex
				gtr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				gtr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				gtr.custom_minimum_size = Vector2(sz, sz)
				cv.add_child(gtr)
				var gl := Label.new()
				gl.text = str(g.get("label", ""))
				gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				gl.add_theme_font_size_override("font_size", 13)
				gl.add_theme_color_override("font_color", Color("#f3ead2"))
				cv.add_child(gl)
				var gsub := str(g.get("sub", ""))
				if gsub != "":
					var gs := Label.new()
					gs.text = gsub
					gs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					gs.add_theme_font_size_override("font_size", 11)
					gs.add_theme_color_override("font_color", Color("#c8b896"))
					cv.add_child(gs)
				if str(g.get("jump_cat", "")) != "":
					var jcat := str(g["jump_cat"])
					var jidx := int(g["jump_idx"])
					var jbtn := Button.new()
					jbtn.flat = true
					jbtn.focus_mode = Control.FOCUS_NONE
					jbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
					cv.set_anchors_preset(Control.PRESET_FULL_RECT)
					cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
					jbtn.add_child(cv)
					jbtn.custom_minimum_size = Vector2(maxi(sz + 24, 92), sz + (44 if gsub != "" else 28))
					jbtn.pressed.connect(func(): show_guide(jcat, jidx))
					card.add_child(jbtn)
				else:
					card.add_child(cv)
				flow.add_child(card)
			rv.add_child(flow)
		var txt := RichTextLabel.new()
		txt.bbcode_enabled = true
		txt.fit_content = true
		txt.scroll_active = false
		txt.custom_minimum_size = Vector2(614, 0)
		txt.add_theme_font_size_override("normal_font_size", 16)
		txt.add_theme_font_size_override("bold_font_size", 16)
		txt.add_theme_color_override("default_color", Color("#f3ead2"))
		txt.add_theme_constant_override("line_separation", 4)
		txt.text = _format_guide_bbcode(str(cur["text"]))
		rv.add_child(txt)
	var back := _button("返回  [Esc]", Vector2(160, 44), 18)
	back.pressed.connect(func(): modal_closed.emit())
	var brow := _center_row()
	brow.add_child(back)
	box.add_child(brow)


# ---------------------------------------------------------------------
# 武馆：轻功研习堂（银两学习 3 门进阶轻功 + 查看 2 门隐藏绝学线索）
# ---------------------------------------------------------------------

func hide_qg_shop() -> void:
	if qg_shop_panel:
		qg_shop_panel.queue_free()
		qg_shop_panel = null


func show_qg_shop(msg: String = "", is_err: bool = false) -> void:
	hide_qg_shop()
	var pb := _panel_box()
	qg_shop_panel = pb[0]
	var box: VBoxContainer = pb[1]
	box.add_theme_constant_override("separation", 10)
	var unlocked := Save.unlocked_qinggong()
	box.add_child(_label("武馆 · 轻功研习堂（已习得 %d / %d）" % [unlocked.size(), Data.qinggong.size()], 30, Color("#ffe8a3")))
	box.add_child(_label("当前银两：%d　　基础「冲刺」默认掌握；武馆可研习 3 门进阶身法，另有 2 门失传绝学需触发江湖奇遇方可习得。" % Save.silver(), 15, Color("#cfc6ae")))

	var card_box := PanelContainer.new()
	card_box.add_theme_stylebox_override("panel", _loadout_card_style(Color(0.82, 0.66, 0.26, 0.62), Color(0.08, 0.07, 0.06, 0.94), 1, 16, 12))
	card_box.custom_minimum_size = Vector2(960, 0)
	box.add_child(card_box)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	card_box.add_child(cv)

	var h1 := _label("武馆传授 · 进阶轻功（银两研习）", 17, Color("#e8c468"))
	h1.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	cv.add_child(h1)
	for qid in Data.qinggong:
		var qd: Dictionary = Data.qinggong[qid]
		if str(qd.get("unlock", "")) != "dojo":
			continue
		var qid_s := str(qid)
		var owned := Save.has_qinggong(qid_s)
		var cost := int(qd.get("cost_silver", 600))
		var row_pc := PanelContainer.new()
		row_pc.add_theme_stylebox_override("panel", _loadout_card_style(
			Color("#56d67a") if owned else Color(0.75, 0.62, 0.28, 0.65),
			Color(0.08, 0.14, 0.09, 0.92) if owned else Color(0.11, 0.09, 0.07, 0.92), 1, 12, 8))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row_pc.add_child(row)
		var ic := Data.icon("qinggong", qid_s)
		if ic != null:
			var tr := TextureRect.new()
			tr.texture = ic
			tr.custom_minimum_size = Vector2(44, 44)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(tr)
		var iv := VBoxContainer.new()
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		iv.add_theme_constant_override("separation", 2)
		var nl := _label("%s　（冷却 %.1f 秒 · 耗内 %d）" % [str(qd["name"]), float(qd["cd"]), int(qd["cost"])], 16, Color("#9ad0a0") if owned else Color("#ffe8a3"))
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		iv.add_child(nl)
		var dl := _label(str(qd["desc"]), 13, Color("#dfd6be"))
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		iv.add_child(dl)
		row.add_child(iv)
		var btn := _button("已习得" if owned else "研习（%d 银）" % cost, Vector2(148, 38), 15)
		btn.disabled = owned or Save.silver() < cost
		if not owned and Save.silver() >= cost:
			btn.add_theme_color_override("font_color", Color("#fff6da"))
			_gear_card_apply_style(btn, Color("#e8b949"), Color("#7c241b"), 2)
		btn.pressed.connect(func():
			var res := Save.buy_qinggong(qid_s)
			Sfx.play("ui_confirm" if bool(res["ok"]) else "ui_cancel", 0.04, -3.0)
			if bool(res["ok"]):
				sel_qg = qid_s
			show_qg_shop(str(res["msg"]), not bool(res["ok"])))
		row.add_child(btn)
		cv.add_child(row_pc)

	var h2 := _label("江湖奇遇 · 隐藏绝学与终极进阶（触发特定隐藏剧情习得）", 17, Color("#c898ff"))
	h2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	cv.add_child(h2)
	for qid in Data.qinggong:
		var qd: Dictionary = Data.qinggong[qid]
		var uk := str(qd.get("unlock", ""))
		if uk != "story" and uk != "evolve":
			continue
		var qid_s := str(qid)
		if qid_s == "lingshe" and Save.has_qinggong("youlong"):
			continue
		var owned := Save.has_qinggong(qid_s)
		var row_pc := PanelContainer.new()
		row_pc.add_theme_stylebox_override("panel", _loadout_card_style(
			Color("#ffe066") if (owned and uk == "evolve") else (Color("#c898ff") if owned else Color(0.45, 0.38, 0.52, 0.55)),
			Color(0.14, 0.10, 0.06, 0.94) if (owned and uk == "evolve") else (Color(0.12, 0.09, 0.16, 0.92) if owned else Color(0.07, 0.06, 0.09, 0.85)), 1, 12, 6))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row_pc.add_child(row)
		var iv := VBoxContainer.new()
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		iv.add_theme_constant_override("separation", 2)
		var title_s := "%s　【已习得】" % str(qd["name"]) if owned else ("？？？　【游蛇巧步 · 终极进阶】" if uk == "evolve" else "？？？　【隐藏绝学 · 未习得】")
		var desc_s := str(qd["desc"]) if owned else ("奇遇线索：" + str(qd.get("hint", "在江湖历练中探寻隐秘奇遇")))
		var nl := _label(title_s, 15, Color("#ffe47a") if (owned and uk == "evolve") else (Color("#e4c2ff") if owned else Color("#9e94ad")))
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		iv.add_child(nl)
		var dl := _label(desc_s, 13, Color("#dfd6be") if owned else Color("#8f869e"))
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		iv.add_child(dl)
		row.add_child(iv)
		cv.add_child(row_pc)

	var st_lbl := _label(msg, 15, Color("#f08070") if is_err else Color("#9ad0a0"))
	st_lbl.custom_minimum_size = Vector2(0, 22)
	box.add_child(st_lbl)
	var back := _button("返回村子  [Esc]", Vector2(180, 42), 17)
	back.pressed.connect(func(): modal_closed.emit())
	var brow := _center_row()
	brow.add_child(back)
	box.add_child(brow)
	qg_shop_panel.visible = true


# ---------------------------------------------------------------------
# 武馆：武道试炼 · 悬赏榜（对应未来 Steam 成就）
# ---------------------------------------------------------------------

func hide_trials() -> void:
	if trials_panel:
		trials_panel.queue_free()
		trials_panel = null


func show_trials(msg: String = "", is_err: bool = false) -> void:
	hide_trials()
	var pb := _panel_box()
	trials_panel = pb[0]
	var box: VBoxContainer = pb[1]
	box.add_theme_constant_override("separation", 10)

	var done_cnt := 0
	for t0 in Trials.LIST:
		if Trials.is_done(str(t0["id"])):
			done_cnt += 1
	box.add_child(_label("武道试炼 · 悬赏榜（%d / %d 已达成）" % [done_cnt, Trials.LIST.size()], 32, Color("#ffe8a3")))
	box.add_child(_label("完成江湖历练与武馆试锋即可领取银两与珍稀草药；全试炼将来直接对接 Steam 成就系统。", 15, Color("#cfc6ae")))

	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(960, 420)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list_v := VBoxContainer.new()
	list_v.add_theme_constant_override("separation", 8)
	sc.add_child(list_v)
	box.add_child(sc)

	for t in Trials.LIST:
		var tid := str(t["id"])
		var done := Trials.is_done(tid)
		var claimed := Save.is_trial_claimed(tid)
		var pc := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.11, 0.14, 0.10, 0.92) if (done and not claimed) else Color(0.10, 0.08, 0.07, 0.88)
		st.border_color = Color("#7ee898") if (done and not claimed) else (Color("#c9a227", 0.55) if claimed else Color(0.45, 0.40, 0.32, 0.55))
		st.set_border_width_all(2 if (done and not claimed) else 1)
		st.set_corner_radius_all(6)
		st.content_margin_left = 14
		st.content_margin_right = 14
		st.content_margin_top = 8
		st.content_margin_bottom = 8
		pc.add_theme_stylebox_override("panel", st)
		pc.custom_minimum_size = Vector2(932, 68)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		pc.add_child(row)

		var cat_l := _label("【%s】" % str(t["cat"]), 15, Color("#ffd866"))
		cat_l.custom_minimum_size = Vector2(68, 0)
		row.add_child(cat_l)

		var mid := VBoxContainer.new()
		mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid.add_theme_constant_override("separation", 2)
		var tl := _label(str(t["title"]), 18, Color("#ffe8a3") if done else Color("#dfd6be"))
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		mid.add_child(tl)
		var dl := _label("%s　·　奖励：%s" % [str(t["desc"]), Trials.reward_text(t)], 14, Color("#c8bea6"))
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		mid.add_child(dl)
		row.add_child(mid)

		if claimed:
			var cl := _label("已领取", 16, Color("#9ad0a0"))
			cl.custom_minimum_size = Vector2(124, 0)
			row.add_child(cl)
		elif done:
			var cb := _button("领取奖励", Vector2(124, 38), 16)
			cb.add_theme_color_override("font_color", Color("#90f0a4"))
			cb.pressed.connect(func():
				var res := Save.claim_trial(tid)
				Sfx.play("level_up" if bool(res["ok"]) else "gear_fail")
				show_trials(str(res["msg"]), not bool(res["ok"])))
			row.add_child(cb)
		else:
			var ul := _label("未达成", 15, Color("#8d8670"))
			ul.custom_minimum_size = Vector2(124, 0)
			row.add_child(ul)
		list_v.add_child(pc)

	trials_status = _label(msg, 15, Color("#f08070") if is_err else Color("#9ad0a0"))
	trials_status.custom_minimum_size = Vector2(0, 22)
	box.add_child(trials_status)
	var back := _button("返回  [Esc]", Vector2(180, 42), 18)
	back.pressed.connect(func(): modal_closed.emit())
	var brow := _center_row()
	brow.add_child(back)
	box.add_child(brow)
	trials_panel.visible = true


# ---------------------------------------------------------------------
# PC / Steam 系统设置（三路音量 / 画面与垂直同步 / 战斗辅助 / 手柄说明）
# ---------------------------------------------------------------------

func hide_settings() -> void:
	if settings_panel:
		settings_panel.queue_free()
		settings_panel = null


func show_settings() -> void:
	hide_settings()
	var pb := _panel_box()
	settings_panel = pb[0]
	var box: VBoxContainer = pb[1]
	box.add_theme_constant_override("separation", 12)
	box.add_child(_label("系统设置", 36, Color("#ffe8a3")))

	var card_st := StyleBoxFlat.new()
	card_st.bg_color = Color(0.10, 0.08, 0.07, 0.90)
	card_st.border_color = Color(0.79, 0.64, 0.22, 0.55)
	card_st.set_border_width_all(1)
	card_st.set_corner_radius_all(8)
	card_st.set_content_margin_all(14)

	# 1. 音频三路独立混音
	var aud_pc := PanelContainer.new()
	aud_pc.add_theme_stylebox_override("panel", card_st)
	aud_pc.custom_minimum_size = Vector2(780, 0)
	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 8)
	aud_pc.add_child(av)
	var ah := _label("音频混音", 20, Color("#ffd866"))
	ah.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	av.add_child(ah)
	for sp in [["vol_master", "主音量"], ["vol_bgm", "背景音乐"], ["vol_sfx", "战斗音效"]]:
		var skey: String = sp[0]
		var sname: String = sp[1]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var lb := _label(sname, 18, Color("#f3ead2"))
		lb.custom_minimum_size = Vector2(110, 0)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(lb)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 100.0
		sl.step = 5.0
		sl.value = roundf(float(Settings.get_val(skey)) * 100.0)
		sl.custom_minimum_size = Vector2(460, 26)
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var val_l := _label("%d%%" % int(sl.value), 18, Color("#ffe89c"))
		val_l.custom_minimum_size = Vector2(72, 0)
		sl.value_changed.connect(func(v: float):
			val_l.text = "%d%%" % int(v)
			Settings.set_val(skey, v / 100.0)
			if skey == "vol_sfx" and v > 0.0:
				Sfx.play("ui_click"))
		row.add_child(sl)
		row.add_child(val_l)
		av.add_child(row)
	box.add_child(aud_pc)

	# 2. 画面显示与战斗辅助
	var disp_pc := PanelContainer.new()
	disp_pc.add_theme_stylebox_override("panel", card_st)
	disp_pc.custom_minimum_size = Vector2(780, 0)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 10)
	disp_pc.add_child(dv)
	var dh := _label("画面显示与战斗辅助", 20, Color("#ffd866"))
	dh.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	dv.add_child(dh)

	# 显示模式（桌面版直接切换；网页版灰置提示）
	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 10)
	var dlb := _label("显示模式", 18, Color("#f3ead2"))
	dlb.custom_minimum_size = Vector2(110, 0)
	dlb.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	drow.add_child(dlb)
	var cur_dm := str(Settings.get_val("display_mode"))
	for dm in [["windowed", "窗口化"], ["borderless", "无边框全屏"], ["fullscreen", "独占全屏"]]:
		var dk: String = dm[0]
		var db := _button(str(dm[1]), Vector2(138, 36), 16)
		db.toggle_mode = true
		db.button_pressed = (cur_dm == dk)
		db.disabled = not Settings.is_desktop()
		db.pressed.connect(func():
			Settings.set_val("display_mode", dk)
			show_settings())
		drow.add_child(db)
	var vs_on := bool(Settings.get_val("vsync"))
	var vsb := _button("垂直同步：%s" % ("开" if vs_on else "关"), Vector2(150, 36), 16)
	vsb.disabled = not Settings.is_desktop()
	vsb.pressed.connect(func():
		Settings.set_val("vsync", not vs_on)
		show_settings())
	drow.add_child(vsb)
	dv.add_child(drow)
	if not Settings.is_desktop():
		var wnote := _label("（网页版请使用浏览器全屏；Steam 桌面版自动启用窗口 / 无边框 / 垂直同步切换）", 13, Color("#9a927c"))
		wnote.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		dv.add_child(wnote)

	# 屏幕震动 + 伤害数字
	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 10)
	var qlb := _label("屏幕震动", 18, Color("#f3ead2"))
	qlb.custom_minimum_size = Vector2(110, 0)
	qlb.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	qrow.add_child(qlb)
	var cur_sh := Settings.shake_scale()
	for sh in [[0.0, "关闭"], [0.4, "微弱"], [1.0, "正常"]]:
		var sv: float = sh[0]
		var sb := _button(str(sh[1]), Vector2(96, 36), 16)
		sb.toggle_mode = true
		sb.button_pressed = absf(cur_sh - sv) < 0.05
		sb.pressed.connect(func():
			Settings.set_val("shake_scale", sv)
			show_settings())
		qrow.add_child(sb)
	var dn_on := Settings.show_dmg_nums()
	var dnb := _button("伤害飘字：%s" % ("开启" if dn_on else "关闭"), Vector2(160, 36), 15)
	dnb.pressed.connect(func():
		Settings.set_val("show_dmg_nums", not dn_on)
		show_settings())
	qrow.add_child(dnb)
	var hs_on := Settings.hitstop_enabled()
	var hsb := _button("打击顿帧：%s" % ("开启" if hs_on else "关闭"), Vector2(146, 36), 14)
	hsb.pressed.connect(func():
		Settings.set_val("hitstop", not hs_on)
		show_settings())
	qrow.add_child(hsb)
	var uc_m := Settings.ult_cutin_mode()
	var uc_lbl: String = ["关闭", "极速(0.3s)", "完整(1.6s)"][uc_m]
	var ucb := _button("奥义特写：%s" % uc_lbl, Vector2(146, 36), 14)
	ucb.pressed.connect(func():
		Settings.set_val("ult_cutin", (uc_m + 1) % 3)
		show_settings())
	qrow.add_child(ucb)
	dv.add_child(qrow)
	box.add_child(disp_pc)

	# 3. 手柄 / Steam Deck 键位一览
	var gpc := PanelContainer.new()
	gpc.add_theme_stylebox_override("panel", card_st)
	gpc.custom_minimum_size = Vector2(780, 0)
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 4)
	gpc.add_child(gv)
	var gh := _label("手柄 / Steam Deck 操控映射（即插即用）", 18, Color("#ffd866"))
	gh.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	gv.add_child(gh)
	var gl := _label("左摇杆 / 十字键：移动　·　A：交谈/确认　·　B：轻功冲刺/返回　·　X：真气爆发\nY：打开角色状态 [C]　·　RB：饮用药葫芦 [Q]　·　LB：展开信息栏 / 重抽卡　·　Start：暂停", 14, Color("#dfd6be"))
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	gv.add_child(gl)
	box.add_child(gpc)

	var back := _button("完成并返回  [Esc]", Vector2(210, 44), 18)
	back.pressed.connect(func(): modal_closed.emit())
	var brow := _center_row()
	brow.add_child(back)
	box.add_child(brow)
	settings_panel.visible = true


## 村子里的提示：顶部水墨匾额 / 左上可点侠客名帖 + 主线指引 / 右上快捷直达 / 底部操作条
func show_town_hud(on: bool) -> void:
	if town_layer == null:
		town_layer = Control.new()
		town_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		town_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(town_layer)

		# 1. 顶部居中水墨金边匾额
		var tpl := PanelContainer.new()
		tpl.name = "TitlePlaque"
		tpl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tst := StyleBoxFlat.new()
		tst.bg_color = Color(0.08, 0.06, 0.05, 0.84)
		tst.border_color = Color(0.84, 0.66, 0.22, 0.88)
		tst.set_border_width_all(2)
		tst.set_corner_radius_all(8)
		tst.content_margin_left = 24
		tst.content_margin_right = 24
		tst.content_margin_top = 4
		tst.content_margin_bottom = 4
		tpl.add_theme_stylebox_override("panel", tst)
		tpl.position = Vector2(530, 10)
		tpl.custom_minimum_size = Vector2(220, 44)
		var tlbl := _label("〔 %s 〕" % str(Data.town["name"]), 26, Color("#ffe8a3"))
		tlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tpl.add_child(tlbl)
		town_layer.add_child(tpl)

		# 2. 左上角：可点击「侠客名帖卡」（点击或按 C 直接打开角色状态中心）
		var hcard := PanelContainer.new()
		hcard.name = "HeroCard"
		var hst := StyleBoxFlat.new()
		hst.bg_color = Color(0.08, 0.06, 0.05, 0.86)
		hst.border_color = Color(0.84, 0.66, 0.22, 0.88)
		hst.set_border_width_all(2)
		hst.set_corner_radius_all(8)
		hst.content_margin_left = 10
		hst.content_margin_right = 12
		hst.content_margin_top = 8
		hst.content_margin_bottom = 8
		hcard.add_theme_stylebox_override("panel", hst)
		hcard.position = Vector2(16, 12)
		hcard.custom_minimum_size = Vector2(360, 68)
		hcard.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hcard.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				town_quick_action.emit("char"))
		var hrow := HBoxContainer.new()
		hrow.name = "HR"
		hrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hrow.add_theme_constant_override("separation", 10)
		var hicon := TextureRect.new()
		hicon.name = "Icon"
		hicon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hicon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hicon.custom_minimum_size = Vector2(48, 52)
		hicon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hrow.add_child(hicon)
		var hcol := VBoxContainer.new()
		hcol.name = "HC"
		hcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hcol.add_theme_constant_override("separation", 2)
		hcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var hname := _label("", 17, Color("#ffe8a3"))
		hname.name = "Name"
		hname.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		hname.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hcol.add_child(hname)
		var hsub := _label("", 14, Color("#dfd6be"))
		hsub.name = "Sub"
		hsub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		hsub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hcol.add_child(hsub)
		var hbadge := _label("", 13, Color("#7ee898"))
		hbadge.name = "Badge"
		hbadge.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		hbadge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hcol.add_child(hbadge)
		hrow.add_child(hcol)
		hcard.add_child(hrow)
		town_layer.add_child(hcard)

		# 3. 主线目标指引卡（紧接侠客名帖下方）
		var qbox := PanelContainer.new()
		qbox.name = "QuestBox"
		qbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var qst := StyleBoxFlat.new()
		qst.bg_color = Color(0.08, 0.06, 0.05, 0.78)
		qst.border_color = Color(0.84, 0.66, 0.22, 0.85)
		qst.border_width_left = 4
		qst.border_width_top = 1
		qst.border_width_right = 1
		qst.border_width_bottom = 1
		qst.set_corner_radius_all(5)
		qst.content_margin_left = 10
		qst.content_margin_right = 12
		qst.content_margin_top = 5
		qst.content_margin_bottom = 5
		qbox.add_theme_stylebox_override("panel", qst)
		qbox.position = Vector2(16, 92)
		var qv := VBoxContainer.new()
		qv.name = "QV"
		qv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		qv.add_theme_constant_override("separation", 2)
		var qstep := _label("", 13, Color("#ffd866"))
		qstep.name = "Step"
		qstep.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		qstep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		qv.add_child(qstep)
		var qtxt := Label.new()
		qtxt.name = "Text"
		qtxt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		qtxt.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		qtxt.custom_minimum_size = Vector2(336, 0)
		qtxt.add_theme_font_size_override("font_size", 14)
		qtxt.add_theme_color_override("font_color", Color("#f5edd8"))
		qv.add_child(qtxt)
		qbox.add_child(qv)
		town_layer.add_child(qbox)

		# 4. 右上角：紧凑「小村快捷直达栏」
		var qbar := PanelContainer.new()
		qbar.name = "QuickBar"
		var qbst := StyleBoxFlat.new()
		qbst.bg_color = Color(0.08, 0.06, 0.05, 0.82)
		qbst.border_color = Color(0.79, 0.64, 0.22, 0.72)
		qbst.set_border_width_all(1)
		qbst.set_corner_radius_all(7)
		qbst.set_content_margin_all(6)
		qbar.add_theme_stylebox_override("panel", qbst)
		qbar.position = Vector2(822, 12)
		var qrow := HBoxContainer.new()
		qrow.name = "Row"
		qrow.add_theme_constant_override("separation", 6)
		for sp in [["char", "角色[C]"], ["depart", "出征"], ["smith", "铁匠"], ["alchemy", "药铺"], ["guide", "手札"], ["menu", "菜单"]]:
			var act: String = sp[0]
			var qb := _button(str(sp[1]), Vector2(68, 34), 14)
			qb.name = "Btn_" + act
			qb.pressed.connect(func(): town_quick_action.emit(act))
			qrow.add_child(qb)
		qbar.add_child(qrow)
		town_layer.add_child(qbar)

		# 5. 底部柔光操作条
		var hpill := PanelContainer.new()
		hpill.name = "HintPill"
		hpill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var hpst := StyleBoxFlat.new()
		hpst.bg_color = Color(0.06, 0.05, 0.04, 0.72)
		hpst.border_color = Color(0.79, 0.64, 0.22, 0.45)
		hpst.set_border_width_all(1)
		hpst.set_corner_radius_all(5)
		hpst.content_margin_left = 12
		hpst.content_margin_right = 12
		hpst.content_margin_top = 4
		hpst.content_margin_bottom = 4
		hpill.add_theme_stylebox_override("panel", hpst)
		hpill.position = Vector2(16, 678)
		var hint := _label("", 15, Color("#f3ead2"))
		hint.name = "Hint"
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hpill.add_child(hint)
		town_layer.add_child(hpill)

	(town_layer.get_node("HintPill/Hint") as Label).text = "左半屏拖动移动 · 靠近 NPC 点「交谈」 · 点左上名帖看角色状态" if touch_mode else "WASD 移动 · E 交谈 · C 角色状态（属性/天赋/装备） · Esc 菜单"
	var sc_id := Save.school() if Save.school() != "" else "fist"
	var lv := int(Meta.progress(Save.meta_exp())["level"])
	var free_a := maxi(0, Meta.points_total(lv) - Meta.points_used(Save.meta_alloc()))
	var free_t := maxi(0, Talents.total_points(lv) - Talents.spent(Save.meta_talents(), sc_id))
	var cname := Save.char_name() if Save.char_name() != "" else str(Data.schools.get(sc_id, {}).get("name", "少侠"))
	(town_layer.get_node("HeroCard/HR/Icon") as TextureRect).texture = _load_tex("res://assets/char_select/%s.png" % sc_id)
	(town_layer.get_node("HeroCard/HR/HC/Name") as Label).text = "%s　Lv%d" % [cname, lv]
	var sub_txt := "银两 %d　·　%s" % [Save.silver(), Story.honorific(sc_id, Save.is_cleared("taohua"))]
	if Net.logged_in():
		sub_txt += "　·　%s" % Net.nick
	(town_layer.get_node("HeroCard/HR/HC/Sub") as Label).text = sub_txt
	var b_lbl := town_layer.get_node("HeroCard/HR/HC/Badge") as Label
	if free_a + free_t > 0:
		b_lbl.text = "● 有 %d 属性点 / %d 天赋点可用（点此或按 C 打开）" % [free_a, free_t]
		b_lbl.add_theme_color_override("font_color", Color("#7ee898"))
	else:
		b_lbl.text = "点击或按 [C] 打开角色状态 / 天赋 / 装备"
		b_lbl.add_theme_color_override("font_color", Color("#c8ba98"))
	(town_layer.get_node("QuickBar/Row/Btn_smith") as Button).disabled = not Save.is_smith_rescued()
	var q := Story.current_quest(Save.is_smith_rescued(), Save.story_flag("smith_thanked"), Save.is_cleared("black_wind"), Save.is_cleared("guangming"), Save.is_cleared("taohua"), Save.is_cleared("tongren"), Save.is_cleared("yanmen"), Save.is_cleared("huashan"))
	(town_layer.get_node("QuestBox/QV/Step") as Label).text = "◆ " + str(q["step"])
	(town_layer.get_node("QuestBox/QV/Text") as Label).text = str(q["text"])
	town_layer.visible = on


func _stats_pill(k: String, v: String, vcol: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.14, 0.11, 0.09, 0.92)
	st.border_color = Color(0.75, 0.60, 0.22, 0.45)
	st.set_border_width_all(1)
	st.set_corner_radius_all(5)
	st.set_content_margin_all(5)
	pc.add_theme_stylebox_override("panel", st)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 1)
	var lk := Label.new()
	lk.text = k
	lk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lk.add_theme_font_size_override("font_size", 11)
	lk.add_theme_color_override("font_color", Color("#b8aa8c"))
	var lv := Label.new()
	lv.text = v
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_theme_font_size_override("font_size", 14)
	lv.add_theme_color_override("font_color", vcol)
	vb.add_child(lk)
	vb.add_child(lv)
	pc.add_child(vb)
	return pc


## 不是招式的伤害来源（机关、友军、传说词条等）在结算 / 暂停页伤害构成里显示的名字。新加伤害来源时在这里登记
const DAMAGE_SOURCE_NAMES := {
	"bleed": "流血/血爆",
	"poju": "破境余波",
	"qinggong": "轻功冲撞",
	"thorns": "反震",
	"reflect": "护盾反弹",
	"qihai": "气海翻涌",
	"rudin": "入定归元",
	"brazier": "火盆（机关）",
	"tongren_chain": "银链爆裂",
	"ally_array": "友军·飞针",
	"ally_tank": "友军·铁骑",
	"ally_support": "友军·支援",
	"ally_exec": "友军·斩首",
	"u_fist1": "词条·金刚震脉",
	"u_blood": "词条·沉海血浪",
	"u_ring": "词条·追云枪气",
	"u_thunder": "词条·引雷",
	"u_burn": "词条·焚岳灼烧",
}
## 自悟奥义的短名（伤害构成的名字栏放不下全称）
const ULT_SHORT_NAMES := {"fist": "震岳无极", "blade": "血月斩天", "spear": "龙啸千军", "sword": "千锋齐啸"}


## 伤害来源的中文名：招式用招式名；奥义按职业、是否已自悟；没登记的一律归到「其他伤害」，不显示英文 id
static func damage_source_name(w: GameWorld, sid: String) -> String:
	if sid == "ult":
		if w.ult_unlocked() and ULT_SHORT_NAMES.has(w.school_id):
			return "奥义·" + str(ULT_SHORT_NAMES[w.school_id])
		return "真气爆发"
	if DAMAGE_SOURCE_NAMES.has(sid):
		return str(DAMAGE_SOURCE_NAMES[sid])
	return str(Data.skills.get(sid, {}).get("name", "其他伤害"))


## 伤害来源的图标：招式用招式图标，轻功冲撞用当前轻功的图标，其余（机关 / 友军 / 词条等）用通用图标
static func damage_source_icon(w: GameWorld, sid: String) -> Texture2D:
	var ic := Data.icon("qinggong", w.qinggong_id) if sid == "qinggong" else Data.icon("skills", sid)
	return ic if ic != null else _generic_damage_icon()


static var _generic_icon: Texture2D = null


## 通用伤害图标：描金菱形（代码画出来的，不用素材文件）
static func _generic_damage_icon() -> Texture2D:
	if _generic_icon == null:
		var img := Image.create_empty(48, 48, false, Image.FORMAT_RGBA8)
		for y in 48:
			for x in 48:
				var d := absf(float(x) - 23.5) + absf(float(y) - 23.5)
				if d <= 21.0:
					img.set_pixel(x, y, Color("#e8c468") if d > 16.0 or d < 6.0 else Color("#3a2a18"))
		_generic_icon = ImageTexture.create_from_image(img)
	return _generic_icon


func _populate_stats_chart(w: GameWorld) -> void:
	if stats_chart_panel == null:
		return
	for c in stats_chart_panel.get_children():
		c.queue_free()
	if w == null or (not w.visible and w.time <= 0.1):
		stats_chart_panel.visible = false
		return
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	root.custom_minimum_size = Vector2(650, 0)
	stats_chart_panel.add_child(root)

	# 统计伤害列表
	var rows: Array = []
	var tot := 0.0
	for k in w.skill_dmg:
		var v := float(w.skill_dmg[k])
		if v > 0.5:
			tot += v
			rows.append([str(k), v])
	rows.sort_custom(func(a, b): return float(a[1]) > float(b[1]))
	var dur := maxf(1.0, w.time)
	var dps := int(roundf(tot / dur))

	# 顶部属性 KPI 胶囊栏
	var kpi := HBoxContainer.new()
	kpi.alignment = BoxContainer.ALIGNMENT_CENTER
	kpi.add_theme_constant_override("separation", 6)
	kpi.add_child(_stats_pill("总伤害", _commas(int(tot)), Color("#f0c858")))
	kpi.add_child(_stats_pill("平均秒伤", "%s/s" % _commas(dps), Color("#6fd8e8")))
	var _fmt_curve_pct := func(k: String) -> String:
		var act := int(roundf(w.st(k) * 100.0))
		var raw := int(roundf(w.st_raw(k) * 100.0))
		return ("%d%%（堆%d%%）" % [act, raw]) if raw - act >= 2 else ("%d%%" % act)
	var _fmt_curve_f := func(k: String) -> String:
		var act := w.st(k)
		var raw := w.st_raw(k)
		return ("%.1f（堆%.1f）" % [act, raw]) if raw - act >= 0.4 else ("%.1f" % act)
	kpi.add_child(_stats_pill("攻击加成", "+" + _fmt_curve_pct.call("damage_pct"), Color("#f3ead2")))
	kpi.add_child(_stats_pill("暴击 / 爆伤", "%s ×%.2f" % [_fmt_curve_pct.call("crit_chance"), w.st("crit_mult")], Color("#ff9a68")))
	kpi.add_child(_stats_pill("破甲 / 冷却", "%s / -%s" % [_fmt_curve_pct.call("armor_pierce"), _fmt_curve_pct.call("cd_reduce")], Color("#b8e0a8")))
	kpi.add_child(_stats_pill("防御 / 格挡", "%s / %d%%" % [_fmt_curve_f.call("armor"), int(roundf(w.block_chance() * 100.0))], Color("#a8c8f0")))
	root.add_child(kpi)

	# 战局高光战报栏（最高单击 / 最高连斩 / 破罡次数 / 核心构筑）
	var hi := HBoxContainer.new()
	hi.alignment = BoxContainer.ALIGNMENT_CENTER
	hi.add_theme_constant_override("separation", 6)
	hi.add_child(_stats_pill("最高单击", _commas(int(roundf(w.max_hit_dmg))), Color("#ff7a5c")))
	hi.add_child(_stats_pill("最高连斩", "%d 斩" % w.max_kill_streak, Color("#ffd866")))
	hi.add_child(_stats_pill("打破罡气", "%d 次" % w.break_count, Color("#5ef0e0")))
	var xf_names: Array = []
	for xid in w.xinfa:
		xf_names.append(str(Data.xinfa.get(xid, {}).get("name", xid)))
	var b_str := str(Data.skills.get(w.starter_id, {}).get("name", w.starter_id))
	if not xf_names.is_empty():
		b_str += " · " + "/".join(xf_names)
	hi.add_child(_stats_pill("核心构筑", b_str, Color("#e8d49c")))
	root.add_child(hi)

	# 阴阳体质 / 心法合璧徽章
	if not w.synergies.is_empty():
		var srow := HBoxContainer.new()
		srow.alignment = BoxContainer.ALIGNMENT_CENTER
		srow.add_theme_constant_override("separation", 8)
		for sy in w.synergies:
			var is_h := bool(sy["harmony"])
			var badge := PanelContainer.new()
			var bst := StyleBoxFlat.new()
			bst.bg_color = Color(0.24, 0.17, 0.06, 0.92) if is_h else Color(0.09, 0.16, 0.20, 0.92)
			bst.border_color = Color("#e8c454") if is_h else Color("#6ec0d4")
			bst.set_border_width_all(1)
			bst.set_corner_radius_all(5)
			bst.set_content_margin_all(4)
			badge.add_theme_stylebox_override("panel", bst)
			var bl := Label.new()
			bl.text = "%s %s：%s" % ["★" if is_h else "◇", str(sy["name"]), str(sy["desc"])]
			bl.add_theme_font_size_override("font_size", 12)
			bl.add_theme_color_override("font_color", Color("#ffe288") if is_h else Color("#bfe8f4"))
			badge.add_child(bl)
			srow.add_child(badge)
		root.add_child(srow)

	# 招式伤害横向柱状图
	if tot > 0.0:
		var chdr := Label.new()
		chdr.text = "招式伤害构成（柱状图）"
		chdr.add_theme_font_size_override("font_size", 14)
		chdr.add_theme_color_override("font_color", Color("#e8c468"))
		root.add_child(chdr)
		var bar_colors := [
			Color("#e8b848"), Color("#e07840"), Color("#58c4a8"),
			Color("#64a4e0"), Color("#a67ce0"), Color("#d86c7c"),
		]
		var max_dmg: float = maxf(1.0, float(rows[0][1]))
		var bars_box := VBoxContainer.new()
		bars_box.add_theme_constant_override("separation", 5)
		for i in mini(6, rows.size()):
			var sid: String = rows[i][0]
			var dmg: float = rows[i][1]
			var pct := 100.0 * dmg / tot
			var sdps := int(roundf(dmg / dur))
			var nm := damage_source_name(w, sid)
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", 8)

			# 招式小图标
			var ic := damage_source_icon(w, sid)
			var tr := TextureRect.new()
			tr.custom_minimum_size = Vector2(24, 24)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			if ic != null:
				tr.texture = ic
			row.add_child(tr)

			# 招式名
			var nl := Label.new()
			nl.text = nm
			nl.custom_minimum_size = Vector2(114, 0)
			nl.clip_text = true
			nl.add_theme_font_size_override("font_size", 14)
			nl.add_theme_color_override("font_color", Color("#f3ead2"))
			row.add_child(nl)

			# 横向柱状条（底槽 + 彩色占比条 + 百分比）
			var track_w := 288.0
			var track := Control.new()
			track.custom_minimum_size = Vector2(track_w, 20)
			var bg := ColorRect.new()
			bg.color = Color(0.16, 0.13, 0.10, 0.95)
			bg.set_anchors_preset(Control.PRESET_FULL_RECT)
			track.add_child(bg)
			var fill_w := maxf(6.0, track_w * clampf(dmg / max_dmg, 0.0, 1.0))
			var fill := ColorRect.new()
			fill.color = bar_colors[i % bar_colors.size()]
			fill.position = Vector2(0, 1)
			fill.size = Vector2(fill_w, 18)
			track.add_child(fill)
			var shine := ColorRect.new()
			shine.color = Color(1.0, 1.0, 1.0, 0.22)
			shine.position = Vector2(0, 1)
			shine.size = Vector2(fill_w, 5)
			track.add_child(shine)
			var pl := Label.new()
			pl.text = "%.1f%%" % pct
			pl.position = Vector2(8, 0)
			pl.size = Vector2(track_w - 16, 20)
			pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			pl.add_theme_font_size_override("font_size", 12)
			pl.add_theme_color_override("font_color", Color("#ffffff"))
			pl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.9))
			pl.add_theme_constant_override("outline_size", 3)
			track.add_child(pl)
			row.add_child(track)

			# 数值与秒伤
			var vl := Label.new()
			vl.text = "%s  (%s/s)" % [_commas(int(dmg)), _commas(sdps)]
			vl.custom_minimum_size = Vector2(150, 0)
			vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			vl.add_theme_font_size_override("font_size", 13)
			vl.add_theme_color_override("font_color", Color("#e6dcc0"))
			row.add_child(vl)

			bars_box.add_child(row)
		root.add_child(bars_box)
	stats_chart_panel.visible = true


func show_pause() -> void:
	end_bg.visible = false
	overlay_dim.color = Color(0.05, 0.05, 0.08, 0.68 if (world != null and world.visible) else 0.92)
	overlay_title.text = "暂停"
	overlay_body.text = "点下方「继续」返回战斗" if touch_mode else "按 Esc 继续"
	_populate_stats_chart(world)
	pause_box.visible = true
	pause_main.visible = true
	pause_confirm.visible = false
	overlay.visible = true


func show_end(won: bool) -> void:
	var w := world
	overlay_title.text = "天下第一！" if won else "江湖路远……"
	var fin_name := str(Data.enemies[str(w._timeline()["final"]["id"])]["name"]).split("·")[-1]
	var fin_lim := int(w._timeline()["final"].get("limit", 90))
	end_base = "%s\n存活 %s　等级 %d　击杀 %d　本局得分 %s" % [
		"击败%s，名动江湖。" % fin_name if won else ("%s趁乱逃走了……要在他现身后 %s 内击败他。" % [fin_name, _fmt_time(float(fin_lim))] if w.timeout_fail else "侠士请重新来过。"),
		_fmt_time(w.time), w.level, w.kills, _commas(Score.compute(w.run_summary()))]
	var dd: Dictionary = w.run_summary()["difficulty"]
	if int(dd["count"]) != 100 or int(dd["hp"]) != 100 or int(dd["speed"]) != 100:
		end_base += "\n难度：数量 %d%% · 血量 %d%% · 速度 %d%%" % [dd["count"], dd["hp"], dd["speed"]]
	_populate_stats_chart(w)
	end_locked = false
	end_box.visible = true
	end_continue_btn.disabled = false
	end_board_btn.visible = Net.configured()
	set_end_extra("")
	var art := _load_tex("res://assets/ui/screens/%s_%s.jpg" % ["victory" if won else "defeat", w.map_id])
	if art == null:
		art = _load_tex("res://assets/ui/screens/%s_%s.jpg" % ["victory" if won else "defeat", Save.school() if Save.school() != "" else "fist"])
	end_bg.texture = art
	end_bg.visible = art != null
	overlay_dim.color = Color(0.03, 0.03, 0.05, 0.42 if art != null else 0.62)
	overlay.visible = true


## 结算界面的补充行（成绩上传结果等）
var end_locked := false


## 成绩上传中：结算页不能离开（按键无效），上传结束才恢复
func set_end_locked(on: bool) -> void:
	end_locked = on
	if end_continue_btn != null:
		end_continue_btn.disabled = on
		end_board_btn.disabled = on
	set_end_extra(end_extra_cur)


var end_extra_cur := ""


func set_end_extra(extra: String) -> void:
	end_extra_cur = extra
	var tail := "成绩上传中，请稍候……（上传完成前无法离开）" if end_locked else (("点下面的按钮回小镇" if touch_mode else "按 Enter / R 回小镇") + (("" if touch_mode else "　·　按 B 查看排行榜") if Net.configured() else ""))
	overlay_body.text = end_base + ("\n" + extra if extra != "" else "") + "\n\n" + tail


func hide_overlay() -> void:
	if end_box != null:
		end_box.visible = false
	if stats_chart_panel != null:
		stats_chart_panel.visible = false
	overlay.visible = false
	end_bg.visible = false
	if pause_box:
		pause_box.visible = false


## 胜利收尾：屏幕中上方大字「XX 已破 / 论武胜」；几秒后下方出「结算」按钮
var _ep_layer: Control = null
var _ep_hint: Button = null


func show_epilogue(title: String) -> void:
	hide_epilogue()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ep_layer = root
	add_child(root)
	var big := _label(title, 72, Color("#ffe89c"))
	big.add_theme_font_override("font", Data.font_bold if Data.font_bold != null else ThemeDB.fallback_font)
	big.add_theme_color_override("font_outline_color", Color("#5c160e"))
	big.add_theme_constant_override("outline_size", 12)
	big.position = Vector2(0, 150)
	big.size = Vector2(1280, 100)
	big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(big)
	big.modulate.a = 0.0
	big.create_tween().tween_property(big, "modulate:a", 1.0, 0.5)
	_ep_hint = _button("点击 结算" if touch_mode else "按 确认 / 点击 结算", Vector2(300, 50), 21)
	_ep_hint.position = Vector2(690, 500) if touch_mode else Vector2(490, 590)     # 触屏：让开左半屏的摇杆区和右下的按钮
	_ep_hint.visible = false
	_ep_hint.pressed.connect(func() -> void: epilogue_skip_requested.emit())
	root.add_child(_ep_hint)


func show_epilogue_hint() -> void:
	if _ep_hint != null and is_instance_valid(_ep_hint):
		_ep_hint.visible = true


func hide_epilogue() -> void:
	if _ep_layer != null and is_instance_valid(_ep_layer):
		_ep_layer.queue_free()
	_ep_layer = null
	_ep_hint = null


func show_choices(choices: Array, title: String, rerolls: int = -1) -> void:
	choice_title.text = title
	choice_unlock_ms = Time.get_ticks_msec() + 380 if touch_mode else 0
	reroll_btn.visible = rerolls >= 0
	reroll_btn.disabled = rerolls == 0
	reroll_btn.text = ("另觅机缘（剩余 %d 次）" + ("" if touch_mode else "　[R]")) % rerolls if rerolls > 0 else "另觅机缘（已用尽）"
	for i in choice_buttons.size():
		var b := choice_buttons[i]
		if i < choices.size():
			var c: Dictionary = choices[i]
			var card: Dictionary = choice_cards[i]
			var hint := ""
			if ["new_skill", "up_skill", "enhance"].has(str(c.get("kind", ""))):       # 天赋树里有强化这个招式的节点（已点的）就在卡上提示
				hint = Talents.skill_hint(Save.school(), Save.meta_talents(), str(c.get("id", "")))
			var col := Color(str(c["color"])) if c.has("color") else Color("#c9a566")
			var title_col := col if c.has("color") else Color("#f7eed8")
			var badge_lbl: Label = card["badge"]
			badge_lbl.text = "【%s】" % str(c["tag"])
			badge_lbl.add_theme_color_override("font_color", col)
			var tex := _choice_icon(c)
			var icon_wrap: Control = card["icon_wrap"]
			var icon_tr: TextureRect = card["icon"]
			icon_tr.texture = tex
			icon_wrap.visible = tex != null
			var icon_frame: PanelContainer = card["icon_frame"]
			var isb := StyleBoxFlat.new()
			isb.bg_color = Color(0.08, 0.07, 0.06, 0.92)
			isb.border_color = col
			isb.set_border_width_all(2)
			isb.set_corner_radius_all(6)
			isb.set_content_margin_all(5)
			icon_frame.add_theme_stylebox_override("panel", isb)
			var ttl: Label = card["title"]
			ttl.text = str(c["title"])
			ttl.add_theme_color_override("font_color", title_col)
			var sep: ColorRect = card["sep"]
			sep.color = Color(col.r, col.g, col.b, 0.5)
			var desc_rt: RichTextLabel = card["desc"]
			desc_rt.text = _format_card_desc(c, col)
			var hint_lbl: Label = card["hint"]
			if hint != "":
				hint_lbl.text = "◆ 天赋：%s" % hint
				hint_lbl.visible = true
			else:
				hint_lbl.visible = false
			var syn_row: HFlowContainer = card["syn_row"]
			_fill_card_synergies(syn_row, c)
			var foot_lbl: Label = card["foot"]
			foot_lbl.text = "点此选取" if touch_mode else ("按 [%d] 选取" % (i + 1))
			b.add_theme_stylebox_override("normal", _choice_style(col, false))
			b.add_theme_stylebox_override("hover", _choice_style(col, true))
			b.add_theme_stylebox_override("pressed", _choice_style(col, true))
			b.visible = true
		else:
			b.visible = false
	levelup_panel.visible = true


func _fill_card_synergies(row: HFlowContainer, c: Dictionary) -> void:
	for ch in row.get_children():
		ch.queue_free()
	if world == null:
		row.visible = false
		return
	var kind := str(c.get("kind", ""))
	var cid := str(c.get("id", ""))
	var badges: Array = []              # [{ic, text, gold}]
	if kind in ["new_skill", "up_skill", "enhance"] and Data.skills.has(cid):
		var stags: Array = Data.skills[cid].get("tags", [])
		for xid in world.xinfa:
			var xd: Dictionary = Data.xinfa.get(xid, {})
			if (xd.get("link", {}) as Dictionary).has(cid):
				badges.append({"ic": Data.icon("xinfa", str(xid)), "text": "★同修·" + str(xd.get("name", xid)), "gold": true})
			else:
				var bonus: Dictionary = xd.get("bonus", {})
				for tg in stags:
					if bonus.has(tg):
						badges.append({"ic": Data.icon("xinfa", str(xid)), "text": "◇契合·" + str(xd.get("name", xid)), "gold": false})
						break
	elif kind in ["new_xinfa", "up_xinfa"] and Data.xinfa.has(cid):
		var xd: Dictionary = Data.xinfa[cid]
		for ox in world.xinfa:
			if str(ox) != cid:
				var h := Data.harmony_of(str(ox), cid)
				if not h.is_empty():
					badges.append({"ic": Data.icon("xinfa", str(ox)), "text": "★合璧·" + str(h["name"]), "gold": true})
		var lk: Dictionary = xd.get("link", {})
		for sid in world.skills:
			if lk.has(sid):
				badges.append({"ic": Data.icon("skills", str(sid)), "text": "★同修·" + str(Data.skills[sid]["name"]), "gold": true})
	if badges.is_empty():
		row.visible = false
		return
	for i in mini(3, badges.size()):
		var bd: Dictionary = badges[i]
		var gold := bool(bd["gold"])
		var pc := PanelContainer.new()
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pst := StyleBoxFlat.new()
		pst.bg_color = Color(0.24, 0.17, 0.05, 0.92) if gold else Color(0.08, 0.16, 0.19, 0.90)
		pst.border_color = Color("#e8c454") if gold else Color("#6ec0d4")
		pst.set_border_width_all(1)
		pst.set_corner_radius_all(5)
		pst.set_content_margin_all(3)
		pc.add_theme_stylebox_override("panel", pst)
		var hb := HBoxContainer.new()
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 4)
		if bd["ic"] != null:
			var tr := TextureRect.new()
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.texture = bd["ic"]
			tr.custom_minimum_size = Vector2(20, 20)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hb.add_child(tr)
		var lb := Label.new()
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lb.text = str(bd["text"])
		lb.add_theme_font_size_override("font_size", 11)
		lb.add_theme_color_override("font_color", Color("#ffe48c") if gold else Color("#bfeaf5"))
		hb.add_child(lb)
		pc.add_child(hb)
		row.add_child(pc)
	row.visible = true


var _re_card_num: RegEx = null

func _esc_bb(s: String) -> String:
	return s.replace("[", "[lb]").replace("]", "[rb]")


func _hl_card_nums(s: String, num_hex: String = "#7ef0a8") -> String:
	if _re_card_num == null:
		_re_card_num = RegEx.new()
		_re_card_num.compile("([+−\\-×]\\d+(?:\\.\\d+)?%?(?:/秒|秒|点|层|次)?|\\d+(?:\\.\\d+)?%)")
	return _re_card_num.sub(s, "[color=%s]$1[/color]" % num_hex, true)


func _hl_card_mech(s: String) -> String:
	var out := _hl_card_nums(s, "#7ef0a8")
	for kw in ["必暴击", "无视防御", "破甲", "流血", "血爆", "破绽", "定身", "眩晕", "击退", "穿透", "折返", "连击", "护盾", "吸血", "格挡", "催动", "盈境", "觉醒", "真伤"]:
		out = out.replace(kw, "[color=#ffe07a]%s[/color]" % kw)
	return out


## 升级卡正文富文本排版：突出核心强化数值、机制关键词、分节标题与合璧提示
func _format_card_desc(c: Dictionary, col: Color) -> String:
	var kind := str(c.get("kind", ""))
	var raw := _esc_bb(str(c.get("desc", "")))
	var col_hex := "#" + col.lightened(0.2).to_html(false)
	match kind:
		"up_skill", "shi_up":
			var idx := raw.find("（")
			var main_part := raw.substr(0, idx).strip_edges() if idx > 0 else raw
			var prog_part := raw.substr(idx).strip_edges() if idx > 0 else ""
			var out := "\n[center][font_size=21][color=%s]%s[/color][/font_size][/center]" % [col_hex, _hl_card_nums(main_part, "#ffe27a")]
			if prog_part != "":
				out += "\n\n[center][font_size=13][color=#a89d86]%s[/color][/font_size][/center]" % prog_part
			return out
		"enhance", "shi_new":
			return "[font_size=16]%s[/font_size]" % _hl_card_mech(raw)
		"up_xinfa":
			var lines: Array[String] = []
			for ln in raw.split("\n"):
				var t := ln.strip_edges()
				if t == "":
					continue
				if t.begins_with("被动："):
					lines.append("[color=#f2c864]◆ 被动强化[/color]\n" + _hl_card_nums(t.substr(3), "#7ef0a8"))
				elif t.begins_with("机制："):
					lines.append("[color=#5fe8d0]◆ 标签机制[/color] " + _hl_card_nums(t.substr(3), "#7ef0a8"))
				elif t.begins_with("标签："):
					lines.append("[color=#6ee7d8]◆ 标签[/color] " + _hl_card_nums(t.substr(3), "#7ef0a8"))
				elif t.begins_with("同修·"):
					var ci := t.find("：")
					if ci > 0:
						lines.append("[color=#ffb85c]★ %s[/color]\n%s" % [t.substr(0, ci), _hl_card_nums(t.substr(ci + 1), "#ffe27a")])
					else:
						lines.append("[color=#ffb85c]★ %s[/color]" % t)
				elif t.begins_with("同修倍率"):
					lines.append("[color=#ffb85c]★[/color] " + _hl_card_nums(t, "#ffe27a"))
				elif t.begins_with("（"):
					lines.append("[font_size=13][color=#a89d86]%s[/color][/font_size]" % t)
				else:
					lines.append(_hl_card_nums(t, "#7ef0a8"))
			return "\n".join(lines)
		"new_skill":
			var lines_ns: Array[String] = []
			var bond_line := ""
			var base_ns := raw
			var bi := raw.find("\n★ ")
			if bi >= 0:
				base_ns = raw.substr(0, bi)
				bond_line = raw.substr(bi + 1).strip_edges()
			var ti := base_ns.rfind("【")
			var body := base_ns.substr(0, ti).strip_edges() if ti > 0 else base_ns
			var tags := base_ns.substr(ti).strip_edges() if ti > 0 else ""
			if tags != "":
				lines_ns.append("[center][font_size=14][color=#6ee7d8]%s[/color][/font_size][/center]" % tags)
			lines_ns.append("[font_size=16]%s[/font_size]" % _hl_card_mech(body))
			if bond_line != "":
				lines_ns.append("[color=#ff9e5e]%s[/color]" % bond_line)
			return "\n".join(lines_ns)
		"new_xinfa":
			var s := raw
			s = s.replace("被动：", "\n[color=#f2c864]◆ 被动：[/color]")
			s = s.replace("机制：", "\n[color=#5fe8d0]◆ 机制：[/color]")
			s = s.replace("同修：", "\n[color=#ffb85c]★ 同修：[/color]")
			s = s.replace("标签：", "\n[color=#6ee7d8]◆ 标签：[/color]")
			var lines2: Array[String] = []
			for ln in s.split("\n"):
				var t := ln.strip_edges()
				if t == "":
					continue
				if t.begins_with("◆ 你已有的同修招式："):
					lines2.append("[color=#7ef0a8]%s[/color]" % t)
				elif t.begins_with("▶ "):
					lines2.append("[color=#72d8ff]%s[/color]" % _hl_card_nums(t, "#ffe27a"))
				elif t.begins_with("★ 合璧"):
					lines2.append("[color=#ff9e5e]%s[/color]" % _hl_card_nums(t, "#ffe27a"))
				else:
					lines2.append(_hl_card_nums(t, "#7ef0a8"))
			return "[font_size=14]" + "\n".join(lines2) + "[/font_size]"
	return "[center][font_size=18]%s[/font_size][/center]" % _hl_card_mech(raw)


## 选卡上的图标：招式 / 心法 / 无迹九变剑的式；没有图标的（调息）返回 null
func _choice_icon(c: Dictionary) -> Texture2D:
	var id := str(c.get("id", ""))
	match str(c.get("kind", "")):
		"new_skill", "up_skill", "enhance":
			return Data.icon("skills", id)
		"new_xinfa", "up_xinfa":
			return Data.icon("xinfa", id)
		"shi_new", "shi_up":
			return Data.icon("shi", id)
	return null


func _choice_style(border: Color, hover: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.11, 0.09, 0.96) if not hover else Color(border.r * 0.25 + 0.1, border.g * 0.25 + 0.09, border.b * 0.25 + 0.08, 0.98)
	sb.border_color = border
	sb.set_border_width_all(4 if hover else 3)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func hide_choices() -> void:
	levelup_panel.visible = false


# ---------------------------------------------------------------------
# HUD 绘制
# ---------------------------------------------------------------------

func _fmt_time(t: float) -> String:
	return "%02d:%02d" % [int(t / 60.0), int(t) % 60]


func _bar(pos: Vector2, size: Vector2, ratio: float, color: Color, label: String) -> void:
	var font := ThemeDB.fallback_font
	canvas.draw_rect(Rect2(pos, size), Color(0.1, 0.1, 0.12, 0.55))
	canvas.draw_rect(Rect2(pos, Vector2(size.x * clampf(ratio, 0.0, 1.0), size.y)), color)
	canvas.draw_rect(Rect2(pos, size), Color(0, 0, 0, 0.8), false, 2.0)
	canvas.draw_string(font, pos + Vector2(8, size.y - 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)


const ICON := 44.0
## 技能图标底色：按第一个标签区分（占位；以后换成正式图标）
const TAG_COLORS := {
	"贯穿": "#3a5a7a", "远程": "#3a5a7a", "近战": "#9a3a2a", "连击": "#9a3a2a",
	"范围": "#6a4a8a", "控制": "#7a5a2a", "追踪": "#2a7f7a", "蓄力": "#8a6a1a",
	"多向": "#2a6a5a", "防御": "#4a5a6a",
}


## 技能图标：底色方块 + 楷体首字 + 右下角层数（1~11 显示数字，12 层换成「极」）。
func _draw_skill_icon(pos: Vector2, s: SkillBase, maxed: bool) -> void:
	var tag: String = str(s.tags()[0])
	var base := Color(str(TAG_COLORS.get(tag, "#4a4a4a")))
	var r := Rect2(pos, Vector2(ICON, ICON))
	var bold := Data.font_bold
	var tex := Data.icon("skills", s.id)
	if tex != null:
		# 正式图标：浅色底板 + 图标；12 层时金边
		canvas.draw_rect(r, Color(0.16, 0.14, 0.12, 0.85))
		canvas.draw_texture_rect(tex, r.grow(-1.0), false)
		canvas.draw_rect(r, GameWorld.GOLD if maxed else Color(0.05, 0.05, 0.08, 0.9), false, 3.0 if maxed else 2.0)
	else:
		canvas.draw_rect(r, base)
		canvas.draw_rect(Rect2(pos + Vector2(2, 2), Vector2(ICON - 4, ICON - 4)), Color(1, 1, 1, 0.10))
		canvas.draw_rect(r, GameWorld.GOLD if maxed else Color(0.05, 0.05, 0.08, 0.9), false, 3.0 if maxed else 2.0)
		var glyph := s.display_name().substr(0, 1)
		canvas.draw_string_outline(bold, pos + Vector2(0, 31), glyph, HORIZONTAL_ALIGNMENT_CENTER, ICON, 28, 3, Color(0, 0, 0, 0.55))
		canvas.draw_string(bold, pos + Vector2(0, 31), glyph, HORIZONTAL_ALIGNMENT_CENTER, ICON, 28, Color("#f3ead2"))
	_draw_cd_sweep(r, s.cd_frac(), s.cd_secs())
	if maxed:
		# 12 层：右下角的层数数字直接换成「极」（楷体粗体，金字黑边）
		var p := pos + Vector2(ICON - 24, ICON - 3)
		canvas.draw_string_outline(bold, p, "极", HORIZONTAL_ALIGNMENT_RIGHT, 22, 19, 5, Color("#3a1f10"))
		canvas.draw_string(bold, p, "极", HORIZONTAL_ALIGNMENT_RIGHT, 22, 19, Color("#f0c050"))
	else:
		canvas.draw_string(bold, pos + Vector2(ICON - 20, ICON - 3), str(s.level),
			HORIZONTAL_ALIGNMENT_RIGHT, 18, 12, Color("#f3ead2"))


func toggle_hud() -> void:
	hud_expanded = not hud_expanded
	var ui: Variant = Save.data.get("ui", {})
	if not ui is Dictionary:
		ui = {}
	(ui as Dictionary)["hud_expanded"] = hud_expanded
	Save.data["ui"] = ui
	Save.save_data()
	canvas.queue_redraw()


## 小地图：以主角为中心，显示 Boss / 精英 / 秘籍 / 还丹 / 海纳百川；超出范围的重要目标贴在边缘当指示
func _draw_minimap(pos: Vector2, size: float) -> void:
	var w := world
	var half := 900.0                           # 小地图覆盖的世界半径
	var k := size * 0.5 / half
	var center := pos + Vector2(size, size) * 0.5
	canvas.draw_rect(Rect2(pos, Vector2(size, size)), Color("#1c1812", 0.72))
	canvas.draw_rect(Rect2(pos, Vector2(size, size)), Color("#c9a227", 0.8), false, 2.0)
	if w.map_layout != null:                    # 疆界：界内涂亮一点、描边，一眼看出离边有多远
		var sq := PackedVector2Array([pos, pos + Vector2(size, 0), pos + Vector2(size, size), pos + Vector2(0, size)])
		var mp := PackedVector2Array()
		for bp in w.map_layout.poly:
			mp.append(center + (bp - w.player_pos) * k)
		for piece in Geometry2D.intersect_polygons(mp, sq):
			canvas.draw_colored_polygon(piece, Color("#4a3f2c", 0.9))
			var lp := PackedVector2Array(piece)
			lp.append(piece[0])
			canvas.draw_polyline(lp, Color("#c9a227", 0.55), 1.5)
	for i in 2:
		var r := size * 0.5 * (0.5 + 0.5 * i)
		canvas.draw_arc(center, r, 0.0, TAU, 32, Color(1, 1, 1, 0.08), 1.0)

	var edge := func(p: Vector2) -> Array:      # 世界坐标 → 小地图坐标；返回 [位置, 是否在范围外]
		var d: Vector2 = (p - w.player_pos) * k
		var lim := size * 0.5 - 5.0
		var out_of: bool = absf(d.x) > lim or absf(d.y) > lim
		if out_of:
			var m := maxf(absf(d.x), absf(d.y))
			d = d / m * lim
		return [center + d, out_of]

	for pl in w.pills:
		var r1: Array = edge.call(pl["pos"])
		if not r1[1]:
			canvas.draw_circle(r1[0], 2.5, Color("#c2452d") if pl["kind"] == "small" else Color("#e0a82e"))
	for c in w.chests:
		var r2: Array = edge.call(c)
		canvas.draw_rect(Rect2((r2[0] as Vector2) - Vector2(3, 3), Vector2(6, 6)), GameWorld.GOLD)
	for e in w.enemies:
		if e.alive and (e.is_boss or e.is_elite):
			var r3: Array = edge.call(e.pos)
			if e.is_boss:
				canvas.draw_circle(r3[0], 5.0, Color("#8a4ac8"))
				canvas.draw_arc(r3[0], 5.0, 0.0, TAU, 12, Color("#f3ead2"), 1.5)
			elif not r3[1]:
				canvas.draw_circle(r3[0], 3.0, Color("#e08030"))
	for it in w.absorb_items:
		var r4: Array = edge.call(it["pos"])
		var pulse := 0.6 + 0.4 * sin(w.time * 6.0)
		var p4: Vector2 = r4[0]
		canvas.draw_circle(p4, 7.0 * pulse + 2.0, Color("#b98cff", 0.35))
		canvas.draw_circle(p4, 3.5, Color("#4fe0d0"))
		canvas.draw_arc(p4, 6.0, 0.0, TAU, 12, Color("#b98cff"), 2.0)
	# 主角（白点 + 朝向）
	canvas.draw_circle(center, 3.5, Color("#f3ead2"))
	canvas.draw_line(center, center + w.facing * 9.0, Color("#f3ead2"), 2.0)
	if w.vacuum_t > 0.0:
		canvas.draw_string(ThemeDB.fallback_font, pos + Vector2(0, size + 14.0), "海纳百川 %.1fs" % w.vacuum_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#b98cff"))


func _plate(r: Rect2) -> void:
	canvas.draw_rect(r, Color("#e8dcc0", 0.82))
	canvas.draw_rect(r, Color("#3a2f1a", 0.55), false, 2.0)


## 扇形冷却转圈：深色阴影从 12 点钟方向开始，顺时针一点点转开；剩余秒数写在中间
func _draw_cd_sweep(r: Rect2, frac: float, secs: float) -> void:
	if frac <= 0.0:
		return
	var c := r.get_center()
	var big := r.size.x * 1.2
	var a0 := -PI * 0.5 + (1.0 - frac) * TAU        # 阴影剩下的部分：从这里转到一圈结束
	var pts := PackedVector2Array([c])
	var n := maxi(3, int(frac * 36.0))
	for i in n + 1:
		var ang := a0 + (-PI * 0.5 + TAU - a0) * float(i) / float(n)
		pts.append(c + Vector2.from_angle(ang) * big)
	var square := PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)])
	for poly in Geometry2D.intersect_polygons(pts, square):
		canvas.draw_colored_polygon(poly, Color(0, 0, 0, 0.62))
	# 转圈的前沿线：像时钟指针，让「转到哪了」更清楚
	var dir := Vector2.from_angle(a0)
	var edge := r.size.x * 0.5 / maxf(absf(dir.x), absf(dir.y))        # 指针只画到图标边缘
	canvas.draw_line(c, c + dir * edge, Color(1, 1, 1, 0.4), 1.0)
	if secs >= 0.3:
		var txt := "%.1f" % secs if secs < 10.0 else str(int(secs))
		var f := Data.font_bold
		canvas.draw_string_outline(f, r.position + Vector2(0, r.size.y * 0.5 + 6.0), txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, 4, Color(0, 0, 0, 0.9))
		canvas.draw_string(f, r.position + Vector2(0, r.size.y * 0.5 + 6.0), txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color("#f3ead2"))


func _draw_hud() -> void:
	if world == null or world.stats.is_empty():
		return
	var w := world
	var font := ThemeDB.fallback_font
	var vw := canvas.size.x
	var ink := Color("#1d2a35")

	# 经验条（顶部通栏）
	var exp_frac := clampf(float(w.exp_now) / float(maxi(1, w.exp_next)), 0.0, 1.0)
	canvas.draw_rect(Rect2(0, 0, vw, 18), Color(0.1, 0.08, 0.05, 0.55))
	canvas.draw_rect(Rect2(0, 0, vw * exp_frac, 18), GameWorld.GOLD)
	canvas.draw_rect(Rect2(0, 0, vw * exp_frac, 6), Color(1, 0.95, 0.7, 0.35))
	canvas.draw_rect(Rect2(0, 0, vw, 18), Color(0.2, 0.15, 0.05, 0.9), false, 1.0)
	canvas.draw_string(font, Vector2(0, 14), "Lv %d　经验 %d / %d　（%d%%）" % [w.level, w.exp_now, w.exp_next, int(exp_frac * 100.0)],
		HORIZONTAL_ALIGNMENT_CENTER, vw, 13, Color("#2a1d05"))

	# 职业专属状态栏（缩小 / 展示：武者 / 剑侠 / 剑侠·无迹九变 / 刀客 / 杨家将）
	var hud_key := "dugu" if (w.school_id == "sword" and w.skills.has("dugu")) else w.school_id
	var c_frame_h := 96.0
	var plate_h := 178.0 + 20.0 + w.skills.size() * (ICON + 12.0) + 8.0 + 20.0 + w.xinfa.size() * 24.0 + w.synergies.size() * 19.0 + 4.0 + 48.0 + _shi_extra_h()
	plate_h = maxf(plate_h, 430.0)
	var exp_dx := 0.0                  # 展开模式内容平移（让内容落在冠饰下面、边框里面）
	var exp_dy := 0.0
	var exp_w := 248.0
	var exp_h := plate_h
	if not hud_expanded:
		var c_tex := _load_tex("res://assets/ui/hud/hud_compact_%s.png" % hud_key)
		var c_rect := Rect2(8.0, 22.0, 282.0, 96.0)
		if c_tex != null:
			c_rect.size.y = 282.0 * float(c_tex.get_height()) / float(c_tex.get_width())
			c_frame_h = c_rect.size.y      # 按贴图原比例画，不再把五套不同高度的框压成同一个高度
			canvas.draw_texture_rect(c_tex, c_rect, false)
		else:
			_plate(c_rect)
	else:
		var e_tex := _load_tex("res://assets/ui/hud/hud_expanded_%s.png" % hud_key)
		var elay: Dictionary = HUD_EXPANDED.get(hud_key, HUD_EXPANDED["fist"])
		var ek := 296.0 / 580.0
		exp_dx = 6.0 + float(elay["l"]) * ek + 6.0 - 30.0
		exp_dy = 20.0 + float(elay["t"]) * ek + 10.0 - 68.0
		exp_w = 296.0 - 2.0 * float(elay["l"]) * ek - 12.0
		exp_h = plate_h + exp_dy + float(elay["b"]) * ek * 0.5
		var e_rect := Rect2(6.0, 20.0, 296.0, exp_h)
		if e_tex != null:
			var th := float(e_tex.get_height())
			var tt := float(elay["t"])
			var tb := float(elay["b"])
			canvas.draw_texture_rect_region(e_tex, Rect2(6.0, 20.0, 296.0, tt * ek), Rect2(0.0, 0.0, 580.0, tt))
			canvas.draw_texture_rect_region(e_tex, Rect2(6.0, 20.0 + tt * ek, 296.0, exp_h - (tt + tb) * ek), Rect2(0.0, tt, 580.0, th - tt - tb))
			canvas.draw_texture_rect_region(e_tex, Rect2(6.0, 20.0 + exp_h - tb * ek, 296.0, tb * ek), Rect2(0.0, th - tb, 580.0, tb))
		else:
			_plate(e_rect)
	_plate(Rect2(vw * 0.5 - 70.0, 22, 140, 40))
	_plate(Rect2(vw - 176.0, 22, 170, 30))
	_plate(Rect2(6, canvas.size.y - 40.0, 700, 34))
	_draw_minimap(Vector2(vw - 176.0, 58.0), 164.0)
	var max_hp := w.st("max_hp")
	var max_n := w.st("max_neili")
	var realm := w.realm()
	var realm_col: Color = [Color("#6f86a8"), Color("#3aa6a0"), Color("#3fe0cf")][realm]
	var bold := Data.font_bold
	var realm_char: String = ["虚", "平", "盈"][realm]
	var realm_light: Color = [Color("#9bb8e8"), Color("#e8d4a2"), Color("#5ef0e0")][realm]
	if not hud_expanded:
		# 缩小模式：圆章里写等级与境界，血条 / 内力条按每套框的槽位摆（坐标取自贴图原图，见 HUD_COMPACT）
		var lay: Dictionary = HUD_COMPACT.get(hud_key, HUD_COMPACT["fist"])
		var ks := 282.0 / 540.0
		var corg := Vector2(8.0, 22.0)
		var cc: Vector3 = lay["c"]
		var ccen := corg + Vector2(cc.x, cc.y) * ks
		var crad := cc.z * ks
		canvas.draw_arc(ccen, crad - 2.0, 0.0, TAU, 32, Color(realm_light, 0.8), 2.0)
		var lvfs := 15 if crad >= 24.0 else 12
		canvas.draw_string(bold, ccen + Vector2(-crad, -3.0), "Lv%d" % w.level, HORIZONTAL_ALIGNMENT_CENTER, crad * 2.0, lvfs, Color("#ffe89c"))
		canvas.draw_string(bold, ccen + Vector2(-crad, float(lvfs) - 1.0), realm_char + ("定" if w.meditating() else ""), HORIZONTAL_ALIGNMENT_CENTER, crad * 2.0, lvfs, realm_light)
		var hr := _rs(lay["hp"], corg, ks)
		var mr := _rs(lay["mp"], corg, ks)
		_bar_in(hr, w.hp / max_hp, GameWorld.VERMILION, "气血 %d/%d%s" % [int(w.hp), int(max_hp), (" 盾%d" % int(w.shield)) if w.shield > 0.0 else ""])
		_bar_in(mr, w.neili / max_n, realm_col, "内力 %d/%d" % [int(w.neili), int(max_n)])
		for t in [Data.T("xu_below"), w.ying_at()]:
			canvas.draw_line(Vector2(mr.position.x + mr.size.x * float(t), mr.position.y), Vector2(mr.position.x + mr.size.x * float(t), mr.end.y), Color(1, 1, 1, 0.85), 1.4)
		var info := "攻+%d%%  防%.1f" % [int(w.st("damage_pct") * 100.0), w.st("armor")]
		if hud_key == "dugu":
			# 无迹九变专属：框上自带一排九颗星印，按层数逐颗点亮（9/18/27 破境变色）；攻防写在右侧两个小槽里
			var tot := w.shi_total()
			var stg := w.dugu_stage()
			var scol := Color("#ff4d6a") if stg >= 3 else (Color("#ffd866") if stg >= 2 else (Color("#70e8ff") if w.dugu_micro() else Color("#b8a888")))
			var gate_wait := w.dugu_gate_pending()          # 层数够了、还差破劫：金红呼吸光
			if gate_wait:
				scol = Color("#ffd866").lerp(Color("#ff4d6a"), 0.5 + 0.5 * sin(w.time * 5.0))
			for si in 9:
				var sp := corg + Vector2(165.0 + 26.55 * float(si), 107.5) * ks
				var lit := tot >= (si + 1) * 3
				canvas.draw_circle(sp, 4.2, Color(0.05, 0.04, 0.04, 0.92))
				canvas.draw_circle(sp, 3.0, scol if lit else Color(0.32, 0.28, 0.24, 0.65))
			var tp := corg + Vector2(392.0, 111.0) * ks
			canvas.draw_string(bold, tp, "%d/%d" % [tot, w.shi_th(3)], HORIZONTAL_ALIGNMENT_LEFT, 60.0, 11, scol)
			if gate_wait:       # 提示写在框下沿（和其他流派攻防文字同一行；右侧数字槽太窄放不下）
				var gp := Vector2(56.0, corg.y + c_frame_h + 11.0)
				canvas.draw_string_outline(bold, gp, "斩末将破境", HORIZONTAL_ALIGNMENT_LEFT, 120.0, 11, 3, Color(0, 0, 0, 0.85))
				canvas.draw_string(bold, gp, "斩末将破境", HORIZONTAL_ALIGNMENT_LEFT, 120.0, 11, scol)
			var sr1 := _rs(Rect2(356.0, 48.0, 138.0, 19.0), corg, ks)
			var sr2 := _rs(Rect2(356.0, 70.0, 138.0, 19.0), corg, ks)
			canvas.draw_string(font, sr1.position + Vector2(2.0, sr1.size.y - 1.0), "攻+%d%%" % int(w.st("damage_pct") * 100.0), HORIZONTAL_ALIGNMENT_CENTER, sr1.size.x, 11, Color("#dfd4ba"))
			canvas.draw_string(font, sr2.position + Vector2(2.0, sr2.size.y - 1.0), "防%.1f" % w.st("armor"), HORIZONTAL_ALIGNMENT_CENTER, sr2.size.x, 11, Color("#dfd4ba"))
		else:
			var ip := Vector2(56.0, corg.y + c_frame_h + 11.0)          # 框里没有放文字的地方：攻防写在框下沿
			canvas.draw_string_outline(font, ip, info, HORIZONTAL_ALIGNMENT_LEFT, 150.0, 11, 3, Color(0, 0, 0, 0.85))
			canvas.draw_string(font, ip, info, HORIZONTAL_ALIGNMENT_LEFT, 150.0, 11, Color("#e8dcc0"))
	else:
		# 展示模式：冠饰下面留空，内容整体平移进边框（exp_dx / exp_dy 由 HUD_EXPANDED 算出）
		canvas.draw_set_transform(Vector2(exp_dx, exp_dy), 0.0, Vector2.ONE)
		var ebw := exp_w - 40.0
		_bar(Vector2(30.0, 68.0), Vector2(ebw, 18.0), w.hp / max_hp, GameWorld.VERMILION, "气血 %d/%d" % [int(w.hp), int(max_hp)])
		_bar(Vector2(30.0, 92.0), Vector2(ebw, 18.0), w.neili / max_n, realm_col, "内力 %d/%d" % [int(w.neili), int(max_n)])
		for t in [Data.T("xu_below"), w.ying_at()]:
			canvas.draw_line(Vector2(30.0 + ebw * float(t), 92.0), Vector2(30.0 + ebw * float(t), 110.0), Color(1, 1, 1, 0.85), 1.8)
		canvas.draw_string(bold, Vector2(30.0 + ebw + 5.0, 107.0), realm_char, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, realm_light)
		if w.meditating():
			canvas.draw_string(bold, Vector2(30.0 + ebw + 24.0, 107.0), "定", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#ffd866"))
		if w.shield > 0.0:
			canvas.draw_string(font, Vector2(30.0 + ebw - 60.0, 82.0), "盾%d" % int(w.shield), HORIZONTAL_ALIGNMENT_RIGHT, 60.0, 13, Color("#8ce4ff"))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if w.school_id == "blade":                       # 刀魂条：屏幕下方居中，文字在条内；满了提示「霸刀破岳」
		var sfull := w.soul >= 100.0
		var bx := vw * 0.5 - 190.0
		var by2 := canvas.size.y - 72.0
		_plate(Rect2(bx - 8.0, by2 - 6.0, 396.0, 30.0))
		canvas.draw_rect(Rect2(bx, by2, 380, 18), Color(0.1, 0.1, 0.12, 0.6))
		canvas.draw_rect(Rect2(bx, by2, 380.0 * w.soul / 100.0, 18), Color("#ffd030") if sfull else Color("#e8923a"))
		canvas.draw_rect(Rect2(bx, by2, 380, 18), Color(0, 0, 0, 0.85), false, 2.0)
		canvas.draw_string(Data.font_bold if Data.font_bold != null else font, Vector2(bx, by2 + 14.0), "真·霸刀破岳！免耗·双倍回复 %.1fs" % w.tb_t if w.tb_t > 0.0 else ("霸刀 / 破岳！下一刀必暴击 ×2.5" if sfull else ("刀魂 %d / 100" % int(w.soul) + ("　破岳冷却 %ds" % int(ceilf(w.tb_cd)) if w.tb_cd > 0.0 else ""))), HORIZONTAL_ALIGNMENT_CENTER, 380, 14, Color("#3a1d05") if (sfull and w.tb_t <= 0.0) else Color.WHITE)
	if w.school_id == "spear":                       # 杨家将：枪势条 / 棍势条（学了哪路画哪条，两路都有就上下各一条）+ 格挡几率
		var bars: Array = []
		if w.has_route("spear"):
			bars.append(["枪势 %d / 100　（移动攒势）" % int(w.spear_qs) if w.spear_qs < 100.0 else "游龙突！下一枪向前冲出贯穿", w.spear_qs, Color("#dfe8f5"), Color("#ffd878")])
		if w.has_route("staff") or w.has_route("spear"):
			bars.append(["棍势 %d / 100　（近身命中 / 格挡攒势）" % int(w.spear_gs) if w.spear_gs < 100.0 else "横扫千军！下一击超大范围必暴击", w.spear_gs, Color("#c89a52"), Color("#ffd878")])
		var by3 := canvas.size.y - 72.0
		for bi in bars.size():
			var bar: Array = bars[bi]
			var yy := by3 - 30.0 * float(bi)
			var bxx := vw * 0.5 - 190.0
			var full: bool = float(bar[1]) >= 100.0
			_plate(Rect2(bxx - 8.0, yy - 6.0, 396.0, 30.0))
			canvas.draw_rect(Rect2(bxx, yy, 380, 18), Color(0.1, 0.1, 0.12, 0.6))
			canvas.draw_rect(Rect2(bxx, yy, 380.0 * float(bar[1]) / 100.0, 18), bar[3] if full else bar[2])
			canvas.draw_rect(Rect2(bxx, yy, 380, 18), Color(0, 0, 0, 0.85), false, 2.0)
			canvas.draw_string(Data.font_bold if Data.font_bold != null else font, Vector2(bxx, yy + 14.0), str(bar[0]), HORIZONTAL_ALIGNMENT_CENTER, 380, 14, Color("#2a1d05") if full else Color.WHITE)
		var cmb := ""
		if w.has_route("spear") and w.spear_combo >= 2:
			cmb = "　连击 %d" % w.spear_combo
		canvas.draw_string(font, Vector2(vw * 0.5 - 190.0, by3 - 30.0 * float(bars.size()) - 4.0), "格挡 %d%%%s%s" % [int(w.block_chance() * 100.0), cmb, "　盘龙守势 %.1fs" % w.panlong_t if w.panlong_t > 0.0 else ""], HORIZONTAL_ALIGNMENT_LEFT, 380, 14, Color("#bfe0f0"))
	if w.school_id == "fist":                        # 劲力条：屏幕下方居中，文字在条内；满 100 提示寸劲
		var qfull := w.fist_qi >= 100.0
		var qx := vw * 0.5 - 190.0
		var qy := canvas.size.y - 72.0
		_plate(Rect2(qx - 8.0, qy - 6.0, 396.0, 30.0))
		canvas.draw_rect(Rect2(qx, qy, 380, 18), Color(0.1, 0.1, 0.12, 0.6))
		canvas.draw_rect(Rect2(qx, qy, 380.0 * w.fist_qi / 100.0, 18), Color("#7ff5e0") if qfull else Color("#3fb8c8"))
		canvas.draw_rect(Rect2(qx, qy, 380, 18), Color(0, 0, 0, 0.85), false, 2.0)
		canvas.draw_string(Data.font_bold if Data.font_bold != null else font, Vector2(qx, qy + 14.0), "拳掌无敌！真伤 +%d%%　%.1fs" % [int(roundf((Data.T("fist_ult_true") + 0.05 * w.st("t_zhenshang")) * 100.0)), w.fist_ult_t] if w.fist_ult_t > 0.0 else ("寸劲已蓄满！下一击震爆" if qfull else "劲力 %d / 100" % int(w.fist_qi)), HORIZONTAL_ALIGNMENT_CENTER, 380, 14, Color("#063038") if (qfull and w.fist_ult_t <= 0.0) else Color.WHITE)
	# 随身药葫芦（玉雕葫芦圆章 + 药液余量 + 冷却扇面 + 口数珠 + 低血脉动 + 药效持续条）与出征丹徽章
	var gbd := Alchemy.brew_def(w.gourd_brew)
	var gcol := Color(str(gbd.get("color", "#6fe090")))
	var g_ready := w.gourd_charges > 0 and w.gourd_cd <= 0.0
	var g_low_hp := g_ready and (w.hp / maxf(1.0, w.st("max_hp"))) <= 0.45
	var gcx := 332.0
	var gcy := 54.0
	var gr := 26.0
	# 低血提醒光晕 / 就绪外环
	if g_low_hp:
		var lp := 0.5 + 0.5 * sin(w.time * 8.0)
		canvas.draw_circle(Vector2(gcx, gcy), gr + 5.0 + 3.0 * lp, Color(gcol, 0.22 + 0.22 * lp))
		canvas.draw_arc(Vector2(gcx, gcy), gr + 4.0 + 2.0 * lp, 0.0, TAU, 32, Color("#ffe066", 0.55 + 0.4 * lp), 2.2)
	elif g_ready:
		canvas.draw_circle(Vector2(gcx, gcy), gr + 3.0, Color(gcol, 0.14))
	# 圆章底盘（深漆底 + 按剩余口数填充的药液弧）
	canvas.draw_circle(Vector2(gcx, gcy), gr, Color(0.08, 0.07, 0.06, 0.90))
	var frac_c := clampf(float(w.gourd_charges) / maxf(1.0, float(w.gourd_max)), 0.0, 1.0)
	if frac_c > 0.0:
		canvas.draw_arc(Vector2(gcx, gcy), gr - 3.0, -PI * 0.5, -PI * 0.5 + TAU * frac_c, 28, Color(gcol, 0.45 if g_ready else 0.22), 5.0)
	# 葫芦图标
	var gtex := _load_tex("res://assets/pickups/gourd.png")
	if gtex != null:
		var itint := Color(1, 1, 1, 1.0) if g_ready else Color(0.55, 0.52, 0.48, 0.65)
		canvas.draw_texture_rect(gtex, Rect2(gcx - 19.0, gcy - 20.0, 38.0, 38.0), false, itint)
	else:
		canvas.draw_circle(Vector2(gcx, gcy), 10.0, Color(gcol, 0.8 if g_ready else 0.35))
	# 冷却遮罩扇面 + 居中倒计时
	if w.gourd_cd > 0.0:
		var cd_frac := clampf(w.gourd_cd / maxf(1.0, Alchemy.gourd_cd()), 0.0, 1.0)
		canvas.draw_circle(Vector2(gcx, gcy), gr - 1.0, Color(0.04, 0.04, 0.05, 0.58))
		canvas.draw_arc(Vector2(gcx, gcy), gr - 2.0, -PI * 0.5, -PI * 0.5 + TAU * cd_frac, 28, Color("#ffd866", 0.9), 3.0)
		canvas.draw_string(bold, Vector2(gcx - 22.0, gcy + 7.0), "%d" % int(ceilf(w.gourd_cd)), HORIZONTAL_ALIGNMENT_CENTER, 44.0, 20, Color("#fff2cc"))
	elif w.gourd_charges <= 0:
		canvas.draw_circle(Vector2(gcx, gcy), gr - 1.0, Color(0.04, 0.04, 0.05, 0.52))
		canvas.draw_string(font, Vector2(gcx - 18.0, gcy + 5.0), "空", HORIZONTAL_ALIGNMENT_CENTER, 36.0, 15, Color("#8a8272"))
	# 描金外框
	canvas.draw_arc(Vector2(gcx, gcy), gr, 0.0, TAU, 36, Color(gcol, 0.92) if g_ready else Color("#5a5244", 0.75), 2.2)
	# 底部口数珠（每口一颗发光药珠）
	var pip_n := maxi(1, w.gourd_max)
	var pip_gap := 12.0
	var pip_x0 := gcx - float(pip_n - 1) * pip_gap * 0.5
	for pi in pip_n:
		var px := pip_x0 + float(pi) * pip_gap
		var py := gcy + gr + 4.0
		var lit := pi < w.gourd_charges
		canvas.draw_circle(Vector2(px, py), 4.2, Color(0.06, 0.05, 0.04, 0.95))
		canvas.draw_circle(Vector2(px, py), 3.0, gcol if lit else Color(0.28, 0.25, 0.22, 0.8))
	# 左下按键徽章（[Q] 或手柄 [RB]）
	var ktxt := "RB" if Settings.gamepad_mode else "Q"
	var kr := Rect2(gcx - gr - 4.0, gcy + 8.0, 24.0, 18.0)
	canvas.draw_rect(kr, Color(0.10, 0.09, 0.07, 0.95))
	canvas.draw_rect(kr, Color("#e8c454", 0.9 if g_ready else 0.4), false, 1.4)
	canvas.draw_string(bold, Vector2(kr.position.x, kr.position.y + 14.0), ktxt, HORIZONTAL_ALIGNMENT_CENTER, kr.size.x, 12, Color("#fff2cc") if g_ready else Color("#8a8272"))
	# 右侧药名 + 生效中的药效倒计时条 + 出征丹药徽章
	var rx := gcx + gr + 12.0
	var b_rem := 0.0
	var b_max := 1.0
	var b_lbl := ""
	if w.gourd_hot_t > 0.0:
		b_rem = w.gourd_hot_t; b_max = 3.0; b_lbl = "回春 %.1fs" % b_rem
	elif w.gourd_emp_t > 0.0:
		b_rem = w.gourd_emp_t; b_max = 5.0; b_lbl = "聚气 %.1fs" % b_rem
	elif w.gourd_guard_t > 0.0:
		b_rem = w.gourd_guard_t; b_max = 6.0; b_lbl = "金钟 %.1fs" % b_rem
	elif w.gourd_fury_t > 0.0:
		b_rem = w.gourd_fury_t; b_max = 8.0; b_lbl = "狂暴 %.1fs" % b_rem
	if b_rem > 0.0:
		var bw2 := 104.0
		canvas.draw_rect(Rect2(rx, 20.0, bw2, 20.0), Color(0.08, 0.07, 0.06, 0.85))
		canvas.draw_rect(Rect2(rx + 2.0, 22.0, (bw2 - 4.0) * clampf(b_rem / b_max, 0.0, 1.0), 16.0), Color(gcol, 0.55))
		canvas.draw_rect(Rect2(rx, 20.0, bw2, 20.0), Color(gcol, 0.9), false, 1.3)
		canvas.draw_string(bold, Vector2(rx, 35.0), b_lbl, HORIZONTAL_ALIGNMENT_CENTER, bw2, 12, Color.WHITE)
	else:
		var sname := str(gbd.get("short", "葫芦"))
		canvas.draw_string(font, Vector2(rx, 35.0), "%s %d/%d" % [sname, w.gourd_charges, w.gourd_max], HORIZONTAL_ALIGNMENT_LEFT, 110.0, 13, gcol if g_ready else Color("#8a8272"))
	if w.active_pill != "":
		var p_used := w.pill_revive_used and float(w.pill_fx.get("revive_hp", 0.0)) > 0.0
		var ptxt := Alchemy.pill_name(w.active_pill) + ("（已触发）" if p_used else "")
		var pw := maxf(104.0, float(ptxt.length()) * 12.5 + 22.0)
		canvas.draw_rect(Rect2(rx, 46.0, pw, 22.0), Color(0.08, 0.07, 0.06, 0.82))
		canvas.draw_rect(Rect2(rx, 46.0, pw, 22.0), Color("#e8c454", 0.35 if p_used else 0.82), false, 1.2)
		canvas.draw_circle(Vector2(rx + 10.0, 57.0), 4.0, Color("#7a7262") if p_used else Color("#ffd866"))
		canvas.draw_string(font, Vector2(rx + 18.0, 61.0), ptxt, HORIZONTAL_ALIGNMENT_LEFT, pw - 22.0, 12, Color("#9a9280") if p_used else Color("#ffe288"))
	if hud_expanded:
		canvas.draw_set_transform(Vector2(exp_dx, exp_dy), 0.0, Vector2.ONE)
		var detail := ""
		match realm:
			GameWorld.Realm.YING: detail = "盈境：伤害 +%d%%，招式自动催动" % int(round((Data.T("ying_dmg") + w.st("ying_dmg") - 1.0) * 100.0))
			GameWorld.Realm.PING: detail = "平境：没有加成"
			GameWorld.Realm.XU: detail = "虚境：回气加快，不能催动"
		if w.meditating():
			detail += "　入定中"
		canvas.draw_string(font, Vector2(30, 152), detail, HORIZONTAL_ALIGNMENT_LEFT, exp_w, 12, Color("#7fe8d8"))
		canvas.draw_string(bold, Vector2(30, 132), "Lv %d" % w.level, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#ffe89c"))
		canvas.draw_string(font, Vector2(96, 132), "攻击 +%d%%　防御 %.1f" % [int(w.st("damage_pct") * 100.0), w.st("armor")],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#dfd4ba"))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 计时 / 击杀 / 动态连斩面板
	canvas.draw_string(font, Vector2(vw * 0.5 - 60, 40), _fmt_time(w.time), HORIZONTAL_ALIGNMENT_CENTER, 120, 32, ink)
	canvas.draw_string(font, Vector2(vw - 160, 36), "击杀 %d" % w.kills, HORIZONTAL_ALIGNMENT_RIGHT, 144, 20, ink)
	_draw_frenzy_edge(w)
	_draw_streak_panel(w, Vector2(vw - 176.0, 228.0), 164.0)
	# 武林奇遇屏幕边缘方向指引箭头
	if not w.qiyu.is_empty():
		var qpos: Vector2 = w.qiyu["pos"]
		var qdelta := qpos - w.player_pos
		var qdist := qdelta.length()
		if qdist > 280.0:
			var qcol: Color = w.qiyu["color"]
			var qdir := qdelta.normalized()
			var scr_c := Vector2(vw * 0.5, canvas.size.y * 0.5)
			var rx_lim := vw * 0.5 - 92.0
			var ry_lim := canvas.size.y * 0.5 - 84.0
			var s_edge := minf(rx_lim / maxf(0.001, absf(qdir.x)), ry_lim / maxf(0.001, absf(qdir.y)))
			var ap := scr_c + qdir * s_edge
			var perp := Vector2(-qdir.y, qdir.x)
			var tri := PackedVector2Array([ap + qdir * 16.0, ap - qdir * 8.0 + perp * 11.0, ap - qdir * 8.0 - perp * 11.0])
			canvas.draw_colored_polygon(tri, qcol)
			var qlbl := "%s %dm" % [str(w.qiyu["name"]), int(qdist / 12.0)]
			var qtw := maxf(108.0, float(qlbl.length()) * 11.0 + 14.0)
			var qbx := clampf(ap.x - qtw * 0.5, 16.0, vw - qtw - 16.0)
			var qby := clampf(ap.y + 18.0, 26.0, canvas.size.y - 34.0)
			canvas.draw_rect(Rect2(qbx, qby, qtw, 22.0), Color(0.06, 0.05, 0.05, 0.88))
			canvas.draw_rect(Rect2(qbx, qby, qtw, 22.0), Color(qcol, 0.9), false, 1.4)
			canvas.draw_string(bold, Vector2(qbx, qby + 15.0), qlbl, HORIZONTAL_ALIGNMENT_CENTER, qtw, 12, qcol)

	# Boss 血条
	var by := 84.0
	for b in w.bosses:
		if b.alive:
			var bw := 520.0
			_bar(Vector2(vw * 0.5 - bw * 0.5, by), Vector2(bw, 18), b.hp / b.max_hp, Color("#5a2a7a"), b.boss_name)
			# 罡气条：青色细条；被打破后显示「虚弱」倒计时
			if b.weak_t > 0.0:
				canvas.draw_rect(Rect2(vw * 0.5 - bw * 0.5, by + 19, bw * b.weak_t / Data.T("break_t"), 5), GameWorld.GOLD)
				canvas.draw_string(font, Vector2(vw * 0.5 + bw * 0.5 + 8, by + 15), "虚弱 受伤 ×%.1f" % Data.T("break_dmg"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, GameWorld.GOLD)
			elif b.guard > 0.0:
				canvas.draw_rect(Rect2(vw * 0.5 - bw * 0.5, by + 19, bw * b.guard / b.guard_max, 5), Color("#4fe0d0"))
				canvas.draw_string(font, Vector2(vw * 0.5 + bw * 0.5 + 8, by + 15), "罡气 减伤 %d%%　催动 ×3" % int(roundf((1.0 - Data.T("guard_reduce")) * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#1f6f6a"))
			if b.shield > 0.0:
				canvas.draw_rect(Rect2(vw * 0.5 - bw * 0.5, by, bw * b.shield / maxf(1.0, b.shield_max), 18), Color("#9ae8ff", 0.85))
				canvas.draw_string(font, Vector2(vw * 0.5 + bw * 0.5 + 8, by + 14), "护盾 %d%%" % int(100.0 * b.shield / maxf(1.0, b.shield_max)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#2a6a8a"))
			# Boss 异常状态徽章（流血层数 / 破绽 / 破防 / 定身 / 减速 / 中毒 / 灼烧）
			var tags: Array = []
			if b.bleed_stacks > 0 and b.bleed_t > 0.0:
				var ready_pop := b.bleed_stacks >= 3 and w.school_id == "blade"
				tags.append(["流血×%d%s" % [b.bleed_stacks, "·可爆" if ready_pop else ""], Color("#ff4a3a") if ready_pop else Color("#c94a3a")])
			if b.vuln_t > 0.0 and b.vuln > 0.0:
				tags.append(["破绽 +%d%%" % int(roundf(b.vuln * 100.0)), Color("#e8b84a")])
			if b.def_down_t > 0.0 and b.def_down > 0.0:
				tags.append(["破防 −%d%%" % int(roundf(b.def_down * 100.0)), Color("#c488ff")])
			if b.stun > 0.0:
				tags.append(["定身 %.1fs" % b.stun, Color("#6ee7ff")])
			if b.slow_t > 0.0 and b.slow_mult < 0.99:
				tags.append(["减速 %d%%" % int(roundf((1.0 - b.slow_mult) * 100.0)), Color("#6aaeff")])
			if b.poison_t > 0.0:
				tags.append(["中毒", Color("#64d67a")])
			if b.burn_t > 0.0:
				tags.append(["灼烧", Color("#ff8a3a")])
			if not tags.is_empty():
				var tx := vw * 0.5 - bw * 0.5
				var ty := by + 26.0
				for tg in tags:
					var lbl: String = tg[0]
					var col: Color = tg[1]
					var tw := maxf(54.0, float(lbl.length()) * 11.5 + 14.0)
					canvas.draw_rect(Rect2(tx, ty, tw, 18.0), Color(0.08, 0.07, 0.07, 0.88))
					canvas.draw_rect(Rect2(tx, ty, tw, 18.0), col, false, 1.5)
					canvas.draw_string(font, Vector2(tx, ty + 14.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, tw, 12, col.lightened(0.25))
					tx += tw + 6.0
				by += 22.0
			if b.is_final and w.boss_deadline > 0.0:
				var left := maxf(0.0, w.boss_deadline - w.time)
				var urgent := left < 15.0
				var secs := int(ceil(left))
				canvas.draw_string(font, Vector2(vw * 0.5 - 200.0, by + 40), "剩余 %d:%02d　超时则 %s 逃遁！" % [secs / 60, secs % 60, "大敌"], HORIZONTAL_ALIGNMENT_CENTER, 400, 22,
					Color("#ff4a3a") if (urgent and int(w.time * 4.0) % 2 == 0) else Color("#ffd24a"))
				by += 26.0
			by += 30.0

	if w.tr_on:
		var pnames := ["", "一阶·铜阵", "二阶·银阵", "三阶·金阵"]
		var pcol := Color("#e09848") if w.tr_phase == 1 else (Color("#9cd8ff") if w.tr_phase == 2 else Color("#ffd848"))
		var st_txt := ""
		if w.tr_shatter_t > 0.0:
			st_txt = "古钟破甲 %.1fs" % w.tr_shatter_t
		elif w.tr_bell_active:
			st_txt = "阵眼显现（踏入破阵）"
		else:
			st_txt = "阵眼冷却 %ds" % int(ceil(w.tr_bell_cd))
		var full := "%s　·　%s　·　禅意 %d/5" % [pnames[clampi(w.tr_phase, 1, 3)], st_txt, w.tr_stacks]
		var pw := 390.0
		var px := vw * 0.5 - pw * 0.5
		canvas.draw_rect(Rect2(px, by + 4.0, pw, 24.0), Color(0.08, 0.06, 0.05, 0.84))
		canvas.draw_rect(Rect2(px, by + 4.0, pw, 24.0), pcol, false, 1.5)
		canvas.draw_string(font, Vector2(px, by + 21.0), full, HORIZONTAL_ALIGNMENT_CENTER, pw, 14, Color("#fff2cc"))

	if w.dojo_mode:
		var m_lbl := "单木桩" if w.dojo_preset == "single" else ("重甲桩（40%甲）" if w.dojo_preset == "armor" else "五连群桩")
		var dw := 540.0
		var dx := vw * 0.5 - dw * 0.5
		canvas.draw_rect(Rect2(dx, 48.0, dw, 58.0), Color(0.08, 0.06, 0.05, 0.88))
		canvas.draw_rect(Rect2(dx, 48.0, dw, 58.0), Color("#d4aa3a"), false, 2.0)
		canvas.draw_string(font, Vector2(dx, 70.0), "演武场 · %s　|　5秒秒伤：%.0f /s　|　峰值：%.0f /s" % [m_lbl, w.dojo_dps, w.dojo_peak_dps], HORIZONTAL_ALIGNMENT_CENTER, dw, 16, Color("#ffe89c"))
		canvas.draw_string(font, Vector2(dx, 95.0), "[1]单桩 [2]重甲桩 [3]五连桩  ·  [U]升级凑招  ·  [R]重置统计  ·  [Esc]回竹溪村", HORIZONTAL_ALIGNMENT_CENTER, dw, 13, Color("#cfc6ae"))

	# 装备栏：技能 / 心法 / 轻功（Tab 展开 / 收起；缩小模式仅保留一行紧凑迷你徽章，不挡视线）
	if not hud_expanded:
		var strip_y := 122.0
		var cx := 14.0
		var mini_s := 28.0
		for s2: SkillBase in w.skills.values():
			var mr := Rect2(cx, strip_y, mini_s, mini_s)
			var stex := Data.icon("skills", s2.id)
			var maxed2 := s2.upgrades.size() >= Data.max_upgrades
			canvas.draw_rect(mr, Color(0.08, 0.07, 0.06, 0.88))
			if stex != null:
				canvas.draw_texture_rect(stex, mr.grow(-1.0), false)
			canvas.draw_rect(mr, GameWorld.GOLD if maxed2 else Color("#7a6a4a", 0.85), false, 2.0 if maxed2 else 1.3)
			_draw_cd_sweep(mr, s2.cd_frac(), s2.cd_secs())
			cx += mini_s + 4.0
		if not w.xinfa.is_empty():
			cx += 4.0
			for id in w.xinfa:
				var xr := Rect2(cx, strip_y + 2.0, 24.0, 24.0)
				var xt2 := Data.icon("xinfa", id)
				canvas.draw_rect(xr, Color(0.08, 0.07, 0.06, 0.88))
				if xt2 != null:
					canvas.draw_texture_rect(xt2, xr.grow(-1.0), false)
				canvas.draw_rect(xr, Color("#9a8658", 0.8), false, 1.2)
				canvas.draw_string(bold, Vector2(xr.position.x + 12.0, xr.position.y + 22.0), str(w.xinfa[id]), HORIZONTAL_ALIGNMENT_RIGHT, 11.0, 11, Color("#ffe89c"))
				cx += 28.0
		for sy2 in w.synergies:
			canvas.draw_string(bold, Vector2(cx, strip_y + 20.0), "★" if bool(sy2["harmony"]) else "◇", HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
				Color("#ffd866") if bool(sy2["harmony"]) else Color("#6ee8d8"))
			cx += 17.0
		# 右侧极简 [Tab] 展开提示丸
		var tab_txt := "详" if touch_mode else "[Tab]"
		var tw_tab := 36.0 if touch_mode else 44.0
		var tx_tab := maxf(cx + 2.0, 244.0)
		canvas.draw_rect(Rect2(tx_tab, strip_y + 4.0, tw_tab, 20.0), Color(0.08, 0.07, 0.06, 0.78))
		canvas.draw_rect(Rect2(tx_tab, strip_y + 4.0, tw_tab, 20.0), Color("#c9a227", 0.65), false, 1.0)
		canvas.draw_string(font, Vector2(tx_tab, strip_y + 18.0), tab_txt, HORIZONTAL_ALIGNMENT_CENTER, tw_tab, 11, Color("#e8d49c"))
	else:
		# 展示模式：古风长卷内部高对比浅色排版
		canvas.draw_set_transform(Vector2(exp_dx, exp_dy), 0.0, Vector2.ONE)
		var y := 174.0
		canvas.draw_string(font, Vector2(30, y), "招式 %d/%d" % [w.skills.size(), GameWorld.MAX_SKILLS],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#e8c468"))
		y += 18.0
		for s: SkillBase in w.skills.values():
			var maxed := s.upgrades.size() >= Data.max_upgrades
			var icon_pos := Vector2(30, y + 2.0)
			_draw_skill_icon(icon_pos, s, maxed)
			var star := " ★%d" % w.enhance_level if w.enhance_id == s.id else ""
			canvas.draw_string(font, icon_pos + Vector2(ICON + 8.0, 17.0), s.display_name(),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#f5eedc"))
			canvas.draw_string(font, icon_pos + Vector2(ICON + 8.0, 35.0), "Lv%s%s" % ["极" if maxed else str(s.level), star],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#ffd866") if star != "" else Color("#cfc6ae"))
			y += ICON + 12.0
		if w.skills.has("dugu"):
			canvas.draw_string(bold, Vector2(30, y + 10.0), "九变总层 %d · %s" % [w.shi_total(), _stage_name()],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#ff7a66"))
			y += 26.0
			for sid in w.shi:
				var sit := Data.icon("shi", str(sid))
				if sit != null:
					canvas.draw_texture_rect(sit, Rect2(32, y - 15, 20, 20), false)
				canvas.draw_string(font, Vector2(56 if sit != null else 34, y), "%s  Lv%d%s" % [w.shi_name(str(sid)), int(w.shi[sid]), (" +%d" % int(float(w.shi_bonus.get(sid, 0.0)))) if float(w.shi_bonus.get(sid, 0.0)) >= 1.0 else ""], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#f3ead2"))
				y += 22.0
		y += 8.0
		canvas.draw_string(font, Vector2(30, y), "心法 %d/%d" % [w.xinfa.size(), GameWorld.MAX_XINFA],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#e8c468"))
		y += 18.0
		for id in w.xinfa:
			var xt := Data.icon("xinfa", id)
			if xt != null:
				canvas.draw_texture_rect(xt, Rect2(28, y - 15, 22, 22), false)
			canvas.draw_string(font, Vector2(56 if xt != null else 30, y), "%s Lv%d" % [Data.xinfa[id]["name"], w.xinfa[id]],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#f5eedc"))
			y += 24.0 if xt != null else 20.0
		for sy in w.synergies:
			canvas.draw_string(font, Vector2(30, y), ("★ " if bool(sy["harmony"]) else "◇ ") + str(sy["name"]),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#ffd866") if bool(sy["harmony"]) else Color("#7fe8d8"))
			y += 19.0
		y += 6.0
		canvas.draw_string(font, Vector2(30, y), "轻功：%s" % w.qg["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#7fe8d8"))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var elay2: Dictionary = HUD_EXPANDED.get(hud_key, HUD_EXPANDED["fist"])
		canvas.draw_string(font, Vector2(6.0 + float(elay2["l"]) * 296.0 / 580.0, 20.0 + exp_h - float(elay2["b"]) * 296.0 / 580.0 - 4.0), ("点「详」收起" if touch_mode else "[Tab] 收起详情"), HORIZONTAL_ALIGNMENT_CENTER, exp_w + 12.0, 12, Color("#cfc6ae"))

	# 操作提示 + 轻功次数
	var charges := int(w.qg.get("charges", 1))
	var hint := "轻功 " if touch_mode else "轻功 [空格] "
	canvas.draw_string(font, Vector2(16, canvas.size.y - 16), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#444444"))
	for i in charges:
		var c := Vector2(112 + i * 20, canvas.size.y - 22)
		canvas.draw_circle(c, 7.0, Color("#3aa6a0") if i < w.dash_charges else Color(0.3, 0.3, 0.3, 0.4))
	var ult_lbl := "奥义爆发" if w.ult_unlocked() else "真气爆发"
	var burst_txt := ("%s　剩余 %d / %d 次" if touch_mode else "%s [E]　剩余 %d / %d 次") % [ult_lbl, w.burst_left(), w.burst_cap()]
	if w.school_id == "fist" and w.fist_ult_t > 0.0:
		burst_txt = "拳掌无敌　%.1f 秒（真伤 +%d%%，内力不恢复）　剩余 %d / %d 次" % [w.fist_ult_t, int(roundf((Data.T("fist_ult_true") + 0.05 * w.st("t_zhenshang")) * 100.0)), w.burst_left(), w.burst_cap()]
	elif w.burst_left() > 0:
		burst_txt += ("　（消耗全部内力，拳掌无敌 6 秒，天赋可延长）" if w.school_id == "fist" else "　（消耗全部内力，当前威力 %d%%）" % int(w.burst_power() * 100.0)) if w.can_burst() else "　（内力太少）"
	canvas.draw_string(font, Vector2(112 + charges * 20 + 12, canvas.size.y - 16), burst_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
		Color("#a0521d") if w.can_burst() else Color("#444444"))
	_draw_streak_banner(w, maxf(canvas.size.y * 0.27, by + 52.0))      # 排在 Boss 血条下面，不挡血条


## 敌人狂暴时屏幕四边泛红光
func _draw_frenzy_edge(w: GameWorld) -> void:
	var ft := w.streak_frenzy_tier()
	if ft <= 0:
		return
	var pulse := 0.5 + 0.5 * sin(w.time * 5.0)
	var sz := canvas.size
	for i in 6:
		var a := (0.11 - 0.017 * float(i)) * (0.7 + 0.3 * pulse)
		var d := 7.0 * float(i)
		var col := Color(0.92, 0.06, 0.10, a)
		canvas.draw_rect(Rect2(d, 18.0 + d, sz.x - d * 2.0, 7.0), col)
		canvas.draw_rect(Rect2(d, sz.y - d - 7.0, sz.x - d * 2.0, 7.0), col)
		canvas.draw_rect(Rect2(d, 25.0 + d, 7.0, sz.y - 32.0 - d * 2.0), col)
		canvas.draw_rect(Rect2(sz.x - d - 7.0, 25.0 + d, 7.0, sz.y - 32.0 - d * 2.0), col)


## 连斩面板要显示的文字行：[文字, 字号, 颜色, 进度条比例（<0 = 没有条）]
func streak_panel_rows(w: GameWorld) -> Array:
	var rows: Array = []
	var ft := w.streak_frenzy_tier()
	if w.kill_streak < 15 and ft <= 0:
		return rows
	var tier := w.kill_streak_tier
	var col := w.streak_color(tier)
	if w.kill_streak > 0:
		rows.append(["%d 连斩" % w.kill_streak, 19, col, clampf(w.kill_streak_t / maxf(0.1, w.streak_window()), 0.0, 1.0)])
		rows.append([w.streak_title(tier) if tier > 0 else "连斩中", 13, Color("#fff2cc"), -1.0])
		if tier < w.streak_tier_count():
			var lo := w.streak_need(tier) if tier > 0 else 0
			var hi := w.streak_need(tier + 1)
			rows.append(["距「%s」还差 %d" % [w.streak_title(tier + 1), hi - w.kill_streak], 12, Color("#cfc6ae"), clampf(float(w.kill_streak - lo) / maxf(1.0, float(hi - lo)), 0.0, 1.0)])
		else:
			rows.append(["已至最高档", 12, Color("#cfc6ae"), -1.0])
	var bonus := w.streak_stat_bonus()
	if bonus > 0.0:
		rows.append(["连击 暴击 爆伤 冷却 +%d%%" % roundi(bonus * 100.0), 11, Color("#ffd866"), -1.0])
	var need := w.streak_charge_need()
	if need > 0:
		var gap_left := float(w.streak_cfg()["charge_gap"]) - (w.time - w.streak_charge_at)
		var ctxt := "大招充能 %d / %d" % [w.streak_charge, need]
		if w.burst_left() >= w.burst_cap():
			ctxt = "大招已持满 %d / %d" % [w.burst_left(), w.burst_cap()]
		elif w.streak_charge >= need and gap_left > 0.0:
			ctxt = "充能已满　%d 秒后到手" % int(ceilf(gap_left))
		rows.append([ctxt, 12, Color("#7ff5e0"), clampf(float(w.streak_charge) / float(need), 0.0, 1.0)])
	if ft > 0:
		var lingering := w.streak_linger_t > 0.0 and w.streak_val(w.kill_streak_tier, "enemy_speed") <= 0.0
		var ftxt := "敌军余怒 %.1f 秒" % w.streak_linger_t if lingering else "敌军狂暴 +%d%%" % roundi(w.streak_frenzy("enemy_speed") * 100.0)
		rows.append([ftxt, 13, Color("#ff5a5a"), -1.0])
	return rows


func _draw_streak_panel(w: GameWorld, pos: Vector2, width: float) -> void:
	var rows := streak_panel_rows(w)
	if rows.is_empty():
		return
	var bold := Data.font_bold
	var col := w.streak_color(maxi(w.kill_streak_tier, w.streak_frenzy_tier()))
	var h := 8.0
	for row: Array in rows:
		h += float(row[1]) + 6.0 + (7.0 if float(row[3]) >= 0.0 else 0.0)
	var rect := Rect2(pos, Vector2(width, h))
	canvas.draw_rect(rect, Color(0.08, 0.06, 0.06, 0.86))
	if w.streak_frenzy_tier() > 0:
		canvas.draw_rect(rect.grow(2.0 + sin(w.time * 9.0)), Color(0.95, 0.12, 0.16, 0.55), false, 2.0)
	canvas.draw_rect(rect, Color(col, 0.90), false, 1.8)
	var y := pos.y + 4.0
	for row: Array in rows:
		var fs := int(row[1])
		y += float(fs) + 3.0
		canvas.draw_string(bold, Vector2(pos.x + 4.0, y), str(row[0]), HORIZONTAL_ALIGNMENT_CENTER, width - 8.0, fs, row[2])
		y += 3.0
		if float(row[3]) >= 0.0:
			canvas.draw_rect(Rect2(pos.x + 8.0, y + 1.0, width - 16.0, 4.0), Color(1, 1, 1, 0.14))
			canvas.draw_rect(Rect2(pos.x + 8.0, y + 1.0, (width - 16.0) * float(row[3]), 4.0), row[2])
			y += 7.0


## 进档 / 掉档 / 中断的大字：墨色横幅从中间拉开，大字砸下来，高档再扫过几道刀光
func _draw_streak_banner(w: GameWorld, cy: float) -> void:
	var b := w.streak_banner
	if b.is_empty() or w.over:             # 结束后世界不再走时间，大字会停在画面上
		return
	var t := float(b["t"])
	var life := float(b["life"])
	var big := bool(b["big"])
	var col: Color = b["color"]
	var fade := clampf((life - t) / 0.35, 0.0, 1.0)
	var open := ease(clampf(t / 0.18, 0.0, 1.0), 0.35)
	var cx := canvas.size.x * 0.5
	var half_w := (400.0 if big else 250.0) * open
	var half_h := 40.0 if big else 28.0
	var band := PackedVector2Array([
		Vector2(cx - half_w - 46.0, cy), Vector2(cx - half_w * 0.72, cy - half_h), Vector2(cx + half_w * 0.86, cy - half_h * 0.82),
		Vector2(cx + half_w + 46.0, cy), Vector2(cx + half_w * 0.72, cy + half_h), Vector2(cx - half_w * 0.86, cy + half_h * 0.82)])
	if half_w > 4.0:
		canvas.draw_colored_polygon(band, Color(0.05, 0.03, 0.04, 0.72 * fade))
		canvas.draw_line(band[1], band[2], Color(col, 0.95 * fade), 2.5)
		canvas.draw_line(band[5], band[4], Color(col, 0.95 * fade), 2.5)
	if big:
		for i in 3:
			var p := clampf((t - 0.05 * float(i)) / 0.28, 0.0, 1.0)
			if p <= 0.0 or p >= 1.0:
				continue
			var x := cx - 460.0 + 920.0 * p
			var dy := -18.0 + 18.0 * float(i)
			canvas.draw_line(Vector2(x - 150.0, cy + dy + 34.0), Vector2(x + 60.0, cy + dy - 26.0), Color(1.0, 0.96, 0.82, (1.0 - p) * fade), 5.0 - float(i))
	var bold := Data.font_bold
	var fs := 42 if big else 28
	var pop := 1.0 + 0.7 * (1.0 - ease(clampf(t / 0.2, 0.0, 1.0), 0.3))
	canvas.draw_set_transform(Vector2(cx, cy), 0.0, Vector2(pop, pop))
	var base := Vector2(-450.0, float(fs) * 0.36)
	canvas.draw_string_outline(bold, base, str(b["text"]), HORIZONTAL_ALIGNMENT_CENTER, 900.0, fs, 9, Color(0.04, 0.02, 0.02, fade))
	canvas.draw_string(bold, base, str(b["text"]), HORIZONTAL_ALIGNMENT_CENTER, 900.0, fs, Color(col.lightened(0.15), fade))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var sub := str(b["sub"])
	if sub != "":
		var sp := Vector2(cx - 450.0, cy + half_h + 20.0)
		canvas.draw_string_outline(bold, sp, sub, HORIZONTAL_ALIGNMENT_CENTER, 900.0, 16, 5, Color(0.04, 0.02, 0.02, 0.92 * fade))
		canvas.draw_string(bold, sp, sub, HORIZONTAL_ALIGNMENT_CENTER, 900.0, 16, Color(1.0, 0.95, 0.80, fade))
	streak_draw_count += 1


func _shi_extra_h() -> float:
	if not (world != null and world.skills.has("dugu")):
		return 0.0
	return 40.0 + (world.shi.size() * 22.0 if hud_expanded else 0.0)


func _stage_name() -> String:
	match world.dugu_stage():
		3: return "真·无迹九变剑"
		2: return "斩末将破境" if world.dugu_gate_pending() else "万法皆破"
	return "破兵微步" if world.dugu_micro() else "初窥门径"
