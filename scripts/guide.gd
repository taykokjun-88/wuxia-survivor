class_name Guide
extends RefCounted
## 茶馆老包的图鉴：玩法 / 列传 / 招式 / 心法 / 轻功。内容与图文均由数据表自动生成，数值改了图鉴自动跟着变。

const CATEGORIES := [["play", "玩法"], ["story", "列传"], ["stage", "关卡"], ["skill", "招式"], ["xinfa", "心法"], ["qg", "轻功"]]


static func _fmt_page(text: String) -> String:
	var t := text.replace("\\n", "\n")
	var rep := {
		"{ying_at_pct}": str(int(round(Data.T("ying_at") * 100.0))),
		"{ying_dmg_pct}": str(int(round((Data.T("ying_dmg") - 1.0) * 100.0))),
		"{xu_pct}": str(int(round(Data.T("xu_below") * 100.0))),
		"{meditate_after}": "%.1f" % Data.T("meditate_after"),
		"{meditate_reduce_pct}": str(int(round(Data.T("meditate_reduce") * 100.0))),
		"{burst_min_pct}": str(int(round(Data.T("burst_min_frac") * 100.0))),
		"{yy_harmony}": str(Data.yinyang.get("harmony", {}).get("desc", "")),
		"{yy_yang}": str(Data.yinyang.get("double_yang", {}).get("desc", "")),
		"{yy_yin}": str(Data.yinyang.get("double_yin", {}).get("desc", "")),
	}
	for k in rep:
		t = t.replace(k, rep[k])
	return t


