class_name SkillBase
extends RefCounted
## 攻击技能基类。具体行为在 fist_skills.gd 等文件里继承实现。
## 约定：技能只通过 GameWorld 提供的服务（spawn_proj / area_hit / cone_hit ...）造成影响。
##
## 升级系统：技能没有固定的等级表。每次升级是「一个方向 × 一个档位」（见 Data.directions / Data.tiers），
## 效果累积在 mods 里，p() 取值时自动套用，所以具体技能的行为代码不用关心升级。

const ECHO_MULT := 0.6          # 「增加打击次数」触发的第二次出招的伤害倍率
const ECHO_DELAY := 0.22

var id := ""
var def: Dictionary = {}
var level := 1                   # = 1 + 已升级次数
var cd := 0.3
var cd_total := 0.0              # 本次冷却的总时长（HUD 的冷却转圈用；0 = 没有在冷却）
var cd_hold := 0.0               # 本次出手后至少还要等多久（冷却下限的剩余时间）：「缩短剩余冷却」的效果减不过它
var w: GameWorld
var upgrades: Array[Dictionary] = []   # [{dir, tier}]
var mods: Dictionary = {
	"damage": 0.0, "cooldown": 0.0, "range": 0.0, "targets": 0.0, "buff": 0.0,
	"debuff": 0.0, "duration": 0.0, "heal": 0.0, "hits": 0.0, "crit": 0.0, "empower": 0.0,
	"block": 0.0, "pierce_def": 0.0, "stun": 0.0, "vuln": 0.0, "crit_dmg": 0.0,          # 杨家将的方向：铁壁 / 贯穿 / 定身 / 破绽
}
var upgrade_mods: Dictionary = {}   # 仅记录本招式通过局内升级强化的累积值（不含 *_base 与心法联动）
var echoing := false
var empowered := false           # 本次出手是否催动（盈境 + 内力够）
var echo_t := -1.0
var link_applied: Dictionary = {}   # 心法「同修」联动：已经加进 mods 的数值（重算时只补差值）
var link_flags: Dictionary = {}     # 联动里的特殊效果：ying / neili_hit / vuln / bleed
var free_cast := false           # 免费释放（沉海重临）：不涨刀魂、不进冷却


func setup(world: GameWorld, skill_id: String, skill_def: Dictionary) -> void:
	w = world
	id = skill_id
	def = skill_def
	# 招式自带的特色（数据表里的 *_base）：暴击 / 减速 / 连击等从第 1 层就有
	mods["crit"] += float(def.get("crit_base", 0.0))
	mods["debuff"] += float(def.get("slow_base", 0.0))
	mods["hits"] += float(def.get("echo_base", 0.0))


## 心法联动：把本次重算的联动数值同步进 mods（和升级加成叠加，不会重复累加）
func apply_link(link: Dictionary, flags: Dictionary) -> void:
	for k in mods:
		var want := float(link.get(k, 0.0))
		var had := float(link_applied.get(k, 0.0))
		if not is_equal_approx(want, had):
			mods[k] = float(mods[k]) + (want - had)
			link_applied[k] = want
	link_flags = flags


## 当前数值 = Lv1 基础值 × 升级方向加成
func p(key: String) -> float:
	var v := Data.lv(def, key, 1)
	if key == "damage":
		v *= 1.0 + float(mods["damage"])
		if echoing:
			v *= ECHO_MULT
	elif key == "cooldown":
		v *= Data.T("cd_base_mult")                       # 全部招式的基础冷却统一在这里乘
		if not bool(def.get("fixed_cd", false)):          # 无名枪法：招式自身的强化不能缩短冷却
			v *= maxf(0.35, 1.0 - float(mods["cooldown"]))
	var m: Dictionary = def["map"]
	if (m["range"] as Array).has(key):
		v *= 1.0 + float(mods["range"])
	if (m["duration"] as Array).has(key):
		v *= 1.0 + float(mods["duration"])
	if str(m["targets"]) == key:
		v += floorf(float(mods["targets"]))
	return v


## 基础冷却（已含全局 ×cd_base_mult，不含任何缩减）
func base_cd() -> float:
	return Data.lv(def, "cooldown", 1) * Data.T("cd_base_mult")


## 连斩档位给的「冷却速度」：在上限 / 下限都套完之后再除，所以能突破下限
func streak_cd_speed() -> float:
	return 1.0 + (w.streak_stat_bonus() if w != null else 0.0)


