class_name SwordSkills
extends RefCounted
## 剑侠流派的 9 个攻击技能 + 无迹九变剑。每个技能的"专属强化"在 enhanced() 分支里实现。
## 无迹九变剑是特殊路线：不学其他招式，只领悟「式」（见 GameWorld.shi），多个式的效果同时生效。

const SWORD_BLUE := Color("#8ab4d8")


static func create(skill_id: String) -> SkillBase:
	match skill_id:
		"kuang_feng": return KuangFeng.new()
		"qingsong": return QingSong.new()
		"zhongjian": return ZhongJian.new()
		"taiji_sword": return TaijiSword.new()
		"wanjian": return WanJian.new()
		"yunv": return YuNv.new()
		"pixie": return PiXie.new()
		"jinshe": return JinShe.new()
		"yitian": return YiTian.new()
		"dugu": return Dugu.new()
	push_error("未知剑侠招式: " + skill_id)
	return null


## 猎风疾影剑：近身快剑。强化「风卷残云」：每第四剑的风刃贯穿并回血。
class KuangFeng extends SkillBase:
	var combo := 0

	func fire() -> bool:
		var reach := p("reach")
		var t := w.nearest_enemy(reach + 30.0)
		if t == null:
			return false
		var a := (t.pos - w.player_pos).angle()
		combo += 1
		if int(w.st("t_jifeng")) > 0 and combo % 8 == 0:        # 疾风骤雨：每第 8 剑变成 360° 风暴
			w.fx_slash(w.player_pos, a, reach, TAU * 0.5, true, fxid("slash"))
			w.area_hit(self, w.player_pos, reach * 1.15, p("damage") * 2.5, 200.0)
			w.add_fx("ring", w.player_pos, 0.4, {"r0": 15.0, "r1": reach * 1.15, "color": SwordSkills.SWORD_BLUE, "vfx": "burst_wind"})
			return true
		w.fx_slash(w.player_pos, a, reach, p("arc"), false, fxid("slash"))
		w.cone_hit(self, w.player_pos, a, p("arc") * 0.5, reach, p("damage"), 90.0, false)
		if empowered:
			w.cone_hit(self, w.player_pos, a, p("arc") * 0.5, reach, p("damage") * 0.8, 60.0, false)
		if combo % 4 == 0:
			var sl := int(w.st("t_sijian"))                       # 四剑成风：剑风多 1/2 道，伤害 +30%/60%
			var o := {"speed": 460.0, "radius": 22.0, "life": 0.55, "knock": 140.0,
				"pierce": int(ev(3, 4, 5)) if enhanced() else 1, "damage": p("damage") * (1.6 + 0.2 * elv()) * (1.0 + 0.3 * float(sl))}
			for k in 1 + sl:
				w.spawn_proj(self, a + (float(k) - float(sl) * 0.5) * 0.28, o)
			if enhanced():
				w.heal_player(ev(0.6, 1.0, 1.4), true)
		return true


## 劲柏凌霜剑：稳健的连刺。剑锋前有 2 个以上敌人时化作「松涛」，更宽更重。强化「松涛阵阵」：松涛同时射出扇形剑气。
class QingSong extends SkillBase:
	var combo := 0

	func fire() -> bool:
		var reach := p("reach")
		var t := w.nearest_enemy(reach + 30.0)
		if t == null:
			return false
		var a := (t.pos - w.player_pos).angle()
		var crowd := 0                          # 剑锋前的敌人 ≥ 2 个：自动化作「松涛」横扫一片（人越多越凶）
		for e in w._query(w.player_pos, reach):
			if e.alive and not e.is_prop and e.pos.distance_to(w.player_pos) < reach + e.radius and absf(wrapf((e.pos - w.player_pos).angle() - a, -PI, PI)) <= p("arc") * 0.5 + 0.15:
				crowd += 1
		combo += 1
		var jb := int(w.st("t_jinbo"))                            # 劲柏不折：每第 3 次刺击必暴击，剑锋加长
		var third := jb > 0 and combo % 3 == 0
		if third:
			reach *= 1.0 + 0.15 * float(jb)
		var sl := int(w.st("t_songtao")) > 0                      # 松涛万籁：不再需要 ≥2 个敌人，人越多越凶
		var wave := crowd >= 2 or empowered or sl
		var arc := p("arc") * (2.2 if wave else 1.0)
		w.fx_slash(w.player_pos, a, reach, arc * (1.0 if fxid("slash") == "" else 1.0), wave, "sw_qingsong_wave" if (wave and w.vfx.has("sw_qingsong_wave")) else fxid("slash"))
		var dm := p("damage") * (1.7 if wave else 1.0) * (1.0 + (0.1 * float(mini(8, crowd)) if sl else 0.0))
		w.cone_hit(self, w.player_pos, a, arc * 0.5, reach, dm, p("knock") * (1.6 if wave else 1.0), third)
		if wave and enhanced():
			var n := int(ev(3, 4, 5))
			for i in n:
				w.spawn_proj(self, a + (i - (n - 1) * 0.5) * 0.2, {"speed": 520.0, "radius": 10.0, "life": 0.6, "pierce": 2,
					"knock": 60.0, "damage": p("damage") * ev(0.6, 0.8, 1.0)})
		return true


