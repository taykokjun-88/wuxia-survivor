class_name Town
extends Node2D
## 小镇（竹溪村）：可走动的像素风镇子。NPC 和建筑在 data 的 town 里定义；
## NPC 立绘来自 assets/town/npc/<sprite>.png，没有时画占位；建筑目前是程序绘制的像素风占位（等正式素材）。
## 本类只管「走动 / 碰撞 / 绘制 / 找最近的 NPC」；点开对话和各种界面由 main.gd 负责。

const TILE_T := 128                # 小镇地面瓦片的世界边长
const SPEED := 190.0
const NPC_REACH := 86.0          # 离 NPC 多近可以交谈
const PLAYER_R := 11.0

var player_pos := Vector2.ZERO
var facing := Vector2.DOWN
var input_move := Vector2.ZERO
var moving := false
var step_t := 0.0                # 脚步声计时
var time := 0.0

var _npc_meta: Dictionary = {}
var npcs: Array = []                  # [{id, name, title, pos, tex, building}]
var obstacles: Array[Rect2] = []      # 建筑 / 水井 / 摊位：不可穿过
var bounds := Rect2()
var map_art: MapArt
var sprite_anim: SpriteAnim
var hero_art: EnemyArt            # 村子专用的主角走路素材：hero_down / hero_up / hero_side（朝右，朝左时翻转）
var banner_font: Font
var building_art: Dictionary = {}    # 建筑 id → {tex, w, h, sign:[x, y, 宽]}（assets/town/buildings；没有素材的建筑用代码画）
var _school := ""
var _deco: Dictionary = {}           # 小镇装饰素材（树 / 灯笼柱 / 水井）：id → {tex, w, h}；没有素材时用代码画
var _decor_items: Array = []         # 预先整理好的自然林带与小景：[{y, kind, id, pos, s}]（统一参与 Y 排序）


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var b: Array = Data.town["bounds"]
	bounds = Rect2(float(b[0]), float(b[1]), float(b[2]) - float(b[0]), float(b[3]) - float(b[1]))
	map_art = MapArt.new()
	if not map_art.load_dir("res://assets/maps/town"):
		if not map_art.load_dir("res://assets/maps/black_wind"):
			map_art = null
	_load_deco()
	_load_buildings()
	var nmj: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/town/npc/meta.json")) if FileAccess.file_exists("res://assets/town/npc/meta.json") else null
	_npc_meta = nmj if nmj is Dictionary else {}
	set_school("fist")
	banner_font = Data.font_bold
	for n in Data.town["npcs"]:
		var d: Dictionary = (n as Dictionary).duplicate(true)
		var p: Array = d["pos"]
		d["pos"] = Vector2(float(p[0]), float(p[1]))
		var path := "res://assets/town/npc/%s.png" % str(d["sprite"])
		d["tex"] = load(path) if ResourceLoader.exists(path) else null
		var nm: Dictionary = _npc_meta.get(str(d["sprite"]), {})
		if not nm.is_empty():
			d["tw"] = float(nm["w"])        # 世界尺寸（贴图可以比它大，高清素材缩小显示）
			d["th"] = float(nm["h"])
		npcs.append(d)
		_add_building_obstacle(d)
	obstacles.append(Rect2(-38, -22, 76, 54))           # 中心古井（位于广场中心 0, 10）
	# 竹溪两岸护岸碰撞（仅允许从村口青石拱桥 x=-76..76 通行）
	obstacles.append(Rect2(bounds.position.x, 360.0, -78.0 - bounds.position.x, 58.0))
	obstacles.append(Rect2(78.0, 360.0, bounds.end.x - 78.0, 58.0))
	_build_decor_items()
	reset_player()


## 主角形象跟随流派：村子走路素材 + 战斗动画（后者只作回退）
func set_school(school_id: String) -> void:
	if not Data.schools.has(school_id):
		school_id = "fist"
	if _school == school_id:
		return
	_school = school_id
	var sd: Dictionary = Data.schools[school_id]
	sprite_anim = SpriteAnim.new()
	if not sprite_anim.load_dir(str(sd.get("sprite_dir", "res://assets/sprites/player"))):
		sprite_anim = null
	hero_art = EnemyArt.new()
	if hero_art.load_dir(str(sd.get("town_hero_dir", "res://assets/town/hero"))) == 0:
		hero_art = null
	queue_redraw()


func _load_deco() -> void:
	var path := "res://assets/town/deco/meta.json"
	if FileAccess.file_exists(path):
		var js: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if js is Dictionary:
			for id in js:
				var f := "res://assets/town/deco/%s" % str((js[id] as Dictionary)["file"])
				if ResourceLoader.exists(f):
					_deco[str(id)] = {"tex": load(f), "w": float(js[id]["w"]), "h": float(js[id]["h"])}
	# 复用高清水墨小景素材：翠竹、桃树、太湖石、石灯、药圃、竹匾、石桌、练功靶、炭火炉、兵器架
	var extras := {
		"bamboo":        ["res://assets/maps/taohua/props/bamboo.png",        92.0, 126.0],
		"peach_tree":    ["res://assets/maps/taohua/props/peach_tree.png",   128.0, 134.0],
		"taihu_rock":    ["res://assets/maps/taohua/props/taihu_rock.png",    74.0,  72.0],
		"stone_lantern": ["res://assets/maps/taohua/props/stone_lantern.png", 44.0,  78.0],
		"stone_table":   ["res://assets/maps/taohua/props/stone_table.png",   78.0,  62.0],
		"herb_bed":      ["res://assets/maps/taohua/props/herb_bed.png",      86.0,  64.0],
		"basket":        ["res://assets/maps/taohua/props/basket.png",        48.0,  56.0],
		"target":        ["res://assets/maps/taohua/props/target.png",        54.0,  72.0],
		"brazier":       ["res://assets/maps/guangming/props/brazier.png",    54.0,  82.0],
		"weapon_rack":   ["res://assets/maps/guangming/props/weapon_rack.png",82.0,  86.0],
	}
	for k in extras:
		var sp: Array = extras[k]
		if ResourceLoader.exists(str(sp[0])):
			_deco[k] = {"tex": load(str(sp[0])), "w": float(sp[1]), "h": float(sp[2])}


