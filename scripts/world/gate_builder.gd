extends RefCounted
## Exterior greybox for the prelude's opening: the road, the city wall with
## its closed gate, two towers and the gate guard. The camera is fixed here;
## the player only takes control once inside the castle.

const G := preload("res://scripts/world/greybox.gd")
const NpcScript := preload("res://scripts/world/npc.gd")
const S := preload("res://scripts/world/surfaces.gd")
const D := preload("res://scripts/world/decor.gd")
const F := preload("res://scripts/world/furniture.gd")
const P := preload("res://scripts/world/props.gd")
const H := preload("res://scripts/world/heraldry.gd")
const M := preload("res://scripts/world/models.gd")
const TownBuilder := preload("res://scripts/world/town_builder.gd")

## Meshy gate guard (playtest by setting this to true); false keeps the current rig.
const GUARD_MESHY := true


## Returns {"root", "camera", "guard", "gate_leaves", "keep_doors", "keep_door_point"}.
## gate_leaves and keep_doors are hinge pivots [left, right]: turning the left
## one by +90 degrees and the right one by -90 degrees opens them inward.
func build() -> Dictionary:
	var root := Node3D.new()
	root.name = "Gate"
	var mud := S.get_material("mud", Color.WHITE, 5.0)
	var road := S.get_material("cobbles", Color(0.95, 0.92, 0.88), 2.5)
	var stone := S.get_material("stone_wall", Color.WHITE, 3.0)
	var wood := S.get_material("wood_dark", Color.WHITE, 2.0, false)
	var iron := D.iron()
	var red := S.get_material("cloth", Color(0.62, 0.08, 0.09), 1.0)
	var leaf := G.mat(Color(0.17, 0.26, 0.12))
	var bark := G.mat(Color(0.3, 0.22, 0.14))

	G.box(root, Vector3(1200, 0.2, 1200), Vector3(0, -0.1, 0), mud)
	G.box(root, Vector3(4.6, 0.04, 60.0), Vector3(0, 0.01, 24.0), road, false)
	G.box(root, Vector3(5.6, 0.03, 60.0), Vector3(0, 0.005, 24.0), S.get_material("mud", Color(0.8, 0.75, 0.7), 2.0), false)

	# City wall with the gate opening and two flanking towers, faced with the
	# supplied 4 m wall pieces (battlements on top) over a solid core.
	var faced := M.exists("wall_4m")
	var wall_h := 6.0 if faced else 7.0
	G.box(root, Vector3(38.0, wall_h, 2.0), Vector3(-21.2, wall_h * 0.5, -6.0), stone)
	G.box(root, Vector3(38.0, wall_h, 2.0), Vector3(21.2, wall_h * 0.5, -6.0), stone)
	var gate_h := 4.06 if faced else 5.0
	G.box(root, Vector3(4.4, wall_h - gate_h, 2.0), Vector3(0, (wall_h + gate_h) * 0.5, -6.0), stone)
	var tower_h := 9.0 if faced else 10.0
	for x in [-4.2, 4.2]:
		G.box(root, Vector3(4.0, tower_h, 4.0), Vector3(x, tower_h * 0.5, -6.0), stone)
	if faced:
		# Over the gate: a battlemented piece squeezed to fit above the leaves.
		M.place(root, "wall_battlements_4m", Vector3(0, gate_h, -5.0), Vector3.ZERO, Vector3(1.1, (6.75 - gate_h) / 3.75, 1.0))
		for side in [-1.0, 1.0]:
			# Curtain wall: a plain course with a battlemented course on top.
			for i in 9:
				var cx: float = side * (8.2 + i * 4.0)
				M.place(root, "wall_4m", Vector3(cx, 0, -5.0))
				M.place(root, "wall_battlements_4m", Vector3(cx, 3.0, -5.0))
			# Towers: two courses and a battlemented one on the front and both sides.
			var tx: float = side * 4.2
			var faces := [[Vector3(tx, 0, -4.0), 0.0], [Vector3(tx - 2.0, 0, -6.0), -PI * 0.5], [Vector3(tx + 2.0, 0, -6.0), PI * 0.5]]
			for f in faces:
				for y in [0.0, 3.0]:
					M.place(root, "wall_4m", f[0] + Vector3(0, y, 0), Vector3(0, f[1], 0))
				M.place(root, "wall_battlements_4m", f[0] + Vector3(0, 6.0, 0), Vector3(0, f[1], 0))
			# The kingdom's banner on each tower, hanging still.
			H.banner(root, Vector3(tx, 8.4, -3.55), Vector3(0, 0, 1), 1.4)
	else:
		for x in [-4.2, 4.2]:
			for cx in [-1.5, 0.0, 1.5]:
				G.box(root, Vector3(0.9, 0.8, 4.1), Vector3(x + cx, 10.4, -6.0), stone, false)
			G.box(root, Vector3(1.2, 3.2, 0.06), Vector3(x, 6.6, -3.97), red, false)
		for i in range(-19, 20):
			var x := i * 2.0
			if absf(x) > 6.5:
				G.box(root, Vector3(1.0, 0.8, 2.1), Vector3(x, 7.4, -6.0), stone, false)

	# The closed gate: two of the supplied gate leaves at 125%, the right one
	# mirrored, or a plank gate with iron bands.
	# Each leaf hangs on a hinge pivot so the opening cutscene can swing it.
	var gate_leaves := []
	for side in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.name = "GateLeafL" if side < 0.0 else "GateLeafR"
		hinge.position = Vector3(side * 2.25, 0, -5.2)
		root.add_child(hinge)
		gate_leaves.append(hinge)
		if M.place(hinge, "gate_left", Vector3.ZERO, Vector3.ZERO, Vector3(-side * 1.25, 1.25, 1.25)) == null:
			G.box(hinge, Vector3(2.15, 4.9, 0.3), Vector3(-side * 1.075, 2.45, -0.2), wood, false)
			for y in [1.0, 2.6, 4.2]:
				G.box(hinge, Vector3(2.15, 0.14, 0.36), Vector3(-side * 1.075, y, -0.2), iron, false)
	G.torch(root, Vector3(-2.6, 3.0, -3.65), Vector3(0, 0, 1), 1.2, 6.0, false)
	G.torch(root, Vector3(2.6, 3.0, -3.65), Vector3(0, 0, 1), 1.2, 6.0, false)

	# Outside the gate: a provisions stall with the day's produce, barrels,
	# a crate and sacks, and a bench where the guard takes his ale.
	_provisions_stall(root)
	D.barrel(root, Vector3(-3.0, 0, -3.55))
	D.barrel(root, Vector3(-6.6, 0, -3.3), 0.9, true)
	for i in 4:
		P.apple(root, Vector3(-6.6 + (i % 2) * 0.1 - 0.05, 0.86, -3.3 + (i / 2) * 0.1 - 0.05))
	D.barrel(root, Vector3(-7.2, 0, -2.4), 0.7)
	D.crate(root, Vector3(-3.3, 0, -2.6), 0.7, 0.4)
	D.sack(root, Vector3(3.3, 0, -3.6))
	D.sack(root, Vector3(-6.1, 0, -1.6), Color(0.68, 0.6, 0.45))
	F.bench(root, Vector3(4.7, 0, -3.25), 1.6)
	P.item(root, "tankard_wood", Vector3(4.2, 0.45, -3.25), 0.6)
	P.item(root, "cup_clay", Vector3(5.2, 0.45, -3.2))
	F.stool(root, Vector3(3.5, 0, -2.2))
	P.potted_flower(root, Vector3(-3.3, 0.7, -2.6), 0.25)

	# A few trees along the road outside the walls.
	var trees := [Vector2(-9, 4), Vector2(-13, 12), Vector2(-8, 20), Vector2(10, 6), Vector2(14, 15), Vector2(9, 24), Vector2(-18, 2), Vector2(19, 3)]
	# Trunk and a rounded crown of a few overlapping clumps (seen from above
	# on the opening title, so no cones).
	var leaf_dark := G.mat(Color(0.1, 0.18, 0.08))
	var k := 0
	for t in trees:
		var h := 2.2 + (k % 3) * 0.4
		G.cylinder(root, 0.22, h, Vector3(t.x, h * 0.5, t.y), bark, 0.16)
		var crown := Vector3(t.x, h + 1.3, t.y)
		G.sphere(root, 1.7, crown, leaf_dark).scale = Vector3(1.0, 0.85, 1.0)
		G.sphere(root, 1.2, crown + Vector3(0.9, 0.5, 0.4), leaf).scale = Vector3(1.0, 0.85, 1.0)
		G.sphere(root, 1.1, crown + Vector3(-0.8, 0.7, -0.5), leaf).scale = Vector3(1.0, 0.85, 1.0)
		G.sphere(root, 1.0, crown + Vector3(0.1, 1.2, 0.1), leaf_dark)
		k += 1

	# Daylight.
	var sun_light := DirectionalLight3D.new()
	sun_light.rotation = Vector3(deg_to_rad(-38.0), deg_to_rad(35.0), 0)
	sun_light.light_energy = 1.1
	sun_light.shadow_enabled = true
	root.add_child(sun_light)

	# The gate guard, facing the arriving envoy.
	var guard_pos := Vector3(1.8, 0, -3.4)
	var cam_pos := Vector3(0, 1.65, 5.0)
	var to_cam := cam_pos - guard_pos
	var guard = G.npc(root, NpcScript, "Gate Guard", guard_pos, atan2(-to_cam.x, -to_cam.z), "gate_guard_meshy" if GUARD_MESHY else "gate_guard")
	guard.speaker_name = "Guard"

	# Inside the wall: the town and the castle keep, seen when the gates open.
	var town: Dictionary = TownBuilder.new().build(root, "guard_meshy" if GUARD_MESHY else "guard")

	var cam := Camera3D.new()
	cam.position = cam_pos
	cam.fov = 70.0
	root.add_child(cam)
	return {"root": root, "camera": cam, "guard": guard, "gate_leaves": gate_leaves,
		"keep_doors": town["keep_doors"], "keep_door_point": town["door_point"]}