## 沉渊重剑：缓慢而沉重。强化「沉渊震岳」：落地冲击波并击晕。
class ZhongJian extends SkillBase:
	var _n := 0

	func fire() -> bool:
		var reach := p("reach")
		var t := w.nearest_enemy(reach + 30.0)
		if t == null:
			return false
		var a := (t.pos - w.player_pos).angle()
		_n += 1
		var crush := int(w.st("t_chenyuan")) > 0 and _n % 3 == 0         # 沉渊·崩：每第 3 次重击 ×1.8 并击晕周围
		w.fx_slash(w.player_pos, a, reach, p("arc"), true, fxid("slash"))
		w.cone_hit(self, w.player_pos, a, p("arc") * 0.5, reach, p("damage") * (1.8 if crush else 1.0), p("knock"), empowered)
		if crush:
			for e in w._query(w.player_pos, reach + 60.0):
				if e.alive and e.pos.distance_to(w.player_pos) < reach + 60.0 + e.radius:
					w.stun_enemy(e, 1.5)
		var zl := int(w.st("t_zhendi"))                                # 震地余波：落地后追加冲击波
		if zl > 0:
			w.area_hit(self, w.player_pos + Vector2.from_angle(a) * reach * 0.6, 120.0, p("damage") * (0.1 + 0.2 * float(zl)), 200.0)
		w.add_shake(4.0)
		if enhanced():
			var sr := ev(110.0, 140.0, 170.0)
			w.area_hit(self, w.player_pos + Vector2.from_angle(a) * reach * 0.6, sr, p("damage") * ev(0.6, 0.8, 1.0), 260.0, 0.8)
			w.add_fx("ring", w.player_pos + Vector2.from_angle(a) * reach * 0.6, 0.35, {"r0": 15.0, "r1": sr, "color": GameWorld.INK})
		return true


## 圆转绵剑：周身圆弧，把敌方弹幕原路打回。强化「四两拨千斤」：每打回一枚弹幕，这一剑伤害提高。
class TaijiSword extends SkillBase:
	var _reflected := 0

	func _hostile_near(r: float) -> Array[Projectile]:
		var out: Array[Projectile] = []
		for pr in w.projs:
			if pr.hostile and pr.pos.distance_to(w.player_pos) < r:
				out.append(pr)
		return out

	func fire() -> bool:
		var r := p("radius") * (1.4 if empowered else 1.0)
		var hostile := _hostile_near(r)
		if not w.any_enemy_within(w.player_pos, r + 20.0) and hostile.is_empty():
			return false
		for pr in hostile:                     # 以柔克刚：把敌方弹幕原路打回去（不再只是抹掉）
			pr.hostile = false
			pr.cuttable = false
			pr.hit.clear()
			pr.vel = -pr.vel
			pr.speed = pr.vel.length()
			pr.angle = pr.vel.angle()
			pr.damage = p("damage") * 0.6 * (1.0 + 0.5 * w.st("t_huijing"))
			pr.pierce = 2
			pr.life = 1.5
			pr.skill_id = id
			pr.tags = tags()
			if w.vfx.has("proj_taiji_reflect"):
				pr.vfx_id = "proj_taiji_reflect"
			if w.vfx.has("sw_taiji_reflect") and w.effects.size() < GameWorld.MAX_EFFECTS:
				w.add_fx("ring", pr.pos, 0.35, {"r0": 10.0, "r1": 10.0, "color": Color.WHITE, "vfx": "sw_taiji_reflect", "size": 160.0})
		if int(w.st("t_taijiwu")) > 0:                           # 太极无极：每打回 5 发弹幕，释放一圈全屏反震
			_reflected += hostile.size()
			if _reflected >= 5:
				_reflected = 0
				w.area_hit(self, w.player_pos, 600.0, p("damage") * 1.5, 300.0)
				w.add_fx("ring", w.player_pos, 0.5, {"r0": 20.0, "r1": 600.0, "color": GameWorld.JADE, "vfx": "ring_taiji", "size": 1100.0})
		var mult := 1.0 + (minf(1.5, hostile.size() * ev(0.1, 0.15, 0.2)) if enhanced() else 0.0)
		w.area_hit(self, w.player_pos, r, p("damage") * mult, p("knock"))
		w.add_fx("ring", w.player_pos, 0.35, {"r0": 15.0, "r1": r, "color": GameWorld.JADE, "vfx": fxid("ring") if fxid("ring") != "" else "ring_taiji"})
		return true


## 千锋聚啸剑：扇形飞剑齐发。强化「剑雨」：命中后分裂成两柄小剑。
class WanJian extends SkillBase:
	func fire() -> bool:
		var reach := p("speed") * p("life")
		var t := w.nearest_enemy(reach)
		if t == null:
			return false
		var n := int(p("count")) + (3 if empowered else 0)
		var base := (t.pos - w.player_pos).angle()
		if fxid("muzzle") != "":
			w.add_fx("trail", w.player_pos + Vector2.from_angle(base) * 40.0, 0.4, {"vfx": fxid("muzzle"), "size": 220.0 * (1.0 + float(mods["range"])), "angle": base})
		for i in n:
			var o := {}
			if enhanced():
				o["split"] = 2
			var pr := w.spawn_proj(self, base + (i - (n - 1) * 0.5) * 0.22, o)
			if int(w.st("t_wanjian_gui")) > 0:                # 千锋回燕：飞到尽头折返，再射一次（50%）
				pr.boomerang = true
				pr.ret_mult = 0.5
		return true


## 兰溪双影剑：回身一圈剑光，命中回血。强化「双剑合璧」：追加更大的第二圈。
class YuNv extends SkillBase:
	func _ring(r: float, dmg: float) -> int:
		var n := 0
		for e in w._query(w.player_pos, r):
			if e.alive and e.pos.distance_to(w.player_pos) < r + e.radius:
				n += 1
		w.area_hit(self, w.player_pos, r, dmg, p("knock"))
		w.add_fx("ring", w.player_pos, 0.35, {"r0": 15.0, "r1": r, "color": Color("#e8e0c8"), "vfx": fxid("ring")})
		return n

	func fire() -> bool:
		var r := p("radius")
		if not w.any_enemy_within(w.player_pos, r + 20.0):
			return false
		var n := _ring(r, p("damage"))
		if enhanced():
			n += _ring(r * ev(1.3, 1.45, 1.6), p("damage") * 0.8)
		var sy := int(w.st("t_shuangying"))                      # 双影叠舞：追加第二圈（40%/70%）
		if sy > 0:
			n += _ring(r * 1.15, p("damage") * (0.1 + 0.3 * float(sy)))
		if int(w.st("t_lanxi")) > 0:                             # 兰溪长流：清除身周弹幕，3 秒移速 +20%
			w.cut_hostile_projs(w.player_pos, r * 1.3)
			w.tal_spd_t = 3.0
			w.tal_spd_v = 0.2
		var cap := 6.0 if empowered else 4.0
		var heal := minf(cap, n * float(def.get("heal_hit", 0.5)) * (1.5 if empowered else 1.0))
		w.heal_player(heal, true)
		return true


