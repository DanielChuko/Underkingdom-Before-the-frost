extends "res://scripts/world/town_builder.gd"
## Act 1: the courtyard outside the castle doors (DanielC's script, "Courtyard").
##
## Walking out of the keep (its doors are at z = KEEP_Z, facing +Z), a dirt
## road runs straight ahead between houses to a crossing street, where it
## splits:
##   right (-X): the market district, a dead end closed by houses: the smithy
##               under its canopy, the fletcher's workshop, a fire in the
##               middle of the street.
##   left (+X):  the quartermaster's shop window (and the envoy's sword by it),
##               then the dig site: a mine entrance going down into the hill,
##               lit by a torch, with the Foreman's table and chair on its left.
## The player walks all of it: houses are scenery behind invisible street walls.

const F := preload("res://scripts/world/furniture.gd")
const SilentNpc := preload("res://scripts/world/silent_npc.gd")
const PropScript := preload("res://scripts/world/prop.gd")
const DigEntrance := preload("res://scripts/world/dig_entrance.gd")
const Cockroach := preload("res://scripts/world/cockroach.gd")
const SmithySparks := preload("res://scripts/world/smithy_sparks.gd")
const PM := preload("res://scripts/world/models.gd")

## The crossing street runs along X between these two lines.
const CROSS_N := -28.2
const CROSS_S := -19.8
const CROSS_Z := -24.0
## Ends of the crossing street: the market's dead end, the dig yard's hill.
const WEST_END := -36.0
const HILL_X := 42.0
## The four townsfolk: "meshy" = the Meshy models made from ChatGPT's
## references (2026-12-10), "code" = the generated bodies built in code.
const TOWNSFOLK := "meshy"
## The smithy, fletcher's lean-to, shop front and mine portal: "meshy" = the
## Meshy models made from ChatGPT's references, "code" = the code-built ones.
const WORKSHOPS := "meshy"
## The smithy and fletcher recesses (x ranges) and the quartermaster's shop.
const SMITHY := Vector2(-17.0, -9.0)
const FLETCHER := Vector2(-27.0, -21.0)
const SHOP := Vector2(9.0, 16.0)

var _root: Node3D
var _mud: Material
var _wood: Material


## Returns {"root", "spawn_position", "spawn_yaw", "npcs", "sword", "dig",
## "keep_door"}.
func build_courtyard() -> Dictionary:
	_rng.seed = 11
	_root = Node3D.new()
	_root.name = "Courtyard"
	_stone = S.get_material("stone_wall", Color(0.92, 0.9, 0.86), 3.0)
	_timber = S.get_material("oak_v", Color(0.55, 0.5, 0.46), 1.5)
	_wood = S.get_material("wood_dark", Color(0.62, 0.5, 0.4), 1.0, false)
	for tint in [Color(0.93, 0.9, 0.82), Color(0.86, 0.8, 0.7), Color(0.9, 0.86, 0.76), Color(0.8, 0.76, 0.7)]:
		_plaster.append(S.get_material("plaster", tint, 2.5))
	_roofs.append(S.get_material("wood_floor", Color(0.42, 0.33, 0.27), 0.9))
	_roofs.append(S.get_material("stone_wall", Color(0.42, 0.44, 0.48), 1.2))
	_roofs.append(S.get_material("wood_floor", Color(0.5, 0.38, 0.3), 0.9))
	_mud = S.get_material("mud", Color(0.82, 0.76, 0.7), 2.5)

	_ground()
	var keep := _keep(_root)
	_keep_collision()
	_houses()
	_street_walls()
	var npcs := {}
	_smithy(npcs)
	_fletcher(npcs)
	_fire_pit(Vector3(-29.5, 0, CROSS_Z))
	_shop(npcs)
	var sword := _sword(Vector3(17.4, 0, CROSS_S - 0.75))
	var dig := _dig_site(npcs)
	_dressing()

	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-40.0), deg_to_rad(-30.0), 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	_root.add_child(sun)

	# The great doors behind the player: back inside comes later in the story.
	var door := StaticBody3D.new()
	door.set_script(PropScript)
	door.prompt = "Go back inside"
	door.message = "The king is waiting on news from the dig. Not yet."
	door.position = Vector3(0, PLINTH + DOOR_H * 0.5, KEEP_Z - 0.3)
	_root.add_child(door)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(DOOR_W, DOOR_H, 0.4)
	cs.shape = bs
	door.add_child(cs)
	return {"root": _root, "spawn_position": Vector3(0, PLINTH + 0.05, KEEP_Z + 1.4), "spawn_yaw": PI,
		"npcs": npcs, "sword": sword, "dig": dig, "keep_door": door, "keep_doors": keep["keep_doors"]}


# --- Ground, keep, houses, bounds ------------------------------------------------

func _ground() -> void:
	# Walkable ground stops at the hill, where the mine goes down.
	var west := -110.0
	G.box(_root, Vector3(HILL_X - west, 0.2, 220.0), Vector3((HILL_X + west) * 0.5, -0.1, -24.0), _mud)
	# Packed earth road with wheel ruts, cobbles in front of the keep.
	var road := S.get_material("mud", Color(0.7, 0.62, 0.54), 2.0)
	G.box(_root, Vector3(5.6, 0.03, KEEP_Z * -1.0 + CROSS_Z - 4.0), Vector3(0, 0.012, (KEEP_Z + 4.0 + CROSS_Z) * 0.5), road, false)
	G.box(_root, Vector3(HILL_X - WEST_END - 4.0, 0.03, 6.8), Vector3((HILL_X + WEST_END) * 0.5 - 2.0, 0.013, CROSS_Z), road, false)
	var rut := S.get_material("mud", Color(0.5, 0.43, 0.37), 1.5)
	for x in [-0.75, 0.75]:
		G.box(_root, Vector3(0.28, 0.035, 22.0), Vector3(x, 0.018, KEEP_Z + 15.0), rut, false)
	for z in [CROSS_Z - 0.8, CROSS_Z + 0.8]:
		G.box(_root, Vector3(66.0, 0.035, 0.28), Vector3(4.0, 0.019, z), rut, false)
	var cobbles := S.get_material("cobbles", Color(0.9, 0.88, 0.84), 2.5)
	G.box(_root, Vector3(22.0, 0.05, 8.0), Vector3(0, 0.025, KEEP_Z + 6.0), cobbles, false)


## The keep is scenery built by the town builder; here it gets collision and
## a ramp over the steps so the player can walk down them.
func _keep_collision() -> void:
	G.solid(_root, Vector3(22.0, PLINTH, 18.0), Vector3(0, PLINTH * 0.5, KEEP_Z - 7.0))
	G.solid(_root, Vector3(22.0, 20.0, 16.0), Vector3(0, PLINTH + 10.0, KEEP_Z - 8.0))
	for sx in [-1.0, 1.0]:
		G.solid(_root, Vector3(6.0, 20.0, 6.0), Vector3(sx * 10.6, 10.0, KEEP_Z - 1.5))
		G.solid(_root, Vector3(6.0, 20.0, 6.0), Vector3(sx * 10.6, 10.0, KEEP_Z - 14.5))
	# The steps: three 0.3 m steps over 1.35 m, as a ramp.
	var run := 1.35
	var ang := atan2(PLINTH, run)
	G.solid(_root, Vector3(5.0, 0.1, sqrt(run * run + PLINTH * PLINTH)), Vector3(0, PLINTH * 0.5 - 0.05, KEEP_Z + 2.0 + run * 0.5 - 0.2), Vector3(ang, 0, 0))


