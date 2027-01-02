extends RefCounted

const LIBRARY = {
	0: preload("res://scripts/world/encounters/E00.tres"),
	2: preload("res://scripts/world/encounters/E02.tres"),
	6: preload("res://scripts/world/encounters/E06.tres"),
	11: preload("res://scripts/world/encounters/E11.tres"),
	-1: preload("res://scripts/world/encounters/rest.tres")
}

var definition
var start_m
var anchor
var end_m
var mirror
var trigger
var source_x
var source_ahead
var bike_delay
var dog_delay
var dog_x
var dog_z
var clock = -1.
var sent = {}
var reverse = false

func _init(code,origin,approach,length,opt,chain=false):
	definition = LIBRARY[code]
	start_m = origin
	anchor = origin+approach
	end_m = origin+length
	mirror = opt.mirror
	trigger = origin+opt.trigger
	source_x = -opt.source
	source_ahead = definition.source_ahead
	bike_delay = opt.bike_delay
	dog_delay = opt.dog_delay
	dog_x = opt.dog_x
	dog_z = opt.dog_z
	if chain and code==6:
		source_x = -opt.chain_source
		bike_delay = opt.chain_bike
		mirror *= opt.chain_side
	if definition.dog:
		reverse = bool(opt.order)
		if reverse:
			dog_delay = opt.late_dog
			source_ahead = 0.
		else:
			source_x = dog_x

func populate(g,row,j):
	if j==anchor and definition.source_kind>=0:
		var pile = g.spawn_item(row,mirror*source_x,definition.source_kind)
		pile.position.z = -source_ahead

func tick(g,dt):
	if not definition.bike and not definition.dog:
		return
	if clock<0.:
		if g.furthest<trigger:
			return
		clock = 0.
	# Never overwrite a live controller or replay a crossing after backtracking.
	if definition.bike and not sent.has("bike") and clock>=bike_delay:
		if g.furthest>=end_m:
			sent.bike = "missed"
		elif not g.traffic.bike:
			for row in g.rows:
				if -row.position.z==anchor:
					g.traffic.direction = -mirror
					g.traffic.build(row)
					sent.bike = "spawned"
					break
	if definition.dog and not sent.has("dog") and clock>=dog_delay:
		if g.furthest>=end_m:
			sent.dog = "missed"
		elif not g.canine.dog:
			g.canine.dog_dir = 0
			g.canine.dog_x = dog_x*mirror
			g.canine.next_dog = anchor+definition.dog_entry_offset+dog_z-6.
			g.canine.tick(0.,true)
			if mirror<0:
				g.canine.dog_pair = 1-g.canine.dog_pair
			g.canine.dog_trail = INF
			sent.dog = "spawned"
	clock += dt
