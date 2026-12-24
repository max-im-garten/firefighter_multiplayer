class_name Npc
extends Node3D
## Theo and Chief Hilda. They give tips, and they have opinions about getting wet.

const SOAKED: Dictionary = {
	theo = {
		lines = ["Hey! I am not on fire!", "Very funny. The fire is over there!", "Stop it! My sandwich is in that pocket!", "I had a shower this morning, thanks.", "Keep going and YOU wash the truck.", "Now my socks are wet. Happy?"],
		soft = "Aah, a little shower. Now stop it.", full = "WHOA! Turn that thing down!", end = "Finally. Where is my towel?"},
	hilda = {
		lines = ["Excuse me?!", "I am your chief, not a campfire!", "Thirty years on duty, and now this.", "This goes into the report.", "You are on toilet duty tomorrow.", "I water my flowers more gently than that."],
		soft = "Is that all the pressure you have?", full = "WATER OFF! That is an order!", end = "We will talk about this later."},
}

var who: String
var figure: Figure
var mark: Label3D ## "!" when there is a new tip
var _bubble: Label3D
var _say: float = 0.0
var _hits: int = 0
var _next: int = 0
var _quiet: float = 0.0
var _dry: float = 0.0
var _home: float = 0.0


func setup(name_: String, helmet: Color, skin: Color) -> void:
	who = name_
	_home = rotation.y
	figure = Figure.new()
	add_child(figure)
	figure.build(helmet, skin, who)
	People.person_body(self, "npc", self)
	Geo.wall(self, Vector3(0.6, 1.7, 0.6), Vector3(0, 0.85, 0)).collision_layer = 8 # players do not walk through
	_bubble = _label(Vector3(0, 2.35, 0), 40)
	_bubble.width = 620
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD
	_bubble.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	mark = _label(Vector3(0, 2.25, 0), 130)
	mark.text = "!"
	mark.modulate = Pal.YELLOW
	mark.visible = false
	Style.changed.connect(func() -> void:
		_bubble.font = Style.font()
		_bubble.font_size = 64 if Style.cur == Style.PIXEL else 40
		_bubble.width = 900 if Style.cur == Style.PIXEL else 620
		mark.font = Style.font())


func _label(p: Vector3, size: int) -> Label3D:
	var l := Label3D.new()
	l.font = Style.font()
	l.font_size = size
	l.outline_size = 14
	l.outline_modulate = Pal.BLACK
	l.pixel_size = 0.0042
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = p
	l.render_priority = 2
	l.outline_render_priority = 1
	add_child(l)
	return l


func say(text: String) -> void:
	_bubble.text = text
	_say = 2.0 + text.length() * 0.055
	mark.visible = false
	Snd.say(who, text.length(), global_position + Vector3.UP * 1.5)


## Only on the host: a drop of water has hit
func splashed(flow: int) -> void:
	_hits += 1
	_dry = 0.0
	if _hits > 12 and _quiet <= 0.0:
		_quiet = 3.6
		var l: Dictionary = SOAKED[who]
		var text: String = l.lines[_next % l.lines.size()]
		if flow == 2 and randf() < 0.6:
			text = l.full
		elif flow == 0 and randf() < 0.4:
			text = l.soft
		else:
			_next += 1
		Net.tell("npc", [who, text])


func _process(dt: float) -> void:
	_say -= dt
	_quiet -= dt
	figure.talk = 1.0 if _say > 1.0 else 0.0
	if _say <= 0.0:
		_bubble.text = ""
	if _hits > 0:
		_dry += dt
		figure.burning = 0.35 if _dry < 0.3 else 0.0
		if _dry > 2.5:
			if _hits > 40:
				Net.tell("npc", [who, SOAKED[who].end])
			_hits = 0
	if mark.visible:
		mark.position.y = 2.3 + absf(sin(Time.get_ticks_msec() * 0.005)) * 0.2
	# looks at the player
	if Net.playing:
		var d: Vector3 = Net.world.player.global_position - global_position
		if d.length() < 9.0:
			rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), minf(1.0, dt * 4.0))
			return
	rotation.y = lerp_angle(rotation.y, _home, minf(1.0, dt * 2.0))
