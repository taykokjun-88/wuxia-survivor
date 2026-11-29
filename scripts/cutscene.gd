class_name CutscenePlayer
extends CanvasLayer
## 2.5D 水墨电影分镜剧场播放器（支持 16:9 CG 缓慢推拉镜头、飘叶/萤火/剑芒特效、逐字字幕与朱红印章）。
## 可复用于职业觉醒剧情、主线过场、通关结局等所有剧场演出。

signal finished

var _root: Control
var _slides: Array = []
var _idx := 0
var _t := 0.0
var _trans_t := 0.0
var _prev_tex: Texture2D = null
var _cur_tex: Texture2D = null
var _char_shown := 0.0
var _flash := 0.0
var _shake := 0.0
var _climax_done := false
var _seal_t := 0.0
var _active := false
var _tex_cache: Dictionary = {}
var _motes: Array = []
var _slashes: Array = []

const TRANS_DUR := 0.65
const CHARS_PER_SEC := 26.0
const BAR_H := 86.0


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	_root.draw.connect(_draw_cutscene)
	_root.gui_input.connect(_on_gui_input)
	add_child(_root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 202609
	for _i in 26:
		_motes.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"vx": rng.randf_range(-0.025, -0.008),
			"vy": rng.randf_range(0.012, 0.036),
			"sz": rng.randf_range(2.2, 5.2),
			"ph": rng.randf() * TAU,
			"leaf": rng.randf() < 0.55,
		})


func is_playing() -> bool:
	return _active


func play_slides(slides: Array) -> void:
	if slides.is_empty():
		finished.emit()
		return
	_slides = slides
	_idx = 0
	_active = true
	_prev_tex = null
	_root.visible = true
	_enter_slide(0)


func _load_slide_tex(base_path: String) -> Texture2D:
	if base_path == "":
		return null
	if _tex_cache.has(base_path):
		return _tex_cache[base_path]
	var tex: Texture2D = null
	for ext in ["", ".jpg", ".png", ".webp"]:
		var p: String = base_path + str(ext)
		if ResourceLoader.exists(p):
			tex = load(p) as Texture2D
			break
	_tex_cache[base_path] = tex
	return tex


func _enter_slide(i: int) -> void:
	_idx = i
	_t = 0.0
	_trans_t = TRANS_DUR
	_char_shown = 0.0
	_climax_done = false
	_seal_t = 0.0
	_slashes.clear()
	_prev_tex = _cur_tex
	var s: Dictionary = _slides[_idx]
	_cur_tex = _load_slide_tex(str(s.get("image", "")))
	var sfx_id := str(s.get("sfx", ""))
	if sfx_id != "":
		Sfx.play(sfx_id, 0.0, -2.0)
	_root.queue_redraw()


func _process(dt: float) -> void:
	if not _active:
		return
	var s: Dictionary = _slides[_idx]
	_t += dt
	if _trans_t > 0.0:
		_trans_t = maxf(0.0, _trans_t - dt)
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - dt * 1.9)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - dt * 22.0)
	var txt := str(s.get("text", ""))
	_char_shown = minf(float(txt.length()), _char_shown + CHARS_PER_SEC * dt)
	# 高潮剑芒特效（如第 3 镜拔剑瞬间）
	if bool(s.get("climax", false)) and not _climax_done and _t >= 0.45:
		_climax_done = true
		_flash = 0.92
		_shake = 12.0
		Sfx.play("dugu_awaken", 0.0, -1.5)
		_spawn_nine_slashes()
	if str(s.get("seal", "")) != "" and _char_shown >= float(txt.length()) - 0.5:
		_seal_t = minf(1.0, _seal_t + dt * 2.2)
	for m in _motes:
		m["x"] = fposmod(float(m["x"]) + float(m["vx"]) * dt, 1.0)
		m["y"] = fposmod(float(m["y"]) + float(m["vy"]) * dt, 1.0)
	for sl in _slashes:
		sl["t"] = float(sl["t"]) + dt
	_root.queue_redraw()


func _spawn_nine_slashes() -> void:
	_slashes.clear()
	for k in 9:
		var ang := -0.58 + float(k) * 0.145
		var cy := 0.20 + float(k) * 0.072
		_slashes.append({
			"ang": ang,
			"cy": cy,
			"delay": float(k) * 0.045,
			"t": 0.0,
			"col": Color("#ffe066") if k % 2 == 0 else Color("#6eeeff"),
		})