## 画一张装饰：脚底中心在 at，缩放 s（附柔和落地阴影）
func _draw_deco(id: String, at: Vector2, s: float = 1.0) -> void:
	if not _deco.has(id):
		return
	var d: Dictionary = _deco[id]
	var w := float(d["w"]) * s
	var h := float(d["h"]) * s
	draw_circle(Vector2(at.x, at.y + 1.0), minf(w * 0.28, 34.0), Color(0.05, 0.06, 0.04, 0.22))
	draw_texture_rect(d["tex"], Rect2(at.x - w * 0.5, at.y - h + 4.0, w, h), false)


func _load_buildings() -> void:
	var path := "res://assets/town/buildings/meta.json"
	if not FileAccess.file_exists(path):
		return
	var js: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not js is Dictionary:
		return
	for id in js:
		var d: Dictionary = js[id]
		var f := "res://assets/town/buildings/%s" % str(d["file"])
		if ResourceLoader.exists(f):
			building_art[str(id)] = {"tex": load(f), "w": int(d["w"]), "h": int(d["h"]), "sign": d.get("sign", [0, 0, 0]), "plaque": bool(d.get("plaque", false))}


func _building_base_y(n: Dictionary) -> float:
	var r := building_rect(n)
	return r.end.y + 4.0


## 建筑素材：底边落在建筑矩形底边，与前方 NPC 保持清晰门前庭院间距，绝不重叠
func _draw_building_art(n: Dictionary, r: Rect2) -> bool:
	var key := str((n["building"] as Dictionary).get("art", ""))
	if not building_art.has(key):
		return false
	var a: Dictionary = building_art[key]
	var w := float(a["w"])
	var h := float(a["h"])
	var pos: Vector2 = n["pos"]
	var base_y := r.end.y + 4.0
	var tl := Vector2(pos.x - w * 0.5, base_y - h)
	draw_rect(Rect2(tl.x + w * 0.08, base_y - 10.0, w * 0.84, 16.0), Color(0.04, 0.04, 0.03, 0.24))
	draw_texture_rect(a["tex"], Rect2(tl, Vector2(w, h)), false)
	var sg: Array = a["sign"]
	var sign_w := float(sg[2])
	var sx := tl.x + float(sg[0])
	var sy := tl.y + float(sg[1])
	var txt := str((n["building"] as Dictionary)["sign"])
	var fs := int(clampf(sign_w / maxf(2.0, float(txt.length())) * 0.9, 14.0, 24.0))
	if bool(a.get("plaque", false)):
		var pr := Rect2(sx - sign_w * 0.5 - 6.0, sy - fs * 0.5 - 4.0, sign_w + 12.0, fs + 12.0)
		draw_rect(pr, Color("#34210f", 0.94))
		draw_rect(pr, Color("#d4ab3c", 0.92), false, 2.0)
	draw_string_outline(banner_font, Vector2(sx - sign_w * 0.5, sy + fs * 0.35), txt, HORIZONTAL_ALIGNMENT_CENTER, sign_w, fs, 4, Color("#241406"))
	draw_string(banner_font, Vector2(sx - sign_w * 0.5, sy + fs * 0.35), txt, HORIZONTAL_ALIGNMENT_CENTER, sign_w, fs, Color("#ffe38a"))
	return true


func reset_player() -> void:
	var sp: Array = Data.town["spawn"]
	player_pos = Vector2(float(sp[0]), float(sp[1]))
	facing = Vector2.DOWN
	input_move = Vector2.ZERO


func building_rect(npc: Dictionary) -> Rect2:
	var bd: Dictionary = npc["building"]
	var pos: Vector2 = npc["pos"]
	if str(bd.get("kind", "")) == "none":
		return Rect2(pos, Vector2.ZERO)
	if str(bd.get("kind", "")) == "stall":
		return Rect2(pos.x - 66.0, pos.y - 82.0, 132.0, 38.0)
	var w := float(bd["w"])
	var h := float(bd["h"])
	return Rect2(pos.x - w * 0.5, pos.y - 66.0 - h, w, h)


func _add_building_obstacle(npc: Dictionary) -> void:
	if str((npc["building"] as Dictionary).get("kind", "")) == "none":
		return
	var r := building_rect(npc)
	var akey := str((npc["building"] as Dictionary).get("art", ""))
	if building_art.has(akey):
		var a: Dictionary = building_art[akey]
		var bw := float(a["w"])
		var bh := float(a["h"])
		var base_y := r.end.y + 4.0
		var pos0: Vector2 = npc["pos"]
		obstacles.append(Rect2(pos0.x - bw * 0.44, base_y - bh * 0.38, bw * 0.88, bh * 0.38))
		return
	if str((npc["building"] as Dictionary).get("kind", "")) == "stall":
		obstacles.append(r)
	else:
		obstacles.append(Rect2(r.position + Vector2(0, 40), r.size - Vector2(0, 40)))


func _blocked(p: Vector2) -> bool:
	if not bounds.grow(-PLAYER_R).has_point(p):
		return true
	for r in obstacles:
		if r.grow(PLAYER_R * 0.8).has_point(p):
			return true
	for n in npcs:
		if (n["pos"] as Vector2).distance_to(p) < 22.0:
			return true
	return false


func step(dt: float) -> void:
	time += dt
	var m := input_move
	if m.length() > 1.0:
		m = m.normalized()
	moving = m.length() > 0.1
	if moving:
		step_t -= dt
		if step_t <= 0.0:
			step_t = 0.36
			Sfx.play("footstep", 0.06, 0.0)
		facing = m.normalized()
		var d := m * SPEED * dt
		if not _blocked(player_pos + Vector2(d.x, 0)):
			player_pos.x += d.x
		if not _blocked(player_pos + Vector2(0, d.y)):
			player_pos.y += d.y
	queue_redraw()


## 最近的、在交谈范围内的 NPC；没有返回空字典
func near_npc() -> Dictionary:
	var best := {}
	var best_d := NPC_REACH
	for n in npcs:
		if str(n["id"]) == "smith" and not Save.is_smith_rescued():
			continue
		var d := (n["pos"] as Vector2).distance_to(player_pos)
		if d < best_d:
			best_d = d
			best = n
	return best


