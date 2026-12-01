extends Node
## T017 正式版三职业（武者、刀客、杨家将）× 第 1~6 关 × 3 种构筑（新手 / 主修一系 / 混修）模拟试玩
const DT := 1.0 / 60.0

const MAP_CFG := [
	{"id": "black_wind", "lv": 10, "gear": 20},
	{"id": "guangming",  "lv": 20, "gear": 50},
	{"id": "taohua",     "lv": 30, "gear": 70},
	{"id": "tongren",    "lv": 36, "gear": 100},
	{"id": "yanmen",     "lv": 43, "gear": 130},
	{"id": "huashan",    "lv": 45, "gear": 160},
]

const SCHOOL_STARTER := {
	"fist":  {"newbie": "cloud_palm",    "focused": "chain_fist",    "hybrid": "point_finger"},
	"blade": {"newbie": "hujia_blade",   "focused": "wuhu_blade",    "hybrid": "kuangfeng_blade"},
	"spear": {"newbie": "shaolin_staff", "focused": "yangjia_spear", "hybrid": "yangjia_spear"},
}

const SCHOOL_TAL := {
	"fist":  {"newbie": "rou",  "focused": "ling", "hybrid": "gang"},
	"blade": {"newbie": "ling", "focused": "gang", "hybrid": "rou"},
	"spear": {"newbie": "gang", "focused": "ling", "hybrid": "rou"},
}


func _ready() -> void:
	TestBot.dodge = true
	var school := OS.get_environment("SCHOOL")
	if school == "":
		school = "fist"
	for mc in MAP_CFG:
		for build in ["newbie", "focused", "hybrid"]:
			for k in 2:
				var sd := 800 + k * 23 + MAP_CFG.find(mc) * 5
				_run_play(school, str(mc["id"]), int(mc["lv"]), int(mc["gear"]), build, sd)
	get_tree().quit()


func _run_play(school: String, map_id: String, lv: int, gear_score: int, build: String, sd: int) -> void:
	var starter: String = SCHOOL_STARTER[school][build]
	var tal: String = SCHOOL_TAL[school][build]
	var w := GameWorld.new()
	w.rng_seed = sd
	add_child(w)
	var pts := Meta.points_total(lv)
	var alloc := {"pow": int(pts / 3), "vit": int(pts / 3), "int": pts - 2 * int(pts / 3)}
	if build == "focused":
		alloc = {"pow": int(round(pts * 0.5)), "vit": int(round(pts * 0.25)), "int": maxi(0, pts - int(round(pts * 0.5)) - int(round(pts * 0.25)))}
	var talents := _talents(school, tal, lv)
	var equip := _equip(gear_score)
	Build.apply_to(w, alloc, talents, equip, school)
	w.meta_level = lv
	var qg := "tashue" if build == "focused" else ("feiyan" if build == "hybrid" else "yufeng")
	w.start_run(starter, qg, map_id)
	var pick_rng := RandomNumberGenerator.new()
	pick_rng.seed = sd

	# 2 分钟分段统计（最多 9 段 = 18 分钟）
	var seg_kills: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0]
	var seg_hits: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0]
	var prev_kills := 0
	var prev_hp := w.hp

	var max_t := 1150.0
	for i in int(max_t / DT):
		if build == "newbie":
			TestBot.drive(w, TestBot.engage_for(w))
		else:
			_drive_cal(w, TestBot.engage_for(w))
		w.step(DT)
		var seg := mini(8, int(w.time / 120.0))
		if w.kills > prev_kills:
			seg_kills[seg] += (w.kills - prev_kills)
			prev_kills = w.kills
		if w.hp < prev_hp - 0.01:
			seg_hits[seg] += 1
		prev_hp = w.hp

		if build == "newbie":
			TestBot.resolve_choices(w, pick_rng, false)
		elif build == "focused":
			_resolve_focused(w, pick_rng, starter)
		else:
			TestBot.resolve_choices(w, pick_rng, true)
		if w.over:
			break

	var total_dmg := 0.0
	var pairs: Array = []
	for sid in w.skill_dmg:
		var dv := float(w.skill_dmg[sid])
		total_dmg += dv
		pairs.append([sid, dv])
	pairs.sort_custom(func(a, b): return float(a[1]) > float(b[1]))
	var top_parts: Array[String] = []
	for idx in mini(3, pairs.size()):
		var pct := (float(pairs[idx][1]) / total_dmg * 100.0) if total_dmg > 0.0 else 0.0
		top_parts.append("%s:%.0f%%" % [pairs[idx][0], pct])

	var alive_b := ""
	for b in w.bosses:
		if b.alive:
			alive_b += "%s(%d%%) " % [b.boss_name, int(b.hp / b.max_hp * 100.0)]
	var cause := "WIN" if w.won else ("TIMEOUT" if w.timeout_fail else "DEAD")
	var sk_str := ",".join(seg_kills.map(func(x): return str(x)))
	var sh_str := ",".join(seg_hits.map(func(x): return str(x)))
	print("PLAY|%s|%s|%s|%s|%s|lv%d|g%d|sd%d|%s|t%.0f|inLv%d|k%d|dps%.0f|top:%s|boss:%s|rem:%s|sk:%s|sh:%s" % [
		school, map_id, build, starter, tal, lv, gear_score, sd, cause, w.time, w.level, w.kills,
		total_dmg / maxf(w.time, 1.0), ",".join(top_parts), ";".join(w.boss_log), alive_b.strip_edges(), sk_str, sh_str
	])
	w.queue_free()


