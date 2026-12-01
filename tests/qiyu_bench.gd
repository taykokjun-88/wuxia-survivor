extends Node
## 临时测量（只在对比分支上）：会选卡的无敌 bot 打到各时间点时，对身边一个「奇遇守卫大小」的靶子正面打 8 秒的单体秒伤。

const DT := 1.0 / 60.0
const CHECKS: Array[float] = [95.0, 200.0, 300.0, 420.0, 540.0]
const WINDOW := 8.0


func _ready() -> void:
	var lines: PackedStringArray = []
	var by_t: Dictionary = {}
	for map_id in ["black_wind", "guangming", "tongren"]:
		for starter in ["chain_fist", "kuang_feng", "dugu", "wuhu_blade", "yangjia_spear"]:
			var row: PackedStringArray = []
			var w := GameWorld.new()
			w.rng_seed = 41
			add_child(w)
			w.god = true
			w.start_run(starter, "tashue", map_id)
			var pick := RandomNumberGenerator.new()
			pick.seed = 41
			for t in CHECKS:
				while w.time < t and not w.over:
					TestBot.drive(w, TestBot.engage_for(w))
					w.step(DT)
					TestBot.resolve_choices(w, pick, true)
				if w.over:
					break
				w.qiyu.clear()
				w.qiyu_next_t = 1.0e9
				var g: Enemy = w._spawn_enemy("soldier", w.player_pos + Vector2(150, 0))
				g.is_elite = true
				g.behavior = ""
				g.speed = 0.0
				g.damage = 0.0
				g.defense = 0.0
				g.radius = 24.0
				g.max_hp = 1.0e10
				g.hp = g.max_hp
				var t0 := w.time
				while w.time < t0 + WINDOW and not w.over:
					TestBot.drive(w, TestBot.engage_for(w))
					var to := g.pos - w.player_pos
					var eng := TestBot.engage_for(w)
					w.input_move = to.normalized() if to.length() > eng else (to.orthogonal().normalized() if to.length() > eng * 0.5 else -to.normalized())
					w.step(DT)
					TestBot.resolve_choices(w, pick, true)
				var dps := (g.max_hp - g.hp) / WINDOW
				g.alive = false
				row.append("%d:%d(Lv%d)" % [int(t), int(dps), w.level])
				if not by_t.has(t):
					by_t[t] = []
				(by_t[t] as Array).append(dps)
			var ln := "%s %s | %s" % [map_id, starter, " ".join(row)]
			print(ln)
			lines.append(ln)
			remove_child(w)
			w.free()
	for t in CHECKS:
		var a: Array = by_t.get(t, [])
		a.sort()
		if a.is_empty():
			continue
		var ln := "t=%d n=%d p10=%d p25=%d p50=%d p75=%d p90=%d" % [int(t), a.size(), int(a[int(a.size() * 0.1)]), int(a[int(a.size() * 0.25)]), int(a[a.size() / 2]), int(a[int(a.size() * 0.75)]), int(a[int(a.size() * 0.9)])]
		print(ln)
		lines.append(ln)
	print("::notice title=qiyu_bench::", "\n".join(lines).replace("%", "%25").replace("\n", "%0A"))
	get_tree().quit(0)
