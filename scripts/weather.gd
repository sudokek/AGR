class_name Weather
extends Node3D
## A track's weather: sky, haze, what falls, the state of the road, and sound.
## Looks and sound only. It doesn't change how the ship drives. It can turn into
## another kind on a later lap, by fading.

## fall: how many flakes, how they move (m/s), how wide they are, how long a
## streak (seconds of movement) and their colour. haze is how thick the air is, and sun
## how bright it still is. The colors come from the scenery.
const KINDS := {
	"clear": {"name": "Clear"},
	"rain": {
		"name": "Rain", "wet": 0.85, "rain_sound": 0.15,
		"haze": 0.0014, "sun": 0.45,
		"fall": {"count": 2600, "speed": Vector3(4, -32, 2), "width": 0.03, "shutter": 0.022, "color": Color(0.75, 0.87, 1.0, 0.42)},
	},
	"storm": {
		"name": "Lightning storm", "wet": 1.0, "rain_sound": 0.2, "lightning": true,
		"haze": 0.002, "sun": 0.35,
		"fall": {"count": 4200, "speed": Vector3(14, -38, 6), "width": 0.03, "shutter": 0.026, "color": Color(0.72, 0.82, 1.0, 0.46)},
	},
	"snow": {
		"name": "Snow", "snow": 1.0,
		"haze": 0.0016, "sun": 0.7,
		"fall": {"count": 3000, "speed": Vector3(3, -5, 2), "width": 0.11, "shutter": 0.007, "color": Color(1, 1, 1, 0.85), "round": 1.0, "flutter": 0.7},
	},
	"fog": {
		"name": "Thick fog", "wet": 0.35,
		"haze": 0.0024, "sun": 0.6,
	},
	"heat": {
		"name": "Extreme heat", "heat": 1.0, "sun_shows": true,
		"haze": 0.0011, "sun": 2.1,
		"fall": {"count": 700, "speed": Vector3(9, 1.5, 4), "width": 0.07, "shutter": 0.006, "color": Color(1.0, 0.5, 0.15, 0.9), "round": 1.0, "flutter": 1.2, "shine": 2.2},
	},
}
const BOX := 60.0
## Seconds between flashes of lightning.
const STRIKES := Vector2(4.0, 11.0)
## Faster than this is a jump back to the start, not flying.
const JUMP := 600.0

## Seconds it takes for one kind of weather to fade into another.
const FADE := 15.0

## Without sound, for getting it ready out of sight.
var silent := false
## The kind there is, or that it is fading to.
var now := ""
## The kind of weather from each lap on: {1: "rain", 3: "storm"}.
var plan := {}
var _camera: Camera3D
var _ship: Ship
var _sun: DirectionalLight3D
var _sky: Environment
var _outside: Array[ShaderMaterial] = []
## How the sky, the air, the sun and the road look: with nothing falling, now, and
## when the fade began.
var _clear := {}
## The colors that go with the scenery, see Scenery.LOOKS.
var _air := {}
var _look := {}
var _from := {}
var _fade := 1.0
var _seconds := FADE
## How much there is of each kind, 0 to 1.
var _share := {}
## What falls, and the shimmer, by kind.
var _falls := {}
var _drifts := {}
var _shimmer: ShaderMaterial
var _things := {}
var _eye := Vector3.ZERO
var _going := Vector3.ZERO
var _amount := 1.0
var _next_strike := 3.0
var _thunder_in := -1.0
var _flash := 0.0
var _flash_light: DirectionalLight3D
var _bolt: MeshInstance3D
var _rain_sound: AudioStreamPlayer
var _thunder: AudioStreamPlayer


## The weather a track is raced in, from each lap on. The player can turn it off.
static func plan_of(layout: TrackLayout) -> Dictionary:
	var laps := {1: "clear"}
	if Settings.of("weather"):
		for lap: int in layout.weather_on_lap:
			if KINDS.has(layout.weather_on_lap[lap]):
				laps[lap] = layout.weather_on_lap[lap]
		if KINDS.has(layout.weather):
			laps[1] = layout.weather
	return laps