## 残影掠光剑：闪现到最近的敌人身边刺击，出手无敌。强化「回光返刺」：落地后再补一圈。
class PiXie extends SkillBase:
	func fire() -> bool:
		var rng_tp := float(def.get("range_tp", 340.0)) * (1.0 + float(mods["range"]))
		var t := w.nearest_enemy(rng_tp)
		if t == null:
			return false
		var dir := (t.pos - w.player_pos).normalized()
		var from := w.player_pos
		w.player_pos = t.pos - dir * (t.radius + 28.0)
		w.facing = dir
		w.invuln = maxf(w.invuln, 0.3)
		w.add_fx("ring", from, 0.3, {"r0": 26.0, "r1": 6.0, "color": GameWorld.VERMILION})
		var a := dir.angle()
		if fxid("arrive") != "":
			w.add_fx("trail", w.player_pos + Vector2.from_angle(a) * 20.0, 0.3, {"vfx": fxid("arrive"), "size": p("reach") * 2.6, "angle": a})
		else:
			w.fx_slash(w.player_pos, a, p("reach"), p("arc"), true)
		w.cone_hit(self, w.player_pos, a, p("arc") * 0.5, p("reach") + 14.0, p("damage"), 200.0, empowered)
		if enhanced():
			var sr := ev(90.0, 120.0, 150.0)
			w.area_hit(self, w.player_pos, sr, p("damage") * 0.8, 200.0)
			w.add_fx("ring", w.player_pos, 0.3, {"r0": 10.0, "r1": sr, "color": GameWorld.VERMILION})
		var yl := int(w.st("t_yingsui"))                         # 影随身动：2 秒内下一次攻击增伤
		if yl > 0:
			w.ys_buff = 0.2 * float(yl)
			w.ys_t = 2.0
		if int(w.st("t_yulian")) > 0:                            # 残光留影·极：残影 1 秒后再刺一次
			w.add_zone({"kind": "impact", "skill": self, "pos": w.player_pos, "r": p("reach") * 1.1, "delay": 1.0, "t": 0.0, "dmg": p("damage"), "stun": 0.0, "crack": false, "elv": 0})
		return true


## 蜿蜒曲锋剑：曲锋锥，命中叠毒。强化「曲锋毒爆」：中毒者死亡时毒雾爆开。
class JinShe extends SkillBase:
	func fire() -> bool:
		var reach := p("speed") * p("life")
		var n := int(p("count"))
		var ts := w.nearest_n(reach, n)
		if ts.is_empty():
			return false
		for t in ts:
			w.spawn_proj(self, (t.pos - w.player_pos).angle(), {"poison": float(def.get("poison", 8.0)) * (1.0 + float(mods["debuff"]))})
		return true


## 断云裂帛剑：前方极宽的巨大剑光。强化「斩蛟之势」：额外射出贯穿剑气。
class YiTian extends SkillBase:
	func fire() -> bool:
		var reach := p("reach") * (1.5 if empowered else 1.0)
		var t := w.nearest_enemy(reach + 30.0)
		if t == null:
			return false
		var a := (t.pos - w.player_pos).angle()
		w.fx_slash(w.player_pos, a, reach, p("arc"), true, fxid("slash"))
		var yk := int(w.st("t_yunkai"))
		var zy := int(w.st("t_zhanyun")) > 0
		var inside: Array[Enemy] = []
		if yk > 0 or zy:
			for e in w._query(w.player_pos, reach + 40.0):
				if e.alive and e.pos.distance_to(w.player_pos) < reach + e.radius and absf(wrapf((e.pos - w.player_pos).angle() - a, -PI, PI)) <= p("arc") * 0.5 + 0.15:
					inside.append(e)
		w.cone_hit(self, w.player_pos, a, p("arc") * 0.5, reach, p("damage"), p("knock"), false)
		for e in inside:
			if yk > 0 and e.alive:                              # 云开见日：防御 −15%/−25%
				e.def_down = 0.15 if yk == 1 else 0.25
				e.def_down_t = 3.0
			if zy and not e.alive:                              # 斩云·极：击杀处再斩出追击剑气
				w.spawn_proj(self, a, {"pos": e.pos, "speed": 520.0, "radius": 20.0, "life": 0.5, "pierce": 3, "knock": 100.0, "damage": p("damage") * 0.6})
		if enhanced():
			w.spawn_proj(self, a, {"speed": 540.0, "radius": 30.0, "life": ev(0.6, 0.75, 0.9), "pierce": 5, "knock": 160.0,
				"damage": p("damage") * ev(1.0, 1.3, 1.6)})
		return true


