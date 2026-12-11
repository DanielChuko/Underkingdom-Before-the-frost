extends Node3D
## Offline showreel shots: builds one place of the game (with its NPCs alive)
## and saves the frames of a slow camera move through it. Not part of the game.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 24 --resolution 1280x720 \
##       res://tools/preview/showreel.tscn -- shot=market out=/tmp/reel/market [secs=4]
## The opening title is filmed with tools/preview/opening.tscn (until=7).

const CastleBuilder := preload("res://scripts/world/castle_builder.gd")
const CourtyardBuilder := preload("res://scripts/world/courtyard_builder.gd")
const Main := preload("res://scripts/main.gd")

## shot: [world, from, to, look from, look to]
const SHOTS := {
	"street": ["yard", Vector3(0, 2.4, -49.0), Vector3(0, 2.0, -34.0), Vector3(0, 1.6, -24.0), Vector3(0, 1.6, -18.0)],
	"market": ["yard", Vector3(-3.0, 1.7, -23.0), Vector3(-9.0, 1.7, -25.5), Vector3(-12.6, 1.2, -31.0), Vector3(-13.0, 1.0, -31.0)],
	"dig": ["yard", Vector3(30.0, 2.2, -20.5), Vector3(35.5, 1.7, -24.2), Vector3(40.0, 1.2, -26.8), Vector3(39.8, 1.1, -27.2)],
	"hall": ["castle", Vector3(12.5, 1.9, -37.0), Vector3(12.5, 1.6, -50.0), Vector3(12.5, 2.2, -56.0), Vector3(12.5, 1.3, -56.0)],
}

var _cam: Camera3D


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var shot: Array = SHOTS[args.get("shot", "hall")]
	var out: String = args.get("out", "user://reel")
	var frames := int(float(args.get("secs", "4")) * 24.0)
	DirAccess.make_dir_recursive_absolute(out)
	GameState.act = 1
	var we := WorldEnvironment.new()
	add_child(we)
	var m = Main.new()
	m.world_env = we
	if shot[0] == "castle":
		m._use_interior_environment()
		add_child(CastleBuilder.new().build(1)["root"])
	else:
		m._use_exterior_environment()
		add_child(CourtyardBuilder.new().build_courtyard()["root"])
	m.free()
	_cam = Camera3D.new()
	_cam.fov = 65.0
	add_child(_cam)
	_cam.make_current()
	# Let NPCs settle into their idle before filming.
	_place(shot, 0.0)
	for i in 24:
		await get_tree().process_frame
	for f in frames:
		_place(shot, float(f) / float(frames - 1))
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg(out.path_join("f%05d.jpg" % f), 0.93)
	print("saved ", frames, " frames to ", out)
	get_tree().quit()


func _place(shot: Array, t: float) -> void:
	var e := smoothstep(0.0, 1.0, t) * 0.7 + t * 0.3
	_cam.position = shot[1].lerp(shot[2], e)
	_cam.look_at(shot[3].lerp(shot[4], e), Vector3.UP)
