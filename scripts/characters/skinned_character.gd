extends Node3D
## A character from a skinned, animated model (Meshy rig + clips, built by
## tools/build_skinned_character.py). Drop-in for humanoid.gd: npc.gd only
## uses build(), pose, speed, speak(), head and look_at_camera.
##
## Body: the model's AnimationPlayer, cross-fading between
##   idle / walk (by real ground speed) / talk_1..3 while a line is on screen,
##   and, seated, sit_idle / sit_talk (sit_down when he sits during play).
## Head: turns toward the camera on top of the animation (HeadLook below),
##   with natural gaze: he looks at you when you are near or talking to him,
##   glances about now and then otherwise, and never holds dead still.
## Life (below): on top of every clip, slow breathing, small irregular
##   weight shifts from foot to foot (the feet stay planted, the legs bend to
##   keep them there), a little arm sway; strongest when standing idle, faded
##   out while walking. Each character gets his own rhythm.
## Turning on the spot: while the NPC turns quickly without walking, he
##   steps round with the walk clip instead of pivoting on frozen feet.
## Face: the jawOpen / mouthWide / eyeBlink blend shapes, played from
##   <model>.face.json exactly like the old rig's face clips.
##
## Look data (data/characters.json):
##   "skinned": "res://.../model.glb"   the built model (faces +Z, feet at 0)
##   "walk_speed": 1.2                  ground speed (m/s) the walk clip matches
##   "sit_offset": [0, 0.09, 0.0]       seated hips: x, height above the cushion,
##                                      z (- is forward), from the NPC origin
##   "speech_style": "Talk_Calm"        face clip for normal lines
##   "stand_idle": "drink"              clip played standing when not talking
##                                      (default "idle")
##   "talk_clips": ["talk_1_cup", ...]  standing talk gestures to pick from
##                                      (default talk_1..3); the king's keep
##                                      the goblet hand still at his chest
##   "hand_props": [{"model", "bone", "transform", "clips", "grip"}]
##                                      props held in a hand (bone space,
##                                      12 numbers: basis x, y, z, origin),
##                                      shown only while one of "clips" plays;
##                                      "grip" = blend shape (e.g. handClose_L)
##                                      that closes the hand while it shows
##   "work_clip": "work"                optional: played when he has stood still
##                                      a moment outside dialogue (the cook)
##   "task": "hammer"                   optional: work done with his hands, posed
##                                      in code (work_motion.gd): "hammer",
##                                      "whittle" (seated) or "lean"
##   "shield": "shield_sun_bend"        optional: gripped in the left hand
##   "closed_hands": ["handClose_R"]    optional: hands curled into a fist to
##                                      hold something (a shield closes the
##                                      left hand on its own)
##   "shield_grip": [0.06, 0.08]        shield centre below the wrist, and in
##                                      front of the fist, in metres
##   "sword": true                      optional: sheathed on the left hip
##   "sword_belt": [0.02, 0.17]         belt height above the hips bone, and
##                                      half-width of the waist, for the sword
## The sword and shield are the same pieces humanoid.gd builds, so the
## kingdom's arms on the shield are unchanged; they follow the hips and left
## hand bones (see _Prop).

const HumanoidScript := preload("res://scripts/characters/humanoid.gd")
const H := preload("res://scripts/world/heraldry.gd")
const WorkMotion := preload("res://scripts/characters/work_motion.gd")
const SEAT_HEIGHT := 0.6  # top of the throne's cushion, as in humanoid.gd
const BLEND := 0.35
## Cross-fade times between body clips (seconds); others use BLEND.
const BLENDS := {"walk": 0.3, "idle": 0.5, "talk": 0.45}
## Turning faster than this (radians a second) without walking makes him step round.
const STEP_TURN_RATE := 0.9

## A hammer blow has landed (the smith's "task"; the anvil's sparks listen).
signal work_struck

## "stand" or "sit"
var pose := "stand"
## Ground speed in m/s, fed by npc.gd.
var speed := 0.0
var look_at_camera := true
var look: Dictionary = {}
## Follows the head bone (npc code and greybox.npc() look for it).
var head: Node3D

