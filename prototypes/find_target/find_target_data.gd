extends RefCounted
## Scenes, sprite sizes and lines for find_target.gd. A kind is a path under
## `prototypes/find_target/art/` without ".png", or a full res:// path; its
## name (file name without extension) is what gets logged.

const PIGEONS := ["pigeon_bread", "pigeon_glasses", "pigeon_feather", "pigeon_necklace", "pigeon_scarf"]
const PARK_ANIMALS := ["res://art/park_dog_1.png", "res://art/park_dog_2.png", "res://art/park_dog_3.png",
	"res://art/park_dog_4.png", "res://art/park_dog_5.png", "res://art/park_cat_1.png", "res://art/park_cat_2.png",
	"res://art/park_mara_1.png", "res://art/park_mara_2.png", "res://art/townie_duck_1.png",
	"res://art/townie_duck_2.png", "res://art/townie_duck_3.png", "res://art/townie_duck_4.png"]

## ground: where feet may go (never inside a no_feet rect). human: on-screen
## height (px) of a standing adult; far/near: scale at the back/front of the
## ground. Sprites without a HEIGHTS entry are drawn at art_scale x their
## texture size instead. tint: modulate on the crowd so white fill matches the
## background's shade; shadow: alpha of the ground shadow. front: layers drawn
## over anyone whose feet are above feet_y (art path like a kind, feet_y).
## bg_near / bg_front: layers drawn in front of the hill people; middle-band
## people stand between the two (bands keys: see park).
## lookalikes: decoys that resemble the targets (the F10 "Lookalikes" count);
## they never appear as ordinary fillers.
const SCENES := {
	"plaza": {
		"targets": PIGEONS,
		"lookalikes": PIGEONS,
		"fillers": ["pigeon_plain_1", "pigeon_plain_2", "pigeon_plain_3", "pigeon_plain_4", "pigeon_walk",
			"pigeon_sit", "chicken_1", "chicken_2", "chicken_3", "parrot", "goose",
			# Old plaza pigeons without accessories (1, 4, 5, 8, 9 are the same accessory
			# drawings as the targets, so they'd make a second target).
			"res://art/plaza_pigeon_2.png", "res://art/plaza_pigeon_3.png", "res://art/plaza_pigeon_6.png",
			"res://art/plaza_pigeon_7.png", "res://art/plaza_pigeon_11.png", "res://art/plaza_pigeon_12.png"],
		"ground": Rect2(0, 482, 1920, 588),
		"art_scale": 0.22,  # sheet drawings are ~380 px tall; ~85 px on screen, so the crowd reads as far away
		"far": 0.65,
		"near": 1.15,
		"tint": Color(0.95, 0.92, 0.86),  # the placeholder ground is a warm grey
		"shadow": 0.28,
		"intro": "Right, guv. Find this geezer for me.",
	},
	"park": {
		"bg": ["bg_park", "bg_park_hills"],
		"bg_near": ["bg_park_field", "bg_park_lake"],
		"bg_front": ["bg_park_bushes", "bg_park_tree"],
		# Bands further back than the near ground. hills: feet on bg_park_hills (its last bg
		# layer), drawn behind bg_near and bg_front. middle: feet on bg_park_field (the first
		# bg_near layer) but not in the lake, drawn in front of bg_near and behind bg_front.
		# x, y: feet range; scale lerps across y (x human); least: min height px (target, others).
		"bands": {
			# shortcut: x stops at 1450 because the hills layer's own trees start there; widen if the art changes.
			"hills": {"x": Vector2(260, 1450), "y": Vector2(420, 650), "scale": Vector2(0.25, 0.4), "least": Vector2(45, 35)},
			"middle": {"x": Vector2(0, 1920), "y": Vector2(645, 800), "scale": Vector2(0.42, 0.6), "least": Vector2(55, 45)},
		},
		# Chance of each band (the rest stand on the near ground). Animals never go on the hills.
		"band_share": {"hills": 0.25, "middle": 0.25},
		"target_band_share": {"hills": 0.25, "middle": 0.25},
		"targets": ["people/alex_dogs"],  # Samantha's "Alex in park": tangled in the dogs' leads
		"lookalikes": ["people/tree_climber", "people/phone_guy", "people/face_cover", "people/overalls_guy"],
		"fillers": ["people/hoo_la_la", "people/rafael", "people/samantha_triplets", "people/marwan_kangaroos",
			"people/amy_kazama", "people/old_justin", "people/marcus", "people/skirt_woman", "res://art/townie_dog_walker_1.png"],
		"animals": PARK_ANIMALS,
		"animal_share": 0.3,
		"ground": Rect2(0, 805, 1920, 260),  # the grass, path and pavement below the lake shore
		# Below the path the trunk and its roots are ground art (not in fg_park_tree), so nobody stands there.
		"no_feet": [Rect2(250, 865, 280, 215), Rect2(-40, 925, 780, 155)],
		# Cut from bg_park_bushes / bg_park_tree: the bush by the lake, and the trunk plus front bushes.
		"front": [["fg_park_bushes", 840.0], ["fg_park_tree", 1045.0]],
		"human": 250.0,
		"far": 0.65,
		"near": 1.15,
		"tint": Color(0.88, 0.88, 0.88),  # mid-grey park: pure white glows
		"shadow": 0.32,
		"intro": "Right, guv. Find Alex for me.",
		# Samantha's composition (F10 Layout "samantha", the default): these keys replace the ones
		# above. Every target, lookalike and filler drawing once, big, on the path/lawn and the field.
		# spread: people's feet at least this far apart sideways (at similar depth), faces kept clear.
		"story": {
			"human": 400.0,
			"far": 0.95,
			"near": 1.12,
			# hills: only Alex goes there (band_share has no hills), so some finds have him far away.
			"bands": {"middle": {"x": Vector2(0, 1920), "y": Vector2(645, 800), "scale": Vector2(0.55, 0.65), "least": Vector2(55, 45)},
				"hills": {"x": Vector2(260, 1450), "y": Vector2(420, 650), "scale": Vector2(0.16, 0.25), "least": Vector2(45, 35)}},
			"band_share": {"middle": 0.4},
			"target_band_share": {"middle": 0.3, "hills": 0.2},
			"spread": 160.0,
			"animal_count": 5,  # two of them on the dog walker's leashes
			# On the trunk, drawn in front of it (kind, feet, height px, flip), never placed at random.
			"climber": ["people/tree_climber", Vector2(360, 760), 300.0, false],
		},
	},
}