## 安全净空检测：确保任何树木/竹丛绝不会压在建筑、NPC 门前庭院、主道或溪流上
func _tree_spot_clear(p: Vector2) -> bool:
	if absf(p.x) < 105.0 and p.y > -330.0:
		return false                                   # 村口主大道 + 拱桥 + 广场中轴
	if p.distance_to(Vector2(0, 15)) < 215.0:
		return false                                   # 中心青石广场
	if absf(p.y - (390.0 + sin(p.x * 0.0038) * 16.0)) < 54.0:
		return false                                   # 竹溪河道与护岸
	for n in npcs:
		var np: Vector2 = n["pos"]
		if np.distance_to(p) < 95.0:
			return false                               # NPC 门前净空
		var bd: Dictionary = n["building"]
		if str(bd.get("kind", "")) != "none":
			var r := building_rect(n)
			var akey := str(bd.get("art", ""))
			if building_art.has(akey):
				var a: Dictionary = building_art[akey]
				var bw := float(a["w"])
				var bh := float(a["h"])
				var by := r.end.y + 4.0
				r = Rect2(np.x - bw * 0.5, by - bh * 0.65, bw, bh * 0.65)
			if r.grow(28.0).has_point(p):
				return false
	return true


## 整理自然聚落式园林：建筑院落小景 + 暖光灯笼 + 四角山林/翠竹/溪畔桃林（拒绝生硬直线排树）
func _build_decor_items() -> void:
	_decor_items.clear()
	var add_item := func(kind: String, id: String, pos: Vector2, s: float = 1.0) -> void:
		_decor_items.append({"y": pos.y, "kind": kind, "id": id, "pos": pos, "s": s})

	# 1. 各店铺庭院专属生活小景（均避开建筑本体与 NPC 站位）
	add_item.call("prop", "brazier", Vector2(-330, -172), 0.92)       # 铁匠铺东侧炭火炉（救回王铁匠后重燃）
	add_item.call("prop", "weapon_rack", Vector2(-585, -175), 0.90)   # 铁匠铺西侧兵器架
	add_item.call("prop", "herb_bed", Vector2(315, -172), 0.96)       # 药铺西侧药圃
	add_item.call("prop", "herb_bed", Vector2(588, -178), 0.92)       # 药铺东侧药圃
	add_item.call("prop", "basket", Vector2(548, -125), 0.95)         # 药铺门前晒药竹匾
	add_item.call("prop", "target", Vector2(-615, 200), 0.96)         # 武馆西侧演武箭靶
	add_item.call("prop", "weapon_rack", Vector2(-315, 195), 0.90)    # 武馆东侧兵器架
	add_item.call("prop", "taihu_rock", Vector2(-625, 130), 0.88)     # 武馆庭院太湖石
	add_item.call("prop", "stone_table", Vector2(-245, 275), 0.92)    # 茶摊旁石桌石凳
	add_item.call("prop", "peach_tree", Vector2(-278, 205), 0.96)     # 茶摊绿荫桃树
	add_item.call("prop", "stone_table", Vector2(318, 225), 0.92)     # 客栈门前石桌
	add_item.call("prop", "taihu_rock", Vector2(615, 195), 0.88)      # 客栈庭院太湖石
	add_item.call("prop", "taihu_rock", Vector2(-175, -345), 0.82)    # 驿站西侧太湖石
	add_item.call("prop", "taihu_rock", Vector2(175, -345), 0.82)     # 驿站东侧太湖石

	# 2. 暖光灯笼柱与桥头石灯笼（沿中轴大道、广场四角与街口）
	for lp in [
		Vector2(-108, -110), Vector2(108, -110),
		Vector2(-108, 145),  Vector2(108, 145),
		Vector2(-260, -110), Vector2(260, -110),
		Vector2(-260, 260),  Vector2(260, 260),
	]:
		add_item.call("lamp", "lamp", lp, 1.0)
	for sl in [Vector2(-94, 336), Vector2(94, 336), Vector2(-94, 456), Vector2(94, 456)]:
		add_item.call("prop", "stone_lantern", sl, 0.92)

	# 3. 自然聚落式翠竹林、老松与溪畔桃林（成簇错落分布，自动避让一切建筑与道路）
	var groves := [
		# 西北山林簇（铁匠铺后方与西侧）
		["tree", Vector2(-790, -565), 1.18], ["bamboo", Vector2(-725, -520), 1.12],
		["tree", Vector2(-650, -575), 1.02], ["bamboo", Vector2(-815, -455), 1.06],
		["tree", Vector2(-735, -405), 0.96], ["taihu_rock", Vector2(-690, -450), 0.88],
		["tree", Vector2(-805, -295), 1.08], ["bamboo", Vector2(-735, -245), 0.98],
		# 北岭竹影（驿站左右两翼，形成天然山水背景屏风）
		["bamboo", Vector2(-245, -555), 1.16], ["tree", Vector2(-330, -585), 1.12],
		["bamboo", Vector2(-195, -495), 1.04], ["bamboo", Vector2(245, -555), 1.16],
		["tree", Vector2(330, -585), 1.12],    ["bamboo", Vector2(195, -495), 1.04],
		# 东北药圃竹林（药铺后方与东侧）
		["tree", Vector2(655, -575), 1.04],   ["bamboo", Vector2(735, -530), 1.15],
		["tree", Vector2(805, -560), 1.16],   ["peach_tree", Vector2(730, -415), 1.02],
		["bamboo", Vector2(815, -445), 1.08], ["taihu_rock", Vector2(695, -455), 0.85],
		["bamboo", Vector2(760, -270), 1.05], ["tree", Vector2(815, -210), 1.00],
		# 东西坊间口袋园林（南北建筑之间）
		["bamboo", Vector2(-785, -35), 1.08], ["tree", Vector2(-725, 25), 0.95],
		["taihu_rock", Vector2(-695, 55), 0.82],
		["bamboo", Vector2(785, -35), 1.08],  ["peach_tree", Vector2(725, 25), 0.95],
		["taihu_rock", Vector2(695, 55), 0.82],
		# 西南 / 东南溪北树丛（武馆与客栈外侧）
		["tree", Vector2(-795, 215), 1.12],   ["bamboo", Vector2(-735, 275), 1.04],
		["tree", Vector2(795, 215), 1.12],    ["bamboo", Vector2(735, 275), 1.04],
		# 南岸竹溪风景带（村口牌坊两侧，夹道迎客）
		["peach_tree", Vector2(-215, 488), 1.02], ["bamboo", Vector2(-315, 520), 1.10],
		["tree", Vector2(-425, 505), 1.14],       ["bamboo", Vector2(-535, 535), 1.06],
		["tree", Vector2(-650, 515), 1.18],       ["bamboo", Vector2(-765, 530), 1.10],
		["taihu_rock", Vector2(-265, 455), 0.82],
		["peach_tree", Vector2(215, 488), 1.02],  ["bamboo", Vector2(315, 520), 1.10],
		["tree", Vector2(425, 505), 1.14],        ["bamboo", Vector2(535, 535), 1.06],
		["tree", Vector2(650, 515), 1.18],        ["bamboo", Vector2(765, 530), 1.10],
		["taihu_rock", Vector2(265, 455), 0.82],
	]
	for g in groves:
		var gkind: String = str(g[0])
		var gpos: Vector2 = g[1]
		var gscale: float = float(g[2])
		if not _tree_spot_clear(gpos):
			continue
		if gkind == "tree":
			add_item.call("tree", "tree", gpos, gscale)
		else:
			add_item.call("prop", gkind, gpos, gscale)


