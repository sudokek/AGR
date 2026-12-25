class_name ShipShape
extends Resource
## What a ship model is made of, written down ahead of time by tools/bake_shapes.gd
## and kept next to the model as <name>.shape.res. Asking a model for its triangles
## while the game runs means fetching them back from the graphics card, which makes
## it stop and wait each time. With these, building a ship never does that.

## Goes up when what is written down changes, so that old files get made again.
const VERSION := 1

@export var version := 0
## The model file's fingerprint when this was made.
@export var made_from := ""
## Its triangles, as ShipBuild.arrays_of_model() gives them.
@export var points: PackedVector3Array
@export var normals: PackedVector3Array
@export var uvs: PackedVector2Array
@export var indices: PackedInt32Array
## The pictures a bought model is painted with: its colors, and what glows.
@export var paint: Texture2D
@export var glow: Texture2D


static func path_for(model: String) -> String:
	return model.get_basename() + ".shape.res"


## What is written down for a model, or null if there is nothing, or if it is about
## an older model than the one that is there now.
static func of(model: String) -> ShipShape:
	var path := path_for(model)
	if not ResourceLoader.exists(path):
		return null
	var shape := load(path) as ShipShape
	if shape == null or shape.version != VERSION:
		push_warning("%s can't be used by this version. Run tools/bake_shapes.gd to make it again." % path)
		return null
	var now := fingerprint(model)
	if now != "" and now != shape.made_from:
		push_warning("%s is older than its model. Run tools/bake_shapes.gd to make it again." % path)
		return null
	return shape


## Tells one state of a model from another. It goes by Godot's own copy of the model,
## which is what the triangles come from, so it also changes with the import settings.
## Empty where the model file isn't there: that is only while the game is worked on.
static func fingerprint(model: String) -> String:
	if not FileAccess.file_exists(model):
		return ""
	var imported := ConfigFile.new()
	if imported.load(model + ".import") != OK:
		return ""
	var copy: String = imported.get_value("remap", "path", "")
	return FileAccess.get_md5(copy) if FileAccess.file_exists(copy) else ""


## Its triangles as mesh arrays. They are the caller's own to change.
func arrays() -> Array:
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = points.duplicate()
	all[Mesh.ARRAY_NORMAL] = normals.duplicate()
	all[Mesh.ARRAY_TEX_UV] = uvs.duplicate()
	all[Mesh.ARRAY_INDEX] = indices.duplicate()
	return all