func _houses() -> void:
	# Square in front of the keep: a house either side.
	for sx in [-1.0, 1.0]:
		_house(_root, Vector3(sx * 15.5, 0, KEEP_Z + 6.5), -sx * PI * 0.5, Vector3(7.0, 5.0, 6.5), false)
	# The road from the keep to the crossing.
	_row(Vector3(-4.2, 0, KEEP_Z + 10.0), Vector3(0, 0, 1), CROSS_N - (KEEP_Z + 10.0) + 0.2, PI * 0.5)
	_row(Vector3(4.2, 0, KEEP_Z + 10.0), Vector3(0, 0, 1), CROSS_N - (KEEP_Z + 10.0) + 0.2, -PI * 0.5)
	# North side of the crossing street (fronts face +Z), around the smithy.
	_row(Vector3(WEST_END, 0, CROSS_N), Vector3(1, 0, 0), SMITHY.x - WEST_END, 0.0)
	_row(Vector3(SMITHY.y, 0, CROSS_N), Vector3(1, 0, 0), -4.2 - SMITHY.y, 0.0)
	_row(Vector3(4.2, 0, CROSS_N), Vector3(1, 0, 0), 23.0, 0.0)
	# The smith's own house behind his canopy.
	_house(_root, Vector3((SMITHY.x + SMITHY.y) * 0.5, 0, -37.4), 0.0, Vector3(SMITHY.y - SMITHY.x, 4.6, 6.0), true)
	# South side (fronts face -Z): straight on from the road, the market, the shop.
	_row(Vector3(WEST_END, 0, CROSS_S), Vector3(1, 0, 0), FLETCHER.x - WEST_END, PI)
	_row(Vector3(FLETCHER.y, 0, CROSS_S), Vector3(1, 0, 0), SHOP.x - FLETCHER.y, PI)
	_row(Vector3(SHOP.y + 3.2, 0, CROSS_S), Vector3(1, 0, 0), 9.0, PI)
	_house(_root, Vector3((FLETCHER.x + FLETCHER.y) * 0.5, 0, -11.6), PI, Vector3(FLETCHER.y - FLETCHER.x, 4.4, 6.0), false)
	# The market's dead end.
	_row(Vector3(WEST_END, 0, CROSS_N - 1.0), Vector3(0, 0, 1), CROSS_S - CROSS_N + 2.0, PI * 0.5)
	# Back rows, so roofs fill the view over the fronts.
	for x in range(-44, 30, 8):
		if absf(x) > 20.0:
			_house(_root, Vector3(x + _rng.randf_range(-1.0, 1.0), 0, -44.0), _rng.randf_range(-0.2, 0.2), Vector3(7.0, _rng.randf_range(4.2, 5.4), 6.0), _rng.randf() < 0.5)
		_house(_root, Vector3(x + _rng.randf_range(-1.0, 1.0), 0, -3.0), PI + _rng.randf_range(-0.2, 0.2), Vector3(7.0, _rng.randf_range(4.2, 5.4), 6.0), _rng.randf() < 0.5)


## A row of house fronts starting at `start`, running `length` along `along`,
## fronts on that line facing yaw (local +Z = front).
func _row(start: Vector3, along: Vector3, length: float, yaw: float) -> void:
	var front := Vector3(sin(yaw), 0, cos(yaw))
	var t := 0.0
	while t < length - 2.5:
		var w := minf(_rng.randf_range(5.5, 7.5), length - t)
		var depth := _rng.randf_range(5.5, 6.5)
		var pos := start + along * (t + w * 0.5) - front * (depth * 0.5 + 0.1)
		_house(_root, pos, yaw, Vector3(w, _rng.randf_range(4.2, 5.6), depth), _rng.randf() < 0.35)
		t += w + _rng.randf_range(0.0, 0.4)


## Invisible walls along the street edges, around the recesses.
func _street_walls() -> void:
	var h := 6.0
	var walls := [
		# Road from the keep (square sides, then the road sides).
		[Vector3(-12.0, 0, KEEP_Z + 2.0), Vector3(-12.0, 0, KEEP_Z + 10.0)],
		[Vector3(12.0, 0, KEEP_Z + 2.0), Vector3(12.0, 0, KEEP_Z + 10.0)],
		[Vector3(-12.0, 0, KEEP_Z + 10.0), Vector3(-4.2, 0, KEEP_Z + 10.0)],
		[Vector3(12.0, 0, KEEP_Z + 10.0), Vector3(4.2, 0, KEEP_Z + 10.0)],
		[Vector3(-11.0, 0, KEEP_Z + 2.0), Vector3(-11.0, 0, KEEP_Z - 2.0)],
		[Vector3(11.0, 0, KEEP_Z + 2.0), Vector3(11.0, 0, KEEP_Z - 2.0)],
		[Vector3(-4.2, 0, KEEP_Z + 10.0), Vector3(-4.2, 0, CROSS_N)],
		[Vector3(4.2, 0, KEEP_Z + 10.0), Vector3(4.2, 0, CROSS_N)],
		# North edge of the crossing street, with the smithy's recess.
		[Vector3(WEST_END, 0, CROSS_N), Vector3(SMITHY.x, 0, CROSS_N)],
		[Vector3(SMITHY.x, 0, CROSS_N), Vector3(SMITHY.x, 0, -34.0)],
		[Vector3(SMITHY.x, 0, -34.0), Vector3(SMITHY.y, 0, -34.0)],
		[Vector3(SMITHY.y, 0, -34.0), Vector3(SMITHY.y, 0, CROSS_N)],
		[Vector3(SMITHY.y, 0, CROSS_N), Vector3(-4.2, 0, CROSS_N)],
		[Vector3(4.2, 0, CROSS_N), Vector3(28.0, 0, CROSS_N)],
		# South edge, with the fletcher's recess.
		[Vector3(WEST_END, 0, CROSS_S), Vector3(FLETCHER.x, 0, CROSS_S)],
		[Vector3(FLETCHER.x, 0, CROSS_S), Vector3(FLETCHER.x, 0, -15.0)],
		[Vector3(FLETCHER.x, 0, -15.0), Vector3(FLETCHER.y, 0, -15.0)],
		[Vector3(FLETCHER.y, 0, -15.0), Vector3(FLETCHER.y, 0, CROSS_S)],
		[Vector3(FLETCHER.y, 0, CROSS_S), Vector3(28.0, 0, CROSS_S)],
		# The market's dead end.
		[Vector3(WEST_END, 0, CROSS_N), Vector3(WEST_END, 0, CROSS_S)],
		# The dig yard, closed by fences and the hill.
		[Vector3(28.0, 0, CROSS_N), Vector3(28.0, 0, -34.0)],
		[Vector3(28.0, 0, -34.0), Vector3(HILL_X, 0, -34.0)],
		[Vector3(28.0, 0, CROSS_S), Vector3(28.0, 0, -14.0)],
		[Vector3(28.0, 0, -14.0), Vector3(HILL_X, 0, -14.0)],
	]
	for w in walls:
		var a: Vector3 = w[0]
		var b: Vector3 = w[1]
		var mid := (a + b) * 0.5 + Vector3(0, h * 0.5, 0)
		var d := b - a
		var size := Vector3(absf(d.x) + 0.3, h, 0.3) if absf(d.x) > absf(d.z) else Vector3(0.3, h, absf(d.z) + 0.3)
		G.solid(_root, size, mid)


## The look id of a townsperson for the TOWNSFOLK switch.
func _look(who: String) -> String:
	return who + "_meshy" if TOWNSFOLK == "meshy" else who


# --- Market district ----------------------------------------------------------------