## 玩法每一页的图标、副标题与图文展示卡
static func _play_visuals(title: String) -> Dictionary:
	match title:
		"基本操作":
			return {
				"icon_path": "res://assets/icons/qinggong/feiyan.png",
				"subtitle": "键鼠 / iPad 触屏双端操作与战斗界面",
				"gallery": [
					{"path": "res://assets/icons/qinggong/feiyan.png", "label": "轻功冲刺", "sub": "空格 / 闪避", "size": 56},
					{"path": "res://assets/icons/xinfa/gangqi.png", "label": "真气爆发", "sub": "E 键 / 爆发", "size": 56},
					{"path": "res://assets/pickups/absorb.png", "label": "海纳百川", "sub": "小地图指引", "size": 56},
					{"path": "res://assets/town/npc/sage.png", "label": "暂停统计", "sub": "DPS 与联动", "size": 56},
				],
			}
		"一局的流程":
			return {
				"icon_path": "res://assets/pickups/chest.png",
				"subtitle": "出发配装 → 升级抽卡 → 斩将通关",
				"gallery": [
					{"path": "res://assets/town/npc/clerk.png", "label": "驿站出发", "sub": "招式+轻功+心法", "size": 68},
					{"path": "res://assets/pickups/chest.png", "label": "小 Boss 秘籍", "sub": "解锁专属强化", "size": 68},
					{"path": "res://assets/maps/black_wind/portrait_boss.png", "label": "决战大 Boss", "sub": "迎战守关首领", "size": 68},
				],
			}
		"内力与三境":
			return {
				"icon_path": "res://assets/icons/xinfa/chunyang.png",
				"subtitle": "盈境催动增伤 · 平境稳守 · 虚境急回",
				"gallery": [
					{"path": "res://assets/icons/xinfa/chunyang.png", "label": "盈境", "sub": "自动催动+增伤", "size": 56},
					{"path": "res://assets/icons/xinfa/changsheng.png", "label": "平境", "sub": "平稳蓄气", "size": 56},
					{"path": "res://assets/icons/xinfa/tunhai.png", "label": "虚境", "sub": "回复加速", "size": 56},
				],
			}
		"催动与入定":
			return {
				"icon_path": "res://assets/icons/xinfa/puti.png",
				"subtitle": "盈境灌注出招 · 静立入定减伤回气",
				"gallery": [
					{"path": "res://assets/icons/xinfa/gangqi.png", "label": "盈境催动", "sub": "耗内强化招式", "size": 56},
					{"path": "res://assets/icons/xinfa/puti.png", "label": "静立入定", "sub": "回气+减伤", "size": 56},
				],
			}
		"真气爆发":
			return {
				"icon_path": "res://assets/icons/xinfa/gangqi.png",
				"subtitle": "消耗全部内力 · 逆转战局的底牌",
				"gallery": [
					{"path": "res://assets/icons/xinfa/chunyang.png", "label": "阳刚护体", "sub": "双阳护盾反伤", "size": 56},
					{"path": "res://assets/icons/xinfa/hanshuang.png", "label": "阴柔回春", "sub": "双阴回血加速", "size": 56},
					{"path": "res://assets/icons/xinfa/changsheng.png", "label": "调和归元", "sub": "调和爆发 2 次", "size": 56},
				],
			}
		"破绽与罡气":
			return {
				"icon_path": "res://assets/icons/skills/dugu.png",
				"subtitle": "控场打破绽 · 催动破 Boss 罡气",
				"gallery": [
					{"path": "res://assets/icons/skills/dugu.png", "label": "定身 / 减速", "sub": "触发破绽增伤", "size": 56},
					{"path": "res://assets/icons/xinfa/tiegu.png", "label": "破除罡气", "sub": "催动伤害 ×3", "size": 56},
				],
			}
		"阴阳与合璧":
			return {
				"icon_path": "res://assets/icons/xinfa/lingxi.png",
				"subtitle": "标签机制 · 专属同修 · 阴阳三体 · 十对合璧",
				"gallery": [
					{"path": "res://assets/icons/xinfa/chunyang.png", "label": "纯阳体", "sub": "双阳爆发", "size": 56},
					{"path": "res://assets/icons/xinfa/hanshuang.png", "label": "纯阴体", "sub": "双阴续航", "size": 56},
					{"path": "res://assets/icons/xinfa/changsheng.png", "label": "调和体", "sub": "攻守兼备", "size": 56},
					{"path": "res://assets/icons/xinfa/lingxi.png", "label": "心法合璧", "sub": "10 对专属特效", "size": 56},
				],
			}
		"还丹与海纳百川":
			return {
				"icon_path": "res://assets/pickups/absorb.png",
				"subtitle": "局内掉落物图鉴一览",
				"gallery": [
					{"path": "res://assets/pickups/jar.png", "label": "小还丹", "sub": "回血 12%", "size": 60},
					{"path": "res://assets/pickups/gourd.png", "label": "大还丹", "sub": "回血 35%", "size": 60},
					{"path": "res://assets/pickups/absorb.png", "label": "海纳百川", "sub": "3 秒全图吸取", "size": 60},
					{"path": "res://assets/pickups/gem_high.png", "label": "经验珠", "sub": "升级抽卡", "size": 60},
					{"path": "res://assets/pickups/chest.png", "label": "秘籍宝箱", "sub": "专属强化", "size": 60},
				],
			}
		"关卡与推荐":
			var st_gal: Array = []
			var stage_ids := ["black_wind", "guangming", "taohua", "tongren", "yanmen", "huashan"]
			var stage_subs := {
				"black_wind": ["黑风寨 ★", "黑风铁锅王 · 10分", "res://assets/maps/black_wind/portrait_boss.png"],
				"guangming": ["赤焰巅 ★★★", "赤焰剑尊 · 13分", "res://assets/maps/guangming/portrait_s2_boss.png"],
				"taohua": ["海棠屿 ★★★★", "千机仙子 · 14分", "res://assets/maps/taohua/portrait_th_boss.png"],
				"tongren": ["少林古刹 ★★★★★", "戒怒魔僧 · 15分", "res://assets/maps/tongren/portrait_tr_boss.png"],
				"yanmen": ["雁门关 ★★★★★", "铁戟霸王 · 群侠合围", "res://assets/maps/yanmen/portrait_ym_boss.png"],
				"huashan": ["华山之巅 ★★★★★", "四宗师论剑 · 五轮制", "res://assets/maps/huashan/portrait_hs_master_1.png"],
			}
			for i in stage_ids.size():
				var sid: String = stage_ids[i]
				var info: Array = stage_subs[sid]
				var cleared := Save.is_cleared(sid)
				st_gal.append({
					"path": str(info[2]) if cleared else "res://assets/town/npc/sage.png",
					"label": str(info[0]) if cleared else ("第 %d 关 · ？？？" % (i + 1)),
					"sub": str(info[1]) if cleared else "通关后解锁档案",
					"size": 76,
					"jump_cat": "stage", "jump_idx": i,
				})
			return {
				"icon_path": "res://assets/town/npc/clerk.png",
				"subtitle": "六大江湖险地（通关后可在「关卡」页查阅详尽攻略）",
				"gallery": st_gal,
			}
		"局外成长":
			return {
				"icon_path": "res://assets/town/npc/smith.png",
				"subtitle": "竹溪村七位乡亲各司其职",
				"gallery": [
					{"path": "res://assets/town/npc/chief.png", "label": "老村长", "sub": "小村剧情", "size": 64},
					{"path": "res://assets/town/npc/smith.png", "label": "王铁匠", "sub": "装备强化/售卖", "size": 64},
					{"path": "res://assets/town/npc/master.png", "label": "武馆师父", "sub": "属性与天赋树", "size": 64},
					{"path": "res://assets/town/npc/clerk.png", "label": "驿站书吏", "sub": "选关出征", "size": 64},
					{"path": "res://assets/town/npc/sage.png", "label": "茶馆老包", "sub": "图鉴与列传", "size": 64},
					{"path": "res://assets/town/npc/herbalist.png", "label": "药师", "sub": "丹药与药葫芦", "size": 64},
					{"path": "res://assets/town/npc/innkeeper.png", "label": "客栈掌柜", "sub": "换人/登出", "size": 64},
				],
			}
		"药铺与丹药":
			return {
				"icon_path": "res://assets/pickups/gourd.png",
				"subtitle": "采药自动入囊 · 炼丹出极品 · 药葫芦 Q 键饮用",
				"gallery": [
					{"path": "res://assets/town/npc/herbalist.png", "label": "竹溪村药师", "sub": "出征丹/炼丹炉", "size": 68},
					{"path": "res://assets/pickups/gourd.png", "label": "随身药葫芦", "sub": "Q 键主动饮用", "size": 64},
					{"path": "res://assets/pickups/jar.png", "label": "战前出征丹", "sub": "每局限带 1 颗", "size": 64},
					{"path": "res://assets/pickups/brazier.png", "label": "炼丹炉", "sub": "15% 出极品丹", "size": 64},
				],
			}
		"武者":
			return _school_play_visual("fist", "拳掌内家 · 蓄劲震爆 · 拳掌无敌", "武者立绘", "近身拳掌")
		"刀客":
			return _school_play_visual("blade", "狂刀霸势 · 刀魂破盾 · 流血血爆", "刀客立绘", "破盾重刃")
		"杨家将":
			return _school_play_visual("spear", "枪棍双绝 · 铁壁格挡 · 游龙与横扫", "杨家将立绘", "忠烈长兵", "wuming_spear", "隐藏绝学")
		"剑侠与无迹九变剑":
			return _school_play_visual("sword", "白衣酒剑 · 轻灵连斩 · 九变真传", "剑侠立绘", "白衣剑客")
		"账号与角色":
			return {
				"icon_path": "res://assets/town/npc/innkeeper.png",
				"subtitle": "多角色存档 · 离线成绩补传",
				"gallery": [
					{"path": "res://assets/town/npc/innkeeper.png", "label": "客栈掌柜", "sub": "切换角色 / 登出", "size": 68},
				],
			}
	return {"icon_path": "res://assets/town/npc/sage.png", "subtitle": "", "gallery": []}


