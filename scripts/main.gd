extends Node3D
## Story flow for the vertical slice:
##   Prelude: opening title over the walled town -> gate (fixed camera) ->
##   guard dialogue -> the gates open and Casimir walks the muddy street up to
##   the castle doors (cutscene) -> castle corridor (player control) ->
##   king's hall -> king dialogue -> title card
##   Act 1:   "Two months later" -> wake in Casimir's room -> roam the castle ->
##   king's briefing -> leave through the entrance doors -> the courtyard
##   (market, quartermaster, sword, the Foreman at the dig) -> down into the
##   dig -> end of slice.

const HudScript := preload("res://scripts/ui/hud.gd")
const PlayerScript := preload("res://scripts/player/player.gd")
const CastleBuilder := preload("res://scripts/world/castle_builder.gd")
const GateBuilder := preload("res://scripts/world/gate_builder.gd")
const Cinematic := preload("res://scripts/cutscene/cinematic.gd")
const CutsceneOverlay := preload("res://scripts/cutscene/cutscene_overlay.gd")
const TravelMap := preload("res://scripts/cutscene/travel_map.gd")
const CourtyardBuilder := preload("res://scripts/world/courtyard_builder.gd")
const SwordView := preload("res://scripts/player/sword_view.gd")

var hud
var player
var world: Node3D
var castle: Dictionary = {}
var world_env: WorldEnvironment
var _awaiting_restart := false
var _leaving := false
var cine
var overlay
var _clip_skippable := false
var courtyard: Dictionary = {}
var sword_view


func _ready() -> void:
	world_env = WorldEnvironment.new()
	add_child(world_env)
	hud = HudScript.new()
	add_child(hud)
	Dialogue.dialogue_started.connect(_on_dialogue_started)
	Dialogue.dialogue_ended.connect(_on_dialogue_ended)
	Dialogue.cue.connect(_on_cue)
	cine = Cinematic.new()
	add_child(cine)
	overlay = CutsceneOverlay.new()
	add_child(overlay)
	_play_prelude()


func _unhandled_input(event: InputEvent) -> void:
	if _clip_skippable and event.is_action_pressed("advance"):
		get_viewport().set_input_as_handled()
		_clip_skippable = false
		overlay.skip_hint(false)
		cine.skip()
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif _awaiting_restart and event.is_action_pressed("advance"):
		GameState.reset()
		Quests.reset()
		get_tree().reload_current_scene()


# --- Prelude -----------------------------------------------------------------

func _play_prelude() -> void:
	GameState.act = 0
	_use_exterior_environment()
	var gate: Dictionary = GateBuilder.new().build()
	_set_world(gate["root"])
	var cam: Camera3D = gate["camera"]
	cam.make_current()
	var eye := cam.position
	await _opening_title(cam)
	cam.position = eye
	hud.set_black(0.0)
	await _read_the_map(cam)
	hud.visible = true
	hud.bark("Casimir", "Looks like I've arrived!")
	await get_tree().create_timer(2.5).timeout

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Dialogue.start("gate_guard")
	await Dialogue.dialogue_ended

	await _through_the_gates(gate, eye)
	hud.set_black(1.0)
	hud.visible = true
	overlay.set_black(0.0)
	_enter_castle(0)
	Quests.start("q_prelude")
	await hud.fade_to(0.0, 1.2)
	_give_control()
	hud.toast("WASD to move, mouse to look, E to interact, J for your journal.", 6.0)


# --- Opening cutscenes -----------------------------------------------------------