## The smithy: a canopy on posts over the forge, the anvil and a rack of
## swords and shields, with the smith hammering at the anvil.
func _smithy(npcs: Dictionary) -> void:
	if WORKSHOPS == "meshy" and PM.exists("smithy_meshy"):
		_smithy_meshy(npcs)
		return
	var x0 := SMITHY.x
	var x1 := SMITHY.y
	var back := -34.0
	var front := CROSS_N - 0.3
	var oak := S.get_material("oak_v", Color(0.5, 0.44, 0.38), 1.2)
	# Posts and a lean-to roof of planks, high at the back.
	for x in [x0 + 0.4, x1 - 0.4]:
		for z in [back + 0.4, front]:
			G.box(_root, Vector3(0.24, 3.4 if z < -30.0 else 2.85, 0.24), Vector3(x, (3.4 if z < -30.0 else 2.85) * 0.5, z), oak, false)
	var depth := front - back
	var roof := G.box(_root, Vector3(x1 - x0 + 0.8, 0.12, depth + 1.2), Vector3((x0 + x1) * 0.5, 3.18, (back + front) * 0.5 + 0.3), _roofs[0], false)
	roof.rotation.x = atan2(0.55, depth)
	G.box(_root, Vector3(x1 - x0 + 0.5, 0.2, 0.2), Vector3((x0 + x1) * 0.5, 2.8, front), oak, false)
	# Beaten earth floor, darker with soot.
	G.box(_root, Vector3(x1 - x0, 0.03, depth), Vector3((x0 + x1) * 0.5, 0.015, (back + front) * 0.5), S.get_material("mud", Color(0.38, 0.33, 0.3), 1.5), false)

	# The forge: a stone hearth with glowing coals, a hood and chimney.
	var forge := Vector3(x0 + 2.0, 0, back + 1.4)
	G.box(_root, Vector3(1.9, 0.85, 1.5), forge + Vector3(0, 0.425, 0), _stone)
	var coal := G.mat(Color(0.35, 0.08, 0.02), 2.6)
	G.box(_root, Vector3(1.1, 0.06, 0.8), forge + Vector3(0, 0.87, 0.1), coal, false)
	for i in 6:
		G.sphere(_root, 0.07, forge + Vector3(-0.4 + i * 0.16, 0.9, 0.05 + (i % 2) * 0.15), G.mat(Color(0.08, 0.07, 0.07)))
	G.flame(_root, forge + Vector3(0, 0.95, 0.1), 1.6)
	G.light(_root, forge + Vector3(0, 1.3, 0.6), Color(1.0, 0.5, 0.2), 2.4, 6.0, true, 0.25)
	var hood := G.cylinder(_root, 0.35, 1.1, forge + Vector3(0, 1.95, -0.1), _stone, 1.05)
	hood.scale = Vector3(1.0, 1.0, 0.75)
	G.box(_root, Vector3(0.6, 2.4, 0.6), forge + Vector3(0, 3.6, -0.2), _stone, false)
	# Bellows beside the forge.
	var bellows := P.pivot(_root, forge + Vector3(1.25, 0.6, 0.2), Vector3(0, 0.3, 0.2))
	G.box(bellows, Vector3(0.45, 0.06, 0.7), Vector3.ZERO, oak, false)
	P.ellipsoid(bellows, Vector3(0, 0.1, 0), Vector3(0.2, 0.1, 0.32), S.get_material("leather", Color(0.45, 0.32, 0.22), 0.5))
	# Quench tub.
	G.cylinder(_root, 0.34, 0.5, forge + Vector3(-0.2, 0.25, 1.3), oak)
	G.cylinder(_root, 0.3, 0.02, forge + Vector3(-0.2, 0.48, 1.3), G.mat(Color(0.04, 0.05, 0.06), 0.0, 0.0, 0.1))

	# The anvil on a stump, in front of the smith.
	var anvil := Vector3((x0 + x1) * 0.5 + 0.4, 0, back + 3.65)
	var iron := G.mat(Color(0.16, 0.16, 0.17), 0.0, 0.85, 0.42)
	G.cylinder(_root, 0.3, 0.5, anvil + Vector3(0, 0.25, 0), S.get_material("wood_dark", Color(0.6, 0.48, 0.38), 0.6, false), 0.27)
	G.box(_root, Vector3(0.22, 0.14, 0.2), anvil + Vector3(0, 0.57, 0), iron, false)
	G.box(_root, Vector3(0.5, 0.12, 0.17), anvil + Vector3(0.02, 0.7, 0), iron, false)
	var horn := G.cylinder(_root, 0.06, 0.26, anvil + Vector3(-0.35, 0.71, 0), iron, 0.008)
	horn.rotation.z = PI * 0.5
	# A glowing bar on the anvil.
	G.box(_root, Vector3(0.36, 0.025, 0.035), anvil + Vector3(0.05, 0.775, 0.02), G.mat(Color(0.9, 0.35, 0.05), 3.0), false)
	G.solid(_root, Vector3(0.7, 0.8, 0.5), anvil + Vector3(0, 0.4, 0))
	var sparks := CPUParticles3D.new()
	sparks.set_script(SmithySparks)
	sparks.position = anvil + Vector3(0.05, 0.8, 0.02)
	_root.add_child(sparks)

	# Rack of swords and shields against the side.
	var rack := Vector3(x1 - 0.55, 0, back + 2.6)
	for dz in [-1.0, 1.0]:
		G.box(_root, Vector3(0.1, 1.9, 0.1), rack + Vector3(0, 0.95, dz * 1.0), oak, false)
	for y in [0.18, 1.0, 1.85]:
		G.box(_root, Vector3(0.12, 0.08, 2.1), rack + Vector3(0, y, 0), oak, false)
	for i in 5:
		H.sword(_root, rack + Vector3(-0.08, 0.62, -0.8 + i * 0.4), 0.0, 0.9).rotation.y = PI * 0.5
	for i in 2:
		H.shield(_root, rack + Vector3(-0.12, 1.45, -0.5 + i * 1.0), Vector3(-1, 0, 0), "shield_sun_bend" if i == 0 else "shield_sun_pale", 0.62)
	G.solid(_root, Vector3(0.5, 2.0, 2.2), rack + Vector3(0, 1.0, 0))
	G.solid(_root, Vector3(2.0, 2.0, 1.6), forge + Vector3(0, 1.0, 0))

	# The smith, at the anvil, facing the street.
	var smith = G.npc(_root, SilentNpc, "Smith", anvil + Vector3(-0.05, 0, -0.62), PI, _look("smith"))
	sparks.body = smith.body
	npcs["smith"] = smith


## The Meshy smithy (ChatGPT's reference, 2026-12-10): one model with the
## forge, chimney, anvil, tub, racks and tools, 8 x 5.4 m in the recess. The
## game adds the fire, its light, the sparks, collision and the smith.
## Positions below are measured on the model (scale 4.2 from Meshy units).
func _smithy_meshy(npcs: Dictionary) -> void:
	var c := Vector3((SMITHY.x + SMITHY.y) * 0.5, 0, -31.25)
	PM.place(_root, "smithy_meshy", c)
	var forge := c + Vector3(-2.5, 0, -0.85)
	G.flame(_root, forge + Vector3(0, 0.78, 0.1), 1.3)
	G.light(_root, forge + Vector3(0, 1.3, 0.9), Color(1.0, 0.5, 0.2), 2.4, 6.0, true, 0.25)
	var anvil := c + Vector3(0.71, 0, 1.68)
	G.solid(_root, Vector3(0.7, 0.8, 0.6), anvil + Vector3(0, 0.4, 0))
	var sparks := CPUParticles3D.new()
	sparks.set_script(SmithySparks)
	_root.add_child(sparks)
	G.solid(_root, Vector3(1.7, 1.6, 1.8), forge + Vector3(0, 0.8, -0.2))
	G.solid(_root, Vector3(1.2, 0.9, 1.2), c + Vector3(2.4, 0.45, 0.84))
	G.solid(_root, Vector3(8.0, 3.0, 0.5), c + Vector3(0, 1.5, -2.45))
	for sx in [-1.0, 1.0]:
		G.solid(_root, Vector3(0.4, 3.0, 5.4), c + Vector3(sx * 3.8, 1.5, 0))
	# He stands behind the anvil (its face is 1.01 m high) and works the iron
	# lying on it; the sparks fly from where his hammer lands.
	var smith = G.npc(_root, SilentNpc, "Smith", c + Vector3(0.8, 0, 0.93), PI, _look("smith"))
	sparks.position = smith.position + Vector3(-0.02, 1.04, 0.69)
	sparks.body = smith.body
	npcs["smith"] = smith