## 冷却下限：缩减合计最多 cd_reduce_cap，且不低于 cd_abs_min 秒（连斩冷却速度可以突破）
func cd_floor() -> float:
	return maxf(base_cd() * (1.0 - Data.T("cd_reduce_cap")), Data.T("cd_abs_min")) / streak_cd_speed()


## 出手后的最终冷却：招式自身缩减（p 里）× 全局缩减（cd_mult），再套下限。所有招式都走这里
func final_cd() -> float:
	if bool(def.get("fixed_cd", false)):              # 无名枪法：招式强化不能缩短；全局缩减可以，但最短 wuming_cd_min 秒（老板定 7 秒）
		return maxf(p("cooldown") * w.cd_mult(), Data.T("wuming_cd_min")) / streak_cd_speed()
	return maxf(p("cooldown") * w.cd_mult() / streak_cd_speed(), cd_floor())


## 进入冷却：time = 本次冷却时长，floor_t = 本次冷却的下限
func start_cd(time: float, floor_t: float) -> void:
	cd = time
	cd_total = time
	cd_hold = floor_t


## 把剩余冷却缩短到 target（破兵微步、金刚震地、气海翻涌等），但不能快过冷却下限
func shorten_cd(target: float) -> void:
	cd = maxf(target, minf(cd, cd_hold))


## 直接重置冷却（无名之名、九变归一这类「重置」效果，不受下限约束）
func reset_cd() -> void:
	cd = 0.0
	cd_total = 0.0
	cd_hold = 0.0


## 催动消耗的内力（运功升级可降低，最多 −70%）
func empower_cost() -> float:
	var c := float(def.get("empower_cost", 8.0)) * Data.T("empower_cost_mult") * maxf(0.25, 1.0 - float(mods["empower"]) - w.st("empower_cut"))
	return c * 0.6 if (w != null and w.gourd_emp_t > 0.0) else c


## HUD 冷却转圈：还剩多少比例（1 = 刚出手，0 = 可以再出手）和剩余秒数
func cd_frac() -> float:
	if cd_total <= 0.2 or cd <= 0.0:
		return 0.0
	return clampf(cd / cd_total, 0.0, 1.0)


func cd_secs() -> float:
	return maxf(0.0, cd) if cd_total > 0.2 else 0.0


## 招式专属特效 id（data 里 skills.<id>.fx：slash / ring / proj / muzzle / arrive / impact / bell）；没有素材时返回 ""，调用方继续用程序绘制
func fxid(kind: String) -> String:
	var f: Variant = def.get("fx", {})
	var id := str((f as Dictionary).get(kind, "")) if f is Dictionary else ""
	return id if id != "" and w != null and w.vfx.has(id) else ""


func tags() -> Array:
	return def["tags"]


## 该技能是否装备了本局唯一的专属强化
func enhanced() -> bool:
	return w.enhance_id == id


## 专属强化等级（未强化为 0，最高 3）
func elv() -> int:
	return w.enhance_level if enhanced() else 0


## 按强化等级取值：Lv1 / Lv2 / Lv3
func ev(a: float, b: float, c: float) -> float:
	match elv():
		1: return a
		2: return b
	return c


# ---------------------------------------------------------------------
# 升级方向
# ---------------------------------------------------------------------

## 该技能可以抽到的升级方向
func available_dirs() -> Array[String]:
	var out: Array[String] = []
	var m: Dictionary = def["map"]
	var banned: Array = def.get("no_dirs", [])
	var only: Array = def.get("only_dirs", [])
	for dir in Data.directions:
		if banned.has(dir):
			continue
		if not only.is_empty() and not only.has(dir):         # 只允许特定方向的招式（无名枪法：暴击 / 连击 / 贯穿 / 定身 / 破绽）
			continue
		if bool(Data.directions[dir].get("only", false)) and only.is_empty() and not (dir == "iron" and str(def.get("school", "")) == "spear"):
			continue                                          # 专属方向：铁壁只给杨家将的招式，其余只给指定了 only_dirs 的招式
		if dir == "range" and (m["range"] as Array).is_empty():
			continue
		if dir == "duration" and (m["duration"] as Array).is_empty():
			continue
		if dir == "targets" and str(m["targets"]) == "":
			continue
		out.append(dir)
	return out


## 「增加目标」对不同技能的实际加成：穿透 +n；弹体数量 +ceil(n/2)
func target_gain(n: float) -> float:
	return n if str(def["map"]["targets"]) == "pierce" else ceilf(n / 2.0)


