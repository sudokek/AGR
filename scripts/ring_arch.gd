class_name RingArch
extends MeshInstance3D
## The ring that goes all the way round Sylva, as it is seen from there: an arch from one horizon
## to the other, its land, sea, towns and road facing down, with a line of lamps along each edge.
## Every map of the planet has it in its sky. How high it stands and how it leans follows from
## where on the planet the map lies, see SEEN_FROM. Its land is a picture of the real one, which
## tools/ring_picture.gd paints.
##
## The planet's radius is 1 here, and it turns round Y.

const SHADER := preload("res://shaders/ring_arch.gdshader")
const LAND := "res://assets/planets/ring_strip.webp"
## Where each map lies on the planet: its latitude (degrees, the ring is over 0), and which way its
## start points (0 north, 90 east). A map that is not here, as one of the player's own, gets a
## place of its own by its name.
const SEEN_FROM := {
	"Viridian Speedway": [4.0, 90.0],
	"Overgrowth": [-27.0, -25.0],
	"Cliffside": [-20.0, 40.0],
	"Ghost Line": [31.0, 145.0],
}
## As it is drawn in the sky: how far out it is, half as wide as it is (the real one is wider and
## would fill the sky), and how often the picture goes round it, so that the land keeps its shape.
const IN_SKY := [RingPlanet.RING, 0.15, 2]
## The same on a small globe, nearer so that both fit into a picture.
const ON_GLOBE := [1.5, 0.12, 2]
const PARTS := 300
## In mist it never fades by more than this.
const MOST_HIDDEN := 0.6
## Across it: [out from where, across from where, out to where, across to where, color], out from
## the planet's middle in its radii, across as a share of its half width. The land has no color.
const LINES: Array[Array] = [
	[0.0, -1.0, 0.0, 1.0, null],
	[0.004, -0.965, -0.014, -0.965, Color("c9d3e2")], [0.004, 0.965, -0.014, 0.965, Color("c9d3e2")],
	[-0.014, -0.965, -0.014, -0.92, Color("fff4dc")], [-0.014, 0.965, -0.014, 0.92, Color("fff4dc")],
	[-0.014, -1.05, -0.014, -0.965, Color("e6ebf2")], [-0.014, 1.05, -0.014, 0.965, Color("e6ebf2")],
	[-0.014, -1.05, 0.03, -1.05, Color("8f9bb0")], [-0.014, 1.05, 0.03, 1.05, Color("8f9bb0")],
	[0.03, -1.05, 0.03, 1.05, Color("6c788e")],
]


## The sky over a track on the planet.
static func over(track_name: String) -> RingArch:
	var from: Array = SEEN_FROM.get(track_name, [])
	if from.is_empty():
		var by := absi(track_name.hash())
		from = [(by % 26 + 6.0) * (1.0 if by % 2 else -1.0), float(by / 100 % 360)]
	var made := RingArch.new()
	var latitude := deg_to_rad(from[0])
	var start := deg_to_rad(from[1])
	# Where the map lies, and its own axes there: north, east, and the way the lap starts.
	var up := Vector3(cos(latitude), sin(latitude), 0.0)
	var north := Vector3(-sin(latitude), cos(latitude), 0.0)
	var east := north.cross(up)
	var ahead := north * cos(start) + east * sin(start)
	made._make(Basis(ahead.cross(up), up, -ahead).transposed(), up, 1.0)
	made.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	return made


## All of it, round a globe with this radius.
static func round_globe(radius: float) -> RingArch:
	var made := RingArch.new()
	made._make(Basis.IDENTITY, Vector3.ZERO, 0.0)
	made.scale = Vector3.ONE * radius
	made.set_process(false)
	return made


func _make(turned: Basis, from: Vector3, in_sky: float) -> void:
	var sizes: Array = IN_SKY if in_sky > 0.5 else ON_GLOBE
	var far: float = sizes[0]
	var half: float = sizes[1]
	var rounds: int = sizes[2]
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var indices := PackedInt32Array()
	for line in LINES:
		var first := verts.size()
		for i in PARTS + 1:
			var a := TAU * i / PARTS
			for end in 2:
				var out: float = far + line[end * 2]
				verts.append(turned * (Vector3(cos(a) * out, half * line[end * 2 + 1], sin(a) * out) - from))
				colors.append((line[4] as Color).srgb_to_linear() if line[4] != null else Color.WHITE)
				uvs.append(Vector2(float(i) / PARTS * rounds, end))
				uv2s.append(Vector2(0.0 if line[4] == null else 1.0, 0.0))
		for i in PARTS:
			# Only what stands over the horizon.
			var a := first + i * 2
			if in_sky > 0.5 and maxf(verts[a].y, verts[a + 2].y) < -0.1:
				continue
			indices.append_array([a, a + 1, a + 2, a + 3, a + 2, a + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = indices
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ToCard.sent_arrays(arrays)
	mesh = shape
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	if ResourceLoader.exists(LAND):
		paint.set_shader_parameter("land", load(LAND))
	paint.set_shader_parameter("in_sky", in_sky)
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED


## The air it is seen through goes along with the weather.
func _process(_delta: float) -> void:
	var air := get_viewport().find_world_3d().environment
	if air == null or air.sky == null or not air.sky.sky_material is ProceduralSkyMaterial:
		return
	var sky: ProceduralSkyMaterial = air.sky.sky_material
	var paint: ShaderMaterial = material_override
	# Fog lies over the sky as well, so it fades into that.
	var fog := air.fog_light_color.srgb_to_linear() * air.fog_light_energy
	var foggy := air.fog_sky_affect if air.fog_enabled else 0.0
	paint.set_shader_parameter("sky_top", sky.sky_top_color.srgb_to_linear().lerp(fog, foggy).linear_to_srgb())
	paint.set_shader_parameter("sky_low", sky.sky_horizon_color.srgb_to_linear().lerp(fog, foggy).linear_to_srgb())
	paint.set_shader_parameter("hidden", minf(clampf(air.fog_sky_affect / SkyBodies.GONE, 0.0, 1.0), MOST_HIDDEN))
