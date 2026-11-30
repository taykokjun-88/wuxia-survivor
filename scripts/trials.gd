class_name Trials
extends RefCounted
## 武馆「武道试炼 · 悬赏榜」（未来可直接 1:1 映射为 Steam 成就）。
## 所有试炼判定均为纯读取函数，奖励（银两 + 草药）按角色本地存档领取。

const LIST: Array = [
	{
		"id": "rescue_smith", "title": "侠肝义胆", "cat": "主线",
		"desc": "在黑风寨大 Boss 现身前救出王铁匠",
		"silver": 120, "herbs": {"jinchuang": 2},
	},
	{
		"id": "clear_bw", "title": "平定黑风", "cat": "主线",
		"desc": "击败黑风铁锅王，通关第 1 关「黑风寨」",
		"silver": 200, "herbs": {"hugu": 2},
	},
	{
		"id": "clear_gm", "title": "力压赤焰", "cat": "主线",
		"desc": "击败赤焰剑尊，通关第 2 关「赤焰巅」",
		"silver": 350, "herbs": {"chiyan_lian": 2},
	},
	{
		"id": "clear_th", "title": "破阵问剑", "cat": "主线",
		"desc": "击败千机仙子，通关第 3 关「海棠屿·八卦迷阵」",
		"silver": 500, "herbs": {"haitang_lu": 2},
	},
	{
		"id": "clear_tr", "title": "大破铜阵", "cat": "主线",
		"desc": "击败戒怒魔僧，通关第 4 关「少林古刹·十八金银铜阵」",
		"silver": 800, "herbs": {"qiannian_shen": 2},
	},
	{
		"id": "first_harmony", "title": "招心合璧", "cat": "武学",
		"desc": "在实战中触发任意一次「招式 + 心法」合璧共鸣",
		"silver": 200, "herbs": {"jinchuang": 3},
	},
	{
		"id": "dojo_dps_500", "title": "武道试锋", "cat": "武馆",
		"desc": "在武馆演武场对木人桩打出 500+ 实时秒伤（DPS）",
		"silver": 260, "herbs": {"hugu": 2},
	},
	{
		"id": "tr_shatter_3", "title": "古钟震邪", "cat": "战技",
		"desc": "单局在少林古刹击破 3 座玄铜阵眼",
		"silver": 450, "herbs": {"haitang_lu": 2},
	},
	{
		"id": "meta_lv15", "title": "登堂入室", "cat": "修为",
		"desc": "当前角色局外等级达到 Lv15",
		"silver": 250, "herbs": {"huolingzhi": 1},
	},
	{
		"id": "meta_lv30", "title": "一代宗师", "cat": "修为",
		"desc": "当前角色局外等级达到 Lv30",
		"silver": 600, "herbs": {"qiannian_shen": 2},
	},
	{
		"id": "gear_score_80", "title": "神兵利器", "cat": "整备",
		"desc": "当前穿戴装备总分达到 80 分",
		"silver": 300, "herbs": {"hugu": 3},
	},
	{
		"id": "gourd_lv3", "title": "药壶大成", "cat": "丹道",
		"desc": "在竹溪村药铺将随身药葫芦升至 Lv3 及以上",
		"silver": 300, "herbs": {"chiyan_lian": 2},
	},
	{
		"id": "clear_ym", "title": "血战雁门", "cat": "关卡", "desc": "通关第 5 关「北疆雁门关」",
		"silver": 500, "herbs": {"qiannian_shen": 2, "huolingzhi": 2},
	},
]


static func def_of(id: String) -> Dictionary:
	for t in LIST:
		if str(t["id"]) == id:
			return t
	return {}


static func is_done(id: String) -> bool:
	var lv := int(Meta.progress(Save.meta_exp())["level"])
	var sc := Save.school() if Save.school() != "" else "fist"
	match id:
		"rescue_smith": return Save.is_smith_rescued()
		"clear_bw": return Save.is_cleared("black_wind")
		"clear_gm": return Save.is_cleared("guangming")
		"clear_th": return Save.is_cleared("taohua")
		"clear_tr": return Save.is_cleared("tongren")
		"clear_ym": return Save.is_cleared("yanmen")
		"first_harmony": return Save.trial_stat("harmony_seen") >= 1.0
		"dojo_dps_500": return Save.trial_stat("max_dojo_dps") >= 500.0
		"tr_shatter_3": return Save.trial_stat("max_tr_broke") >= 3.0
		"meta_lv15": return lv >= 15
		"meta_lv30": return lv >= 30
		"gear_score_80": return Gear.total_score(Save.equip(), Save.enh(), sc, Save.last_starter(), Save.reforge()) >= 80
		"gourd_lv3": return int(Save.alchemy().get("gourd_lv", 1)) >= 3
	return false


static func claimable_count() -> int:
	var n := 0
	for t in LIST:
		var id := str(t["id"])
		if is_done(id) and not Save.is_trial_claimed(id):
			n += 1
	return n


static func reward_text(t: Dictionary) -> String:
	var parts: Array = []
	var s := int(t.get("silver", 0))
	if s > 0:
		parts.append("银两 +%d" % s)
	var hb: Dictionary = t.get("herbs", {})
	for hid in hb:
		parts.append("%s ×%d" % [Alchemy.herb_name(str(hid)), int(hb[hid])])
	return "　".join(parts)