static func _school_play_visual(sc: String, sub: String, art_label: String, art_sub: String, extra_sid: String = "", extra_sub: String = "") -> Dictionary:
	var sk_ids := Data.skills.keys()
	var gal: Array = [{"path": "res://assets/char_select/%s.png" % sc, "label": art_label, "sub": art_sub, "size": 108}]
	for sid in Data.schools.get(sc, {}).get("starters", []):
		var sidx := sk_ids.find(sid)
		if sidx >= 0:
			gal.append({
				"path": "res://assets/icons/skills/%s.png" % sid,
				"label": str(Data.skills[sid]["name"]),
				"sub": "起手招式",
				"size": 54,
				"jump_cat": "skill", "jump_idx": sidx,
			})
	if extra_sid != "" and Data.skills.has(extra_sid):
		var eidx := sk_ids.find(extra_sid)
		if eidx >= 0:
			gal.append({
				"path": "res://assets/icons/skills/%s.png" % extra_sid,
				"label": str(Data.skills[extra_sid]["name"]),
				"sub": extra_sub,
				"size": 54,
				"jump_cat": "skill", "jump_idx": eidx,
			})
	return {
		"icon_path": "res://assets/icons/%s_weapons/w1.png" % sc,
		"subtitle": sub,
		"gallery": gal,
	}


