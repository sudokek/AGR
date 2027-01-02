class_name LastLap
extends Node3D
## The end of the grand final out of the champion's cockpit, as it happens: the ships of FinalLap on
## the map that MenuShow has, with sparks, and the one who comes apart. show_at() puts everybody
## where they are at a moment and works out where his eyes are. At the end the view leaves
## his seat, and he flies off without it, see leave().

## What the lamp over his nose lights, and nothing else.
const OWN := 1 << 19
const HIGH := 1.15
const SPARKS := 44
## How wide he sees (degrees), and how much wider as he is pushed forward. In a race it is as wide.
const WIDE := 94.0
const WIDER := 18.0
const SPARK_TIME := 0.7
## How much somebody takes until they smoke, and how many do at most.
const SMOKES_AT := 3.2
const MOST_SMOKE := 5
## How far along the road a ship's lean is an average of (m), so that no bend starts with a jerk.
const LEAN_OVER := [-60.0, 0.0, 60.0, 120.0, 180.0, 240.0]
## How fast he gets away once the view has left him (m/s²).
const GETS_AWAY := 45.0
## The parts of the lap that rehearse() goes through.
const REHEARSED := [66.0, 65.3, 63.0, 60.0, 57.0, 54.0, 52.0, 49.0, 46.0, 44.4, 40.0, 36.0, 33.0, 30.7, 27.0, 25.0, 22.0, 20.9, 20.6, 17.0, 13.8, 13.5, 11.0, 8.0, 5.7, 4.5, 2.0, 0.0, -4.0]

## Where his eyes are, which way they look, and how wide.
var eye := Transform3D.IDENTITY
var fov := WIDE
## Seconds until he is over the line.
var left := 0.0

var _layout: TrackLayout
var _ships := {}
## By id: the flames behind them, and the smoke of those who have taken too much.
var _flames := {}
var _smokes := {}
var _sparks: MultiMesh
var _burnt := {}
## By who is out: what is left of them, and what they come apart into.
var _wrecks := {}
var _parts := {}
var _room: Node3D
var _boom := SoundBarrier.new()
var _blur := MeshInstance3D.new()
var _blur_paint := ShaderMaterial.new()
var _air := MeshInstance3D.new()
var _air_paint := ShaderMaterial.new()
var _lamp: OmniLight3D
var _glass := MeshInstance3D.new()
var _lines: Array[GeometryInstance3D] = []
## How long ago the view has left his seat (s).
var _gone := 0.0


func _init(layout: TrackLayout) -> void:
	_layout = layout
	FinalLap.learn()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	_add_speed()
	for id: String in [FinalLap.CHAMPION] + FinalLap.RIVALS:
		var choice := ShipBuild.choice_of(id)
		var ship := Node3D.new()
		var model := ShipBuild.model(choice)
		model.scale = Vector3.ONE * Ship.SIZE
		ship.add_child(model)
		_flames[id] = ShipBuild.flames(choice)
		for flame: MeshInstance3D in _flames[id]:
			model.add_child(flame)
		(model.get_child(0) as MeshInstance3D).set_instance_shader_parameter("rush", 1.0)
		add_child(ship)
		_ships[id] = ship
	for id: String in FinalLap.OUTS:
		var out := ShipBuild.choice_of(id)
		_parts[id] = ShipBuild.wreck_parts(out, ShipTune.stats_for(out))
	_open_cockpit()
	_add_sparks()
	_add_smoke()
	add_child(_boom)


## Everything that the lap shows is drawn once, in the dark, so that nothing holds it up later.
func rehearse(see: Callable, eye: Camera3D) -> void:
	var out := -1
	for at: float in REHEARSED:
		show_at(at)
		see.call()
		# Only somebody's wreck brings anything that wasn't there before.
		if _wrecks.size() != out:
			out = _wrecks.size()
			await Loader.settle_view(eye)
		await get_tree().process_frame
		await get_tree().process_frame
	# The way out of the cockpit too, where some of it can be seen through.
	for share: float in [0.5, 0.0]:
		_open_up(share)
		_ask_again()
		see.call()
		await Loader.settle_view(eye)
		for i in 3:
			await get_tree().process_frame
	_glass.hide()
	for id: String in _wrecks:
		(_wrecks[id] as Node3D).queue_free()
		(_ships[id] as Node3D).show()
	_wrecks.clear()


## Puts everybody where they are so many seconds before he is over the line.
func show_at(now: float) -> void:
	left = now
	for id: String in _ships:
		(_ships[id] as Node3D).transform = _stand(id, left)
		_burn(id)
	var own: Transform3D = _ships[FinalLap.CHAMPION].transform
	_show_sparks()
	_break_up()
	# The vapor shoots over him from the tip of his nose.
	_boom.over(own, (FinalLap.SURGE - left) / 0.3)
	_look(own)
	_show_speed(own)


