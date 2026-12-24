class_name Weather
extends Node3D
## A track's weather: sky, haze, what falls, the state of the road, and sound.
## Looks and sound only. It doesn't change how the ship drives.

## fall: how many flakes, how they move (m/s), how wide they are, how long a
## streak (seconds of movement) and their colour. haze is how thick the air is.
const KINDS := {
	"clear": {"name": "Clear"},
	"rain": {
		"name": "Rain", "wet": 0.85, "rain_sound": 0.15,
		"sky": [Color(0.07, 0.09, 0.15), Color(0.3, 0.33, 0.42)], "haze": [Color(0.2, 0.23, 0.31), 0.0014],
		"sun": [Color(0.7, 0.8, 1.0), 0.45],
		"fall": {"count": 2600, "speed": Vector3(4, -32, 2), "width": 0.03, "shutter": 0.022, "color": Color(0.75, 0.87, 1.0, 0.42)},
	},
	"storm": {
		"name": "Lightning storm", "wet": 1.0, "rain_sound": 0.2, "lightning": true,
		"sky": [Color(0.02, 0.025, 0.05), Color(0.13, 0.13, 0.22)], "haze": [Color(0.09, 0.1, 0.17), 0.002],
		"sun": [Color(0.6, 0.7, 1.0), 0.35],
		"fall": {"count": 4200, "speed": Vector3(14, -38, 6), "width": 0.03, "shutter": 0.026, "color": Color(0.72, 0.82, 1.0, 0.46)},
	},
	"snow": {
		"name": "Snow", "snow": 1.0,
		"sky": [Color(0.3, 0.36, 0.5), Color(0.68, 0.72, 0.82)], "haze": [Color(0.6, 0.65, 0.76), 0.0022],
		"sun": [Color(0.85, 0.9, 1.0), 0.7],
		"fall": {"count": 3000, "speed": Vector3(3, -5, 2), "width": 0.11, "shutter": 0.007, "color": Color(1, 1, 1, 0.85), "round": 1.0, "flutter": 0.7},
	},
	"fog": {
		"name": "Thick fog", "wet": 0.35,
		"sky": [Color(0.2, 0.22, 0.28), Color(0.4, 0.42, 0.48)], "haze": [Color(0.38, 0.4, 0.46), 0.0058],
		"sun": [Color(0.9, 0.92, 1.0), 0.35],
	},
	"heat": {
		"name": "Extreme heat", "heat": 1.0, "sun_shows": true,
		"sky": [Color(0.55, 0.3, 0.14), Color(1.0, 0.66, 0.3)], "haze": [Color(0.85, 0.5, 0.24), 0.0011],
		"sun": [Color(1.0, 0.86, 0.6), 2.1],
		"fall": {"count": 700, "speed": Vector3(9, 1.5, 4), "width": 0.07, "shutter": 0.006, "color": Color(1.0, 0.5, 0.15, 0.9), "round": 1.0, "flutter": 1.2, "shine": 2.2},
	},
}
const BOX := 60.0
## Seconds between flashes of lightning.
const STRIKES := Vector2(4.0, 11.0)
## Faster than this is a jump back to the start, not flying.
const JUMP := 600.0

## Without sound, for getting it ready out of sight.
var silent := false
var kind := {}
var _camera: Camera3D
var _ship: Ship
var _sky: Environment
var _fall: ShaderMaterial
var _drift := Vector3.ZERO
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


## The weather a track is raced in, which the player can turn off.
static func of(layout: TrackLayout) -> String:
	return layout.weather if Settings.of("weather") and KINDS.has(layout.weather) else "clear"