## 某个分类的条目：[{title, subtitle, text, icon_kind, icon_id, icon_path, gallery}]
static func entries(cat: String) -> Array:
	var out: Array = []
	match cat:
		"play":
			for pg in Data.guide["pages"]:
				var t := str(pg["title"])
				if t.begins_with("剑侠") and not Entitlements.school_owned("sword"):
					continue                       # 没买 DLC 1：「剑侠与无迹九变剑」说明页隐藏
				var vis := _play_visuals(t)
				out.append({
					"title": t,
					"subtitle": str(vis.get("subtitle", "")),
					"text": _fmt_page(str(pg["text"])),
					"icon_kind": "", "icon_id": "",
					"icon_path": str(vis.get("icon_path", "")),
					"gallery": vis.get("gallery", []),
				})
		"story":
			return Story.bio_entries(Save.school(), Save.is_cleared("black_wind"), Save.is_cleared("guangming"), Save.is_cleared("taohua"), Save.is_cleared("tongren"), Save.is_cleared("yanmen"), Save.is_cleared("huashan"))
		"stage":
			return _stage_entries()
		"skill":
			var xf_ids := Data.xinfa.keys()
			for id in Data.skills:
				var d: Dictionary = Data.skills[id]
				var sc_name := str(Data.schools.get(str(d.get("school", "")), {}).get("name", ""))
				var gal: Array = []
				for xi in xf_ids.size():
					var xid: String = str(xf_ids[xi])
					var lk: Dictionary = Data.xinfa[xid].get("link", {})
					if lk.has(id):
						gal.append({
							"path": "res://assets/icons/xinfa/%s.png" % xid,
							"label": str(Data.xinfa[xid]["name"]),
							"sub": "同修心法",
							"size": 52,
							"jump_cat": "xinfa", "jump_idx": xi,
						})
				out.append({
					"title": str(d["name"]),
					"subtitle": "%s · %s" % [sc_name, Data.tags_text(id)],
					"text": skill_text(id),
					"icon_kind": "skills", "icon_id": id,
					"icon_path": "",
					"gallery": gal,
				})
		"xinfa":
			var sk_ids := Data.skills.keys()
			var xf_ids := Data.xinfa.keys()
			for id in xf_ids:
				var d: Dictionary = Data.xinfa[id]
				var yy_txt := "阳" if str(d.get("yy", "")) == "yang" else "阴"
				var gal: Array = []
				var lk: Dictionary = d.get("link", {})
				for sid in lk:
					var sidx := sk_ids.find(sid)
					if sidx >= 0:
						gal.append({
							"path": "res://assets/icons/skills/%s.png" % sid,
							"label": str(Data.skills[sid]["name"]),
							"sub": "同修招式",
							"size": 50,
							"jump_cat": "skill", "jump_idx": sidx,
						})
				for h in Data.harmony:
					var pr: Array = h["pair"]
					if pr.has(id):
						var other: String = str(pr[1] if pr[0] == id else pr[0])
						var oidx := xf_ids.find(other)
						if oidx >= 0:
							gal.append({
								"path": "res://assets/icons/xinfa/%s.png" % other,
								"label": str(Data.xinfa[other]["name"]),
								"sub": "合璧「%s」" % str(h["name"]),
								"size": 50,
								"jump_cat": "xinfa", "jump_idx": oidx,
							})
				out.append({
					"title": "%s【%s】" % [str(d["name"]), yy_txt],
					"subtitle": "%s · %s性心法" % [str(d.get("role", "")), yy_txt],
					"text": xinfa_text(id),
					"icon_kind": "xinfa", "icon_id": id,
					"icon_path": "",
					"gallery": gal,
				})
		"qg":
			for id in Data.qinggong:
				var d: Dictionary = Data.qinggong[id]
				out.append({
					"title": str(d["name"]),
					"subtitle": "耗内 %d · 冷却 %.1f 秒%s" % [int(d["cost"]), float(d["cd"]), " · %d 段冲刺" % int(d["charges"]) if int(d.get("charges", 1)) > 1 else ""],
					"text": qinggong_text(id),
					"icon_kind": "qinggong", "icon_id": id,
					"icon_path": "",
					"gallery": [],
				})
	return out