var _model: Node3D
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _face_mi: MeshInstance3D
var _head_look: HeadLook
var _life: Life
## Work done with the hands (looks with a "task"): his back and legs.
var _work: WorkMotion
## At work, how long he keeps looking up at someone, and until he does again.
var _look_up := 0.0
var _look_up_timer := 0.0
## Gaze: where he looks (radians, + yaw = to his left, + pitch = up).
var _gaze := Vector2.ZERO
var _gaze_vel := Vector2.ZERO
var _glance := Vector2.ZERO
var _glance_timer := 2.0
var _glance_hold := 0.0
## Turning on the spot.
var _last_yaw := 0.0
var _turn_rate := 0.0
var _stepping := 0.0
var _rng := RandomNumberGenerator.new()
var _sit_hips_y := 0.62
var _walk_speed := 1.2
var _sit_offset := Vector3(0, 0.09, 0.0)
var _state := ""
var _seated_shown := false
var _talk := 0.0
var _talk_clip_body := "talk_1"
var _sitting_down := 0.0
var _stand_idle := "idle"
var _talk_clips: Array = ["talk_1", "talk_2", "talk_3"]
## [{"node": Node3D, "clips": Array}] for each hand prop.
var _props: Array = []

var _face_clips: Dictionary = {}
var _face_shapes: Array = []
var _face_weights: Array = []
var _talk_clip := "Talk_Normal"
var _talk_time := 0.0
var _idle_time := 0.0
var _still := 0.0
## Sword and shield holders (_Prop), moved onto their bones every frame.
var _equipment: Array = []


func build(look_id: String) -> void:
	look = HumanoidScript.load_look(look_id)
	var path := str(look.get("skinned", ""))
	var packed = load(path) if path != "" and ResourceLoader.exists(path) else null
	if not (packed is PackedScene):
		push_warning("SkinnedCharacter: could not load model '%s'" % path)
		return
	_walk_speed = float(look.get("walk_speed", 1.2))
	var so = look.get("sit_offset", [])
	if typeof(so) == TYPE_ARRAY and so.size() == 3:
		_sit_offset = Vector3(float(so[0]), float(so[1]), float(so[2]))
	_talk_clip = str(look.get("speech_style", "Talk_Normal"))
	_stand_idle = str(look.get("stand_idle", "idle"))
	var tc = look.get("talk_clips", [])
	if typeof(tc) == TYPE_ARRAY and not tc.is_empty():
		_talk_clips = tc
	_talk_clip_body = str(_talk_clips[0])
	var meta := _read_json(path.get_basename() + ".skin.json")
	_sit_hips_y = float(meta.get("sit_hips_y", _sit_hips_y))

	# The model faces +Z; the game's characters face -Z.
	_model = Node3D.new()
	_model.name = "Model"
	_model.rotation.y = PI
	add_child(_model)
	_model.add_child(packed.instantiate())

	_anim = _model.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer
	_skeleton = _model.find_children("*", "Skeleton3D", true, false).front() as Skeleton3D
	for node in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_blend_shape_count() > 0:
			_face_mi = mi
	_close_hands()
	if _anim != null:
		var loops := ["idle", "walk", "run", "talk_1", "talk_2", "talk_3", "sit_idle", "sit_talk"]
		loops.append(_stand_idle)
		loops.append_array(_talk_clips)
		for clip in loops:
			if _anim.has_animation(clip):
				_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if _skeleton != null:
		var hb := _skeleton.find_bone("Head")
		if hb >= 0:
			var att := BoneAttachment3D.new()
			att.name = "Head"
			att.bone_name = "Head"
			_skeleton.add_child(att)
			head = att
		_build_props()
		_rng.randomize()
		_life = Life.new()
		_life.name = "Life"
		_life.setup(_rng, self)
		_skeleton.add_child(_life)
		# Work bends the back before the head turns, and puts the hands on
		# the work after it.
		var task := str(look.get("task", ""))
		if WorkMotion.POINTS.has(task):
			_work = WorkMotion.new()
			_work.name = "WorkBody"
			_work.setup(self, look, WorkMotion.Stage.BODY)
			_work.time = _rng.randf() * 20.0
			_skeleton.add_child(_work)
		_head_look = HeadLook.new()
		_head_look.name = "HeadLook"
		_skeleton.add_child(_head_look)
		if _work != null:
			var hands := WorkMotion.new()
			hands.name = "WorkHands"
			hands.setup(self, look, WorkMotion.Stage.HANDS, _work)
			hands.struck.connect(func() -> void: work_struck.emit())
			_skeleton.add_child(hands)
		_build_equipment()
		# Sword and shield follow the bones after Life and the head have moved them.
		if _skeleton.has_signal("skeleton_updated"):
			_skeleton.skeleton_updated.connect(_follow_equipment)

	var face := _read_json(path.get_basename() + ".face.json")
	_face_shapes = face.get("shapes", [])
	_face_clips = face.get("clips", {})
	_update_body(0.0, true)
	# No two characters breathe or gesture in step.
	if _anim != null and _anim.current_animation != "":
		_anim.seek(_rng.randf() * _anim.current_animation_length, true)
	_last_yaw = global_rotation.y if is_inside_tree() else rotation.y