func _advance() -> void:
	if not _active:
		return
	var txt := str((_slides[_idx] as Dictionary).get("text", ""))
	if _char_shown < float(txt.length()) - 1.0:
		_char_shown = float(txt.length())
		return
	if _idx + 1 < _slides.size():
		_enter_slide(_idx + 1)
	else:
		_finish()


func _finish() -> void:
	if not _active:
		return
	_active = false
	_root.visible = false
	_prev_tex = null
	_cur_tex = null
	finished.emit()


func _on_gui_input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		_root.accept_event()


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_finish()
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
			_advance()
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_B:
			_finish()
			get_viewport().set_input_as_handled()
		elif event.button_index == JOY_BUTTON_A:
			_advance()
			get_viewport().set_input_as_handled()


func _draw_cg(tex: Texture2D, s: Dictionary, progress: float, alpha: float, sz: Vector2, shake_off: Vector2) -> void:
	var s0 := float(s.get("scale0", 1.02))
	var s1 := float(s.get("scale1", 1.12))
	var sc := lerpf(s0, s1, progress)
	var p0: Vector2 = s.get("pan0", Vector2.ZERO)
	var p1: Vector2 = s.get("pan1", Vector2.ZERO)
	var pan := p0.lerp(p1, progress)
	if tex != null:
		var tw := float(tex.get_width())
		var th := float(tex.get_height())
		var fit := maxf(sz.x / maxf(1.0, tw), sz.y / maxf(1.0, th)) * sc
		var dw := tw * fit
		var dh := th * fit
		var pos := (sz - Vector2(dw, dh)) * 0.5 + pan + shake_off
		_root.draw_texture_rect(tex, Rect2(pos, Vector2(dw, dh)), false, Color(1, 1, 1, alpha))
	else:
		# CG 尚未上传时的水墨月夜兜底渲染（保证随时可玩不黑屏）
		_root.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.08, 0.13, alpha))
		_root.draw_circle(Vector2(sz.x * 0.72, sz.y * 0.26) + pan * 0.4, 72.0, Color(0.86, 0.92, 0.98, 0.18 * alpha))
		_root.draw_circle(Vector2(sz.x * 0.72, sz.y * 0.26) + pan * 0.4, 46.0, Color(0.95, 0.97, 1.0, 0.65 * alpha))
		var htex := _load_slide_tex("res://assets/char_select/sword.png")
		if htex != null:
			var hs := 360.0 * sc
			_root.draw_texture_rect(htex, Rect2(sz.x * 0.5 - hs * 0.5 + pan.x, sz.y * 0.5 - hs * 0.52 + pan.y, hs, hs), false, Color(0.88, 0.94, 1.0, 0.92 * alpha))