# ---------------------------------------------------------------------
# 绘制（地景 → 水溪拱桥 → 统一 Y 排序建筑/林木/人物 → 环境光影粒子）
# ---------------------------------------------------------------------

func _vis(p: Vector2, margin: float = 120.0) -> bool:
	return absf(p.x - player_pos.x) < 720.0 + margin and absf(p.y - player_pos.y) < 440.0 / Depth.tilt + margin


func _draw() -> void:
	_draw_ground()
	_draw_roads_and_plaza()
	_draw_creek()
	_draw_bridge()

	# 统一按脚底 Y 排序：建筑、古井、林木小景、牌坊、NPC、主角全部自然遮挡，绝无穿模
	var items: Array = []
	for n in npcs:
		if str((n["building"] as Dictionary).get("kind", "")) != "none":
			items.append({"y": _building_base_y(n), "kind": "building", "npc": n})
	items.append({"y": 24.0, "kind": "well"})
	items.append({"y": 468.0, "kind": "archway"})
	for di in _decor_items:
		if _vis(di["pos"], 150.0):
			items.append(di)
	for n in npcs:
		if str(n["id"]) == "smith" and not Save.is_smith_rescued():
			continue
		items.append({"y": (n["pos"] as Vector2).y, "kind": "npc", "npc": n})
	items.append({"y": player_pos.y, "kind": "player"})
	items.sort_custom(func(a, b): return float(a["y"]) < float(b["y"]))

	var near := near_npc()
	for it in items:
		match str(it["kind"]):
			"building":
				var bn: Dictionary = it["npc"]
				if _vis(bn["pos"], 300.0):
					var by := _building_base_y(bn)
					Depth.upright(self, Vector2((bn["pos"] as Vector2).x, by))
					_draw_building(bn)
					Depth.flat(self)
			"well":
				_draw_well()
			"archway":
				_draw_archway()
			"prop":
				_draw_prop(str(it["id"]), it["pos"], float(it["s"]))
				if str(it["id"]) == "brazier" and Save.is_smith_rescued() and _vis(it["pos"]):
					var bp: Vector2 = it["pos"]
					Depth.upright(self, bp)
					var fg := 0.24 + 0.10 * sin(time * 7.0)
					draw_circle(bp + Vector2(0, -45), 28.0, Color("#ff6a24", fg))
					draw_circle(bp + Vector2(0, -47), 12.0, Color("#ffd858", 0.65))
					Depth.flat(self)
			"lamp":
				_draw_lamp(it["pos"])
			"tree":
				_draw_tree(it["pos"], float(it["s"]))
			"npc":
				var nn: Dictionary = it["npc"]
				_draw_npc(nn, not near.is_empty() and near["id"] == nn["id"])
			"player":
				_draw_player()
	_draw_ambient()


func _tile_kind(cx: int, cy: int) -> int:
	## 底层自然草土无缝铺底（道路与广场改由平滑青石几何层绘制，彻底告别 128px 锯齿阶梯感）
	var c := Vector2(cx * TILE_T + TILE_T / 2, cy * TILE_T + TILE_T / 2)
	if (c - Vector2(-460, 225)).length() < 145.0:
		return 0                     # 武馆门前夯土演武坪
	if map_art != null and map_art.noise(cx * 0.14, cy * 0.14, 5) > 0.72:
		return 0
	return 2


func _draw_ground() -> void:
	if map_art == null:
		draw_rect(Rect2(player_pos - Vector2(960, 640 / Depth.tilt), Vector2(1920, 1280 / Depth.tilt)), Color("#5a523c"))
		return
	var x0 := int(floorf((player_pos.x - 780.0) / TILE_T))
	var x1 := int(floorf((player_pos.x + 780.0) / TILE_T))
	var y0 := int(floorf((player_pos.y - 480.0 / Depth.tilt) / TILE_T))
	var y1 := int(floorf((player_pos.y + 480.0 / Depth.tilt) / TILE_T))
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			var k := _tile_kind(cx, cy)
			var o := map_art._h(cx, cy, 77) & 7
			draw_texture_rect(map_art.ground_var[mini(k, map_art.ground_var.size() - 1)][o], Rect2(cx * TILE_T, cy * TILE_T, TILE_T, TILE_T), false)
	# 村界之外柔和林荫暗边（自然过渡，绝无生硬绿方块切边）
	var outer_col := Color(0.06, 0.10, 0.05, 0.42)
	draw_rect(Rect2(bounds.position.x - 500, bounds.position.y - 400, bounds.size.x + 1000, 390), outer_col)
	draw_rect(Rect2(bounds.position.x - 500, bounds.end.y + 10, bounds.size.x + 1000, 400), outer_col)
	draw_rect(Rect2(bounds.position.x - 500, bounds.position.y - 10, 490, bounds.size.y + 20), outer_col)
	draw_rect(Rect2(bounds.end.x + 10, bounds.position.y - 10, 490, bounds.size.y + 20), outer_col)