func start(laps: Dictionary, world: WorldEnvironment, sun: DirectionalLight3D, camera: Camera3D, ship: Ship, outside: Array[ShaderMaterial], air: Dictionary) -> void:
	plan = laps
	_air = air
	now = plan[1]
	_camera = camera
	_ship = ship
	_sun = sun
	_outside = outside
	var all_clear := plan.values().all(func(id: String) -> bool: return id == "clear")
	set_process(not all_clear)
	if all_clear:
		# The road may have been in other weather before.
		for state in ["wet", "snow", "heat"]:
			for material in outside:
				material.set_shader_parameter(state, 0.0)
	# A copy, as every other scene shares the original.
	_sky = world.environment.duplicate(true)
	world.environment = _sky
	_clear = _read_look()
	_sun.rotation_degrees = Vector3(air.low.x, air.low.y, 0.0)
	_sky.fog_enabled = true
	for id: String in plan.values():
		if not _share.has(id):
			_share[id] = 0.0
			_add_kind(id)
	turn_to(plan[1], 0.0)


## Another plan in the middle of a race, as when the player turns weather off.
func change_plan(laps: Dictionary, lap: int) -> void:
	plan = laps
	for id: String in plan.values():
		if not _share.has(id):
			_share[id] = 0.0
			_add_kind(id)
	var since := 1
	for from: int in plan:
		if from <= lap:
			since = maxi(since, from)
	set_process(true)
	turn_to(plan[since], 0.0)


## Takes over the glow, haze, brightness and reflections the player picked.
func follow_settings() -> void:
	_sky.glow_enabled = Settings.world.glow_enabled
	_sky.adjustment_enabled = Settings.world.adjustment_enabled
	_sky.adjustment_brightness = Settings.world.adjustment_brightness
	_sky.adjustment_saturation = Settings.world.adjustment_saturation
	_sky.adjustment_contrast = Settings.world.adjustment_contrast
	_sky.ssao_enabled = Settings.world.ssao_enabled
	_sky.ssil_enabled = Settings.world.ssil_enabled
	_sky.volumetric_fog_enabled = Settings.world.volumetric_fog_enabled
	_clear.thick = Settings.world.fog_density if Settings.world.fog_enabled else 0.0
	_show_look()


## For somebody who looks at another ship, which may be on any lap.
func look_at_ship(ship: Ship) -> void:
	_ship = ship
	var begun := plan.keys().filter(func(lap: int) -> bool: return lap <= maxi(ship.lap, 1))
	reach_lap(begun.max())


## Brings the weather of a lap, fading if that is another kind.
func reach_lap(lap: int) -> void:
	if plan.has(lap) and plan[lap] != now:
		turn_to(plan[lap], FADE)


## Back to the weather of the first lap, at once.
func restart() -> void:
	if _sky and (now != plan[1] or _fade < 1.0):
		turn_to(plan[1], 0.0)


func turn_to(id: String, seconds: float) -> void:
	now = id
	_from = _look
	_seconds = seconds
	_fade = 0.0 if seconds > 0.0 else 1.0
	if seconds <= 0.0:
		for other: String in _share:
			_share[other] = float(other == id)
	_show_look()


func _add_kind(id: String) -> void:
	var kind: Dictionary = KINDS[id]
	_things[id] = []
	if kind.has("fall"):
		_add_fall(id, kind.fall)
	if kind.has("heat"):
		_add_shimmer(id)
	if kind.has("rain_sound") and not _rain_sound:
		_rain_sound = _sound("res://assets/audio/rain.wav")
		var rain: AudioStreamWAV = _rain_sound.stream
		rain.loop_mode = AudioStreamWAV.LOOP_FORWARD
		rain.loop_end = int(rain.get_length() * rain.mix_rate)
	if kind.has("lightning"):
		_thunder = _sound("res://assets/audio/thunder.wav")
		_thunder.max_polyphony = 2
		_add_lightning()


## How it looks with nothing falling: the scenery's own colors.
func _read_look() -> Dictionary:
	var paint: ProceduralSkyMaterial = _sky.sky.sky_material
	return {
		"top": _air.clear[0], "horizon": _air.clear[1], "land": _air.clear[1].darkened(0.3), "below": _air.clear[0].darkened(0.5),
		"haze": _air.clear[2], "thick": _sky.fog_density if _sky.fog_enabled else 0.0, "over_sky": _sky.fog_sky_affect,
		"sun": _air.clear[3], "bright": _air.bright, "shine": _sun.light_specular, "disc": paint.sun_angle_max,
		"wet": 0.0, "snow": 0.0, "heat": 0.0,
	}


