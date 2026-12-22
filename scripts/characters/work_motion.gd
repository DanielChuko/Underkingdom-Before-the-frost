extends SkeletonModifier3D
## Work a skinned (Meshy) character does with his hands, posed in code on top
## of whatever clip is playing. Meshy's library has no clip for hammering at
## an anvil, sharpening an arrow or leaning on a counter, so the body is bent
## and the arms and legs are solved with two-bone IK to reach real points: the
## iron on the anvil, the arrow's shaft, the counter top, the floor.
##
## Used by skinned_character.gd for looks with a "task" (data/characters.json):
##   "hammer"   the smith: blows on a glowing bar he holds with tongs, then a
##              pause to turn it. Emits `struck` when a blow lands.
##   "whittle"  the fletcher, seated: knife strokes along an arrow, then he
##              lifts it to look down the shaft.
##   "lean"     the quartermaster: forearms on the counter, now and then
##              wiping it with a rag.
## "task_points" in the look moves the points for a different workplace
## (names and defaults in POINTS).
##
## Two of these run on each skeleton: stage BODY (hips, back, legs) before the
## head turns to look, stage HANDS (arms, tools) after it, so the hands stay on
## the work whatever the head does. The HANDS one has `lead` set to the first.
##
## All points are in the character's own frame, in metres: feet at y = 0,
## -Z forward, +X to his right.

signal struck

enum Stage { BODY, HANDS }

const M := preload("res://scripts/characters/mesh_lib.gd")
const S := preload("res://scripts/world/surfaces.gd")

const POINTS := {
	"hammer": {
		"strike": Vector3(0.02, 1.03, -0.69),  # where the hammer meets the bar
		"tongs": Vector3(-0.37, 1.1, -0.35),   # the fist on the tongs
	},
	"whittle": {
		"hold": Vector3(-0.1, 0.87, -0.32),    # the fist on the arrow
		"floor": 0.06,                         # the floor above the NPC's origin
	},
	"lean": {
		"counter": 0.905,                      # counter top
		"elbow": Vector3(0.28, 0.0, -0.36),    # right elbow on it (left mirrored)
	},
}

## One round of the smith's work: BLOWS blows, then a pause to turn the bar.
const BLOW := 1.2
const BLOWS := 5
const TURN_PAUSE := 2.4
## The moment in a blow (0..1) when the hammer lands.
const LAND := 0.66
## One round of the fletcher's work: strokes, then a look down the shaft.
const STROKE := 1.15
const STROKES := 7
const LOOK_PAUSE := 3.6
## The quartermaster rests, then wipes the counter for a while.
const REST := 9.0
const WIPE := 4.5

var stage := Stage.BODY
var lead  # the BODY modifier, for the HANDS one
var task := ""
var time := 0.0
## 0 = the clip alone, 1 = fully at work; eased by the character script.
var weight := 0.0
## Where his eyes rest while he works (character frame).
var gaze_point := Vector3(0, 1.0, -0.7)

var _body: Node3D
var _points: Dictionary = {}
var _to_body := Transform3D()
var _last_blow := -1
## Fist centre in the hand bone's frame, metres: [left, right].
var _grips: Array = [Vector3(0.034, 0.1, 0.0), Vector3(-0.022, 0.1, 0.0)]
var _tools: Array = [null, null]


func setup(body: Node3D, look: Dictionary, in_stage: Stage, in_lead = null) -> void:
	_body = body
	stage = in_stage
	lead = in_lead
	task = str(look.get("task", ""))
	_points = POINTS.get(task, {}).duplicate()
	var custom: Dictionary = look.get("task_points", {})
	for key in custom:
		var v = custom[key]
		_points[key] = Vector3(v[0], v[1], v[2]) if typeof(v) == TYPE_ARRAY else float(v)
	var grips: Array = look.get("grips", [])
	for i in mini(grips.size(), 2):
		_grips[i] = Vector3(grips[i][0], grips[i][1], grips[i][2])
	if stage == Stage.HANDS:
		_build_tools()


