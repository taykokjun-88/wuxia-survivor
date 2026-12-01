class_name Settings
extends RefCounted
## 全局系统设置（音频三路独立总线 / 桌面显示模式与垂直同步 / 战斗震动与伤害数字开关 / 手柄模式检测）。
## 持久化保存在 Save.data["ui"]，Web 与 Steam 桌面端共用同一套代码。

static var gamepad_mode := false

const DEFAULTS := {
	"vol_master": 1.0,
	"vol_bgm": 0.85,
	"vol_sfx": 0.90,
	"display_mode": "windowed",   # windowed / borderless / fullscreen
	"vsync": true,
	"shake_scale": 1.0,           # 0.0 / 0.4 / 1.0
	"show_dmg_nums": true,
	"hitstop": true,
	"ult_cutin": 2,               # 2=完整(1.6s) / 1=极速(0.30s) / 0=关闭
}

const ULT_CUTIN_DURS: Array[float] = [0.0, 0.30, 1.6]   # 按档位：关闭 / 极速 / 完整
const ALLY_CUTIN_DUR := 0.75                             # 雁门友军驰援特写


static func is_desktop() -> bool:
	return not OS.has_feature("web")


static func _ui_dict() -> Dictionary:
	var ui: Variant = Save.data.get("ui")          # 注意：不能用 get("ui", {})——存档里还没有 ui 时会拿到一个临时字典，改的设置全丢
	if not ui is Dictionary:
		ui = {}
		Save.data["ui"] = ui
	return ui as Dictionary


static func get_val(key: String) -> Variant:
	var ui := _ui_dict()
	if ui.has(key):
		return ui[key]
	return DEFAULTS.get(key)


static func set_val(key: String, val: Variant) -> void:
	var ui := _ui_dict()
	ui[key] = val
	if key == "vol_bgm":
		ui["bgm_off"] = float(val) <= 0.01
	elif key == "vol_sfx":
		ui["sfx_off"] = float(val) <= 0.01
	Save.save_data()
	apply_all()


static func shake_scale() -> float:
	return clampf(float(get_val("shake_scale")), 0.0, 1.0)


static func show_dmg_nums() -> bool:
	return bool(get_val("show_dmg_nums"))


static func hitstop_enabled() -> bool:
	return bool(get_val("hitstop"))


static func ult_cutin_mode() -> int:
	return clampi(int(get_val("ult_cutin")), 0, 2)


static func ult_cutin_dur() -> float:
	return ULT_CUTIN_DURS[ult_cutin_mode()]


## 友军驰援特写：固定 0.75 秒（一局要放 4 次，不能像自己的奥义那么长）；玩家选了极速 / 关闭时跟着更短 / 不放
static func ally_cutin_dur() -> float:
	return minf(ALLY_CUTIN_DUR, ult_cutin_dur())


static func _apply_bus(bus_name: String, vol: float, base_db: float = 0.0) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var v := clampf(vol, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, v <= 0.01)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.01, v)) + base_db)


static func apply_all() -> void:
	var vm := clampf(float(get_val("vol_master")), 0.0, 1.0)
	var vb := clampf(float(get_val("vol_bgm")), 0.0, 1.0)
	var vs := clampf(float(get_val("vol_sfx")), 0.0, 1.0)
	if DisplayServer.get_name() != "headless":
		_apply_bus("Master", vm, 0.0)
		_apply_bus("Music", vb, 0.0)
		_apply_bus("SFX", vs, -2.0)
		var want_bgm := vb > 0.01
		if want_bgm != Bgm.enabled:
			Bgm.set_enabled(want_bgm)
		Sfx.enabled = vs > 0.01
	if is_desktop() and DisplayServer.get_name() != "headless":
		var mode := str(get_val("display_mode"))
		match mode:
			"fullscreen":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
			"borderless":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			_:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if bool(get_val("vsync")) else DisplayServer.VSYNC_DISABLED)
