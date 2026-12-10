extends Node3D
## Offline preview of the gate and town (prelude) from fixed cameras.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x800 res://tools/preview/town_shots.tscn -- out=/tmp/x
## Add orbit=34,0,-60 to film the opening title's orbit at those angles
## (degrees, same circle as main.gd _opening_title) instead of the street shots.
const GateBuilder := preload("res://scripts/world/gate_builder.gd")
const Main := preload("res://scripts/main.gd")
const SHOTS := {
	"stall": [Vector3(-3.4, 1.7, 0.6), Vector3(-5.25, 0.9, -2.3)],
	"stall_close": [Vector3(-4.6, 1.55, -0.9), Vector3(-5.25, 0.85, -2.3)],
	"sack": [Vector3(2.4, 1.1, -2.5), Vector3(3.3, 0.3, -3.6)],
	"street_cart": [Vector3(-0.6, 1.8, -17.6), Vector3(-3.0, 0.7, -20.5)],
	"hay_cart": [Vector3(4.2, 1.9, -42.0), Vector3(7.0, 0.8, -45.0)],
	"street": [Vector3(0.0, 1.7, -10.0), Vector3(0.0, 3.0, -30.0)],
	"houses_left": [Vector3(2.0, 2.0, -16.0), Vector3(-6.0, 3.2, -22.0)],
	"houses_right": [Vector3(-2.0, 2.0, -24.0), Vector3(6.0, 3.2, -30.0)],
}
func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var out: String = args.get("out", "user://town")
	DirAccess.make_dir_recursive_absolute(out)
	GameState.act = 0
	var we := WorldEnvironment.new()
	add_child(we)
	var m = Main.new()
	m.world_env = we
	m._use_exterior_environment()
	m.free()
	var gate: Dictionary = GateBuilder.new().build()
	add_child(gate["root"])
	var cam := Camera3D.new()
	cam.fov = 65.0
	add_child(cam)
	cam.make_current()
	var shots := SHOTS
	if args.has("orbit"):
		cam.fov = 70.0
		shots = {}
		var c := Vector3(0, 0, -27)
		for d in args["orbit"].split(","):
			var a := deg_to_rad(float(d))
			shots["orbit_" + d] = [c + Vector3(sin(a) * 46.0, 15.0, cos(a) * 46.0), c + Vector3(0, 5.0, 0)]
	for name in shots:
		cam.position = shots[name][0]
		cam.look_at(shots[name][1], Vector3.UP)
		for i in 15:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
		print("saved ", name)
	get_tree().quit()
