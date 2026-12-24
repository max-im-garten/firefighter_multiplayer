class_name Water
extends MultiMeshInstance3D
## Water in flight. Every computer works out all drops alone. Only on the host they put out fire, and they only push the player of this computer.

const MAX: int = 1400
const GRAVITY: float = 9.8
const LIFE: float = 5.0 ## a steep jet at full strength is in the air for 4 seconds

var world: World
var _p: PackedVector3Array = []
var _v: PackedVector3Array = []
var _t: PackedFloat32Array = []
var _size: PackedFloat32Array = []
var _power: PackedFloat32Array = []
var _by: PackedInt32Array = [] ## who holds the hose, they are not hit
var _flow: PackedInt32Array = []
var _real: bool = false
var _seed: PackedFloat32Array = []
var _query := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 60, 120))
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	_query.collision_mask = 7
	Style.changed.connect(_look)
	_look()


func _look() -> void:
	_real = Style.real()
	multimesh.instance_count = 0
	multimesh.mesh = Style.drop_mesh()
	multimesh.instance_count = MAX
	for i in MAX:
		multimesh.set_instance_custom_data(i, Color(randf(), 0, 0, 0))
	multimesh.visible_instance_count = 0
	material_override = Style.fx("water")


func drop(pos: Vector3, vel: Vector3, power: float, by: int, flow: int) -> void:
	if _p.size() >= MAX:
		return
	_p.append(pos)
	_v.append(vel)
	_t.append(LIFE)
	_power.append(power)
	_by.append(by)
	_flow.append(flow)
	_seed.append(randf())
	_size.append(randf_range(0.7, 1.25) * [0.05, 0.06, 0.075][clampi(flow, 0, 2)])


## A jet for this moment: n drops spread over the time step, so that the jet has no gaps
func jet(pos: Vector3, dir: Vector3, f: Dictionary, n: int, dt: float, by: int, flow: int, boost: float = 1.0) -> void:
	for k in n:
		var stray: Vector3 = Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * f.spread * 0.6
		var v: Vector3 = (dir + stray).normalized() * f.speed * boost * randf_range(0.95, 1.04)
		drop(pos + v * dt * randf(), v, f.power, by, flow)


func _physics_process(dt: float) -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var host: bool = Net.is_host()
	var i: int = 0
	while i < _p.size():
		var a: Vector3 = _p[i]
		var v: Vector3 = _v[i]
		v.y -= GRAVITY * dt
		var b: Vector3 = a + v * dt
		_v[i] = v
		_t[i] -= dt
		_query.from = a
		_query.to = b
		var gone: bool = _t[i] <= 0.0 or b.y < -2.0
		if not gone:
			var hit: Dictionary = space.intersect_ray(_query)
			if hit:
				gone = _land(i, hit, v, host)
		if gone:
			_remove(i)
		else:
			_p[i] = b
			i += 1
	var n: int = _p.size()
	for k in n: # drops are stretched along their way
		var d: Vector3 = _v[k]
		var l: float = maxf(d.length(), 0.1)
		var y: Vector3 = d / l
		var x: Vector3 = y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
		if _real: # long streaks that overlap, so that they become one jet
			var age: float = LIFE - _t[k]
			multimesh.set_instance_transform(k, Transform3D(Basis(x, y, x.cross(y)), _p[k]))
			multimesh.set_instance_custom_data(k, Color(_seed[k], age, _size[k] * 0.85, l * 0.030 * minf(1.0, age * 6.0 + 0.3)))
			if age > 0.15 and randf() < dt * 1.1:
				world.fx.puff("mist", _p[k], d * 0.55, Color(0.9, 0.95, 1.0))
			continue
		var s: float = _size[k] * minf(1.0, (LIFE - _t[k]) * 9.0 + 0.35)
		multimesh.set_instance_transform(k, Transform3D(Basis(x * s, y * s * (2.0 + l * 0.40), x.cross(y) * s), _p[k]))
	multimesh.visible_instance_count = n


func _remove(i: int) -> void:
	var l: int = _p.size() - 1
	for a: Variant in [_p, _v, _t, _size, _power, _by, _flow, _seed]:
		a[i] = a[l]
	_p.resize(l)
	_v.resize(l)
	_t.resize(l)
	_size.resize(l)
	_power.resize(l)
	_by.resize(l)
	_flow.resize(l)
	_seed.resize(l)


func _land(i: int, hit: Dictionary, v: Vector3, host: bool) -> bool:
	var body: Object = hit.collider
	var p: Vector3 = hit.position
	if body.has_meta("peer"):
		var peer: int = body.get_meta("peer")
		if peer == _by[i] and _t[i] > LIFE - 0.25:
			return false
		if peer == Net.id() and Net.playing:
			world.player.splashed(v, _power[i], _flow[i])
		elif Net.playing:
			world.people.splashed(peer)
	elif body.has_meta("npc"):
		if host:
			body.get_meta("npc").splashed(_flow[i])
	else:
		var hot: bool = false
		if host:
			hot = world.sim.douse(p, _power[i])
			world.level.watered(p, _flow[i])
		else:
			hot = world.sim.heat_at(p) > 0.05
		if hot and randf() < 0.22:
			world.fx.puff("steam", p, Vector3(randf_range(-0.6, 0.6), 1.5, randf_range(-0.6, 0.6)), Color(0.93, 0.95, 1.0))
	if hit.normal.y > 0.8:
		world.puddles.wet(p, 0.03)
	if _real and randf() < 0.5: # a cloud of fine spray where the jet hits
		world.fx.puff("mist", p + hit.normal * 0.1, hit.normal * 1.4 + Vector3(randf_range(-1.2, 1.2), randf_range(0.2, 1.4), randf_range(-1.2, 1.2)), Color(0.95, 0.98, 1.0))
	if randf() < 0.45:
		var n: Vector3 = hit.normal
		world.fx.puff("splash", p + n * 0.04, n * 1.6 + Vector3(randf_range(-1.6, 1.6), randf_range(0.6, 2.4), randf_range(-1.6, 1.6)), Color(0.62, 0.86, 1.0))
	return true