## The hands that hold something (their fist shapes are closed by the body).
static func closed_hands(for_task: String) -> Array:
	return ["handClose_L", "handClose_R"] if for_task in ["hammer", "whittle"] else []


func _process_modification() -> void:
	var sk := get_skeleton()
	var w: float = lead.weight if lead != null else weight
	for tool in _tools:
		if tool != null:
			tool.visible = w > 0.5
	if sk == null or _body == null or w < 0.001:
		return
	_to_body = _body.global_transform.affine_inverse() * sk.global_transform
	if stage == Stage.BODY:
		_pose_body(sk, w)
	else:
		time = lead.time
		_pose_hands(sk, w)


# --- Body: hips, back, legs --------------------------------------------------------

func _pose_body(sk: Skeleton3D, w: float) -> void:
	var feet: Array = []
	for side in ["Left", "Right"]:
		feet.append(_pose_of(sk, side + "Foot"))
	match task:
		"hammer":
			var h := _hammer_state()
			var lift: float = h["lift"]
			gaze_point = _points["strike"]
			# Bent over the anvil; he rises a little with the hammer and
			# drops his weight into the blow.
			# His front foot stays clear of the stump under the anvil.
			(feet[0] as Transform3D).origin.z += 0.06 * w
			_straighten(sk, 0.65 * w)
			_move_hips(sk, Vector3(0, -0.035 + lift * 0.02 - h["jolt"] * 0.012, 0.02) * w)
			_bend(sk, (0.3 - lift * 0.12 + h["jolt"] * 0.05) * w, -lift * 0.2 * w, 0.0)
		"whittle":
			var a := _whittle_state()
			gaze_point = _arrow_point(a, 0.2)
			_straighten(sk, 0.6 * w)
			_bend(sk, lerpf(0.26, 0.12, a["look"]) * w, 0.0, 0.03 * w)
			# Both feet flat on the floor, one drawn back a little.
			var floor_y: float = _points["floor"]
			for i in 2:
				var sx := -1.0 if i == 0 else 1.0
				var name_: String = ["LeftFoot", "RightFoot"][i]
				var rest := _to_body * sk.get_bone_global_rest(sk.find_bone(name_))
				var b := Basis(Vector3.UP, -sx * 0.18) * rest.basis.orthonormalized()
				var spot := Vector3(sx * 0.17, rest.origin.y - _to_body.origin.y + floor_y, -0.36 if i == 0 else -0.29)
				feet[i] = (feet[i] as Transform3D).interpolate_with(Transform3D(b, spot), w)
				var toe := sk.find_bone(["LeftToeBase", "RightToeBase"][i])
				if toe >= 0:
					sk.set_bone_pose_rotation(toe, sk.get_bone_pose_rotation(toe).slerp(sk.get_bone_rest(toe).basis.get_rotation_quaternion(), w))
		"lean":
			gaze_point = Vector3(0, 1.45, -2.0)
			var wipe := _wipe_amount()
			var drift := sin(time * 0.45) * 0.012
			_straighten(sk, w)
			_move_hips(sk, Vector3(drift, -0.07, -0.02) * w)
			_bend(sk, (0.92 + wipe * 0.05) * w, -wipe * 0.06 * w, drift * 1.5 * w)
	for i in 2:
		var side: String = ["Left", "Right"][i]
		var foot: Transform3D = feet[i]
		var hip := _pose_of(sk, side + "UpLeg").origin
		var knee_to := _pose_of(sk, side + "Leg").origin
		if task == "whittle":
			# Knees forward and a little apart, over the feet.
			knee_to = (hip + foot.origin) * 0.5 + Vector3((-0.12 if i == 0 else 0.12), 0.4, -0.5)
		_solve_limb(sk, side + "UpLeg", side + "Leg", side + "Foot", foot, knee_to, 0.0)


