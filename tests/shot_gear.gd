extends Node
## 装备界面截图 + 方向键导航验证。运行：SHOT_DIR=/tmp/shots xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/shot_gear.tscn
var main: Node


func _ready() -> void:
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	Net.api_url = ""
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.set_physics_process(false)
	await get_tree().process_frame
	Save.create_character("fist")
	main._enter_town()
	main.hud.hide_chars()
	main.hud.hide_create()
	Save.set_gear(["weapon.3.1", "coat.3.77", "charm.2.9", "boots.1.5", "pants.0.12", "weapon.3.2", "coat.0.5", "weapon.3.3", "pants.3.14", "boots.2.60", "charm.0.2", "coat.1.8", "weapon.2.31", "weapon.1.7", "coat.2.40", "pants.2.4", "charm.3.11", "boots.3.9"], {"weapon": "weapon.3.2", "coat": "coat.3.77", "charm": "charm.2.9"})
	main._open_gear()
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/gear_now.png" % dir)
	var h: Object = main.hud
	var sc := "fist"
	# 手柄 / 键盘方向键导航：模拟 ui_right / ui_down，看焦点与详情是否跟着走
	var f0 := get_viewport().gui_get_focus_owner()
	print("FOCUS0 ", f0, " view=", h.gear_view)
	for act in ["ui_right", "ui_right", "ui_down"]:
		var ev := InputEventAction.new()
		ev.action = act
		ev.pressed = true
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame
		var ev2 := InputEventAction.new()
		ev2.action = act
		ev2.pressed = false
		Input.parse_input_event(ev2)
		await get_tree().process_frame
		var f := get_viewport().gui_get_focus_owner()
		print("NAV ", act, " -> ", f, " code=", (f.code if f is GearTile else "-"), " view=", h.gear_view)
	# 状态 2：悬停一件更好的下装 + 锁定紫色鞋子 + 售卖模式勾选两件白装
	Save.toggle_gear_lock("boots.2.60")
	h.gear_view = "pants.3.14"
	h.gear_drop_mode = true
	GearScreen._item_click(h, "coat.0.5", sc)
	GearScreen._item_click(h, "charm.0.2", sc)
	h.gear_view = "pants.3.14"
	h._gear_refresh()
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/gear_state2.png" % dir)
	# 状态 3：一键最优后
	h.gear_drop_mode = false
	h.gear_discard = []
	var n: int = GearScreen.auto_best(h, sc)
	print("AUTOBEST ", n, " ", h.gear_equip)
	h.gear_view = ""
	h._gear_refresh()
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/gear_state3.png" % dir)
	get_tree().quit()
