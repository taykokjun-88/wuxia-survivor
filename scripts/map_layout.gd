class_name MapLayout
extends RefCounted
## 关卡的「真实地图」：有疆界（多边形边界）、固定摆放的物件与碰撞体、按区域铺的地貌、刷怪出入口。
## 数据来自 data/layouts/<map>.json（由 tools/layouts/*.py 生成，也可以手改），格式见 docs/design_map_framework.md。
## 没有 layout 的关卡（旧的无限地图 / 华山圆台）不使用本类。

const CELL := 64.0                 # 边界查询网格：深处的格子直接判「在里面」，贴边的格子才做精确计算

var loaded := false
var name := ""
var poly := PackedVector2Array()
var bounds := Rect2()
var start := Vector2.ZERO
var base_tile := 0
var zones: Array = []              # [{tile, poly:PackedVector2Array}]（后画的盖住先画的）
var paths: Array = []              # [{tile, pts:PackedVector2Array, w}]
var props: Array = []              # [{id, pos, block?, s?, bw?, bh?}]
var colliders: Array = []          # [{rect:Rect2} | {circle:Vector3(x,y,r)}]（不可见的碰撞体：峭壁、围墙……）
var gates: Array = []              # [{pos, name}]：刷怪出入口（贴着边界内侧）
var gate_ratio := 0.0              # 普通刷怪里，有多大比例从出入口进来（0 = 全部沿视野外圈）
var outside_color := Color("#16120e")
var outside_tex: Texture2D = null
var edge_color := Color("#5a4528")
var edge_tex: Texture2D = null
var edge_w := 14.0
var raw: Dictionary = {}
var special: Dictionary = {}       # 关卡机制的锚点：{ "bagua": Vector2 ... }

var _grid: PackedByteArray = PackedByteArray()      # 0 深处 / 1 贴边 / 2 在外面
var _gw := 0
var _gh := 0
var _gx0 := 0.0
var _gy0 := 0.0
var _tile_cache: Dictionary = {}


static func load_file(path: String) -> MapLayout:
	if not FileAccess.file_exists(path):
		return null
	var js: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (js is Dictionary):
		push_warning("地图布局不是合法 JSON：" + path)
		return null
	var m := MapLayout.new()
	m.setup(js as Dictionary)
	return m if m.loaded else null


## 形状（circle / ellipse / rect / poly）转成多边形
static func shape_poly(d: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	if d.has("poly"):
		for p in d["poly"]:
			out.append(Vector2(float(p[0]), float(p[1])))
	elif d.has("rect"):
		var r: Array = d["rect"]
		var x := float(r[0])
		var y := float(r[1])
		out = PackedVector2Array([Vector2(x, y), Vector2(x + float(r[2]), y), Vector2(x + float(r[2]), y + float(r[3])), Vector2(x, y + float(r[3]))])
	elif d.has("circle") or d.has("ellipse"):
		var a: Array = d["circle"] if d.has("circle") else d["ellipse"]
		var rx := float(a[2])
		var ry := float(a[3]) if a.size() > 3 else rx
		for i in 48:
			var t := TAU * float(i) / 48.0
			out.append(Vector2(float(a[0]) + cos(t) * rx, float(a[1]) + sin(t) * ry))
	return out


func setup(d: Dictionary) -> void:
	raw = d
	name = str(d.get("name", ""))
	poly = shape_poly(d.get("bounds", {}))
	if poly.size() < 3:
		return
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
	var mn := poly[0]
	var mx := poly[0]
	for p in poly:
		mn = Vector2(minf(mn.x, p.x), minf(mn.y, p.y))
		mx = Vector2(maxf(mx.x, p.x), maxf(mx.y, p.y))
	bounds = Rect2(mn, mx - mn)
	var st: Array = d.get("start", [0, 0])
	start = Vector2(float(st[0]), float(st[1]))
	base_tile = int(d.get("base_tile", 0))
	var out_d: Dictionary = d.get("outside", {})
	outside_color = Color(str(out_d.get("color", "#16120e")))
	var ot_p := str(out_d.get("tex", ""))
	outside_tex = load(ot_p) as Texture2D if (ot_p != "" and ResourceLoader.exists(ot_p)) else null
	edge_color = Color(str(out_d.get("edge", "#5a4528")))
	var et_p := str(out_d.get("edge_tex", ""))
	edge_tex = load(et_p) as Texture2D if (et_p != "" and ResourceLoader.exists(et_p)) else null
	edge_w = float(out_d.get("edge_w", 14.0))
	for z in d.get("zones", []):
		if (z as Dictionary).has("path"):
			var pts := PackedVector2Array()
			for p in z["path"]:
				pts.append(Vector2(float(p[0]), float(p[1])))
			paths.append({"tile": int(z["tile"]), "pts": pts, "w": float(z.get("w", 120.0))})
		else:
			zones.append({"tile": int(z["tile"]), "poly": shape_poly(z)})
	for p in d.get("props", []):
		var it: Dictionary = (p as Dictionary).duplicate()
		it["pos"] = Vector2(float(it["x"]), float(it["y"]))
		props.append(it)
	for c in d.get("colliders", []):
		var cd: Dictionary = c
		if cd.has("circle"):
			var a: Array = cd["circle"]
			colliders.append({"circle": Vector3(float(a[0]), float(a[1]), float(a[2]))})
		elif cd.has("rect"):
			var r: Array = cd["rect"]
			colliders.append({"rect": Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))})
		elif cd.has("poly"):                            # 多边形碰撞体拆成若干小矩形块（斜墙 / 峭壁）
			for rc in _poly_to_rects(shape_poly(cd)):
				colliders.append({"rect": rc})
	for g in d.get("gates", []):
		gates.append({"pos": Vector2(float(g["x"]), float(g["y"])), "name": str(g.get("name", ""))})
	gate_ratio = float(d.get("gate_ratio", 0.0))
	for k in d.get("anchors", {}):
		special[str(k)] = Vector2(float(d["anchors"][k][0]), float(d["anchors"][k][1]))
	_build_grid()
	loaded = true