## The fletcher's workshop: sitting on a stool sharpening an arrow, a table
## of arrows beside him and a rack of bows behind.
func _fletcher(npcs: Dictionary) -> void:
	if WORKSHOPS == "meshy" and PM.exists("fletcher_workshop_meshy"):
		_fletcher_meshy(npcs)
		return
	var x0 := FLETCHER.x
	var x1 := FLETCHER.y
	var back := -15.0
	var front := CROSS_S + 0.3
	var oak := S.get_material("oak_v", Color(0.55, 0.48, 0.4), 1.2)
	for x in [x0 + 0.35, x1 - 0.35]:
		G.box(_root, Vector3(0.2, 2.7, 0.2), Vector3(x, 1.35, front), oak, false)
	var roof := G.box(_root, Vector3(x1 - x0 + 0.6, 0.1, back - front + 1.0), Vector3((x0 + x1) * 0.5, 2.95, (back + front) * 0.5 - 0.2), _roofs[2], false)
	roof.rotation.x = -atan2(0.5, back - front)
	G.box(_root, Vector3(x1 - x0, 0.03, back - front), Vector3((x0 + x1) * 0.5, 0.015, (back + front) * 0.5), S.get_material("wood_floor", Color(0.6, 0.5, 0.42), 1.0), false)

	# Stool and the fletcher, facing the street.
	var seat := Vector3(x0 + 2.4, 0, back - 2.3)
	F.stool(_root, seat, 0.45)
	var fletcher = G.npc(_root, SilentNpc, "Fletcher", seat + Vector3(0, -0.15, 0.05), 0.0, _look("fletcher"))
	fletcher.seated = true
	npcs["fletcher"] = fletcher

	# Table of arrows beside him.
	var table := Vector3(x0 + 4.3, 0, back - 2.0)
	F.trestle_table(_root, table, Vector3(1.4, 0.78, 0.7), PI * 0.5)
	var shaft := S.get_material("wood_dark", Color(0.85, 0.72, 0.52), 0.5, false)
	var feather := G.mat(Color(0.85, 0.82, 0.75))
	var red := G.mat(Color(0.55, 0.12, 0.08))
	for i in 9:
		var a := P.pivot(_root, table + Vector3(-0.15 + (i % 3) * 0.02, 0.8 + (i / 3) * 0.012, -0.45 + i * 0.1), Vector3(0, 0, PI * 0.5))
		G.cylinder(a, 0.005, 0.76, Vector3.ZERO, shaft)
		G.box(a, Vector3(0.003, 0.11, 0.022), Vector3(0, -0.33, 0), red if i % 3 == 0 else feather, false)
	# A bundle of finished arrows in a bucket.
	var bucket := table + Vector3(0.2, 0.78, 0.4)
	G.cylinder(_root, 0.09, 0.22, bucket + Vector3(0, 0.11, 0), oak)
	for i in 12:
		var ang := TAU * i / 12.0
		var tip := P.pivot(_root, bucket + Vector3(cos(ang) * 0.04, 0.2, sin(ang) * 0.04), Vector3(sin(ang) * 0.08, 0, cos(ang) * 0.08))
		G.cylinder(tip, 0.005, 0.55, Vector3(0, 0.2, 0), shaft)
		G.box(tip, Vector3(0.003, 0.1, 0.02), Vector3(0, 0.42, 0), feather, false)
	# Shavings on the floor.
	for i in 14:
		G.box(_root, Vector3(0.06, 0.004, 0.015), seat + Vector3(_rng.randf_range(-0.6, 0.6), 0.04, _rng.randf_range(-0.8, 0.2)), shaft, false).rotation.y = _rng.randf() * TAU

	# Rack of bows on the back wall.
	var rack := Vector3((x0 + x1) * 0.5, 0, back - 0.25)
	G.box(_root, Vector3(3.4, 0.08, 0.1), rack + Vector3(0, 2.0, 0), oak, false)
	G.box(_root, Vector3(3.4, 0.08, 0.1), rack + Vector3(0, 0.35, 0), oak, false)
	for i in 5:
		_bow(rack + Vector3(-1.4 + i * 0.7, 1.2, -0.05))
	G.solid(_root, Vector3(0.6, 1.0, 1.6), table + Vector3(0, 0.5, 0))
	G.solid(_root, Vector3(0.6, 1.2, 0.6), seat + Vector3(0, 0.6, 0))


## The Meshy fletcher's lean-to (ChatGPT's reference): shell, bench, stool,
## bow rack and shelves in one model, 6 x 3.3 m against the back of the
## recess, open to the street (-Z). The fletcher sits on its stool.
func _fletcher_meshy(npcs: Dictionary) -> void:
	var c := Vector3((FLETCHER.x + FLETCHER.y) * 0.5, 0, -17.2)
	PM.place(_root, "fletcher_workshop_meshy", c, Vector3(0, PI, 0))
	# The stool's seat is 0.54 m high; seated bodies expect a 0.6 m one.
	var seat := c + Vector3(0.74, 0, -1.28)
	# The model's floor has a round gap under the stool.
	G.cylinder(_root, 0.24, 0.012, seat + Vector3(0, 0.004, -0.05), G.mat(Color(0.4, 0.37, 0.36)))
	var fletcher = G.npc(_root, SilentNpc, "Fletcher", seat + Vector3(0, -0.06, 0), 0.0, _look("fletcher"))
	fletcher.seated = true
	npcs["fletcher"] = fletcher
	G.solid(_root, Vector3(6.0, 3.0, 0.5), c + Vector3(0, 1.5, 1.5))
	G.solid(_root, Vector3(2.1, 1.0, 0.8), c + Vector3(1.49, 0.5, -0.44))
	G.solid(_root, Vector3(0.9, 2.0, 0.5), c + Vector3(-1.42, 1.0, 0.32))
	G.solid(_root, Vector3(0.5, 1.0, 0.5), seat + Vector3(0, 0.5, 0))


## A longbow hanging on a peg: a curved stave and its string.
func _bow(center: Vector3) -> void:
	var yew := S.get_material("wood_dark", Color(0.85, 0.6, 0.38), 0.6, false)
	var segs := 7
	var length := 1.65
	var bend := 0.16
	for i in segs:
		var t0 := float(i) / segs - 0.5
		var t1 := float(i + 1) / segs - 0.5
		var a := Vector3(0, t0 * length, -bend * (1.0 - 4.0 * t0 * t0))
		var b := Vector3(0, t1 * length, -bend * (1.0 - 4.0 * t1 * t1))
		var s := G.cylinder(_root, 0.016 * (1.0 - absf(t0 + t1) * 0.6), a.distance_to(b) + 0.01, center + (a + b) * 0.5, yew)
		s.rotation.x = -atan2(b.z - a.z, b.y - a.y)
	G.cylinder(_root, 0.003, length * 0.98, center + Vector3(0, 0, 0.0), G.mat(Color(0.8, 0.76, 0.66)))