## 平滑青石大道、店铺庭院铺石与中心太极青石广场
func _draw_roads_and_plaza() -> void:
	var curb := Color("#544d3e", 0.55)
	var stone := Color("#8a8270", 0.72)
	var slab := Color("#a89f8a", 0.48)
	# 1. 南北主干青石大道（从村口直抵驿站）
	draw_rect(Rect2(-64.0, -345.0, 128.0, 905.0), curb)
	draw_rect(Rect2(-56.0, -340.0, 112.0, 895.0), stone)
	# 2. 北坊东西横街（连接铁匠铺与药铺）
	draw_rect(Rect2(-500.0, -172.0, 1000.0, 74.0), curb)
	draw_rect(Rect2(-494.0, -166.0, 988.0, 62.0), stone)
	# 3. 南坊东西横街（连接武馆、茶摊、老村长与客栈）
	draw_rect(Rect2(-510.0, 198.0, 1020.0, 76.0), curb)
	draw_rect(Rect2(-504.0, 204.0, 1008.0, 64.0), stone)
	# 4. 青石板路缝（细腻的石板砖块节奏）
	for sy in range(-320, 540, 28):
		if absf(float(sy) - 390.0) < 48.0:
			continue
		draw_line(Vector2(-52.0, float(sy)), Vector2(52.0, float(sy)), Color("#4a4336", 0.28), 1.5)
	for sx in range(-480, 481, 34):
		if absf(float(sx)) < 58.0:
			continue
		draw_line(Vector2(float(sx), -164.0), Vector2(float(sx), -106.0), Color("#4a4336", 0.25), 1.5)
		draw_line(Vector2(float(sx), 206.0), Vector2(float(sx), 266.0), Color("#4a4336", 0.25), 1.5)
	# 5. 各店铺门前整洁庭院石台（清晰托起建筑与 NPC 互动区域）
	for n in npcs:
		if str((n["building"] as Dictionary).get("kind", "")) == "none":
			continue
		var np: Vector2 = n["pos"]
		var cw := 196.0 if str((n["building"] as Dictionary).get("kind", "")) != "stall" else 132.0
		var pad := Rect2(np.x - cw * 0.5, np.y - 68.0, cw, 92.0)
		draw_rect(pad, Color("#6e6656", 0.58))
		draw_rect(pad.grow(-4.0), slab)
		draw_rect(pad, Color("#4a4336", 0.45), false, 2.0)
	# 6. 中心古井青石大广场（多层石环 + 辐射石纹）
	var pc := Vector2(0, 15)
	draw_circle(pc, 186.0, Color("#544d3e", 0.65))
	draw_circle(pc, 178.0, Color("#928a78", 0.84))
	draw_circle(pc, 152.0, Color("#a49b86", 0.55))
	draw_arc(pc, 178.0, 0.0, TAU, 64, Color("#d4c9ae", 0.42), 3.0)
	draw_arc(pc, 152.0, 0.0, TAU, 64, Color("#4e4638", 0.35), 2.0)
	draw_arc(pc, 84.0, 0.0, TAU, 48, Color("#d4c9ae", 0.35), 2.0)
	for k in 8:
		var ang := float(k) * TAU / 8.0
		draw_line(pc + Vector2.from_angle(ang) * 84.0, pc + Vector2.from_angle(ang) * 176.0, Color("#5a5244", 0.26), 1.5)


## 活水竹溪：横贯村南的蜿蜒碧溪，带浅滩卵石、碧玉水波、荷叶粉莲
func _draw_creek() -> void:
	var x_start := bounds.position.x - 180.0
	var x_end := bounds.end.x + 180.0
	var segs := 40
	var top_pts := PackedVector2Array()
	var bot_pts := PackedVector2Array()
	var bank_top := PackedVector2Array()
	var bank_bot := PackedVector2Array()
	for i in segs + 1:
		var t := float(i) / float(segs)
		var x := lerpf(x_start, x_end, t)
		var yc := 390.0 + sin(x * 0.0038) * 16.0
		top_pts.append(Vector2(x, yc - 29.0))
		bot_pts.append(Vector2(x, yc + 29.0))
		bank_top.append(Vector2(x, yc - 38.0))
		bank_bot.append(Vector2(x, yc + 38.0))
	var bank_poly := PackedVector2Array()
	var water_poly := PackedVector2Array()
	for p in bank_top: bank_poly.append(p)
	for i in range(bank_bot.size() - 1, -1, -1): bank_poly.append(bank_bot[i])
	for p in top_pts: water_poly.append(p)
	for i in range(bot_pts.size() - 1, -1, -1): water_poly.append(bot_pts[i])
	draw_colored_polygon(bank_poly, Color("#565a48", 0.78))
	draw_colored_polygon(water_poly, Color("#24606a", 0.94))
	for i in segs:
		var a := (top_pts[i] + bot_pts[i]) * 0.5
		var b := (top_pts[i + 1] + bot_pts[i + 1]) * 0.5
		draw_line(a, b, Color("#17444e", 0.78), 26.0)
	for k in 26:
		var rx := fposmod(float(k) * 78.0 + time * 24.0, x_end - x_start) + x_start
		var ry := 390.0 + sin(rx * 0.0038) * 16.0 + sin(float(k) * 2.7) * 14.0
		if _vis(Vector2(rx, ry), 40.0):
			var w := 18.0 + 10.0 * sin(time * 2.2 + float(k))
			draw_line(Vector2(rx - w * 0.5, ry), Vector2(rx + w * 0.5, ry), Color("#c2f4ee", 0.44), 2.2)
	# 溪畔荷叶与粉莲点缀
	for lx in [-640.0, -450.0, -260.0, 215.0, 415.0, 620.0]:
		var ly := 390.0 + sin(lx * 0.0038) * 16.0 + (11.0 if int(lx) % 2 == 0 else -11.0)
		if _vis(Vector2(lx, ly), 30.0):
			draw_circle(Vector2(lx, ly), 11.5, Color("#2b7646", 0.92))
			draw_circle(Vector2(lx + 11.0, ly + 4.5), 7.5, Color("#3a8e56", 0.88))
			if int(absf(lx)) % 3 == 0:
				draw_circle(Vector2(lx + 2.0, ly - 2.0), 4.2, Color("#f7a8b8", 0.95))
				draw_circle(Vector2(lx + 2.0, ly - 2.0), 1.8, Color("#ffe478", 0.95))