## 多边形 → 一排 24px 宽的竖条矩形（逐列取多边形在该列的上下范围）
func _poly_to_rects(pg: PackedVector2Array) -> Array:
	var out: Array = []
	var mn := pg[0]
	var mx := pg[0]
	for p in pg:
		mn = Vector2(minf(mn.x, p.x), minf(mn.y, p.y))
		mx = Vector2(maxf(mx.x, p.x), maxf(mx.y, p.y))
	var x := mn.x
	while x < mx.x:
		var cx := x + 12.0
		var lo := INF
		var hi := -INF
		var n := pg.size()
		for i in n:
			var a := pg[i]
			var b := pg[(i + 1) % n]
			if (a.x <= cx and b.x > cx) or (b.x <= cx and a.x > cx):
				var y := a.y + (b.y - a.y) * (cx - a.x) / (b.x - a.x)
				lo = minf(lo, y)
				hi = maxf(hi, y)
		if lo < hi:
			out.append(Rect2(x, lo, 24.0, hi - lo))
		x += 24.0
	return out


func _build_grid() -> void:
	_gx0 = floorf(bounds.position.x / CELL) - 1.0
	_gy0 = floorf(bounds.position.y / CELL) - 1.0
	_gw = int(ceilf(bounds.size.x / CELL)) + 3
	_gh = int(ceilf(bounds.size.y / CELL)) + 3
	_grid.resize(_gw * _gh)
	for gy in _gh:
		for gx in _gw:
			var c := Vector2((_gx0 + float(gx) + 0.5) * CELL, (_gy0 + float(gy) + 0.5) * CELL)
			var v := 2
			if Geometry2D.is_point_in_polygon(c, poly):
				v = 0 if _edge_dist(c) > CELL * 0.75 + 80.0 else 1
			elif _edge_dist(c) < CELL * 0.75 + 80.0:
				v = 1
			_grid[gy * _gw + gx] = v


func _cell_state(p: Vector2) -> int:
	var gx := int(floorf(p.x / CELL) - _gx0)
	var gy := int(floorf(p.y / CELL) - _gy0)
	if gx < 0 or gy < 0 or gx >= _gw or gy >= _gh:
		return 2
	return _grid[gy * _gw + gx]


func edge_dist(p: Vector2) -> float:
	return _edge_dist(p)


func _edge_dist(p: Vector2) -> float:
	var best := INF
	var n := poly.size()
	for i in n:
		var q := Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % n])
		best = minf(best, p.distance_to(q))
	return best


## 边界上离 p 最近的点，以及该处指向地图内部的法线
func _nearest_edge(p: Vector2) -> Array:
	var best := INF
	var bq := p
	var bn := Vector2.ZERO
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := p.distance_to(q)
		if d < best:
			best = d
			bq = q
			var e := (b - a).normalized()
			bn = Vector2(e.y, -e.x)                       # 多边形已统一成顺时针/逆时针之一，下面用探测修正方向
	if not Geometry2D.is_point_in_polygon(bq + bn * 3.0, poly):
		bn = -bn
	return [bq, bn]


func contains(p: Vector2) -> bool:
	match _cell_state(p):
		0:
			return true
		2:
			return false
	return Geometry2D.is_point_in_polygon(p, poly)


## 把圆（p, margin）限制在边界里：出界或离边不到 margin 就推回
func clamp_inside(p: Vector2, margin: float = 0.0) -> Vector2:
	if _cell_state(p) == 0:
		return p
	var inside := Geometry2D.is_point_in_polygon(p, poly)
	var ne := _nearest_edge(p)
	var q: Vector2 = ne[0]
	var n: Vector2 = ne[1]
	if inside and p.distance_to(q) >= margin:
		return p
	return q + n * margin


