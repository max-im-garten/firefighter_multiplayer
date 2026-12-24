class_name Fx
extends MultiMeshInstance3D
## Smoke, steam, spray, sparks and ash: one pool of soft little pictures for everything, drawn from back to front

const MAX: int = 1500
## life, size at the start, size at the end, pull (up is positive), slows down,
## look = what the shader draws, lit = how much the fire shines on it, wind = how much it drifts
const KINDS: Dictionary = {
	smoke = {life = 8.0, a = 0.35, b = 3.3, pull = 0.62, drag = 0.26, look = 0, lit = 1.0, wind = 0.5},
	steam = {life = 2.2, a = 0.18, b = 1.05, pull = 0.9, drag = 1.3, look = 1, lit = 0.15, wind = 0.6},
	splash = {life = 0.55, a = 0.12, b = 0.55, pull = -7.0, drag = 1.5, look = 2, lit = 0.0, wind = 0.1},
	spark = {life = 2.0, a = 0.035, b = 0.022, pull = 0.9, drag = 0.4, look = 3, lit = 0.0, wind = 1.4},
	ash = {life = 2.2, a = 0.05, b = 0.04, pull = -1.6, drag = 1.2, look = 4, lit = 0.0, wind = 0.6},
	dust = {life = 0.7, a = 0.1, b = 0.3, pull = 0.2, drag = 3.0, look = 5, lit = 0.0, wind = 0.2},
	wisp = {life = 3.2, a = 0.07, b = 0.42, pull = 0.35, drag = 0.6, look = 1, lit = 0.1, wind = 0.4},
	mist = {life = 1.1, a = 0.12, b = 0.8, pull = -1.5, drag = 1.6, look = 5, lit = 0.0, wind = 0.5},
}

var _p: PackedVector3Array = []
var _v: PackedVector3Array = []
var _t: PackedFloat32Array = []
var _k: Array[Dictionary] = []
var _s: PackedFloat32Array = []
var _c: PackedColorArray = []
var _seed: PackedFloat32Array = []
var _next: int = 0
var _top: int = 0 ## none used above this


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = Style.picture_mesh()
	multimesh.instance_count = MAX
	multimesh.visible_instance_count = 0
	material_override = Style.fx("puff")
	custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 60, 120))
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	_p.resize(MAX)
	_v.resize(MAX)
	_t.resize(MAX)
	_s.resize(MAX)
	_c.resize(MAX)
	_seed.resize(MAX)
	for i in MAX:
		_k.append(KINDS.smoke)


func puff(kind: String, pos: Vector3, vel: Vector3, color: Color, size: float = 1.0) -> void:
	var i: int = _next
	_next = (_next + 1) % MAX
	_top = maxi(_top, i + 1)
	_p[i] = pos
	_v[i] = vel
	_k[i] = KINDS[kind]
	_t[i] = _k[i].life * randf_range(0.75, 1.15)
	_s[i] = size
	_c[i] = color
	_seed[i] = randf()


func burst(kind: String, pos: Vector3, n: int, speed: float, color: Color, size: float = 1.0) -> void:
	for i in n:
		puff(kind, pos, Vector3(randf_range(-1, 1), randf_range(0.1, 1.2), randf_range(-1, 1)) * speed, color, size * randf_range(0.7, 1.3))


static func smoke_color(dark: float) -> Color:
	return Color(0.72, 0.66, 0.61).lerp(Color(0.27, 0.24, 0.23), dark)


func _process(dt: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if not cam:
		return
	var eye: Vector3 = cam.global_position
	var ahead: Vector3 = -cam.global_basis.z
	var now: float = Time.get_ticks_msec() / 1000.0
	var order: PackedInt64Array = [] # distance and number in one value: sorts much faster than a function of our own
	var used: int = 0
	for i in _top:
		if _t[i] <= 0.0:
			continue
		used = i + 1
		_t[i] -= dt
		var k: Dictionary = _k[i]
		var v: Vector3 = _v[i]
		var p: Vector3 = _p[i]
		v.y += k.pull * dt
		v *= maxf(0.0, 1.0 - k.drag * dt)
		# wind, and slow whirls so that no two clouds take the same way
		v.x += (0.55 + 0.9 * sin(p.y * 0.9 + now * 0.7 + _seed[i] * 3.0)) * k.wind * dt
		v.z += 0.9 * sin(p.y * 1.1 - now * 0.6 + _seed[i] * 5.0) * k.wind * dt
		_v[i] = v
		p += v * dt
		_p[i] = p
		var far: float = (p - eye).dot(ahead)
		if far > 0.05:
			order.append(((100000 - int(minf(far, 900.0) * 100.0)) << 12) | i)
	_top = used
	order.sort()
	var n: int = 0
	for o: int in order:
		var i: int = o & 4095
		var k: Dictionary = _k[i]
		var age: float = 1.0 - clampf(_t[i] / k.life, 0.0, 1.0)
		var s: float = lerpf(k.a, k.b, 1.0 - (1.0 - age) * (1.0 - age)) * _s[i]
		multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * s), _p[i]))
		multimesh.set_instance_color(n, _c[i])
		multimesh.set_instance_custom_data(n, Color(k.look, _seed[i], age, k.lit * exp(-age * 7.0)))
		n += 1
	multimesh.visible_instance_count = n
