extends Node
## 装备界面截图。运行：SHOT_DIR=/tmp/shots xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/shot_gear.tscn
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
	Save.set_gear(["weapon.4.4242", "coat.3.77", "charm.2.9", "boots.1.5", "pants.0.12", "weapon.2.31", "coat.0.5", "weapon.9.88", "pants.3.14", "boots.2.60", "charm.0.2", "coat.1.8"], {"weapon": "weapon.4.4242", "coat": "coat.3.77", "charm": "charm.2.9"})
	main._open_gear()
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/gear_now.png" % dir)
	get_tree().quit()
