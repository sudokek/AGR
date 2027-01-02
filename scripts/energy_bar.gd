class_name EnergyBar
extends Control
## The energy bar, which is fuel and health in one. It shows by itself where its energy goes: a boost
## burns it away from the end in the color of the ship's flame, and everything a boost has burnt glows
## on until it is let go of. A hit knocks a red piece off. The flame at its left end is the boost:
## gray and out while that is still closed, with a dull flicker when it is pressed anyway. Once boost
## opens it catches fire, and a light runs along the bar.

const SHADER := preload("res://shaders/energy_bar.gdshader")
## How much larger than the bar the picture is on each side, for the fire.
const ROOM := Vector2(70.0, 70.0)
## How far it leans to the right, for each unit up.
const LEAN := 0.27
const BODY := Color(0.25, 0.75, 1.0)
const LOW := Color(1.0, 0.25, 0.2)
const FILLS := Color(0.2, 1.0, 0.5)
const HIT := Color(1.0, 0.16, 0.1)
## Below this share of the bar it is red.
const LOW_ENERGY := Hud.LOW_ENERGY
## A share of the bar that goes at once is a hit. Less than that is a wall scraped or bad weather.
const AT_ONCE := 0.008
## What a boost, and a wall or bad weather, take of the bar in a second at most.
const BURNS := 0.2
const WEARS := 0.05
## Seconds without news of a ship flown elsewhere that all of that may have gone on for.
const UNHEARD := 0.25
## Seconds that the flame flickers, that it flares up, that the light runs along the bar, that embers
## glow on, and that what a hit took stays red.
const FLICKERS := 0.55
const FLARES := 0.45
const SWEEPS := 0.7
const EMBERS := 0.6
const WOUND := 0.5
const PIECE := 0.9

## How bright the fire of weather that eats at it is right now, 0 to 1, or -1 without any.
var wears := -1.0
## Whether it is lit up red because the next hit is the last.
var alarm := false
## Whether its edge glows red as little is left. Not for a ship that is only looked at.
var warns := false

var _paint := ShaderMaterial.new()
var _picture := ColorRect.new()
## Lies over the fire: the pieces that were knocked off.
var _over := Control.new()
var _sparks := CPUParticles2D.new()
var _of := 0
var _lap := 0
var _was_alive := true
var _was_burning := false
## Seconds since it last changed.
var _same := 0.0
## Whether anything lay over the fire the last time.
var _is_drawn := false
var _share := 1.0
var _burnt := 1.0
var _hurt := 1.0
var _embers := 0.0
var _wound := 0.0
var _fire := 0.0
var _open := true
var _lit := 1.0
var _pressed := false
## Seconds since the flame flickered, and since boost opened.
var _flickered := INF
var _opened := INF
## {shape, at, flies, turned, spins, since} each.
var _pieces: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_paint.shader = SHADER
	_paint.set_shader_parameter("room", ROOM)
	_paint.set_shader_parameter("lean", LEAN)
	_picture.material = _paint
	for part: Control in [_picture, _over]:
		part.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(part)
		part.set_anchors_preset(PRESET_FULL_RECT)
	_picture.offset_left = -ROOM.x
	_picture.offset_top = -ROOM.y
	_picture.offset_right = ROOM.x
	_picture.offset_bottom = ROOM.y
	_over.draw.connect(_draw_over)
	_sparks.emitting = false
	_sparks.amount = 40
	_sparks.lifetime = 0.55
	_sparks.local_coords = true
	_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sparks.emission_rect_extents = Vector2(4.0, 0.0)
	_sparks.direction = Vector2(1.0, -0.55)
	_sparks.spread = 28.0
	_sparks.gravity = Vector2(0.0, -60.0)
	_sparks.initial_velocity_min = 90.0
	_sparks.initial_velocity_max = 260.0
	_sparks.scale_amount_min = 2.5
	_sparks.scale_amount_max = 5.5
	var fade := Gradient.new()
	fade.set_color(0, Color(1.6, 1.6, 1.6))
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	_sparks.color_ramp = fade
	add_child(_sparks)
	resized.connect(_on_resized)
	_on_resized()


func _on_resized() -> void:
	_paint.set_shader_parameter("area", size + ROOM * 2.0)


## Where its fire is now, for the sparks that come off it.
func end() -> Vector2:
	return Vector2(size.x * _share, size.y * 0.5)


func show_ship(ship: Ship, delta: float) -> void:
	var share := clampf(ship.energy / ship.stats.max_energy, 0.0, 1.0)
	# Somebody else is being watched, it is back from a wreck with half a bar, or the race begins
	# again: none of that is a hit.
	if ship.get_instance_id() != _of or ship.alive and not _was_alive or ship.lap < _lap:
		_of = ship.get_instance_id()
		_start_over(ship, share)
	_lap = ship.lap
	_was_alive = ship.alive
	_note_boost(ship, delta)
	_note_losses(ship, share, delta)
	_share = share
	var color := BODY
	if ship.recharging:
		color = FILLS
	elif share < LOW_ENERGY and not ship.finished:
		color = LOW
	var rim := Color.TRANSPARENT
	if wears >= 0.0:
		rim = Hud.WEAR.lerp(Color(1.0, 0.85, 0.3), wears)
		_paint.set_shader_parameter("body", color.lerp(Hud.WEAR, 0.35 + 0.4 * wears))
	else:
		_paint.set_shader_parameter("body", color)
	if warns and wears < 0.0:
		# There may be hardly any red left in it, so its edge glows too.
		rim = Color(LOW, 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.009))
	_paint.set_shader_parameter("rim", rim)
	_paint.set_shader_parameter("back", Color(1.0, 0.1, 0.1, 0.9) if alarm else Color(0.0, 0.0, 0.0, 0.55))
	_paint.set_shader_parameter("flame", ship.fire_color())
	_sparks.emitting = ship.boosting and ship.alive
	_sparks.color = ship.fire_color()
	_sparks.position = end()
	_paint.set_shader_parameter("left", share)
	_paint.set_shader_parameter("burnt", maxf(_burnt, share))
	_paint.set_shader_parameter("hurt", maxf(_hurt, share))
	_paint.set_shader_parameter("lit", _lit)
	_paint.set_shader_parameter("flares", maxf(1.0 - _opened / FLARES, 0.0))
	_paint.set_shader_parameter("flickers", maxf(1.0 - _flickered / FLICKERS, 0.0))
	_paint.set_shader_parameter("sweep", lerpf(-0.1, 1.15, minf(_opened / SWEEPS, 1.0)))
	_paint.set_shader_parameter("sweeps", maxf(1.0 - _opened / SWEEPS, 0.0) ** 0.5)
	_paint.set_shader_parameter("fire", _fire)
	_paint.set_shader_parameter("embers", _embers)
	_paint.set_shader_parameter("wound", _wound)
	# Once more after the last of it, or that would stay.
	var is_drawn := not _pieces.is_empty()
	if is_drawn or _is_drawn:
		_over.queue_redraw()
	_is_drawn = is_drawn


