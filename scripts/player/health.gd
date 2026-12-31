extends RefCounted

var hp: int
var capacity: int

func reset(cfg):
	capacity = maxi(1,int(cfg.lives))
	hp = capacity

func change(amount):
	var old = hp
	hp = clampi(hp+amount,0,capacity)
	return hp-old

func expand():
	capacity += 1
	return true

# Resolve once, when the model appears. Never swap the effect of a visible item.
func resolve(kind,d,cfg):
	if kind==3 and hp==capacity and d>=cfg.container_unlock:
		return 11
	return kind