## Starts the talking animation for `duration` seconds.
func speak(duration: float, text := "") -> void:
	if _talk <= 0.0:
		_talk_clip_body = str(_talk_clips[randi() % _talk_clips.size()])
	_talk = maxf(_talk, duration)
	var style := str(look.get("speech_style", "Talk_Normal"))
	if text.contains("!") and _face_clips.has("Talk_Emphatic"):
		style = "Talk_Emphatic"
	if style != _talk_clip:
		_talk_clip = style
		_talk_time = 0.0


func _process(delta: float) -> void:
	if _anim == null:
		return
	_talk = maxf(_talk - delta, 0.0)
	_track_turning(delta)
	_update_body(delta, false)
	_update_work(delta)
	_update_head(delta)
	_update_life(delta)
	if _skeleton == null or not _skeleton.has_signal("skeleton_updated"):
		_follow_equipment()
	if _face_mi != null and not _face_clips.is_empty():
		_play_face_clips(delta)


func _update_body(delta: float, instant: bool) -> void:
	var want: String
	if pose == "sit":
		# Seated: the hips go onto the cushion, whatever the clip's own offset.
		_model.position = Vector3(_sit_offset.x, SEAT_HEIGHT + _sit_offset.y - _sit_hips_y, _sit_offset.z)
		if not _seated_shown and not instant and _anim.has_animation("sit_down"):
			_sitting_down = _anim.get_animation("sit_down").length
		_seated_shown = true
		if _sitting_down > 0.0:
			_sitting_down -= delta
			want = "sit_down"
		else:
			want = "sit_talk" if _talk > 0.0 and _anim.has_animation("sit_talk") else "sit_idle"
	else:
		_seated_shown = false
		_sitting_down = 0.0
		_model.position = Vector3.ZERO
		_still = 0.0 if speed > 0.25 or _talk > 0.0 else _still + delta
		if speed > 0.25 or _stepping > 0.0:
			want = "walk"
		elif _talk > 0.0:
			want = _talk_clip_body
		elif look.has("work_clip") and _still > 0.4 and not _in_dialogue():
			want = str(look["work_clip"])
		else:
			want = _stand_idle
	if not _anim.has_animation(want):
		want = "idle"
	if want != _state:
		var fade: float = BLEND
		if want == "walk":
			fade = BLENDS["walk"]
		elif _state == "walk" or want == _stand_idle:
			fade = BLENDS["idle"]
		elif _talk > 0.0:
			fade = BLENDS["talk"]
		_anim.play(want, 0.0 if instant else fade)
		_state = want
		for p in _props:
			var shown: bool = (p["clips"] as Array).has(want)
			(p["node"] as Node3D).visible = shown
			_set_shape(str(p["grip"]), 1.0 if shown else 0.0)
	# Walk at the pace the NPC actually moves, so the feet don't slide; when
	# stepping round on the spot, short steps at about the pace of the turn.
	if want == "walk" and speed <= 0.25:
		_anim.speed_scale = clampf(0.55 + absf(_turn_rate) * 0.25, 0.6, 1.0)
	elif want == "walk":
		_anim.speed_scale = clampf(speed / _walk_speed, 0.6, 1.6)
	else:
		_anim.speed_scale = _life.tempo if _life != null else 1.0


## Watches how fast the NPC turns; a quick turn on the spot starts stepping,
## which runs on a moment after the turn so the last step finishes.
func _track_turning(delta: float) -> void:
	if delta <= 0.0 or not is_inside_tree():
		return
	var yaw := global_rotation.y
	var rate := angle_difference(_last_yaw, yaw) / delta
	_last_yaw = yaw
	_turn_rate = lerpf(_turn_rate, rate, clampf(delta * 12.0, 0.0, 1.0))
	# Not while he holds a prop that only his standing clip carries (the
	# king's goblet would vanish for the steps); he turns as before.
	var holding := false
	for p in _props:
		holding = holding or (p["node"] as Node3D).visible
	if pose == "stand" and speed <= 0.25 and not holding and absf(_turn_rate) > STEP_TURN_RATE:
		_stepping = 0.35
	else:
		_stepping = maxf(_stepping - delta, 0.0)


