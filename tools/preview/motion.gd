extends Node3D
## Offline preview: films one character look (data/characters.json) through a
## little routine (stand, turn on the spot, walk, stop, talk) with the game's
## own body script, and saves a frame every `step` seconds. Not part of the game.
##
##   xvfb-run -a godot --path . --rendering-driver opengl3 res://tools/preview/motion.tscn -- \
##       look=guard_meshy frames=40 step=0.25 out=/tmp/motion [routine=stand,turn,walk,talk]

const Skinned := preload("res://scripts/characters/skinned_character.gd")


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var out: String = args.get("out", "user://motion")
	DirAccess.make_dir_recursive_absolute(out)
	var step := float(args.get("step", "0.25"))
	var we := WorldEnvironment.new()
	add_child(we)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.09, 0.085, 0.08)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.58, 0.55)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at_from_position(Vector3(2, 4, -3), Vector3.ZERO, Vector3.UP)
	sun.light_energy = 1.3
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	floor_mesh.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.25, 0.23, 0.21)
	floor_mesh.material_override = fm
	add_child(floor_mesh)
	# A grid of dots so foot sliding shows.
	for x in range(-5, 6):
		for z in range(-5, 6):
			var dot := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.04, 0.005, 0.04)
			dot.mesh = bm
			dot.position = Vector3(x * 0.5, 0.003, z * 0.5)
			add_child(dot)
	var body := Skinned.new()
	add_child(body)
	body.build(str(args.get("look", "guard_meshy")))
	# A stand-in camera target so the head has something to look at.
	var cam := Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	cam.make_current()
	# "view": full (whole body), feet (close on the feet, to check they stay planted).
	var view := str(args.get("view", "full"))
	var cam_off := Vector3(2.6, 1.3, -2.6) if view == "full" else Vector3(0.9, 0.35, -0.9)
	var aim_y := 0.9 if view == "full" else 0.08
	cam.position = cam_off
	cam.look_at(Vector3(0, aim_y, 0), Vector3.UP)
	var t := 0.0
	var frame := 0
	var routine: PackedStringArray = str(args.get("routine", "stand,turn,walk,talk")).split(",")
	var plan: Array = []  # [kind, seconds]
	for r in routine:
		plan.append([r, 3.0 if r != "stand" else 4.0])
	var yaw0 := 0.0
	var pos := Vector3.ZERO
	for p in plan:
		var kind: String = p[0]
		var dur: float = p[1]
		var start := t
		if kind == "talk":
			body.speak(dur, "A line of dialogue.")
		while t - start < dur:
			var dt := 1.0 / 30.0
			var u := (t - start) / dur
			match kind:
				"turn":
					# Quarter turn and back, eased, like npc.gd's turn_to_yaw.
					var e := 0.5 - 0.5 * cos(PI * clampf(u * 2.0, 0.0, 1.0)) if u < 0.5 else 0.5 + 0.5 * cos(PI * clampf((u - 0.5) * 2.0, 0.0, 1.0))
					body.rotation.y = yaw0 + e * 1.6
					body.speed = 0.0
				"walk":
					var v := 1.2 * clampf(minf(u * 6.0, (1.0 - u) * 6.0), 0.0, 1.0)
					pos += Vector3(0, 0, -v * dt)
					body.position = pos
					body.speed = v
				_:
					body.speed = 0.0
			cam.position = body.position + cam_off
			cam.look_at(body.position + Vector3(0, aim_y, 0), Vector3.UP)
			await get_tree().process_frame
			# Advance the body by a fixed step so frames are evenly spaced.
			t += dt
			if fmod(t + 0.0001, step) < dt:
				var img := get_viewport().get_texture().get_image()
				img.save_png(out.path_join("%03d.png" % frame))
				frame += 1
	print("saved ", frame, " frames")
	get_tree().quit()