## The fire in the middle of the market street: a ring of stones round a
## stack of logs, flames, smoke and warm light.
func _fire_pit(pos: Vector3) -> void:
	for i in 11:
		var a := TAU * i / 11.0
		var s := P.ellipsoid(_root, pos + Vector3(cos(a) * 0.72, 0.12, sin(a) * 0.72), Vector3(0.2, 0.15, 0.17), _stone)
		s.rotation.y = a
	var logs := S.get_material("wood_dark", Color(0.4, 0.3, 0.24), 0.6, false)
	for i in 4:
		var l := P.pivot(_root, pos + Vector3(0, 0.2, 0), Vector3(0.6, TAU * i / 4.0 + 0.4, 0))
		G.cylinder(l, 0.07, 0.9, Vector3(0, 0.1, 0), logs)
	G.box(_root, Vector3(0.9, 0.04, 0.9), pos + Vector3(0, 0.03, 0), G.mat(Color(0.3, 0.07, 0.02), 1.6), false).rotation.y = 0.78
	G.flame(_root, pos + Vector3(0, 0.28, 0), 1.8)
	G.flame(_root, pos + Vector3(0.15, 0.24, -0.1), 1.3)
	G.flame(_root, pos + Vector3(-0.14, 0.24, 0.1), 1.2)
	G.light(_root, pos + Vector3(0, 1.1, 0), Color(1.0, 0.55, 0.22), 2.0, 7.0, true, 0.3)
	_smoke(_root, pos + Vector3(0, 1.0, 0))
	G.solid(_root, Vector3(1.6, 1.0, 1.6), pos + Vector3(0, 0.5, 0))
	# Logs to sit on round it.
	for a in [0.4, 2.3, 4.2]:
		var seat := P.pivot(_root, pos + Vector3(cos(a) * 1.8, 0.18, sin(a) * 1.8), Vector3(0, -a, PI * 0.5))
		G.cylinder(seat, 0.18, 1.1, Vector3.ZERO, logs)
		G.solid(_root, Vector3(0.6, 0.4, 0.6), pos + Vector3(cos(a) * 1.8, 0.2, sin(a) * 1.8))


# --- Quartermaster, sword, dig site ------------------------------------------------

## The quartermaster's shop: a small timber building whose front is a wide
## window with a counter, the quartermaster resting at it, and behind him
## sacks, provisions, fruit and vegetables, barrels and mugs.
func _shop(npcs: Dictionary) -> void:
	var x0 := SHOP.x
	var x1 := SHOP.y
	var front := CROSS_S
	var depth := 5.0
	var back := front + depth
	var height := 3.6
	var cx := (x0 + x1) * 0.5
	# Walls: back, sides, and the front around the window opening.
	var win := Vector2(3.2, 1.25)
	var sill := 0.95
	var meshy := WORKSHOPS == "meshy" and PM.exists("quartermaster_shop_meshy")
	if meshy:
		_shop_meshy(cx, front)
	else:
		_shop_code(x0, x1, cx, front, depth, back, height, win, sill)
	# On the counter: baskets of fruit and vegetables, mugs.
	var y := sill + (0.015 if meshy else 0.07)
	_counter_goods(cx, front, y)
	G.solid(_root, Vector3(x1 - x0 + 0.3, height, depth + 0.3), Vector3(cx, height * 0.5, front + depth * 0.5))

	# The quartermaster rests on his elbows at the window.
	# (The Meshy shop has a floor, 6 cm up.)
	var qm = G.npc(_root, SilentNpc, "Quartermaster", Vector3(cx, 0.06, front + 0.5) if meshy else Vector3(cx, 0, front + 0.42), 0.0, _look("quartermaster"))
	npcs["quartermaster"] = qm
	# Now and then a cockroach runs along the counter.
	var bug := Node3D.new()
	bug.set_script(Cockroach)
	bug.path_from = Vector3(cx - win.x * 0.5 + 0.05, y + 0.002, front - 0.28)
	bug.path_to = Vector3(cx + win.x * 0.5 - 0.05, y + 0.002, front - 0.3)
	_root.add_child(bug)


## The Meshy shop front (ChatGPT's reference): timber frame, service window,
## 0.95 m counter, propped shutter, shelves and the grain-sheaf sign in one
## model, 6.8 x 3.9 m, facing the street (-Z). Counter top at 0.965 m.
func _shop_meshy(cx: float, front: float) -> void:
	PM.place(_root, "quartermaster_shop_meshy", Vector3(cx, 0, front + 1.0), Vector3(0, PI, 0))
	G.light(_root, Vector3(cx, 2.4, front + 1.6), Color(1.0, 0.78, 0.55), 1.2, 5.0, false)


## The code-built shop: walls, timber frame, counter, shutter, roof, sign and
## the provisions inside.
func _shop_code(x0: float, x1: float, cx: float, front: float, depth: float, back: float, height: float, win: Vector2, sill: float) -> void:
	var plaster: Material = _plaster[1]
	G.box(_root, Vector3(x1 - x0, height, 0.25), Vector3(cx, height * 0.5, back), plaster, false)
	for x in [x0, x1]:
		G.box(_root, Vector3(0.25, height, depth), Vector3(x, height * 0.5, front + depth * 0.5), plaster, false)
	var side_w := (x1 - x0 - win.x) * 0.5
	for sx in [-1.0, 1.0]:
		G.box(_root, Vector3(side_w, height, 0.25), Vector3(cx + sx * (win.x * 0.5 + side_w * 0.5), height * 0.5, front), plaster, false)
	G.box(_root, Vector3(win.x, sill, 0.25), Vector3(cx, sill * 0.5, front), plaster, false)
	var top := sill + win.y
	G.box(_root, Vector3(win.x, height - top, 0.25), Vector3(cx, top + (height - top) * 0.5, front), plaster, false)
	# Timber frame on the front.
	for x in [x0 + 0.08, x1 - 0.08, cx - win.x * 0.5 - 0.08, cx + win.x * 0.5 + 0.08]:
		G.box(_root, Vector3(0.16, height, 0.1), Vector3(x, height * 0.5, front - 0.14), _timber, false)
	G.box(_root, Vector3(x1 - x0, 0.16, 0.1), Vector3(cx, height - 0.08, front - 0.14), _timber, false)
	G.box(_root, Vector3(win.x + 0.3, 0.14, 0.12), Vector3(cx, top + 0.07, front - 0.15), _timber, false)
	# The counter: a thick oak board over the sill.
	var counter := S.get_material("oak", Color(0.72, 0.6, 0.48), 0.8, false)
	G.box(_root, Vector3(win.x + 0.2, 0.07, 0.6), Vector3(cx, sill + 0.035, front - 0.05), counter, false)
	# Shutter propped up as an awning.
	var shutter := P.pivot(_root, Vector3(cx, top + 0.1, front - 0.2), Vector3(0.3, 0, 0))
	G.box(shutter, Vector3(win.x + 0.2, 0.06, 1.3), Vector3(0, 0, -0.65), _wood, false)
	for sx in [-1.0, 1.0]:
		var prop_stick := G.box(_root, Vector3(0.05, 1.5, 0.05), Vector3(cx + sx * (win.x * 0.5 - 0.1), sill + 0.75, front - 0.75), _timber, false)
		prop_stick.rotation.x = 0.55
	# Roof and a sign.
	var roof := G.box(_root, Vector3(x1 - x0 + 0.8, 0.14, depth + 1.0), Vector3(cx, height + 0.45, front + depth * 0.5), _roofs[0], false)
	roof.rotation.x = -0.18
	var sign_arm := G.box(_root, Vector3(0.06, 0.06, 0.9), Vector3(x0 - 0.1, 2.9, front - 0.45), D.iron(), false)
	sign_arm.rotation.y = 0.0
	var sign := G.box(_root, Vector3(0.05, 0.5, 0.7), Vector3(x0 - 0.1, 2.55, front - 0.55), _wood, false)
	sign.rotation.y = 0.0
	G.box(_root, Vector3(0.06, 0.22, 0.22), Vector3(x0 - 0.1, 2.55, front - 0.55), S.get_material("leather", Color(0.6, 0.5, 0.35), 0.4), false)
	# Inside: floor, warm light, shelves of provisions.
	G.box(_root, Vector3(x1 - x0 - 0.3, 0.03, depth - 0.3), Vector3(cx, 0.02, front + depth * 0.5), S.get_material("wood_floor", Color(0.55, 0.45, 0.38), 1.0), false)
	G.box(_root, Vector3(x1 - x0, 0.1, depth), Vector3(cx, height - 0.05, front + depth * 0.5), S.get_material("wood_floor", Color(0.4, 0.33, 0.27), 1.0), false)
	G.light(_root, Vector3(cx, 2.6, front + 2.0), Color(1.0, 0.78, 0.55), 1.4, 6.0, false)
	_provisions_shelf(Vector3(cx - 1.4, 0.0, back - 0.4), 2.2)
	_provisions_shelf(Vector3(cx + 1.5, 0.0, back - 0.4), 1.8)
	for b in [Vector3(x0 + 0.6, 0, front + 1.6), Vector3(x0 + 0.65, 0, front + 2.45), Vector3(x1 - 0.6, 0, front + 3.6)]:
		D.barrel(_root, b, 0.9, b.z > front + 3.0)
	for s in [Vector3(x0 + 0.7, 0, back - 0.9), Vector3(x0 + 1.3, 0, back - 0.7), Vector3(x1 - 0.7, 0, front + 1.5), Vector3(x1 - 1.2, 0, front + 1.3)]:
		D.sack(_root, s, Color(0.72, 0.63, 0.46))
	D.crate(_root, Vector3(x1 - 0.7, 0, front + 2.5), 0.7, 0.2)
	# Mugs hanging inside.
	for i in 4:
		P.item(_root, "tankard_wood", Vector3(cx - 0.6 + i * 0.4, 1.55, back - 0.4), 0.3 * i)


