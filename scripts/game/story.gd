extends RefCounted
## The two story cutscenes that frame the gameplay.
##   PART I  (prologue) - the lab, the failed experiments, the outbreak. It ends
##            when everyone is dead except the two security guards.
##   PART II (gameplay) - the player controls Ryan; John guides him by radio.
##   ENDING  - Ryan reaches the emergency phone, the authorities rescue both
##            guards and decontaminate and quarantine the area.

const GREEN := Color(0.05, 0.16, 0.10)
const RED := Color(0.22, 0.03, 0.03)
const BLUE := Color(0.04, 0.09, 0.18)
const AMBER := Color(0.18, 0.12, 0.03)

const PROLOGUE := [
	{"caption": "PART I\nTHE OUTBREAK", "text": "", "hold": 3.0, "tint": RED},
	{"caption": "AN ABANDONED INDUSTRIAL ZONE\n03:12 AM",
		"text": "Officially, Lab DEEPROOM closed years ago. Unofficially, its three floors never went dark."},
	{"caption": "LAB DEEPROOM",
		"text": "Behind the sealed doors, scientists experimented on animals: splicing, mutating, pushing them far past anything natural."},
	{"caption": "CONTAINMENT LEVEL",
		"text": "Tonight, the experiments failed. The tanks cracked. What crawled out of them was no longer an animal.", "tint": AMBER},
	{"caption": "ALL FLOORS",
		"text": "The creatures spread through all three floors in minutes. Scientists. Technicians. Guards.", "tint": RED},
	{"caption": "",
		"text": "Nobody made it out.", "tint": RED, "hold": 3.2},
	{"caption": "SECURITY CAMERA ROOM\nFLOOR 3",
		"text": "Only two people are still alive: the two night-shift security guards, locked inside the camera room."},
	{"caption": "SECURITY CAMERA ROOM", "speaker": "JOHN",
		"text": "Ryan... look at the monitors. They're on every floor. Everyone's gone."},
	{"caption": "SECURITY CAMERA ROOM", "speaker": "RYAN",
		"text": "The lines up here are dead. The only working phone is the emergency line by the main gate. Ground floor."},
	{"caption": "SECURITY CAMERA ROOM", "speaker": "JOHN",
		"text": "Then you go and I'll stay on the cameras. I'll be your eyes. I'll talk you through every floor on the radio."},
	{"caption": "SECURITY CAMERA ROOM", "speaker": "RYAN",
		"text": "Just keep talking to me, John. Don't let me walk into one of them."},
	{"caption": "PART II\nTHE ESCAPE", "text": "", "hold": 3.0},
]

const ENDING := [
	{"caption": "FLOOR 1  -  EMERGENCY PHONE", "speaker": "RYAN",
		"text": "This is Ryan, night security at Lab DEEPROOM. There's been a containment breach. Everyone's dead. Two of us are left. Please, send help."},
	{"caption": "FLOOR 1  -  EMERGENCY PHONE", "speaker": "EMERGENCY DISPATCH",
		"text": "Stay where you are and stay quiet. A response team is on its way.", "tint": BLUE},
	{"caption": "40 MINUTES LATER",
		"text": "Helicopters. Floodlights. Armed teams in hazmat suits break through the main gate.", "tint": BLUE},
	{"caption": "SECURITY CAMERA ROOM", "speaker": "JOHN",
		"text": "Ryan... they're here. They're coming up for me. We actually made it."},
	{"caption": "OUTSIDE THE MAIN GATE",
		"text": "John and Ryan are carried out alive: the only survivors of Lab DEEPROOM.", "tint": BLUE},
	{"caption": "BEFORE DAWN",
		"text": "The authorities seal the building, flood all three floors with decontaminant and quarantine the entire area.", "tint": AMBER},
	{"caption": "",
		"text": "Officially, Lab DEEPROOM never existed.", "hold": 3.5},
]