## 刷怪点：落在界外就沿「刷怪点 → 主角」方向往回收到边界内；太靠近主角则改用反方向；都不行就取边界内最近点
func spawn_point(at: Vector2, from: Vector2) -> Vector2:
	if contains(at) and _edge_dist(at) > 30.0:
		return at
	var d := at - from
	var lo := 0.0
	var hi := 1.0
	for i in 14:
		var mid := (lo + hi) * 0.5
		if contains(from + d * mid) and _edge_dist(from + d * mid) > 30.0:
			lo = mid
		else:
			hi = mid
	var cand := from + d * lo
	if cand.distance_to(from) >= 380.0:
		return cand
	var opp := from - d
	if contains(opp) and _edge_dist(opp) > 30.0:
		return opp
	return clamp_inside(at, 40.0)


## 随机挑一个离主角 min_d ~ max_d 的出入口；没有合适的返回 Vector2.INF
func pick_gate(from: Vector2, min_d: float, max_d: float, rng: RandomNumberGenerator) -> Vector2:
	var ok: Array = []
	for g in gates:
		var dd := from.distance_to(g["pos"])
		if dd >= min_d and dd <= max_d:
			ok.append(g["pos"])
	if ok.is_empty():
		return Vector2.INF
	var pos: Vector2 = ok[rng.randi() % ok.size()]
	return pos + Vector2(rng.randf_range(-60.0, 60.0), rng.randf_range(-60.0, 60.0))


## 某个 128 瓦片格子用哪种地貌：先看路径、再看区域（后画的盖住先画的），都不是就用底色
func ground_tile(cx: int, cy: int) -> int:
	var key := Vector2i(cx, cy)
	if _tile_cache.has(key):
		return _tile_cache[key]
	var c := Vector2((float(cx) + 0.5) * 128.0, (float(cy) + 0.5) * 128.0)
	var t := base_tile
	for z in zones:
		if Geometry2D.is_point_in_polygon(c, z["poly"]):
			t = int(z["tile"])
	for pa in paths:
		var pts: PackedVector2Array = pa["pts"]
		var hw: float = float(pa["w"]) * 0.5
		for i in pts.size() - 1:
			if c.distance_to(Geometry2D.get_closest_point_to_segment(c, pts[i], pts[i + 1])) <= hw:
				t = int(pa["tile"])
				break
	_tile_cache[key] = t
	return t


## 画界外：可视范围减去边界多边形，涂成「界外」色，再沿边界描一道崖线 / 墙线
func draw_outside(ci: CanvasItem, center: Vector2, half: Vector2) -> void:
	var view := Rect2(center - half, half * 2.0)
	if bounds.encloses(view):
		return
	var vp := PackedVector2Array([view.position, Vector2(view.end.x, view.position.y), view.end, Vector2(view.position.x, view.end.y)])
	for piece in Geometry2D.clip_polygons(vp, poly):
		if Geometry2D.is_polygon_clockwise(piece):
			continue                                              # 洞（视野整个在界内时才会有）
		if outside_tex != null:
			var uvs := PackedVector2Array()
			for pt in piece:
				uvs.append(pt / 256.0)
			ci.draw_polygon(piece, PackedColorArray([Color.WHITE]), uvs, outside_tex)
		else:
			ci.draw_colored_polygon(piece, outside_color)
	var loop := poly.duplicate()
	loop.append(poly[0])
	if edge_tex != null:
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			var dv := b - a
			var ln := dv.length()
			if ln < 1.0:
				continue
			var nrm := Vector2(-dv.y, dv.x) / ln * (edge_w * 1.8)
			var quad := PackedVector2Array([a - nrm, b - nrm, b + nrm, a + nrm])
			var rep := maxf(1.0, ln / 256.0)
			var uvs2 := PackedVector2Array([Vector2(0, 0), Vector2(rep, 0), Vector2(rep, 1), Vector2(0, 1)])
			ci.draw_polygon(quad, PackedColorArray([Color.WHITE]), uvs2, edge_tex)
	else:
		ci.draw_polyline(loop, Color(edge_color, 0.35), edge_w * 3.0)
		ci.draw_polyline(loop, edge_color, edge_w)
		ci.draw_polyline(loop, Color(edge_color.lightened(0.45), 0.8), 3.0)


## 校验：返回问题列表（空 = 通过）。物件 id 是否存在由 MapArt 那边检查
func validate() -> Array[String]:
	var errs: Array[String] = []
	if not contains(start):
		errs.append("出生点不在边界内")
	elif _edge_dist(start) < 300.0:
		errs.append("出生点离边界太近")
	for g in gates:
		if not contains(g["pos"]):
			errs.append("出入口在界外：%s" % g["name"])
	for p in props:
		if not contains(p["pos"]):
			errs.append("物件在界外：%s (%d,%d)" % [p["id"], p["pos"].x, p["pos"].y])
		elif (p["pos"] as Vector2).distance_to(start) < 200.0 and bool(p.get("block", false)):
			errs.append("出生点附近有挡路物件：%s" % p["id"])
	for c in colliders:
		var cp: Vector2 = (c["rect"] as Rect2).get_center() if c.has("rect") else Vector2((c["circle"] as Vector3).x, (c["circle"] as Vector3).y)
		if cp.distance_to(start) < 200.0:
			errs.append("出生点附近有碰撞体")
	return errs