func _dir_mod_key(dir: String) -> String:
	return "block" if dir == "iron" else dir


func _dir_is_raw(dir: String) -> bool:
	return dir == "targets" or dir == "buff"


## 预览某方向强化后的变化（展示单位与 mods 单位）：{cur, next, delta, cap, cur_mod, delta_mod, cap_mod, raw_v}
func preview_upgrade(dir: String, tier: int) -> Dictionary:
	var d: Dictionary = Data.directions[dir]
	var raw_v := float(d["values"][tier])
	var disp_v := target_gain(raw_v) if dir == "targets" else raw_v
	var cap_disp := float(d.get("cap", 0.0))
	var mk := _dir_mod_key(dir)
	var is_raw := _dir_is_raw(dir)
	var cur_mod := float(upgrade_mods.get(mk, 0.0))
	var v_mod := disp_v if is_raw else (disp_v / 100.0)
	var cap_mod := cap_disp if is_raw else (cap_disp / 100.0)
	var delta_mod := Data.curve_step(cur_mod, v_mod, cap_mod)
	var cur_disp := cur_mod if is_raw else (cur_mod * 100.0)
	var delta_disp := delta_mod if is_raw else (delta_mod * 100.0)
	return {
		"cur": cur_disp,
		"next": cur_disp + delta_disp,
		"delta": delta_disp,
		"cap": cap_disp,
		"cur_mod": cur_mod,
		"delta_mod": delta_mod,
		"cap_mod": cap_mod,
		"raw_v": disp_v,
		"is_raw": is_raw,
	}


func add_upgrade(dir: String, tier: int) -> void:
	var pv := preview_upgrade(dir, tier)
	var mk := _dir_mod_key(dir)
	var delta_mod := float(pv["delta_mod"])
	upgrades.append({"dir": dir, "tier": tier})
	level = 1 + upgrades.size()
	upgrade_mods[mk] = float(upgrade_mods.get(mk, 0.0)) + delta_mod
	mods[mk] = float(mods[mk]) + delta_mod


## 升级卡片上的效果文字：统一显示「现在 → 强化后（+增量）」
func upgrade_text(dir: String, tier: int) -> String:
	var d: Dictionary = Data.directions[dir]
	var pv := preview_upgrade(dir, tier)
	var cur := float(pv["cur"])
	var nxt := float(pv["next"])
	var dlt := float(pv["delta"])
	var label := str(d.get("name", dir))
	var near := float(pv["raw_v"]) > 0.0 and dlt / float(pv["raw_v"]) < 0.25
	var suffix := "（接近上限）" if near else ""
	if dir == "targets":
		var ci := int(floorf(cur))
		var ni := int(floorf(nxt))
		var di := ni - ci
		return "目标 +%d → +%d（+%d）%s" % [ci, ni, di, suffix]
	if dir == "buff":
		return "出招回内 +%s → +%s（+%s）%s" % [Data._fmt(cur), Data._fmt(nxt), Data._fmt(dlt), suffix]
	if dir == "cooldown":
		return "冷却 -%s%% → -%s%%（-%s%%）%s" % [Data._fmt(cur), Data._fmt(nxt), Data._fmt(dlt), suffix]
	if dir == "empower":
		return "催动省内 -%s%% → -%s%%（-%s%%）%s" % [Data._fmt(cur), Data._fmt(nxt), Data._fmt(dlt), suffix]
	if dir == "heal":
		return "吸血 %s%% → %s%%（+%s%%）%s" % [Data._fmt(cur), Data._fmt(nxt), Data._fmt(dlt), suffix]
	return "%s +%s%% → +%s%%（+%s%%）%s" % [label, Data._fmt(cur), Data._fmt(nxt), Data._fmt(dlt), suffix]


# ---------------------------------------------------------------------
# 出招
# ---------------------------------------------------------------------