## Works whenever he isn't walking, turning or talking.
func _update_work(delta: float, instant := false) -> void:
	if _work == null:
		return
	var busy := speed <= 0.25 and _stepping <= 0.0 and _talk <= 0.0
	busy = busy and (pose == "sit") == (_work.task == "whittle")
	_work.time += delta
	_work.weight = 1.0 if busy and instant else move_toward(_work.weight, 1.0 if busy else 0.0, delta * 1.6)


func _follow_equipment() -> void:
	for holder in _equipment:
		holder.follow()


## How much Life moves him: full standing still, a little while talking or
## working, none while walking; seated he only breathes.
func _update_life(delta: float) -> void:
	if _life == null:
		return
	var shift := 0.0
	var sway := 0.0
	if pose == "sit":
		shift = 0.0
		sway = 0.3
	elif _state == "walk":
		shift = 0.0
		sway = 0.0
	elif _talk > 0.0:
		shift = 0.35
		sway = 0.4
	elif look.has("work_clip") and _state == str(look["work_clip"]):
		shift = 0.0
		sway = 0.2
	else:
		shift = 1.0
		sway = 1.0
	# At work the feet are planted and the hands are on the job.
	if _work != null:
		shift *= 1.0 - _work.weight
		sway *= 1.0 - _work.weight
	var k := clampf(delta * 1.5, 0.0, 1.0)
	_life.shift_weight = lerpf(_life.shift_weight, shift, k)
	_life.sway_weight = lerpf(_life.sway_weight, sway, k)
	_life.breath_weight = lerpf(_life.breath_weight, 0.4 if _state == "walk" else 1.0, k)
	_life.time += delta


## Props held in a hand, e.g. the king's goblet (see "hand_props").
func _build_props() -> void:
	for entry in look.get("hand_props", []):
		if typeof(entry) != TYPE_DICTIONARY or _skeleton.find_bone(str(entry.get("bone", ""))) < 0:
			continue
		var packed = load(str(entry.get("model", "")))
		if not (packed is PackedScene):
			continue
		var att := BoneAttachment3D.new()
		att.bone_name = str(entry["bone"])
		_skeleton.add_child(att)
		var prop: Node3D = packed.instantiate()
		var t: Array = entry.get("transform", [])
		if t.size() == 12:
			prop.transform = Transform3D(
				Vector3(t[0], t[1], t[2]), Vector3(t[3], t[4], t[5]),
				Vector3(t[6], t[7], t[8]), Vector3(t[9], t[10], t[11]))
		att.add_child(prop)
		_props.append({"node": prop, "clips": entry.get("clips", []), "grip": entry.get("grip", "")})


func _set_shape(shape: String, weight: float) -> void:
	if _face_mi == null or shape == "":
		return
	var i := _face_mi.find_blend_shape_by_name(shape)
	if i >= 0:
		_face_mi.set_blend_shape_value(i, weight)


