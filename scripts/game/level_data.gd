extends RefCounted
## Floor layouts and story text for DeepRoom.
##
## Map legend (1 character = one 4 x 4 m cell):
##   #  wall              .  corridor / room floor
##   S  Sam's start       K  floor keycard (required to open the exit)
##   D  exit door         o  research sample (+100 score)
##   M  creature spawn    L  ceiling lamp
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
			"Sam, can you hear me? It's Nour. I'm still in the camera room - I can see every floor from here.",
			"The stairwell door is sealed. Find this floor's KEYCARD first, then get to the door.",
			"Press TAB any time to see what my cameras see. And Sam... don't run unless you have to. They hear footsteps.",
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
			"Floor 2. Specimen containment. This is where they kept the bigger ones.",
			"Same plan: keycard first, then the stairwell. Grab any samples you pass - they're proof of what happened here.",
		],
	},
	{
		"floor": "FLOOR 1",
		"wing": "MAIN GATE",
		"door": "MAIN GATE",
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
			"#...M...#..H..M.#.#",
			"#.#####.#####.#.#.#",
			"#.....#...o...#...#",
			"#####.#.#####.#####",
			"#o....L.......M..D#",
			"###################",
		],
		"intro": [
			"Ground floor. The main gate has a long-range radio relay - our only way to call for help.",
			"Find the gate KEYCARD, then HOLD E at the gate to send the distress call. It takes a few seconds, so make sure nothing's following you.",
		],
	},
]


static func get_level(index: int) -> Dictionary:
	return LEVELS[clampi(index - 1, 0, LEVELS.size() - 1)]


static func count() -> int:
	return LEVELS.size()