## 村口青石拱桥（横跨竹溪）
func _draw_bridge() -> void:
	var br := Rect2(-76.0, 342.0, 152.0, 96.0)
	if not _vis(br.get_center(), 120.0):
		return
	# 桥影落水
	draw_rect(Rect2(br.position.x + 8.0, br.position.y + 10.0, br.size.x, br.size.y), Color(0.02, 0.08, 0.10, 0.34))
	# 桥面青石板与高光中脊
	draw_rect(br, Color("#9c9482"))
	draw_rect(Rect2(br.position.x + 12.0, br.position.y + 28.0, br.size.x - 24.0, br.size.y - 56.0), Color("#b4ac98", 0.45))
	draw_rect(br, Color("#4a4234"), false, 2.5)
	for i in 8:
		var sy := br.position.y + 8.0 + float(i) * 11.5
		draw_line(Vector2(br.position.x + 10.0, sy), Vector2(br.end.x - 10.0, sy), Color("#6e6656", 0.65), 1.8)
	# 左右雕花汉白玉石栏杆 + 望柱石狮墩
	for sx in [br.position.x - 3.0, br.end.x - 9.0]:
		draw_rect(Rect2(sx, br.position.y - 5.0, 12.0, br.size.y + 10.0), Color("#c8bfa8"))
		draw_rect(Rect2(sx, br.position.y - 5.0, 12.0, br.size.y + 10.0), Color("#585042"), false, 1.5)
		for py in [br.position.y - 4.0, br.position.y + 44.0, br.end.y - 4.0]:
			draw_rect(Rect2(sx - 2.0, py - 5.0, 16.0, 13.0), Color("#e2d8c2"))
			draw_rect(Rect2(sx - 2.0, py - 5.0, 16.0, 13.0), Color("#585042"), false, 1.5)


## 村口飞檐迎客牌坊（立于桥南，飞檐翘角 + 朱漆立柱 + 轻晃红灯笼）
func _draw_archway() -> void:
	var c := Vector2(0, 468)
	if not _vis(c, 180.0):
		return
	Depth.upright(self, c)
	# 抱鼓石底座与朱漆立柱
	for sx in [-80.0, 70.0]:
		draw_circle(Vector2(sx + 5.0, c.y + 2.0), 12.0, Color(0, 0, 0, 0.24))
		draw_rect(Rect2(sx - 4.0, c.y - 10.0, 18.0, 14.0), Color("#9e9684"))
		draw_rect(Rect2(sx - 4.0, c.y - 10.0, 18.0, 14.0), Color("#4e4638"), false, 1.5)
		draw_rect(Rect2(sx, c.y - 102.0, 10.0, 94.0), Color("#6e2a1a"))
		draw_rect(Rect2(sx + 2.0, c.y - 102.0, 3.0, 94.0), Color("#8f3b26"))
	# 横梁与斗拱
	draw_rect(Rect2(-84.0, c.y - 94.0, 168.0, 10.0), Color("#4a2414"))
	draw_rect(Rect2(-76.0, c.y - 74.0, 152.0, 6.0), Color("#5c2e18"))
	# 飞檐翘角青瓦顶（梯形飞檐）
	var eave1 := PackedVector2Array([
		Vector2(-108.0, c.y - 94.0), Vector2(108.0, c.y - 94.0),
		Vector2(92.0, c.y - 110.0),  Vector2(-92.0, c.y - 110.0),
	])
	var eave2 := PackedVector2Array([
		Vector2(-74.0, c.y - 110.0), Vector2(74.0, c.y - 110.0),
		Vector2(56.0, c.y - 124.0),  Vector2(-56.0, c.y - 124.0),
	])
	draw_colored_polygon(eave1, Color("#243d3b"))
	draw_polyline(eave1, Color("#152422"), 2.0)
	draw_colored_polygon(eave2, Color("#30524e"))
	draw_polyline(eave2, Color("#d4aa3a", 0.65), 1.5)
	# 金边黑漆「竹溪村」匾额
	draw_rect(Rect2(-50.0, c.y - 90.0, 100.0, 28.0), Color("#20130a", 0.96))
	draw_rect(Rect2(-50.0, c.y - 90.0, 100.0, 28.0), Color("#e2b84a"), false, 2.0)
	draw_string_outline(banner_font, Vector2(-50.0, c.y - 70.0), "竹溪村", HORIZONTAL_ALIGNMENT_CENTER, 100.0, 18, 4, Color("#140a02"))
	draw_string(banner_font, Vector2(-50.0, c.y - 70.0), "竹溪村", HORIZONTAL_ALIGNMENT_CENTER, 100.0, 18, Color("#ffe896"))
	# 檐下微晃红灯笼
	var sway := sin(time * 2.1) * 2.5
	for lx in [-68.0, 68.0]:
		var lp := Vector2(lx + sway, c.y - 76.0)
		draw_line(Vector2(lx, c.y - 86.0), lp, Color("#3a2410"), 1.5)
		draw_circle(lp, 16.0, Color("#ff9838", 0.16 + 0.05 * sin(time * 3.2 + lx)))
		draw_circle(lp, 6.5, Color("#cc3422"))
		draw_circle(lp + Vector2(-1.5, -1.5), 2.5, Color("#ffd678", 0.85))
	Depth.flat(self)


## 像素风「圆」：用整行矩形堆出来，保持硬边
func _px_circle(c: Vector2, r: float, col: Color, step: float = 4.0) -> void:
	var y := -r
	while y <= r:
		var half := sqrt(maxf(0.0, r * r - y * y))
		var hw := floorf(half / step) * step
		if hw > 0.0:
			draw_rect(Rect2(c.x - hw, c.y + y, hw * 2.0, step), col)
		y += step


func _draw_well() -> void:
	var c := Vector2(0, 15)
	if not _vis(c):
		return
	if _deco.has("well"):
		Depth.upright(self, c)
		_draw_deco("well", c + Vector2(0, 10), 1.0)
		Depth.flat(self)
		return
	_px_circle(c + Vector2(0, 8), 38.0, Color(0, 0, 0, 0.22))
	_px_circle(c, 32.0, Color("#6e6a62"))
	_px_circle(c, 26.0, Color("#8e8a80"))
	_px_circle(c, 18.0, Color("#2a4a6a"))


func _draw_prop(id: String, at: Vector2, s: float = 1.0) -> void:
	if not _vis(at, 110.0) or not _deco.has(id):
		return
	Depth.upright(self, at)
	_draw_deco(id, at, s)
	Depth.flat(self)