## Baskets of fruit and vegetables and mugs on the counter top at height y.
func _counter_goods(cx: float, front: float, y: float) -> void:
	var basket_r := 0.17
	var b1 := Vector3(cx - 1.15, y, front - 0.05)
	var lip := P.basket(_root, b1, basket_r, 0.12)
	for i in 5:
		P.apple(_root, b1 + Vector3(-0.07 + (i % 3) * 0.07, lip, -0.05 + (i / 3) * 0.08))
	var b2 := Vector3(cx + 1.15, y, front - 0.05)
	lip = P.basket(_root, b2, basket_r, 0.12)
	for i in 4:
		P.onion(_root, b2 + Vector3(-0.06 + (i % 2) * 0.1, lip, -0.05 + (i / 2) * 0.09))
	# Clear in the middle, where he rests his arms.
	P.cabbage(_root, Vector3(cx - 0.78, y + 0.08, front - 0.1))
	P.carrot(_root, Vector3(cx - 0.5, y + 0.02, front - 0.02), 0.4)
	P.carrot(_root, Vector3(cx - 0.46, y + 0.02, front - 0.12), 0.9)
	P.pear(_root, Vector3(cx + 0.8, y + 0.05, front - 0.16))
	P.leek(_root, Vector3(cx + 0.85, y + 0.02, front + 0.06), 0.3)
	P.item(_root, "tankard_wood", Vector3(cx + 0.5, y, front - 0.17), 0.6)
	P.item(_root, "tankard_wood", Vector3(cx + 0.62, y, front - 0.02), 2.0)
	P.item(_root, "cup_clay", Vector3(cx + 0.4, y, front - 0.04))


## Open shelves against the shop's back wall (fronts face -Z): sacks of
## grain, crocks, cheeses, loaves, apples and onions, hanging sausages.
func _provisions_shelf(pos: Vector3, width: float) -> void:
	var oak := S.get_material("wood_dark", Color(0.6, 0.48, 0.38), 0.8, false)
	for sx in [-1.0, 1.0]:
		G.box(_root, Vector3(0.06, 2.1, 0.45), pos + Vector3(sx * width * 0.5, 1.05, 0), oak, false)
	var crock := G.mat(Color(0.55, 0.38, 0.26), 0.0, 0.0, 0.6)
	for i in 3:
		var y := 0.45 + i * 0.6
		G.box(_root, Vector3(width, 0.04, 0.45), pos + Vector3(0, y, 0), oak, false)
		var x := -width * 0.5 + 0.18
		var k := 0
		while x < width * 0.5 - 0.18:
			var at := pos + Vector3(x, y + 0.02, -0.02)
			match (k + i) % 5:
				0:
					D.sack(_root, at + Vector3(0, 0, 0.04), Color(0.74, 0.65, 0.48))
					x += 0.2
				1:
					G.cylinder(_root, 0.09, 0.2, at + Vector3(0, 0.1, 0), crock, 0.07)
				2:
					P.cheese(_root, at)
				3:
					P.bread(_root, at, 0.3)
				4:
					var lip := P.basket(_root, at, 0.13, 0.1)
					for j in 3:
						if i == 1:
							P.onion(_root, at + Vector3(-0.04 + j * 0.04, lip, 0))
						else:
							P.apple(_root, at + Vector3(-0.04 + j * 0.04, lip, 0))
			x += 0.3
			k += 1
	P.sausages(_root, pos + Vector3(-width * 0.25, 2.1, -0.1), 4)
	P.ham(_root, pos + Vector3(width * 0.25, 2.1, -0.1))


## The envoy's sword, leaning against a barrel by the shop. Returns the
## pickup (prop.gd: emits `used`).
func _sword(pos: Vector3) -> StaticBody3D:
	D.barrel(_root, pos + Vector3(0.0, 0, -0.1), 0.9)
	var pickup := StaticBody3D.new()
	pickup.set_script(PropScript)
	pickup.prompt = "Take your sword"
	pickup.name = "SwordPickup"
	pickup.position = pos + Vector3(-0.38, 0, -0.38)
	_root.add_child(pickup)
	var s := H.sword(pickup, Vector3(0, 0.53, 0), 0.0, 1.0)
	s.rotation = Vector3(0.0, 0.6, -0.22)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.35, 1.1, 0.35)
	cs.shape = bs
	cs.position.y = 0.55
	pickup.add_child(cs)
	return pickup


