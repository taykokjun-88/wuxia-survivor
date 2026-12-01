class_name Alchemy
extends RefCounted
## 竹溪村药铺：战前出征丹（A）+ 随身药葫芦（B）+ 采药炼丹炉与洗髓仙丹（C）。


static func default_state() -> Dictionary:
	return {
		"herbs": {},
		"pills": {},
		"active_pill": "",
		"gourd_lv": 1,
		"gourd_brew": "yulu",
		"unlocked_brews": ["yulu"],
		"perm_eaten": {},
	}


static func clean_state(raw: Variant) -> Dictionary:
	var d := default_state()
	if not raw is Dictionary:
		return d
	var r: Dictionary = raw
	if r.get("herbs") is Dictionary:
		for k in r["herbs"]:
			var n := maxi(0, int(r["herbs"][k]))
			if n > 0:
				d["herbs"][str(k)] = n
	if r.get("pills") is Dictionary:
		for k in r["pills"]:
			var n := maxi(0, int(r["pills"][k]))
			if n > 0:
				d["pills"][str(k)] = n
	var ap := str(r.get("active_pill", ""))
	if ap != "" and int(d["pills"].get(ap, 0)) > 0:
		d["active_pill"] = ap
	var levels: Array = Data.alchemy.get("gourd", {}).get("levels", [])
	d["gourd_lv"] = clampi(int(r.get("gourd_lv", 1)), 1, maxi(1, levels.size()))
	var ub: Array = ["yulu"]
	if r.get("unlocked_brews") is Array:
		for b in r["unlocked_brews"]:
			var bs := str(b)
			if not ub.has(bs) and (Data.alchemy.get("gourd", {}).get("brews", {}) as Dictionary).has(bs):
				ub.append(bs)
	d["unlocked_brews"] = ub
	var gb := str(r.get("gourd_brew", "yulu"))
	d["gourd_brew"] = gb if ub.has(gb) else "yulu"
	if r.get("perm_eaten") is Dictionary:
		var pdefs: Dictionary = Data.alchemy.get("perm_pills", {})
		for k in r["perm_eaten"]:
			var ks := str(k)
			if pdefs.has(ks):
				var mx := int(pdefs[ks].get("max_eat", 3))
				var n := clampi(int(r["perm_eaten"][k]), 0, mx)
				if n > 0:
					d["perm_eaten"][ks] = n
	return d


static func herb_name(hid: String) -> String:
	return str(Data.alchemy.get("herbs", {}).get(hid, {}).get("name", hid))


static func pill_base_id(key: String) -> String:
	return key.substr(0, key.length() - 3) if key.ends_with("_ex") else key


static func pill_is_ex(key: String) -> bool:
	return key.ends_with("_ex")


static func pill_name(key: String) -> String:
	if key == "":
		return "无"
	var bid := pill_base_id(key)
	var nm := str(Data.alchemy.get("pills", {}).get(bid, {}).get("name", bid))
	return "极品·" + nm if pill_is_ex(key) else nm


static func pill_desc(key: String) -> String:
	if key == "":
		return ""
	var bid := pill_base_id(key)
	var pd: Dictionary = Data.alchemy.get("pills", {}).get(bid, {})
	return str(pd.get("desc_ex" if pill_is_ex(key) else "desc", ""))


static func pill_fx(key: String) -> Dictionary:
	if key == "":
		return {}
	var bid := pill_base_id(key)
	var pd: Dictionary = Data.alchemy.get("pills", {}).get(bid, {})
	var f: Variant = pd.get("fx_ex" if pill_is_ex(key) else "fx", {})
	return f if f is Dictionary else {}


static func gourd_level_def(lv: int) -> Dictionary:
	var levels: Array = Data.alchemy.get("gourd", {}).get("levels", [])
	if levels.is_empty():
		return {"lv": 1, "name": "粗陶葫芦", "charges": 1, "silver": 0, "recipe": {}}
	return levels[clampi(lv - 1, 0, levels.size() - 1)]


static func gourd_charges(lv: int) -> int:
	return int(gourd_level_def(lv).get("charges", 1))


static func gourd_cd() -> float:
	return float(Data.alchemy.get("gourd", {}).get("cd", 12.0))


static func brew_def(bid: String) -> Dictionary:
	var brews: Dictionary = Data.alchemy.get("gourd", {}).get("brews", {})
	return brews.get(bid, brews.get("yulu", {}))


## 永久洗髓仙丹累计属性加成（并入 Build）
static func perm_stats(state: Dictionary) -> Dictionary:
	var out := {}
	var pdefs: Dictionary = Data.alchemy.get("perm_pills", {})
	var eaten: Dictionary = state.get("perm_eaten", {})
	for pid in eaten:
		var cnt := int(eaten[pid])
		if cnt <= 0 or not pdefs.has(pid):
			continue
		var st: Dictionary = pdefs[pid].get("stat", {})
		for k in st:
			out[k] = float(out.get(k, 0.0)) + float(st[k]) * float(cnt)
	return out


static func has_recipe(herbs: Dictionary, recipe: Dictionary) -> bool:
	for hid in recipe:
		if int(herbs.get(hid, 0)) < int(recipe[hid]):
			return false
	return true


static func format_recipe(recipe: Dictionary, herbs: Dictionary = {}, silver_cost: int = 0) -> String:
	var parts: Array[String] = []
	for hid in recipe:
		var need := int(recipe[hid])
		var have := int(herbs.get(hid, 0))
		parts.append("%s %d/%d" % [herb_name(str(hid)), have, need] if not herbs.is_empty() else "%s ×%d" % [herb_name(str(hid)), need])
	if silver_cost > 0:
		parts.append("%d 银两" % silver_cost)
	return " + ".join(parts) if not parts.is_empty() else "免费"


## 击杀精英 / 小 Boss / 大 Boss 自动掉落特产草药：{herb_id: count}
static func roll_herb_drop(map_id: String, tier: String, rng: RandomNumberGenerator) -> Dictionary:
	var mh: Dictionary = Data.alchemy.get("map_herbs", {})
	var pair: Array = mh.get(map_id, mh.get("black_wind", ["jinchuang", "hugu"]))
	if pair.size() < 2:
		return {}
	var common := str(pair[0])
	var rare := str(pair[1])
	var extra := str(pair[2]) if pair.size() >= 3 else ""
	match tier:
		"elite":
			if rng.randf() < 0.35:
				var r := rng.randf()
				var hid := extra if (extra != "" and r < 0.15) else (rare if r < 0.35 else common)
				return {hid: 1}
			return {}
		"mini":
			var out_m := {common: 1, rare: 1}
			if extra != "" and rng.randf() < 0.5:
				out_m[extra] = 1
			return out_m
		"boss":
			var out_b := {common: 2, rare: 2}
			if extra != "":
				out_b[extra] = 1
			return out_b
	return {}
