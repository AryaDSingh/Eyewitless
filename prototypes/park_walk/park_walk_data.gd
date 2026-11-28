extends RefCounted
## The park as layers at a depth, shared by walk_in.gd (2D) and diorama.gd (3D).
##
## Depth z is how far a layer is from the starting camera, in made-up units.
## At the start both prototypes show the park exactly as the game does:
## a point at screen position p on a layer at depth z is drawn at p. Moving
## the camera forward by cz makes that layer F / (z - cz) / (F / z) = z / (z - cz)
## times bigger, so near things grow faster than far ones.

## Pixels per world unit at depth 1 (vertical field of view 50 degrees, 1080 px tall).
const F := 540.0 / 0.46630765815  # 540 / tan(25 deg)
const CENTER := Vector2(960, 540)
## Where each 2048x1024 layer is drawn in the game (park.tscn): x -40, 2160x1080.
const LAYER_RECT := Rect2(-40, 0, 2160, 1080)

## [art, depth], far to near. bg_park is the flat sky, so it barely moves.
const LAYERS := [
	["res://art/bg_park.png", 1000.0],
	["res://art/bg_park_hills.png", 30.0],
	["res://art/bg_park_field.png", 16.0],
	["res://art/bg_park_lake.png", 14.0],
	["res://art/bg_park_bushes.png", 9.0],
	["res://art/bg_park_tree.png", 5.0],
]

## Screen height (px) of a standing adult at depth 1; at depth z it is HUMAN / z.
const HUMAN := 1250.0
const ART := "res://prototypes/find_target/art/people/"
## [art, depth, feet at the start, height (1 = adult), line when clicked].
const PEOPLE := [
	# People stand a little in front of the layer they stand on, so the 3D cards sort right.
	[ART + "alex_dogs.png", 27.0, Vector2(1060, 585), 1.0, "You found me! Tell the dogs to stop running in circles."],
	[ART + "skirt_woman.png", 28.0, Vector2(720, 545), 0.95, "Alex? I'm facing the other way for a reason."],
	# The field only shows as the strip between the lake and the path, so these two stand there.
	[ART + "old_justin.png", 11.5, Vector2(620, 870), 0.95, "Alex? Lowkey, I saw someone up on the hill. Respect your elders!"],
	[ART + "rafael.png", 11.5, Vector2(1090, 860), 1.0, "Alex? No, I'm Rafael! My Shiba said I needed to dress better."],
	["res://art/townie_duck_1.png", 13.5, Vector2(1290, 712), 0.24, "Quack! Not Alex, mate."],
	[ART + "hoo_la_la.png", 4.8, Vector2(1390, 1040), 1.0, "Alex? Darling, no! I'm Hoo La La!"],
]

## Places to walk to, near to far. cz: how far forward the camera is. aim: the
## point (at the start, on a layer at depth aim_z) that ends up in the middle of
## the screen. mark: where the footprints for walking there are drawn.
const SPOTS := [
	{"name": "Path", "cz": 0.0, "aim": Vector2(960, 540), "aim_z": 30.0},
	{"name": "Lake shore", "cz": 8.0, "aim": Vector2(1180, 690), "aim_z": 14.0,
		"mark": Vector2(1180, 790), "mark_z": 14.5},
	# Close enough that the hill people fill the view (people art is high-res; the hill lines soften).
	{"name": "Up the hill", "cz": 23.0, "aim": Vector2(1050, 565), "aim_z": 27.0,
		"mark": Vector2(1000, 600), "mark_z": 27.5},
]


## The camera's sideways offset (x f) that puts `aim` in the middle of the screen.
static func aim_offset(spot: Dictionary) -> Vector2:
	return (spot.aim - CENTER) * spot.aim_z


## Where a point drawn at `p` (on a layer at depth z) is on screen with the camera
## cz forward and c sideways. -1 scale means the point is behind the camera.
static func project(p: Vector2, z: float, cz: float, c: Vector2) -> Vector2:
	var d := z - cz
	return CENTER + (p - CENTER) * (z / d) - c / d
