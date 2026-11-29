extends Node3D
## Offline preview: builds the castle for Act 1 with the game's interior
## lighting and saves screenshots from fixed cameras. Not part of the game.
##
##   xvfb-run -s "-screen 0 1280x800x24" godot --path . --rendering-driver opengl3 \
##       res://tools/preview/shots.tscn -- shots=study,painting,table out=/tmp/shots
##
## Shots are listed in SHOTS as [camera position, look-at point].

const CastleBuilder := preload("res://scripts/world/castle_builder.gd")

const SHOTS := {
	"study": [Vector3(-3.7, 1.55, -7.6), Vector3(-2.5, 1.1, -9.6)],
	"study_close": [Vector3(-2.9, 1.5, -8.4), Vector3(-2.6, 1.4, -9.8)],
	"desk_chair": [Vector3(-3.9, 1.25, -8.2), Vector3(-2.55, 0.55, -8.9)],
	"painting": [Vector3(-5.6, 1.75, -6.4), Vector3(-5.6, 2.1, -4.2)],
	"table": [Vector3(8.8, 1.5, -40.0), Vector3(8.8, 0.8, -41.4)],
	"table_side": [Vector3(7.7, 1.35, -41.3), Vector3(8.8, 0.8, -41.3)],
}


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var names: PackedStringArray = args.get("shots", ",".join(SHOTS.keys())).split(",")
	var out: String = args.get("out", "user://shots")
	DirAccess.make_dir_recursive_absolute(out)
	GameState.act = 1
	var we := WorldEnvironment.new()
	add_child(we)
	we.environment = _interior()
	var castle: Dictionary = CastleBuilder.new().build(1)
	add_child(castle["root"])
	var cam := Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	cam.make_current()
	for name in names:
		var s: Array = SHOTS[name]
		cam.position = s[0]
		cam.look_at(s[1], Vector3.UP)
		for i in 12:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(out.path_join(name + ".png"))
		print("saved ", out.path_join(name + ".png"))
	get_tree().quit()


func _interior() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.42, 0.5)
	env.ambient_light_energy = 0.22
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.22
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.75
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.2
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.88
	env.adjustment_contrast = 1.14
	return env
