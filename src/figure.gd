class_name Figure
extends Node3D
## A chunky firefighter with a big head. Feet at the origin, looks to -Z.
## Set the variables from outside every frame; the figure moves its own arms and legs.

const HIP: float = 0.56
const SHOULDER := Vector3(0.3, 0.5, 0.0) ## from the hips
const HAND := Vector3(0.0, -0.17, -0.44) ## where the nozzle is, from the middle of the shoulders
const ARM: float = 0.5

var face: int = 0 ## picks moustache, glasses and so on. Set before build()
var speed: float = 0.0 ## metres per second
var crouch: float = 0.0 ## 0..1
var holding: bool = false ## both arms forward around a nozzle
var pitch: float = 0.0 ## radians, positive looks up
var lying: float = 0.0 ## 0..1, tips over onto the back
var burning: float = 0.0 ## 0..1, panic
var wet: float = 0.0 ## 0..1, not shown here
var talk: float = 0.0 ## above 0 the mouth moves

var _rig: Node3D
var _legs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _boots: Array[Node3D] = []
var _torso: Node3D
var _head: Node3D
var _helmet: Node3D
var _arms: Node3D
var _arm: Array[Node3D] = []
var _mouth: Node3D
var _phase: float = 0.0
var _time: float = 0.0
var _hold: float = 0.0
var _mug: bool = false
var _grin: bool = false