## 环境动态粒子：随风轻飘的翠竹叶 + 暖金流萤
func _draw_ambient() -> void:
	for i in 18:
		var fi := float(i)
		var lx := fposmod(fi * 97.0 + time * (16.0 + float(i % 4) * 5.0), bounds.size.x) + bounds.position.x
		var ly := fposmod(fi * 73.0 + time * (10.0 + float(i % 3) * 4.0) + sin(time * 1.8 + fi) * 16.0, bounds.size.y) + bounds.position.y
		var p := Vector2(lx, ly)
		if _vis(p, 40.0):
			var ang := time * 1.4 + fi
			var d := Vector2.from_angle(ang) * 5.5
			draw_line(p - d, p + d, Color("#62b058", 0.58), 2.2)
	for j in 14:
		var fj := float(j)
		var fx := sin(time * 0.45 + fj * 1.7) * 620.0
		var fy := 385.0 + cos(time * 0.65 + fj * 2.3) * 85.0
		var fp := Vector2(fx, fy)
		if _vis(fp, 40.0):
			var a := 0.35 + 0.45 * absf(sin(time * 2.4 + fj))
			draw_circle(fp, 6.5, Color("#ffe066", a * 0.26))
			draw_circle(fp, 2.2, Color("#fff6b8", a))


func _draw_lamp(at: Vector2) -> void:
	if _deco.has("lamp"):
		Depth.upright(self, at)
		var glow0 := 0.16 + 0.06 * sin(time * 3.0 + at.x)
		_px_circle(at + Vector2(0, -50), 26.0, Color("#ffb040", glow0))
		_draw_deco("lamp", at, 1.0)
		Depth.flat(self)
		return
	Depth.upright(self, at)
	draw_rect(Rect2(at.x - 3, at.y - 58, 6, 58), Color("#4a3320"))
	draw_rect(Rect2(at.x - 12, at.y - 62, 24, 8), Color("#3a2a18"))
	var glow := 0.18 + 0.06 * sin(time * 3.0 + at.x)
	_px_circle(at + Vector2(0, -34), 22.0, Color("#ffb040", glow))
	draw_rect(Rect2(at.x - 8, at.y - 50, 16, 20), Color("#c2452d"))
	draw_rect(Rect2(at.x - 8, at.y - 50, 16, 4), Color("#8a2a1a"))
	draw_rect(Rect2(at.x - 8, at.y - 34, 16, 4), Color("#8a2a1a"))
	draw_rect(Rect2(at.x - 4, at.y - 46, 5, 12), Color("#ffd070"))
	Depth.flat(self)


func _draw_tree(at: Vector2, s: float) -> void:
	if _deco.has("tree_a"):
		Depth.upright(self, at)
		var variants := ["tree_a", "tree_b", "tree_c"]
		var vid: String = variants[absi(int(at.x * 0.37 + at.y * 0.91)) % 3]
		_draw_deco(vid if _deco.has(vid) else "tree_a", at, s * 0.92)
		Depth.flat(self)
		return
	Depth.upright(self, at)
	_px_circle(at + Vector2(0, 4), 16.0 * s, Color(0, 0, 0, 0.2))
	draw_rect(Rect2(at.x - 5 * s, at.y - 22 * s, 10 * s, 26 * s), Color("#4a3320"))
	_px_circle(at + Vector2(0, -42 * s), 28.0 * s, Color("#2f5a2a"))
	_px_circle(at + Vector2(-8 * s, -50 * s), 20.0 * s, Color("#3f7a3a"))
	_px_circle(at + Vector2(10 * s, -38 * s), 14.0 * s, Color("#4f8a44"))
	_px_circle(at + Vector2(-12 * s, -56 * s), 8.0 * s, Color("#78b060"))
	Depth.flat(self)


func _draw_building(n: Dictionary) -> void:
	var bd: Dictionary = n["building"]
	if str(bd.get("kind", "")) == "none":
		return
	var r := building_rect(n)
	if _draw_building_art(n, r):
		return
	if str(bd.get("kind", "")) == "stall":
		_draw_stall(n, r)
		return
	var wall := Color(str(bd["wall"]))
	var roof := Color(str(bd["roof"]))
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var roof_h := 52.0
	# 阴影
	draw_rect(Rect2(x + 8, y + h - 6, w, 14), Color(0, 0, 0, 0.2))
	# 墙：木板纹
	draw_rect(Rect2(x + 10, y + roof_h - 8, w - 20, h - roof_h + 8), wall)
	var plank := 0
	var px := x + 10.0
	while px < x + w - 10.0:
		draw_rect(Rect2(px, y + roof_h - 8, 2, h - roof_h + 8), wall.darkened(0.25))
		px += 14.0
		plank += 1
	draw_rect(Rect2(x + 10, y + h - 14, w - 20, 14), Color("#6e6a62"))         # 石基
	draw_rect(Rect2(x + 10, y + h - 14, w - 20, 3), Color("#8e8a80"))
	draw_rect(Rect2(x + 10, y + roof_h - 8, 6, h - roof_h + 8), wall.darkened(0.4))     # 立柱
	draw_rect(Rect2(x + w - 16, y + roof_h - 8, 6, h - roof_h + 8), wall.darkened(0.4))
	# 门
	var dw := 40.0
	var dh := 56.0
	var dx := x + w * 0.5 - dw * 0.5
	draw_rect(Rect2(dx - 4, y + h - 14 - dh - 4, dw + 8, dh + 4), Color("#3a2410"))
	draw_rect(Rect2(dx, y + h - 14 - dh, dw, dh), Color("#241608"))
	draw_rect(Rect2(dx + dw * 0.5 - 1, y + h - 14 - dh, 2, dh), Color("#3a2410"))
	# 窗（格子窗）
	for wx in [x + 28.0, x + w - 28.0 - 34.0]:
		draw_rect(Rect2(wx - 3, y + h - 70, 40, 34), Color("#3a2410"))
		draw_rect(Rect2(wx, y + h - 67, 34, 28), Color("#e8c880", 0.85))
		draw_rect(Rect2(wx + 16, y + h - 67, 2, 28), Color("#3a2410"))
		draw_rect(Rect2(wx, y + h - 55, 34, 2), Color("#3a2410"))
	# 屋顶：一层层梯形瓦片
	var rows := int(roof_h / 8.0)
	for i in rows:
		var inset := float(rows - 1 - i) * 6.0
		var col := roof if i % 2 == 0 else roof.darkened(0.18)
		draw_rect(Rect2(x - 12 + inset, y + i * 8, w + 24 - inset * 2.0, 8), col)
		draw_rect(Rect2(x - 12 + inset, y + i * 8 + 6, w + 24 - inset * 2.0, 2), roof.darkened(0.45))
	draw_rect(Rect2(x - 12 + 6.0 * float(rows - 1), y, w + 24 - 12.0 * float(rows - 1), 4), roof.lightened(0.3))     # 屋脊
	# 招牌
	var sign_rect := Rect2(x + w * 0.5 - 46.0, y + roof_h - 2.0, 92, 26)
	draw_rect(sign_rect.grow(3), Color("#2a1a08"))
	draw_rect(sign_rect, Color("#6b3a2a"))
	draw_string_outline(banner_font, sign_rect.position + Vector2(0, 20), str(bd["sign"]), HORIZONTAL_ALIGNMENT_CENTER, sign_rect.size.x, 20, 4, Color("#2a1a08"))
	draw_string(banner_font, sign_rect.position + Vector2(0, 20), str(bd["sign"]), HORIZONTAL_ALIGNMENT_CENTER, sign_rect.size.x, 20, Color("#f0c050"))