static func skill_text(id: String) -> String:
	var d: Dictionary = Data.skills[id]
	var lines: Array = []
	lines.append("【%s】%s" % [Data.tags_text(id), d["desc"]])
	var starter: bool = (Data.schools[str(d["school"])]["starters"] as Array).has(id)
	lines.append("\n获得方式：" + ("可作为起手招式（在驿站出发时 3 选 1），也能在局内升级时领悟。" if starter else "局内升级时，从三张卡里选「领悟」即可学会（一局最多 4 个招式）。"))
	var facts: Array = []
	if d.has("damage"):
		facts.append("基础伤害 %d" % int(Data.lv(d, "damage", 1)))
	if d.has("cooldown"):
		facts.append("冷却 %.1f 秒" % (Data.lv(d, "cooldown", 1) * Data.T("cd_base_mult")))
	if d.has("count"):
		facts.append("%s %d" % ["数量", int(Data.lv(d, "count", 1))])
	if d.has("pierce") and float(Data.lv(d, "pierce", 1)) > 1.0:
		facts.append("穿透 %d" % int(Data.lv(d, "pierce", 1)))
	if d.has("reach"):
		facts.append("攻击距离 %d" % int(Data.lv(d, "reach", 1)))
	lines.append("\n基础：" + "　".join(facts))
	var traits: Array = []
	if float(d.get("crit_base", 0.0)) > 0.0:
		traits.append("自带暴击 +%d%%" % int(float(d["crit_base"]) * 100.0))
	if float(d.get("slow_base", 0.0)) > 0.0:
		traits.append("命中减速 %d%%" % int(float(d["slow_base"]) * 100.0))
	if float(d.get("echo_base", 0.0)) > 0.0:
		traits.append("%d%% 几率连续出招" % int(float(d["echo_base"]) * 100.0))
	if float(d.get("splash_radius", 0.0)) > 0.0:
		traits.append("命中后小范围溅射（%d%% 伤害）" % int(float(d.get("splash_frac", 0.0)) * 100.0))
	if float(d.get("stun_chance", 1.0)) < 1.0 and d.has("stun_chance"):
		traits.append("%d%% 几率定身" % int(float(d["stun_chance"]) * 100.0))
	if float(d.get("falloff", 1.0)) < 1.0:
		traits.append("每穿透一个目标伤害衰减 %d%%" % int((1.0 - float(d["falloff"])) * 100.0))
	if not traits.is_empty():
		lines.append("特色：" + "；".join(traits))
	var en: Dictionary = d["enhance"]
	lines.append("\n专属强化「%s」：%s\n　　%s" % [en["name"], en["desc"], en.get("up", "")])
	lines.append("\n催动（盈境自动触发，消耗 %d 内力）：%s" % [int(d.get("empower_cost", 8)), d.get("empower", "")])
	var dirs: Array = []
	var s := SkillBase.new()
	s.setup(null, id, d)
	for dir in s.available_dirs():
		dirs.append(str(Data.directions[dir]["name"]))
	lines.append("\n可抽到的升级方向：" + "、".join(dirs))
	return "\n".join(lines)


static func _fmt_fx_dict(fx: Dictionary) -> String:
	var names := {"damage": "伤害", "cooldown": "冷却缩短", "range": "范围", "targets": "目标", "duration": "持续/射程", "crit": "暴击率", "debuff": "命中减速",
		"heal": "命中回血", "hits": "连击几率", "buff": "出招回内力", "empower": "催动消耗减少", "ying": "盈境额外增伤", "neili_hit": "命中回内力", "vuln": "露出破绽", "bleed": "流血几率", "block": "格挡几率"}
	var eff: Array = []
	for k in fx:
		var v := float(fx[k])
		if k == "heal":
			eff.append("%s（伤害的 %s%%）" % [names[k], String.num(v * 100.0, 2)])
		elif k == "targets":
			eff.append("%s +%d" % [names[k], int(round(v))] if v >= 1.0 else str(names[k]))
		elif k == "neili_hit":
			eff.append("%s +%.1f" % [names[k], v])
		else:
			eff.append("%s +%d%%" % [names.get(k, k), int(round(v * 100.0))])
	return "　".join(eff)


