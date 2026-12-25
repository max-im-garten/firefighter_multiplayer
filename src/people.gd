class_name People
extends Node3D
## All players as the others see them: figure, name, movement between two messages. The player of this computer is in player.gd.

enum { CROUCH = 1, LYING = 2, BURNING = 4, JUMP = 8 }

class Mate:
	var figure: Figure
	var body: StaticBody3D
	var label: Label3D
	var sizzle: AudioStreamPlayer3D
	var to: Vector3
	var pos: Vector3
	var yaw: float = 0.0
	var to_yaw: float = 0.0
	var pitch: float = 0.0
	var speed: float = 0.0
	var flags: int = 0
	var foot: int = -1 ## number of the hose they stand on
	var brace: int = 0 ## whom they hold on to
	var crouch: float = 0.0
	var wet: float = 0.0
	var fresh: bool = true

var world: World
var mates: Dictionary = {} ## peer id -> Mate
var me: Figure ## my own body: from inside only its shadow is seen
var _me_view: int = -1
var _loud: Dictionary = {} ## peer id -> how much longer they shout


func _ready() -> void:
	Net.crew_changed.connect(_sync)


func _sync() -> void:
	if Net.crew.has(Net.id()):
		_build_me(Net.crew[Net.id()])
	for id: int in mates.keys():
		if not Net.crew.has(id):
			mates[id].figure.queue_free()
			mates[id].body.queue_free()
			mates.erase(id)
	for id: int in Net.crew:
		if id == Net.id() or mates.has(id):
			continue
		var who: Dictionary = Net.crew[id]
		var m := Mate.new()
		m.figure = Figure.new()
		m.figure.face = who.face
		add_child(m.figure)
		m.figure.build(Pal.CREW[who.helmet], Pal.SKINS[who.skin])
		m.body = person_body(self, "peer", id)
		m.label = Label3D.new()
		m.label.text = who.name
		m.label.font = Style.font()
		m.label.font_size = 48
		m.label.outline_size = 16
		m.label.outline_modulate = Pal.BLACK
		m.label.pixel_size = 0.004
		m.label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		m.label.position.y = 2.15
		m.figure.add_child(m.label)
		m.sizzle = Snd.loop("bum", m.figure)
		mates[id] = m


## Something the water can hit
static func person_body(parent: Node, key: String, value: Variant) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 4
	b.collision_mask = 0
	b.set_meta(key, value)
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.32
	s.height = 1.7
	c.shape = s
	c.position.y = 0.85
	b.add_child(c)
	parent.add_child(b)
	return b


func got(id: int, a: PackedFloat32Array) -> void:
	if not mates.has(id) or a.size() < 10:
		return
	var m: Mate = mates[id]
	m.to = Vector3(a[0], a[1], a[2])
	m.to_yaw = a[3]
	m.pitch = a[4]
	m.speed = a[5]
	m.flags = int(a[6])
	m.foot = int(a[7])
	m.brace = int(a[8]) << 16 | int(a[9])
	if m.fresh:
		m.fresh = false
		m.pos = m.to


func _build_me(who: Dictionary) -> void:
	if me and me.get_meta("who") == str(who):
		return
	if me:
		me.queue_free()
	me = Figure.new()
	me.face = who.face
	me.set_meta("who", str(who))
	add_child(me)
	me.build(Pal.CREW[who.helmet], Pal.SKINS[who.skin])
	_me_view = -1


func _show_me(dt: float) -> void:
	var p: Player = world.player
	me.visible = Net.playing
	if _me_view != p.view:
		_me_view = p.view
		for n: GeometryInstance3D in me.find_children("*", "GeometryInstance3D", true, false):
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if p.view != 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	me.position = p.get_global_transform_interpolated().origin
	me.rotation.y = p.yaw
	me.pitch = p.pitch
	me.speed = Vector2(p.velocity.x, p.velocity.z).length()
	me.crouch = p.crouch
	me.holding = world.hoses.held_by(Net.id()) >= 0 or p.brace != 0
	me.lying = move_toward(me.lying, 1.0 if p.down > 0.0 else 0.0, dt * 5.0)
	me.burning = 1.0 if p.hot >= 1.0 else 0.0
	me.wet = p.wet
	_feel(Net.id(), me, dt)