func _draw_stall(n: Dictionary, r: Rect2) -> void:
	var x := r.position.x
	var y := r.position.y
	draw_rect(Rect2(x + 6, y + r.size.y - 4, r.size.x, 12), Color(0, 0, 0, 0.2))
	# 遮阳伞（竹布条纹）
	for i in 8:
		draw_rect(Rect2(x - 8 + i * 17, y - 34, 17, 20), Color("#c2452d") if i % 2 == 0 else Color("#e8dcc0"))
	draw_rect(Rect2(x - 8, y - 16, 136, 4), Color("#8a2a1a"))
	draw_rect(Rect2(x + 2, y - 12, 4, r.size.y + 12), Color("#5a3f22"))
	draw_rect(Rect2(x + r.size.x - 6, y - 12, 4, r.size.y + 12), Color("#5a3f22"))
	# 桌子 + 书堆
	draw_rect(Rect2(x, y + 10, r.size.x, 20), Color("#7a5a3a"))
	draw_rect(Rect2(x, y + 10, r.size.x, 4), Color("#9a7a52"))
	for i in 4:
		draw_rect(Rect2(x + 10 + i * 26, y + 2, 20, 8), [Color("#3a5a8a"), Color("#8a3a2a"), Color("#d8c890"), Color("#3a6a4a")][i])
	draw_string_outline(banner_font, Vector2(x, y - 40), str((n["building"] as Dictionary)["sign"]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, 4, Color("#2a1a08"))
	draw_string(banner_font, Vector2(x, y - 40), str((n["building"] as Dictionary)["sign"]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color("#f0c050"))


func _draw_npc(n: Dictionary, near: bool) -> void:
	var pos: Vector2 = n["pos"]
	Depth.shadow(self, pos + Vector2(0, 1), 34.0)
	Depth.upright(self, pos)
	var kk := Depth.persp(pos.y)
	var tex: Texture2D = n["tex"]
	var top := pos.y - 62.0
	if tex != null:
		var sz := Vector2(float(n["tw"]), float(n["th"])) if n.has("tw") else tex.get_size()
		# 呼吸：以脚底为支点，身体极轻微地胀缩，NPC 才不会像贴在地上的纸片
		var breathe := 1.0 + 0.018 * sin(time * 2.2 + pos.x * 0.02)
		draw_set_transform(pos + Vector2(0, 4), 0.0, Vector2((2.0 - breathe) * kk, breathe * kk / Depth.tilt))
		draw_texture_rect(tex, Rect2(-sz.x * 0.5, -sz.y, sz.x, sz.y), false)
		Depth.upright(self, pos)
		top = pos.y - sz.y - 8.0
	else:
		draw_rect(Rect2(pos.x - 10, pos.y - 44, 20, 44), Color("#8a6a45"))
	var label := str(n["name"])
	draw_string_outline(banner_font, Vector2(pos.x - 60, top), label, HORIZONTAL_ALIGNMENT_CENTER, 120, 16, 4, Color(0, 0, 0, 0.85))
	draw_string(banner_font, Vector2(pos.x - 60, top), label, HORIZONTAL_ALIGNMENT_CENTER, 120, 16, Color("#f3ead2"))
	if near:
		var bob2 := sin(time * 6.0) * 2.0
		var bp := Vector2(pos.x, top - 22.0 + bob2)
		draw_rect(Rect2(bp.x - 44, bp.y - 14, 88, 22), Color("#1c1812", 0.88))
		draw_rect(Rect2(bp.x - 44, bp.y - 14, 88, 22), Color("#c9a227"), false, 2.0)
		draw_string(banner_font, Vector2(bp.x - 44, bp.y + 3), "点「交谈」" if GameHud.touch_mode else "[E] 交谈", HORIZONTAL_ALIGNMENT_CENTER, 88, 14, Color("#f3ead2"))
	elif Story.npc_has_alert(str(n["id"])):
		var bob3 := sin(time * 5.0 + pos.x * 0.03) * 3.0
		var ap := Vector2(pos.x, top - 24.0 + bob3)
		draw_circle(ap, 13.0, Color("#241908", 0.92))
		draw_arc(ap, 13.0, 0.0, TAU, 24, Color("#ffd448"), 2.2)
		draw_string(banner_font, Vector2(ap.x - 12.0, ap.y + 7.0), "！", HORIZONTAL_ALIGNMENT_CENTER, 24, 18, Color("#ffe466"))
	Depth.flat(self)


func _draw_player() -> void:
	var bob := Depth.bob(time, 2.0, 12.0) if moving else 0.0
	Depth.shadow(self, player_pos + Vector2(0, 3), 30.0, bob)
	if hero_art != null:
		# 村子专用素材：按朝向选 正面 / 背面 / 侧面；站着不动时停在第一帧
		var key := "hero_side"
		if absf(facing.y) > absf(facing.x):
			key = "hero_down" if facing.y > 0.0 else "hero_up"
		if hero_art.has(key):
			var lean := 0.06 * signf(facing.x) if (moving and key == "hero_side") else 0.0
			hero_art.draw(self, key, time if moving else 0.0, player_pos + Vector2(0, 4.0 - bob), facing.x < 0.0 and key == "hero_side", Color.WHITE, lean, 1.0 + (0.025 * sin(time * 24.0) if moving else 0.0))
			return
	if sprite_anim != null:
		if sprite_anim.draw(self, "walk" if moving else "idle", time, player_pos + Vector2(0, 14.0 - bob), facing.x < 0.0, Color.WHITE, Data.T("player_zoom")):
			return
	draw_circle(player_pos + Vector2(0, -14), 10.0, Color("#3aa6a0"))