func start(id: String, world: WorldEnvironment, sun: DirectionalLight3D, camera: Camera3D, ship: Ship, outside: Array[ShaderMaterial]) -> void:
	kind = KINDS[id]
	_camera = camera
	_ship = ship
	set_process(id != "clear")
	# Set even when clear: the road may have been in other weather before.
	for state in ["wet", "snow", "heat"]:
		for material in outside:
			material.set_shader_parameter(state, kind.get(state, 0.0))
	if id == "clear":
		return
	# A copy, as every other scene shares the original.
	_sky = world.environment.duplicate(true)
	world.environment = _sky
	var paint: ProceduralSkyMaterial = _sky.sky.sky_material
	paint.sky_top_color = kind.sky[0]
	paint.sky_horizon_color = kind.sky[1]
	paint.ground_horizon_color = kind.sky[1].darkened(0.3)
	paint.ground_bottom_color = kind.sky[0].darkened(0.5)
	_sky.fog_enabled = true
	_sky.fog_light_color = kind.haze[0]
	_sky.fog_density = kind.haze[1]
	_sky.fog_sky_affect = clampf(kind.haze[1] * 200.0, 0.0, 0.9)
	_sky.ssr_enabled = kind.get("wet", 0.0) > 0.5 and Settings.of("reflections")
	sun.light_color = kind.sun[0]
	sun.light_energy = kind.sun[1]
	if not kind.get("sun_shows", false):
		# Behind the clouds: it still lights the scene, softly.
		sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		sun.light_specular = 0.0
	if kind.has("fall"):
		_add_fall(kind.fall)
	if kind.has("heat"):
		_add_shimmer()
	if kind.has("rain_sound"):
		_rain_sound = _sound("res://assets/audio/rain.wav")
		var rain: AudioStreamWAV = _rain_sound.stream
		rain.loop_mode = AudioStreamWAV.LOOP_FORWARD
		rain.loop_end = int(rain.get_length() * rain.mix_rate)
		if not silent:
			_rain_sound.play()
	if kind.has("lightning"):
		_thunder = _sound("res://assets/audio/thunder.wav")
		_thunder.max_polyphony = 2
		_add_lightning()


func _sound(path: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.bus = "Weather"
	add_child(player)
	return player


func _add_fall(fall: Dictionary) -> void:
	_fall = ShaderMaterial.new()
	_fall.shader = preload("res://shaders/weather_fall.gdshader")
	_fall.set_shader_parameter("box", BOX)
	_fall.set_shader_parameter("width", fall.width)
	_fall.set_shader_parameter("shutter", fall.shutter)
	_fall.set_shader_parameter("tint", fall.color)
	_fall.set_shader_parameter("round_shape", fall.get("round", 0.0))
	_fall.set_shader_parameter("flutter", fall.get("flutter", 0.0))
	_fall.set_shader_parameter("shine", fall.get("shine", 1.0))
	var quad := QuadMesh.new()
	quad.material = _fall
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = quad
	multi.instance_count = fall.count
	for i in fall.count:
		multi.set_instance_transform(i, Transform3D())
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	_everywhere(node)


func _add_shimmer() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/heat_shimmer.gdshader")
	# Drawn before the flames and embers, which would vanish under it.
	material.render_priority = -100
	var quad := QuadMesh.new()
	quad.material = material
	var node := MeshInstance3D.new()
	node.mesh = quad
	_everywhere(node)


## The shaders place these around the camera, so they must never be left out for
## seeming to be somewhere else.
func _everywhere(node: GeometryInstance3D) -> void:
	node.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _process(delta: float) -> void:
	var under_roof: bool = _ship.layout.piece_at(_ship.s).get("tunnel", false)
	_amount = move_toward(_amount, 0.0 if under_roof else 1.0, delta * 4.0)
	if _fall:
		_move_fall(delta)
	if _rain_sound:
		_rain_sound.volume_db = linear_to_db(kind.rain_sound * lerpf(0.25, 1.0, _amount))
	if _thunder:
		_storm(delta)


func _move_fall(delta: float) -> void:
	var seen := _camera.get_global_transform_interpolated()
	var moved := (seen.origin - _eye) / maxf(delta, 0.001)
	_eye = seen.origin
	if moved.length() < JUMP:
		_going = _going.lerp(moved, 1.0 - exp(-14.0 * delta))
	var fall: Vector3 = kind.fall.speed
	# Kept small, as big numbers would make the flakes jitter.
	_drift = (_drift + fall * delta).posmod(BOX)
	_fall.set_shader_parameter("eye", _eye)
	_fall.set_shader_parameter("middle", _eye - seen.basis.z * BOX * 0.3)
	_fall.set_shader_parameter("drift", _drift)
	_fall.set_shader_parameter("passing", fall - _going)
	_fall.set_shader_parameter("amount", _amount)


## Lightning lights up everything for a moment, and thunder follows it.
func _storm(delta: float) -> void:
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
