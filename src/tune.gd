extends Node
## All numbers that decide how fire and water feel. The names and the ideas come from "Drop Everything!".
## Every line in LIST becomes a slider in the tuning panel (F3). The host's values count for everybody.

signal changed

## name, group, what it does, smallest, largest
const LIST: Array[Array] = [
	["grow", "Fire", "How fast a flame grows", 0.05, 1.5],
	["heat", "Fire", "How strongly flames heat what is next to them", 10.0, 300.0],
	["rise", "Fire", "How much stronger the heat is upwards", 1.0, 4.0],
	["sparks", "Fire", "Sparks that fly over and light something else", 0.0, 0.3],
	["last", "Fire", "How long things burn before they are gone", 0.3, 5.0],
	["dry", "Fire", "How fast a burning spot dries again", 0.0, 0.3],
	["flare", "Fire", "How fast flames dry the wet things next to them", 0.0, 0.6],
	["relight", "Fire", "A fire that is back spreads again (chance per second)", 0.0, 2.0],
	["soak", "Water", "How much one drop wets a burning spot", 0.005, 0.3],
	["shrink", "Water", "How much one drop shrinks a flame", 0.005, 0.3],
	["wide", "Water", "How wide a drop splashes (metres)", 0.3, 1.5],
	["runoff", "Water", "How much water runs down and around the corner", 0.0, 1.0],
	["ember_chance", "Embers", "How often embers stay when a flame goes out", 0.0, 1.0],
	["ember_dry", "Embers", "How fast embers dry their spot", 0.0, 0.4],
	["ember_light", "Embers", "How soon a dry ember flares up again", 0.0, 2.0],
	["ember_cool", "Embers", "How much one drop cools an ember", 0.005, 0.3],
	["ember_deep", "Embers", "How many embers are stubborn", 0.0, 0.5],
	["ember_deep_time", "Embers", "Seconds of water for a stubborn ember", 0.0, 10.0],
	["kick", "Hose", "How hard full water pushes you back", 0.0, 40.0],
	["shove", "Hose", "How hard a jet pushes other people", 0.0, 1.5],
	["tank_use", "Hose", "How fast the tank empties", 0.0, 3.0],
	["tank_fill", "Hose", "How fast the tank fills up (percent per second)", 0.0, 20.0],
	["stiff", "Hose", "How stiff a full hose is (0: like a noodle)", 0.0, 1.0],
	["grip", "Hose", "How well the hose lies still on the ground", 0.0, 3.0],
	["wave", "Hose", "How fast the water runs through a new hose (metres per second)", 3.0, 40.0],
	["weight", "Hose", "How much a long, full hose slows you down when all of it is out", 0.0, 0.8],
	["balloon", "Hose", "How thick the balloon gets when somebody stands on the hose", 1.0, 6.0],
	["gush", "Hose", "How strong the burst is when they step off", 0.0, 2.0],
	["wild", "Hose", "How wild a loose hose gets", 0.0, 2.0],
	["hot", "People", "How fast your trousers catch fire near flames", 0.0, 3.0],
	["frames", "Clay", "Film pictures per second of the figures (0: smooth)", 0.0, 24.0],
	["boil", "Clay", "How much the clay of the figures changes from picture to picture", 0.0, 1.0],
]

var grow: float = 0.3
var heat: float = 50.0
var rise: float = 2.0
var sparks: float = 0.02
var last: float = 2.6
var dry: float = 0.03
var flare: float = 0.1
var relight: float = 0.5
var soak: float = 0.05
var shrink: float = 0.06
var wide: float = 0.75
var runoff: float = 0.35
var ember_chance: float = 0.7
var ember_dry: float = 0.07
var ember_light: float = 0.5
var ember_cool: float = 0.05
var ember_deep: float = 0.08
var ember_deep_time: float = 3.0
var kick: float = 15.0
var shove: float = 0.45
var tank_use: float = 1.0
var tank_fill: float = 1.2
var stiff: float = 0.55
var grip: float = 1.0
var wave: float = 14.0
var weight: float = 0.22
var balloon: float = 4.0
var gush: float = 1.0
var wild: float = 1.0
var hot: float = 1.0
var frames: float = 12.0
var boil: float = 0.35

## The three strengths of the hose. speed: metres per second, rate: drops per second, use: percent of the tank per second,
## walk: how fast you still walk, kick: share of the push, spread: how far drops stray, power: what one drop is worth
const FLOW: Array[Dictionary] = [
	{name = "Soft", speed = 9.0, rate = 38.0, use = 0.9, walk = 0.9, kick = 0.0, spread = 0.07, power = 0.75},
	{name = "Normal", speed = 14.0, rate = 60.0, use = 1.8, walk = 0.65, kick = 0.12, spread = 0.035, power = 1.0},
	{name = "Full", speed = 20.0, rate = 90.0, use = 4.0, walk = 0.42, kick = 1.0, spread = 0.028, power = 1.25},
]
## An empty tank: only a sad trickle is left
const DRY: Dictionary = {name = "Empty", speed = 3.5, rate = 14.0, use = 0.0, walk = 0.9, kick = 0.0, spread = 0.12, power = 0.3}
const HOSE_LENGTH: float = 26.0
const HOSES: int = 3

var _first: Dictionary = {}


func _ready() -> void:
	_first = pack()


func pack() -> Dictionary:
	var d: Dictionary = {}
	for row in LIST:
		d[row[0]] = get(row[0])
	return d


func unpack(d: Dictionary) -> void:
	for row in LIST:
		if d.has(row[0]):
			set(row[0], clampf(float(d[row[0]]), row[3], row[4]))
	changed.emit()


func reset() -> void:
	unpack(_first)


func default_of(key: String) -> float:
	return _first[key]


## Text for the clipboard: only what differs from the defaults
func as_text() -> String:
	var out: PackedStringArray = []
	for row in LIST:
		if not is_equal_approx(get(row[0]), _first[row[0]]):
			out.append("%s = %.3f (was %.3f)" % [row[0], get(row[0]), _first[row[0]]])
	return "\n".join(out) if out.size() else "Everything is at its default."
