extends Node
## Headless check of the Act 1 courtyard flow: Foreman without a sword, the
## sword pickup, Foreman with it, the mine bar opening, entering the dig.
##   godot --headless --path . res://tools/preview/courtyard_flow.tscn
const MainScript := preload("res://tools/preview/courtyard_flow_main.gd")

var lines: Array = []


func _ready() -> void:
	Dialogue.line_shown.connect(func(l: Dictionary) -> void: lines.append(l))
	await _run()


func _say(msg: String) -> void:
	print("[flow] ", msg)


func _drain() -> void:
	# Click through the dialogue.
	var guard := 0
	while Dialogue.is_active() and guard < 20:
		Dialogue.advance()
		guard += 1


func _run() -> void:
	var m = MainScript.new()
	add_child(m)
	await get_tree().process_frame
	Quests.start("q_act1")
	GameState.act = 1
	GameState.set_flag("act1_briefed")
	GameState.raise("king_briefing_done")
	GameState.raise("left_castle")
	m._enter_courtyard()
	await get_tree().physics_frame
	var c: Dictionary = m.courtyard
	var foreman = c["npcs"]["foreman"]
	var dig = c["dig"]
	_say("npcs: %s" % [c["npcs"].keys()])
	_say("smith prompt='%s' foreman prompt='%s'" % [c["npcs"]["smith"].get_prompt(), foreman.get_prompt()])
	foreman.interact(m.player)
	_drain()
	_say("talk 1 lines: %s" % [lines.map(func(l): return l["speaker"] + ": " + l["text"])])
	_say("dig open? %s" % dig.is_open())
	lines.clear()
	foreman.interact(m.player)
	_drain()
	_say("talk 2 lines: %s" % [lines.map(func(l): return l["speaker"] + ": " + l["text"])])
	c["sword"].interact(m.player)
	await get_tree().process_frame
	_say("has_sword=%s equipped=%s tracked=%s" % [GameState.has_flag("has_sword"), GameState.has_flag("sword_equipped"), Quests.get_tracked()])
	lines.clear()
	foreman.interact(m.player)
	_drain()
	_say("talk 3 lines: %s ; dig open? %s" % [lines.map(func(l): return l["speaker"] + ": " + l["text"]), dig.is_open()])
	m.sword_view.set_drawn(false)
	_say("sheathed -> dig open? %s" % dig.is_open())
	m.sword_view.set_drawn(true)
	# Walk the player into the mine.
	var entered := [false]
	dig.entered.connect(func() -> void: entered[0] = true)
	await get_tree().physics_frame
	m.player.global_position = dig.global_position + Vector3(-1.0, 0.1, 0)
	m.player.set_controls(false)
	for i in 240:
		m.player.velocity.x = 3.0
		m.player.move_and_slide()
		await get_tree().physics_frame
		if entered[0]:
			break
	_say("entered dig: %s at %s; tracked=%s" % [entered[0], m.player.global_position, Quests.get_tracked()])
	get_tree().quit()
