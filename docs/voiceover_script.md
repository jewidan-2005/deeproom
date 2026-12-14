# DeepRoom: Voice-over recording sheet (ElevenLabs web, free plan)

Everything spoken in the game, ready to paste into **elevenlabs.io → Text to Speech**.
Record one line per generation and download it with the **File name** shown, so the clips can be
dropped into `audio/vo/` and wired into the game.

---

## 1. Cast and voice settings

Pick each voice in **Text to Speech → Voice → Default voices**. These are ElevenLabs' built-in
voices, available on the free plan. If one isn't in your list, use the backup, or search the
**Voice Library** for the description.

| Character | Role | Voice (backup) | What to listen for |
|---|---|---|---|
| **Narrator** | Tells Part I and the ending | **Brian** (Bill) | Deep, slow, documentary tone |
| **John** | Operator in the camera room; on the radio all game | **Eric** (Chris) | Middle-aged, steady, scared underneath |
| **Ryan** | The runner (player); speaks in the cutscenes | **Liam** (Will) | Younger, tense, out of breath |
| **Dispatch** | Emergency operator on the phone | **Sarah** (Alice) | Calm, professional, female |

**Model:** **Eleven Multilingual v2**. It gives the most consistent voice from line to line.
*(Optional: **Eleven v3** sounds more emotional. With v3, put the "v3 tag" from the tables at
the start of the line. With v2, never type the tags, because v2 reads them out loud.)*

**Voice settings** (the ⚙ / Settings panel next to the text box):

| Setting | Narrator | John | Ryan | Dispatch |
|---|---|---|---|---|
| Speed | 0.90 | 1.00 | 1.05 | 1.00 |
| Stability | 60 % | 40 % | 35 % | 75 % |
| Similarity | 80 % | 80 % | 75 % | 85 % |
| Style exaggeration | 15 % | 30 % | 35 % | 0 % |
| Speaker boost | On | On | On | On |

Lower stability means more emotion and more variation. If a line comes out over-acted or
strange, just press **Generate** again (each try costs credits) or raise Stability by 10 %.

**Output:** the free plan gives MP3 (44.1 kHz, 128 kbps), which is fine. Download each clip and rename it to the
file name in the tables. **Record John's radio lines clean**, without any radio effect: the game
can add the walkie-talkie filter itself, so the same files also work in the cutscenes.

**Writing tricks already applied in the "Text to paste" column:**
- "DEEPROOM" is written **Deep Room** so it's pronounced as two words.
- Key names are written as words ("the Tab key", "hold E").
- `...` and `—` create pauses. Don't remove them.

**Free-plan limits:** 10,000 credits per month, where 1 character = 1 credit. This whole sheet
is about **3,400 characters**, so you have room for about 2 retakes of every line.
The free plan requires crediting ElevenLabs, so the README credits will say *"Voices generated
with ElevenLabs"*. Commercial use needs a paid plan, but a class project is fine.

---

## 2. Part I: The Outbreak (prologue cutscene)

| File name | Speaker | Text to paste | Direction / v3 tag |
|---|---|---|---|
| `prologue_01.mp3` | Narrator | Officially, Lab Deep Room closed years ago. Unofficially... its three floors never went dark. | Slow, ominous. *[ominous]* |
| `prologue_02.mp3` | Narrator | Behind the sealed doors, scientists experimented on animals — splicing, mutating... pushing them far past anything natural. | Cold, factual. |
| `prologue_03.mp3` | Narrator | Tonight, the experiments failed. The tanks cracked. What crawled out of them... was no longer an animal. | Build tension, pause before the end. *[tense]* |
| `prologue_04.mp3` | Narrator | The creatures spread through all three floors in minutes. Scientists. Technicians. Guards. | Each job a beat apart. |
| `prologue_05.mp3` | Narrator | Nobody made it out. | Quiet, final. *[quietly]* |
| `prologue_06.mp3` | Narrator | Only two people are still alive: the two night-shift security guards, locked inside the camera room. | Slight hope. |
| `prologue_07.mp3` | John | Ryan... look at the monitors. They're on every floor. Everyone's gone. | Shaken, low voice. *[whispers]* |
| `prologue_08.mp3` | Ryan | The lines up here are dead. The only working phone is the emergency line by the main gate. Ground floor. | Thinking fast, trying to stay calm. |
| `prologue_09.mp3` | John | Then you go, and I'll stay on the cameras. I'll be your eyes. I'll talk you through every floor on the radio. | Determined. |
| `prologue_10.mp3` | Ryan | Just keep talking to me, John. Don't let me walk into one of them. | Nervous. *[nervous]* |

---

## 3. Part II: in-game radio (John)

### Start of each floor

| File name | Text to paste | Direction / v3 tag |
|---|---|---|
| `floor3_01.mp3` | Ryan, can you hear me? It's John. I'm locked in the camera room... I can see every floor from here. | Radio check, relieved. |
| `floor3_02.mp3` | The stairwell door is sealed. Find this floor's keycard first, then get to the door. | Clear instructions. |
| `floor3_03.mp3` | Press the Tab key any time to see what my cameras see. And Ryan... don't run unless you have to. They hear footsteps. | Warm, then serious. |
| `floor2_01.mp3` | Floor two. Specimen containment. This is where they kept the bigger ones. | Uneasy. *[nervous]* |
| `floor2_02.mp3` | Same plan: keycard first, then the stairwell. Grab any samples you pass — they're proof of what happened here. | Focused. |
| `floor1_01.mp3` | Ground floor. The emergency phone is in the locked booth by the main gate — our only line to the outside. | Hopeful. |
| `floor1_02.mp3` | Find the keycard for the phone booth, then hold E on the phone to call for help. It takes a few seconds to connect... so make sure nothing's following you. | Urgent at the end. |

