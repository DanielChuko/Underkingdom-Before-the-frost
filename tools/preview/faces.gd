extends Node3D
## Offline preview: close-ups of a skinned character's face with chosen blend
## shape weights, to check blinking and talking. Not part of the game.
##
##   xvfb-run -a godot --path . --rendering-driver opengl3 res://tools/preview/faces.tscn -- \
##       model=res://assets/models/meshy/guard/guard.glb eye=0,1.684,0.07 \
##       poses=open:,blink:eyeBlink=1,talk:jawOpen=1 out=/tmp/faces [dist=0.32] [side=0]
##
## Each pose is name:shape=weight;shape=weight. "eye" is the point between the
## eyes in model space (the model faces +Z).

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var out: String = args.get("out", "user://faces")
	DirAccess.make_dir_recursive_absolute(out)
	var model: Node3D = (load(args["model"]) as PackedScene).instantiate()
	add_child(model)
	var meshes: Array = []
	for n in model.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).mesh.get_blend_shape_count() > 0:
			meshes.append(n)
	var e := (args.get("eye", "0,1.7,0.1") as String).split(",")
	var eye := Vector3(float(e[0]), float(e[1]), float(e[2]))
	var dist := float(args.get("dist", "0.32"))
	var side := deg_to_rad(float(args.get("side", "0")))
	var we := WorldEnvironment.new()
	add_child(we)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.08, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.65)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	var key := DirectionalLight3D.new()
	add_child(key)
	key.look_at_from_position(Vector3(0.6, 2.4, 1.6), eye, Vector3.UP)
	key.light_energy = 1.6
	var fill := OmniLight3D.new()
	add_child(fill)
	fill.position = eye + Vector3(-0.5, 0.0, 0.6)
	fill.light_energy = 0.6
	fill.omni_range = 3.0
	var cam := Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	cam.position = eye + Vector3(sin(side), 0.0, cos(side)) * dist + Vector3(0, -0.03, 0)
	cam.look_at(eye + Vector3(0, -0.03, 0), Vector3.UP)
	cam.make_current()
	for pose in (args.get("poses", "open:") as String).split(","):
		var parts := pose.split(":", true, 1)
		for mi in meshes:
			for i in (mi as MeshInstance3D).mesh.get_blend_shape_count():
				(mi as MeshInstance3D).set_blend_shape_value(i, 0.0)
		if parts.size() > 1 and parts[1] != "":
			for sw in parts[1].split(";"):
				var kv := sw.split("=")
				for mi in meshes:
					var bi: int = (mi as MeshInstance3D).find_blend_shape_by_name(kv[0])
					if bi >= 0:
						(mi as MeshInstance3D).set_blend_shape_value(bi, float(kv[1]))
		for i in 6:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(out.path_join(parts[0] + ".png"))
		print("saved ", out.path_join(parts[0] + ".png"))
	get_tree().quit()
