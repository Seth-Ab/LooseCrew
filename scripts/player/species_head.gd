class_name SpeciesHead
extends Node3D
## The head of one of the crew's species, on top of the suit every one of them wears
## (SuitFigure). The origin is the middle of the head and it faces +Z. Each species has its
## own script, which loads a mesh made by tools/make_crew_meshes.gd and moves it.

const SHADER := preload("res://scripts/player/crew_skin.gdshader")

## While its player is out cold: how far each of the feelers() is bent, as an axis times an
## angle in the head's space.
var droop: Array[Vector3] = []
## How wide the mouth is open in talking, 0 to 1.
var talk := 0.0

static var _materials := {}


## The head of a species: a key of CrewLook.SPECIES.
static func make(species: String) -> SpeciesHead:
	match species:
		"moss":
			return MossHead.new()
	push_error("No head for the species '%s'" % species)
	return SpeciesHead.new()


## Moves whatever a species moves, once a frame. `look` is which way the player looks, as a
## turn from where the head points, and `speed` how fast the head moves in its own space.
## `open` is 1 for open eyes and close to 0 in a blink, and `limp` is a player who's out cold.
func pose(_delta: float, _look: Quaternion, _speed: Vector3, _open: float, _limp: bool) -> void:
	pass


## What hangs off the head and flops about when its player is out cold (SuitLimp): {"base",
## "tip": places on the head at rest, "size": how big the tip is, "bend": how far it bends}.
func feelers() -> Array[Dictionary]:
	return []


## The mask worn along with an air tank.
func set_breather(_on: bool) -> void:
	pass


## The way each eye looks, for tests.
func gaze() -> Array[Vector3]:
	return []


## One material per species, with `eyes` for its shader.
static func skin_material(species: String, eyes: Dictionary) -> ShaderMaterial:
	if not _materials.has(species):
		var made := ShaderMaterial.new()
		made.shader = SHADER
		SuitFigure.share_noise(made)
		for uniform: String in eyes:
			made.set_shader_parameter(uniform, eyes[uniform])
		_materials[species] = made
	return _materials[species]
