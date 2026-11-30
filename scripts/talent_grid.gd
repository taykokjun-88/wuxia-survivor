class_name TalentGrid
extends TalentTree
## 按流派的 RO 式天赋树（目前只有武者）：三个框并排；每个框 4 列——前 3 列是该系 3 个招式各自的专属天赋链（带箭头连线），第 4 列是通用数值链，
## 巅峰在最下方居中。节点有「前置」（≥1 点 / 点满）和「层门槛」（本系其余节点已投入点数），都满足才能点。左键加点、右键减点。
## 数据：data/talent_trees.json（由 tools/gen_talent_trees.py 生成）；校验：Talents / 后端 Code.gs。

const G_BOX_W := 404.0          # 三个框的总宽（保持原来的整体尺寸）
const G_TABS_H := 54.0          # 顶部「刚 / 柔 / 灵」页签条
const G_CARD_HEAD := 30.0       # 每张招式链卡片的标题行
const G_ROW := 42.0             # 每一层的行高（层 1~8）
const G_PEAK_H := 64.0          # 卡片下方的「巅峰」区
const G_ICON := 32.0
const G_STRIP := 52.0           # 最下方的「极意」条
const G_PAD := 6.0
const G_CGAP := 8.0
const CHIP_H := 38.0

var _tree: Dictionary = {}
var _ji_id := ""
var _gate_nodes: Dictionary = {}
var cur_bi := 0                  # 当前页：0 / 1 / 2 = 按 _order() 的第几个系

var _states: Dictionary = {}     # 节点状态缓存：判断「能不能点」要把整套加点重新校验一遍，很贵，只在加点变化时重算（原来每帧每个节点都算，天赋页会卡、音乐也被拖得不流畅）
var _dirty := true
var _redraw_acc := 0.0
var _ripple_id := ""             # 刚加点的节点：画一圈波纹 + 火花
var _ripple_t := 9.0
var _page_tween: Tween
var _gray: Dictionary = {}
var _skin: Dictionary = {}            # 职业皮肤：{tex:{状态→贴图}, geom:{...}, card: StyleBoxTexture}；没有素材就是空，走原来的程序画法
var _col_ids: Dictionary = {}         # 分支 → 列号 → 该列节点（按层从上到下），用于均分高度       # 图标 → 灰度小图（锁定的节点用灰色，只有可点 / 已点的才有颜色）


func _ready() -> void:
	super._ready()
	custom_minimum_size = grid_size()
	changed.connect(func() -> void:
		_dirty = true
		if hover_id != "" and _all.has(hover_id):
			_ripple_id = hover_id
			_ripple_t = 0.0)


## 动画只有可点节点的呼吸边框：每 0.1 秒重画一次就够，不必每帧
func _process(dt: float) -> void:
	if visible:
		time_acc += dt
		_ripple_t += dt
		_redraw_acc += dt
		if _redraw_acc >= 0.1 or _ripple_t < 0.7:
			_redraw_acc = 0.0
			queue_redraw()


func setup(school_id: String) -> void:
	school = school_id
	_tree = Talents.tree(school_id)
	_all = Talents.nodes(school_id)
	_ji_id = str(_tree.get("ji", {}).get("id", ""))
	_states.clear()
	_dirty = true
	cur_bi = 0
	bgs.clear()
	for b in _tree.get("branches", {}):
		bgs[b] = _load_bg(b)
	_load_skin(school_id)
	_build_col_cache()


func _load_skin(sc: String) -> void:
	_skin = {}
	var dir := "res://assets/ui/skin/%s/" % sc
	if not FileAccess.file_exists(dir + "geom.json"):
		return
	var gj: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir + "geom.json"))
	if not gj is Dictionary:
		return
	var texs := {}
	for st in ["locked", "open", "ranked", "maxed", "cap", "peak"]:
		var path := dir + "plaque_%s.png" % st
		if not ResourceLoader.exists(path):
			return
		texs[st] = load(path)
	var sb := StyleBoxTexture.new()
	if ResourceLoader.exists(dir + "card_frame.png"):
		sb.texture = load(dir + "card_frame.png")
		sb.texture_margin_left = 19
		sb.texture_margin_right = 19
		sb.texture_margin_top = 19
		sb.texture_margin_bottom = 19
		sb.draw_center = false
	_skin = {"tex": texs, "geom": gj, "card": sb if sb.texture != null else null}


func _build_col_cache() -> void:
	_col_ids.clear()
	for id in _all:
		var n: Dictionary = _all[id]
		if str(n["branch"]) == "ji" or bool(n.get("peak", false)):
			continue
		var b := str(n["branch"])
		if not _col_ids.has(b):
			_col_ids[b] = {}
		var ci := int(float(n["col"]))
		if not (_col_ids[b] as Dictionary).has(ci):
			_col_ids[b][ci] = []
		(_col_ids[b][ci] as Array).append(id)
	for b in _col_ids:
		for ci in _col_ids[b]:
			(_col_ids[b][ci] as Array).sort_custom(func(x, y) -> bool: return float(_all[x]["row"]) < float(_all[y]["row"]))


static func grid_w() -> float:
	return G_BOX_W * 3.0 + GAP * 2.0


## 页面（页签 + 卡片区 + 巅峰区）的高度
static func grid_h() -> float:
	return G_TABS_H + 6.0 + G_CARD_HEAD + G_ROW * 8.0 + 10.0 + G_PEAK_H