static func xinfa_text(id: String) -> String:
	var d: Dictionary = Data.xinfa[id]
	var lines: Array = []
	lines.append("【%s】%s" % [str(d.get("role", "")), "阳性心法" if str(d.get("yy", "")) == "yang" else "阴性心法"])
	lines.append("被动：" + str(d.get("passive", "")))
	lines.append("\n获得方式：出发前可在驿站选作「起手心法」开局自带，也可在局内升级时从三张卡里选「修习」学会（一局最多 2 个心法，前 4 级保底出现）；之后每次升级选到它的强化卡，可再强化 %d 次。" % (int(d["max_level"]) - 1))
	lines.append("强化的品质：普通 / 特别 / 优秀 / 传说，每高一档强化量再多 1 份（1 / 2 / 3 / 4 份）；份数越多，被动、标签机制和同修效果越强。")
	var tfx: Dictionary = d.get("tag_fx", {})
	if not tfx.is_empty():
		var tags := PackedStringArray()
		for tg in d["bonus"]:
			tags.append(str(tg))
		lines.append("\n标签机制（所有带「%s」标签的招式均可触发，含起手招式）：\n  · %s" % [" / ".join(tags), _fmt_fx_dict(tfx)])
	var lk: Dictionary = d.get("link", {})
	if not lk.is_empty():
		lines.append("\n同修招式（学会后额外叠加专属联动，点击上方图标可直达招式详情）：")
		for sid in lk:
			var sc_key := str(Data.skills[sid].get("school", ""))
			var sc_name := str(Data.schools.get(sc_key, {}).get("name", sc_key))
			lines.append("  · %s（%s）：%s" % [Data.skills[sid]["name"], sc_name, _fmt_fx_dict(lk[sid])])
	var per: Array = []
	for k in d["per_level"]:
		var pv := float(d["per_level"][k])
		per.append("%s %s%s" % [Guide.stat_name(str(k)), "+" if pv >= 0.0 else "", str(snappedf(pv, 0.01))])
	lines.append("\n每份强度的被动属性：" + "　".join(per))
	var bonus: Array = []
	for tg in d["bonus"]:
		bonus.append("%s招式 +%d%%" % [tg, int(float(d["bonus"][tg]) * 100.0)])
	lines.append("标签加成：" + "　".join(bonus))
	lines.append("\n内力属性：" + ("阳（两个阳心法 = 纯阳体；一阴一阳 = 调和体）" if str(d.get("yy", "")) == "yang" else "阴（两个阴心法 = 纯阴体；一阴一阳 = 调和体）"))
	var pairs: Array = []
	for h in Data.harmony:
		var pr: Array = h["pair"]
		if pr.has(id):
			var other: String = pr[1] if pr[0] == id else pr[0]
			pairs.append("与「%s」合璧 →「%s」：%s" % [Data.xinfa[other]["name"], h["name"], h["desc"]])
	if not pairs.is_empty():
		lines.append("\n合璧：\n" + "\n".join(pairs))
	return "\n".join(lines)


static func qinggong_text(id: String) -> String:
	var d: Dictionary = Data.qinggong[id]
	var lines: Array = [str(d["desc"])]
	lines.append("\n获得方式：默认轻功、武馆研习、奇遇任务或进阶解锁后，在驿站出征前任选 1 门携带。")
	lines.append("冲刺消耗 %d 内力，冷却 %.1f 秒%s。" % [int(d["cost"]), float(d["cd"]), "，可连续冲刺 %d 次" % int(d["charges"]) if int(d.get("charges", 1)) > 1 else ""])
	return "\n".join(lines)


static func stat_name(k: String) -> String:
	var names := {"max_neili": "内力上限", "neili_regen": "内力回复", "full_hp_regen": "内力满时回血", "ying_shift": "盈境门槛", "max_hp": "气血", "block_chance": "格挡几率",
		"kill_neili": "击杀回内力", "hit_slow": "命中减速", "thorns": "反震", "cd_reduce": "冷却缩减", "hp_regen": "气血回复", "pickup_heal": "拾取回血",
		"shield_max": "护盾上限", "shield_regen": "护盾回复", "crit_chance": "暴击率", "crit_mult": "暴击伤害", "exp_pct": "经验获取", "pickup_range": "拾取范围", "armor": "防御", "skill_debuff": "控场增强", "damage_pct": "伤害加成", "speed_pct": "移动速度", "skill_range": "招式范围", "luck": "福缘"}
	return str(names.get(k, k))


