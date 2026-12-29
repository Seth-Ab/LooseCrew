extends SceneTree
## Makes the two pictures the worn paint of the new ship is drawn from
## (scripts/ship/worn_paint.gdshaderinc), in assets/worn/. They're committed, so
## this only has to run again to change them. It takes a few seconds:
##     godot --headless --path . -s res://tools/make_worn_paint.gd
##
## worn_paint.png holds four kinds of noise, one per channel, and worn_dents.png the slope of
## dents and grain (red and green, along U and V). Both cover TILE meters and repeat
## without a seam. Every kind has the same spread, so that the shader can say how rare
## something is: its middle is 0.5, and 0.125 is one standard deviation.

const DIR := "res://assets/worn/"
const SIZE := 1024
const TILE := 2.0
## Per channel: how many cells across the first octave has, how many octaves, how much each
## one counts of the last, and how far the next channel's noise bends it, in cells.
const KINDS: Array[Array] = [
	[9, 6, 0.74, 0.0],  # Chips.
	[30, 5, 0.72, 0.0],  # Small chips, along edges.
	[8, 5, 0.6, 0.0],  # Blotches.
	[16, 6, 0.7, 0.4],  # Rust and streaks.
]
const DENTS: Array[Array] = [[5, 3, 0.5, 1.0], [80, 3, 0.7, 0.12]]  # Cells, octaves, share, height.
## A slope of 1 / SLOPE is as steep as the picture can hold.
const SLOPE := 2.0
const DENT_DEPTH := 0.011
const THREADS := 6

var _rows: Array[PackedFloat32Array] = []
var _turns := PackedVector2Array()


func _initialize() -> void:
	for i in 16:
		_turns.append(Vector2.from_angle(TAU * (i + 0.5) / 16.0))
	var paint := PackedByteArray()
	paint.resize(SIZE * SIZE * 4)
	for channel in KINDS.size():
		var kind := KINDS[channel]
		var field := _field(func(x: float, y: float) -> float:
			var bend: float = kind[3]
			if bend > 0.0:
				x = fposmod(x + bend / kind[0] * _layers(x, y, 8, 3, 0.5, 91), 1.0)
				y = fposmod(y + bend / kind[0] * _layers(x, y, 8, 3, 0.5, 92), 1.0)
			return _layers(x, y, kind[0], kind[1], kind[2], channel * 16))
		_spread(field)
		for i in field.size():
			paint[i * 4 + channel] = clampi(roundi((0.5 + field[i] * 0.125) * 255.0), 0, 255)
	_save(paint, Image.FORMAT_RGBA8, "worn_paint.png")

	var height := _field(func(x: float, y: float) -> float:
		var sum := 0.0
		for i in DENTS.size():
			sum += _layers(x, y, DENTS[i][0], DENTS[i][1], DENTS[i][2], 64 + i * 16) * DENTS[i][3]
		return sum * DENT_DEPTH)
	var dents := PackedByteArray()
	dents.resize(SIZE * SIZE * 3)
	var step := 2.0 * TILE / SIZE
	for y in SIZE:
		for x in SIZE:
			var across := height[y * SIZE + (x + 1) % SIZE] - height[y * SIZE + posmod(x - 1, SIZE)]
			var down := height[(y + 1) % SIZE * SIZE + x] - height[posmod(y - 1, SIZE) * SIZE + x]
			var at := (y * SIZE + x) * 3
			dents[at] = clampi(roundi((0.5 + 0.5 * across / step * SLOPE) * 255.0), 0, 255)
			dents[at + 1] = clampi(roundi((0.5 + 0.5 * down / step * SLOPE) * 255.0), 0, 255)
			dents[at + 2] = 128
	_save(dents, Image.FORMAT_RGB8, "worn_dents.png")
	quit()


func _save(data: PackedByteArray, format: Image.Format, file: String) -> void:
	var image := Image.create_from_data(SIZE, SIZE, false, format, data)
	print("%s: %s" % [file, error_string(image.save_png(DIR + file))])


## `noise` for every pixel, with x and y from 0 to 1.
func _field(noise: Callable) -> PackedFloat32Array:
	_rows.clear()
	_rows.resize(SIZE)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(y: int) -> void:
		var row := PackedFloat32Array()
		row.resize(SIZE)
		for x in SIZE:
			row[x] = noise.call(float(x) / SIZE, float(y) / SIZE)
		_rows[y] = row, SIZE, THREADS))
	var out := PackedFloat32Array()
	for row in _rows:
		out.append_array(row)
	return out


## Shifts and stretches a field to an average of 0 and a standard deviation of 1.
static func _spread(field: PackedFloat32Array) -> void:
	var sum := 0.0
	var squares := 0.0
	for value in field:
		sum += value
		squares += value * value
	var middle := sum / field.size()
	var spread := sqrt(squares / field.size() - middle * middle)
	for i in field.size():
		field[i] = (field[i] - middle) / spread


func _layers(x: float, y: float, cells: int, octaves: int, share: float, seed: int) -> float:
	var sum := 0.0
	var part := 1.0
	for octave in octaves:
		sum += part * _perlin(x * cells, y * cells, cells, seed + octave)
		part *= share
		cells *= 2
	return sum


## Gradient noise that repeats after `cells`.
func _perlin(x: float, y: float, cells: int, seed: int) -> float:
	var i := int(x)
	var j := int(y)
	var u := x - i
	var v := y - j
	i %= cells
	j %= cells
	var i2 := (i + 1) % cells
	var j2 := (j + 1) % cells
	var a := _turns[_hash(i, j, seed)].dot(Vector2(u, v))
	var b := _turns[_hash(i2, j, seed)].dot(Vector2(u - 1.0, v))
	var c := _turns[_hash(i, j2, seed)].dot(Vector2(u, v - 1.0))
	var d := _turns[_hash(i2, j2, seed)].dot(Vector2(u - 1.0, v - 1.0))
	u = u * u * u * (u * (u * 6.0 - 15.0) + 10.0)
	v = v * v * v * (v * (v * 6.0 - 15.0) + 10.0)
	return lerpf(lerpf(a, b, u), lerpf(c, d, u), v)


static func _hash(i: int, j: int, seed: int) -> int:
	var h := (i * 374761393 + j * 668265263 + seed * 1274126177) & 0xffffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
	h = ((h ^ (h >> 16)) * 668265263) & 0xffffffff
	return (h ^ (h >> 15)) & 15