## Build a continuous cut through tilted beds. The centre bay starts above
## the lintel; both jambs share their vertices with the flanking banks.
func _cut_hillside(half: float) -> void:
	var columns := PackedFloat32Array([-36, -29, -23, -18, -14, -11, -8.6, -7.2, -5.4, -3.8, -2.7, -half, half, 2.5, 4.1, 5.3, 7.5, 9.4, 12, 15, 19, 24, 31, 36])
	# Each pair is setback and height, in metres. Short outward steps form
	# the broken lips of the exposed shale beds.
	var section := PackedVector2Array([Vector2(-0.48,-0.4), Vector2(-0.12,0.65),
		Vector2(0.28,1.25), Vector2(0.09,1.43), Vector2(0.42,2.25),
		Vector2(0.15,2.43), Vector2(0.34,3.26), Vector2(0.78,3.56),
		Vector2(0.53,3.82), Vector2(1.0,4.6), Vector2(2.2,5.2),
		Vector2(4.8,6.4), Vector2(8.7,7.4), Vector2(16,6.9), Vector2(30,0.0)])
	var shades := [Color("#876d53"), Color("#817463"), Color("#554e45"),
		Color("#958b76"), Color("#524c44"), Color("#8b8374"), Color("#645c51"),
		Color("#555248"), Color("#948b78"), Color("#78694e"), Color("#806f50"),
		Color("#68664a"), Color("#606046"), Color("#585940")]
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.albedo_color = Color(0.68, 0.65, 0.61)
	var noise := FastNoiseLite.new()
	noise.seed = 83
	noise.frequency = 0.035
	var grain := NoiseTexture2D.new()
	grain.width = 256
	grain.height = 256
	grain.noise = noise
	grain.seamless = true
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.48, 0.42, 0.35), Color(0.98, 0.96, 0.86)])
	grain.color_ramp = ramp
	material.albedo_texture = grain
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3(0.47, 0.95, 0.58)
	material.roughness = 1.0
	var points := PackedVector3Array()
	for z in columns:
		var away := smoothstep(half, 5.5, absf(z))
		for row in section.size():
			var profile := section[row]
			var upper := smoothstep(3.26, 6.4, profile.y)
			var dip := (0.48 * sin(z * 0.57) + 0.27 * sin(z * 1.48)) * away
			var crest := 1.25 * cos(z * 0.28 + 1.0) + 0.65 * sin(z * 0.65)
			var x := profile.x + away * (0.42 * sin(z * 1.48 + row * 0.16) + 0.30 * cos(z * 0.39))
			var y := profile.y + dip * smoothstep(-0.4, 1.0, profile.y) + upper * crest
			points.append(Vector3(HILL_X + x, y, CROSS_Z + z))
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	for col in range(columns.size() - 1):
		for row in range(section.size() - 1):
			if columns[col] == -half and row < 6:
				continue
			var a := col * section.size() + row
			var b := a + section.size()
			var shade: Color = shades[row]
			for index in [a, a + 1, b, b, a + 1, b + 1]:
				face.set_color(shade.darkened(0.06 * (1.0 + sin(col * 2.71))))
				face.add_vertex(points[index])
	face.generate_normals()
	var hill := MeshInstance3D.new()
	hill.name = "CutHillside"
	hill.mesh = face.commit()
	hill.material_override = material
	_root.add_child(hill)
	hill.create_trimesh_collision()
	# Broken shale plates interrupt the long beds. The excavated fragments
	# reappear as smaller pieces on the spoil heap across from the desk.
	var chips := SurfaceTool.new()
	chips.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 914
	for i in 72:
		var z := rng.randf_range(-17.0, 17.0)
		if absf(z) < half + 0.75:
			continue
		var level := rng.randi_range(0, 2)
		var y: float = [0.3, 1.42, 2.44][level] + 0.48 * sin(z * 0.57) + 0.27 * sin(z * 1.48)
		var x := 0.38 + 0.3 * cos(z * 0.39) + 0.42 * sin(z * 1.48 + level * 0.45)
		if level == 0:
			x -= 0.85
			y = 0.02
		_shale_piece(chips, Vector3(HILL_X + x, y, CROSS_Z + z), Vector3(rng.randf_range(0.24, 0.57), rng.randf_range(0.12, 0.39), rng.randf_range(0.36, 1.12)), rng)
	for i in 85:
		var angle := rng.randf() * TAU
		var radius := sqrt(rng.randf())
		var offset := Vector3(2.05 * radius * cos(angle), 0.78 * sqrt(1.0 - radius * radius), 1.65 * radius * sin(angle))
		var scale := rng.randf_range(0.1, 0.37)
		_shale_piece(chips, Vector3(HILL_X - 3.0, 0, CROSS_Z + 6.5) + offset, Vector3(scale, scale * 0.48, scale * 0.8), rng)
	chips.generate_normals()
	var scree := MeshInstance3D.new()
	scree.mesh = chips.commit()
	scree.material_override = material
	_root.add_child(scree)


func _shale_piece(surface: SurfaceTool, center: Vector3, radii: Vector3, rng: RandomNumberGenerator) -> void:
	var rim := PackedVector3Array()
	var yaw := rng.randf() * TAU
	for i in 6:
		var a := yaw + i * TAU / 6.0
		rim.append(center + Vector3(cos(a) * radii.x, rng.randf_range(-0.25, 0.25) * radii.y, sin(a) * radii.z) * rng.randf_range(0.72, 1.15))
	var top := center + Vector3(-0.12 * radii.x, radii.y, 0.1 * radii.z)
	var bottom := center - Vector3(0, radii.y, 0)
	var shade := Color("#786f60").darkened(rng.randf_range(0.03, 0.32))
	for i in rim.size():
		var j := (i + 1) % rim.size()
		for vertex in [top, rim[i], rim[j], bottom, rim[j], rim[i]]:
			surface.set_color(shade)
			surface.add_vertex(vertex)


## The dig: a hill of rock with a timbered mine entrance going down, a torch
## inside; on the entrance's left a table (big open book, quill and inkwell)
## and the Foreman on his chair.
func _dig_site(npcs: Dictionary) -> Node3D:
	var rock := S.get_material("mud", Color(0.62, 0.6, 0.57), 3.0)
	var earth := S.get_material("mud", Color(0.6, 0.52, 0.44), 2.0)
	var mouth_z := CROSS_Z
	var half := 1.5
	var tunnel_end := HILL_X + 12.0
	var drop := 2.6
	_cut_hillside(half)
	# Solid rock lining behind the cut and below yard level.
	for side in [-1.0, 1.0]:
		G.box(_root, Vector3(12.5, 6.6, 0.55), Vector3(HILL_X + 6.2, 0.2, mouth_z + side * (half + 0.27)), rock)
	# Tunnel floor: a ramp down into the hill, then level.
	var ramp_len := 8.0
	var ang := atan2(drop, ramp_len)
	var ramp := G.box(_root, Vector3(ramp_len / cos(ang) + 0.2, 0.2, half * 2.0), Vector3(HILL_X + ramp_len * 0.5, -drop * 0.5 - 0.1, mouth_z), earth)
	ramp.rotation.z = -ang
	G.box(_root, Vector3(tunnel_end - HILL_X - ramp_len + 0.4, 0.2, half * 2.0), Vector3((HILL_X + ramp_len + tunnel_end) * 0.5, -drop - 0.1, mouth_z), earth)
	# Under the tunnel: rock, so nothing shows through.
	G.box(_root, Vector3(tunnel_end - HILL_X, 4.0, half * 2.0 + 0.4), Vector3((HILL_X + tunnel_end) * 0.5, -drop - 2.2, mouth_z), rock, false)
	# Walls of the tunnel (rock masses already make them); a ceiling.
	G.box(_root, Vector3(tunnel_end - HILL_X, 0.4, half * 2.0), Vector3((HILL_X + tunnel_end) * 0.5, 3.0, mouth_z), rock, false)
	G.box(_root, Vector3(0.4, 6.8, half * 2.0 + 0.1), Vector3(tunnel_end, 0.0, mouth_z), rock)
	# Timber sets along the tunnel, stepping down with the floor.
	var oak := S.get_material("oak_v", Color(0.5, 0.42, 0.34), 1.2).duplicate() as StandardMaterial3D
	oak.normal_scale = 0.32
	for i in 6:
		var x := HILL_X + 0.2 + i * 2.0
		var floor_y := -minf(x - HILL_X, ramp_len) * tan(ang)
		var ceiling := 2.8
		for sz in [-1.0, 1.0]:
			G.box(_root, Vector3(0.22, ceiling - floor_y, 0.22), Vector3(x, (ceiling + floor_y) * 0.5, mouth_z + sz * (half - 0.15)), oak, false)
		G.box(_root, Vector3(0.24, 0.24, half * 2.0), Vector3(x, ceiling - 0.12, mouth_z), oak, false)
	# Heavier frame at the mouth: the Meshy portal, or the code-built one.
	if WORKSHOPS == "meshy" and PM.exists("mine_portal_meshy"):
		_portal_meshy(mouth_z, half)
	else:
		_portal_code(mouth_z, half, oak)
	# The torch inside, and a lantern glow further down.
	G.torch(_root, Vector3(HILL_X + 2.6, 1.2, mouth_z - half + 0.02), Vector3(0, 0, 1), 2.4, 8.0, true)
	G.light(_root, Vector3(tunnel_end - 1.5, -drop + 1.8, mouth_z), Color(1.0, 0.6, 0.3), 1.2, 5.0, false, 0.2)
	# Spoil heap, a barrow, picks and props outside.
	# Spoil heap: sized just under the shale chips that _cut_hillside scatters over it.
	P.ellipsoid(_root, Vector3(HILL_X - 3.0, 0.0, mouth_z + 6.5), Vector3(1.95, 0.72, 1.55), rock)
	G.solid(_root, Vector3(3.2, 1.0, 2.6), Vector3(HILL_X - 3.0, 0.5, mouth_z + 6.5))
	for i in 3:
		var pick := P.pivot(_root, Vector3(HILL_X - 0.5, 0.0, mouth_z + 2.2 + i * 0.35), Vector3(0, 0, -0.25))
		G.cylinder(pick, 0.025, 1.0, Vector3(0, 0.5, 0), oak)
		var head := G.box(pick, Vector3(0.5, 0.05, 0.05), Vector3(0, 1.0, 0), D.iron(), false)
		head.rotation.z = 0.1
	D.crate(_root, Vector3(HILL_X - 1.0, 0, mouth_z + 4.0), 0.7, 0.3)
	D.barrel(_root, Vector3(HILL_X - 1.0, 0, mouth_z + 4.9))
	G.torch(_root, Vector3(HILL_X - 0.3, 2.3, mouth_z - half - 0.25), Vector3(-1, 0, 0), 1.0, 5.0, false)

	# The Foreman's table and chair, on the left of the entrance.
	var table := Vector3(HILL_X - 2.4, 0, mouth_z - 3.4)
	F.joined_table(_root, table, Vector3(1.5, 0.78, 0.8), PI * 0.5)
	var chair := table + Vector3(0.95, 0, 0)
	F.chair(_root, chair, PI * 0.5)
	var top := table + Vector3(0, 0.78, 0)
	_open_book(top + Vector3(0.05, 0, 0.1))
	P.inkwell_and_quill(_root, top + Vector3(-0.05, 0, -0.45))
	P.candle_holder(_root, top + Vector3(0.2, 0, 0.55))
	var foreman = G.npc(_root, SilentNpc, "Foreman", chair + Vector3(-0.05, -0.14, 0), PI * 0.5, _look("foreman"))
	foreman.seated = true
	foreman.speaker_name = "Foreman"
	foreman.dialogue_id = "foreman"
	npcs["foreman"] = foreman

	var gate := Node3D.new()
	gate.set_script(DigEntrance)
	gate.position = Vector3(HILL_X, 0, mouth_z)
	gate.half_width = half
	_root.add_child(gate)
	return gate