### Events

| File name | When it plays | Text to paste | Direction / v3 tag |
|---|---|---|---|
| `cams_explain.mp3` | First time you press Tab | This is what I see. Red dots are creatures — if one pulses, it's hunting. Press Tab to go back. | Calm explaining. |
| `door_locked.mp3` | Pressing E at a locked door | That door won't open without the keycard. Check the cameras if you're lost. | Patient. |
| `card_door.mp3` | Keycard picked up (Floors 3 and 2) | You've got the card, Ryan! The light just turned green — now get to the stairwell door. | Excited. *[excited]* |
| `card_phone.mp3` | Keycard picked up (Floor 1) | You've got the card, Ryan! The booth is open — now get to the emergency phone. | Excited. *[excited]* |
| `floor_clear.mp3` | Going down the stairs | Good, you're through. Heading down... | Relieved breath. |
| `caught.mp3` | Ryan gets caught but has lives left | Ryan! ...Okay, you're still breathing. Get back up — try another route. | Panic, then relief. *[panicked]* |
| `game_over.mp3` | Last life lost | Ryan? ...Ryan! Answer me! ... | Desperate, fading. *[desperate]* |
| `phone_answered.mp3` | Call goes through | They picked up? Ryan... you did it. Stay on the line. | Disbelief, emotional. |

### Hints (picked at random by the game)

| File name | Text to paste | Direction / v3 tag |
|---|---|---|
| `hunted_1.mp3` | It's seen you — run! Break its line of sight! | Shouting. *[shouting]* |
| `hunted_2.mp3` | Ryan, behind you! Move, move! | Shouting. *[shouting]* |
| `hunted_3.mp3` | It's on you! Get around a corner! | Shouting. *[shouting]* |
| `sprint_warning.mp3` | Don't run! They can hear your footsteps. | Sharp whisper. *[whispers]* |
| `battery_low.mp3` | Your flashlight is dying. Switch it off for a bit — it recharges. | Concerned. |
| `near_ahead.mp3` | Careful... something's moving ahead of you. Stay quiet. | Whisper. *[whispers]* |
| `near_behind.mp3` | Careful... something's moving behind you. Stay quiet. | Whisper. *[whispers]* |
| `near_left.mp3` | Careful... something's moving to your left. Stay quiet. | Whisper. *[whispers]* |
| `near_right.mp3` | Careful... something's moving to your right. Stay quiet. | Whisper. *[whispers]* |
| `keycard_ahead.mp3` | The keycard is ahead of you. | Guiding. |
| `keycard_behind.mp3` | The keycard is behind you. | Guiding. |
| `keycard_left.mp3` | The keycard is to your left. | Guiding. |
| `keycard_right.mp3` | The keycard is to your right. | Guiding. |
| `exit_ahead.mp3` | The exit is ahead of you. | Guiding. |
| `exit_behind.mp3` | The exit is behind you. | Guiding. |
| `exit_left.mp3` | The exit is to your left. | Guiding. |
| `exit_right.mp3` | The exit is to your right. | Guiding. |

> Some subtitles currently show a distance, such as "about 14 meters". These recordings leave
> the distance out, so when the voices go in, the subtitles will be changed to match the audio
> word for word.

---

## 4. Ending cutscene

| File name | Speaker | Text to paste | Direction / v3 tag |
|---|---|---|---|
| `ending_01.mp3` | Ryan | This is Ryan, night security at Lab Deep Room. There's been a containment breach. Everyone's dead... Two of us are left. Please — send help. | Breathless, holding back panic. *[out of breath]* |
| `ending_02.mp3` | Dispatch | Stay where you are, and stay quiet. A response team is on its way. | Calm, controlled. |
| `ending_03.mp3` | Narrator | Forty minutes later. Helicopters. Floodlights. Armed teams in hazmat suits break through the main gate. | Rising, cinematic. |
| `ending_04.mp3` | John | Ryan... they're here. They're coming up for me. We actually made it. | Crying with relief. *[emotional]* |
| `ending_05.mp3` | Narrator | John and Ryan are carried out alive: the only survivors of Lab Deep Room. | Warm, solemn. |
| `ending_06.mp3` | Narrator | Before dawn, the authorities seal the building, flood all three floors with decontaminant... and quarantine the entire area. | Cold, official. |
| `ending_07.mp3` | Narrator | Officially... Lab Deep Room never existed. | Slow, last line of the game. *[ominous]* |

---

## 5. Checklist

- [ ] 4 voices chosen; settings copied from section 1 for each speaker
- [ ] 10 prologue clips
- [ ] 7 floor-start clips, 8 event clips, 17 hint clips (all John)
- [ ] 7 ending clips
- [ ] Every file renamed exactly as in the tables and put in `DeepRoom/audio/vo/`

**Total: 49 clips.** Once they're in `audio/vo/`, the game can be wired to play each clip with
its subtitle: John gets a radio filter in-game, and the music ducks under the voices.