func _update_head(delta: float) -> void:
	if _head_look == null:
		return
	var want := Vector2.ZERO
	var watching := false
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var talking_to_us := _in_dialogue() or _talk > 0.0
	if look_at_camera and cam != null:
		var local := to_local(cam.global_position)
		var flat := Vector2(local.x, local.z)
		# He notices you within a few steps, always while you talk with him.
		if flat.length() < (6.0 if talking_to_us else 4.0):
			var a := atan2(-local.x, -local.z)
			# Only look round as far as a neck can turn; behind him, look ahead.
			if absf(a) < 1.9:
				var eye := head.global_position.y + 0.08 if head != null else 1.65
				var up := atan2(cam.global_position.y - eye, maxf(flat.length(), 0.3))
				want = Vector2(clampf(a, -1.0, 1.0), clampf(up, -0.35, 0.3))
				watching = true
	# At work his eyes are on the job; he looks up when you come near, then
	# only now and then. The quartermaster has nothing better to look at.
	if _work != null and _work.weight > 0.5 and not talking_to_us and _work.task != "lean":
		_look_up -= delta
		_look_up_timer -= delta
		if watching and _look_up_timer <= 0.0:
			_look_up = _rng.randf_range(1.6, 2.6)
			_look_up_timer = _look_up + _rng.randf_range(7.0, 12.0)
		if not watching or _look_up <= 0.0:
			var eye := to_local(head.global_position) + Vector3(0, 0.08, 0) if head != null else Vector3(0, 1.6, 0)
			var to := _work.gaze_point - eye
			want = Vector2(atan2(-to.x, -to.z), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.75, 0.2))
			_glance = Vector2.ZERO
			_glance_timer = maxf(_glance_timer, 1.0)
			watching = true
	# Now and then he glances aside: often when nobody is near, rarely and
	# briefly in conversation, never on the first moment of a line.
	_glance_timer -= delta
	if _glance_hold > 0.0:
		_glance_hold -= delta
		if _glance_hold <= 0.0:
			_glance = Vector2.ZERO
	elif _glance_timer <= 0.0:
		if talking_to_us:
			_glance = Vector2(_rng.randf_range(-0.18, 0.18), _rng.randf_range(-0.12, 0.04))
			_glance_hold = _rng.randf_range(0.4, 0.9)
			_glance_timer = _rng.randf_range(4.0, 8.0)
		else:
			_glance = Vector2(_rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.2, 0.08))
			_glance_hold = _rng.randf_range(1.0, 2.6)
			_glance_timer = _rng.randf_range(2.5, 6.5)
	if watching and not talking_to_us and _glance != Vector2.ZERO:
		want = want * 0.4 + _glance
	elif watching:
		want += _glance
	else:
		want = _glance
	# While walking the eyes lead the way: keep the head mostly ahead.
	if _state == "walk" and _stepping <= 0.0:
		want *= 0.35
	# Tiny drift so the head is never frozen.
	var t := _life.time if _life != null else 0.0
	want += Vector2(sin(t * 0.7 + 1.3) * 0.025, sin(t * 0.53) * 0.018)
	# A damped spring: quick to start, eases in without overshoot.
	var stiffness := 30.0
	var damping := 2.0 * sqrt(stiffness)
	_gaze_vel += ((want - _gaze) * stiffness - _gaze_vel * damping) * delta
	_gaze += _gaze_vel * delta
	_head_look.yaw = _gaze.x
	_head_look.pitch = _gaze.y


## True while a conversation is running (looked up at run time, so the body
## also works in scenes without the Dialogue autoload).
func _in_dialogue() -> bool:
	var d = get_node_or_null("/root/Dialogue")
	return d != null and d.is_active()


## Curls the fingers of a hand that holds something into a fist, using the
## handClose_L / handClose_R blend shapes the build tool adds (Meshy's rig has
## no finger bones). A shield closes the left hand; "closed_hands" in the
## look lists others, e.g. ["handClose_R"] for a drawn sword.
func _close_hands() -> void:
	if _face_mi == null:
		return
	var shapes: Array = look.get("closed_hands", []).duplicate()
	shapes.append_array(WorkMotion.closed_hands(str(look.get("task", ""))))
	if str(look.get("shield", "")) != "" and not shapes.has("handClose_L"):
		shapes.append("handClose_L")
	for shape in shapes:
		var i := _face_mi.find_blend_shape_by_name(str(shape))
		if i >= 0:
			_face_mi.set_blend_shape_value(i, 1.0)


# --- Equipment (sword and shield) ---------------------------------------------------

## Builds the look's sword and shield with humanoid.gd's own builders, on
## holders that follow the hips and left forearm bones.
func _build_equipment() -> void:
	if not (look.has("sword") or look.has("shield")):
		return
	var hips := _skeleton.find_bone("Hips")
	var fore := _skeleton.find_bone("LeftForeArm")
	var hand := _skeleton.find_bone("LeftHand")
	if hips < 0 or fore < 0 or hand < 0:
		return
	var maker = HumanoidScript.new()
	maker.look = look
	# humanoid.gd's frame is this node's: -Z forward, the left hand on -X.
	var hips_holder := _Prop.new(self, _skeleton, hips, Basis())
	maker.pelvis = hips_holder.node
	if look.has("sword"):
		var belt = look.get("sword_belt", [0.02, 0.17])
		maker._build_sword(float(belt[0]), float(belt[1]))
	maker.free()
	_equipment = [hips_holder]
	var design := str(look.get("shield", ""))
	if design == "":
		return
	# The shield is gripped: it rides on the forearm bone (the hand bone's own
	# twist differs from clip to clip), in a frame where the forearm points
	# straight down (in the A-pose rest that frame is turned onto the
	# forearm). Its centre is over the fist, past the wrist, and pushed out
	# along its face so the closed hand is hidden behind it. "shield_grip":
	# [down past the wrist, out in front of the fist], metres.
	var elbow := _Prop.bone_rest(self, _skeleton, fore).origin
	var wrist := _Prop.bone_rest(self, _skeleton, hand).origin
	var along := (wrist - elbow).normalized()
	var fore_holder := _Prop.new(self, _skeleton, fore, Basis(Quaternion(Vector3.DOWN, along)))
	var grip = look.get("shield_grip", [0.06, 0.08])
	# Face out to his left and forward, as humanoid.gd carries it.
	var face := Vector3(-0.72, 0.0, -0.69).normalized()
	var down := elbow.distance_to(wrist) + float(grip[0])
	var centre := Vector3(0.0, -down, 0.0) + face * float(grip[1])
	# Carried shields are darker and duller than the display ones in the hall.
	H.shield(fore_holder.node, centre, face, design, 0.66, Color(0.5, 0.46, 0.43))
	_equipment.append(fore_holder)


