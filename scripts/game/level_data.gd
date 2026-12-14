extends RefCounted
## Floor layouts and story text for DeepRoom.
##
## Map legend (1 character = one 4 x 4 m cell):
##   #  wall              .  corridor / room floor
##   S  Ryan's start       K  floor keycard (required to open the exit)
##   D  exit door         o  research sample (+100 score)
##   M  creature spawn       L  ceiling lamp
##   (each floor draws distinct random creature kinds from the pool in monster.gd)
##   H  med-kit (+1 life, or +50 score when lives are full)

const LEVELS := [
	{
		"floor": "FLOOR 3",
		"wing": "RESEARCH WING",
		"door": "STAIRWELL",
		"final": false,
		"map": [
			"###############",
			"#S..o#...o...K#",
			"#.##.#.###.####",
			"#.#..L...#....#",
			"#.#.####.#.##.#",
			"#o..#..M.....o#",
			"###.#.##.####.#",
			"#...#..#L.#...#",
			"#.###..#..#.#.#",
			"#..o..L.M.o.#D#",
			"###############",
		],
		"intro": [
			"Ryan, can you hear me? It's John. I'm locked in the camera room... I can see every floor from here.",
			"The stairwell door is sealed. Find this floor's keycard first, then get to the door.",
			"Press the Tab key any time to see what my cameras see. And Ryan... don't run unless you have to. They hear footsteps.",
		],
	},
	{
		"floor": "FLOOR 2",
		"wing": "SPECIMEN CONTAINMENT",
		"door": "STAIRWELL",
		"final": false,
		"map": [
			"#################",
			"#S....#...o....K#",
			"#.###.#.#####.###",
			"#.#o..#.#...#...#",
			"#.#.###.#.M.###.#",
			"#...#...L.....#.#",
			"###.#.#####.#.#.#",
			"#o..#.....#.#...#",
			"#.#####.#.#.###.#",
			"#.....M.#..H#o..#",
			"#.###.###.###.#.#",
			"#..o#..L......#D#",
			"#################",
		],
		"intro": [
			"Floor two. Specimen containment. This is where they kept the bigger ones.",
			"Same plan: keycard first, then the stairwell. Grab any samples you pass - they're proof of what happened here.",
		],
	},
	{
		"floor": "FLOOR 1",
		"wing": "MAIN GATE",
		"door": "EMERGENCY PHONE",
		"final": true,
		"map": [
			"###################",
			"#S..#.....o.....#K#",
			"#.#.#.#####.###.#.#",
			"#.#...#...#...#...#",
			"#.###.#.M.###.#.###",
			"#...#.#.....#.#..o#",
			"###.#.###.#.#.###.#",
			"#o..#...L.#...#...#",
			"#.#####.#.#####.#.#",
			"#...M...#..H....#.#",
			"#.#####.#####.#.#.#",
			"#.....#...o...#...#",
			"#####.#.#####.#####",
			"#o....L.......M..D#",
			"###################",
		],
		"intro": [
			"Ground floor. The emergency phone is in the locked booth by the main gate - our only line to the outside.",
			"Find the keycard for the phone booth, then hold E on the phone to call for help. It takes a few seconds to connect... so make sure nothing's following you.",
		],
	},
]


static func get_level(index: int) -> Dictionary:
	return LEVELS[clampi(index - 1, 0, LEVELS.size() - 1)]


static func count() -> int:
	return LEVELS.size()
