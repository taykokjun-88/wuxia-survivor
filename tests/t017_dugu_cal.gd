extends Node
## T017 专项：机器人校准（对照老板实机）+ 九变觉醒时间（100% / 150% / 250%）
const DT := 1.0 / 60.0


func _ready() -> void:
	TestBot.dodge = true
	# 一、机器人校准：老板实机条件（剑侠 / 无迹九变剑 / 局外 Lv10 / 装备分 ~11 / 赤焰巅 / 怪物数量 250%）
	var modes := ["orig_bot", "ab_cards", "ab_move", "cal_full"]
	for mode in modes:
		for tal in ["gang", "rou", "ling"]:
			for k in 3:
				var sd := 300 + k * 13
				_run_one("CAL", mode, "guangming", 10, 11, tal, 2.5, sd, "wuxiang")

	# 二、九变觉醒时间（给策划 T029）：赤焰巅 Lv10/分11，怪物数量 100% / 150% / 250%，原版 bot 与校准 bot 各 4 局
	for mode in ["orig_bot", "cal_full"]:
		for mult in [1.0, 1.5, 2.5]:
			for k in 4:
				var sd := 500 + k * 17
				_run_one("AWK", mode, "guangming", 10, 11, "ling", mult, sd, "wuxiang")

	# 补充跨图对照：黑风寨 Lv10/分20，怪物数量 100% / 150% / 250%，校准 bot 各 3 局
	for mult in [1.0, 1.5, 2.5]:
		for k in 3:
			var sd := 700 + k * 19
			_run_one("AWK_BW", "cal_full", "black_wind", 10, 20, "ling", mult, sd, "wuxiang")

	get_tree().quit()


