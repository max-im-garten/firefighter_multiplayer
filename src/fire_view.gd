class_name FireView
extends Node3D
## How the fire looks and sounds: a flame per burning spot, black and wet surfaces, smoke, light. The rules are in FireSim.

class Piece:
	var mesh: MeshInstance3D
	var body: StaticBody3D
	var spots: PackedInt32Array
	var gone: bool = false
	var last: Vector3 = Vector3(-1, -1, -1)

var world: World
var sim: FireSim
var pieces: Array[Piece] = []
var _flames: MultiMeshInstance3D
var _lights: Array[OmniLight3D] = []
var _sounds: Array[AudioStreamPlayer3D] = []
var _phase: PackedFloat32Array = []
var _shown: PackedFloat32Array = [] ## smooth flame size
var _size: PackedFloat32Array = []
var _shift: PackedVector3Array = []
var _turn: int = 0
var _haze: Array[MeshInstance3D] = []
var _said: float = 0.0
var _burning: float = 0.0


func _ready() -> void:
	_flames = MultiMeshInstance3D.new()
	_flames.multimesh = MultiMesh.new()
	_flames.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_flames.multimesh.use_custom_data = true
	_flames.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 60, 120))
	_flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flames)
	for i in 3:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.55, 0.2)
		l.omni_range = 9.0
		l.light_energy = 0.0
		add_child(l)
		_lights.append(l)
		_sounds.append(Snd.loop("fire", l))
		var h := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(9, 8)
		h.mesh = q
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(h)
		_haze.append(h)
	Style.changed.connect(_look)


## Something that burns: a box, divided into spots
func piece(parent: Node3D, size: Vector3, pos: Vector3, color: Color, kind: String, area: int, rot: Vector3 = Vector3.ZERO) -> Piece:
	var p := Piece.new()
	p.mesh = Geo.part(parent, Geo.box(size, 0.025), pos, color, "burn", rot)
	p.body = Geo.wall(parent, size, pos, rot, 2)
	var n := Vector3i((size / FireSim.SIZE).round()).max(Vector3i.ONE)
	for x in n.x:
		for y in n.y:
			for z in n.z:
				var local: Vector3 = (Vector3(x, y, z) + Vector3.ONE * 0.5) / Vector3(n) * size - size * 0.5
				p.spots.append(sim.add(p.mesh.global_transform * local, kind, area))
	pieces.append(p)
	return p


func ready_to_burn() -> void:
	sim.link()
	_phase.resize(sim.pos.size())
	_shown.resize(sim.pos.size())
	for i in _phase.size():
		_phase[i] = randf()
		_size.append(0.55 + 1.0 * pow(randf(), 2.2))
		_shift.append(Vector3(randf_range(-0.16, 0.16), randf_range(-0.12, 0.1), randf_range(-0.16, 0.16)))
	sim.happened.connect(_on_happened)
	_look()


func _look() -> void:
	var m: MultiMesh = _flames.multimesh
	m.instance_count = 0
	m.mesh = Style.flame_mesh()
	m.instance_count = maxi(1, sim.pos.size())
	_flames.material_override = Style.fx("flame")
	for h in _haze: # each fire needs its own strength
		h.visible = false
		h.material_override = Style.fx("haze").duplicate() if Style.real() else null
	for p in pieces:
		p.last = Vector3(-1, -1, -1)


func _on_happened(what: int, i: int) -> void:
	var p: Vector3 = sim.pos[i]
	match what:
		FireSim.OUT:
			world.fx.burst("steam", p, 3, 0.8, Color(0.95, 0.96, 1.0), 1.3)
			Snd.at("steam", p)
		FireSim.EMBER_OUT:
			world.fx.burst("steam", p, 1, 0.5, Color(0.95, 0.96, 1.0))
			Snd.at("ember_out", p)
		FireSim.FLARE:
			world.fx.burst("spark", p, 5, 1.4, Color(1.0, 0.6, 0.15))
			Snd.at("flare", p)
			_word("FWOOSH!", p)
		FireSim.LIT:
			Snd.at("ignite", p, -8.0)
		FireSim.BURNT:
			world.fx.burst("ash", p, 4, 0.9, Pal.BLACK)
			Snd.at("burnt", p, -8.0)


## Sound words, only in the comic style
func _word(text: String, p: Vector3) -> void:
	if Style.cur == Style.COMIC and Time.get_ticks_msec() / 1000.0 - _said > 1.2:
		_said = Time.get_ticks_msec() / 1000.0
		world.word(text, p + Vector3.UP * 0.8, Pal.YELLOW)


