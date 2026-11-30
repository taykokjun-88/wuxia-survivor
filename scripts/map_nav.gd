class_name MapNav
extends RefCounted
## 固定地图的寻路：把地图切成 96px 的格子，标出实心格（界外 / 墙 / 挡路物件），
## 以主角所在格为起点做一次广度优先搜索得到「到主角的步数」；怪被墙挡住看不到主角时，就沿步数下降的方向走，绕过墙去找口子。
## 视线通畅时怪仍是直线追（和旧逻辑一致）。

const CELL := 96.0

var ready := false
var _x0 := 0.0
var _y0 := 0.0
var _w := 0
var _h := 0
var _solid := PackedByteArray()
var _dist := PackedInt32Array()
var _goal := -1
var _t := 0.0
var _queue := PackedInt32Array()


func build(layout: MapLayout, art: MapArt) -> void:
	ready = false
	if layout == null:
		return
	_x0 = floorf(layout.bounds.position.x / CELL) - 1.0
	_y0 = floorf(layout.bounds.position.y / CELL) - 1.0
	_w = int(ceilf(layout.bounds.size.x / CELL)) + 3
	_h = int(ceilf(layout.bounds.size.y / CELL)) + 3
	_solid.resize(_w * _h)
	_dist.resize(_w * _h)
	var off := [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]
	for gy in _h:
		for gx in _w:
			var c := Vector2((_x0 + float(gx) + 0.5) * CELL, (_y0 + float(gy) + 0.5) * CELL)
			var s := 0
			if not layout.contains(c) or layout.edge_dist(c) < 24.0:
				s = 1
			elif art != null and art.has_blockers:
				for o: Vector2 in off:
					if art.blocked(c + o * CELL * 0.3, 14.0):
						s = 1
						break
			_solid[gy * _w + gx] = s
	ready = true


func _idx(p: Vector2) -> int:
	var gx := int(floorf(p.x / CELL) - _x0)
	var gy := int(floorf(p.y / CELL) - _y0)
	if gx < 0 or gy < 0 or gx >= _w or gy >= _h:
		return -1
	return gy * _w + gx


## 每帧调用：主角换了格子、且距上次计算超过 0.3 秒才重算
func update(goal_pos: Vector2, dt: float) -> void:
	if not ready:
		return
	_t -= dt
	var g := _idx(goal_pos)
	if g < 0 or (g == _goal and _t > 0.0) or _t > 0.0:
		return
	_t = 0.3
	_goal = g
	_bfs(g)


func _bfs(g: int) -> void:
	_dist.fill(-1)
	var start := g
	if _solid[start] == 1:                                    # 主角贴着墙站在实心格里：找最近的空格
		var found := -1
		for r in range(1, 4):
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var gx := g % _w + dx
					var gy := g / _w + dy
					if gx >= 0 and gy >= 0 and gx < _w and gy < _h and _solid[gy * _w + gx] == 0:
						found = gy * _w + gx
						break
				if found >= 0:
					break
			if found >= 0:
				break
		if found < 0:
			return
		start = found
	_queue.resize(_w * _h)
	var head := 0
	var tail := 0
	_queue[tail] = start
	tail += 1
	_dist[start] = 0
	while head < tail:
		var cur := _queue[head]
		head += 1
		var cd := _dist[cur]
		var cx := cur % _w
		var cy := cur / _w
		if cx > 0 and _dist[cur - 1] < 0 and _solid[cur - 1] == 0:
			_dist[cur - 1] = cd + 1
			_queue[tail] = cur - 1
			tail += 1
		if cx < _w - 1 and _dist[cur + 1] < 0 and _solid[cur + 1] == 0:
			_dist[cur + 1] = cd + 1
			_queue[tail] = cur + 1
			tail += 1
		if cy > 0 and _dist[cur - _w] < 0 and _solid[cur - _w] == 0:
			_dist[cur - _w] = cd + 1
			_queue[tail] = cur - _w
			tail += 1
		if cy < _h - 1 and _dist[cur + _w] < 0 and _solid[cur + _w] == 0:
			_dist[cur + _w] = cd + 1
			_queue[tail] = cur + _w
			tail += 1


## 从 p 出发该往哪走（朝步数更少的相邻格）；走不通 / 没有数据返回 Vector2.ZERO
func dir_from(p: Vector2) -> Vector2:
	if not ready:
		return Vector2.ZERO
	var i := _idx(p)
	if i < 0:
		return Vector2.ZERO
	var cx := i % _w
	var cy := i / _w
	var best := (_dist[i] * 10) if (_solid[i] == 0 and _dist[i] >= 0) else (1 << 29)
	var bd := Vector2.ZERO
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			var nx := cx + dx
			var ny := cy + dy
			if nx < 0 or ny < 0 or nx >= _w or ny >= _h:
				continue
			var ni := ny * _w + nx
			if _solid[ni] == 1 or _dist[ni] < 0:
				continue
			if dx != 0 and dy != 0 and (_solid[cy * _w + nx] == 1 or _solid[ny * _w + cx] == 1):
				continue                                         # 不切墙角
			var score := _dist[ni] * 10 + (4 if dx != 0 and dy != 0 else 0)     # 斜着走略贵一点，路径更直
			if score < best:
				best = score
				bd = Vector2(dx, dy)
	if bd == Vector2.ZERO:
		return Vector2.ZERO
	var target := Vector2((_x0 + float(cx + int(bd.x)) + 0.5) * CELL, (_y0 + float(cy + int(bd.y)) + 0.5) * CELL)
	return (target - p).normalized()


## 视线是否通畅：沿线每 40px 取样，经过实心格就是被挡了
func los_clear(a: Vector2, b: Vector2) -> bool:
	if not ready:
		return true
	var d := a.distance_to(b)
	var n := int(d / 40.0)
	for k in range(1, n):
		var i := _idx(a.lerp(b, float(k) / float(n)))
		if i < 0 or _solid[i] == 1:
			return false
	return true