## 关卡百科档案：唯有通关该关卡后才显示特性、敌人招式与攻略，否则一律显示「？？？」
static func _stage_entries() -> Array:
	var out: Array = []
	var order := ["black_wind", "guangming", "taohua", "tongren", "yanmen", "huashan"]
	for i in order.size():
		var map_id: String = order[i]
		if not Data.maps.has(map_id):
			continue
		var m: Dictionary = Data.maps[map_id]
		if not bool(m.get("enabled", false)):
			continue
		var cleared := Save.is_cleared(map_id)
		if not cleared:
			out.append({
				"title": "第 %d 关 · ？？？" % (i + 1),
				"subtitle": "尚未通关 · 击败守关首领后解锁",
				"text": "【未解档案 · ？？？】\n\n茶馆老包合上折扇，摇了摇头：\n「这处险地凶险异常，老夫手头的密卷尚缺关键一页。待少侠亲身闯过此关、破敌凯旋，其中的关卡特性、敌人招式与破阵攻略自会一一显现。」\n\n· 关卡特性：？？？\n· 小怪与首领招式：？？？\n· 破关攻略：？？？",
				"icon_kind": "", "icon_id": "",
				"icon_path": "res://assets/town/npc/sage.png",
				"gallery": [],
			})
			continue
		var tl: Dictionary = m.get("timeline", {})
		var fin: Dictionary = tl.get("final", {})
		var fin_id := str(fin.get("id", "boss"))
		var fin_name := str(Data.enemies.get(fin_id, {}).get("name", "守关首领"))
		var fin_portrait := "res://assets/maps/%s/portrait_%s.png" % [map_id, fin_id]
		var stars := "★".repeat(maxi(1, int(m.get("stars", 1))))
		var gal: Array = []
		var bpath := str(m.get("banner", ""))
		if bpath != "" and ResourceLoader.exists(bpath):
			gal.append({"path": bpath, "label": str(m.get("name", map_id)), "sub": "已通关", "size": 96})
		for mn in tl.get("minis", []):
			var mid := str((mn as Dictionary).get("id", ""))
			var mp := "res://assets/maps/%s/portrait_%s.png" % [map_id, mid]
			if ResourceLoader.exists(mp):
				var mt := int(float((mn as Dictionary).get("t", 0.0)))
				gal.append({"path": mp, "label": str(Data.enemies.get(mid, {}).get("name", mid)), "sub": "%d:%02d 小 Boss" % [mt / 60, mt % 60], "size": 68})
		if ResourceLoader.exists(fin_portrait):
			var ft := int(float(fin.get("t", 0.0)))
			gal.append({"path": fin_portrait, "label": fin_name, "sub": "%d:%02d 大 Boss" % [ft / 60, ft % 60], "size": 76})
		out.append({
			"title": str(m.get("name", map_id)),
			"subtitle": "%s · %s · 守关首领：%s" % [stars, str(m.get("suggest", "")), fin_name],
			"text": _stage_dossier(map_id, m),
			"icon_kind": "", "icon_id": "",
			"icon_path": fin_portrait if ResourceLoader.exists(fin_portrait) else "res://assets/town/npc/clerk.png",
			"gallery": gal,
		})
	return out


static func _boss_skill_names(enemy_id: String) -> String:
	var ed: Dictionary = Data.enemies.get(enemy_id, {})
	if ed.is_empty():
		return "无"
	var seen: Dictionary = {}
	var names: Array[String] = []
	for arr_k in ["skills", "skills2"]:
		for sid in ed.get(arr_k, []):
			var s := str(sid)
			if not seen.has(s):
				seen[s] = true
				names.append(str(Data.boss_skills.get(s, {}).get("name", s)))
	var p2: Dictionary = ed.get("phase2", {})
	for sid in p2.get("add", []):
		var s := str(sid)
		if not seen.has(s):
			seen[s] = true
			names.append(str(Data.boss_skills.get(s, {}).get("name", s)) + "（二阶段）")
	return "、".join(names) if not names.is_empty() else "近身重击"


