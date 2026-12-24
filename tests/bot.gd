class_name Bot
extends RefCounted
## Plays through the player of this computer: walks, looks, presses E, aims the jet in a curve

var p: Player
var w: World
var goal: Vector3
var walk: bool = false
var look_at: Variant = null
var _aim_t: float = 0.0
var _spot: int = -1


func _init(player: Player) -> void:
	p = player
	w = p.world
	p.bot = tick


func go(to: Vector3) -> void:
	goal = to
	walk = true


func there(r: float = 0.6) -> bool:
	return Vector2(goal.x - p.global_position.x, goal.z - p.global_position.z).length() < r


func tick(_pl: Player, dt: float) -> void:
	p.move_in = Vector2.ZERO
	p.frozen = false
	if look_at != null:
		var d: Vector3 = look_at - (p.global_position + Vector3.UP * 1.4)
		turn(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()), dt)
	if walk and not there(0.3):
		var d: Vector3 = Basis(Vector3.UP, -p.yaw) * (goal - p.global_position)
		p.move_in = Vector2(d.x, d.z).normalized()
		if look_at == null:
			var g: Vector3 = goal - p.global_position
			turn(atan2(-g.x, -g.z), 0.0, dt)


## A person turns at about this speed
func turn(yaw: float, pitch: float, dt: float) -> void:
	p.yaw = rotate_toward(p.yaw, yaw, dt * 4.0)
	p.pitch = move_toward(p.pitch, pitch, dt * 2.5)


## Presses E if the text fits
func press(text: String) -> bool:
	p._find_acts(w.hoses.held_by(Net.id()))
	for a: Player.Act in [p.act, p.held]:
		if a and a.text.begins_with(text):
			a.run.call()
			return true
	return false


## Points the jet at the worst spot of this area. False when nothing is hot any more
func fight(area: int, flow: int, dt: float, skill: float = 0.12) -> bool:
	_aim_t -= dt
	var sim: FireSim = w.sim
	if _aim_t <= 0.0 or _spot < 0 or (sim.burn[_spot] <= 0.0 and sim.glow[_spot] <= 0.0):
		_aim_t = 0.9
		_spot = -1
		var best: float = 1e9
		for i in sim.pos.size():
			if sim.area[i] == area and (sim.burn[i] > 0.0 or sim.glow[i] > 0.0):
				var s: float = sim.pos[i].distance_to(p.global_position) + randf() * 1.5 - sim.burn[i] * 2.0
				if s < best:
					best = s
					_spot = i
	if _spot < 0:
		return false
	var from: Vector3 = p.muzzle().origin
	var d: Vector3 = sim.pos[_spot] - from
	var x: float = Vector2(d.x, d.z).length()
	var v: float = Tune.FLOW[flow].speed
	var root: float = pow(v, 4) - 9.8 * (9.8 * x * x + 2.0 * d.y * v * v)
	var pitch: float = atan((v * v - sqrt(maxf(root, 0.0))) / (9.8 * maxf(x, 0.1)))
	if area < 3 and d.y > 3.0 and root > 0.0: # up on a tower: come down from above
		pitch = atan((v * v + sqrt(root)) / (9.8 * maxf(x, 0.1)))
	look_at = null
	turn(atan2(-d.x, -d.z) + randfn(0, skill) * 0.3, pitch + randfn(0, skill) * 0.3, dt)
	return true