## What makes it look as fast as it is in a race, see SpeedFeel: what is beside the road smears past, and
## air streams off his nose.
func _add_speed() -> void:
	_blur_paint.shader = preload("res://shaders/speed_blur.gdshader")
	_blur_paint.render_priority = -99
	var quad := QuadMesh.new()
	quad.material = _blur_paint
	_blur.mesh = quad
	_blur.custom_aabb = AABB(Vector3.ONE * -50000.0, Vector3.ONE * 100000.0)
	_air_paint.shader = preload("res://shaders/speed_air.gdshader")
	_air_paint.set_shader_parameter("clear", Vector2(0.45, 0.9))
	_air.mesh = SpeedFeel._shell()
	_air.material_override = _air_paint
	for part: MeshInstance3D in [_blur, _air]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)


func _show_speed(own: Transform3D) -> void:
	var push := FinalLap.thrust(left)
	# As fast as he is by now, and as slow as it is seen.
	var fast := (FinalLap.at(FinalLap.CHAMPION, left - 0.02).x - FinalLap.at(FinalLap.CHAMPION, left + 0.02).x) / 0.04
	var past := clampf(inverse_lerp(SpeedFeel.FROM, SpeedFeel.TO, fast), 0.0, 1.0)
	var level: Array = SpeedFeel.LEVELS.get(Settings.of("blur"), [])
	_blur.visible = not level.is_empty() and past > 0.01 and _gone == 0.0
	if _blur.visible:
		var at := place()
		var road := _layout.on_road(at.x, at.y)
		var longer: float = level[2] * (1.0 + SpeedFeel.BOOST_LONGER * push) * FinalLap.pace(left)
		_blur_paint.set_shader_parameter("looks", level[0])
		_blur_paint.set_shader_parameter("apart", level[1])
		_blur_paint.set_shader_parameter("strength", smoothstep(0.0, SpeedFeel.BLUR_FULL, past))
		_blur_paint.set_shader_parameter("flies", -road.basis.z * fast * SpeedFeel.SHUTTER * longer)
		_blur_paint.set_shader_parameter("longest", lerpf(SpeedFeel.LONGEST.x, SpeedFeel.LONGEST.y, past) * longer)
		_blur_paint.set_shader_parameter("road_at", road.origin + road.basis.x * -at.y)
		_blur_paint.set_shader_parameter("road_up", road.basis.y)
		_blur_paint.set_shader_parameter("road_side", road.basis.x)
		var near := PackedVector3Array([own.origin])
		for id: String in _ships:
			var there: Vector3 = _ships[id].position
			if id != FinalLap.CHAMPION and near.size() < SpeedFeel.SHIPS and there.distance_to(own.origin) < SpeedFeel.NEAR:
				near.append(there)
		_blur_paint.set_shader_parameter("ship_count", near.size())
		near.resize(SpeedFeel.SHIPS)
		_blur_paint.set_shader_parameter("ships", near)
	var much: float = (SpeedFeel.AIR.y * past + SpeedFeel.BOOST_AIR * push) * Settings.share("lines")
	_air.visible = much > 0.01 and _gone == 0.0
	_air.transform = own
	_air_paint.set_shader_parameter("strength", much)
	_air_paint.set_shader_parameter("flown", fposmod(-left * SpeedFeel.STREAMS.y, 1000.0))
	_air_paint.set_shader_parameter("hot", smoothstep(SpeedFeel.HOT.x, SpeedFeel.HOT.y, past + 0.2 * push))


## Their engines burn and glow as they do in a race, see Ship: all of them at full throttle, longer on
## a boost, and most of all as it starts. They swing out as somebody goes aside.
func _burn(id: String) -> void:
	var power := FinalLap.power(id, left)
	var burst := 0.7 * maxf(power - FinalLap.power(id, left + 0.2), 0.0)
	var aside := (FinalLap.at(id, left - 0.05).y - FinalLap.at(id, left + 0.05).y) * 10.0
	var length := 4.3 + 6.5 * (power - 1.0) + 2.5 * burst
	for flame: MeshInstance3D in _flames[id]:
		flame.scale.y = length * (1.0 + 0.3 * clampf(-aside / 30.0, -1.0, 1.0) * signf(flame.position.x)) * randf_range(0.93, 1.07)
		flame.rotation.y = clampf(-aside / 30.0, -1.0, 1.0) * 0.2
		ShipBuild.fire_up(flame, power + 0.4 * burst)
	(_ships[id].get_child(0).get_child(0) as MeshInstance3D).set_instance_shader_parameter("heat", power + 0.4 * burst)
	if _smokes.has(id):
		(_smokes[id][0] as CPUParticles3D).emitting = left < _smokes[id][1] and not _wrecks.has(id)