## A node that rides on one bone. Positions are taken with the bone's scale
## removed, so a Meshy armature's 0.01 scale never shrinks the prop.
class _Prop:
	var node := Node3D.new()
	var _owner: Node3D
	var _skeleton: Skeleton3D
	var _bone := -1
	var _offset := Transform3D()

	func _init(owner: Node3D, skeleton: Skeleton3D, bone: int, rest_basis: Basis) -> void:
		_owner = owner
		_skeleton = skeleton
		_bone = bone
		owner.add_child(node)
		var rest := bone_rest(owner, skeleton, bone)
		_offset = rest.affine_inverse() * Transform3D(rest_basis, rest.origin)
		follow()

	func follow() -> void:
		node.transform = _in_owner(_owner, _skeleton, _skeleton.get_bone_global_pose(_bone)) * _offset

	static func bone_rest(owner: Node3D, skeleton: Skeleton3D, bone: int) -> Transform3D:
		return _in_owner(owner, skeleton, skeleton.get_bone_global_rest(bone))

	static func _in_owner(owner: Node3D, skeleton: Skeleton3D, bone_pose: Transform3D) -> Transform3D:
		var t := bone_pose
		var n: Node = skeleton
		while n != null and n != owner:
			if n is Node3D:
				t = (n as Node3D).transform * t
			n = n.get_parent()
		return Transform3D(t.basis.orthonormalized(), t.origin)


# --- Face (same clip format as humanoid.gd) ---------------------------------------

func _play_face_clips(delta: float) -> void:
	var target: Array
	if _talk > 0.0 and _face_clips.has(_talk_clip):
		_talk_time += delta
		target = _sample_clip(_face_clips[_talk_clip], _talk_time)
	else:
		_talk_time = 0.0
		_idle_time += delta
		if _face_clips.has("Idle_Blink"):
			target = _sample_clip(_face_clips["Idle_Blink"], _idle_time)
	if _face_weights.size() != _face_shapes.size():
		_face_weights.resize(_face_shapes.size())
		_face_weights.fill(0.0)
	var k := clampf(delta / 0.12, 0.0, 1.0)
	for i in _face_shapes.size():
		var want: float = target[i] if i < target.size() else 0.0
		if str(_face_shapes[i]) == "eyeBlink":
			_face_weights[i] = maxf(want, lerpf(float(_face_weights[i]), want, k))
		else:
			_face_weights[i] = lerpf(float(_face_weights[i]), want, k)
		var bi := _face_mi.find_blend_shape_by_name(str(_face_shapes[i]))
		if bi >= 0:
			_face_mi.set_blend_shape_value(bi, float(_face_weights[i]))


func _sample_clip(clip: Dictionary, t: float) -> Array:
	var times: Array = clip["times"]
	var weights: Array = clip["weights"]
	if times.is_empty():
		return []
	var length: float = times[times.size() - 1]
	if length > 0.0:
		t = fmod(t, length)
	var i := times.bsearch(t)
	if i <= 0:
		return weights[0]
	if i >= times.size():
		return weights[weights.size() - 1]
	var f := (t - float(times[i - 1])) / maxf(float(times[i]) - float(times[i - 1]), 0.0001)
	var a: Array = weights[i - 1]
	var b: Array = weights[i]
	var out: Array = []
	for j in a.size():
		out.append(lerpf(float(a[j]), float(b[j]), f))
	return out


static func _read_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var data = JSON.parse_string(f.get_as_text())
	return data if typeof(data) == TYPE_DICTIONARY else {}