## The opening screen: the camera drifts slowly around the walled town and
## its keep while the game's title shows, until a key is pressed.
func _opening_title(cam: Camera3D) -> void:
	hud.visible = false
	overlay.set_black(1.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	cine.start_orbit(cam, Vector3(0, 0, -27), 46.0, 15.0, 34.0, -1.0, Vector3(0, 5.0, 0))
	overlay.fade_to(0.0, 3.0)
	await overlay.show_title()
	overlay.hide_title(1.0)
	await overlay.fade_to(1.0, 1.6)
	cine.stop_orbit()


## Casimir looks down at his map: the road from Hollowmere inks itself in up
## to the walled town, a ring marks it, and he lowers the map and lifts his
## head to the gate in front of him. Then "Looks like I've arrived!".
func _read_the_map(cam: Camera3D) -> void:
	cam.rotation = Vector3(-0.5, 0.0, 0.0)
	var map = TravelMap.new()
	world.add_child(map)
	map.hold_before(cam)
	# The gate beyond the map is out of focus while he reads.
	var focus := CameraAttributesPractical.new()
	focus.dof_blur_far_enabled = true
	focus.dof_blur_far_distance = 1.2
	focus.dof_blur_far_transition = 3.0
	focus.dof_blur_amount = 0.08
	cam.attributes = focus
	await overlay.fade_to(0.0, 1.6)
	var tw := create_tween()
	tw.tween_property(map, "progress", 1.0, 3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(map, "marker", 1.0, 0.5)
	tw.tween_interval(1.4)
	await tw.finished
	# He lowers the map and looks up at the gate.
	var up := create_tween().set_parallel(true)
	up.tween_property(map, "lower", 1.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	up.tween_property(cam, "rotation:x", 0.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(0.25)
	up.tween_property(focus, "dof_blur_amount", 0.0, 1.4).set_delay(0.3)
	await up.finished
	map.queue_free()
	cam.attributes = null


## Shown after the guard shouts to open the gates: the leaves swing in, the
## envoy walks through and along the muddy street between the houses, then
## (after a short dip to black) climbs the steps to the castle's great doors,
## which open. Space skips it.
func _through_the_gates(gate: Dictionary, eye: Vector3) -> void:
	var cam: Camera3D = gate["camera"]
	hud.visible = false
	overlay.bars(1.0, 1.2)
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		if not cine.skipping:
			_clip_skippable = true
			overlay.skip_hint(true))
	var start := cam.position
	var guard = gate["guard"]
	if guard != null and guard.has_method("turn_to"):
		guard.turn_to(Vector3(0, 0, -6), 0.9)
	await cine.hold(0.9)
	# The gates groan open while the envoy watches.
	var leaves: Array = gate["gate_leaves"]
	cine.swing(leaves, [deg_to_rad(84.0), deg_to_rad(-84.0)], 5.0)
	await cine.move(cam, [start, start + Vector3(0, 0, -0.5)], [start + Vector3(0, 0.15, -10), Vector3(0, 2.4, -30)], 5.0)
	# Through the gateway and along the street.
	var y := eye.y
	var walk := [start + Vector3(0, 0, -0.5), Vector3(0, y, 0.2), Vector3(0.1, y, -4.4), Vector3(0.2, y, -9.0), Vector3(0.0, y, -13.6), Vector3(-0.3, y, -18.2), Vector3(-0.2, y, -22.6)]
	var looks := [Vector3(0, 2.4, -30), Vector3(0, 2.6, -30), Vector3(0, 3.5, -34), Vector3(-4.0, 3.2, -17), Vector3(0, 4.0, -40), Vector3(3.0, 3.6, -30), Vector3(0, 5.0, -52)]
	await cine.move(cam, walk, looks, 13.0, true)
	if not cine.skipping:
		await overlay.fade_to(1.0, 0.7)
	# Later, at the foot of the keep: eyes up at the banners, then the doors.
	var door: Vector3 = gate["keep_door_point"]
	var top := door.y + y
	var climb := [Vector3(0, y, door.z + 16.0), Vector3(0, y, door.z + 12.2), Vector3(0, y, door.z + 8.4), Vector3(0, y + 0.15, door.z + 4.6), Vector3(0, top, door.z + 1.2)]
	var up := [Vector3(0, 9.5, door.z), Vector3(0, 9.0, door.z), Vector3(0, 6.5, door.z), Vector3(0, 3.6, door.z - 1.0), Vector3(0, top - 0.1, door.z - 6.0)]
	if not cine.skipping:
		overlay.fade_to(0.0, 0.7)
	await cine.move(cam, climb, up, 9.0, true)
	await cine.swing(gate["keep_doors"], [deg_to_rad(80.0), deg_to_rad(-80.0)], 2.6)
	var inside := Vector3(0, top, door.z + 0.55)
	cine.move(cam, [Vector3(0, top, door.z + 1.2), inside], [Vector3(0, top - 0.1, door.z - 6.0)], 2.0, true)
	await overlay.fade_to(1.0, 1.4 if not cine.skipping else 0.6)
	cine.stop()
	_clip_skippable = false
	overlay.skip_hint(false)
	overlay.bars(0.0, 0.3)
	cine.skipping = false


func _to_act_one() -> void:
	player.set_controls(false)
	await hud.fade_to(1.0, 2.0)
	await hud.show_title("UNDERKINGDOM", "Before the Frost", 4.0)
	await hud.card_in("Two months later", 2.5)
	GameState.act = 1
	_enter_castle(1)
	Quests.start("q_act1")
	hud.set_black(0.0)
	await hud.card_out(1.5)
	_give_control()


func _leave_castle() -> void:
	if _leaving:
		return
	if not GameState.has_flag("act1_briefed"):
		hud.toast("I should see the king before I leave.")
		return
	_leaving = true
	player.set_controls(false)
	GameState.raise("left_castle")
	await hud.fade_to(1.0, 1.5)
	_enter_courtyard()
	await hud.fade_to(0.0, 1.5)
	_give_control()
	_leaving = false


## The courtyard outside the castle doors (Act 1): the market to the right,
## the quartermaster's shop and the dig site to the left.
func _enter_courtyard() -> void:
	_use_exterior_environment()
	courtyard = CourtyardBuilder.new().build_courtyard()
	castle = {}
	_set_world(courtyard["root"])
	player = PlayerScript.new()
	player.position = courtyard["spawn_position"]
	player.rotation.y = courtyard["spawn_yaw"]
	world.add_child(player)
	player.set_controls(false)
	player.focus_changed.connect(hud.set_prompt)
	sword_view = SwordView.new()
	player.camera.add_child(sword_view)
	if GameState.has_flag("has_sword"):
		courtyard["sword"].queue_free()
		sword_view.set_drawn(GameState.has_flag("sword_equipped"), false)
	else:
		courtyard["sword"].used.connect(_take_sword)
	courtyard["dig"].entered.connect(_enter_dig)


func _take_sword() -> void:
	courtyard["sword"].queue_free()
	GameState.set_flag("has_sword")
	GameState.raise("sword_collected")
	sword_view.set_drawn(true, false)
	hud.toast("You take your sword. Q sheathes or draws it.")


## Down into the dig with the Foreman's leave: the end of the slice for now
## (the goblin encampment is the next part of the script).
func _enter_dig() -> void:
	if _leaving:
		return
	_leaving = true
	player.set_controls(false)
	GameState.raise("dig_entered")
	await hud.fade_to(1.0, 1.5)
	await hud.caption("Casimir descends into the dig, towards the goblins...", 3.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await hud.show_title("End of the slice", "Press Enter to play again", 0.0)
	_awaiting_restart = true


# --- World setup ---------------------------------------------------------------

func _enter_castle(act: int) -> void:
	_use_interior_environment()
	castle = CastleBuilder.new().build(act)
	_set_world(castle["root"])
	player = PlayerScript.new()
	player.position = castle["spawn_position"]
	player.rotation.y = castle["spawn_yaw"]
	world.add_child(player)
	player.set_controls(false)
	player.focus_changed.connect(hud.set_prompt)
	castle["hall_trigger"].body_entered.connect(_on_hall_entered)
	castle["exit_door"].used.connect(_leave_castle)


func _set_world(new_world: Node3D) -> void:
	if world != null:
		world.queue_free()
	player = null
	world = new_world
	add_child(world)


func _give_control() -> void:
	if player == null:
		return
	player.set_controls(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _use_interior_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0)
	# Low fill light: away from the fires the castle is dim, with a cold
	# tint in the shadows, but never black.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.42, 0.5)
	env.ambient_light_energy = 0.17 if GameState.act == 0 else 0.22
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
	env.ssao_power = 1.3
	env.ssao_light_affect = 0.0
	env.ssil_enabled = true
	env.ssil_intensity = 1.0
	# Smoky haze: torches glow in the air and the window casts a light shaft.
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.03
	env.volumetric_fog_albedo = Color(0.62, 0.58, 0.54)
	env.volumetric_fog_length = 40.0
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_saturation = 0.88
	env.adjustment_contrast = 1.14
	world_env.environment = env


func _use_exterior_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.3, 0.44, 0.66)
	sky_mat.sky_horizon_color = Color(0.78, 0.74, 0.68)
	# The ground half of the sky matches the haze, so no dark band shows on
	# the horizon in the high opening shot.
	sky_mat.ground_horizon_color = Color(0.74, 0.72, 0.68)
	sky_mat.ground_bottom_color = Color(0.6, 0.57, 0.52)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.72, 0.75)
	env.fog_density = 0.006
	world_env.environment = env


# --- Dialogue hooks --------------------------------------------------------------

func _on_dialogue_started(_id: String) -> void:
	if player != null:
		player.set_controls(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_dialogue_ended(id: String) -> void:
	match id:
		"gate_guard":
			pass  # handled by _play_prelude
		"king_prelude":
			_to_act_one()
		"foreman":
			if GameState.has_flag("dig_open") and GameState.has_flag("sword_equipped"):
				hud.toast("The Foreman waves you on towards the dig.")
			_give_control()
		_:
			_give_control()


func _on_cue(cue_name: String) -> void:
	var npcs: Dictionary = castle.get("npcs", {})
	var king = npcs.get("king")
	if king == null:
		return
	match cue_name:
		"king_to_crest":
			king.walk_to(Vector3(12.5, 0.0, -51.0), 0.0)
		"king_face_player":
			if player != null:
				king.turn_to(player.global_position, 0.8)


func _on_hall_entered(body: Node3D) -> void:
	if body == player:
		GameState.raise("reached_kings_hall")