## What the "Find this one!" card shows when it isn't the crowd drawing itself:
## Alex walks the dogs in the park, but the card is his normal photo.
const REFERENCES := {"alex_dogs": "res://art/alex_standing.png"}

## Height relative to a standing adult (1.0).
const HEIGHTS := {
	"alex_dogs": 1.0, "townie_dog_walker_1": 1.0, "hoo_la_la": 1.0, "face_cover": 1.0, "tree_climber": 0.92, "rafael": 1.0,
	"phone_guy": 0.95, "samantha_triplets": 1.0, "marwan_kangaroos": 1.0, "amy_kazama": 0.85,
	"old_justin": 0.95, "marcus": 1.0, "overalls_guy": 1.0, "skirt_woman": 0.95,
	"park_dog_1": 0.32, "park_dog_2": 0.2, "park_dog_3": 0.24, "park_dog_4": 0.28, "park_dog_5": 0.33,
	"park_cat_1": 0.22, "park_cat_2": 0.15, "park_mara_1": 0.26, "park_mara_2": 0.25,
	"townie_duck_1": 0.24, "townie_duck_2": 0.16, "townie_duck_3": 0.23, "townie_duck_4": 0.17,
}

## Jason's 30 s hint, by target.
const FEATURE_HINTS := {
	"pigeon_bread": "Oi guv, 'e's got a bit o' bread round 'is neck, innit?",
	"pigeon_glasses": "Look for the one wiv the specs, guv.",
	"pigeon_feather": "'E's got a fancy feather on 'is 'ead, 'e 'as.",
	"pigeon_necklace": "Bit o' bling round 'is neck, that one.",
	"pigeon_scarf": "Wearin' a lovely scarf, 'e is.",
	"alex_dogs": "Alex is the one tangled up in a load o' dog leads, guv. Fluffy jacket, mop o' 'air.",
}

## What a wrong person says when clicked. An array is several people in one
## drawing, left to right.
const LINES := {
	"marwan_kangaroos": "Hi! I'm Marwan. These are my capybaras!",
	"samantha_triplets": ["Nope, I'm Samantha. Unless Alex is the one who stole my left shoe?",
		"Wrong person! And swapped shoes are the new fashion!",
		"Do I look like Alex? I'm Sammie! The tallest Samantha around, even without shoes!"],
	"tree_climber": "Wanna climb with me?",
	"hoo_la_la": "Alex? Darling, no! I'm Hoo La La! Now, if you'll excuse me, I've got a runway to walk and a poodle to strut!",
	"amy_kazama": "Alex? No! I'm Amy! KAZAMA, GET BACK HERE!",
	"marcus": "Alex? Nah, I'm Marcus! And before you ask, yes, my hair is inspired by a mountain range.",
	"old_justin": "Alex? Lowkey, I'm Justin. Respect your elders!",
	"rafael": "Alex? No, I'm Rafael! My Shiba said I needed to dress better. So I wore a dress.",
	"phone_guy": "Can't talk, I'm on the phone.",
	"face_cover": "You didn't see me. I'm not here.",
	"overalls_guy": "Alex? Nah. These overalls have more pockets than you have clues.",
	"skirt_woman": "Alex? I'm facing the other way for a reason.",
	"townie_dog_walker_1": "Have you seen my dogs? They were here a second ago.",
	"park_dog_1": "Woof?", "park_dog_2": "Woof!", "park_dog_3": "Arf arf!", "park_dog_4": "Woof?", "park_dog_5": "Grrr... woof.",
	"park_cat_1": "Mrrp. Not Alex.", "park_cat_2": "Hiss!",
	"park_mara_1": "Squeak?", "park_mara_2": "Squeak!",
	"townie_duck_1": "Quack! Not Alex, mate.", "townie_duck_2": "Quack.", "townie_duck_3": "Quack?", "townie_duck_4": "QUACK!",
}