## Turns the neck and head toward a yaw (radians, + = to his left) after the
## AnimationPlayer has posed the skeleton, so looking works during any clip.
class HeadLook extends SkeletonModifier3D:
	var yaw := 0.0
	var pitch := 0.0

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null or (absf(yaw) < 0.001 and absf(pitch) < 0.001):
			return
		var up := (sk.global_basis.inverse() * Vector3.UP).normalized()
		# His right (the game's characters face -Z, +X is their right).
		var owner_node := sk.get_parent()
		while owner_node != null and not owner_node.has_method("speak"):
			owner_node = owner_node.get_parent()
		var right_g: Vector3 = (owner_node as Node3D).global_basis.x if owner_node is Node3D else Vector3.RIGHT
		var right := (sk.global_basis.inverse() * right_g).normalized()
		for pair in [["Spine02", 0.12], ["neck", 0.36], ["Head", 0.52]]:
			var bone: int = sk.find_bone(str(pair[0]))
			if bone < 0:
				continue
			var parent: int = sk.get_bone_parent(bone)
			var pg: Transform3D = sk.get_bone_global_pose(parent) if parent >= 0 else Transform3D()
			var bg: Transform3D = sk.get_bone_global_pose(bone)
			var w: float = pair[1]
			# A positive turn about his right tips the face up; + pitch = up.
			var turn := Basis(up, yaw * w) * Basis(right, pitch * w)
			var turned := Transform3D(turn * bg.basis, bg.origin)
			var local := pg.affine_inverse() * turned
			sk.set_bone_pose_rotation(bone, local.basis.get_rotation_quaternion())


