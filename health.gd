extends RefCounted

var hp: int
var capacity: int
var ceiling: int

func reset(cfg):
	ceiling = int(cfg.max_lives)
	capacity = mini(ceiling,int(cfg.lives))
	hp = capacity

func change(amount):
	var old = hp
	hp = clampi(hp+amount,0,capacity)
	return hp-old

func expand():
	if capacity>=ceiling:
		return false
	capacity += 1
	return true

# Resolve once, when the model appears. Never swap the effect of a visible item.
func resolve(kind,d,cfg):
	if kind==3 and hp==capacity and capacity<ceiling and d>=cfg.container_unlock:
		return 11
	if kind==11 and capacity>=ceiling:
		return 3
	return kind
