extends Node
## Checks the question picker: no repeats across a whole run of 30 landscapes, and rising difficulty.
var main
func _ready() -> void:
	Data.save = {"rescued": [], "gems": 0, "trails": {"1": {"order": [], "idx": 0, "seed": 1, "levels": {}}}, "read": false}
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	var seen := {}
	var dup := 0
	var tiers := []
	var ids: Array = Data.ids
	for lvl in 30:
		var an: String = ids[lvl % ids.size()]
		var qs: Array = []
		for s in 4: qs += Data.questions(1, rng, an)
		qs += Data.questions(3, rng, an)
		for q in qs:
			if seen.has(q.id): dup += 1
			seen[q.id] = true
		tiers.append(Data.tier())
		if lvl in [0, 10, 20, 29]: print("level ", lvl + 1, " tier ", Data.tier(), ": ", qs.map(func(q): return q.q))
		Data.save.trails["1"].levels["l%d" % lvl] = {"status": "safe"}
	print("questions asked ", seen.size(), " repeats ", dup, " tiers ", tiers)
	get_tree().quit()