static func grid_size() -> Vector2:
	return Vector2(grid_w(), grid_h() + G_STRIP)


## 三页从左到右的顺序（默认 刚 / 柔 / 灵；剑客是 刚 / 灵 / 柔，灵系在中间）
func _order() -> Array:
	return _tree.get("order", ["gang", "rou", "ling"])


func _bi(branch: String) -> int:
	return _order().find(branch)


func _cur_branch() -> String:
	return str(_order()[clampi(cur_bi, 0, 2)])


## 当前页的列数（武者 / 刀客 / 杨家将都是 4 列；剑客「灵」系 6 列）
func _ncols(bi: int) -> int:
	var b: String = _order()[bi]
	return int((_tree["branches"][b]["cols"] as Array).size())


func _card_w(bi: int) -> float:
	var n := _ncols(bi)
	return (grid_w() - G_PAD * 2.0 - G_CGAP * float(n - 1)) / float(n)


func _card_x(bi: int, ci: int) -> float:
	return G_PAD + float(ci) * (_card_w(bi) + G_CGAP)


func _cards_top() -> float:
	return G_TABS_H + 6.0


## 皮肤模式下终极牌匾的主体高度 / 其余牌匾的最大高度
const SK_CAP_H := 50.0
const SK_MAX_H := 52.0
const SK_MIN_H := 30.0


func _skin_on() -> bool:
	return not _skin.is_empty()


## 终极节点（每列最后一个）固定在卡片底部的同一水平线上；其余节点在它上方按列均分高度
func _cap_cy() -> float:
	return _cards_top() + G_CARD_HEAD + G_ROW * 8.0 - SK_CAP_H * 0.5 - 6.0


func _col_slot(n: Dictionary) -> Array:
	## 返回 [中心 y, 该列普通节点之间的间距]
	var b := str(n["branch"])
	var ci := int(float(n["col"]))
	var ids: Array = (_col_ids.get(b, {}) as Dictionary).get(ci, [])
	var idx := ids.find(str(n["id"])) if n.has("id") else -1
	if idx < 0:
		for k in ids.size():
			if _all[ids[k]] == n:
				idx = k
	var cnt := ids.size()
	var top := _cards_top() + G_CARD_HEAD + 6.0
	var last_cap: bool = cnt > 0 and bool(_all[ids[cnt - 1]].get("cap", false))
	if last_cap and idx == cnt - 1:
		return [_cap_cy(), 0.0]
	var m := maxi(1, cnt - 1) if last_cap else maxi(1, cnt)          # 参与均分的普通节点数（有的列没有终极，如剑客「通用」链）
	var bottom := (_cap_cy() - SK_CAP_H * 0.5 - 12.0) if last_cap else (_cap_cy() + SK_CAP_H * 0.5)
	var sp := (bottom - top) / float(m)
	return [top + sp * (float(idx) + 0.5), sp]


## 节点中心；「巅峰」放在卡片区下方正中
func g_pos(n: Dictionary) -> Vector2:
	var bi := _bi(str(n["branch"]))
	if bool(n.get("peak", false)):
		return Vector2(grid_w() * 0.5, _cards_top() + G_CARD_HEAD + G_ROW * 8.0 + 10.0 + G_PEAK_H * 0.5)
	var ci := int(float(n["col"]))
	return Vector2(_card_x(bi, ci) + _card_w(bi) * 0.5, float(_col_slot(n)[0]))


## 节点的「主体」矩形（点击命中、连线用）
func g_chip(n: Dictionary) -> Rect2:
	var c := g_pos(n)
	var bi := _bi(str(n["branch"]))
	var peak := bool(n.get("peak", false))
	var cap := bool(n.get("cap", false))
	if _skin_on():
		var gm: Dictionary = _skin["geom"]
		var bb: Array = gm["bbox"]
		var bw := float(bb[2]) - float(bb[0])
		var bh := float(bb[3]) - float(bb[1])
		if peak or cap:                                # 终极 / 巅峰：等比缩放，不拉伸（有冠饰和羽翼）
			var th := SK_CAP_H if cap else 52.0
			var sc := th / bh
			var w := minf(bw * sc, _card_w(bi) - 30.0 if cap else 400.0)
			sc = w / bw
			return Rect2(c - Vector2(w, bh * sc) * 0.5, Vector2(w, bh * sc))
		var sp: float = float(_col_slot(n)[1])
		var h := clampf(sp * 0.9, SK_MIN_H, SK_MAX_H)
		var w2 := _card_w(bi) - 44.0                    # 两侧留出卡片框的厚度
		return Rect2(c - Vector2(w2, h) * 0.5, Vector2(w2, h))
	var w := _card_w(bi) - 14.0
	var h := CHIP_H
	if peak:
		w = 340.0
		h = 46.0
	elif cap:
		h = CHIP_H + 4.0
	return Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h))


func g_ji_pos() -> Vector2:
	return Vector2(grid_size().x * 0.5, grid_h() + G_STRIP * 0.5 + 2.0)


func node_at(p: Vector2) -> String:
	if p.distance_to(g_ji_pos()) < 34.0:
		return _ji_id
	var b := _cur_branch()
	for id in _all:
		var n: Dictionary = _all[id]
		if str(n["branch"]) != b:
			continue
		if g_chip(n).has_point(p):
			return id
	return ""


func ji_unlocked() -> bool:
	return Talents.spent(work, school) - int(work.get(_ji_id, 0)) >= Talents.ji_need()


