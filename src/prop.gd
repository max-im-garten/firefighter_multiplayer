class_name Prop
extends RigidBody3D
## A loose thing of clay that the water and the players push around: a can, a ball, a duck.
## The host works it out. The others get its place (pack / unpack) and only look.

const PUSH: Array[float] = [0.008, 0.022, 0.05] ## what one drop of soft, normal and full water is worth
const MOST: float = 0.3 ## per film frame, so that a full jet does not shoot things over the fence
const PEOPLE: float = 0.45 ## how close somebody has to come to kick it

var home: Transform3D
var reach: float = 0.2 ## its radius, for feet
var wet: float = 0.0
var moving: bool = false
var voice: String = "" ## a sound when the water hits it
var _mats: Array[ShaderMaterial] = []
var _shown_wet: float = 0.0
var _push: Vector3 = Vector3.ZERO
var _at: Vector3 = Vector3.ZERO
var _to: Transform3D
var _quiet: float = 0.0


## looks: the node you see, shape: what collides. Both around the origin
func setup(looks: Node3D, shape: Shape3D, weight: float, where: Transform3D) -> void:
	add_child(looks)
	var list: Array[Node] = looks.find_children("*", "MeshInstance3D", true, false)
	if looks is MeshInstance3D:
		list.append(looks)
	for m: MeshInstance3D in list:
		var own: ShaderMaterial = (m.material_override as ShaderMaterial).duplicate()
		m.material_override = own
		_mats.append(own)
	var c := CollisionShape3D.new()
	c.shape = shape
	add_child(c)
	mass = weight
	collision_layer = 4 # the water hits it, players walk through and kick it
	collision_mask = 7
	continuous_cd = true
	can_sleep = true
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	var rough := PhysicsMaterial.new()
	rough.friction = 0.7
	rough.bounce = 0.25
	physics_material_override = rough
	angular_damp = 0.6
	set_meta("prop", self)
	home = where
	_to = where
	transform = where
	sleeping = true


func splashed(p: Vector3, v: Vector3, power: float, flow: int) -> void:
	wet = 1.0
	if voice and _quiet <= 0.0:
		_quiet = 0.9
		Snd.at(voice, global_position)
	if Net.is_host():
		_push += v.normalized() * PUSH[clampi(flow, 0, 2)] * power
		_at = p - global_position


func kick(from: Vector3) -> void:
	var d: Vector3 = global_position - from
	if absf(d.y - 0.5) > 1.0:
		return
	d.y = 0.0
	if d.length() < PEOPLE + reach:
		apply_central_impulse((d.normalized() + Vector3.UP * 0.25) * mass * 0.35)


func _physics_process(dt: float) -> void:
	_quiet -= dt
	wet = maxf(0.0, wet - dt * 0.07)
	if absf(wet - _shown_wet) > 0.04:
		_shown_wet = wet
		for m in _mats:
			m.set_shader_parameter("wet", wet)
	var guest: bool = not Net.is_host()
	if freeze != guest:
		freeze = guest
	if guest:
		transform = transform.interpolate_with(_to, minf(1.0, dt * 16.0))
		return
	if _push != Vector3.ZERO:
		sleeping = false
		apply_impulse(_push.limit_length(MOST), _at.limit_length(reach))
		_push = Vector3.ZERO
	moving = not sleeping and (linear_velocity.length_squared() > 0.002 or angular_velocity.length_squared() > 0.01)
	if position.y < -3.0 or absf(position.x) > 40.0 or absf(position.z) > 40.0:
		reset()


func reset() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	transform = home
	_to = home
	_push = Vector3.ZERO
	wet = 0.0
	sleeping = true


func pack() -> Array:
	return [position, quaternion]


func unpack(a: Array) -> void:
	_to = Transform3D(Basis(a[1]), a[0])