## Small life on top of any clip: breathing, weight shifting from foot to foot
## with the feet kept planted (two-bone leg IK), and a little arm sway.
## Weights are set by the body each frame; time runs in the body's _process.
class Life extends SkeletonModifier3D:
	var time := 0.0
	var shift_weight := 1.0
	var sway_weight := 1.0
	var breath_weight := 1.0
	## Playback speed for idle and talk clips, a touch different for each NPC.
	var tempo := 1.0
	var _body: Node3D
	var _breath_period := 4.2
	var _shift_periods := Vector2(7.5, 3.1)
	var _phase := Vector4.ZERO
	var _shift_size := 0.025

	func setup(rng: RandomNumberGenerator, body: Node3D) -> void:
		_body = body
		_breath_period = rng.randf_range(3.7, 4.8)
		_shift_periods = Vector2(rng.randf_range(6.5, 9.5), rng.randf_range(2.6, 3.8))
		_phase = Vector4(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		_shift_size = rng.randf_range(0.02, 0.03)
		tempo = rng.randf_range(0.93, 1.06)

	func _bone(sk: Skeleton3D, n: String) -> int:
		return sk.find_bone(n)

	## Turns one bone by `rot` (skeleton space) about its own origin.
	func _turn(sk: Skeleton3D, bone: int, rot: Basis) -> void:
		if bone < 0:
			return
		var parent := sk.get_bone_parent(bone)
		var pg: Transform3D = sk.get_bone_global_pose(parent) if parent >= 0 else Transform3D()
		var bg := sk.get_bone_global_pose(bone)
		var local := pg.affine_inverse() * Transform3D(rot * bg.basis, bg.origin)
		sk.set_bone_pose_rotation(bone, local.basis.get_rotation_quaternion())

	## Sets one bone's global basis (skeleton space), keeping its position.
	func _set_global_basis(sk: Skeleton3D, bone: int, b: Basis) -> void:
		var parent := sk.get_bone_parent(bone)
		var pg: Transform3D = sk.get_bone_global_pose(parent) if parent >= 0 else Transform3D()
		var bg := sk.get_bone_global_pose(bone)
		var local := pg.affine_inverse() * Transform3D(b, bg.origin)
		sk.set_bone_pose_rotation(bone, local.basis.get_rotation_quaternion())

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null or _body == null:
			return
		var gb := sk.global_basis
		var m_per_unit := gb.get_scale().x
		if m_per_unit <= 0.0:
			return
		var inv := gb.inverse()
		var up := (inv * Vector3.UP).normalized()
		var right := (inv * _body.global_basis.x).normalized()
		var fwd := (inv * -_body.global_basis.z).normalized()
		var t := time

		# Remember the feet as the clip placed them, before anything moves.
		var legs: Array = []
		for side in ["Left", "Right"]:
			var hip := _bone(sk, side + "UpLeg")
			var knee := _bone(sk, side + "Leg")
			var foot := _bone(sk, side + "Foot")
			if hip >= 0 and knee >= 0 and foot >= 0:
				legs.append([hip, knee, foot, sk.get_bone_global_pose(foot)])

		# Weight shift: the hips drift toward the standing leg and sink a
		# little; the pelvis drops on the free side; the chest leans back the
		# other way so the head stays over the feet.
		var s := 0.62 * sin(TAU * t / _shift_periods.x + _phase.x) + 0.38 * sin(TAU * t / _shift_periods.y + _phase.y)
		s *= shift_weight
		var hips := _bone(sk, "Hips")
		if hips >= 0 and absf(s) > 0.0005:
			var off := right * (s * _shift_size) - up * (absf(s) * 0.006)
			var parent := sk.get_bone_parent(hips)
			var pinv: Basis = sk.get_bone_global_pose(parent).basis.inverse() if parent >= 0 else Basis()
			sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + pinv * (off / m_per_unit))
			_turn(sk, hips, Basis(fwd, -s * deg_to_rad(3.0)))
			_turn(sk, _bone(sk, "Spine"), Basis(fwd, s * deg_to_rad(1.8)))
			_turn(sk, _bone(sk, "Spine01"), Basis(fwd, s * deg_to_rad(1.4)))

		# Breathing: chest rises, shoulders lift a touch.
		var b := sin(TAU * t / _breath_period + _phase.z) * breath_weight
		_turn(sk, _bone(sk, "Spine01"), Basis(right, -b * deg_to_rad(0.9)))
		_turn(sk, _bone(sk, "Spine02"), Basis(right, -b * deg_to_rad(0.7)))
		for side in ["Left", "Right"]:
			var sh := _bone(sk, side + "Shoulder")
			var sgn := 1.0 if side == "Left" else -1.0
			_turn(sk, sh, Basis(fwd, sgn * b * deg_to_rad(0.8)))

		# Arms hang and swing a little with the body.
		if sway_weight > 0.01:
			for side in ["Left", "Right"]:
				var sgn := 1.0 if side == "Left" else -1.0
				var a := sin(TAU * t / (_shift_periods.y * 1.3) + _phase.w + sgn) * sway_weight
				_turn(sk, _bone(sk, side + "Arm"), Basis(right, a * deg_to_rad(1.6)) * Basis(fwd, sgn * s * deg_to_rad(1.2)))
				_turn(sk, _bone(sk, side + "ForeArm"), Basis(right, a * deg_to_rad(1.2)))

		# Keep the feet where the clip put them.
		if absf(s) > 0.0005:
			for leg in legs:
				_plant(sk, leg[0], leg[1], leg[2], leg[3], right)

	## Two-bone IK: bends the knee and swings the thigh so the ankle returns to
	## `target` (its global pose before Life moved the hips), foot unchanged.
	func _plant(sk: Skeleton3D, hip: int, knee: int, foot: int, target: Transform3D, right: Vector3) -> void:
		var H := sk.get_bone_global_pose(hip).origin
		var K := sk.get_bone_global_pose(knee).origin
		var A := sk.get_bone_global_pose(foot).origin
		var T := target.origin
		var a := H.distance_to(K)
		var c := K.distance_to(A)
		if a < 1e-4 or c < 1e-4:
			return
		var d := clampf(H.distance_to(T), absf(a - c) + 1e-4, a + c - 1e-4)
		# Knee: set the inner angle so hip-to-ankle is d.
		var want := acos(clampf((a * a + c * c - d * d) / (2.0 * a * c), -1.0, 1.0))
		var now := (H - K).angle_to(A - K)
		var axis := (H - K).cross(A - K)
		if axis.length() < 1e-6:
			axis = right
		axis = axis.normalized()
		var kb := sk.get_bone_global_pose(knee).basis
		# Turn the shin whichever way brings the inner angle to `want`.
		var turn := want - now
		var shin := A - K
		if absf((H - K).angle_to(Basis(axis, turn) * shin) - want) > absf((H - K).angle_to(Basis(axis, -turn) * shin) - want):
			turn = -turn
		_set_global_basis(sk, knee, Basis(axis, turn) * kb)
		# Thigh: swing so the ankle lands on the target.
		A = sk.get_bone_global_pose(foot).origin
		var u := (A - H).normalized()
		var v := (T - H).normalized()
		var cr := u.cross(v)
		if cr.length() > 1e-7:
			var hb := sk.get_bone_global_pose(hip).basis
			_set_global_basis(sk, hip, Basis(cr.normalized(), u.angle_to(v)) * hb)
		# Foot keeps its original orientation.
		_set_global_basis(sk, foot, target.basis)
