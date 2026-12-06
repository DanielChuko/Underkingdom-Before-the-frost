extends Node
## Camera moves for cutscenes. Add one to the tree, then await its moves:
##
##   await cine.move(cam, [p0, p1, p2], [look0, look1, look2], 8.0, true)
##
## Positions and look-at points are smoothed through Catmull-Rom curves.
## With walk = true the camera bobs and sways like a walker's eyes.
## skip() ends the current move and makes later moves finish at once, so a
## cutscene script can run to its end without waiting.

signal skipped

var skipping := false
var _tween: Tween
var _orbit_cam: Camera3D
var _orbit := {}


func skip() -> void:
	if skipping:
		return
	skipping = true
	stop_orbit()
	if _tween != null and _tween.is_valid():
		_tween.custom_step(1000.0)
	skipped.emit()


## Stops the running move or hold where it is (before its camera is freed).
func stop() -> void:
	stop_orbit()
	if _tween != null and _tween.is_valid():
		_tween.kill()


## Moves `cam` along `points` while looking along `looks` (same count, or a
## single point to keep looking at). ease_ends slows the start and the end.
func move(cam: Camera3D, points: Array, looks: Array, duration: float, walk := false, ease_ends := true) -> void:
	var length := 0.0
	for i in range(1, points.size()):
		length += (points[i] - points[i - 1]).length()
	var apply := func(t: float) -> void:
		var u := t
		if ease_ends:
			u = 0.5 - 0.5 * cos(PI * t)
		var pos := _sample(points, u)
		var look := _sample(looks, u)
		var roll := 0.0
		if walk:
			# Two steps per stride of about 1.5 m: the eyes dip at each footfall
			# and sway a little towards the foot that carries the weight.
			var d := u * length
			pos.y += absf(sin(d * PI / 0.75)) * 0.045 - 0.02
			roll = sin(d * PI / 1.5) * 0.008
			pos.x += sin(d * PI / 1.5) * 0.02
		cam.position = pos
		if not pos.is_equal_approx(look):
			cam.look_at(look, Vector3.UP)
		cam.rotate_object_local(Vector3(0, 0, 1), roll)
	if skipping:
		apply.call(1.0)
		return
	_tween = create_tween()
	_tween.tween_method(apply, 0.0, 1.0, duration)
	await _tween.finished


## Waits `seconds`, or not at all once skipping.
func hold(seconds: float) -> void:
	if skipping:
		return
	var tw := create_tween()
	tw.tween_interval(seconds)
	_tween = tw
	await tw.finished


## Turns hinge pivots to the given yaw angles (radians) over `duration`.
func swing(pivots: Array, angles: Array, duration: float) -> void:
	if skipping:
		for i in pivots.size():
			pivots[i].rotation.y = angles[i]
		return
	var tw := create_tween().set_parallel(true)
	for i in pivots.size():
		tw.tween_property(pivots[i], "rotation:y", angles[i], duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween = tw
	await tw.finished


## Starts a slow endless drift of the camera around `center` (for the title
## screen): radius, height, start angle in degrees and degrees per second.
func start_orbit(cam: Camera3D, center: Vector3, radius: float, height: float, from_deg: float, deg_per_sec: float, look_offset := Vector3.ZERO) -> void:
	_orbit_cam = cam
	_orbit = {"center": center, "radius": radius, "height": height, "angle": from_deg, "speed": deg_per_sec, "look": look_offset}
	_place_orbit()


func stop_orbit() -> void:
	_orbit_cam = null


func _process(delta: float) -> void:
	if _orbit_cam == null:
		return
	_orbit["angle"] += _orbit["speed"] * delta
	_place_orbit()


func _place_orbit() -> void:
	var a := deg_to_rad(_orbit["angle"])
	var c: Vector3 = _orbit["center"]
	_orbit_cam.position = c + Vector3(sin(a) * _orbit["radius"], _orbit["height"], cos(a) * _orbit["radius"])
	_orbit_cam.look_at(c + _orbit["look"], Vector3.UP)


static func _sample(pts: Array, u: float) -> Vector3:
	if pts.size() == 1:
		return pts[0]
	var n := pts.size() - 1
	var f := clampf(u, 0.0, 1.0) * n
	var i := mini(int(f), n - 1)
	var t := f - i
	var p0: Vector3 = pts[maxi(i - 1, 0)]
	var p1: Vector3 = pts[i]
	var p2: Vector3 = pts[i + 1]
	var p3: Vector3 = pts[mini(i + 2, n)]
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