## Whoever has been hit hard for the third time trails smoke from then on.
func _add_smoke() -> void:
	var taken := {}
	for hit: Dictionary in FinalLap.hits():
		for id: String in [hit.one, hit.other]:
			taken[id] = float(taken.get(id, 0.0)) + float(hit.size)
			if taken[id] > SMOKES_AT and not _smokes.has(id) and _smokes.size() < MOST_SMOKE:
				var smoke := Smoke.make("trail")
				smoke.position = Vector3(0.0, 0.4, 0.9)
				smoke.emitting = false
				_ships[id].add_child(smoke)
				_smokes[id] = [smoke, float(hit.when)]


## It is over. One thing in each frame, as all at once would hold up the picture.
func go_away() -> void:
	hide()
	for thing in get_children():
		thing.queue_free()
		await get_tree().process_frame
	queue_free()


## The view leaves his seat: his canopy is closed again, and he flies off. `delta` is in seconds.
func leave(delta: float) -> void:
	_gone += delta
	_open_up(smoothstep(0.0, 0.55, _gone))


## How much of the cockpit is gone, and of the canopy there, 0 to 1.
func _open_up(share: float) -> void:
	for one in _lines:
		one.transparency = share
	_room.visible = share < 1.0
	_glass.visible = true
	_glass.transparency = 1.0 - share
	_lamp.light_energy = 1.7 * (1.0 - share)


## What is see-through then is prepared for that, see WarmUp.
func _ask_again() -> void:
	for one: GeometryInstance3D in _lines + [_glass]:
		WarmUp.ask_again(one)


## How far along the road the champion is (m), and how far from its middle.
func place() -> Vector2:
	return _place(FinalLap.CHAMPION, left)


func _place(id: String, when: float) -> Vector2:
	var at := FinalLap.at(id, when)
	if id == FinalLap.CHAMPION:
		at.x += 0.5 * GETS_AWAY * _gone * _gone
	return Vector2(fposmod(at.x, _layout.length), at.y)


func _stand(id: String, when: float) -> Transform3D:
	var at := _place(id, when)
	var aside := (FinalLap.at(id, when - 0.1).y - at.y) * 10.0
	var bend := 0.0
	for off: float in LEAN_OVER:
		bend += _layout.turn_curve(fposmod(at.x + off, _layout.length)) / LEAN_OVER.size()
	var lean := clampf(-bend * 60.0 - aside * 0.035, -0.5, 0.5)
	if id == FinalLap.CHAMPION:
		# His head stays steadier than their ships.
		var soft := 0.0
		for i in range(-9, 10):
			soft += _layout.turn_curve(fposmod(at.x + 95.0 + i * 42.0, _layout.length)) * (0.5 + 0.5 * cos(PI * i / 10.0)) / 10.0
		lean = 0.3 * tanh((-soft * 45.0 - aside * 0.012) / 0.3)
	# They point where they are going.
	return _layout.on_road(at.x, at.y) * Transform3D(Basis(Vector3.UP, clampf(-aside / FinalLap.PACE * 1.6, -0.2, 0.2)) * Basis(Vector3.BACK, lean), Vector3(0, HIGH + sin(when * 2.3 + at.y) * 0.1, 0))


## He looks into the bends, and over at the heavy one as they are side by side.
func _look(own: Transform3D) -> void:
	var at := place()
	var on := _layout.on_road(fposmod(at.x + 150.0, _layout.length), at.y * 0.6).origin
	var from := own * (CockpitView.eyes(FinalLap.CHAMPION) * Ship.SIZE)
	var way := (own.basis.inverse() * (on + own.basis.y * 1.6 - from)).normalized()
	var turn := clampf(atan2(-way.x, -way.z), -0.55, 0.55)
	# What he has to know takes him no more than a look: his eyes do most of it, his head goes along a
	# little and tips the other way, and all of it is one soft movement there and back.
	var tips := 0.0
	var closer := 0.0
	for glance: Array in FinalLap.GLANCES:
		var long: float = glance[0] - glance[1]
		var share := clampf((float(glance[0]) - left) / long, 0.0, 1.0)
		var there := _softly(share / 0.42) * (1.0 - _softly((share - 0.55) / 0.45))
		if there > 0.0:
			var them: Vector3 = own.basis.inverse() * (_stand(glance[2], maxf(left, float(FinalLap.OUTS.get(glance[2], -99.0)))).origin + own.basis.y * 0.4 - from)
			var most: float = glance[4]
			var goes := tanh(atan2(-them.x, -them.z) * float(glance[3]) / most) * most
			turn += goes * there
			tips -= signf(goes) * minf(absf(goes) * 0.35, 0.06) * there
			closer += float(glance[5]) * there
	var push := FinalLap.thrust(left)
	var shake := Vector3(sin(left * 41.0) + sin(left * 67.0), sin(left * 53.0) + sin(left * 31.0), 0.0) * (0.0022 + push * push * 0.007)
	var look := Basis.from_euler(Vector3(clampf(asin(way.y), -0.35, 0.35) - 0.06 + shake.x, turn + shake.y, tips))
	eye = Transform3D((own.basis * look).orthonormalized(), from)
	fov = WIDE + push * WIDER - closer


