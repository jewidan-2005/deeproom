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
	{"caption": "AN ABANDONED INDUSTRIAL ZONE\n03:12 AM",
		"text": "Officially, Lab DEEPROOM closed years ago. Unofficially... its three floors never went dark.", "vo": "prologue_01", "shot": "corridor_push"},
	{"caption": "LAB DEEPROOM",
		"text": "Behind the sealed doors, scientists experimented on animals: splicing, mutating... pushing them far past anything natural.", "vo": "prologue_02", "shot": "tanks"},
	{"caption": "CONTAINMENT LEVEL",
		"text": "Tonight, the experiments failed. The tanks cracked. What crawled out of them... was no longer an animal.", "tint": AMBER, "vo": "prologue_03", "shot": "tank_break"},
	{"caption": "ALL FLOORS",
		"text": "The creatures spread through all three floors in minutes. Scientists. Technicians. Guards.", "tint": RED, "vo": "prologue_04", "shot": "spread"},
	{"caption": "",
		"text": "Nobody made it out.", "tint": RED, "hold": 3.2, "vo": "prologue_05", "shot": "nobody"},
	{"caption": "SECURITY CAMERA ROOM\nFLOOR 3",
		"text": "Only two people are still alive: the two night-shift security guards, locked inside the camera room.", "vo": "prologue_06", "shot": "room_wide"},
	{"caption": "SECURITY CAMERA ROOM", "speaker": "JOHN",
		"text": "Ryan... look at the monitors. They're on every floor. Everyone's gone.", "vo": "prologue_07", "shot": "room_monitors"},
	{"caption": "SECURITY CAMERA ROOM", "speaker": "RYAN",
		"text": "The lines up here are dead. The only working phone is the emergency line by the main gate. Ground floor.", "vo": "prologue_08", "shot": "room_side"},
	{"caption": "SECURITY CAMERA ROOM", "speaker": "JOHN",
		"text": "Then you go, and I'll stay on the cameras. I'll be your eyes. I'll talk you through every floor on the radio.", "vo": "prologue_09", "shot": "room_push"},
	{"caption": "SECURITY CAMERA ROOM", "speaker": "RYAN",
		"text": "Just keep talking to me, John. Don't let me walk into one of them.", "vo": "prologue_10", "shot": "room_stand"},
]

const ENDING := [
	{"caption": "FLOOR 1  -  EMERGENCY PHONE", "speaker": "RYAN",
		"text": "This is Ryan, night security at Lab DEEPROOM. There's been a containment breach. Everyone's dead... Two of us are left. Please, send help.", "vo": "ending_01", "shot": "phone"},
	{"caption": "FLOOR 1  -  EMERGENCY PHONE", "speaker": "EMERGENCY DISPATCH",
		"text": "Stay where you are, and stay quiet. A response team is on its way.", "tint": BLUE, "vo": "ending_02", "shot": "phone_close", "radio": true},
	{"caption": "40 MINUTES LATER",
		"text": "Forty minutes later. Helicopters. Floodlights. Armed teams in hazmat suits break through the main gate.", "tint": BLUE, "vo": "ending_03", "shot": "breach"},
	{"caption": "SECURITY CAMERA ROOM", "speaker": "JOHN",
		"text": "Ryan... they're here. They're coming up for me. We actually made it.", "vo": "ending_04", "shot": "room_rescue", "radio": true},
	{"caption": "OUTSIDE THE MAIN GATE",
		"text": "John and Ryan are carried out alive: the only survivors of Lab DEEPROOM.", "tint": BLUE, "vo": "ending_05", "shot": "carried_out"},
	{"caption": "BEFORE DAWN",
		"text": "Before dawn, the authorities seal the building, flood all three floors with decontaminant... and quarantine the entire area.", "tint": AMBER, "vo": "ending_06", "shot": "decon"},
	{"caption": "",
		"text": "Officially... Lab DEEPROOM never existed.", "hold": 3.5, "vo": "ending_07", "shot": "lost"},
]
