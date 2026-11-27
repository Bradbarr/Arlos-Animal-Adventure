class_name SGen
extends RefCounted
## Makes the island: a round meadow in the middle for building, and around it eight places
## to gather from (mountains, snow, volcano, desert, savanna, marsh, jungle, wild wood), then beach and sea.

static func make(seed_v: int) -> Dictionary:
	var n := SD.N
	var gnd := PackedByteArray(); gnd.resize(n * n)
	var obj := PackedByteArray(); obj.resize(n * n)
	var r := RandomNumberGenerator.new(); r.seed = seed_v
	var on := func(nm: String) -> int: return SD.o(nm)
	for y in n:
		for x in n:
			var i := y * n + x
			var z := SD.zone_at(x, y)
			var g := SD.G_GRASS; var o := 0
			var q := r.randf()
			match z:
				"sea": g = SD.G_WATER
				"beach":
					g = SD.G_SAND
					if q < 0.035: o = on.call("shells")
				"mountain":
					g = SD.G_SNOW if SD.vnoise(x, y, 6.0, 21) > 0.72 else SD.G_ROCK
					o = on.call("boulder") if q < 0.13 else (on.call("pine") if q < 0.2 else 0)
				"snow":
					g = SD.G_SNOW
					o = on.call("pine") if q < 0.09 else (on.call("boulder") if q < 0.12 else 0)
				"volcano":
					g = SD.G_VOLC
					o = on.call("boulder") if q < 0.07 else 0
				"desert":
					g = SD.G_SAND
					if SD.vnoise(x, y, 8.0, 11) > 0.62:
						g = SD.G_REDSAND
						o = on.call("bush") if q < 0.05 else (on.call("boulder") if q < 0.1 else 0)
					else:
						o = on.call("palm") if q < 0.05 else (on.call("cactus") if q < 0.12 else 0)
				"savanna":
					g = SD.G_DRY
					o = on.call("tree") if q < 0.05 else (on.call("tall") if q < 0.28 else 0)
				"marsh":
					g = SD.G_MUD
					o = on.call("reeds") if q < 0.2 else 0
				"jungle":
					g = SD.G_MOSS
					o = on.call("tree") if q < 0.12 else (on.call("fruit") if q < 0.22 else (on.call("bush") if q < 0.3 else 0))
				"wildwood":
					g = SD.G_LEAF
					if SD.vnoise(x, y, 7.0, 13) > 0.66:
						g = SD.G_HEATH
						o = on.call("heather") if q < 0.28 else 0
					else:
						if q < 0.17: o = on.call("tree")
						elif q < 0.21: o = on.call("fruit")
						elif q < 0.26: o = on.call("oldlog")
						elif q < 0.30: o = on.call("bush")
						elif q < 0.35: o = on.call("hazel")
						elif q < 0.39: o = on.call("mush")
						elif q < 0.44: o = on.call("birch")
				"meadow":
					g = SD.G_GRASS
					if q < 0.03: o = on.call("tree")
					elif q < 0.075: o = on.call("flower")
					elif q < 0.1: o = on.call("tall")
					elif q < 0.115: o = on.call("bush")
			gnd[i] = g; obj[i] = o
	# ponds to fish in and fill buckets from
	for p in [[225.0, 20.0, 5.0], [45.0, 22.0, 3.2], [135.0, 22.0, 2.8], [290.0, 21.0, 2.4]]:
		var a := deg_to_rad(float(p[0]))
		var cx := SD.CX + sin(a) * float(p[1]); var cy := SD.CY - cos(a) * float(p[1])
		var rad: float = p[2]
		for y in range(int(cy - rad - 2), int(cy + rad + 3)):
			for x in range(int(cx - rad - 2), int(cx + rad + 3)):
				if x < 0 or y < 0 or x >= n or y >= n: continue
				var z := SD.zone_at(x, y)
				if z == "sea" or z == "beach" or z == "meadow": continue
				var d := Vector2(x + 0.5 - cx, y + 0.5 - cy).length() + (SD.vnoise(x, y, 3.0, 17) - 0.5) * 2.4
				if d < rad:
					gnd[y * n + x] = SD.G_WATER
					obj[y * n + x] = on.call("lily") if r.randf() < 0.06 else 0
				elif d < rad + 1.6 and z != "snow" and z != "volcano":
					gnd[y * n + x] = SD.G_MUD if z == "marsh" else gnd[y * n + x]
					if obj[y * n + x] == 0 and r.randf() < 0.3 and z == "marsh": obj[y * n + x] = on.call("reeds")
	# the Ranger Hut and campfire by the start
	for y in range(35, 47):
		for x in range(36, 46): obj[y * n + x] = 0
	obj[38 * n + 40] = on.call("hut")
	obj[39 * n + 43] = on.call("fire")
	obj[40 * n + 37] = on.call("flower"); obj[40 * n + 38] = on.call("flower"); obj[39 * n + 37] = on.call("flower")
	return {"gnd": gnd, "obj": obj}