## Takes the clip's own twist out of the hips, back and shoulders (Meshy's
## standing idle is turned half away): 0 = as the clip, 1 = square to the front.
func _straighten(sk: Skeleton3D, amount: float) -> void:
	var hips := sk.find_bone("Hips")
	if hips >= 0:
		var level := (_to_body * sk.get_bone_global_rest(hips)).basis.orthonormalized()
		_aim(sk, "Hips", _pose_of(sk, "Hips").basis.slerp(level, amount))
	for bone in ["Spine", "Spine01", "Spine02", "LeftShoulder", "RightShoulder"]:
		var i := sk.find_bone(bone)
		if i >= 0:
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(sk.get_bone_rest(i).basis.get_rotation_quaternion(), amount))


## Bends the back forward by `pitch` (radians) from the hips to the chest,
## and holds the head up again so he doesn't stare at the ground.
func _bend(sk: Skeleton3D, pitch: float, yaw: float, roll: float) -> void:
	# Leaning on a counter he folds at the hips; at work the back does more.
	var shares := [0.55, 0.2, 0.15, 0.1] if task == "lean" else [0.28, 0.27, 0.25, 0.2]
	var bones := ["Hips", "Spine", "Spine01", "Spine02"]
	for i in 4:
		var bone_name: String = bones[i]
		var k: float = shares[i]
		# No turn at the hips when seated or planted: only the back twists.
		var y := 0.0 if i == 0 else yaw * k / (1.0 - float(shares[0]))
		_turn(sk, bone_name, Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, -pitch * k) * Basis(Vector3.BACK, roll * k))
	# Upright and facing ahead, whatever the clip's own tilt; HeadLook then
	# turns it to exactly what he looks at.
	for pair in [["neck", 0.5], ["Head", 1.0]]:
		var bone := sk.find_bone(pair[0])
		if bone < 0:
			continue
		var level := (_to_body * sk.get_bone_global_rest(bone)).basis.orthonormalized()
		var now := _pose_of(sk, pair[0]).basis
		_aim(sk, pair[0], now.slerp(level, float(pair[1]) * weight))


func _move_hips(sk: Skeleton3D, offset: Vector3) -> void:
	var hips := sk.find_bone("Hips")
	if hips < 0:
		return
	var parent := sk.get_bone_parent(hips)
	var frame := _to_body * (sk.get_bone_global_pose(parent) if parent >= 0 else Transform3D())
	sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + frame.basis.inverse() * offset)


# --- Hands -------------------------------------------------------------------------

func _pose_hands(sk: Skeleton3D, w: float) -> void:
	match task:
		"hammer":
			_hands_hammer(sk, w)
		"whittle":
			_hands_whittle(sk, w)
		"lean":
			_hands_lean(sk, w)


## Where the smith is in his round: "lift" 0 on the bar .. 1 raised, "jolt" =
## the knock just after a blow, "turn" 0..1..0 while he turns the bar, "blow"
## counts blows (for the sparks).
func _hammer_state() -> Dictionary:
	var round_length := BLOW * BLOWS + TURN_PAUSE
	var t := fmod(time, round_length)
	var round_ := int(time / round_length)
	if t >= BLOW * BLOWS:
		var u := (t - BLOW * BLOWS) / TURN_PAUSE
		return {"lift": 0.12 * sin(PI * u), "jolt": 0.0, "turn": sin(PI * u), "roll": smoothstep(0.25, 0.75, u), "blow": -1}
	var n := int(t / BLOW)
	var p := t / BLOW - n
	# The last blow of a round is a light tap.
	var height := 0.55 if n == BLOWS - 1 else 1.0
	var lift := 0.0
	if p < 0.5:
		lift = smoothstep(0.0, 0.5, p)
	elif p < LAND:
		lift = 1.0 - pow((p - 0.5) / (LAND - 0.5), 2.2)
	else:
		# The hammer bounces off the iron, then rests on it.
		lift = 0.09 * sin(PI * clampf((p - LAND) / 0.16, 0.0, 1.0))
	var jolt := maxf(0.0, 1.0 - absf(p - LAND - 0.03) / 0.07)
	return {"lift": lift * height, "jolt": jolt, "turn": 0.0, "roll": 0.0, "blow": round_ * BLOWS + n if p >= LAND else -1}