func _branch_sum(branch: String, except: String = "") -> int:
	var s := 0
	for id in _all:
		if _all[id]["branch"] == branch and id != except:
			s += int(work.get(id, 0))
	return s


## 节点还差什么（用于说明文字）；空串 = 条件都满足
func lacks(id: String) -> String:
	var n: Dictionary = _all[id]
	if n["branch"] == "ji":
		return "" if ji_unlocked() else "本流派其余节点要先投满 %d 点（现在 %d）" % [Talents.ji_need(), Talents.spent(work, school)]
	var out: Array[String] = []
	var bsum := _branch_sum(str(n["branch"]), id)
	if bsum < int(n["gate"]):
		out.append("本系其余节点要先投入 %d 点（现在 %d）" % [int(n["gate"]), bsum])
	for rq in n.get("req", []):
		var rid := str(rq[0])
		var have := int(work.get(rid, 0))
		var need := int(_all[rid]["max"]) if rq[1] == "full" else 1
		if have < need:
			out.append("前置「%s」要%s（现在 %d/%d）" % [_all[rid]["name"], "点满" if rq[1] == "full" else "至少 1 点", have, int(_all[rid]["max"])])
	if bool(n.get("peak", false)):
		var has_cap := false
		for id2 in _all:
			if _all[id2]["branch"] == n["branch"] and bool(_all[id2].get("cap", false)) and int(work.get(id2, 0)) > 0:
				has_cap = true
		if not has_cap:
			out.append("本系至少点亮一个终极")
	return "；".join(out)


func info_text(id: String) -> String:
	if id != "" and not _all.has(id):
		id = ""
	if id == "":
		var lead := "点一下穴位查看效果，再点一次加点（打开下方「减点模式」可减点）。" if GameHud.touch_mode else "把鼠标移到节点上查看。左键加点，右键减点；点上方页签或按 Q / E（手柄 LB / RB）切换刚、柔、灵三页；手柄用方向键选节点，A 加点、X 减点。"
		return lead + "每个节点要满足：①前置节点（≥1 点 / 点满，用连线表示：细线 ≥1 点、粗线 点满）；②终极需要本系其余节点共投入 25 点，巅峰需要 36 点并且至少点亮一个终极；普通节点只看前置，所以可以先专心点一条链（点到终极前一格），再去别的链凑够点数。三系容量共 150 点，满级最多 99 点，所以要取舍；点满 99 点后出现第 100 点「极意」。"
	var n: Dictionary = _all[id]
	var rank := int(work.get(id, 0))
	if n["branch"] == "ji":
		if not ji_unlocked() and rank == 0:
			return "【极意】本流派其余节点投满 99 点后出现，是每个职业专属的极强机制。（现在已投入 %d 点）" % Talents.spent(work, school)
		return "【极意】%s　%d / 1\n%s" % [n["name"], rank, n["desc"]]
	var tag := "巅峰" if bool(n.get("peak", false)) else ("终极" if bool(n.get("cap", false)) else "")
	var state := "已满"
	if rank < int(n["max"]):
		if Talents.can_add(work, id, level):
			state = "可以加点"
		else:
			var why := lacks(id)
			state = why if why != "" else "天赋点用完了"
	return "【%s%s】%s　%d / %d　（%s）\n%s" % [_tree["branches"][n["branch"]]["name"], "·" + tag if tag != "" else "", n["name"], rank, int(n["max"]), state, n["desc"]]


