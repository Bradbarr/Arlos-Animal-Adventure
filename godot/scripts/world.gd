class_name WorldGen
extends RefCounted
## Builds one landscape from a seed, the same way the original game did: three zones
## (flat, hills, ledges or a stream), hiding places, clues, treasure and Ranger Signs.
## Ground height is counted in tiles: bigger numbers are LOWER ground.

const TS := 16
const GB := 160          # y of ground level 0
const BW := 112          # columns in one landscape
const TAIL := 14         # spare flat columns after the gate

static func shuffle(a: Array, r: RandomNumberGenerator) -> Array:
	for i in range(a.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var t = a[i]; a[i] = a[j]; a[j] = t
	return a

static func make(bid: String, seed: int, diff: int) -> Dictionary:
	var B: Dictionary = Data.biomes[bid]
	var r := RandomNumberGenerator.new(); r.seed = seed
	var N := BW + TAIL
	var h := PackedInt32Array(); h.resize(N)
	var water := PackedByteArray(); water.resize(N)
	var ZW := int((BW - 24) / 3)
	var wl: int = int(B.get("water", 0))
	var kinds: Array = ["stream", "ledges", "stream"] if wl > 1 else (["stream", "hills", "ledges"] if wl > 0 else ["flat", "hills", "ledges"])
	shuffle(kinds, r)
	var lv := 0; var run := 0
	for z in 3:
		var z0 := 6 + z * ZW
		var hill: bool = kinds[z] == "hills"
		for c in range(z0, z0 + ZW):
			if run <= 0 and r.randf() < (0.45 if hill else 0.25):
				var st := (-1 if r.randf() < 0.5 else 1) * (2 if r.randf() < (0.4 if hill else 0.2) else 1)
				lv = clampi(lv + st, -4 if hill else -2, 2 if hill else 1)
				run = 2 + int(r.randf() * 4)
			h[c] = lv; run -= 1
	_sweep(h, N)
	var pl: Array = []
	for z in 3:
		var z0 := 6 + z * ZW
		if kinds[z] == "stream":
			var ln := 7 + int(r.randf() * 4)
			var s := z0 + 3 + int(r.randf() * maxi(1, ZW - ln - 7))
			var L := h[s - 1]
			for c in range(s - 1, s + ln + 1): h[c] = L
			for c in range(s, s + ln):
				h[c] = L + 1; water[c] = 1
			for q in [s + 2 + int(r.randf() * 2), s + ln - 3]:
				water[q] = 0; h[q] = L
		elif kinds[z] == "ledges":
			var n := 2 + (1 if r.randf() < 0.5 else 0)
			for j in n:
				pl.append({"c": z0 + 3 + j * int((ZW - 6) / n) + int(r.randf() * 3), "len": 3 + int(r.randf() * 2)})
	_sweep(h, N)
	var plats: Array = []
	for p in pl:
		var top := 99; var ok := true
		for c in range(p.c, p.c + p.len):
			if water[c] == 1: ok = false
			top = mini(top, h[c])
		if not ok: continue
		plats.append({"c": p.c, "len": p.len, "y": GB + top * TS - 30, "x0": p.c * TS, "x1": (p.c + p.len) * TS})
	# --- hiding places ---
	var cand: Array = []
	for c in range(8, BW - 18):
		if water[c] == 0 and water[c - 1] == 0 and water[c + 1] == 0 and h[c] == h[c - 1] and h[c] == h[c + 1]: cand.append(c)
	shuffle(cand, r)
	var nspots := 8 + diff
	var ch: Array = []
	for gap in [9, 6, 4, 3]:
		for c in cand:
			if ch.size() >= nspots: break
			if ch.all(func(q): return absi(q - c) >= gap): ch.append(c)
	for i in ch.size():
		if ch[i] > BW * 0.3:
			var t = ch[0]; ch[0] = ch[i]; ch[i] = t; break
	var spots: Array = []
	var hint_n := 2 if diff == 0 else 1
	var hides: Array = B.hides
	for k in ch.size():
		var content := "empty"
		if k == 0: content = "baby"
		else:
			var q := r.randf()
			if q < 0.5: content = "decoy:" + str(B.decoys[r.randi() % B.decoys.size()])
			elif q < 0.72 and hint_n > 0:
				content = "hint"; hint_n -= 1
		spots.append({"key": "s%d" % ch[k], "col": ch[k], "x": ch[k] * TS + 8, "type": hides[r.randi() % hides.size()], "content": content, "shake": 0.0, "pop": 0.0, "searched": false})
	var used := {}
	for c in ch: used[c] = true
	# --- treasure ---
	var gems: Array = []
	var gk := 0
	var c := 5
	while c < BW - 12:
		var hi := r.randf() < 0.35
		if not used.has(c) and water[c] == 0:
			gems.append({"key": "g%d" % gk, "x": c * TS + 8, "y": GB + h[c] * TS - (34 if hi else 10), "got": false}); gk += 1
		c += 5 + int(r.randf() * 5)
	for p in plats:
		for k in p.len:
			gems.append({"key": "g%d" % gk, "x": (p.c + k) * TS + 8, "y": p.y - 10, "got": false}); gk += 1
	# --- clues on the ground ---
	var clues: Array = []
	for z in 3:
		for k in 2:
			var cc := 6 + z * ZW + int(ZW * (0.25 + k * 0.5)) + int(r.randf() * 3)
			if water[cc] == 0 and not used.has(cc) and not used.has(cc - 1) and not used.has(cc + 1):
				clues.append({"key": "c%d%d" % [z, k], "x": cc * TS + 8, "col": cc, "kind": (z + k) % 3, "got": false})
	# --- Ranger Signs: one quick question each ---
	var qs: Array = []
	var tries := 0
	while qs.size() < 4 and tries < 200:
		tries += 1
		var cc := 12 + int(r.randf() * (BW - 30))
		if water[cc] == 1 or h[cc] != h[cc - 1] or h[cc] != h[cc + 1] or used.has(cc) or used.has(cc - 1) or used.has(cc + 1): continue
		if qs.any(func(q): return absi(q.col - cc) < 14) or clues.any(func(q): return absi(q.col - cc) < 2): continue
		qs.append({"key": "q%d" % qs.size(), "x": cc * TS + 8, "col": cc, "done": false})
	# --- trees and plants ---
	var props: Array = []
	var last_t := -9
	for cc in range(1, BW):
		if water[cc] == 1 or ch.any(func(q): return absi(q - cc) <= 1) or clues.any(func(q): return q.col == cc) or qs.any(func(q): return absi(q.col - cc) <= 1): continue
		if cc > BW - 12 and cc < BW + 2: continue
		var q := r.randf()
		if cc < BW - 12 and cc > 2 and q < 0.15 and cc - last_t >= 3 and h[cc] == h[cc + 1]:
			props.append({"k": "tree", "name": B.trees[r.randi() % B.trees.size()], "x": cc * TS + 8, "col": cc, "seed": r.randf() * 10.0, "v": r.randi() % 2}); last_t = cc
		elif q < 0.36:
			props.append({"k": "decor", "name": B.decor[r.randi() % B.decor.size()], "x": cc * TS + 4 + r.randi() % 8, "col": cc, "seed": r.randf() * 10.0, "v": r.randi() % 2})
	for cc in range(BW + 3, N - 1):
		if r.randf() < 0.22 and cc % 3 == 0: props.append({"k": "tree", "name": B.trees[r.randi() % B.trees.size()], "x": cc * TS + 8, "col": cc, "seed": r.randf() * 10.0, "v": r.randi() % 2})
	return {"N": N, "h": h, "water": water, "plats": plats, "spots": spots, "gems": gems, "clues": clues, "qs": qs, "props": props,
		"tent_col": BW - 9, "gate_col": BW - 3, "start_x": 40.0}

static func _sweep(h: PackedInt32Array, N: int) -> void:
	for c in range(1, N): h[c] = clampi(h[c], h[c - 1] - 2, h[c - 1] + 2)
	for c in range(N - 2, -1, -1): h[c] = clampi(h[c], h[c + 1] - 2, h[c + 1] + 2)