func _hands_hammer(sk: Skeleton3D, w: float) -> void:
	var h := _hammer_state()
	var strike: Vector3 = _points["strike"]
	var lift: float = h["lift"]
	if h["blow"] >= 0 and h["blow"] != _last_blow:
		_last_blow = h["blow"]
		if w > 0.9:
			struck.emit()
	# The hammer: on the bar the handle lies level, pointing at the work; the
	# fist rises beside his head with the hammer tipped back over it.
	var low_axis := Vector3(-0.42, 0.02, -0.9).normalized()
	var high_axis := Vector3(-0.2, 0.88, 0.38).normalized()
	var head_top := strike + Vector3(0, 0.012 + HAMMER_FACE, 0)
	var low := head_top - low_axis * HAMMER_REACH
	var high := Vector3(0.33, 1.53, -0.24)
	var grip := low.lerp(high, lift) + Vector3(0.05, 0, 0.02) * sin(PI * clampf(lift, 0.0, 1.0))
	var axis := low_axis.slerp(high_axis, lift)
	# While he turns the bar the hammer rests aside on the anvil.
	grip += Vector3(0.06, 0.0, 0.03) * h["turn"]
	_hold(sk, 1, grip, axis, Vector3(0.55, 0.75, 0.1), w, 0.0)
	# The tongs: from his left fist to the bar on the anvil.
	var tongs: Vector3 = _points["tongs"] + Vector3(0, 0.035, 0.02) * h["turn"]
	var tongs_axis: Vector3 = (strike + Vector3(0, 0.035, 0) * h["turn"] - tongs).normalized()
	_hold(sk, 0, tongs, tongs_axis, Vector3(-0.6, 0.8, 0.1), w, h["roll"] * PI)


## Where the fletcher is: "stroke" 0..1 along the shaft, "press" = knife on
## the wood, "look" = lifting the arrow to sight down it.
func _whittle_state() -> Dictionary:
	var round_length := STROKE * STROKES + LOOK_PAUSE
	var t := fmod(time, round_length)
	if t >= STROKE * STROKES:
		var u := (t - STROKE * STROKES) / LOOK_PAUSE
		return {"stroke": 0.0, "press": 0.0, "look": smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.78, 1.0, u)), "roll": u}
	var p := fmod(t / STROKE, 1.0)
	if p < 0.55:
		return {"stroke": smoothstep(0.0, 0.55, p), "press": 1.0, "look": 0.0, "roll": 0.0}
	var back := smoothstep(0.55, 1.0, p)
	return {"stroke": 1.0 - back, "press": 1.0 - sin(PI * back), "look": 0.0, "roll": 0.0}


func _arrow_axis(a: Dictionary) -> Vector3:
	return Vector3(0.62, 0.06, -0.78).slerp(Vector3(0.3, 0.12, -0.95).normalized(), a["look"]).normalized()


func _arrow_point(a: Dictionary, along: float) -> Vector3:
	var hold: Vector3 = _points["hold"]
	return hold.lerp(hold + Vector3(0.03, 0.24, 0.0), a["look"]) + _arrow_axis(a) * along