func _process(dt: float) -> void:
	if me:
		_show_me(dt)
	for id: int in mates:
		var m: Mate = mates[id]
		m.pos = m.pos.lerp(m.to, minf(1.0, dt * 14.0)) if m.pos.distance_to(m.to) < 4.0 else m.to
		m.yaw = lerp_angle(m.yaw, m.to_yaw, minf(1.0, dt * 16.0))
		m.crouch = move_toward(m.crouch, 1.0 if m.flags & CROUCH else 0.0, dt * 6.0)
		m.wet = maxf(0.0, m.wet - dt * 0.08)
		m.body.position = m.pos
		var f: Figure = m.figure
		f.position = m.pos
		f.rotation.y = m.yaw
		f.pitch = m.pitch
		f.speed = m.speed
		f.crouch = m.crouch
		f.holding = world.hoses.held_by(id) >= 0 or m.brace != 0
		f.lying = move_toward(f.lying, 1.0 if m.flags & LYING else 0.0, dt * 5.0)
		f.burning = 1.0 if m.flags & BURNING else 0.0
		f.wet = m.wet
		_feel(id, f, dt)
		if m.flags & BURNING:
			burn_fx(m.pos, m.yaw, dt)
		m.sizzle.volume_db = -4.0 if m.flags & BURNING else -80.0


## What a body does by itself: it leans against the water, waves while shouting, is afraid of its trousers
func _feel(id: int, f: Figure, dt: float) -> void:
	var i: int = world.hoses.held_by(id)
	var kick: float = 0.0
	if i >= 0:
		var flow: Dictionary = world.hoses.flow_of(world.hoses.list[i])
		kick = maxf(flow.kick if flow else 0.0, world.hoses.list[i].jerk)
	f.push = move_toward(f.push, kick, dt * 5.0)
	var loud: float = maxf(0.0, _loud.get(id, 0.0) - dt)
	_loud[id] = loud
	f.talk = loud
	f.act = "wave" if loud > 0.0 and not f.holding else ""
	f.mood = "scared" if f.burning > 0.0 else "angry" if kick > 0.5 else ""


func burn_fx(p: Vector3, yaw: float, dt: float) -> void:
	var bum: Vector3 = p + Basis(Vector3.UP, yaw) * Vector3(0, 0.75, 0.3)
	if randf() < dt * 45.0:
		world.fx.puff("spark", bum + Vector3(randf_range(-0.1, 0.1), 0, 0), Vector3(randf_range(-0.4, 0.4), 1.6, randf_range(-0.4, 0.4)), Color(1.0, randf_range(0.2, 0.6), 0.05), 2.6)
	if randf() < dt * 14.0:
		world.fx.puff("smoke", bum + Vector3.UP * 0.2, Vector3(0, 1.2, 0), Fx.smoke_color(0.8), 0.6)


func foot(id: int) -> Vector3:
	if id == Net.id():
		return world.player.global_position
	return mates[id].pos if mates.has(id) else Vector3.ZERO


func yaw_of(id: int) -> float:
	if id == Net.id():
		return world.player.yaw
	return mates[id].yaw if mates.has(id) else 0.0


## Where the water leaves the nozzle, -Z is the direction
func muzzle(id: int) -> Transform3D:
	if id == Net.id():
		return world.player.muzzle()
	if not mates.has(id):
		return Transform3D(Basis.IDENTITY, Vector3.UP)
	var m: Mate = mates[id]
	return aim(m.pos, m.yaw, m.pitch, m.crouch)


static func aim(p: Vector3, yaw: float, pitch: float, crouch: float) -> Transform3D:
	var b: Basis = Basis.from_euler(Vector3(pitch, yaw, 0))
	return Transform3D(b, p + Vector3.UP * (Hoses.EYE - crouch * 0.6) + b * Vector3(0.24, -0.26, -0.85))


func flags_of(id: int) -> int:
	if id == Net.id():
		return world.player.flags()
	return mates[id].flags if mates.has(id) else 0


func brace_of(id: int) -> int:
	if id == Net.id():
		return world.player.brace
	return mates[id].brace if mates.has(id) else 0


## How many people help to hold the hose, one behind the other
func helpers(id: int) -> int:
	if id == 0:
		return 0
	var n: int = 0
	for other: int in Net.crew:
		if other != id and brace_of(other) == id and n < 8:
			n += 1 + helpers_after(other, 1)
	return n


func helpers_after(id: int, deep: int) -> int:
	if deep > 7:
		return 0
	for other: int in Net.crew:
		if brace_of(other) == id:
			return 1 + helpers_after(other, deep + 1)
	return 0


func stands_on(hose: int, holder: int) -> bool:
	for id: int in Net.crew:
		if id == holder:
			continue
		if (world.player.foot if id == Net.id() else (mates[id].foot if mates.has(id) else -1)) == hose:
			return true
	return false


func splashed(id: int) -> void:
	if mates.has(id):
		mates[id].wet = 1.0


const SHOUTS: Array[String] = ["Water on!", "Water off!", "Over here!", "HEY!", "Hold the hose!", "Who ate my sandwich?", "I am helping!", "Behind you!"]

func shout(id: int) -> void:
	var p: Vector3 = foot(id) + Vector3.UP * 2.4
	Snd.at("shout", p)
	_loud[id] = 1.4
	if id != Net.id():
		world.word(SHOUTS[randi() % SHOUTS.size()], p, Pal.WHITE, 0.7)
