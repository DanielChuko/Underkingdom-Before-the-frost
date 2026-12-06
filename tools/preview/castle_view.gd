extends Node3D
## Renders the picture of the castle corridor that the opening cutscene shows
## through the keep's opening doors (assets/textures/cutscene/castle_corridor.png).
## The castle is built for the prelude with the game's interior lighting and
## seen from just inside the entrance doors, without the NPCs. Not part of the game.
##
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 820x1000 \
##       res://tools/preview/castle_view.tscn -- out=assets/textures/cutscene/castle_corridor.png

const CastleBuilder := preload("res://scripts/world/castle_builder.gd")
const Main := preload("res://scripts/main.gd")


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var out: String = args.get("out", "user://castle_corridor.png")
	GameState.act = 0
	var we := WorldEnvironment.new()
	add_child(we)
	# The game's own interior environment, built by main.gd.
	var m = Main.new()
	m.world_env = we
	m._use_interior_environment()
	m.free()
	var castle: Dictionary = CastleBuilder.new().build(0)
	add_child(castle["root"])
	# No people in the picture: a frozen guard would give it away.
	for npc in castle.get("npcs", {}).values():
		if npc is Node:
			npc.queue_free()
	var cam := Camera3D.new()
	cam.fov = float(args.get("fov", "80"))
	add_child(cam)
	cam.position = Vector3(0, 1.65, -0.5)
	cam.look_at(Vector3(0, 1.6, -20.0), Vector3.UP)
	cam.make_current()
	for i in 20:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	img.save_png(out)
	print("saved ", out)
	get_tree().quit()