func _hands_whittle(sk: Skeleton3D, w: float) -> void:
	var a := _whittle_state()
	var axis := _arrow_axis(a)
	_hold(sk, 0, _arrow_point(a, 0.0), axis, Vector3(-0.5, 0.5, 0.2), w, a["roll"] * TAU)
	# The knife lies across the shaft and is pushed away from him to the point.
	var blade := Vector3(-0.8, 0.12, -0.58).normalized()
	var on_wood := _arrow_point(a, lerpf(0.17, 0.33, a["stroke"])) + Vector3(0, 0.012 + 0.03 * (1.0 - a["press"]), 0)
	var fist := on_wood - blade * 0.11
	var aside := Vector3(0.17, 0.8, -0.3)
	_hold(sk, 1, fist.lerp(aside, a["look"]), blade.slerp(Vector3(-0.45, 0.25, -0.86).normalized(), a["look"]), Vector3(0.5, 0.5, 0.2), w, 0.0)


## 0 while the quartermaster rests, 1 while he wipes the counter.
func _wipe_amount() -> float:
	var t := fmod(time, REST + WIPE) - REST
	return smoothstep(0.0, 0.6, t) * (1.0 - smoothstep(WIPE - 0.7, WIPE, t)) if t > 0.0 else 0.0


func _hands_lean(sk: Skeleton3D, w: float) -> void:
	var top: float = _points["counter"]
	var elbow: Vector3 = _points["elbow"]
	var wipe := _wipe_amount()
	for i in 2:
		var sx := -1.0 if i == 0 else 1.0
		var side: String = ["Left", "Right"][i]
		var fore := _length(sk, side + "ForeArm", side + "Hand")
		var e := Vector3(elbow.x * sx, top + 0.05, elbow.z)
		var dir := Vector3(0.72, 0.0, -0.7) if i == 0 else Vector3(-0.38, 0.0, -0.92)
		var wrist := e + dir.normalized() * fore
		wrist.y = top + 0.042
		if i == 1:
			# Small circles with the rag, the forearm sliding over the wood.
			var a := time * 5.2
			wrist += Vector3(cos(a) * 0.075 + 0.05, 0.012, sin(a) * 0.045) * wipe
			dir = (dir + Vector3(cos(a) * 0.12, 0, 0) * wipe).normalized()
		# Palm down, fingers along the counter.
		var y := dir.normalized()
		var x := Vector3.DOWN if i == 0 else Vector3.UP
		var b := Basis(x, y, x.cross(y)).orthonormalized()
		var now := _pose_of(sk, side + "Hand")
		var goal := now.interpolate_with(Transform3D(b, wrist), w)
		_solve_limb(sk, side + "Arm", side + "ForeArm", side + "Hand", goal, e + Vector3(sx * 0.03, 0, 0), 0.5)
		_place_tool(i, goal)


## Puts fist `i` (0 left, 1 right) round a tool: the fist's centre at `grip`,
## the tool running along `axis` out of the thumb side. `elbow_dir` = which way
## the elbow points (outward, down is +y here, back). `roll` turns the tool in
## the hand.
func _hold(sk: Skeleton3D, i: int, grip: Vector3, axis: Vector3, elbow_dir: Vector3, w: float, roll: float) -> void:
	var side: String = ["Left", "Right"][i]
	var shoulder := _pose_of(sk, side + "Arm").origin
	var now := _pose_of(sk, side + "Hand")
	var pole := (shoulder + grip) * 0.5 + Vector3(elbow_dir.x, -elbow_dir.y, elbow_dir.z)
	var along := (grip - pole).normalized()
	var goal := now
	# The hand follows the forearm as far as the tool allows; two rounds settle it.
	for n in 3:
		var y := (along - axis * along.dot(axis)).normalized()
		# The tool sits across the palm at a slant, as a hammer does.
		var ly := (Vector3.UP - TOOL_AXIS * TOOL_AXIS.y).normalized()
		var local := Basis(ly.cross(TOOL_AXIS), ly, TOOL_AXIS)
		var world := Basis(y.cross(axis), y, axis)
		var b := (world * local.inverse()).orthonormalized()
		goal = Transform3D(b, grip - b * _grips[i])
		var elbow := _elbow(shoulder, goal.origin, pole, _length(sk, side + "Arm", side + "ForeArm"), _length(sk, side + "ForeArm", side + "Hand"))
		along = (goal.origin - elbow).normalized()
	goal = now.interpolate_with(goal, w)
	_solve_limb(sk, side + "Arm", side + "ForeArm", side + "Hand", goal, pole, 0.5)
	_place_tool(i, _pose_of(sk, side + "Hand"), roll)