func tick(dt: float) -> void:
	if echo_t >= 0.0:
		echo_t -= dt
		if echo_t < 0.0:
			echoing = true
			fire()
			echoing = false
	cd_hold = maxf(0.0, cd_hold - dt)
	cd -= dt
	if w.huima_t > 0.0 and id == "yangjia_spear":      # 回马连环·极：游龙突后杨家枪法冷却走得快一倍（不快过冷却下限）
		shorten_cd(cd - dt)
	if cd <= 0.0:
		empowered = w.can_empower(empower_cost())
		var yuan: bool = w.yuanman_ready and str(def.get("school", "")) == "fist"     # 天赋「盈而圆满」：这一次出手免费催动 + 必暴击
		if yuan:
			empowered = true
		var bd := w.baodao_try(self)         # 刀魂满：这一次出手是「霸刀破岳」
		if fire():
			Sfx.play_skill(id)
			if yuan:
				w.yuanman_ready = false
				w.yuanman_cd = [8.0, 6.0, 4.0][clampi(int(w.st("t_yuanman")), 1, 3) - 1]
				w.force_crit_t = 0.3
			elif empowered:
				w.pay_empower(empower_cost())
			start_cd(final_cd(), cd_floor())
			_after_fire()
			w.fist_after_cast(self)
			if bd:
				w.baodao_done()
		else:
			cd = 0.12
			cd_total = 0.0        # 只是在等目标出现，不算冷却
		w.baodao = false
		empowered = false


func _after_fire() -> void:
	if def.has("anim"):
		w.play_anim(str(def["anim"]), 0.3)
	if float(mods["buff"]) > 0.0:
		w.add_neili(float(mods["buff"]))
	if str(def.get("school", "")) == "spear" and str(def.get("route", "")) == "spear":
		w.spear_fire_n += 1
	var hc := float(mods["hits"])
	var melee := tags().has("近战")
	if melee:
		hc += 0.1 * w.st("t_liandan")                       # 通用机制「连段」：近战招式有几率多打一段
	hc += w.streak_stat_bonus()                             # 连斩档位的连击率（不受招式连击几率上限限制）
	if hc > 0.0 and w.rng.randf() < hc:
		echo_t = ECHO_DELAY
	_generic_talents(melee)


## 通用天赋机制（按招式标签生效，各职业共用）：隔山打牛（近战）/ 剑气外放（近战）/ 余震（范围）
func _generic_talents(melee: bool) -> void:
	var gl := int(w.st("t_geshan"))
	var jl := int(w.st("t_jianqi"))
	var yl := int(w.st("t_yuzhen"))
	if melee and (gl > 0 or jl > 0) and def.has("reach"):
		var t := w.nearest_enemy(float(def["reach"]) + 60.0)
		if t != null:
			var dir := (t.pos - w.player_pos).normalized()
			if gl > 0:
				var at := t.pos + dir * 70.0
				w.area_hit(self, at, 65.0, p("damage") * 0.12 * float(gl), 150.0)
				w.add_fx("ring", at, 0.25, {"r0": 8.0, "r1": 65.0, "color": GameWorld.INK})
			if jl > 0:
				w.spawn_proj(self, dir.angle(), {"speed": 520.0, "radius": 16.0, "life": 0.55, "pierce": 2, "knock": 60.0, "damage": p("damage") * 0.3 * float(jl)})
	if yl > 0 and tags().has("范围"):
		var t2 := w.nearest_enemy(float(def.get("reach", def.get("radius", 120.0))) + 80.0)
		var at2 := t2.pos if t2 != null else w.player_pos
		w.add_zone({"kind": "impact", "skill": self, "pos": at2, "r": maxf(70.0, float(def.get("radius", def.get("reach", 100.0))) * 0.9), "delay": 0.6, "t": 0.0,
			"dmg": p("damage") * (0.05 + 0.15 * float(yl)), "stun": 0.0, "crack": false, "elv": 0})


## 返回 true 表示成功出手（进入冷却）；false 表示条件不满足（稍后重试）
func fire() -> bool:
	return false


## 命中前的额外伤害倍率 / 必暴击 / 对护盾的伤害倍率（刀客的招式按目标状态改写）
func hit_mult(_e: Enemy) -> float:
	return 1.0


func hit_crit(_e: Enemy) -> bool:
	return false


## 无视目标防御的比例（无名枪法）
func ignore_def() -> float:
	return 0.0


## HUD 上显示的招式名（无名枪法带等级）
func display_name() -> String:
	return str(def["name"])


func shield_mult() -> float:
	return 1.0


## 真气爆发 / 霸刀破岳时调用（斩蛟沉海刀「沉海重临」使用）
func on_burst() -> void:
	pass


func on_baodao() -> void:
	pass


## 玩家受击时调用，返回减免后的伤害（回澜卸力诀等防御类技能使用）
func on_hurt(amount: float) -> float:
	return amount


func hit(e: Enemy, base: float, knock_vec: Vector2 = Vector2.ZERO, force_crit: bool = false) -> float:
	return w.hit_enemy(e, base, tags(), knock_vec, id, force_crit)