## Keep each crop in its own shallow tray so the stall reads from the road.
func _provisions_stall(parent: Node3D) -> void:
	var stall := P.pivot(parent, Vector3(-5.25, 0, -2.3))
	var oak := S.get_material("oak", Color(0.83, 0.70, 0.53), 0.72, false)
	F.trestle_table(stall, Vector3.ZERO, Vector3(2.28, 0.82, 0.94))
	for x in [-1.12, 1.12]:
		for z in [-0.55, 0.55]:
			var height := 2.34 - float(z) * 0.36
			G.box(stall, Vector3(0.075, height, 0.075), Vector3(x, height * 0.5, z), oak, false)
	for z in [-0.55, 0.55]:
		G.box(stall, Vector3(2.4, 0.07, 0.08), Vector3(0, 2.34 - float(z) * 0.36, z), oak, false)
	var flax := S.get_material("cloth", Color(0.82, 0.72, 0.5), 0.65)
	var madder := S.get_material("cloth", Color(0.53, 0.23, 0.13), 0.65)
	for i in 7:
		var x := (i - 3) * 0.35
		var fabric := flax if i % 2 == 0 else madder
		var panel := G.box(stall, Vector3(0.35, 0.025, 1.48), Vector3(x, 2.40, 0), fabric, false)
		panel.rotation.x = atan(0.36)
		G.box(stall, Vector3(0.35, 0.15, 0.025), Vector3(x, 2.08, 0.69), fabric, false)

	for i in 3:
		var tray := P.pivot(stall, Vector3((i - 1) * 0.73, 0.82, 0))
		G.box(tray, Vector3(0.69, 0.04, 0.81), Vector3(0, 0.02, 0), oak, false)
		for z in [-0.40, 0.40]:
			G.box(tray, Vector3(0.69, 0.09, 0.025), Vector3(0, 0.065, z), oak, false)
		for x in [-0.33, 0.33]:
			G.box(tray, Vector3(0.025, 0.09, 0.8), Vector3(x, 0.065, 0), oak, false)
		match i:
			0:
				for x in [-0.16, 0.13]:
					P.cabbage(tray, Vector3(x, 0.04, -0.19))
				for j in 4:
					P.leek(tray, Vector3(-0.02, 0.04, 0.03 + j * 0.085), 1.36 + 0.06 * j)
			1:
				for row in 4:
					for col in 4:
						var pos := Vector3(-0.20 + col * 0.13 + 0.012 * sin(row + col), 0.04, -0.24 + row * 0.15)
						P.apple(tray, pos, Color.DARK_RED if col < 2 else Color.YELLOW_GREEN)
			2:
				for j in 6:
					P.carrot(tray, Vector3(0.18, 0.04, -0.31 + j * 0.064), -0.12 + j * 0.045)
				for j in 4:
					P.onion(tray, Vector3(-0.21 + j * 0.14, 0.04, 0.19))
				for j in 3:
					P.potato(tray, Vector3(-0.16 + j * 0.15, 0.04, 0.32), j * 0.7)
