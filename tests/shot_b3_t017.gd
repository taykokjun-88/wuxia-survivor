extends Node
## T017 B3 界面走查截图（14 个界面 × 多尺寸 + 控件越界与触控尺寸自动检测）
const DT := 1.0 / 60.0
var main: Node
var w: GameWorld
var dir := ""
var tag := ""


func _ready() -> void:
	dir = OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	tag = OS.get_environment("SHOT_TAG") if OS.get_environment("SHOT_TAG") != "" else "land"
	Net.api_url = ""
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.set_physics_process(false)
	w = main.world
	await _frames(3)

	var is_port := OS.get_cmdline_user_args().has("portrait")
	main.touch.touch_seen = true
	if is_port:
		# 竖屏先截横屏提示遮罩（guard）
		main.guard.touch_seen = true
		main.hud.hide_auth()
		await _frames(4)
		await _snap("00_portrait_guard")
		main.guard.visible = false
		main.guard.touch_seen = false

	# 1. 登录
	main.hud.show_auth()
	await _frames(4)
	await _snap("01_auth")
	main.hud.hide_auth()

	# 创建三个角色并塞满存档数据（等级 / 天赋 / 装备 / 银两）
	Save.create_character("fist", "铁拳阿牛")
	Save.add_char("狂刀燕七", "blade")
	Save.add_char("银枪小杨", "spear")
	Save.store_meta(15000, {"pow": 9, "vit": 9, "int": 9})
	Save.mark_smith_rescued()
	Save.set_gear([
		"weapon.3.1", "coat.3.77", "charm.2.9", "boots.1.5", "pants.0.12",
		"weapon.2.31", "coat.2.40", "pants.2.4", "charm.3.11", "boots.3.9"
	], {"weapon": "weapon.3.1", "coat": "coat.3.77", "charm": "charm.2.9"})
	Save.store_silver_enh(2500, {})

	# 2. 选人
	main.hud.show_chars(Save.chars(), Save.char_id(), true)
	await _frames(4)
	await _snap("02_chars")
	main.hud.hide_chars()
	main.hud.hide_create()

	# 3. 小镇（含触控摇杆与交谈键）
	main._enter_town()
	main.touch.touch_seen = true
	main.touch.set_mode("town")
	await _frames(10)
	await _snap("03_town")

	# 9. 天赋
	main._open_talents()
	await _frames(4)
	await _snap("09_talent")
	main.hud.hide_talents()

	# 10. 装备
	main._open_gear()
	await _frames(4)
	await _snap("10_gear")
	main.hud.hide_gear()

	# 11. 铁匠
	main._open_smith()
	await _frames(4)
	await _snap("11_smith")
	main.hud.hide_smith()

	# 12. 排行榜
	main.hud.show_board()
	await _frames(4)
	await _snap("12_board")
	main.hud.hide_board()

	# 13. 设置
	main.hud.show_settings()
	await _frames(4)
	await _snap("13_settings")
	main.hud.hide_settings()

	# 14. 致谢
	main.hud.show_credits()
	await _frames(4)
	await _snap("14_credits")
	main.hud.hide_credits()

	# 4. 选关 / 出发前
	main.state = main.State.LOADOUT
	main.hud.show_loadout("blade", "guangming")
	await _frames(4)
	await _snap("04_loadout")
	main.hud.hide_loadout()

	# 5. 局内 HUD（含触控按钮）
	main._show_game(true)
	main.state = main.State.PLAY
	main.touch.touch_seen = true
	main.touch.set_mode("play")
	w.start_run("wuhu_blade", "tashue", "black_wind", {})
	w.add_skill("xuedao")
	w.add_skill("tulong_art")
	w.xinfa = {"changsheng": 2, "chunyang": 1}
	w.recalc()
	w.soul = 85.0
	for i in 120:
		w.step(DT)
	await _frames(4)
	await _snap("05_hud")

	# 6. 升级卡
	var ch: Array = w.roll_choices(3)
	main.hud.show_choices(ch, "升级！选择一项", 2)
	await _frames(4)
	await _snap("06_choices")
	main.hud.hide_choices()

	# 7. 秘籍
	var cch: Array = w.roll_chest_choices()
	main.hud.show_choices(cch, "拾得秘籍！选择一项", -1)
	await _frames(4)
	await _snap("07_chest")
	main.hud.hide_choices()

	# 8. 结算
	w.won = true
	w.over = true
	w.kills = 1234
	w.level = 28
	w.time = 642.0
	main.hud.show_end(true)
	await _frames(4)
	await _snap("08_end")

	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var vp := get_viewport().get_visible_rect().size
	var win := Vector2(DisplayServer.window_get_size())
	var issues := _audit_ui(main.hud, vp)
	print("UIAUDIT|%s|%s|vp=%.0fx%.0f|win=%.0fx%.0f|issues=%d|%s" % [
		tag, name, vp.x, vp.y, win.x, win.y, issues.size(), "; ".join(issues.slice(0, 6))
	])
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [dir, tag, name])


func _audit_ui(root: Node, vp: Vector2) -> Array[String]:
	var out: Array[String] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CanvasItem and not (n as CanvasItem).visible:
			continue
		if n is Control:
			var c := n as Control
			if c.is_visible_in_tree():
				var r := c.get_global_rect()
				if r.size.x > 1.0 and r.size.y > 1.0:
					if r.position.x < -6.0 or r.position.y < -6.0 or r.end.x > vp.x + 6.0 or r.end.y > vp.y + 6.0:
						var txt := ""
						if c is Label:
							txt = (c as Label).text.left(12).replace("\n", " ")
						elif c is Button:
							txt = (c as Button).text.left(12).replace("\n", " ")
						out.append("OOB:%s(%s)[%.0f,%.0f..%.0f,%.0f]" % [c.get_class(), txt, r.position.x, r.position.y, r.end.x, r.end.y])
					if c is BaseButton and (r.size.x < 36.0 or r.size.y < 32.0):
						var bt := (c as Button).text.left(10).replace("\n", " ") if c is Button else c.name
						out.append("SMALL_BTN:%s[%.0fx%.0f]" % [bt, r.size.x, r.size.y])
		for ch in n.get_children():
			stack.append(ch)
	return out