static func _stage_dossier(map_id: String, m: Dictionary) -> String:
	var lines: Array[String] = []
	var traits := ""
	var tips := ""
	match map_id:
		"black_wind":
			traits = "· 山寨夜战地形开阔，中后期刷出远程弓手（红线预警）与直线冲锋蛮兵。\n· 10:00 黑风铁锅王现身并清退杂兵，限时 2 分 30 秒决战。"
			tips = "· 前 3 分钟优先凑齐 1 门同修心法并稳住「盈」境，3:00 击败首位小 Boss 即可解锁专属强化。\n· 铁锅王挥锅前有明显红圈 / 红线预警，留好轻功冲刺躲开即可，盈境催动可快速击破其护体罡气。"
		"guangming":
			traits = "· 五派联军依时间轮番压阵，敌人密度与血量成长显著高于黑风寨，精英怪带金圈压迫。\n· 13:00 守关大 Boss 赤焰剑尊现身，二阶段附带护盾与高额十字剑气。"
			tips = "· 推荐先在铁匠铺强化武器并备好续命回春丹；利用「控制 + 范围」招式清剿五派合围潮。\n· 赤焰剑尊二阶段开盾时切忌贪刀，看清十字剑气与毒雾冰封预警后绕背输出。"
		"taohua":
			traits = "· 全程运转「海棠八卦阵」：八门随时间轮转，分别提供增伤、回气、减伤或施加易伤、迟缓等凶险阵效。\n· 可主动踏入生门 / 休门借势，或按阵眼提示破阵获得高额增益；14:00 千机仙子亲临。"
			tips = "· 随时留意脚下八卦方位，切勿久留死门 / 惊门；成功破阵可叠加护体与暴击增益。\n· 千机仙子擅长闪现与大范围阵法连击，保留真气爆发或无敌帧应对其全屏奇门连招。"
		"tongren":
			traits = "· 少林古刹「十八金银铜阵」三阶递进：铜阵古钟需驻留震碎破甲、银阵双链贴身爆裂、金阵佛掌从天压迫。\n· 15:00 戒怒魔僧现身，二阶段召唤金银铜三尊合阵护体。"
			tips = "· 古钟亮起时优先站圈破钟，可大幅削减敌方护甲并叠破阵层数；银链出现时迅速拉开距离避免拉断爆伤。\n· 戒怒魔僧二阶段防御极高，务必用盈境催动打破罡气后再倾泻奥义大招。"
		"huashan":
			traits = "· 华山之巅采用五轮宗师论剑制，开局即 10 级，先后迎战四位宗师与神秘武者，每轮胜出可突破成长。\n· 宗师招式迅捷且带招牌特效，强调正面拆招与走位博弈。"
			tips = "· 开局迅速凑齐核心招式与双心法合璧，留好轻功冲刺应对四宗师的招牌大招预警。\n· 利用每轮突破后的气血回复与选卡强化补足短板。"
		"yanmen":
			traits = "· 北疆风雪战场不定期触发【城头箭雨】【关隘落石】【燃火滚木】三种袭击——全部造成无视防御、护甲与减伤的「真实伤害」！\n· 8:00 铁戟霸王现身开启 2 分钟单挑；单挑打空其血条后霸王狂怒号令全军合围（杂兵恢复刷新且两名小 Boss 重返战场）。\n· 二阶段期间，Lv.30 千机仙子与其余三派群侠将逐一驰援并赋予霸王永久破甲、降攻、减速与易伤！"
			tips = "· 任何高防御流派都无法硬扛箭雨 / 落石 / 滚木的真实伤害，看到红圈 / 红带预警必须立刻走位或轻功冲刺躲开。\n· 8:00 单挑阶段全力抢输出争取 2 分钟内压入二阶段；进入二阶段后先靠千机仙子护阵与坦克友军嘲讽稳住阵脚，待四名友军齐聚削弱霸王后再集火斩杀！"
	lines.append("【关卡特性】\n" + traits)
	var tl: Dictionary = m.get("timeline", {})
	var boss_lines: Array[String] = []
	for mn in tl.get("minis", []):
		var md: Dictionary = mn
		var mid := str(md.get("id", ""))
		var mt := int(float(md.get("t", 0.0)))
		var mnm := str(Data.enemies.get(mid, {}).get("name", mid))
		boss_lines.append("· %d:%02d 小 Boss「%s」：%s" % [mt / 60, mt % 60, mnm, _boss_skill_names(mid)])
	var fin: Dictionary = tl.get("final", {})
	var fid := str(fin.get("id", "boss"))
	var ft := int(float(fin.get("t", 0.0)))
	var fnm := str(Data.enemies.get(fid, {}).get("name", fid))
	boss_lines.append("· %d:%02d 守关大 Boss「%s」：%s" % [ft / 60, ft % 60, fnm, _boss_skill_names(fid)])
	lines.append("\n【首领与敌人招式】\n" + "\n".join(boss_lines))
	var mob_lines: Array[String] = []
	for mo in m.get("monsters", []):
		var mod: Dictionary = mo
		var mtag := str(mod.get("tag", ""))
		if not mtag.contains("Boss") and not mtag.contains("首领"):
			mob_lines.append("· %s（%s）" % [str(mod.get("name", "")), mtag])
	if not mob_lines.is_empty():
		lines.append("\n【本关杂兵】\n" + "\n".join(mob_lines))
	lines.append("\n【破关攻略】\n" + tips)
	return "\n".join(lines)

