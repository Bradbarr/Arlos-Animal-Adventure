class_name Player
extends Node2D
## The ranger. Same walking, stepping and jumping as the original game, but tuned for feel:
## acceleration, coyote time (a late jump still works), jump buffering (an early jump press still works),
## variable jump height (let go early for a small hop) and squash and stretch.

signal jumped
signal landed(speed: float)
signal stepped

const RUN := 84.0
const WATER_RUN := 56.0
const ACCEL := 820.0
const BRAKE := 1100.0
const JUMP_V := -255.0
const G_UP := 700.0
const G_DOWN := 1050.0
const COYOTE := 0.1
const BUFFER := 0.13

var lv                       # the Level
var vx := 0.0
var vy := 0.0
var on_ground := true
var face := 1
var coyote := 0.0
var buffer := 0.0
var search_t := 0.0
var cheer_t := 0.0
var walk_t := 0.0
var frozen := false
var auto_x = null            # tap-to-walk target
var spr := Sprite2D.new()
var carry_spr := Sprite2D.new()
var carrying := ""
var _step_t := 0.0

func _ready() -> void:
	spr.centered = false; spr.offset = -Data.RANGER_ORIGIN; spr.texture = Data.ranger(0)
	carry_spr.centered = false; carry_spr.offset = -Data.ANIMAL_ORIGIN; carry_spr.z_index = -1; carry_spr.visible = false
	add_child(carry_spr); add_child(spr)

func set_carry(id: String) -> void:
	carrying = id; carry_spr.visible = id != ""
	if id != "": carry_spr.texture = Data.animal(id, true, 0)

func jump() -> void:
	vy = JUMP_V; on_ground = false; coyote = 0.0; buffer = 0.0
	spr.scale = Vector2(0.78, 1.25)
	Sfx.play("jump"); jumped.emit()

func tick(dt: float) -> void:
	var mv := 0.0
	if not frozen:
		mv = Input.get_axis("left", "right")
		if absf(mv) < 0.35: mv = 0.0
		mv = signf(mv)
		if mv != 0.0: auto_x = null
		elif auto_x != null:
			var d: float = auto_x - position.x
			if absf(d) < 3.0: auto_x = null
			else: mv = signf(d)
	if search_t > 0.0: search_t -= dt; mv = 0.0
	if cheer_t > 0.0: cheer_t -= dt
	var in_water: bool = lv.is_water_at(position.x) and on_ground
	var vmax := WATER_RUN if in_water else RUN
	vx = move_toward(vx, mv * vmax, (ACCEL if mv != 0.0 else BRAKE) * dt)
	if mv != 0.0: face = int(mv)
	var nx := clampf(position.x + vx * dt, 6.0, lv.world_w - 6.0)
	nx = lv.gate_limit(position.x, nx)
	# steps up to 17px are walked up; anything taller is a wall (unless it is jumped)
	var top: float = minf(lv.gy(nx - 4.0), lv.gy(nx + 4.0))
	if top < position.y - 0.5:
		if on_ground and position.y - top <= 17.0: position.y = top
		else:
			nx = position.x; vx = 0.0
			if on_ground and mv != 0.0 and (auto_x != null or Data.edition.get("autohop", false)): jump()
	position.x = nx
	# jumping: coyote time + buffered press
	coyote = COYOTE if on_ground else coyote - dt
	if not frozen and Input.is_action_just_pressed("jump"): buffer = BUFFER
	else: buffer -= dt
	if buffer > 0.0 and coyote > 0.0 and search_t <= 0.0 and not frozen: jump()
	var g := G_UP if vy < 0.0 else G_DOWN
	if vy < 0.0 and not Input.is_action_pressed("jump") and not auto_x: g *= 2.2   # let go early = small hop
	vy += g * dt
	var py := position.y
	position.y += vy * dt
	var fl: float = lv.floor_at(position.x, py)
	if position.y >= fl:
		if not on_ground and vy > 120.0:
			var k := clampf(vy / 420.0, 0.0, 1.0)
			spr.scale = Vector2(1.0 + 0.3 * k, 1.0 - 0.28 * k)
			landed.emit(vy)
		position.y = fl; vy = 0.0; on_ground = true
	elif position.y < fl - 1.0: on_ground = false
	# footsteps
	if on_ground and absf(vx) > 20.0:
		_step_t -= dt
		if _step_t <= 0.0: _step_t = 0.17 if not in_water else 0.28; stepped.emit()
	# pose
	spr.scale = spr.scale.lerp(Vector2.ONE, minf(1.0, dt * 14.0))
	spr.flip_h = face < 0
	var fi := 0
	if search_t > 0.0: fi = 6
	elif cheer_t > 0.0: fi = 7 + (int(Time.get_ticks_msec() / 180) % 2)
	elif not on_ground: fi = 5
	elif absf(vx) > 6.0:
		walk_t += dt * absf(vx) / vmax
		fi = 1 + (int(walk_t * 9.0) % 4)
	else: walk_t = 0.0
	spr.texture = Data.ranger(fi)
	if carrying != "":
		carry_spr.position = Vector2(-8 * face, -11 + (1 if fi in [2, 4] else 0))
		carry_spr.texture = Data.animal(carrying, true, int(Time.get_ticks_msec() / 260) % 2)
		carry_spr.flip_h = face < 0
