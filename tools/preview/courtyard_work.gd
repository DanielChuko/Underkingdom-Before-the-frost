extends Node3D
## Offline preview of the courtyard's workers (smith, fletcher, quartermaster)
## at their work: steps their clocks and saves stills. Not part of the game.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 960x720 \
##       res://tools/preview/courtyard_work.tscn -- who=smith out=/tmp/x [view=front|side|hands|face|scene] [times=0,0.4,0.8]
## Only the workplaces asked for are built, which is much quicker than the whole
## courtyard; add town=1 for all of it.
## Film: times=from:to:step (body seconds).
const CourtyardBuilder := preload("res://scripts/world/courtyard_builder.gd")
const Surfaces := preload("res://scripts/world/surfaces.gd")
const Main := preload("res://scripts/main.gd")
## Camera and aim in the character's frame (-Z = in front of him).
const VIEWS := {
	"front": [Vector3(0.5, 1.5, -2.4), Vector3(0, 0.95, -0.2), 45.0],
	"side": [Vector3(2.1, 1.35, -0.9), Vector3(0, 0.85, -0.3), 50.0],
	"left": [Vector3(-2.1, 1.35, -0.9), Vector3(0, 0.85, -0.3), 50.0],
	"hands": [Vector3(0.55, 1.6, -1.45), Vector3(0, 1.0, -0.5), 38.0],
	"face": [Vector3(0.15, 1.5, -1.3), Vector3(0, 1.45, -0.1), 28.0],
	"scene": [Vector3(1.2, 1.6, -3.0), Vector3(0, 1.0, 0.0), 65.0],
}


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var out: String = args.get("out", "user://work")
	DirAccess.make_dir_recursive_absolute(out)
	var times: Array = []
	var spec := str(args.get("times", "0"))
	if spec.contains(":"):
		var r := spec.split_floats(":")
		var t := r[0]
		while t < r[1] - 0.0001:
			times.append(t)
			t += r[2]
	else:
		times = Array(spec.split_floats(","))
	GameState.act = 1
	var we := WorldEnvironment.new()
	add_child(we)
	var m = Main.new()
	m.world_env = we
	m._use_exterior_environment()
	m.free()
	var c: Dictionary
	if args.has("town"):
		c = CourtyardBuilder.new().build_courtyard()
	else:
		c = _workplaces(str(args.get("who", "smith")))
	add_child(c["root"])
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	for who in str(args.get("who", "smith")).split(","):
		var npc: Node3D = c["npcs"][who]
		var body = npc.body
		for view in str(args.get("view", "front")).split(","):
			var v: Array = VIEWS[view]
			# Seated or bent over: aim lower.
			var drop := Vector3(0, -0.35 if who == "fletcher" else (-0.12 if view == "face" else 0.0), 0)
			cam.fov = v[2]
			cam.position = npc.to_global(v[0] + drop)
			cam.look_at(npc.to_global(v[1] + drop), Vector3.UP)
			# Let the pose, the gaze and the lights settle.
			body._work.weight = 1.0
			body._work.time = times[0] - 1.5
			RenderingServer.render_loop_enabled = false
			for i in 45:
				await _step(body, 1.0 / 30.0)
			if args.has("print"):
				for t in times:
					while body._work.time < t - 0.0001:
						await _step(body, minf(t - body._work.time, 0.04))
					await _print_joints(body, t)
				continue
			for i in times.size():
				RenderingServer.render_loop_enabled = false
				var ahead: float = times[i] - body._work.time
				while ahead > 0.0001:
					var dt := minf(ahead, 1.0 / 24.0)
					await _step(body, dt)
					ahead -= dt
				# Only the frames that are saved get drawn.
				RenderingServer.render_loop_enabled = true
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s_%03d.png" % [who, view, i]))
	print("saved")
	get_tree().quit()


## Just the ground, the sun and the workplaces of the people in `who`.
func _workplaces(who: String) -> Dictionary:
	var b = CourtyardBuilder.new()
	b._root = Node3D.new()
	b._mud = Surfaces.get_material("mud", Color(0.82, 0.76, 0.7), 2.5)
	b._ground()
	var npcs := {}
	if who.contains("smith"):
		b._smithy(npcs)
	if who.contains("fletcher"):
		b._fletcher(npcs)
	if who.contains("quartermaster"):
		b._shop(npcs)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-40.0), deg_to_rad(-30.0), 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	b._root.add_child(sun)
	return {"root": b._root, "npcs": npcs}


## Joint positions in the character's frame (print=1, works with --headless).
## Read while the skeleton updates: the modifiers' changes are undone again
## once it is drawn.
func _print_joints(body, t: float) -> void:
	var sk: Skeleton3D = body._skeleton
	sk.skeleton_updated.connect(func() -> void:
		var to_body: Transform3D = body.global_transform.affine_inverse() * sk.global_transform
		print("t=%.2f" % t)
		for bone in ["Hips", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightLeg", "RightFoot", "RightToeBase"]:
			print("  %s %.3v" % [bone, (to_body * sk.get_bone_global_pose(sk.find_bone(bone))).origin])
	, CONNECT_ONE_SHOT)
	await _step(body, 0.0001)


## Moves only this body's clock, by a fixed step.
func _step(body, dt: float) -> void:
	body.set_process(false)
	body._process(dt)
	await get_tree().process_frame