## The Meshy timber portal (ChatGPT's reference): two hewn posts, a lintel,
## knee braces and a lantern hook, opening 2.76 m wide and 3.4 m high,
## standing in front of the cut face with the hook toward the yard.
func _portal_meshy(mouth_z: float, half: float) -> void:
	PM.place(_root, "mine_portal_meshy", Vector3(HILL_X - 0.1, 0, mouth_z), Vector3(0, -PI * 0.5, 0))
	for sz in [-1.0, 1.0]:
		G.solid(_root, Vector3(0.7, 3.4, 0.6), Vector3(HILL_X - 0.1, 1.7, mouth_z + sz * (half + 0.15)))


## The code-built mine-mouth frame: posts, lintel, knee braces and pegs.
func _portal_code(mouth_z: float, half: float, oak: Material) -> void:
	for sz in [-1.0, 1.0]:
		G.box(_root, Vector3(0.32, 3.3, 0.32), Vector3(HILL_X - 0.1, 1.65, mouth_z + sz * (half + 0.05)), oak, false)
	G.box(_root, Vector3(0.36, 0.36, half * 2.0 + 0.9), Vector3(HILL_X - 0.1, 3.3, mouth_z), oak, false)
	# Short knee braces and pegged joints catch the light at the threshold.
	var crossgrain := S.get_material("oak", Color(0.59, 0.47, 0.32), 1.0, false)
	for side in [-1.0, 1.0]:
		var brace := G.box(_root, Vector3(0.24, 0.20, 0.89), Vector3(HILL_X - 0.13, 2.92, mouth_z + side * 1.18), crossgrain, false)
		brace.rotation.x = side * PI * 0.25
		for y in [2.64, 3.30]:
			var peg := G.cylinder(_root, 0.05, 0.08, Vector3(HILL_X - 0.28, y, mouth_z + side * 1.50), crossgrain)
			peg.rotation.z = PI * 0.5


## A big ledger lying open: two page blocks tilted up from the spine.
func _open_book(pos: Vector3) -> void:
	var cover := S.get_material("leather", Color(0.42, 0.18, 0.12), 0.4)
	var paper := G.mat(Color(0.9, 0.85, 0.72), 0.0, 0.0, 0.95)
	var ink := G.mat(Color(0.15, 0.12, 0.1), 0.0, 0.0, 0.9)
	var book := P.pivot(_root, pos, Vector3(0, PI * 0.5 + 0.15, 0))
	for s in [-1.0, 1.0]:
		var half := P.pivot(book, Vector3.ZERO, Vector3(0, 0, s * 0.08))
		G.box(half, Vector3(0.3, 0.012, 0.42), Vector3(s * 0.15, 0.006, 0), cover, false)
		G.box(half, Vector3(0.28, 0.03, 0.39), Vector3(s * 0.145, 0.027, 0), paper, false)
		for l in 9:
			G.box(half, Vector3(0.2, 0.001, 0.006), Vector3(s * 0.15, 0.043, -0.15 + l * 0.035), ink, false)


func _dressing() -> void:
	# Barrels, crates and sacks along the street fronts.
	var spots := [
		["barrel", Vector3(-3.5, 0, KEEP_Z + 12.0)], ["crate", Vector3(3.5, 0, KEEP_Z + 14.5)], ["sack", Vector3(3.4, 0, KEEP_Z + 15.3)],
		["barrel", Vector3(-3.5, 0, -31.0)], ["barrel", Vector3(-3.45, 0, -31.8)], ["crate", Vector3(-33.5, 0, CROSS_N + 0.6)],
		["sack", Vector3(-34.5, 0, CROSS_S - 0.6)], ["barrel", Vector3(-19.5, 0, CROSS_N + 0.5)], ["crate", Vector3(6.5, 0, CROSS_N + 0.5)],
		["sack", Vector3(7.2, 0, CROSS_N + 0.5)], ["barrel", Vector3(24.0, 0, CROSS_S - 0.5)], ["crate", Vector3(25.0, 0, CROSS_N + 0.6)],
	]
	for s in spots:
		match s[0]:
			"barrel":
				D.barrel(_root, s[1], 0.9, _rng.randf() < 0.3)
			"crate":
				D.crate(_root, s[1], 0.65, _rng.randf_range(-0.4, 0.4))
			"sack":
				D.sack(_root, s[1])
		G.solid(_root, Vector3(0.7, 0.9, 0.7), s[1] + Vector3(0, 0.45, 0))
	_cart(_root, Vector3(3.0, 0, KEEP_Z + 19.0), 0.1, false)
	G.solid(_root, Vector3(1.4, 1.2, 2.4), Vector3(3.0, 0.6, KEEP_Z + 19.0))
	_cart(_root, Vector3(31.0, 0, -15.8), PI * 0.5 + 0.2, true)
	G.solid(_root, Vector3(2.4, 1.2, 1.4), Vector3(31.0, 0.6, -15.8))
	# Fences closing the dig yard.
	var fence := S.get_material("wood_dark", Color(0.6, 0.52, 0.42), 1.0)
	for run in [[Vector3(28.0, 0, -34.0), Vector3(HILL_X - 1.0, 0, -34.0)], [Vector3(28.0, 0, -14.0), Vector3(HILL_X - 1.0, 0, -14.0)],
			[Vector3(28.0, 0, -34.0), Vector3(28.0, 0, CROSS_N)], [Vector3(28.0, 0, CROSS_S), Vector3(28.0, 0, -14.0)]]:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var n := int(a.distance_to(b) / 1.2)
		for k in n + 1:
			G.box(_root, Vector3(0.1, 1.3, 0.1), a.lerp(b, float(k) / n) + Vector3(0, 0.65, 0), fence, false)
		for y in [0.5, 1.05]:
			var rail := G.box(_root, Vector3(0.06, 0.08, a.distance_to(b)), (a + b) * 0.5 + Vector3(0, y, 0), fence, false)
			rail.rotation.y = atan2(b.x - a.x, b.z - a.z)
	# Banners on the keep side of the road.
	for sx in [-1.0, 1.0]:
		H.standard(_root, Vector3(sx * 3.6, 0, KEEP_Z + 4.0), PI * 0.5 - sx * PI * 0.5)
