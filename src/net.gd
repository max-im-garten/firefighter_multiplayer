extends Node
## Hosting, joining and all messages between the computers. One player is the host and plays along.
## The host decides about fire, hoses, tank and steps; everybody decides about their own movement.

signal started ## the game begins: alone, as host or as guest
signal stopped(why: String)
signal crew_changed
signal want_level(name: String) ## the host plays this level: build it now
signal found(games: Dictionary)

const PORT: int = 24680
const BEACON: int = 24681
const VERSION: int = 2 ## raise it when the messages change
const MAX_PLAYERS: int = 8

var playing: bool = false
var world: World ## the running level, set by World itself
var me: Dictionary = {name = "Rookie", helmet = 0, skin = 0, face = 0}
var crew: Dictionary = {} ## peer id -> {name, helmet, skin, face}
var games: Dictionary = {} ## address -> {name, players, seen}
var _beacon: PacketPeerUDP
var _ear: PacketPeerUDP
var _beat: float = 0.0


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_on_left)
	multiplayer.connected_to_server.connect(func() -> void: _hello.rpc_id(1, VERSION, me))
	multiplayer.connection_failed.connect(func() -> void: stop("No answer. Is the address right, and does the host allow port %d (UDP)?" % PORT))
	multiplayer.server_disconnected.connect(func() -> void: stop("The host has left the game."))
	listen()


func id() -> int:
	return multiplayer.get_unique_id()


func is_host() -> bool:
	return multiplayer.is_server()


func solo() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_begin()


func host() -> Error:
	var p := ENetMultiplayerPeer.new()
	var err: Error = p.create_server(PORT, MAX_PLAYERS - 1)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = p
	_beacon = PacketPeerUDP.new()
	_beacon.set_broadcast_enabled(true)
	_beacon.set_dest_address("255.255.255.255", BEACON)
	_begin()
	return OK


func join(address: String) -> Error:
	var p := ENetMultiplayerPeer.new()
	var err: Error = p.create_client(address, PORT)
	if err == OK:
		multiplayer.multiplayer_peer = p
	return err


func _begin() -> void:
	crew = {id(): me.duplicate()}
	playing = true
	started.emit()
	crew_changed.emit()


func stop(why: String = "") -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_beacon = null
	playing = false
	crew = {}
	crew_changed.emit()
	stopped.emit(why)


func name_of(peer: int) -> String:
	return crew[peer].name if crew.has(peer) else "Somebody"


# ---------- finding games in the local network ----------

func listen() -> void:
	_ear = PacketPeerUDP.new()
	if _ear.bind(BEACON) != OK: # a second game on this computer
		_ear = null


func _process(dt: float) -> void:
	_beat -= dt
	if _beat > 0.0:
		return
	_beat = 1.0
	if _beacon and playing:
		_beacon.put_packet(("hose|%d|%s|%d" % [VERSION, me.name.replace("|", " "), crew.size()]).to_utf8_buffer())
	if not _ear:
		return
	while _ear.get_available_packet_count() > 0:
		var parts: PackedStringArray = _ear.get_packet().get_string_from_utf8().split("|")
		if parts.size() == 4 and parts[0] == "hose" and parts[1].to_int() == VERSION:
			games[_ear.get_packet_ip()] = {name = parts[2].left(16), players = parts[3].to_int(), seen = Time.get_ticks_msec()}
	for a: String in games.keys():
		if Time.get_ticks_msec() - games[a].seen > 4000:
			games.erase(a)
	found.emit(games)


# ---------- people come and go ----------

func _clean(who: Dictionary) -> Dictionary:
	return {name = str(who.get("name", "Rookie")).strip_edges().left(16), helmet = int(who.get("helmet", 0)) % Pal.CREW.size(),
		skin = int(who.get("skin", 0)) % Pal.SKINS.size(), face = int(who.get("face", 0))}


@rpc("any_peer", "reliable")
func _hello(version: int, who: Dictionary) -> void:
	if not is_host():
		return
	var from: int = multiplayer.get_remote_sender_id()
	if version != VERSION:
		_bye.rpc_id(from, "Different versions of the game. Everybody needs the same one.")
		return
	crew[from] = _clean(who)
	_roster.rpc(crew)
	_welcome.rpc_id(from, world.snapshot())
	crew_changed.emit()
	Snd.play("join")


@rpc("authority", "reliable")
func _bye(why: String) -> void:
	stop(why)


@rpc("authority", "reliable")
func _roster(all: Dictionary) -> void:
	crew = all
	crew_changed.emit()
	if playing:
		Snd.play("join")


@rpc("authority", "reliable")
func _welcome(state: Dictionary) -> void:
	want_level.emit(str(state.level))
	playing = true
	started.emit()
	crew_changed.emit()
	world.restore(state)


func _on_left(peer: int) -> void:
	if is_host() and playing:
		world.hoses.gone(peer)
	crew.erase(peer)
	crew_changed.emit()
	Snd.play("leave")


# ---------- messages while playing ----------

## Where I am and what I do, 30 times a second
@rpc("any_peer", "unreliable_ordered", "call_remote", 1)
func push_me(state: PackedFloat32Array) -> void:
	if world:
		world.people.got(multiplayer.get_remote_sender_id(), state)


## Somebody asks the host for something
func ask(what: String, args: Array = []) -> void:
	if is_host():
		world.asked(id(), what, args)
	else:
		_ask.rpc_id(1, what, args)


@rpc("any_peer", "reliable")
func _ask(what: String, args: Array) -> void:
	if is_host():
		world.asked(multiplayer.get_remote_sender_id(), what, args)


## The host tells everybody, also itself
func tell(what: String, args: Array = []) -> void:
	if is_host():
		_tell.rpc(what, args)


@rpc("authority", "reliable", "call_local")
func _tell(what: String, args: Array) -> void:
	if world:
		world.told(what, args)


## The same for things that are soon outdated anyway
func hint(what: String, args: Array) -> void:
	if is_host():
		_hint.rpc(what, args)


@rpc("authority", "unreliable_ordered", "call_remote", 2)
func _hint(what: String, args: Array) -> void:
	if world:
		world.told(what, args)