func _run_one(tag: String, mode: String, map_id: String, lv: int, gear_score: int, tal: String, count_mult: float, sd: int, start_xf: String) -> void:
	var w := GameWorld.new()
	w.rng_seed = sd
	add_child(w)
	var pts := Meta.points_total(lv)
	var alloc := {"pow": int(pts / 3), "vit": int(pts / 3), "int": pts - 2 * int(pts / 3)}
	if mode == "ab_cards" or mode == "cal_full":
		alloc = {"pow": int(round(pts * 0.45)), "int": int(round(pts * 0.35)), "vit": maxi(0, pts - int(round(pts * 0.45)) - int(round(pts * 0.35)))}
	var talents := _talents("sword", tal, lv)
	var equip := _equip(gear_score)
	Build.apply_to(w, alloc, talents, equip, "sword")
	w.meta_level = lv
	var diff := {"count": count_mult, "hp": 1.0, "speed": 1.0}
	var xf := start_xf if (mode == "ab_cards" or mode == "cal_full") else ""
	w.start_run("dugu", "tashue", map_id, diff, xf)
	var pick_rng := RandomNumberGenerator.new()
	pick_rng.seed = sd

	var shi9_at := -1.0
	var shi18_at := -1.0
	var shi24_at := -1.0
	var awk_at := -1.0
	var awk_lv := 0
	var awk_kills := 0
	var pre_hits := 0
	var post_hits := 0
	var pre_dmg_in := 0.0
	var post_dmg_in := 0.0
	var stuck_ticks := 0
	var prev_pos := w.player_pos
	var prev_hp := w.hp

	var use_cal_move := (mode == "ab_move" or mode == "cal_full")
	var use_cal_cards := (mode == "ab_cards" or mode == "cal_full")

	for i in int(1100.0 / DT):
		if use_cal_move:
			_drive_calibrated(w, 125.0)
		else:
			TestBot.drive(w, TestBot.engage_for(w))
		w.step(DT)
		if w.player_pos.distance_to(prev_pos) < 0.35 and w.input_move.length() > 0.5:
			stuck_ticks += 1
		prev_pos = w.player_pos

		if w.hp < prev_hp - 0.01:
			var loss := prev_hp - w.hp
			if awk_at < 0.0:
				pre_hits += 1
				pre_dmg_in += loss
			else:
				post_hits += 1
				post_dmg_in += loss
		prev_hp = w.hp

		if use_cal_cards:
			_resolve_dugu_cards(w, pick_rng)
		else:
			TestBot.resolve_choices(w, pick_rng, true)

		var stot := w.shi_total()
		if shi9_at < 0.0 and stot >= w.shi_th(1):
			shi9_at = w.time
		if shi18_at < 0.0 and stot >= w.shi_th(2):
			shi18_at = w.time
		if shi24_at < 0.0 and stot >= w.shi_th(3):
			shi24_at = w.time
		if awk_at < 0.0 and w.dugu_true():
			awk_at = w.time
			awk_lv = w.level
			awk_kills = w.kills
		if w.over:
			break

	var total_dmg := 0.0
	for k in w.skill_dmg:
		total_dmg += float(w.skill_dmg[k])
	var dugu_dmg := float(w.skill_dmg.get("dugu", 0.0))
	var dugu_pct := (dugu_dmg / total_dmg * 100.0) if total_dmg > 0.0 else 0.0
	var avg_dps := total_dmg / maxf(w.time, 1.0)
	var pre_min := (awk_at if awk_at > 0.0 else w.time) / 60.0
	var post_min := maxf(0.0, w.time - awk_at) / 60.0 if awk_at > 0.0 else 0.0
	var pre_kpm := (float(awk_kills if awk_at > 0.0 else w.kills) / maxf(pre_min, 0.01))
	var post_kpm := (float(w.kills - awk_kills) / maxf(post_min, 0.01)) if post_min > 0.05 else 0.0
	var pre_hm := float(pre_hits) / maxf(pre_min, 0.01)
	var post_hm := (float(post_hits) / maxf(post_min, 0.01)) if post_min > 0.05 else 0.0
	var pre_dm := pre_dmg_in / maxf(pre_min, 0.01)
	var post_dm := (post_dmg_in / maxf(post_min, 0.01)) if post_min > 0.05 else 0.0

	var cause := "WIN" if w.won else ("TIMEOUT" if w.timeout_fail else "DEAD")
	var stuck_s := float(stuck_ticks) * DT
	var xfs := ",".join(w.xinfa.keys())
	print("%s|%s|%s|cnt%.0f|%s|sd%d|%s|t%.0f|Lv%d|k%d|dmg%.0f|dps%.0f|dpct%.1f|shi%d|s9:%.0f|s18:%.0f|s24:%.0f|awk:%.0f|awkLv%d|pkpm%.0f|akpm%.0f|phm%.1f|ahm%.1f|pdm%.0f|adm%.0f|stk%.1f|xf:%s|boss:%s" % [
		tag, mode, map_id, count_mult * 100.0, tal, sd, cause, w.time, w.level, w.kills,
		total_dmg, avg_dps, dugu_pct, w.shi_total(), shi9_at, shi18_at, shi24_at, awk_at, awk_lv,
		pre_kpm, post_kpm, pre_hm, post_hm, pre_dm, post_dm, stuck_s, xfs, ";".join(w.boss_log)
	])
	w.queue_free()