func _start_over(ship: Ship, share: float) -> void:
	_share = share
	_burnt = share
	_hurt = share
	_embers = 0.0
	_wound = 0.0
	_fire = 0.0
	_same = 0.0
	_was_burning = false
	_open = _is_open(ship)
	_lit = float(_open)
	_pressed = true
	_flickered = INF
	_opened = INF
	_pieces.clear()
	_over.queue_redraw()


func _note_boost(ship: Ship, delta: float) -> void:
	_flickered += delta
	_opened += delta
	if _is_open(ship) != _open:
		_open = not _open
		_opened = 0.0 if _open else INF
	_lit = move_toward(_lit, float(_open), delta / 0.12)
	if ship.controls.boost and not _pressed and not _open and ship.alive and not ship.remote:
		_flickered = 0.0
	_pressed = ship.controls.boost


## What another computer tells of a ship leaves this out.
func _is_open(ship: Ship) -> bool:
	return ship.boost_ready or ship.remote and ship.lap > 1


func _note_losses(ship: Ship, share: float, delta: float) -> void:
	var lost := _share - share
	var burns := ship.boosting and ship.alive
	if burns:
		if _embers <= 0.0:
			_burnt = _share
		_embers = 1.0
	else:
		_embers = maxf(_embers - delta / EMBERS, 0.0)
	_fire = lerpf(_fire, float(burns), 1.0 - exp(-(22.0 if burns else 9.0) * delta))
	_wound = maxf(_wound - delta / WOUND, 0.0)
	# What another computer tells comes in steps, and now and then one is late.
	_same += delta
	var over := minf(_same, UNHEARD) if ship.remote else delta
	if lost != 0.0:
		_same = 0.0
	var burnt := burns or _was_burning
	_was_burning = burns
	if lost > AT_ONCE + (BURNS if burnt else WEARS) * over:
		_hurt = _share if _wound <= 0.0 else maxf(_hurt, _share)
		_wound = 1.0
		_break_off(share, _share)
	elif lost > 0.0 and not burnt:
		if _wound <= 0.0:
			_hurt = _share
		_wound = maxf(_wound, 0.7)


## The piece between these two shares of the bar flies off, in as many bits as it has plates.
func _break_off(from: float, to: float) -> void:
	var cuts := PackedFloat32Array([from])
	for i in range(ceili(from * 10.0 + 0.001), ceili(to * 10.0)):
		cuts.append(i / 10.0)
	cuts.append(to)
	for i in range(1, cuts.size()):
		var wide := maxf((cuts[i] - cuts[i - 1]) * size.x, 5.0)
		var high := size.y * 0.5
		var shape := PackedVector2Array([Vector2(-wide * 0.5 + high * LEAN, -high), Vector2(wide * 0.5 + high * LEAN, -high), Vector2(wide * 0.5 - high * LEAN, high), Vector2(-wide * 0.5 - high * LEAN, high)])
		_pieces.append({"shape": shape, "at": Vector2((cuts[i] + cuts[i - 1]) * 0.5 * size.x, high), "flies": Vector2(randf_range(40.0, 130.0) + 50.0 * i, randf_range(-330.0, -250.0)), "turned": 0.0, "spins": randf_range(3.0, 6.0), "since": 0.0})


func _draw_over() -> void:
	var delta := get_process_delta_time()
	for piece in _pieces:
		piece.since += delta
		piece.flies.y += 900.0 * delta
		piece.at += piece.flies * delta
		piece.turned += piece.spins * delta
		_over.draw_set_transform(piece.at, piece.turned)
		var gone: float = piece.since / PIECE
		# White for a blink, then red.
		var there := maxf(1.0 - gone * gone, 0.0)
		var edge: PackedVector2Array = piece.shape.duplicate()
		edge.append_array([edge[0], edge[1]])
		_over.draw_polyline(edge, Color(0.08, 0.0, 0.0, there), 6.0, true)
		_over.draw_colored_polygon(piece.shape, Color(HIT.lerp(Color.WHITE, maxf(1.0 - piece.since / 0.09, 0.0)), there))
		_over.draw_colored_polygon(PackedVector2Array([piece.shape[0], piece.shape[1], piece.shape[1].lerp(piece.shape[2], 0.42), piece.shape[0].lerp(piece.shape[3], 0.42)]), Color(1.0, 0.5, 0.42, there))
	_pieces = _pieces.filter(func(piece: Dictionary) -> bool: return piece.since < PIECE)
