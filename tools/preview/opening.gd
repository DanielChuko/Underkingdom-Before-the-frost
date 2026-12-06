extends Node
## Offline preview: plays the real game from the start (opening title, gate,
## guard dialogue, the walk through the gates up to the castle doors) and
## saves a frame every `every` frames until the player gets control in the
## castle. Keys and dialogue choices are pressed automatically. Not part of
## the game.
##
##   xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 12 \
##       --resolution 640x360 res://tools/preview/opening.tscn -- out=/tmp/opening every=1 [start_at=6] [until=SECONDS]

var _out := "user://opening"
var _every := 1
var _frame := 0
var _time := 0.0
var _start_at := 6.0
var _started := false
var _next_press := 0.0
var _main: Node
var _done_at := -1.0
var _until := -1.0


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	_out = args.get("out", _out)
	_every = int(args.get("every", "1"))
	_start_at = float(args.get("start_at", "6"))
	_until = float(args.get("until", "-1"))
	DirAccess.make_dir_recursive_absolute(_out)
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)


func _process(delta: float) -> void:
	_time += delta
	_frame += 1
	if _frame % _every == 0:
		var img := get_viewport().get_texture().get_image()
		img.save_jpg(_out.path_join("f%05d.jpg" % (_frame / _every)), 0.9)
	if not _started and _time > _start_at and _main.overlay._waiting:
		_started = true
		_key(KEY_ENTER)
	if Dialogue.is_active() and _time > _next_press:
		_next_press = _time + 2.0
		if not Dialogue._choices.is_empty():
			Dialogue.choose(0)
		else:
			Dialogue.advance()
	if _done_at < 0.0 and _main.player != null and _main.player.get("_controls_enabled") != false and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_done_at = _time + 2.0
	if (_done_at > 0.0 and _time > _done_at) or (_until > 0.0 and _time > _until):
		print("frames: ", _frame, " time: ", _time)
		get_tree().quit()


func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := ev.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