func _drive_calibrated(w: GameWorld, engage: float) -> void:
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
		if d < 130.0:
			crowd += 1
			push += (pp - e.pos) / maxf(d, 1.0)

	# 优先捡宝箱与近处高价值经验（提升升级速度）
	var goal_dir := Vector2.ZERO
	var has_chest := false
	for c in w.chests:
		if pp.distance_to(c) < 1200.0:
			goal_dir = (c - pp).normalized()
			has_chest = true
			break
	if not has_chest:
		var best_g := 520.0
		for g in w.gem_pos:
			var gd := pp.distance_to(g)
			if gd < best_g:
				best_g = gd
				goal_dir = (g - pp).normalized()

	var dir := Vector2.from_angle(w.time * 0.5)
	if nearest != null:
		var to := (nearest.pos - pp) / maxf(nd, 1.0)
		var strafe := to.orthogonal()
		if crowd >= 6:
			dir = (push.normalized() * 1.6 + strafe * 0.4).normalized()
		elif has_chest:
			dir = goal_dir
		elif goal_dir != Vector2.ZERO and (nd > engage * 1.1 or crowd <= 2):
			dir = (goal_dir * 0.8 + strafe * 0.2).normalized()
		elif boss_alive != null and pp.distance_to(boss_alive.pos) > engage * 1.4:
			dir = (boss_alive.pos - pp).normalized()
		elif nd > engage * 1.15:
			dir = to
		elif nd < engage * 0.7:
			dir = (-to + strafe * 0.5).normalized()
		else:
			dir = strafe
	elif goal_dir != Vector2.ZERO:
		dir = goal_dir

	# 简单绕障：若前方 42px 撞墙/物件，尝试左右 ±45° / ±90° / ±135°
	dir = _steer_clear(w, dir)

	var ds := TestBot.danger_escape(w)
	if ds[0] != Vector2.ZERO:
		dir = _steer_clear(w, ds[0])
		if bool(ds[1]) and w.invuln <= 0.0:
			w.input_dash = true

	w.input_move = dir
	if crowd >= 4 and w.invuln <= 0.0:
		w.input_dash = true
	# Boss 战也释放大招（原版仅 crowd > 10 才放）
	if (crowd > 10 or boss_alive != null) and w.neili >= w.st("max_neili") * 0.7 and w.can_burst():
		w.input_ult = true


func _steer_clear(w: GameWorld, want: Vector2) -> Vector2:
	if want.length() < 0.01:
		return want
	if not _is_blocked(w, w.player_pos + want * 44.0):
		return want
	for deg in [45.0, -45.0, 90.0, -90.0, 135.0, -135.0, 180.0]:
		var cand := want.rotated(deg_to_rad(deg))
		if not _is_blocked(w, w.player_pos + cand * 44.0):
			return cand
	return want


func _is_blocked(w: GameWorld, p: Vector2) -> bool:
	if w.map_layout != null and (not w.map_layout.contains(p) or w.map_layout.edge_dist(p) < 28.0):
		return true
	if w.map_art != null and w.map_art.has_blockers and w.map_art.blocked(p, 18.0):
		return true
	return false


func _resolve_dugu_cards(w: GameWorld, r: RandomNumberGenerator) -> void:
	while (w.pending_levels > 0 or w.pending_chests > 0) and not w.over:
		var ch: Array = w.roll_chest_choices() if w.pending_chests > 0 else w.roll_choices()
		if ch.is_empty():
			break
		var best := -INF
		var pick: Dictionary = ch[0]
		for c in ch:
			var sc := _score_dugu_card(w, c) + r.randf() * 0.2
			if sc > best:
				best = sc
				pick = c
		w.apply_choice(pick)


func _score_dugu_card(w: GameWorld, c: Dictionary) -> float:
	var kind := str(c["kind"])
	var id := str(c.get("id", ""))
	match kind:
		"shi_new":
			return 24.0
		"shi_up":
			return 22.0 + float(c.get("gain", 1)) * 2.0
		"up_skill":
			if id == "dugu":
				var dir_bonus: float = {"cooldown": 11.0, "damage": 10.0, "range": 9.0, "hits": 9.0, "crit": 7.0, "targets": 8.0}.get(str(c.get("dir", "")), 5.0)
				return 16.0 + dir_bonus + float(c.get("tier", 0)) * 2.0
			return 3.0
		"new_xinfa":
			if id == "wuxiang" or id == "lingxi":
				return 20.0
			if id == "gangqi" or id == "chunyang":
				return 13.0
			return 6.0
		"up_xinfa":
			if id == "wuxiang" or id == "lingxi":
				return 17.0
			return 8.0
		"enhance":
			return 14.0
		"new_skill":
			# 不拿额外副技能稀释九变与九式卡池（模拟真人单核九变）
			return -5.0
	return 1.0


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
	if score >= 20:
		return {"weapon": "weapon.1.111", "coat": "coat.1.222"}
	if score >= 10:
		return {"weapon": "weapon.1.111"}
	return {}