func _node(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


## Builds the model. look: "" for players, "theo" or "hilda"
func build(helmet: Color, skin: Color, look: String = "") -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = face * 7919 + 13
	var hilda: bool = look == "hilda"
	var theo: bool = look == "theo"
	if hilda:
		helmet = Pal.WHITE
	_mug = hilda
	_grin = theo
	var hair: Color = [Pal.BARK, Pal.DBROWN, Pal.ORANGE, Pal.AMBER][rng.randi() % 4]
	if hilda:
		hair = Pal.GREY
	elif theo:
		hair = Pal.ORANGE

	_rig = _node(self, Vector3.ZERO)
	_build_legs()
	_torso = _node(_rig, Vector3(0, HIP, 0))
	_build_coat(helmet)
	_head = _node(_torso, Vector3(0, 0.62, 0))
	_build_head(skin, hair, look, rng)
	_helmet = _node(_head, Vector3(0, 0.33, 0.01))
	_build_helmet(helmet)
	_arms = _node(_torso, Vector3(0, SHOULDER.y, 0))
	_build_arms(skin, helmet)

	var hand: Node3D = _node(_arms, HAND)
	hand.name = "Hand"
	var bum := Marker3D.new()
	bum.name = "Bum"
	bum.position = Vector3(0, HIP + 0.03, 0.3)
	_rig.add_child(bum)
	var top := Marker3D.new()
	top.name = "Head"
	top.position = Vector3(0, 2.0, 0)
	_rig.add_child(top)
	_process(0.0)


func _build_legs() -> void:
	var b := Scenery.Bag.new()
	for x: float in [-0.14, 0.14]:
		var leg: Node3D = _node(_rig, Vector3(x, HIP, 0))
		var shin: Node3D = _node(leg, Vector3.ZERO) # gets shorter when crouching
		b.add(Geo.tube(0.11, 0.12, 0.42, 10), Pal.DARK, Vector3(0, -0.22, 0), "cloth")
		b.add(Geo.tube(0.122, 0.122, 0.06, 10), Pal.YELLOW, Vector3(0, -0.29, 0), "cloth")
		b.build(shin)
		var boot: Node3D = _node(leg, Vector3(0, -HIP, 0))
		b.add(Geo.box(Vector3(0.23, 0.2, 0.34), 0.08), Pal.BLACK, Vector3(0, 0.11, -0.05))
		b.add(Geo.tube(0.13, 0.14, 0.16, 10), Pal.BLACK, Vector3(0, 0.22, 0.01))
		b.add(Geo.box(Vector3(0.24, 0.045, 0.35), 0.015), Pal.DARK, Vector3(0, 0.022, -0.05))
		b.build(boot)
		_legs.append(leg)
		_shins.append(shin)
		_boots.append(boot)


func _build_coat(helmet: Color) -> void:
	var b := Scenery.Bag.new()
	var flat := Vector3(1.0, 1.0, 0.8)
	b.add(Geo.lathe([Vector2(0.0, -0.12), Vector2(0.29, -0.12), Vector2(0.3, -0.08), Vector2(0.27, 0.2), Vector2(0.29, 0.42), Vector2(0.22, 0.58), Vector2(0.0, 0.64)], 14),
			Pal.NAVY, Vector3.ZERO, "cloth", Vector3.ZERO, flat)
	# stripes: yellow, silver, yellow
	b.add(Geo.tube(0.306, 0.303, 0.045, 14), Pal.YELLOW, Vector3(0, -0.055, 0), "cloth", Vector3.ZERO, flat)
	b.add(Geo.tube(0.303, 0.3, 0.04, 14), Pal.SILVER, Vector3(0, -0.013, 0), "metal", Vector3.ZERO, flat)
	b.add(Geo.tube(0.29, 0.297, 0.05, 14), Pal.YELLOW, Vector3(0, 0.35, 0), "cloth", Vector3.ZERO, flat)
	# belt and buttons
	b.add(Geo.tube(0.29, 0.29, 0.07, 14), Pal.BARK, Vector3(0, 0.1, 0), "cloth", Vector3.ZERO, flat)
	b.add(Geo.box(Vector3(0.11, 0.09, 0.05), 0.015), Pal.SILVER, Vector3(0, 0.1, -0.235), "metal")
	for y: float in [0.19, 0.27, 0.43]:
		b.add(Geo.ball(0.028, 8), Pal.SILVER, Vector3(0, y, -0.228 - (0.0 if y < 0.4 else -0.003)), "metal")
	b.add(Geo.box(Vector3(0.09, 0.1, 0.05), 0.015), helmet, Vector3(0.14, 0.26, -0.215), "solid")
	# collar
	b.add(Scenery.torus(0.15, 0.055, 16, 6), Pal.NAVY, Vector3(0, 0.57, 0), "cloth")
	b.build(_torso)


func _build_head(skin: Color, hair: Color, look: String, rng: RandomNumberGenerator) -> void:
	var b := Scenery.Bag.new()
	var hilda: bool = look == "hilda"
	var theo: bool = look == "theo"
	var player: bool = look == ""
	b.add(Geo.ball(0.27, 20), skin, Vector3(0, 0.2, 0), "skin", Vector3.ZERO, Vector3(1.04, 0.98, 1.0))
	var nose: Color = skin.lerp(Pal.RED, 0.18)
	b.add(Geo.ball(0.075, 12), nose, Vector3(0, 0.14, -0.275), "skin", Vector3.ZERO, Vector3(1.0, 0.95, 1.05))
	for x: float in [-1.0, 1.0]:
		b.add(Geo.ball(0.068, 10), skin, Vector3(0.275 * x, 0.18, 0.02), "skin", Vector3.ZERO, Vector3(0.6, 1, 0.8))
		b.add(Geo.ball(0.036, 10), Pal.BLACK, Vector3(0.095 * x, 0.215, -0.255), "solid", Vector3.ZERO, Vector3(0.95, 1.2, 0.7))
		b.add(Geo.ball(0.011, 6), Pal.WHITE, Vector3(0.095 * x + 0.012, 0.232, -0.282), "glow")
	var moustache: bool = player and rng.randf() < 0.45
	var beard: bool = player and rng.randf() < 0.25
	var glasses: bool = player and rng.randf() < 0.3
	var freckles: bool = theo or (player and rng.randf() < 0.25)
	var brows: bool = hilda or (player and rng.randf() < 0.6)
	if brows:
		var tilt: float = 0.38 if hilda else rng.randf_range(-0.25, 0.25)
		for x: float in [-1.0, 1.0]:
			b.add(Geo.box(Vector3(0.11, 0.032, 0.035), 0.012), hair.darkened(0.3), Vector3(0.098 * x, 0.282, -0.253), "cloth", Vector3(0, -0.3 * x, tilt * x))
	if moustache:
		for x: float in [-1.0, 1.0]:
			b.add(Geo.ball(0.055, 10), hair, Vector3(0.062 * x, 0.098, -0.262), "cloth", Vector3(0, -0.25 * x, -0.3 * x), Vector3(1.6, 0.7, 0.8))
	if beard:
		b.add(Geo.ball(0.17, 14), hair, Vector3(0, 0.02, -0.1), "cloth", Vector3.ZERO, Vector3(1.25, 0.75, 0.95))
	if glasses:
		for x: float in [-1.0, 1.0]:
			b.add(Scenery.torus(0.065, 0.012, 16, 5), Pal.DARK, Vector3(0.095 * x, 0.214, -0.288), "metal", Vector3(PI / 2, 0, 0))
			b.add(Geo.box(Vector3(0.015, 0.015, 0.26), 0.004), Pal.DARK, Vector3(0.225 * x, 0.222, -0.16), "metal", Vector3(0, -0.42 * x, 0))
		b.add(Geo.box(Vector3(0.06, 0.014, 0.014), 0.004), Pal.DARK, Vector3(0, 0.227, -0.29), "metal")
	if freckles:
		for x: float in [-1.0, 1.0]:
			for p: Vector2 in [Vector2(0.14, 0.15), Vector2(0.175, 0.13), Vector2(0.18, 0.17)]:
				var z: float = -sqrt(maxf(0.0, 0.27 * 0.27 - p.x * p.x / 1.08 - pow((p.y - 0.2) / 0.98, 2)))
				b.add(Geo.ball(0.012, 6), skin.darkened(0.35), Vector3(p.x * x, p.y, z), "skin")
	if theo:
		for x: float in [-1.0, 1.0]:
			b.add(Geo.ball(0.04, 10), Pal.PINK, Vector3(0.175 * x, 0.12, -0.198), "skin", Vector3(0, -0.7 * x, 0), Vector3(1, 0.7, 0.35))
		for k in 3: # a tuft of hair under the helmet
			b.add(Geo.ball(0.06, 8), hair, Vector3(-0.09 + k * 0.08, 0.36 - 0.01 * k, -0.225), "cloth", Vector3(0, 0, -0.5), Vector3(1.4, 0.7, 0.8))
	# hair at the back and sides
	for x: float in [-1.0, 1.0]:
		b.add(Geo.ball(0.08, 10), hair, Vector3(0.23 * x, 0.27, 0.07), "cloth", Vector3.ZERO, Vector3(0.7, 1.1, 1.1))
	b.add(Geo.ball(0.2, 12), hair, Vector3(0, 0.22, 0.11), "cloth")
	if hilda:
		b.add(Geo.ball(0.13, 12), hair, Vector3(0, 0.09, 0.34), "cloth")
		b.add(Scenery.torus(0.075, 0.022, 14, 6), Pal.RED, Vector3(0, 0.12, 0.27), "cloth", Vector3(PI / 2 - 0.4, 0, 0))
	b.build(_head)
	_mouth = _node(_head, Vector3(0, 0.058, -0.232 if not beard else -0.265))
	if theo:
		# a big grin with teeth
		b.add(Geo.ball(0.06, 14), Pal.WINE, Vector3.ZERO, "solid", Vector3.ZERO, Vector3(1.55, 0.9, 0.45))
		b.add(Geo.box(Vector3(0.12, 0.028, 0.02), 0.008), Pal.WHITE, Vector3(0, 0.028, -0.024))
	else:
		b.add(Geo.ball(0.045, 12), Pal.WINE, Vector3.ZERO, "solid", Vector3.ZERO, Vector3(1.2 if hilda else 1.4, 1.0, 0.5))
	b.build(_mouth)


func _build_helmet(color: Color) -> void:
	var b := Scenery.Bag.new()
	b.add(Geo.lathe([Vector2(0.0, 0.0), Vector2(0.3, 0.0), Vector2(0.295, 0.08), Vector2(0.25, 0.17), Vector2(0.15, 0.235), Vector2(0.0, 0.255)], 18), color, Vector3.ZERO)
	b.add(Geo.lathe([Vector2(0.0, -0.015), Vector2(0.345, -0.015), Vector2(0.36, 0.01), Vector2(0.34, 0.035), Vector2(0.0, 0.035)], 18), color, Vector3.ZERO, "solid", Vector3.ZERO, Vector3(1, 1, 1.04))
	b.add(Geo.box(Vector3(0.07, 0.07, 0.4), 0.025), color.darkened(0.15), Vector3(0, 0.235, 0.01))
	# neck flap
	for k in 5:
		var a: float = (k - 2) * 0.5
		b.add(Geo.box(Vector3(0.175, 0.2, 0.04), 0.015), Pal.DARK, Vector3(sin(a) * 0.3, -0.085, cos(a) * 0.3), "cloth", Vector3(-0.3, a, 0))
	# badge
	b.add(Geo.tube(0.075, 0.075, 0.03, 8), Pal.YELLOW, Vector3(0, 0.1, -0.29), "metal", Vector3(PI / 2 - 0.3, 0, 0))
	b.add(Geo.ball(0.032, 8), Pal.RED, Vector3(0, 0.105, -0.308), "solid", Vector3.ZERO, Vector3(1, 1, 0.6))
	b.build(_helmet)


func _build_arms(skin: Color, cuff: Color) -> void:
	var b := Scenery.Bag.new()
	for x: float in [-1.0, 1.0]:
		var arm: Node3D = _node(_arms, Vector3(SHOULDER.x * x, 0, 0))
		b.add(Geo.ball(0.11, 12), Pal.NAVY, Vector3(0, -0.01, 0), "cloth")
		b.add(Geo.tube(0.085, 0.095, 0.36, 10), Pal.NAVY, Vector3(0, -0.19, 0), "cloth")
		b.add(Geo.tube(0.1, 0.1, 0.05, 10), Pal.YELLOW, Vector3(0, -0.32, 0), "cloth")
		b.add(Geo.tube(0.096, 0.096, 0.05, 10), cuff, Vector3(0, -0.385, 0), "cloth")
		b.add(Geo.ball(0.115, 12), Pal.BROWN, Vector3(0, -ARM + 0.02, 0), "cloth", Vector3.ZERO, Vector3(1, 1.1, 1))
		b.add(Geo.ball(0.045, 8), Pal.BROWN, Vector3(-0.09 * x, -ARM + 0.05, -0.05), "cloth")
		if _mug and x < 0:
			# coffee mug: hangs so that it stands upright when the arm is bent forward
			var at := Vector3(0, -ARM + 0.04, -0.13)
			var turn := Vector3(-0.72, 0, 0)
			var basis := Basis.from_euler(turn)
			b.add(Geo.tube(0.08, 0.085, 0.17, 14), Pal.SKY, at, "solid", turn)
			b.add(Geo.tube(0.066, 0.066, 0.012, 14), Pal.BARK, at + basis * Vector3(0, 0.087, 0), "solid", turn)
			b.add(Scenery.torus(0.045, 0.015, 12, 6), Pal.SKY, at + basis * Vector3(-0.1, 0, 0), "solid", basis.get_euler() + Vector3(PI / 2, 0, 0))
		b.build(arm)
		_arm.append(arm)


## Turns an arm so that it points from the shoulder into a direction
func _aim(arm: Node3D, dir: Vector3, stretch: float = 1.0) -> void:
	var d: Vector3 = dir.normalized()
	arm.basis = Basis(Quaternion(Vector3.DOWN, d)) * Basis.from_scale(Vector3(1, stretch, 1))


## Shows or hides the whole figure (your own hands are drawn elsewhere)
func set_first_person(on: bool) -> void:
	visible = not on


func _process(delta: float) -> void:
	if _rig == null:
		return
	_time += delta
	var pace: float = maxf(speed, burning * 4.0)
	_phase += delta * (4.0 + pace * 2.2) * (1.0 if pace > 0.05 else 0.0)
	_hold = move_toward(_hold, 1.0 if holding else 0.0, delta * 6.0 if delta > 0.0 else 1.0)
	var go: float = clampf(pace / 2.5, 0.0, 1.0)
	var swing: float = sin(_phase) * go
	var bob: float = absf(cos(_phase)) * go * 0.07 + sin(_time * 2.2) * 0.008
	# swung legs reach less far down, so the hips drop with them
	var hip: float = HIP - 0.27 * crouch + bob - HIP * (1.0 - cos(swing * (0.75 + 0.3 * burning)))

	for i in 2:
		var s: float = swing if i == 0 else -swing
		var leg: Node3D = _legs[i]
		leg.position.y = hip
		leg.rotation.x = s * (0.75 + 0.3 * burning)
		_shins[i].scale.y = clampf(hip / HIP, 0.3, 1.2)
		_boots[i].position.y = -hip + maxf(0.0, -s) * 0.04
		_boots[i].rotation.x = -leg.rotation.x * 0.5

	# squash and bounce
	var squash: float = 1.0 + (0.035 * cos(_phase * 2.0) * go) - 0.06 * crouch
	_torso.position.y = hip
	_torso.scale = Vector3(2.0 - squash, squash, 2.0 - squash)
	_torso.rotation = Vector3(-0.28 * crouch - 0.1 * go, sin(_phase) * 0.12 * go, sin(_phase) * 0.06 * go)

	_head.rotation = Vector3(clampf(pitch, -0.9, 0.9) * 0.7 + 0.25 * crouch, 0, sin(_time * 14.0) * 0.18 * burning)
	_helmet.rotation = Vector3(sin(_phase * 2.0) * 0.07 * go, 0, sin(_phase) * 0.09 * go + sin(_time * 1.3) * 0.02 + sin(_time * 19.0) * 0.2 * burning)
	_helmet.position.y = 0.33 + absf(sin(_phase)) * 0.025 * go + burning * absf(sin(_time * 11.0)) * 0.09

	_arms.rotation.x = clampf(pitch, -1.2, 1.2) * _hold
	for i in 2:
		var x: float = -1.0 if i == 0 else 1.0
		var free := Vector3(0.28 * x, -1.0, x * swing * 0.9)
		if _mug and i == 0:
			free = Vector3(-0.2, -0.75, -0.65)
		var target: Vector3 = HAND + Vector3(0.085 * x, 0.0, 0.03 * x) - Vector3(SHOULDER.x * x, 0, 0)
		var held: Vector3 = target.normalized()
		var dir: Vector3 = free.normalized().slerp(held, _hold)
		if burning > 0.0:
			var wave := Vector3(x * (0.6 + 0.5 * sin(_time * 13.0 + i * 2.0)), 1.0, 0.6 * cos(_time * 11.0 + i * 3.0))
			dir = dir.slerp(wave.normalized(), burning)
		_aim(_arm[i], dir, lerpf(1.0, target.length() / ARM, _hold * (1.0 - burning)))

	var open: float = absf(sin(_time * 15.0)) if talk > 0.0 else 0.0
	open = maxf(open, burning)
	_mouth.scale = Vector3(1.0 - 0.2 * open, (0.7 if _grin else 0.28) + (0.6 if _grin else 1.0) * open, 1.0)

	# tipping over: rotate around the heels and lift so the back stays on the ground
	_rig.rotation.x = lying * PI * 0.5
	_rig.position = Vector3(0, lying * 0.34, -lying * 0.7)
