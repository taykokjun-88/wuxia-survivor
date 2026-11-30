class_name UltCutIn
extends CanvasLayer
## 职业自悟奥义大招特写演出（Cut-In）：全局停顿 0.75 秒，斜切水墨光带 + 职业特写立绘 + 巨型书法奥义大字。

var _root: Control
var _active := false
var _t := 0.0
var _dur := 0.75
var _key := "sword"
var _title := ""
var _sub := ""
var _col := Color("#ffe066")
var _tex: Texture2D = null
var _cache: Dictionary = {}


func _ready() -> void:
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	_root.draw.connect(_draw_cutin)
	add_child(_root)


func is_playing() -> bool:
	return _active


func _load_tex(key: String) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	var tex: Texture2D = null
	var candidates := [
		"res://assets/ui/ult_cutin/ult_cutin_%s.jpg" % key,
		"res://assets/ui/ult_cutin/ult_cutin_%s.png" % key,
		"res://assets/maps/taohua/portrait_th_boss.png" if key == "qianji" else ("res://assets/char_select/%s.png" % ("sword" if key == "dugu" else key)),
	]
	for p in candidates:
		if ResourceLoader.exists(p):
			tex = load(p) as Texture2D
			break
	_cache[key] = tex
	return tex


func trigger(key: String, title: String, subtitle: String, color: Color, dur: float = 0.75) -> void:
	if DisplayServer.get_name() == "headless" or dur <= 0.01:
		return
	_key = key
	_title = title
	_sub = subtitle
	_col = color
	_dur = dur
	_t = 0.0
	_tex = _load_tex(key)
	_active = true
	_root.visible = true
	_root.queue_redraw()


func _process(dt: float) -> void:
	if not _active:
		return
	_t += dt
	if _t >= _dur:
		_active = false
		_root.visible = false
		return
	_root.queue_redraw()


func _draw_cutin() -> void:
	if not _active:
		return
	var sz := _root.size
	var p := clampf(_t / maxf(0.05, _dur), 0.0, 1.0)
	var enter := clampf(p / 0.18, 0.0, 1.0)
	var exit_a := clampf((1.0 - p) / 0.18, 0.0, 1.0)
	var alpha := minf(enter, exit_a)

	# 1. 全屏水墨压暗
	_root.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.03, 0.05, 0.66 * alpha))

	# 2. 斜切主光带（平行四边形）
	var cy := sz.y * 0.48
	var bh := 250.0 * lerpf(0.25, 1.0, enter)
	var tilt := 36.0
	var band_pts := PackedVector2Array([
		Vector2(-20.0, cy - bh * 0.5 + tilt),
		Vector2(sz.x + 20.0, cy - bh * 0.5 - tilt),
		Vector2(sz.x + 20.0, cy + bh * 0.5 - tilt),
		Vector2(-20.0, cy + bh * 0.5 + tilt),
	])
	_root.draw_colored_polygon(band_pts, Color(0.05, 0.05, 0.08, 0.94 * alpha))

	# 3. 职业奥义特写立绘（从左侧疾速滑入）
	if _tex != null:
		var slide_x := lerpf(-220.0, 0.0, enter)
		var tw := float(_tex.get_width())
		var th := float(_tex.get_height())
		var is_wide := tw > th * 1.25
		if is_wide:
			var sc := maxf(sz.x / maxf(1.0, tw), (bh + 60.0) / maxf(1.0, th))
			var dw := tw * sc
			var dh := th * sc
			var dst := Rect2(slide_x + (sz.x - dw) * 0.5, cy - dh * 0.5, dw, dh)
			_root.draw_texture_rect(_tex, dst, false, Color(1.0, 1.0, 1.0, 0.92 * alpha))
			# 右侧渐变压暗，确保大字清晰醒目
			_root.draw_rect(Rect2(sz.x * 0.44, cy - bh * 0.58, sz.x * 0.58, bh * 1.16), Color(0.04, 0.04, 0.06, 0.52 * alpha))
		else:
			var ps := 340.0
			var dst := Rect2(86.0 + slide_x, cy - ps * 0.52, ps, ps)
			_root.draw_circle(Vector2(256.0 + slide_x, cy), 146.0, Color(_col, 0.24 * alpha))
			_root.draw_texture_rect(_tex, dst, false, Color(1.0, 1.0, 1.0, alpha))

	# 4. 上下斜切金光边界线 + 高速水墨速度线
	_root.draw_line(band_pts[0], band_pts[1], Color(_col, 0.95 * alpha), 4.5)
	_root.draw_line(band_pts[3], band_pts[2], Color(_col, 0.95 * alpha), 4.5)
	_root.draw_line(band_pts[0] + Vector2(0, 6), band_pts[1] + Vector2(0, 6), Color("#fff5d6", 0.65 * alpha), 1.6)
	_root.draw_line(band_pts[3] - Vector2(0, 6), band_pts[2] - Vector2(0, 6), Color("#fff5d6", 0.65 * alpha), 1.6)
	for k in 8:
		var ly := cy - bh * 0.42 + float(k) * (bh * 0.12)
		var lx := fposmod(float(k) * 217.0 + _t * 2200.0, sz.x + 300.0) - 180.0
		_root.draw_line(Vector2(lx, ly + 8.0), Vector2(lx + 190.0, ly - 8.0), Color(_col, 0.30 * alpha), 2.5)

	# 5. 右侧巨型书法奥义大字（从右侧砸入 + 轻微缩放冲击）
	var font: Font = ThemeDB.fallback_font
	var bold: Font = Data.font_bold if Data.font_bold != null else font
	var tx_slide := lerpf(240.0, 0.0, enter)
	var tx := sz.x * 0.36 + tx_slide
	var tw_box := sz.x * 0.60
	_root.draw_string_outline(bold, Vector2(tx, cy + 8.0), _title, HORIZONTAL_ALIGNMENT_CENTER, tw_box, 52, 10, Color(0.06, 0.03, 0.02, 0.95 * alpha))
	_root.draw_string(bold, Vector2(tx, cy + 8.0), _title, HORIZONTAL_ALIGNMENT_CENTER, tw_box, 52, Color("#fff5d6", alpha))
	if _sub != "":
		_root.draw_string_outline(font, Vector2(tx, cy + 54.0), _sub, HORIZONTAL_ALIGNMENT_CENTER, tw_box, 22, 5, Color(0.05, 0.03, 0.02, 0.90 * alpha))
		_root.draw_string(font, Vector2(tx, cy + 54.0), _sub, HORIZONTAL_ALIGNMENT_CENTER, tw_box, 22, Color(_col.lightened(0.25), alpha))

	# 6. 开场 0.12 秒瞬闪
	if p < 0.16:
		var fa := (1.0 - p / 0.16) * 0.55
		_root.draw_rect(Rect2(Vector2.ZERO, sz), Color(1.0, 0.97, 0.88, fa))