func _look_of(id: String) -> Dictionary:
	if id == "clear":
		return _clear
	var kind: Dictionary = KINDS[id]
	# Behind the clouds the sun still lights the scene, softly.
	var out: bool = kind.get("sun_shows", false)
	return {
		"top": _air.cloudy[0], "horizon": _air.cloudy[1], "land": _air.cloudy[1].darkened(0.3), "below": _air.cloudy[0].darkened(0.5),
		"haze": _air.cloudy[2], "thick": kind.haze, "over_sky": clampf(kind.haze * 200.0, 0.0, 0.9),
		"sun": _air.cloudy[3], "bright": kind.sun, "shine": _clear.shine if out else 0.0, "disc": _clear.disc if out else 0.0,
		"wet": kind.get("wet", 0.0), "snow": kind.get("snow", 0.0), "heat": kind.get("heat", 0.0),
	}


## Sets the sky, the air, the sun and the road to where the fade is.
func _show_look() -> void:
	var goal := _look_of(now)
	var along := smoothstep(0.0, 1.0, _fade)
	_look = goal
	if _fade < 1.0:
		_look = {}
		for part: String in goal:
			_look[part] = lerp(_from[part], goal[part], along)
	var paint: ProceduralSkyMaterial = _sky.sky.sky_material
	paint.sky_top_color = _look.top
	paint.sky_horizon_color = _look.horizon
	paint.ground_horizon_color = _look.land
	paint.ground_bottom_color = _look.below
	paint.sun_angle_max = _look.disc
	_sky.fog_light_color = _look.haze
	_sky.volumetric_fog_albedo = _look.haze.lerp(Color.WHITE, 0.4)
	_sky.fog_density = _look.thick
	_sky.fog_sky_affect = _look.over_sky
	_sky.ssr_enabled = maxf(goal.wet, _from.wet if _fade < 1.0 else 0.0) > 0.5 and Settings.of("reflections")
	_sun.light_color = _look.sun
	_sun.light_energy = _look.bright
	_sun.light_specular = _look.shine
	_sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY if _look.disc > 0.0 else DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	for state in ["wet", "snow", "heat"]:
		for material in _outside:
			material.set_shader_parameter(state, _look[state])
	for id: String in _things:
		for thing: Node3D in _things[id]:
			thing.visible = _share[id] > 0.0
	if _shimmer:
		_shimmer.set_shader_parameter("strength", _look.heat)


