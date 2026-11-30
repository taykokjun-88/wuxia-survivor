class_name GearTile
extends Button
## 装备格子：稀有度底色 + 图标 + 边框发光 + 角标（强化 / 穿 / 锁 / 新 / 升降箭头）。
## 空槽画部位剪影。鼠标悬停和手柄焦点都会高亮，并通过 hovered_item 信号让详情面板跟着变。

signal hovered_item(code: String)
signal alt_action(code: String)        # 右键 / 手柄 X：锁定
signal tab_step(dir: int)              # 手柄 LB / RB：切换分类页签

var code := ""
var icon_tex: Texture2D = null
var col := Color.WHITE
var rarity := 0
var empty := false
var slot_name := ""
var enh := 0
var equipped := false
var locked := false
var is_new := false
var arrow := 0                # +1 比已穿的好 / -1 比已穿的差 / 0 不显示
var flash := 0.0              # 穿戴 / 换装时的一闪
var selling := false          # 售卖模式下，待售的格子盖红色


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	flat = true
	for sn in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(sn, StyleBoxEmpty.new())
	mouse_entered.connect(_on_hover)
	focus_entered.connect(_on_hover)
	mouse_exited.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		alt_action.emit(code)
		accept_event()
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_X:
				alt_action.emit(code)
				accept_event()
			JOY_BUTTON_LEFT_SHOULDER:
				tab_step.emit(-1)
				accept_event()
			JOY_BUTTON_RIGHT_SHOULDER:
				tab_step.emit(1)
				accept_event()


func _on_hover() -> void:
	hovered_item.emit(code)
	queue_redraw()


func start_flash() -> void:
	flash = 1.0
	set_process(true)


func _process(dt: float) -> void:
	flash = maxf(0.0, flash - dt * 2.2)
	queue_redraw()
	if flash <= 0.0:
		set_process(false)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var font: Font = Data.font_bold if Data.font_bold != null else ThemeDB.fallback_font
	var hot := is_hovered() or has_focus()
	if empty:
		draw_rect(r, Color(0.07, 0.065, 0.06, 0.85))
		if icon_tex != null:                                  # 部位剪影
			var ir := Rect2(r.size * 0.2, r.size * 0.6)
			draw_texture_rect(icon_tex, ir, false, Color(0.5, 0.48, 0.42, 0.22))
		draw_rect(r, Color(0.45, 0.4, 0.3, 0.55), false, 1.5)
		draw_string_outline(font, Vector2(0, r.size.y - 6.0), slot_name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, 3, Color(0, 0, 0, 0.9))
		draw_string(font, Vector2(0, r.size.y - 6.0), slot_name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, Color("#8d8670"))
	else:
		var dark := Color(0.06, 0.055, 0.05, 0.96)
		draw_rect(r, dark.lerp(col, 0.22))
		draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.45)), Color(col, 0.10 + 0.05 * float(rarity)))     # 上半部亮一点，像卡面
		if rarity >= 2:                                       # 稀有以上：外圈柔光
			draw_rect(r.grow(1.0), Color(col, 0.20 + 0.06 * float(rarity)), false, 3.0)
		if icon_tex != null:
			var pad := r.size.x * 0.14
			draw_texture_rect(icon_tex, Rect2(Vector2(pad, pad * 0.8), r.size - Vector2(pad * 2.0, pad * 2.0 - 2.0)), false)
		draw_rect(r, Color(col, 0.95), false, 2.0 if rarity < 2 else 3.0)
		# 角标
		if enh > 0:
			_badge(font, Vector2(r.size.x - 4.0, r.size.y - 4.0), "+%d" % enh, Color("#ffe08a"), Color(0.15, 0.1, 0.02, 0.9), true)
		if equipped:
			_badge(font, Vector2(4.0, 4.0 + 12.0), "穿", Color("#b8ffc8"), Color(0.06, 0.28, 0.12, 0.95), false)
		elif is_new:
			_badge(font, Vector2(4.0, 4.0 + 12.0), "新", Color("#ffe0d0"), Color(0.55, 0.1, 0.08, 0.95), false)
		if locked:
			_badge(font, Vector2(r.size.x - 4.0, 4.0 + 12.0), "锁", Color("#ffe08a"), Color(0.12, 0.1, 0.04, 0.95), true)
		if arrow != 0 and not equipped:
			_badge(font, Vector2(4.0, r.size.y - 4.0), "↑" if arrow > 0 else "↓", Color("#9dffa8") if arrow > 0 else Color("#ff9a8a"), Color(0.04, 0.04, 0.04, 0.85), false)
		if selling:
			draw_rect(r, Color(0.75, 0.12, 0.08, 0.38))
			draw_string_outline(font, Vector2(0, r.size.y * 0.55), "待售", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, 4, Color(0, 0, 0, 0.9))
			draw_string(font, Vector2(0, r.size.y * 0.55), "待售", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, Color("#ffd0c0"))
	if flash > 0.0:
		draw_rect(r, Color(1, 0.95, 0.7, 0.55 * flash))
	if hot:
		draw_rect(r.grow(3.0), Color("#ffe89c"), false, 3.0)
		draw_rect(r.grow(5.0), Color(1.0, 0.9, 0.5, 0.25), false, 2.0)


## 小角标：anchor 是角标的「内侧锚点」（右对齐时取右下角，左对齐时取左下角）
func _badge(font: Font, anchor: Vector2, text: String, fg: Color, bg: Color, right_align: bool) -> void:
	var fs := 12
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 8.0
	var h := 16.0
	var x := anchor.x - w if right_align else anchor.x
	var y := anchor.y - h
	draw_rect(Rect2(x, y, w, h), bg)
	draw_rect(Rect2(x, y, w, h), Color(fg, 0.55), false, 1.0)
	draw_string(font, Vector2(x + 4.0, y + 12.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, fg)