## 无迹九变剑：起手很弱；「式」的效果全部同时生效。
## 总层 > 20：万法皆破（破绽 + 蔓延）；总层 > 30：真·无迹九变剑（闪现连刺、必破绽必暴击、几率 2/4/9 连击，封印轻功）。
class Dugu extends SkillBase:
	const ORDER := ["zong", "po_jian", "po_dao", "po_qiang", "po_bian", "po_suo", "po_zhang", "po_arrow", "po_qi"]
	const TRUE_NAMES := ["分锋变", "贯甲变", "掠空变", "折锋变", "滞步变", "震浪变", "落矢变", "化劲变", "总纲变"]
	var wb_hits: Dictionary = {}     # 破兵微步：本次出手已命中的敌人
	var wb_cd := 0.0
	var wb_count := 0                # 统计：破兵微步触发次数（测试用）
	var combo_total := 0             # 真形态本次出手的连击段数（1 / 2 / 4 / 9，复剑再 +1）= 斩击线条的道数
	var combo_mult := 1.0            # 真形态本次出手的伤害倍率（只出一剑，连击体现在倍率上）
	var sb_left := 0                 # 剑破天下：剩余闪现次数
	var sb_t := 0.0
	var sb_idx := 0
	var sb_mult := 1.0
	var sb_strikes := 0              # 统计：累计闪现次数（测试用）
	var _fire_n := 0                 # 天赋「九锋环霄」：出剑计数
	var sb_seen: Dictionary = {}
	var _shi_applied: Dictionary = {}

	func flash_range() -> float:
		return Data.T("dugu_flash_range") * (1.0 + float(mods["range"]))

	func vuln_scale() -> float:
		return 1.0 + maxf(0.0, float(mods["debuff"]) - float(_shi_applied.get("debuff", 0.0)))    # 只算天赋 / 装备 / 心法带来的，不含滞步变自带的减速

	func L(sid: String) -> int:
		return w.shi_lv(sid)

	func refresh() -> void:
		var tot := w.shi_total()
		# 前期低底伤，随「变」总层数分段加速成长（9层起加速、18层后大幅爆发），且用差值写入避免覆盖心法同修加成
		var want := {
			"damage": 0.08 * float(L("zong")) + 0.04 * float(tot) + 0.03 * float(maxi(0, tot - 8)) + 0.05 * float(maxi(0, tot - 17)),
			"cooldown": minf(0.24, 0.009 * float(tot)),
			"crit": 0.02 * float(L("zong")),
			"debuff": (0.1 + 0.02 * float(L("po_suo"))) if L("po_suo") > 0 else 0.0,
		}
		for k in want:
			var had := float(_shi_applied.get(k, 0.0))
			var nw := float(want[k])
			if not is_equal_approx(nw, had):
				mods[k] = float(mods.get(k, 0.0)) + (nw - had)
				_shi_applied[k] = nw

	func empower_cost() -> float:
		return super.empower_cost() * maxf(0.4, 1.0 - 0.05 * L("po_qi"))

	## 破兵微步（总层 ≥ 9）：一次出手命中 ≥ 2 名敌人，返还 1 点内力并缩短本招当前剩余冷却 10%（每秒最多一次）
	func note_hit(e: Enemy) -> void:
		if not w.dugu_micro() or wb_cd > 0.0:
			return
		wb_hits[e.uid] = true
		if wb_hits.size() >= 2:
			wb_hits.clear()
			wb_cd = Data.T("dugu_wb_gap")
			wb_count += 1
			w.add_neili(Data.T("dugu_wb_neili") + w.st("dugu_wb"))
			shorten_cd(maxf(0.0, cd * (1.0 - Data.T("dugu_wb_cut") - 0.05 * w.st("dugu_wb"))))
			w.add_fx("text", w.player_pos + Vector2(0, -44), 0.6, {"text": "破兵微步", "size": 16, "color": Color("#bfe8ff")})
			var pb := int(w.st("t_pobing"))                      # 破兵微步·强：2 秒移速 + 命中的敌人易伤
			if pb > 0:
				w.tal_spd_t = 2.0
				w.tal_spd_v = 0.1 * float(pb)
				w.apply_vuln(e, [0.04, 0.07, 0.10][clampi(pb, 1, 3) - 1], false)

	## 落矢变 / 万法皆破：近战斩击把范围内的敌方普通投射物全部斩落
	func _cut_in(center: Vector2, radius: float) -> void:
		if w.dugu_can_cut():
			w.cut_hostile_projs(center, radius)

	## 真形态的冷却下限：自己单独一套（dugu_true_cd_reduce_cap / dugu_true_cd_min），不套 cd_abs_min
	func true_cd_floor() -> float:
		var base := Data.T("dugu_true_cd") * Data.T("cd_base_mult")
		return maxf(base * (1.0 - Data.T("dugu_true_cd_reduce_cap")), Data.T("dugu_true_cd_min")) / streak_cd_speed()

	## 真形态出手后的最终冷却
	func true_cd() -> float:
		var base := Data.T("dugu_true_cd") * Data.T("cd_base_mult")
		return maxf(base * w.cd_mult() * maxf(0.35, 1.0 - float(mods["cooldown"])) / streak_cd_speed(), true_cd_floor())

	func tick(dt: float) -> void:
		refresh()
		wb_cd = maxf(0.0, wb_cd - dt)
		if w.dugu_true():
			if sb_left > 0:                     # 剑破天下：九连闪现，每一次是一个「式」
				w.invuln = maxf(w.invuln, 0.25)
				sb_t -= dt
				if sb_t <= 0.0:
					_sb_step()
				return
			cd_hold = maxf(0.0, cd_hold - dt)
			cd -= dt
			if cd <= 0.0:
				if _begin_true():
					start_cd(true_cd(), true_cd_floor())
				else:
					cd = 0.1
					cd_total = 0.0
			return
		super.tick(dt)

	## 起手形态：剑气（各式同时生效）
	func _opts(dmg_mult: float, homing: bool = false) -> Dictionary:
		var o := {}
		var lv_dao := L("po_dao")
		var lv_qiang := L("po_qiang")
		o["pierce"] = int(p("pierce")) + lv_dao / 2
		o["pierce_reset"] = o["pierce"]
		o["radius"] = p("radius") * (1.0 + 0.05 * lv_dao)
		o["speed"] = p("speed") * (1.0 + 0.04 * L("po_jian") + 0.05 * lv_qiang)
		o["life"] = p("life") * (1.0 + 0.05 * lv_qiang)
		o["damage"] = p("damage") * dmg_mult * (1.0 + 0.03 * lv_qiang)
		var zf := int(w.st("t_zhefeng"))                             # 折锋连环：弹射次数 +1/2/3，弹射后伤害不再衰减
		if L("po_bian") > 0:
			o["bounce"] = ceili(L("po_bian") / 3.0) + zf
			o["bounce_dmg"] = 1.0 if zf > 0 else 0.4 + 0.03 * L("po_bian")
		if L("po_suo") > 0:
			o["stun"] = 0.8
			o["stun_chance"] = (0.08 + 0.02 * L("po_suo") + 0.1 * w.st("t_zhibu")) * vuln_scale()    # 滞步冰封：定身几率 +10%/20%
		var lk := int(w.st("t_lvekong"))
		if lk > 0:
			o["far_gain"] = 0.3 * float(lk)                          # 掠空疾电：飞行越远伤害越高
		if L("po_zhang") > 0:
			o["splash"] = 50.0 + 4.0 * L("po_zhang")
			o["splash_frac"] = 0.35 + 0.03 * L("po_zhang")
		if w.dugu_stage() >= 2:
			o["vuln"] = Data.T("dugu_vuln2") * vuln_scale()
		if homing:
			o["homing"] = true
			o["turn"] = 6.0
		return o

	func fire() -> bool:
		var reach := p("speed") * p("life") * (1.0 + 0.05 * L("po_qiang"))
		var t := w.nearest_enemy(reach)
		if t == null:
			return false
		wb_hits.clear()
		var n := 1 + L("po_jian") / 3
		var base := (t.pos - w.player_pos).angle()
		var gy := 1.5 if w.guiyi_ready else 1.0                      # 九变归一：领悟后的下一次出剑 +50%
		w.guiyi_ready = false
		var o := _opts(gy)
		_fire_n += 1
		for i in n:
			var pr := w.spawn_proj(self, base + (i - (n - 1) * 0.5) * 0.16, o)
			pr.far_gain = float(o.get("far_gain", 0.0))
		if int(w.st("t_fujian")) > 0 and w.rng.randf() < 0.08 * w.st("t_fujian"):     # 复剑：同样的剑气再发一次（60%）
			var o2 := _opts(0.6 * gy)
			for i in n:
				var pr2 := w.spawn_proj(self, base + (i - (n - 1) * 0.5) * 0.16 + 0.05, o2)
				pr2.far_gain = float(o2.get("far_gain", 0.0))
		if int(w.st("t_wanjian_cap")) > 0 and _fire_n % 9 == 0:        # 九锋环霄：每第 9 次出剑，向周围一圈射出 9 道剑气（50%）
			var o3 := _opts(0.5)
			for i in 9:
				w.spawn_proj(self, TAU * float(i) / 9.0, o3)
			w.add_fx("ring", w.player_pos, 0.4, {"r0": 20.0, "r1": 160.0, "color": SwordSkills.SWORD_BLUE})
		return true

	# ---------------- 真·无迹九变剑 ----------------

	## 真形态一剑能伸到多远。「范围」加成不加距离，只加扇形角度（见 true_arc）
	func pulse_radius() -> float:
		return (Data.T("dugu_pulse_radius") + 6.0 * L("po_dao")) * (1.0 + 0.03 * L("po_qiang"))

	## 真形态的扇形角度（弧度）：没有范围加成 = 0（单体）；加成到上限 = dugu_true_arc_deg 度
	## 范围上限暂时写死在 dugu_true_range_cap（1.0 = +100%）；T043 的上限表定下来后以它为准
	func true_arc() -> float:
		var base_deg := Data.T("dugu_true_arc_base")
		var max_deg := Data.T("dugu_true_arc_deg")
		var r_eff := float(mods["range"]) + float(w.shi_total()) * Data.T("dugu_shi_range_per_lv")
		var frac := clampf(r_eff / Data.T("dugu_true_range_cap"), 0.0, 1.0)
		return deg_to_rad(lerpf(base_deg, max_deg, frac))

	## 连击段数对应的伤害倍率（只写在 game_data.json 的 dugu_combo_mult）；单击 = 1
	func combo_dmg_mult(hits: int) -> float:
		return float((Data.tuning["dugu_combo_mult"] as Dictionary).get(str(hits), 1.0))

	## 真形态要打的那一名：面向前方扇区里最近的；前方没有就取够得着的任意方向最近的（出剑时转向它）
	func _true_target(reach: float) -> Enemy:
		var half := deg_to_rad(Data.T("dugu_true_arc_deg")) * 0.5
		var front: Enemy = null
		var near: Enemy = null
		var front_d := INF
		var near_d := INF
		for e in w._query(w.player_pos, reach + 30.0):
			if not e.alive or e.is_prop:
				continue
			var to := e.pos - w.player_pos
			var d := to.length()
			if d >= reach + e.radius:
				continue
			if d < near_d:
				near_d = d
				near = e
			if d < front_d and absf(w.facing.angle_to(to)) <= half:
				front_d = d
				front = e
		return front if front != null else near

	## 本次出手打到的敌人：主目标一定在内；有扇形角度时再加上扇形里的其他敌人
	func _true_hits(t: Enemy, aim: Vector2, arc: float, reach: float) -> Array[Enemy]:
		var out: Array[Enemy] = [t]
		if arc <= 0.0:
			return out
		for e in w._query(w.player_pos, reach + 30.0):
			if e != t and e.alive and e.pos.distance_to(w.player_pos) < reach + e.radius and absf(aim.angle_to(e.pos - w.player_pos)) <= arc * 0.5:
				out.append(e)
		return out

	## 连击的斩击线条：几段连击就在目标身上交叉画几道（二连 2 道、四连 4 道、九连 9 道）
	func _slash_lines(at: Vector2, count: int, aim_angle: float, body_radius: float, color: Color) -> void:
		var half_len := body_radius + 46.0
		for k in count:
			var shift := float(k) - float(count - 1) * 0.5
			var dir := Vector2.from_angle(aim_angle + PI * 0.5 + shift * PI / float(count))
			var mid := at + Vector2.from_angle(aim_angle) * shift * 4.0
			w.add_fx("ray", mid - dir * half_len, 0.28 + 0.015 * k, {"to": mid + dir * half_len, "width": 9.0, "color": color, "cut": true, "keep": true})

	## 觉醒 / 真气爆发时触发：「真·无迹九变剑·剑破天下」——连续闪现九次，每一次是一个「式」
	func start_sword_break(delay: float = 0.0, mult: float = 1.0) -> void:
		sb_left = 9
		sb_idx = 0
		sb_t = delay
		sb_mult = mult
		sb_seen.clear()
		w.sword_break_count += 1
		w.invuln = maxf(w.invuln, delay + 1.4)
		w.add_fx("text", w.player_pos + Vector2(0, -96), 1.6, {"text": "真·无迹九变剑 · 剑破天下", "size": 30, "color": GameWorld.VERMILION})
		w.shake = maxf(w.shake, 6.0)

	## 剑破天下的目标等级：大 Boss 3 > 小 Boss 2 > 精英 1 > 普通怪 0
	func _sb_rank(e: Enemy) -> int:
		if e.is_boss:
			return 3 if e.is_final else 2
		return 1 if e.is_elite else 0

	## 画面里等级最高的敌人，同级取离自己最近的。首领和精英活着就一直打它；普通怪本轮打过的先跳过
	func _sb_pick() -> Enemy:
		var best: Enemy = null
		var best_rank := -1
		var best_d := INF
		for e in w.enemies:
			if not e.alive or e.is_prop or not w._vis(e.pos, 0.0):
				continue
			var rank := _sb_rank(e)
			if rank == 0 and sb_seen.has(e.uid):
				continue
			var d := w.player_pos.distance_squared_to(e.pos)
			if rank > best_rank or (rank == best_rank and d < best_d):
				best = e
				best_rank = rank
				best_d = d
		return best

	func _sb_step() -> void:
		var t := _sb_pick()
		if t == null:
			sb_seen.clear()                     # 普通怪都打过了一轮（敌人少）：再从头找
			t = _sb_pick()
		if t == null:
			sb_left = 0                         # 画面里没有敌人了
			return
		sb_seen[t.uid] = true
		var finisher := sb_left == 1            # 最后一击必定是九连击
		var mult := 1.6 * sb_mult * (combo_dmg_mult(9) if finisher else 1.0)
		_flash_strike(t, TRUE_NAMES[sb_idx], mult, 9 if finisher else 1)
		if finisher:
			w.add_fx("text", w.player_pos + Vector2(0, -120), 1.4, {"text": "九变归一·九连击", "size": 58, "color": Color("#ff2d55")})
			w.add_shake(8.5)
			w.trigger_hitstop(0.030)
		sb_idx += 1
		sb_left -= 1
		sb_strikes += 1
		sb_t = Data.T("dugu_sb_gap")
		if sb_left == 0:
			w.play_anim("finish", 0.45)

	## 一次闪现刺击：闪到敌人身旁，必破绽、必暴击，各式同时生效；cuts = 目标身上画几道斩击线条
	func _flash_strike(t: Enemy, label: String, mult: float, cuts: int = 1) -> void:
		var dir := (t.pos - w.player_pos).normalized()
		var from := w.player_pos
		w.player_pos = t.pos - dir * (t.radius + 26.0)
		w.facing = dir
		var dist := from.distance_to(w.player_pos)
		if w.vfx.has("flash_streak"):
			w.add_fx("trail", (from + w.player_pos) * 0.5, 0.25, {"vfx": "flash_streak", "size": maxf(90.0, dist * 1.25), "angle": dir.angle()})
			w.add_fx("trail", from, 0.4, {"vfx": "afterimage", "size": 110.0, "tint": Color(1, 1, 1, 0.75)})
		else:
			w.add_fx("ring", from, 0.3, {"r0": 30.0, "r1": 4.0, "color": SwordSkills.SWORD_BLUE})
			for i in 5:
				w.add_fx("trail", from.lerp(w.player_pos, i / 5.0), 0.3)
		w.play_anim("true_thrust", 0.2)
		Sfx.play_skill("dugu", 1 + sb_idx)
		var a := dir.angle()
		var reach := 96.0 * (1.0 + 0.04 * L("po_qiang"))
		_cut_in(w.player_pos, reach + 60.0)
		w.fx_slash(w.player_pos, a, reach, 1.0, true)
		_slash_lines(t.pos, cuts, a, t.radius, _shi_color(label))
		var dmg := p("damage") * 2.4 * Data.T("dugu_true_mult") * mult
		var vuln := Data.T("dugu_vuln3") * vuln_scale()
		var first: Enemy = null
		for e in w._query(w.player_pos, reach + 40.0):
			if not e.alive:
				continue
			var to := e.pos - w.player_pos
			if to.length() >= reach + e.radius:
				continue
			if to.length() > 20.0 and absf(wrapf(to.angle() - a, -PI, PI)) > 0.65:
				continue
			w.apply_vuln(e, vuln, false)
			w.hit_enemy(e, dmg, tags(), to.normalized() * 220.0, id, true)
			if L("po_suo") > 0 and w.rng.randf() < (0.08 + 0.02 * L("po_suo")) * vuln_scale():
				w.stun_enemy(e, 0.8)
			if first == null:
				first = e
		if first == null:
			first = t
		w.add_fx("text", first.pos + Vector2(0, -first.radius - 34), 0.9, {"text": label, "size": 26, "color": GameWorld.VERMILION})
		_chain_effects(first, dmg, vuln)

	## 折锋变（剑势转向画面里另一名敌人）和震浪变（落点爆开），闪现与范围斩共用；splash_knock：震浪的击退力
	func _chain_effects(first: Enemy, dmg: float, vuln: float, splash_knock: float = 80.0) -> void:
		if L("po_bian") > 0:
			var seen := {first.uid: true}
			var src := first.pos
			for i in ceili(L("po_bian") / 3.0):
				var nb := w._nearest_on_screen(src, seen)
				if nb == null:
					break
				seen[nb.uid] = true
				w.apply_vuln(nb, vuln, false)
				w.hit_enemy(nb, dmg * (0.4 + 0.03 * L("po_bian")), tags(), Vector2.ZERO, id, true)
				w.add_fx("ring", nb.pos, 0.2, {"r0": 4.0, "r1": 28.0, "color": SwordSkills.SWORD_BLUE})
				src = nb.pos
		if L("po_zhang") > 0:
			var sr := 50.0 + 4.0 * L("po_zhang")
			w.area_hit_raw(first.pos, sr, dmg * (0.35 + 0.03 * L("po_zhang")), tags(), id, splash_knock, 0.0, false, true)

	## 平时的真·无迹九变剑：朝面前的敌人出一剑，没有范围加成时单体、有加成时扇形。必破绽、必暴击；
	## 攻速快；有几率二 / 四 / 九连击（只出一剑，伤害乘倍率）
	func _begin_true() -> bool:
		if _true_target(pulse_radius()) == null:
			return false
		# 连击从高到低依次判定：先判 9 连，没中再判 4 连，还没中再判 2 连；中了高的，低的就不会触发
		# 各档几率只写在 game_data.json 的 dugu_combo9 / dugu_combo4 / dugu_combo2
		var cm := 1.15 if w.st("ji_sword") > 0.0 else 1.0           # 极·千锋聚啸剑：连击几率 ×1.15
		if w.rng.randf() < Data.T("dugu_combo9") * cm:
			combo_total = 9
		elif w.rng.randf() < Data.T("dugu_combo4") * cm:
			combo_total = 4
		elif w.rng.randf() < Data.T("dugu_combo2") * cm + w.streak_stat_bonus() / ((1.0 - Data.T("dugu_combo9") * cm) * (1.0 - Data.T("dugu_combo4") * cm)):    # 连斩连击率：出连击的总几率正好 +这么多
			combo_total = 2
		else:
			combo_total = 1
		combo_mult = combo_dmg_mult(combo_total)
		if int(w.st("t_fujian")) > 0 and w.rng.randf() < 0.08 * w.st("t_fujian"):        # 复剑：真形态本次倍率再 +1，斩击线条多一道
			combo_total += 1
			combo_mult += 1.0
		wb_hits.clear()
		w.dugu_combo_log.append(combo_total)
		var first_label := _shi_label()
		_combo_banner(first_label)
		_pulse(first_label, combo_mult)
		return true

	## 各「变」专属主题色
	func _shi_color(label: String) -> Color:
		match label:
			"分锋变": return Color("#5ce1ff")
			"贯甲变": return Color("#ffb830")
			"掠空变": return Color("#72d6ff")
			"折锋变": return Color("#c084ff")
			"滞步变": return Color("#8ceeff")
			"震浪变": return Color("#ff7043")
			"落矢变": return Color("#5ee89a")
			"化劲变": return Color("#38f0d0")
			_: return Color("#ff3355")

	## 连击醒目大字：XX变·二连击 / XX变·四连击 / 九变归一·九连击（斩击线条画在目标身上，见 _slash_lines）
	func _combo_banner(shi_label: String) -> void:
		if combo_total < 2:
			return
		var sc := _shi_color(shi_label)
		var txt := ""
		var size := 34
		var col := sc
		if combo_total >= 9:
			txt = "九变归一·九连击！！！"
			size = 58
			col = Color("#ff2d55")
			w.add_shake(8.5)
			w.trigger_hitstop(0.030)
		elif combo_total >= 4:
			txt = "%s·四连击！" % shi_label
			size = 44
			col = sc.lerp(Color("#ff8c42"), 0.35)
			w.add_shake(3.8)
		else:
			txt = "%s·二连击" % shi_label
			size = 34
			col = sc.lerp(Color("#ffd866"), 0.30)
		w.add_fx("text", w.player_pos + Vector2(0, -78 - mini(combo_total, 9) / 3 * 8), 1.15, {"text": txt, "size": size, "color": col})

	## 九变各异的专属剑光：都朝出剑方向画，弧宽跟着扇形角度（单体时是一道窄弧），aim_pos 是主目标位置
	func _shi_vfx(label: String, R: float, aim: float, arc: float, aim_pos: Vector2) -> Color:
		var c := _shi_color(label)
		var va := maxf(arc, 0.45)
		var at := w.player_pos
		w.add_fx("ray", at, 0.18, {"to": aim_pos, "width": 10.0, "color": c})        # 出剑的剑线
		if arc > 0.0:                                                                 # 扇形的两条边
			for side in [-0.5, 0.5]:
				w.add_fx("ray", at, 0.18, {"to": at + Vector2.from_angle(aim + arc * float(side)) * R, "width": 5.0, "color": c})
		match label:
			"分锋变":
				# 交错双剑弧：银青分锋
				w.add_fx("slash", at, 0.24, {"angle": aim + 0.16, "arc": va, "r": R * 1.08, "heavy": true, "color": c})
				w.add_fx("slash", at, 0.24, {"angle": aim - 0.16, "arc": va, "r": R * 0.92, "heavy": true, "color": Color("#e8fbff")})
			"贯甲变":
				# 熔金重弧 + 贯甲强光束
				w.add_fx("slash", at, 0.30, {"angle": aim, "arc": va, "r": R / 0.9, "heavy": true, "color": c})
				w.add_fx("ray", at, 0.24, {"to": at + Vector2.from_angle(aim) * (R * 1.10), "width": 20.0, "color": c})
			"掠空变":
				# 三层风刃向前推开
				for k in 3:
					w.add_fx("slash", at, 0.20 + 0.04 * k, {"angle": aim, "arc": va, "r": R * (0.6 + 0.25 * k), "heavy": false, "color": c})
			"折锋变":
				# 紫电折线
				var mid := at.lerp(aim_pos, 0.5) + Vector2.from_angle(aim + PI * 0.5) * 22.0
				w.add_fx("ray", at, 0.22, {"to": mid, "width": 10.0, "color": c})
				w.add_fx("ray", mid, 0.22, {"to": aim_pos, "width": 8.0, "color": Color("#eedbff")})
				w.add_fx("slash", at, 0.24, {"angle": aim, "arc": va, "r": R, "heavy": false, "color": c})
			"滞步变":
				# 寒霜弧 + 目标身上的冰环
				w.add_fx("slash", at, 0.28, {"angle": aim, "arc": va, "r": R, "heavy": false, "color": c})
				w.add_fx("ring", aim_pos, 0.36, {"r0": 4.0, "r1": 34.0, "color": c})
			"震浪变":
				# 赤橙重弧 + 落点烈光
				w.add_fx("slash", at, 0.26, {"angle": aim, "arc": va, "r": R, "heavy": true, "color": c})
				w.add_fx("splat", aim_pos, 0.26, {"r": 26.0, "color": c})
			"落矢变":
				# 翠玉双弧御箭
				w.add_fx("slash", at, 0.26, {"angle": aim, "arc": va, "r": R, "heavy": true, "color": c})
				w.add_fx("slash", at, 0.26, {"angle": aim, "arc": va, "r": R * 0.7, "heavy": false, "color": Color("#b8ffd6")})
			"化劲变":
				# 碧金双旋光弧
				w.add_fx("slash", at, 0.28, {"angle": aim - 0.12, "arc": va, "r": R, "heavy": true, "color": c})
				w.add_fx("slash", at, 0.28, {"angle": aim + 0.12, "arc": va, "r": R * 0.72, "heavy": false, "color": Color("#ffd866")})
			_:
				# 总纲变：赤红耀金双弧
				w.add_fx("slash", at, 0.30, {"angle": aim, "arc": va, "r": R / 0.9, "heavy": true, "color": c})
				w.add_fx("slash", at, 0.24, {"angle": aim, "arc": va, "r": R * 0.75, "heavy": false, "color": Color("#ffe066")})
		return c

	func _shi_label() -> String:
		var learned: Array = w.shi.keys()
		if learned.is_empty():
			return "分锋变"
		var pick := str(learned[w.rng.randi() % learned.size()])
		return w.shi_name(pick) if pick != "zong" else "总纲变"

	## 真形态的一剑：没有范围加成只打主目标，有加成打扇形；mult = 本次连击伤害倍率
	func _pulse(label: String, mult: float) -> void:
		var R := pulse_radius()
		var t := _true_target(R)
		if t == null:
			return
		var to_t := t.pos - w.player_pos
		var aim := to_t.normalized() if to_t.length() > 0.01 else w.facing
		var arc := true_arc()
		w.facing = aim
		var dmg := p("damage") * 1.7 * Data.T("dugu_true_mult") * mult * (1.0 + 0.03 * L("po_qiang"))
		var vuln := Data.T("dugu_vuln3") * vuln_scale()
		w.play_anim("true_thrust", 0.2)
		Sfx.play_skill("dugu", maxi(1, combo_total))
		_cut_in(w.player_pos, R * 1.25 + Data.T("dugu_cut_lv") * L("po_arrow"))
		var vcol := _shi_vfx(label, R, aim.angle(), arc, t.pos)
		_slash_lines(t.pos, maxi(1, combo_total), aim.angle(), t.radius, vcol)
		w.fx_slash(w.player_pos, aim.angle(), R * 0.8, maxf(arc, 0.45), true)
		var knock := Data.T("dugu_true_knock")      # 平时的剑气斩不击退（0）：怪能贴身，余波和震浪同样
		for e in _true_hits(t, aim, arc, R):
			if not e.alive:
				continue
			w.apply_vuln(e, vuln, false)
			var to := e.pos - w.player_pos
			w.hit_enemy(e, dmg, tags(), (to.normalized() if to.length() > 0.01 else aim) * knock, id, true)
			if L("po_suo") > 0 and w.rng.randf() < (0.08 + 0.02 * L("po_suo")) * vuln_scale():
				w.stun_enemy(e, 0.8)
		# 分锋变：每 3 层多一段打得更远的余波（35% 伤害），形状跟着本次出剑（单体只补在主目标身上，扇形扫扇形）
		for i in mini(3, L("po_jian") / 3):
			var Ri := R * (1.0 + 0.16 * (i + 1))
			for e in _true_hits(t, aim, arc, Ri):
				if not e.alive:
					continue
				var to := e.pos - w.player_pos
				w.hit_enemy(e, dmg * 0.35, tags(), (to.normalized() if to.length() > 0.01 else aim) * knock, id, true)
			w.add_fx("slash", w.player_pos, 0.30 + 0.05 * i, {"angle": aim.angle(), "arc": maxf(arc, 0.45), "r": Ri, "heavy": false, "color": vcol})
		w.add_fx("text", t.pos + Vector2(0, -t.radius - 34), 0.9, {"text": label, "size": 26, "color": vcol})
		_chain_effects(t, dmg, vuln, knock)