func state_of(id: String) -> String:
	if _dirty:
		_states.clear()
		_dirty = false
	if _states.has(id):
		return str(_states[id])
	var r := int(work.get(id, 0))
	var mx := int(_all[id]["max"])
	var st := "locked"
	if r >= mx:
		st = "maxed"
	elif r > 0:
		st = "ranked"
	elif Talents.can_add(work, id, level):
		st = "open"
	_states[id] = st
	return st


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var bold: Font = Data.font_bold if Data.font_bold != null else font
	var gates: Array = _tree.get("gates", [])
	var ol := Color(0.0, 0.0, 0.0, 0.92)
	# ---- 页签 ----
	var tw := (grid_w() - G_PAD * 2.0 - 2.0 * G_CGAP) / 3.0
	for bi in 3:
		var tb: String = _order()[bi]
		var tbd: Dictionary = _tree["branches"][tb]
		var tcol := Color(COLORS[tb])
		var tr := Rect2(Vector2(G_PAD + float(bi) * (tw + G_CGAP), 2.0), Vector2(tw, G_TABS_H - 4.0))
		var active := bi == cur_bi
		draw_rect(tr, Color(tcol, 0.30 if active else 0.08))
		draw_rect(tr, Color(tcol, 0.95 if active else 0.40), false, 3.0 if active else 1.5)
		draw_string(bold, tr.position + Vector2(14, 36), str(tbd["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(tcol.lightened(0.4 if active else 0.15), 1.0 if active else 0.75))
		draw_string(font, tr.position + Vector2(56, 22), str(tbd["sub"]), HORIZONTAL_ALIGNMENT_LEFT, tr.size.x - 170.0, 13, Color("#f2ead2", 1.0 if active else 0.65))
		var starter := ("起手：" + str(Data.skills.get(tbd["starter"], {}).get("name", ""))) if str(tbd["starter"]) != "" else "无起手招式（秘籍武功）"
		draw_string(font, tr.position + Vector2(56, 40), starter, HORIZONTAL_ALIGNMENT_LEFT, tr.size.x - 170.0, 12, Color(tcol.lightened(0.45), 0.9 if active else 0.55))
		draw_string(bold, tr.position + Vector2(tr.size.x - 112, 26), "%d / 50 点" % _branch_sum(tb), HORIZONTAL_ALIGNMENT_RIGHT, 100.0, 17, Color("#fff6dc", 1.0 if active else 0.7))
	# ---- 当前页 ----
	var b: String = _cur_branch()
	var bd: Dictionary = _tree["branches"][b]
	var col := Color(COLORS[b])
	var page := Rect2(Vector2(0.0, _cards_top() - 3.0), Vector2(grid_w(), grid_h() - _cards_top() + 3.0))
	_draw_bg(page, b, col, cur_bi)
	draw_rect(page, Color(0.02, 0.02, 0.03, 0.30 if _skin_on() else 0.58))                 # 背景压暗：节点才是主角（职业皮肤自带的系背景不用压太狠）
	draw_rect(page, Color(col, 0.7), false, 2.5)
	var ncol := _ncols(cur_bi)
	var cw := _card_w(cur_bi)
	var cs: Array = bd["col_skills"]
	var small := cw < 240.0
	for ci in ncol:
		var cx := _card_x(cur_bi, ci)
		var card := Rect2(Vector2(cx, _cards_top()), Vector2(cw, G_CARD_HEAD + G_ROW * 8.0 + 4.0))
		draw_rect(Rect2(card.position + Vector2(3, 4), card.size), Color(0, 0, 0, 0.35))            # 投影
		_grad_rect(card, Color(0.09, 0.085, 0.10, 0.86), Color(0.03, 0.03, 0.04, 0.88))
		if _skin_on() and _skin["card"] != null:
			draw_style_box(_skin["card"], card.grow(2.0))                                            # 职业皮肤：九宫格卡片框
		else:
			draw_rect(card, Color(col, 0.34), false, 1.5)
			draw_line(card.position + Vector2(2, 1), card.position + Vector2(card.size.x - 2, 1), Color(1, 1, 1, 0.12), 1.0)   # 顶部高光线
		_grad_rect(Rect2(card.position + Vector2(10, 8), Vector2(card.size.x - 20, G_CARD_HEAD - 8)), Color(col, 0.26), Color(col, 0.06))
		var hx := cx + 8.0
		if ci < cs.size() and str(cs[ci]) != "":
			var stex: Texture2D = Data.icon("skills", str(cs[ci]))
			if stex != null:
				draw_texture_rect(stex, Rect2(Vector2(hx, _cards_top() + 3.0), Vector2(24, 24)), false)
				hx += 28.0
		var cname := str(bd["cols"][ci])
		draw_string_outline(bold, Vector2(hx, _cards_top() + 21.0), cname, HORIZONTAL_ALIGNMENT_LEFT, cw - (hx - cx) - 6.0, 14, 3, ol)
		draw_string(bold, Vector2(hx, _cards_top() + 21.0), cname, HORIZONTAL_ALIGNMENT_LEFT, cw - (hx - cx) - 6.0, 14, Color(col.lightened(0.5), 0.98))
	# 层门槛线：终极（第 7 层）与巅峰（第 9 行）有「本系已投入点数」的总门槛
	for r in [7, 9]:
		var tier: int = r if r < 9 else 8
		if _skin_on() and r == 7:
			continue                                                    # 皮肤模式：卡片里不画横线，终极的门槛说明在页面下方
		var okg := _branch_sum(b) >= int(gates[tier - 1])
		var gy: float = _cards_top() + G_CARD_HEAD + G_ROW * float(r - 1) - (1.0 if r == 7 else -2.0)
		if r == 9:
			gy = _cards_top() + G_CARD_HEAD + G_ROW * 8.0 + 8.0
		draw_line(Vector2(G_PAD + 2.0, gy), Vector2(grid_w() - G_PAD - 2.0, gy), Color(col, 0.65 if okg else 0.28), 1.2)
		var gt := "终极：本系其余节点 ≥%d 点" % int(gates[tier - 1]) if r == 7 else "巅峰：本系 ≥%d 点，且至少点亮一个终极" % int(gates[tier - 1])
		if _skin_on():
			continue                                                    # 皮肤模式：门槛说明统一画在卡片区下方（见下），不压在牌匾上
		var ty := gy - 3.0 if r == 7 else gy + 16.0                       # 巅峰的说明放在分隔线下面（卡片区外）
		draw_string_outline(font, Vector2(G_PAD + 8.0, ty), gt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, ol)
		draw_string(font, Vector2(G_PAD + 8.0, ty), gt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(col.lightened(0.5), 0.98 if okg else 0.7))
	if _skin_on():
		var g7 := int(gates[6])
		var g8 := int(gates[7])
		var gy2: float = _cards_top() + G_CARD_HEAD + G_ROW * 8.0 + 8.0
		var tt := "终极：本系其余节点 ≥%d 点　·　巅峰：本系 ≥%d 点，且至少点亮一个终极" % [g7, g8]
		draw_string_outline(font, Vector2(G_PAD + 10.0, gy2 + 30.0), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, ol)
		draw_string(font, Vector2(G_PAD + 10.0, gy2 + 30.0), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(col.lightened(0.5), 0.9))
	# 前置连线（竖线：细 = ≥1 点，粗 = 点满）
	for id in _all:
		var n: Dictionary = _all[id]
		if str(n["branch"]) != b:
			continue
		for rq in n.get("req", []):
			var an: Dictionary = _all[str(rq[0])]
			var ar := g_chip(an)
			var cr := g_chip(n)
			var have := int(work.get(str(rq[0]), 0))
			var lit := have >= (int(an["max"]) if rq[1] == "full" else 1)
			var w := 4.0 if rq[1] == "full" else 2.0
			var a := Vector2(ar.position.x + ar.size.x * 0.5, ar.end.y)
			var c2 := Vector2(cr.position.x + cr.size.x * 0.5, cr.position.y)
			draw_line(a, c2, Color(col.lightened(0.25) if lit else col, 0.95 if lit else 0.30), w)
	for id in _all:
		if str(_all[id]["branch"]) == b:
			_draw_gnode(id, col, font, bold)
	_draw_gji(font, bold)


func _gray_of(tex: Texture2D) -> Texture2D:
	if _gray.has(tex):
		return _gray[tex]
	var img := tex.get_image()
	if img == null:
		return tex
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(64, 64, Image.INTERPOLATE_LANCZOS)
	for y in 64:
		for x in 64:
			var px := img.get_pixel(x, y)
			var l := (0.299 * px.r + 0.587 * px.g + 0.114 * px.b) * 0.85
			img.set_pixel(x, y, Color(l, l, l, px.a))
	var gt := ImageTexture.create_from_image(img)
	_gray[tex] = gt
	return gt


## 竖向渐变矩形（上亮下暗），比纯色块有质感
func _grad_rect(r: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))


## 柔和的外发光：由外到内多层半透明描边
func _glow_rect(r: Rect2, c: Color, layers: int, spread: float) -> void:
	for k in layers:
		var f := float(layers - k) / float(layers)
		draw_rect(r.grow(spread * float(k + 1) / float(layers)), Color(c, c.a * f * 0.45), false, 2.0)


## 职业皮肤版节点：牌匾（普通：左右两端保持比例、中间拉伸；终极 / 巅峰：等比缩放）+ 圆槽里放图标 + 右侧文字区放名字与点数格
func _draw_gnode_skin(id: String, col: Color, font: Font, bold: Font) -> void:
	var n: Dictionary = _all[id]
	var st := state_of(id)
	var rank := int(work.get(id, 0))
	var mx := int(n["max"])
	var cap := bool(n.get("cap", false))
	var peak := bool(n.get("peak", false))
	var gold := Color("#e8c15a")
	var locked := st == "locked"
	var gm: Dictionary = _skin["geom"]
	var bb: Array = gm["bbox"]
	var canvas: Array = gm["canvas"]
	var cx := float(gm["cx"])
	var cy := float(gm["cy"])
	var r := float(gm["r"])
	var chip := g_chip(n)
	var bw := float(bb[2]) - float(bb[0])
	var bh := float(bb[3]) - float(bb[1])
	var sc := chip.size.y / bh
	var tex_key := "peak" if peak else ("cap" if cap else st)
	var tex: Texture2D = _skin["tex"][tex_key]
	var tint := Color(0.55, 0.55, 0.6, 0.85) if (locked and (cap or peak)) else Color(1, 1, 1, 1)
	var ow := float(canvas[0])
	var oh := float(canvas[1])
	var origin := Vector2(chip.position.x - float(bb[0]) * sc, chip.position.y - float(bb[1]) * sc)
	var cut_l := minf(cx + r * 1.7, float(bb[0]) + bw * 0.45)
	var cut_r := maxf(float(bb[2]) - r * 1.2, cut_l + 20.0)
	draw_rect(Rect2(chip.position + Vector2(2, 3), chip.size), Color(0, 0, 0, 0.30))               # 投影
	if cap or peak:                                                                                 # 等比缩放
		draw_texture_rect(tex, Rect2(origin, Vector2(ow, oh) * sc), false, tint)
		cut_l = float(bb[0]) + bw * 0.0 + (cx + r * 1.5 - float(bb[0]))
		cut_r = float(bb[2]) - r * 0.6
	else:                                                                                           # 三段：左端 / 右端不变形，中间拉伸到列宽
		var lw := cut_l * sc
		var rw := (ow - cut_r) * sc
		var mid_x := origin.x + lw
		var mid_w := (chip.end.x + (ow - float(bb[2])) * sc) - rw - mid_x
		draw_texture_rect_region(tex, Rect2(Vector2(origin.x, origin.y), Vector2(lw, oh * sc)), Rect2(0, 0, cut_l, oh), tint)
		draw_texture_rect_region(tex, Rect2(Vector2(mid_x, origin.y), Vector2(mid_w, oh * sc)), Rect2(cut_l, 0, cut_r - cut_l, oh), tint)
		draw_texture_rect_region(tex, Rect2(Vector2(mid_x + mid_w, origin.y), Vector2(rw, oh * sc)), Rect2(cut_r, 0, ow - cut_r, oh), tint)
	# 圆槽里的图标
	var sk_c := origin + Vector2(cx, cy) * sc
	var isz := r * sc * 2.0
	var itex: Texture2D = Data.icon("talents", id)
	if itex == null:
		var cs: Array = _tree["branches"][n["branch"]]["col_skills"]
		var ci := int(float(n["col"]))
		if not peak and ci < cs.size() and str(cs[ci]) != "":
			itex = Data.icon("skills", str(cs[ci]))
	if itex != null:
		var irect := Rect2(sk_c - Vector2(isz, isz) * 0.5, Vector2(isz, isz))
		draw_texture_rect(_gray_of(itex) if locked else itex, irect, false, Color(1, 1, 1, 0.8 if locked else 1.0))
	else:
		draw_string(bold, sk_c + Vector2(-isz * 0.5, 6.0), "巅" if peak else "通", HORIZONTAL_ALIGNMENT_CENTER, isz, 16, Color(gold if peak else col.lightened(0.25), 0.9))
	# 文字区：名字 + 点数格
	var tx0 := origin.x + (cut_l if (cap or peak) else cut_l) * sc + 6.0
	var tx1 := chip.end.x - ((float(bb[2]) - cut_r) * sc) - 6.0
	if cap or peak:
		tx0 = origin.x + (cx + r * 1.35) * sc
		tx1 = origin.x + (float(bb[2]) - r * 0.55) * sc
	var fs := clampi(int(chip.size.y * 0.24), 12, 17)
	var name_col := Color("#ffffff") if (st == "ranked" or st == "maxed") else (Color("#f7eed8") if st == "open" else Color("#9a948a"))
	var ol := Color(0, 0, 0, 0.92)
	var pip_w := float(mini(mx, 5)) * 7.0 + 2.0 if mx > 1 else 10.0
	var two_line := chip.size.y >= 46.0
	var ny := sk_c.y + float(fs) * (0.05 if two_line else 0.36) - (float(fs) * 0.55 if two_line else 0.0)
	var name_w := maxf(20.0, (tx1 - tx0) - (0.0 if two_line else pip_w + 4.0))
	draw_string_outline(font, Vector2(tx0, ny), str(n["name"]), HORIZONTAL_ALIGNMENT_LEFT, name_w, fs, 3, ol)
	draw_string(font, Vector2(tx0, ny), str(n["name"]), HORIZONTAL_ALIGNMENT_LEFT, name_w, fs, name_col)
	var ring := gold if (cap or peak) else col
	var py := (sk_c.y + float(fs) * 0.62) if two_line else sk_c.y
	var px0 := tx0 if two_line else tx1 - pip_w
	if mx > 1:
		for k in mini(mx, 5):
			var pr := Rect2(Vector2(px0 + float(k) * 7.0, py - 4.0), Vector2(5.0, 8.0))
			draw_rect(pr, Color(ring.lightened(0.15), 0.98) if k < rank else Color(0.05, 0.05, 0.06, 0.9))
			draw_rect(pr, Color(ring, 0.55 if k < rank else 0.35), false, 1.0)
	else:
		draw_circle(Vector2(px0 + 5.0, py), 4.5, Color(ring.lightened(0.15), 0.98) if rank > 0 else Color(0.05, 0.05, 0.06, 0.9))
		draw_arc(Vector2(px0 + 5.0, py), 4.5, 0.0, TAU, 14, Color(ring, 0.6), 1.0)
	if id == _ripple_id and _ripple_t < 0.65:
		var rt := _ripple_t / 0.65
		draw_rect(chip.grow(4.0 + 22.0 * rt), Color(ring.lightened(0.4), 0.8 * (1.0 - rt)), false, 3.0)
	if id == hover_id:
		draw_rect(chip.grow(3.0), Color("#fff6dc", 0.95), false, 2.0)


func _draw_gnode(id: String, col: Color, font: Font, bold: Font) -> void:
	if _skin_on():
		_draw_gnode_skin(id, col, font, bold)
		return
	var n: Dictionary = _all[id]
	var chip := g_chip(n)
	var st := state_of(id)
	var rank := int(work.get(id, 0))
	var mx := int(n["max"])
	var cap := bool(n.get("cap", false))
	var peak := bool(n.get("peak", false))
	var gold := Color("#e8c15a")
	var ring := gold if (cap or peak) else col
	var locked := st == "locked"
	var ol := Color(0.0, 0.0, 0.0, 0.92)
	var pulse := 0.5 + 0.5 * sin(time_acc * 3.0 + chip.position.x * 0.01)
	# 底
	var bg := Color(0.06, 0.06, 0.07, 0.92)
	match st:
		"open":
			bg = Color(0.10, 0.10, 0.12, 0.95).lerp(col, 0.12)
		"ranked":
			bg = Color(0.08, 0.08, 0.09, 0.95).lerp(col, 0.26)
		"maxed":
			bg = Color(0.10, 0.09, 0.06, 0.95).lerp(gold, 0.22)
	if id == hover_id:
		bg = bg.lightened(0.12)
	draw_rect(Rect2(chip.position + Vector2(2, 3), chip.size), Color(0, 0, 0, 0.45))            # 投影
	if st == "open":
		_glow_rect(chip, Color(ring, 0.5 + 0.5 * pulse), 4, 7.0)                                # 可点：呼吸外发光
	elif st == "maxed":
		_glow_rect(chip, Color(gold, 0.9), 4, 8.0)
	_grad_rect(chip, bg.lightened(0.07), bg.darkened(0.12))
	draw_line(chip.position + Vector2(2, 1), chip.position + Vector2(chip.size.x - 2, 1), Color(1, 1, 1, 0.14 if not locked else 0.05), 1.0)
	if peak or cap:                                   # 终极 / 巅峰：左侧金色竖条 + 加粗边
		draw_rect(Rect2(chip.position, Vector2(5.0, chip.size.y)), Color(gold, 0.35 if locked else 0.95))
	match st:
		"locked":
			draw_rect(chip, Color(ring, 0.35), false, 1.5)
		"open":
			draw_rect(chip, Color(ring, 0.55 + 0.4 * pulse), false, 2.5)
		"ranked":
			draw_rect(chip, Color(ring, 0.85), false, 2.0)
		"maxed":
			draw_rect(chip.grow(2.0), Color(gold, 0.25), false, 3.0)
			draw_rect(chip, gold, false, 2.5)
	# 图标：优先节点专属图标；锁定的用灰度图（颜色只留给可点 / 已点的节点）
	var isz := chip.size.y - 6.0
	var ir := Rect2(chip.position + Vector2(8.0 if (cap or peak) else 4.0, 3.0), Vector2(isz, isz))
	var tex: Texture2D = Data.icon("talents", id)
	if tex == null:
		var cs: Array = _tree["branches"][n["branch"]]["col_skills"]
		var ci := int(float(n["col"]))
		if not peak and ci < cs.size() and str(cs[ci]) != "":
			tex = Data.icon("skills", str(cs[ci]))
	if tex != null:
		if locked:
			draw_texture_rect(_gray_of(tex), ir, false, Color(1, 1, 1, 0.7))
		else:
			draw_texture_rect(tex, ir, false, Color(1, 1, 1, 1.0))
	else:
		draw_string(bold, ir.position + Vector2(0, isz * 0.7), "巅" if peak else "通", HORIZONTAL_ALIGNMENT_CENTER, isz, 16, Color(gold if peak else col.lightened(0.25), 0.9))
	# 名字
	var small := _card_w(_bi(str(n["branch"]))) < 240.0
	var fs := 15 if peak else (12 if small else 13)
	var tx := ir.end.x + 6.0
	var name_col := Color("#ffffff") if (st == "ranked" or st == "maxed") else (Color("#f7eed8") if st == "open" else Color("#8f897c"))
	var pip_w := float(mini(mx, 5)) * 8.0 + 4.0 if mx > 1 else 14.0
	var name_w := chip.end.x - tx - pip_w - 8.0
	draw_string_outline(font, Vector2(tx, chip.position.y + chip.size.y * 0.5 + float(fs) * 0.36), str(n["name"]), HORIZONTAL_ALIGNMENT_LEFT, name_w, fs, 3, ol)
	draw_string(font, Vector2(tx, chip.position.y + chip.size.y * 0.5 + float(fs) * 0.36), str(n["name"]), HORIZONTAL_ALIGNMENT_LEFT, name_w, fs, name_col)
	if cap or peak:                                    # 角标：终极 / 巅峰
		draw_string_outline(font, Vector2(tx, chip.position.y + 11.0), "巅峰" if peak else "终极", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, ol)
		draw_string(font, Vector2(tx, chip.position.y + 11.0), "巅峰" if peak else "终极", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(gold, 0.55 if locked else 1.0))
	# 点数：一格一点（最多 5 格），已点的填色；单点节点用一个圆点
	var px0 := chip.end.x - pip_w - 2.0
	var py0 := chip.position.y + chip.size.y * 0.5
	if mx > 1:
		for k in mini(mx, 5):
			var pr := Rect2(Vector2(px0 + float(k) * 8.0, py0 - 5.0), Vector2(6.0, 10.0))
			draw_rect(pr, Color(ring, 0.95) if k < rank else Color(0.2, 0.2, 0.22, 0.9))
			draw_rect(pr, Color(0, 0, 0, 0.7), false, 1.0)
	else:
		draw_circle(Vector2(px0 + 7.0, py0), 5.0, Color(ring, 0.95) if rank > 0 else Color(0.2, 0.2, 0.22, 0.9))
		draw_arc(Vector2(px0 + 7.0, py0), 5.0, 0.0, TAU, 14, Color(0, 0, 0, 0.7), 1.0)
	if id == _ripple_id and _ripple_t < 0.65:                  # 刚加 / 减一点：波纹 + 火花
		var rt := _ripple_t / 0.65
		var rc := chip.get_center()
		draw_rect(chip.grow(4.0 + 22.0 * rt), Color(ring.lightened(0.4), 0.8 * (1.0 - rt)), false, 3.0)
		for k in 6:
			var ang := float(k) * TAU / 6.0 + 0.4
			var dist := 10.0 + 46.0 * rt
			draw_circle(rc + Vector2(cos(ang) * dist * 1.9, sin(ang) * dist * 0.7), 2.6 * (1.0 - rt), Color(gold, 0.95 * (1.0 - rt)))
	if id == hover_id:
		draw_rect(chip.grow(3.0), Color("#fff6dc", 0.95), false, 2.0)


# ---------------------------------------------------------------------
# 翻页 / 键盘 / 手柄
# ---------------------------------------------------------------------

func set_page(bi: int) -> void:
	bi = clampi(bi, 0, 2)
	if bi == cur_bi:
		return
	cur_bi = bi
	hover_id = ""
	hovered.emit("")
	if _page_tween != null and _page_tween.is_valid():
		_page_tween.kill()
	self_modulate = Color(1, 1, 1, 0.25)                               # 翻页：整页淡入
	_page_tween = create_tween()
	_page_tween.tween_property(self, "self_modulate", Color(1, 1, 1, 1), 0.22)
	queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and ev.position.y < G_TABS_H:
		var tw := (grid_w() - G_PAD * 2.0 - 2.0 * G_CGAP) / 3.0
		set_page(int((ev.position.x - G_PAD) / (tw + G_CGAP)))
		accept_event()
		return
	super._gui_input(ev)


func _unhandled_input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or _tree.is_empty():
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_Q:
				set_page(cur_bi - 1)
			KEY_E:
				set_page(cur_bi + 1)
			KEY_BACKSPACE:
				_pad_change(false)
			_:
				return
		get_viewport().set_input_as_handled()
	elif ev is InputEventJoypadButton and ev.pressed:
		match ev.button_index:
			JOY_BUTTON_LEFT_SHOULDER:
				set_page(cur_bi - 1)
			JOY_BUTTON_RIGHT_SHOULDER:
				set_page(cur_bi + 1)
			JOY_BUTTON_A:
				_pad_change(true)
			JOY_BUTTON_X:
				_pad_change(false)
			JOY_BUTTON_DPAD_LEFT:
				_cursor_move(Vector2.LEFT)
			JOY_BUTTON_DPAD_RIGHT:
				_cursor_move(Vector2.RIGHT)
			JOY_BUTTON_DPAD_UP:
				_cursor_move(Vector2.UP)
			JOY_BUTTON_DPAD_DOWN:
				_cursor_move(Vector2.DOWN)
			_:
				return
		get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("ui_left"):
		_cursor_move(Vector2.LEFT)
		get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("ui_right"):
		_cursor_move(Vector2.RIGHT)
		get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("ui_up"):
		_cursor_move(Vector2.UP)
		get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("ui_down"):
		_cursor_move(Vector2.DOWN)
		get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("ui_accept") and hover_id != "":
		_pad_change(true)
		get_viewport().set_input_as_handled()


## 手柄 / 键盘光标：往方向键的方向找最近的节点（当前页）
func _cursor_move(d: Vector2) -> void:
	var b := _cur_branch()
	var cur := Vector2.ZERO
	var have_cur := hover_id != "" and _all.has(hover_id) and str(_all[hover_id]["branch"]) == b
	if have_cur:
		cur = g_pos(_all[hover_id])
	var best := ""
	var best_s := 1e9
	for id in _all:
		var n: Dictionary = _all[id]
		if str(n["branch"]) != b or (have_cur and id == hover_id):
			continue
		var v := g_pos(n) - cur
		if not have_cur:
			# 第一次：落在第一列最上面的节点
			var sc0 := float(n["row"]) * 100.0 + float(n["col"])
			if sc0 < best_s:
				best_s = sc0
				best = id
			continue
		var par := v.dot(d)
		if par <= 1.0:
			continue
		var perp := absf(v.dot(Vector2(-d.y, d.x)))
		var sc := par + perp * 2.2
		if sc < best_s:
			best_s = sc
			best = id
	if best != "":
		hover_id = best
		hovered.emit(best)
		queue_redraw()


func _pad_change(add: bool) -> void:
	var id := hover_id
	if id == "" or not _all.has(id):
		return
	if add and Talents.can_add(work, id, level):
		work[id] = int(work.get(id, 0)) + 1
	elif not add and Talents.can_remove(work, id, level):
		work[id] = int(work[id]) - 1
		if int(work[id]) == 0:
			work.erase(id)
	else:
		return
	changed.emit()
	queue_redraw()



func _draw_gji(font: Font, bold: Font) -> void:
	var c := g_ji_pos()
	var gold := Color("#e8c15a")
	var rank := int(work.get(_ji_id, 0))
	var open := ji_unlocked() or rank > 0
	var n: Dictionary = _all[_ji_id]
	var strip := Rect2(Vector2(0, grid_h() + 4.0), Vector2(size.x, G_STRIP - 6.0))
	draw_rect(strip, Color(0.06, 0.05, 0.04, 0.9))
	draw_rect(strip, Color(gold, 0.55 if open else 0.25), false, 2.0)
	var pulse := 0.5 + 0.5 * sin(time_acc * 3.0)
	if open:
		draw_circle(c, 26.0 + 3.0 * pulse, Color(gold, 0.18 + 0.12 * pulse))
		draw_circle(c, 20.0, Color(gold, 0.95 if rank > 0 else 0.35))
		draw_arc(c, 20.0, 0.0, TAU, 32, gold, 3.0)
		draw_string(bold, c + Vector2(-20, 8), "极", HORIZONTAL_ALIGNMENT_CENTER, 40.0, 22, Color("#3a2a05") if rank > 0 else Color("#fff6dc"))
		draw_string(bold, c + Vector2(32, -2), str(n["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, gold.lightened(0.25))
		draw_string(font, c + Vector2(32, 16), "已点亮" if rank > 0 else "可以加点：第 100 点", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#f7eed8"))
	else:
		draw_circle(c, 20.0, Color(0.12, 0.11, 0.1, 0.9))
		draw_arc(c, 20.0, 0.0, TAU, 32, Color(0.55, 0.52, 0.48, 0.8), 2.0)
		draw_string(bold, c + Vector2(-20, 8), "极", HORIZONTAL_ALIGNMENT_CENTER, 40.0, 22, Color("#b8b09c"))
		draw_string(font, c + Vector2(32, 5), "极意：投满 99 点后出现（%d / %d）" % [Talents.spent(work, school), Talents.ji_need()], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#d4ccb8"))
	if _ji_id == hover_id:
		draw_arc(c, 27.0, 0.0, TAU, 32, Color("#fff6dc", 0.95), 2.0)