## From 0 to 1 the way a head moves: it starts and stops without a jolt.
static func _softly(share: float) -> float:
	var x := clampf(share, 0.0, 1.0)
	return x * x * x * (10.0 - 15.0 * x + 6.0 * x * x)


## He sits in his ship, without its canopy, which would be in the way.
func _open_cockpit() -> void:
	var own: Node3D = _ships[FinalLap.CHAMPION].get_child(0)
	var body: MeshInstance3D = own.get_child(0)
	_glass.mesh = CockpitView.opened(body.mesh, true)
	_glass.material_override = body.get_active_material(0)
	_glass.transform = body.transform
	_glass.hide()
	own.add_child(_glass)
	body.mesh = CockpitView.opened(body.mesh)
	body.layers |= OWN
	_room = CockpitView.make(FinalLap.CHAMPION)
	own.add_child(_room)
	for one: VisualInstance3D in _room.find_children("*", "VisualInstance3D", true, false):
		one.layers |= OWN
		if one is Light3D:
			_lamp = one
			_lamp.light_cull_mask = OWN
		else:
			_lines.append(one)
			_lines[-1].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## What flies off where two of them touch: glowing splinters, which stay behind.
func _add_sparks() -> void:
	_sparks = MultiMesh.new()
	_sparks.transform_format = MultiMesh.TRANSFORM_3D
	_sparks.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(0.012, 0.012, 0.6)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = Color(4.2, 2.0, 0.7)
	box.material = paint
	_sparks.mesh = box
	_sparks.instance_count = SPARKS * FinalLap.hits().size()
	for i in _sparks.instance_count:
		_sparks.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _sparks
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3.ONE * -50000.0, Vector3.ONE * 100000.0)
	add_child(node)


func _show_sparks() -> void:
	var hits := FinalLap.hits()
	for k in hits.size():
		var hit: Dictionary = hits[k]
		var since: float = hit.when - left
		var burns := since >= 0.0 and since < SPARK_TIME
		# Only what burns, or did a moment ago, has to be moved.
		if not burns and not _burnt.has(k):
			continue
		if burns:
			_burnt[k] = true
		else:
			_burnt.erase(k)
		var a := _stand(hit.one, hit.when) if burns else Transform3D.IDENTITY
		var b := _stand(hit.other, hit.when) if burns else Transform3D.IDENTITY
		var rng := RandomNumberGenerator.new()
		rng.seed = 91 + k
		for i in SPARKS:
			var to := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
			var life := rng.randf_range(0.35, 1.0) * SPARK_TIME
			var way := Vector3(rng.randf_range(-16, 16), rng.randf_range(2, 22), rng.randf_range(-FinalLap.PACE * 1.02, -FinalLap.PACE * 0.72))
			var off := Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.4, 0.5), rng.randf_range(-2.0, 2.0))
			if burns and since < life and i < SPARKS * minf(hit.size, 1.0):
				var from := (a.origin + b.origin) * 0.5 + a.basis * off
				var at := from + a.basis * way * since + Vector3(0, -30.0 * since * since, 0)
				var seen := (way - Vector3(0, 60.0 * since, -FinalLap.PACE)) * 0.02
				to = Transform3D(Basis.looking_at(a.basis * (seen + Vector3(0, 0, 0.001)), Vector3.UP).scaled_local(Vector3(1, 1, maxf(seen.length() * 1.1, 0.12)) * float(hit.size)), at)
			_sparks.set_instance_transform(k * SPARKS + i, to)
			_sparks.set_instance_color(k * SPARKS + i, Color.WHITE * (1.0 - since / life) if burns else Color.BLACK)


## Whoever is out hits the wall and comes apart, as in a race.
func _break_up() -> void:
	for id: String in FinalLap.OUTS:
		var when: float = FinalLap.OUTS[id]
		if left > when or _wrecks.has(id):
			continue
		var body: Node3D = _ships[id]
		var there := _stand(id, when)
		var before := _stand(id, when + 0.02)
		var wreck := ShipWreck.new()
		# So that he sees more of it than a flash.
		wreck.keeps = Vector2(0.95, 0.93)
		_wrecks[id] = wreck
		add_child(wreck)
		var mesh: MeshInstance3D = body if body is MeshInstance3D else body.find_children("*", "MeshInstance3D", true, false)[0]
		var parts: Array[Dictionary] = _parts[id]
		wreck.explode(mesh, parts, _layout, _place(id, left).x, (there.origin - before.origin) / 0.02, "burst", true)
		body.hide()