func _drive_cal(w: GameWorld, engage: float) -> void:
	var pp := w.player_pos
	var nearest: Enemy = null
	var nd := INF
	var push := Vector2.ZERO
	var crowd := 0
	var boss_alive: Enemy = null
	for b in w.bosses:
		if b.alive:
			boss_alive = b
			break
	for e in w.enemies:
		if e.is_prop or not e.alive:
			continue
		var d := pp.distance_to(e.pos)
		if d < nd:
			nd = d
			nearest = e
		if d < 120.0:
			crowd += 1
			push += (pp - e.pos) / maxf(d, 1.0)
	var goal_dir := Vector2.ZERO
	var has_chest := false
	for c in w.chests:
		if pp.distance_to(c) < 1100.0:
			goal_dir = (c - pp).normalized()
			has_chest = true
			break
	if not has_chest:
		var best := 480.0
		for g in w.gem_pos:
			var gd := pp.distance_to(g)
			if gd < best:
				best = gd
				goal_dir = (g - pp).normalized()
	var dir := Vector2.from_angle(w.time * 0.6)
	if nearest != null:
		var to := (nearest.pos - pp) / maxf(nd, 1.0)
		var strafe := to.orthogonal()
		if crowd >= 7:
			dir = (push.normalized() * 1.5 + strafe * 0.5).normalized()
		elif has_chest:
			dir = goal_dir
		elif boss_alive != null and pp.distance_to(boss_alive.pos) > engage * 1.3:
			dir = (boss_alive.pos - pp).normalized()
		elif goal_dir != Vector2.ZERO and nd > engage * 1.3:
			dir = goal_dir
		elif nd > engage * 1.15:
			dir = to
		elif nd < engage * 0.65:
			dir = (-to + strafe * 0.4).normalized()
		else:
			dir = strafe
	elif goal_dir != Vector2.ZERO:
		dir = goal_dir
	dir = _steer(w, dir)
	var ds := TestBot.danger_escape(w)
	if ds[0] != Vector2.ZERO:
		dir = _steer(w, ds[0])
		if bool(ds[1]) and w.invuln <= 0.0:
			w.input_dash = true
	w.input_move = dir
	if crowd >= 4 and w.invuln <= 0.0:
		w.input_dash = true
	if (crowd > 10 or boss_alive != null) and w.neili >= w.st("max_neili") * 0.7 and w.can_burst():
		w.input_ult = true


func _steer(w: GameWorld, want: Vector2) -> Vector2:
	if want.length() < 0.01 or not _blocked(w, w.player_pos + want * 44.0):
		return want
	for deg in [45.0, -45.0, 90.0, -90.0, 135.0, -135.0]:
		var c := want.rotated(deg_to_rad(deg))
		if not _blocked(w, w.player_pos + c * 44.0):
			return c
	return want


func _blocked(w: GameWorld, p: Vector2) -> bool:
	if w.map_layout != null and (not w.map_layout.contains(p) or w.map_layout.edge_dist(p) < 28.0):
		return true
	if w.map_art != null and w.map_art.has_blockers and w.map_art.blocked(p, 18.0):
		return true
	return false


func _resolve_focused(w: GameWorld, r: RandomNumberGenerator, main_skill: String) -> void:
	while (w.pending_levels > 0 or w.pending_chests > 0) and not w.over:
		var ch: Array = w.roll_chest_choices() if w.pending_chests > 0 else w.roll_choices()
		if ch.is_empty():
			break
		var best := -INF
		var pick: Dictionary = ch[0]
		for c in ch:
			var sc := TestBot.score_card(w, c)
			if str(c["kind"]) == "up_skill" and str(c.get("id", "")) == main_skill:
				sc += 8.0
			elif str(c["kind"]) == "new_skill" and w.skills.size() >= 2:
				sc -= 6.0
			sc += r.randf() * 0.4
			if sc > best:
				best = sc
				pick = c
		w.apply_choice(pick)


func _talents(school: String, plan: String, lv: int) -> Dictionary:
	if plan == "none" or lv < 2:
		return {}
	var order: Array = {"gang": ["gang", "rou", "ling"], "rou": ["rou", "gang", "ling"], "ling": ["ling", "gang", "rou"]}[plan]
	var nodes := Talents.nodes(school)
	var t := {}
	var left := Talents.total_points(lv)
	var progressed := true
	while left > 0 and progressed:
		progressed = false
		for b in order:
			var ids: Array = []
			for id in nodes:
				if str(nodes[id]["branch"]) == b:
					ids.append(id)
			ids.sort_custom(func(x, y): return int(nodes[x]["row"]) < int(nodes[y]["row"]))
			for id in ids:
				if Talents.can_add(t, str(id), lv):
					t[str(id)] = int(t.get(str(id), 0)) + 1
					left -= 1
					progressed = true
					break
			if progressed:
				break
	return t


func _equip(score: int) -> Dictionary:
	if score >= 200:
		return {"weapon": "weapon.3.111", "coat": "coat.3.222", "pants": "pants.3.333", "boots": "boots.3.444", "charm": "charm.3.555"}
	if score >= 150:
		return {"weapon": "weapon.3.111", "coat": "coat.3.222", "pants": "pants.3.333", "boots": "boots.2.444", "charm": "charm.2.555"}
	if score >= 130:
		return {"weapon": "weapon.3.111", "coat": "coat.3.222", "pants": "pants.2.333", "boots": "boots.2.444", "charm": "charm.2.555"}
	if score >= 70:
		return {"weapon": "weapon.2.111", "coat": "coat.2.222", "pants": "pants.2.333", "boots": "boots.2.444", "charm": "charm.2.555"}
	if score >= 50:
		return {"weapon": "weapon.1.111", "coat": "coat.1.222", "pants": "pants.1.333", "boots": "boots.1.444", "charm": "charm.1.555"}
	if score >= 20:
		return {"weapon": "weapon.1.111", "coat": "coat.1.222"}
	return {}