func _sound(path: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.bus = "Weather"
	add_child(player)
	return player


func _add_fall(id: String, fall: Dictionary) -> void:
	var paint := ShaderMaterial.new()
	_falls[id] = paint
	_drifts[id] = Vector3.ZERO
	paint.shader = preload("res://shaders/weather_fall.gdshader")
	paint.set_shader_parameter("box", BOX)
	paint.set_shader_parameter("width", fall.width)
	paint.set_shader_parameter("shutter", fall.shutter)
	paint.set_shader_parameter("tint", fall.color)
	paint.set_shader_parameter("round_shape", fall.get("round", 0.0))
	paint.set_shader_parameter("flutter", fall.get("flutter", 0.0))
	paint.set_shader_parameter("shine", fall.get("shine", 1.0))
	var quad := QuadMesh.new()
	quad.material = paint
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = quad
	multi.instance_count = fall.count
	for i in fall.count:
		multi.set_instance_transform(i, Transform3D())
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	_everywhere(id, node)


func _add_shimmer(id: String) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/heat_shimmer.gdshader")
	# Drawn before the flames and embers, which would vanish under it.
	material.render_priority = -100
	var quad := QuadMesh.new()
	quad.material = material
	var node := MeshInstance3D.new()
	node.mesh = quad
	_shimmer = material
	_everywhere(id, node)


## The shaders place these around the camera, so they must never be left out for
## seeming to be somewhere else.
func _everywhere(id: String, node: GeometryInstance3D) -> void:
	node.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_things[id].append(node)


func _process(delta: float) -> void:
	var under_roof: bool = _ship.layout.piece_at(_ship.s).get("tunnel", false)
	_amount = move_toward(_amount, 0.0 if under_roof else 1.0, delta * 4.0)
	if _fade < 1.0:
		_fade = minf(_fade + delta / _seconds, 1.0)
		for id: String in _share:
			_share[id] = move_toward(_share[id], float(id == now), delta / _seconds)
		if _fade == 1.0:
			for id: String in _share:
				_share[id] = float(id == now)
		_show_look()
	_move_falls(delta)
	if _rain_sound:
		var loud := 0.0
		for id: String in _share:
			loud += _share[id] * KINDS[id].get("rain_sound", 0.0)
		_rain_sound.volume_db = linear_to_db(maxf(loud * lerpf(0.25, 1.0, _amount), 0.0001))
		if _rain_sound.playing != (loud > 0.0 and not silent):
			_rain_sound.playing = not _rain_sound.playing
	if _thunder:
		_storm(delta)


func _move_falls(delta: float) -> void:
	var seen := _camera.get_global_transform_interpolated()
	var moved := (seen.origin - _eye) / maxf(delta, 0.001)
	_eye = seen.origin
	if moved.length() < JUMP:
		_going = _going.lerp(moved, 1.0 - exp(-14.0 * delta))
	for id: String in _falls:
		if _share[id] == 0.0:
			continue
		var fall: Vector3 = KINDS[id].fall.speed
		var paint: ShaderMaterial = _falls[id]
		# Kept small, as big numbers would make the flakes jitter.
		_drifts[id] = (_drifts[id] + fall * delta).posmod(BOX)
		paint.set_shader_parameter("eye", _eye)
		paint.set_shader_parameter("middle", _eye - seen.basis.z * BOX * 0.3)
		paint.set_shader_parameter("drift", _drifts[id])
		paint.set_shader_parameter("passing", fall - _going)
		paint.set_shader_parameter("amount", _amount * _share[id])


## Lightning lights up everything for a moment, and thunder follows it.
func _storm(delta: float) -> void:
	# Only once most of the storm is there.
	if KINDS[now].has("lightning") and _share[now] > 0.6:
		_next_strike -= delta
	if _next_strike <= 0.0:
		_next_strike = randf_range(STRIKES.x, STRIKES.y)
		strike()
	if _thunder_in > 0.0:
		_thunder_in -= delta
		if _thunder_in <= 0.0:
			_thunder.pitch_scale = randf_range(0.85, 1.15)
			if not silent:
				_thunder.play()
	var bright := _flash * Settings.share("flash")
	_sky.background_energy_multiplier = 1.0 + bright * 9.0
	_sky.fog_light_energy = 1.0 + bright * 4.0
	_flash_light.light_energy = bright * 1.6
	_flash_light.visible = bright > 0.01
	_bolt.visible = bright > 0.01
	_bolt.material_override.albedo_color.a = minf(bright * 1.5, 1.0)


func _add_lightning() -> void:
	_flash_light = DirectionalLight3D.new()
	_flash_light.light_color = Color(0.75, 0.82, 1.0)
	_flash_light.light_specular = 0.0
	_flash_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_flash_light.visible = false
	add_child(_flash_light)
	_bolt = MeshInstance3D.new()
	_bolt.visible = false
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_fog = true
	material.albedo_color = Color(2.2, 2.4, 3.0)
	_bolt.material_override = material
	add_child(_bolt)


## A jagged line from the clouds to the ground, with branches, facing the camera.
func _draw_bolt() -> void:
	var seen := _camera.global_transform
	var ahead := -seen.basis.z
	ahead.y = 0.0
	ahead = (ahead.normalized() if ahead.length() > 0.1 else Vector3.FORWARD).rotated(Vector3.UP, randf_range(-0.6, 0.6))
	var side := ahead.cross(Vector3.UP)
	var ground := seen.origin + ahead * randf_range(900.0, 1800.0)
	ground.y = Scenery.CITY_GROUND
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := ground + Vector3.UP * 1000.0
	while at.y > ground.y:
		var next := at + Vector3.DOWN * randf_range(35.0, 80.0) + side * randf_range(-45.0, 45.0)
		_add_stroke(mesh, at, next, side * 4.0)
		if randf() < 0.3:
			var lean := side * randf_range(25.0, 60.0) * (1.0 if randf() < 0.5 else -1.0)
			var tip := next
			for i in 3:
				var on := tip + lean * randf_range(0.6, 1.4) + Vector3.DOWN * randf_range(20.0, 60.0)
				_add_stroke(mesh, tip, on, side * (2.2 - i * 0.6))
				tip = on
		at = next
	_bolt.mesh = mesh.commit()
	_flash_light.basis = Basis.looking_at(Vector3.DOWN * 0.9 - ahead * 0.5, ahead)


func _add_stroke(mesh: SurfaceTool, from: Vector3, to: Vector3, half: Vector3) -> void:
	for corner: Vector3 in [from - half, from + half, to + half, from - half, to + half, to - half]:
		mesh.add_vertex(corner)


func strike() -> void:
	_draw_bolt()
	var tween := create_tween()
	for peak: float in [1.0, 0.25, 0.8, 0.0]:
		tween.tween_property(self, "_flash", peak, 0.05 if peak > 0.5 else 0.12 if peak > 0.0 else 0.5)
	_thunder_in = randf_range(0.4, 2.0)
	_thunder.volume_db = linear_to_db(randf_range(0.6, 1.0))
