extends Node3D
## A character from a skinned, animated model (Meshy rig + clips, built by
## tools/build_skinned_character.py). Drop-in for humanoid.gd: npc.gd only
## uses build(), pose, speed, speak(), head and look_at_camera.
##
## Body: the model's AnimationPlayer, cross-fading between
##   idle / walk (by real ground speed) / talk_1..3 while a line is on screen,
##   and, seated, sit_idle / sit_talk (sit_down when he sits during play).
## Head: turns toward the camera on top of the animation (HeadLook below).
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

const HumanoidScript := preload("res://scripts/characters/humanoid.gd")
const SEAT_HEIGHT := 0.6  # top of the throne's cushion, as in humanoid.gd
const BLEND := 0.35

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
		_head_look = HeadLook.new()
		_head_look.name = "HeadLook"
		_skeleton.add_child(_head_look)

	var face := _read_json(path.get_basename() + ".face.json")
	_face_shapes = face.get("shapes", [])
	_face_clips = face.get("clips", {})
	_update_body(0.0, true)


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
	_update_body(delta, false)
	_update_head(delta)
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
		if speed > 0.25:
			want = "walk"
		elif _talk > 0.0:
			want = _talk_clip_body
		else:
			want = _stand_idle
	if not _anim.has_animation(want):
		want = "idle"
	if want != _state:
		_anim.play(want, 0.0 if instant else BLEND)
		_state = want
		for p in _props:
			var shown: bool = (p["clips"] as Array).has(want)
			(p["node"] as Node3D).visible = shown
			_set_shape(str(p["grip"]), 1.0 if shown else 0.0)
	# Walk at the pace the NPC actually moves, so the feet don't slide.
	_anim.speed_scale = clampf(speed / _walk_speed, 0.6, 1.6) if want == "walk" else 1.0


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
	var yaw := 0.0
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if look_at_camera and cam != null:
		var local := to_local(cam.global_position)
		var flat := Vector2(local.x, local.z)
		if flat.length() < 6.0:
			var a := atan2(-local.x, -local.z)
			# Only look round as far as a neck can turn; behind him, look ahead.
			if absf(a) < 1.9:
				yaw = clampf(a, -1.0, 1.0)
	_head_look.yaw = lerpf(_head_look.yaw, yaw, clampf(delta * 3.0, 0.0, 1.0))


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

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null or absf(yaw) < 0.001:
			return
		var up := (sk.global_basis.inverse() * Vector3.UP).normalized()
		for pair in [["neck", 0.4], ["Head", 0.6]]:
			var bone: int = sk.find_bone(str(pair[0]))
			if bone < 0:
				continue
			var parent: int = sk.get_bone_parent(bone)
			var pg: Transform3D = sk.get_bone_global_pose(parent) if parent >= 0 else Transform3D()
			var bg: Transform3D = sk.get_bone_global_pose(bone)
			var turned := Transform3D(Basis(up, yaw * float(pair[1])) * bg.basis, bg.origin)
			var local := pg.affine_inverse() * turned
			sk.set_bone_pose_rotation(bone, local.basis.get_rotation_quaternion())
