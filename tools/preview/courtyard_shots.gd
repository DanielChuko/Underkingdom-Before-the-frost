extends Node3D
## Offline preview of the Act 1 courtyard from fixed cameras.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x800 res://tools/preview/courtyard_shots.tscn -- out=/tmp/x [only=a,b]
const CourtyardBuilder := preload("res://scripts/world/courtyard_builder.gd")
const Main := preload("res://scripts/main.gd")
const SHOTS := {
	"out_of_doors": [Vector3(0, 2.55, -50.6), Vector3(0, 1.5, -30.0)],
	"junction": [Vector3(0, 1.65, -30.0), Vector3(0, 1.4, -20.0)],
	"market": [Vector3(-4.0, 1.65, -24.0), Vector3(-25.0, 1.4, -24.0)],
	"smithy": [Vector3(-12.0, 1.7, -24.8), Vector3(-12.6, 1.0, -31.0)],
	"smith_close": [Vector3(-11.4, 1.6, -28.6), Vector3(-12.6, 1.1, -31.3)],
	"fletcher": [Vector3(-23.5, 1.6, -22.6), Vector3(-24.0, 0.8, -17.0)],
	"fire": [Vector3(-26.0, 1.7, -25.5), Vector3(-29.5, 0.5, -24.0)],
	"dead_end": [Vector3(-20.0, 1.65, -24.0), Vector3(-36.0, 2.0, -24.0)],
	"left_street": [Vector3(4.0, 1.65, -24.0), Vector3(30.0, 1.4, -24.0)],
	"shop": [Vector3(12.5, 1.6, -23.2), Vector3(12.5, 1.0, -19.0)],
	"shop_counter": [Vector3(12.0, 1.45, -21.4), Vector3(12.6, 1.0, -19.6)],
	"sword": [Vector3(16.0, 1.6, -22.2), Vector3(17.0, 0.5, -20.6)],
	"dig": [Vector3(32.0, 1.7, -22.0), Vector3(42.0, 1.2, -25.0)],
	"foreman": [Vector3(37.2, 1.6, -26.0), Vector3(39.6, 1.0, -27.4)],
	"dig_wide": [Vector3(26.0, 3.5, -12.0), Vector3(42.0, 2.0, -24.0)],
	"hill_north": [Vector3(30.0, 2.0, -40.0), Vector3(42.0, 2.0, -26.0)],
	"spoil": [Vector3(36.0, 1.7, -20.0), Vector3(40.0, 0.5, -17.0)],
	"foreman_face": [Vector3(38.9, 1.25, -27.2), Vector3(40.5, 1.05, -27.4)],
	"foreman_side": [Vector3(40.2, 1.3, -29.6), Vector3(40.3, 0.9, -27.4)],
	"portal": [Vector3(36.0, 1.7, -24.0), Vector3(42.0, 2.0, -24.0)],
	"fletcher_close": [Vector3(-23.6, 1.4, -21.0), Vector3(-23.3, 0.8, -18.3)],
	"fletcher_side": [Vector3(-21.6, 1.1, -18.4), Vector3(-23.3, 0.7, -18.3)],
	"mine_inside": [Vector3(41.0, 1.65, -24.0), Vector3(50.0, -1.0, -24.0)],
}
func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var out: String = args.get("out", "user://courtyard")
	var only: Array = str(args.get("only", "")).split(",", false)
	DirAccess.make_dir_recursive_absolute(out)
	GameState.act = 1
	var we := WorldEnvironment.new()
	add_child(we)
	var m = Main.new()
	m.world_env = we
	m._use_exterior_environment()
	m.free()
	var c: Dictionary = CourtyardBuilder.new().build_courtyard()
	add_child(c["root"])
	var cam := Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	cam.make_current()
	for name in SHOTS:
		if not only.is_empty() and not name in only:
			continue
		cam.position = SHOTS[name][0]
		cam.look_at(SHOTS[name][1], Vector3.UP)
		for i in 20:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
		print("saved ", name)
	get_tree().quit()