## Tool axis in the hand bone's frame: thumb side (+Z), slanted toward the
## fingertips (+Y).
const TOOL_AXIS := Vector3(0.0, 0.42, 0.907)


func _place_tool(i: int, hand: Transform3D, roll := 0.0) -> void:
	var tool: Node3D = _tools[i]
	if tool == null:
		return
	var b := hand.basis.orthonormalized()
	var axis := (b * TOOL_AXIS).normalized()
	# The tool's own frame: -Z along the axis, +Y as near up as it can be.
	var up := Vector3.UP if absf(axis.y) < 0.95 else Vector3.BACK
	if task == "hammer" and i == 1:
		up = -(b * Vector3.UP)
	if task == "lean":
		tool.transform = Transform3D(Basis(), hand.origin + b * Vector3(0, 0.1, 0) + Vector3(0, -0.03, 0))
		return
	tool.transform = Transform3D(Basis.looking_at(axis, up) * Basis(Vector3.BACK, roll), hand.origin + b * _grips[i])


# --- Two-bone IK -------------------------------------------------------------------

func _pose_of(sk: Skeleton3D, bone: String) -> Transform3D:
	var t := _to_body * sk.get_bone_global_pose(sk.find_bone(bone))
	return Transform3D(t.basis.orthonormalized(), t.origin)


func _length(sk: Skeleton3D, a: String, b: String) -> float:
	return _pose_of(sk, a).origin.distance_to(_pose_of(sk, b).origin)


## Gives one bone a direction in the character's frame.
func _aim(sk: Skeleton3D, bone: String, basis_in_body: Basis) -> void:
	var i := sk.find_bone(bone)
	var parent := sk.get_bone_parent(i)
	var frame := _to_body.basis * (sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis())
	sk.set_bone_pose_rotation(i, (frame.orthonormalized().inverse() * basis_in_body).get_rotation_quaternion())


func _turn(sk: Skeleton3D, bone: String, rot: Basis) -> void:
	if sk.find_bone(bone) >= 0:
		_aim(sk, bone, rot * _pose_of(sk, bone).basis)


## Where the middle joint goes, bent toward `pole`.
static func _elbow(root: Vector3, tip: Vector3, pole: Vector3, a: float, c: float) -> Vector3:
	var d := clampf(root.distance_to(tip), absf(a - c) + 0.001, (a + c) * 0.999)
	var dir := (tip - root).normalized()
	var x := (a * a - c * c + d * d) / (2.0 * d)
	var side := (pole - root) - dir * (pole - root).dot(dir)
	if side.length() < 0.0001:
		side = Vector3.DOWN
	return root + dir * x + side.normalized() * sqrt(maxf(a * a - x * x, 0.0))