func _draw_cutscene() -> void:
	if not _active:
		return
	var sz := _root.size
	var s: Dictionary = _slides[_idx]
	var dur := maxf(4.0, float(s.get("duration", 6.5)))
	var prog := clampf(_t / dur, 0.0, 1.0)
	var shake_off := Vector2(sin(_t * 62.0), cos(_t * 53.0)) * _shake if _shake > 0.1 else Vector2.ZERO

	_root.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.04, 0.06, 1.0))
	var fade := 1.0 - clampf(_trans_t / TRANS_DUR, 0.0, 1.0)
	if _prev_tex != null and fade < 1.0:
		_draw_cg(_prev_tex, _slides[maxi(0, _idx - 1)], 1.0, 1.0 - fade, sz, Vector2.ZERO)
	_draw_cg(_cur_tex, s, prog, fade, sz, shake_off)

	# 漂浮竹叶与月夜萤火粒子
	for m in _motes:
		var mx := float(m["x"]) * sz.x
		var my := float(m["y"]) * sz.y
		var pulse := 0.55 + 0.45 * sin(_t * 2.8 + float(m["ph"]))
		if bool(m["leaf"]):
			var r := float(m["sz"]) * 1.9
			var a := float(m["ph"]) + _t * 0.9
			var d := Vector2.from_angle(a) * r
			_root.draw_line(Vector2(mx, my) - d, Vector2(mx, my) + d, Color(0.55, 0.88, 0.72, 0.45 * pulse), 2.8)
		else:
			_root.draw_circle(Vector2(mx, my), float(m["sz"]) * 0.7, Color(1.0, 0.92, 0.58, 0.55 * pulse))

	# 第 3 镜：九道水墨金青剑芒划屏
	for sl in _slashes:
		var st := float(sl["t"]) - float(sl["delay"])
		if st <= 0.0 or st > 0.62:
			continue
		var p := clampf(st / 0.24, 0.0, 1.0)
		var a := clampf(1.0 - (st - 0.16) / 0.46, 0.0, 1.0)
		var y0 := float(sl["cy"]) * sz.y
		var dir := Vector2.from_angle(float(sl["ang"]))
		var from := Vector2(sz.x * 0.06, y0) - dir * 120.0
		var to := from + dir * (sz.x * 1.15 * p)
		var sc: Color = sl["col"]
		_root.draw_line(from, to, Color(sc, a * 0.45), 14.0 * a + 2.0)
		_root.draw_line(from, to, Color(1.0, 1.0, 1.0, a * 0.92), 3.2 * a + 1.0)

	# 高潮全屏闪白
	if _flash > 0.01:
		_root.draw_rect(Rect2(Vector2.ZERO, sz), Color(1.0, 0.98, 0.90, _flash * 0.72))

	# 上下 2.35:1 电影黑边 + 细金边线
	_root.draw_rect(Rect2(0.0, 0.0, sz.x, BAR_H * 0.75), Color(0.03, 0.03, 0.04, 0.94))
	_root.draw_rect(Rect2(0.0, sz.y - BAR_H * 1.48, sz.x, BAR_H * 1.48), Color(0.03, 0.03, 0.04, 0.94))
	_root.draw_line(Vector2(0.0, BAR_H * 0.75), Vector2(sz.x, BAR_H * 0.75), Color("#c9a227", 0.42), 1.2)
	_root.draw_line(Vector2(0.0, sz.y - BAR_H * 1.48), Vector2(sz.x, sz.y - BAR_H * 1.48), Color("#c9a227", 0.55), 1.4)

	var font: Font = ThemeDB.fallback_font
	var bold: Font = Data.font_bold if Data.font_bold != null else font

	# 左上章节铭文 + 右上跳过提示
	var title := str(s.get("title", ""))
	if title != "":
		_root.draw_string(bold, Vector2(36.0, 42.0), title, HORIZONTAL_ALIGNMENT_LEFT, 480.0, 22, Color("#ffe288"))
	_root.draw_string(font, Vector2(sz.x - 240.0, 40.0), "[Esc] 跳过", HORIZONTAL_ALIGNMENT_RIGHT, 204.0, 15, Color("#a89f8a"))

	# 底部逐字台词（支持手动换行）
	var full_txt := str(s.get("text", ""))
	var shown := full_txt.substr(0, int(_char_shown))
	var lines := shown.split("\n")
	var ty := sz.y - BAR_H * 1.48 + 38.0
	for ln in lines:
		_root.draw_string(font, Vector2(88.0, ty), ln, HORIZONTAL_ALIGNMENT_CENTER, sz.x - 176.0, 21, Color("#f5eedc"))
		ty += 31.0

	# 收尾朱红印章（「无迹九变剑 · 已悟」）
	var seal := str(s.get("seal", ""))
	if seal != "" and _seal_t > 0.01:
		var ssc := lerpf(1.45, 1.0, _seal_t)
		var sw := 280.0 * ssc
		var sh := 44.0 * ssc
		var sr := Rect2(sz.x * 0.5 - sw * 0.5, sz.y - BAR_H * 1.48 - 64.0, sw, sh)
		_root.draw_rect(sr, Color(0.58, 0.11, 0.11, 0.90 * _seal_t))
		_root.draw_rect(sr, Color("#ffd866", 0.95 * _seal_t), false, 2.2)
		_root.draw_string(bold, Vector2(sr.position.x, sr.position.y + sh * 0.70), seal, HORIZONTAL_ALIGNMENT_CENTER, sw, 22, Color("#fff2cc", _seal_t))

	# 右下步进提示
	var done_typing := _char_shown >= float(full_txt.length()) - 0.5
	var prompt := ("点击 / [空格] 结束并解锁" if _idx + 1 >= _slides.size() else "点击 / [空格] 继续") if done_typing else "点击 / [空格] 显示全文"
	var pa := 0.55 + 0.45 * sin(_t * 4.5)
	_root.draw_string(font, Vector2(sz.x - 280.0, sz.y - 16.0), prompt, HORIZONTAL_ALIGNMENT_RIGHT, 244.0, 14, Color("#e8c468", pa))
