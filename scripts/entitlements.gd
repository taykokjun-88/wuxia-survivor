class_name Entitlements
extends RefCounted
## 持有权（版本 / DLC）：决定哪些内容对玩家可见。
##   正式版（base）：武者 / 刀客 / 杨家将 + 第 1~6 关，局内是「真气爆发」；
##   DLC 1（dlc1）：剑客 + 九变（无迹九变剑）+「奥义」（真气爆发升级成各职业奥义）+ 群侠千招（无尽模式，未制作）；
##   DLC 2（dlc2）：唐门千手 + 伙伴 / 宠物系统（未制作）。
## 构建开关 project.godot 的 game/edition：
##   "dev"（默认）= 全部内容可用，网页测试版和开发时用；
##   "release"   = 只认玩家真正持有的 DLC（Save 里的 entitlements 列表，将来由 Steam 授权写入）。
## 没买时「隐藏」而不是「锁定」：创建角色里不出现剑客，选角色界面不显示剑客角色（存档里的角色不会被删，买了就回来）。

const SCHOOL_DLC := {"sword": "dlc1"}        # 需要 DLC 才能玩的职业（唐门将来放 dlc2）
const KNOWN := ["dlc1", "dlc2"]

static var edition_override := ""             # 测试用：覆盖 game/edition
static var test_owned: Array = []             # 测试用：edition = release 时额外视为已持有


static func edition() -> String:
	if edition_override != "":
		return edition_override
	return str(ProjectSettings.get_setting("game/edition", "dev"))


## 玩家当前持有的 DLC 列表（发给后端当声明；dev 版 = 全部）
static func owned() -> Array:
	if edition() != "release":
		return KNOWN.duplicate()
	var out: Array = test_owned.duplicate()
	var ent: Variant = Save.data.get("entitlements", [])
	if ent is Array:
		for e in ent:
			if KNOWN.has(str(e)) and not out.has(str(e)):
				out.append(str(e))
	return out


static func has(dlc: String) -> bool:
	return owned().has(dlc)


## 授权（将来 Steam 校验通过后调用；现在可用于手动测试）
static func grant(dlc: String) -> void:
	if not KNOWN.has(dlc):
		return
	var ent: Variant = Save.data.get("entitlements", [])
	var arr: Array = ent if ent is Array else []
	if not arr.has(dlc):
		arr.append(dlc)
	Save.data["entitlements"] = arr
	Save.save_data()


static func school_owned(school_id: String) -> bool:
	if not SCHOOL_DLC.has(school_id):
		return true
	return has(str(SCHOOL_DLC[school_id]))


## 「奥义」属于 DLC 1；正式版保留「真气爆发」
static func ult_enabled() -> bool:
	return has("dlc1")