## Bends a limb so its end lands on `goal` with that orientation. `twist` =
## how much of the end's turning the lower bone takes along (a forearm turns
## with the hand; a shin doesn't).
func _solve_limb(sk: Skeleton3D, upper: String, lower: String, end: String, goal: Transform3D, pole: Vector3, twist: float) -> void:
	var u := _pose_of(sk, upper)
	var l := _pose_of(sk, lower)
	var e := _pose_of(sk, end)
	var mid := _elbow(u.origin, goal.origin, pole, u.origin.distance_to(l.origin), l.origin.distance_to(e.origin))
	_aim(sk, upper, Basis(Quaternion((l.origin - u.origin).normalized(), (mid - u.origin).normalized())) * u.basis)
	l = _pose_of(sk, lower)
	e = _pose_of(sk, end)
	var axis := (goal.origin - l.origin).normalized()
	var lb := Basis(Quaternion((e.origin - l.origin).normalized(), axis)) * l.basis
	if twist > 0.0:
		var rest := sk.get_bone_rest(sk.find_bone(end)).basis.orthonormalized()
		var q := (goal.basis * (lb * rest).inverse()).get_rotation_quaternion()
		var angle := wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(axis), q.w), -PI, PI)
		lb = Basis(axis, angle * twist) * lb
	_aim(sk, lower, lb)
	_aim(sk, end, goal.basis)


# --- Tools -------------------------------------------------------------------------

## From the fist to the middle of the hammer's head, and half the head's height.
const HAMMER_REACH := 0.27
const HAMMER_FACE := 0.06


## The tools, along -Z from the fist (see _place_tool).
func _build_tools() -> void:
	match task:
		"hammer":
			_tools[1] = _tool("Hammer")
			var ash := _surface("wood_dark", Color(0.5, 0.36, 0.23), 0.75)
			var iron := _surface("rust_metal", Color(0.4, 0.39, 0.39), 0.45, 0.5)
			_rod(_tools[1], [[-0.08, 0.017, 0.013], [0.0, 0.015, 0.012], [0.2, 0.013, 0.011], [HAMMER_REACH + 0.035, 0.013, 0.011]], ash)
			_box(_tools[1], Vector3(0.048, HAMMER_FACE * 2.0 - 0.03, 0.048), Vector3(0, 0, -HAMMER_REACH), iron)
			for s in [-1.0, 1.0]:
				_box(_tools[1], Vector3(0.056, 0.016, 0.056), Vector3(0, s * (HAMMER_FACE - 0.008), -HAMMER_REACH), iron)
			# Tongs: two reins through the fist, a rivet, jaws on the bar.
			_tools[0] = _tool("Tongs")
			var black := _surface("rust_metal", Color(0.17, 0.165, 0.165), 0.6, 0.4)
			for s in [-1.0, 1.0]:
				_bar(_tools[0], Vector3(s * 0.016, 0, 0.12), Vector3(s * 0.011, 0, -0.02), 0.006, black)
				_bar(_tools[0], Vector3(s * 0.011, 0, -0.02), Vector3(-s * 0.004, 0, -0.26), 0.006, black)
				_bar(_tools[0], Vector3(-s * 0.004, 0, -0.26), Vector3(-s * 0.018, 0, -0.3), 0.007, black)
				_bar(_tools[0], Vector3(-s * 0.018, 0, -0.3), Vector3(-s * 0.013, 0, -0.37), 0.007, black)
			_box(_tools[0], Vector3(0.022, 0.03, 0.022), Vector3(0, 0, -0.255), black)
			# The bar: black where the tongs hold it, glowing where he works it.
			_box(_tools[0], Vector3(0.022, 0.02, 0.1), Vector3(0, 0, -0.37), black)
			for step in [[-0.44, 0.05, Color(0.6, 0.07, 0.02), 0.6], [-0.5, 0.075, Color(1.0, 0.25, 0.04), 1.1], [-0.565, 0.06, Color(1.0, 0.42, 0.1), 1.6]]:
				var hot := StandardMaterial3D.new()
				hot.albedo_color = step[2]
				hot.emission_enabled = true
				hot.emission = step[2]
				hot.emission_energy_multiplier = step[3]
				_box(_tools[0], Vector3(0.024, 0.021, step[1]), Vector3(0, 0, step[0]), hot)
			var glow := OmniLight3D.new()
			glow.light_color = Color(1.0, 0.5, 0.2)
			glow.light_energy = 0.7
			glow.omni_range = 1.3
			glow.position = Vector3(0, 0.12, -0.52)
			_tools[0].add_child(glow)
		"whittle":
			_tools[0] = _tool("Arrow")
			var shaft := _surface("wood_dark", Color(0.66, 0.52, 0.34), 0.65)
			var bare := _surface("wood_dark", Color(0.85, 0.74, 0.54), 0.7)
			_rod(_tools[0], [[-0.36, 0.0052, 0.0052], [0.2, 0.0052, 0.0052]], shaft)
			_rod(_tools[0], [[0.2, 0.0052, 0.0052], [0.33, 0.0046, 0.0046], [0.38, 0.0008, 0.0008]], bare)
			var goose := _surface("cloth", Color(0.84, 0.82, 0.77), 0.9)
			for a in 3:
				var vane := _vane_pivot(_tools[0], TAU * a / 3.0)
				_box(vane, Vector3(0.0016, 0.016, 0.1), Vector3(0, 0.012, 0.29), goose)
			_tools[1] = _tool("Knife")
			var steel := _surface("rust_metal", Color(0.6, 0.6, 0.62), 0.35, 0.6)
			_rod(_tools[1], [[-0.055, 0.012, 0.014], [0.045, 0.011, 0.012]], _surface("wood_dark", Color(0.26, 0.17, 0.1), 0.6))
			_rod(_tools[1], [[0.045, 0.0022, 0.012], [0.13, 0.002, 0.011], [0.165, 0.0006, 0.002]], steel)
		"lean":
			_tools[1] = _tool("Rag")
			_mesh(_tools[1], _crumpled_cloth(), _surface("cloth", Color(0.46, 0.41, 0.33), 0.95))