func _process(dt: float) -> void:
	var m: MultiMesh = _flames.multimesh
	var n: int = 0
	var real: bool = Style.real()
	var many: float = minf(1.0, 20.0 / maxf(1.0, _burning)) # big fires make bigger clouds, not more of them
	_burning = 0.0
	var centers: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var sums: Array[float] = [0.0, 0.0, 0.0]
	for i in sim.pos.size():
		var want: float = sim.burn[i]
		if want <= 0.0 and _shown[i] <= 0.01:
			continue
		_shown[i] = lerpf(_shown[i], want, minf(1.0, dt * 7.0))
		var s: float = _shown[i]
		var p: Vector3 = sim.pos[i]
		if want > 0.0:
			var a: int = sim.area[i] % 3
			centers[a] += p * want
			sums[a] += want
			_burning += want
			if real:
				if randf() < dt * 2.6 * want * many:
					world.fx.puff("smoke", p + Vector3(randf_range(-0.3, 0.3), 0.9, randf_range(-0.3, 0.3)), Vector3(randf_range(-0.2, 0.5), 2.2, randf_range(-0.3, 0.3)), Fx.smoke_color(randf()), 1.0 + 0.5 * (1.0 - many))
			elif randf() < dt * 1.5 * want:
				world.fx.puff("smoke", p + Vector3(randf_range(-0.2, 0.2), 0.6, randf_range(-0.2, 0.2)), Vector3(randf_range(-0.3, 0.6), 1.5, randf_range(-0.3, 0.3)), Fx.smoke_color(randf()))
			if randf() < dt * 0.35 * want:
				world.fx.puff("spark", p + Vector3.UP * 0.4, Vector3(randf_range(-0.8, 1.0), randf_range(1.0, 2.5), randf_range(-0.8, 0.8)), Color(1.0, 0.7, 0.2))
		if real:
			var big: float = (0.35 + 0.75 * s) * (0.75 + 0.45 * _size[i]) * (1.25 - 0.25 * many)
			m.set_instance_transform(n, Transform3D(Basis.IDENTITY, p + Vector3(0, -0.32, 0) + _shift[i]))
			m.set_instance_custom_data(n, Color(s, _phase[i], big, 0))
			n += 1
			continue
		var scale_: float = (0.2 + 0.8 * s) * _size[i]
		m.set_instance_transform(n, Transform3D(Basis(Vector3.UP, _phase[i] * TAU).scaled(Vector3(scale_, scale_ * (0.75 + 0.5 * _phase[i]), scale_)), p + Vector3(0, -0.2, 0) + _shift[i]))
		m.set_instance_custom_data(n, Color(s, _phase[i], 0, 0))
		n += 1
	m.visible_instance_count = n
	if real:
		for k in 3: # embers smoulder: thin, light smoke
			var i: int = randi() % maxi(1, sim.pos.size())
			if sim.glow[i] > 0.0 and sim.burn[i] <= 0.0 and randf() < dt * 20.0:
				world.fx.puff("wisp", sim.pos[i] + Vector3.UP * 0.2, Vector3(0.1, 0.8, 0), Color(0.75, 0.76, 0.8))
	for a in 3:
		var l: OmniLight3D = _lights[a]
		var e: float = minf(3.0, sums[a] * 0.35)
		if sums[a] > 0.0:
			l.position = l.position.lerp(centers[a] / sums[a] + Vector3(0, 0.9, 0.6), 0.2)
		l.light_energy = lerpf(l.light_energy, e * randf_range(0.85, 1.1), minf(1.0, dt * 9.0))
		l.visible = l.light_energy > 0.02
		_haze[a].visible = real and l.visible
		if _haze[a].visible:
			_haze[a].position = l.position + Vector3(0, 3.0, 0)
			_haze[a].material_override.set_shader_parameter("power", minf(1.0, sums[a] * 0.06))
		_sounds[a].volume_db = lerpf(_sounds[a].volume_db, linear_to_db(clampf(sums[a] / 14.0, 0.0001, 0.9)), 0.15)
	# a quarter of the pieces each frame is enough
	_turn = (_turn + 1) % 4
	for k in range(_turn, pieces.size(), 4):
		_show_piece(pieces[k])


func _show_piece(p: Piece) -> void:
	var left: float = 0.0
	var wet: float = 0.0
	var glow: float = 0.0
	for i: int in p.spots:
		left += sim.fuel[i] / sim.fuel0[i]
		wet += sim.wet[i]
		glow = maxf(glow, sim.glow[i])
	var n: float = p.spots.size()
	left /= n
	var now := Vector3(1.0 - left, wet / n, glow)
	if now.distance_squared_to(p.last) < 0.0004:
		return
	p.last = now
	var mat: ShaderMaterial = p.mesh.material_override
	mat.set_shader_parameter("char_", clampf(now.x * 1.5, 0.0, 1.0))
	mat.set_shader_parameter("wet", now.y)
	mat.set_shader_parameter("ember", glow)
	var gone: bool = left <= 0.02
	if gone != p.gone:
		p.gone = gone
		p.mesh.visible = not gone
		p.body.collision_layer = 0 if gone else 2
