class_name Guide
extends RefCounted
## 茶馆老包的图鉴：玩法 / 列传 / 招式 / 心法 / 轻功。内容与图文均由数据表自动生成，数值改了图鉴自动跟着变。

const CATEGORIES := [["play", "玩法"], ["story", "列传"], ["skill", "招式"], ["xinfa", "心法"], ["qg", "轻功"]]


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
					{"path": "res://assets/maps/black_wind/portrait_boss.png", "label": "决战大 Boss", "sub": "限时 2 分 30 秒", "size": 68},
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
			return {
				"icon_path": "res://assets/town/npc/clerk.png",
				"subtitle": "五大江湖险地与守关大 Boss",
				"gallery": [
					{"path": "res://assets/maps/black_wind/portrait_boss.png", "label": "黑风寨 ★", "sub": "黑风铁锅王 · 10分", "size": 76},
					{"path": "res://assets/maps/guangming/portrait_s2_boss.png", "label": "赤焰巅 ★★★", "sub": "赤焰剑尊 · 13分", "size": 76},
					{"path": "res://assets/maps/taohua/portrait_th_boss.png", "label": "海棠屿 ★★★★", "sub": "千机仙子 · 14分", "size": 76},
					{"path": "res://assets/maps/tongren/portrait_tr_boss.png", "label": "少林古刹 ★★★★★", "sub": "戒怒魔僧 · 15分", "size": 76},
					{"path": "res://assets/maps/yanmen/portrait_ym_boss.png", "label": "雁门关 ★★★★★", "sub": "铁戟霸王 · 群侠合围", "size": 76},
				],
			}
		"局外成长":
			return {
				"icon_path": "res://assets/town/npc/smith.png",
				"subtitle": "无名小村七位乡亲各司其职",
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
			return Story.bio_entries(Save.school(), Save.is_cleared("black_wind"), Save.is_cleared("guangming"), Save.is_cleared("taohua"), Save.is_cleared("tongren"))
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
		facts.append("冷却 %.1f 秒" % Data.lv(d, "cooldown", 1))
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
	lines.append("\n获得方式：每局出发前在驿站选择（6 选 1）。")
	lines.append("冲刺消耗 %d 内力，冷却 %.1f 秒%s。" % [int(d["cost"]), float(d["cd"]), "，可连续冲刺 %d 次" % int(d["charges"]) if int(d.get("charges", 1)) > 1 else ""])
	return "\n".join(lines)


static func stat_name(k: String) -> String:
	var names := {"max_neili": "内力上限", "neili_regen": "内力回复", "full_hp_regen": "内力满时回血", "ying_shift": "盈境门槛", "max_hp": "气血", "block_chance": "格挡几率",
		"kill_neili": "击杀回内力", "hit_slow": "命中减速", "thorns": "反震", "cd_reduce": "冷却缩减", "hp_regen": "气血回复", "pickup_heal": "拾取回血",
		"shield_max": "护盾上限", "shield_regen": "护盾回复", "crit_chance": "暴击率", "crit_mult": "暴击伤害", "exp_pct": "经验获取", "pickup_range": "拾取范围"}
	return str(names.get(k, k))