## A rag bunched under the hand: a small cloth with ridges and an uneven hem.
func _crumpled_cloth() -> ArrayMesh:
	var n := 22
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n + 1:
		for j in n + 1:
			var u := float(i) / n * 2.0 - 1.0
			var v := float(j) / n * 2.0 - 1.0
			var edge := maxf(absf(u), absf(v))
			var x := u * 0.105 * (1.0 + 0.12 * sin(v * 4.0 + 0.7))
			var z := v * 0.085 * (1.0 + 0.16 * sin(u * 3.3 + 2.0))
			var ridge := absf(sin(u * 5.0 + v * 2.2)) * 0.6 + absf(sin(v * 6.5 - u * 2.7 + 1.0)) * 0.4
			st.add_vertex(Vector3(x, 0.034 * ridge * (1.0 - edge * edge * 0.85) - 0.008, z))
	for i in n:
		for j in n:
			var a := i * (n + 1) + j
			for k in [a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


func _tool(tool_name: String) -> Node3D:
	var n := Node3D.new()
	n.name = tool_name
	_body.add_child(n)
	return n


func _vane_pivot(parent: Node3D, angle: float) -> Node3D:
	var n := Node3D.new()
	n.rotation.z = angle
	parent.add_child(n)
	return n


func _surface(surface: String, color: Color, rough: float, metallic := 0.0) -> StandardMaterial3D:
	# The surface's grain without its (dark) colour.
	var m := S.get_material(surface, color, 0.3, false).duplicate() as StandardMaterial3D
	m.albedo_texture = null
	m.roughness_texture = null
	m.roughness = rough
	m.metallic = metallic
	return m


func _mesh(parent: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	_mesh(parent, M.bevel_box(size, minf(size[size.min_axis_index()] * 0.2, 0.006)), material).position = at


## A turned rod along -Z: rings of [distance, half-width x, half-height y].
func _rod(parent: Node3D, rings: Array, material: Material) -> void:
	_mesh(parent, M.loft(rings, 10), material).rotation.x = -PI * 0.5


## A straight round bar between two points.
func _bar(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = a.distance_to(b) + radius
	c.radial_segments = 8
	var mi := _mesh(parent, c, material)
	mi.position = (a + b) * 0.5
	mi.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
