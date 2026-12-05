extends Node3D
## Offline preview: a skinned character (data/characters.json look) talking,
## driven by the game's own face player, filmed at dialogue distance.
## Not part of the game.
##
##   xvfb-run -a godot --path . --rendering-driver opengl3 res://tools/preview/talk.tscn -- \
##       looks=king_regent,guard_meshy,cook_meshy frames=8 step=0.2 out=/tmp/talk

const Skinned := preload("res://scripts/characters/skinned_character.gd")


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var out: String = args.get("out", "user://talk")
	DirAccess.make_dir_recursive_absolute(out)
	var frames := int(args.get("frames", "8"))
	var step := float(args.get("step", "0.2"))
	var we := WorldEnvironment.new()
	add_child(we)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.045, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.42, 0.4)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	var torch := OmniLight3D.new()  # warm torch light, as in the castle
	torch.light_color = Color(1.0, 0.72, 0.45)
	torch.light_energy = 2.2
	torch.omni_range = 6.0
	torch.position = Vector3(-1.0, 2.3, -1.2)
	add_child(torch)
	var cam := Camera3D.new()
	cam.fov = 22.0
	add_child(cam)
	cam.make_current()
	for look_id in (args.get("looks", "king_regent") as String).split(","):
		var body := Skinned.new()
		add_child(body)
		body.build(look_id)
		body.look_at_camera = false
		for i in 4:
			await get_tree().process_frame
		body.speak(frames * step + 1.0, "A line of dialogue.")
		for f in frames:
			await get_tree().create_timer(step).timeout
			# Follow the face (the game's characters face -Z).
			var face: Vector3 = body.head.global_position + Vector3(0, 0.07, -0.05) if body.head else Vector3(0, 1.7, 0)
			cam.position = face + Vector3(0.1, 0.02, -0.7)
			cam.look_at(face, Vector3.UP)
			await get_tree().process_frame
			var img := get_viewport().get_texture().get_image()
			img.save_png(out.path_join("%s_%02d.png" % [look_id, f]))
		print("saved ", look_id)
		body.queue_free()
		await get_tree().process_frame
	get_tree().quit()
