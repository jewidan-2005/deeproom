# DEEPROOM

*Three floors. One radio. Don't lose the signal.*

A 3D survival-horror prototype made in **Godot 4.3 with GDScript** for the HCI Final Project.

> **Note on the brief:** the requirements ask for a 2D game. DeepRoom is 3D, which is a deliberate
> choice the group made. Everything else in the brief is implemented: the menus, control buttons,
> status display, confirmation dialogs, feedback and the six HCI principles.

---

## Quick Start

### Option 1: Play immediately on Windows (no Godot required)

A self-contained 64-bit Windows executable (`DeepRoom.exe`) is included in the repository root (stored via Git LFS):

1. **Download [`DeepRoom.exe`](https://github.com/jewidan-2005/deeproom/raw/master/DeepRoom.exe)** directly, or clone the repo with Git LFS:
   ```bash
   git clone https://github.com/jewidan-2005/deeproom.git
   ```
2. Double-click **`DeepRoom.exe`** to launch straight into the Main Menu.
   - *Note:* If Windows SmartScreen warns about an unrecognized app, click **More info → Run anyway**.
   - *Note:* GitHub's **Download ZIP** button does not include Git LFS binaries—use the direct `DeepRoom.exe` download link above or `git clone` instead.

### Option 2: Run from source (Windows / macOS / Linux)

1. Install **Godot 4.3+** (standard build, not .NET; built and exported with **Godot 4.7.2**).
2. Open Godot → **Import** → select `project.godot` → press **F5** (or run `godot --path .` from the repo root).

**Controls at a glance:** `WASD` Move · `Mouse` Look · `Shift` Sprint · `E` Interact / Hold at the emergency phone · `F` Flashlight · `TAB`/`C` Security Cameras · `ESC`/`P` Pause (see [How to play](#2-how-to-play) for full rules).

---

## 1. The story

The story has three parts.

**Part I: The Outbreak** is a skippable cutscene that plays after **Start Game**. Lab DEEPROOM
sits in an abandoned industrial zone and runs secret experiments on animals. Tonight the
experiments fail, and the creatures that come out of the tanks spread through all three floors
and kill everyone. The cutscene ends with only the two night-shift security guards alive, locked
in the **security camera room**:

* **John, the Operator**, stays on the cameras and guides Ryan over the radio.
* **Ryan, the Runner (you)**, has to get down all three floors to the **emergency phone** by the
  main gate and call for help.

**Part II: The Escape** is the playable game, three floors from Floor 3 down to Floor 1.

**Ending.** Ryan calls emergency services. A response team rescues both guards, then the
authorities seal the lab, decontaminate all three floors and quarantine the area. After this
cutscene the RESCUED screen shows your score.

All story dialogue is in `scripts/game/story.gd` (cutscenes) and `scripts/game/level_data.gd`
(John's lines at the start of each floor). Subtitles are bright white at the bottom middle of the
screen, with the speaker's name above them.

## 2. How to play

| Goal on each floor | |
|---|---|
| 1 | Find the floor **KEYCARD** (blue, glowing). |
| 2 | Reach the **exit door**. The red light turns green once you have the card. Press **E**. |
| 3 | On Floor 1, **hold E** on the **emergency phone** to call for help (3.5 s). |

| Key | Action |
|---|---|
| W A S D / Arrow keys | Move |
| Mouse | Look |
| Shift | Sprint (uses stamina, and **creatures hear it**) |
| E | Interact / open door / hold to transmit |
| F | Flashlight on/off (battery drains while on, recharges while off) |
| TAB or C | **Security cameras**: John's top-down view of the whole floor |
| ESC or P | Pause menu |

**Rules.** You have 3 lives. When a creature catches you, you lose a life and go back to the
stairwell. You keep any keycard you already picked up. Creatures spot a lit flashlight from further
away. While you watch the cameras Ryan stands still, but the creatures keep moving.

**Difficulty.** After **Start Game** you pick a mode. The picker lists every change before you commit, and the game remembers your last choice:

| | Normal | Hard | Survival |
|---|---|---|---|
| Creature sight range | standard | +25 % | +50 % |
| Extra sight when your flashlight is on | +4 m | +6 m | +8 m |
| Sensed up close, even from behind | 3 m | 4.5 m | 6 m |
| Keeps hunting after losing you | 3.5 s | 5 s | 7 s |
| Sprint noise carries | 12 m | 15 m | 18 m |
| Flashlight battery (drain / recharge) | 80 s / 40 s | 55 s / 55 s | 35 s / 75 s |
| Stamina (sprint / full recovery) | ~3.5 s / ~6 s | ~2.8 s / ~8 s | ~2.2 s / ~11 s |
| Lighting | dim | dark | pitch black, thick fog |
| Score multiplier | x1 | x1.5 | x2 |

All of these values are in `DIFFICULTIES` in `scripts/autoload/game_state.gd`.

**Score.** Sample +100 · Keycard +250 · Floor cleared +500, plus a speed bonus · Escape +1000, plus 250 per life left.

## 3. Running & exporting the project

* **Quick play (Windows):** Run [`DeepRoom.exe`](./DeepRoom.exe) in the repository root (see [Quick Start](#quick-start)).
* **From source (any OS):**
  1. Install **Godot 4.3** or newer (standard build, not .NET; exported with **4.7.2**).
  2. Open Godot, click **Import**, pick this folder's `project.godot`, then click **Run** (F5).
  3. The game starts on the Main Menu.
* **Rebuilding `DeepRoom.exe`:** A Windows Desktop preset (`export_presets.cfg`) is included with `embed_pck=true`. Open **Project → Export → Windows Desktop** in Godot or run:
  ```bash
  godot --headless --export-release "Windows Desktop" DeepRoom.exe
  ```

No external assets are needed. All textures, sounds and models are generated in code, so there
are no licensing issues. The UI uses Godot's built-in default font.

## 4. Project structure

```
DeepRoom.exe            Standalone Windows x64 executable (Git LFS)
export_presets.cfg      Godot export preset for rebuilding DeepRoom.exe
models/
  humans/               4 rigged, animated people for the cutscenes (.glb, CC0)
  creatures/            4 rigged, animated creatures (.glb, CC0) - see Credits
audio/
  vo/                   49 voice-over clips (ElevenLabs), one per subtitle line
  theme.mp3             Theme song (menu 80 %, story 80 %, in-game 15 %)
scenes/
  main_menu.tscn        Main menu (root node + script)
  intro.tscn            Part I story cutscene (plays after Start Game)
  game.tscn             One floor of the lab (root node + script)
scripts/
  autoload/
    settings.gd         Saved preferences + input map + best score
    game_state.gd       Score, lives, level, timer (survives floor changes)
    sfx.gd              All sound effects, synthesised at start-up
    music.gd            Theme song player: volume per screen, ducks under voices, clean quit
    voice.gd            Voice-over player: cutscene lines + John's radio (walkie-talkie filter)
  ui/
    ui_theme.gd         ONE shared theme + button/label factory (consistency)
    overlay.gd          Base class for every modal window
    confirm_box.gd      "Are you sure?" dialog (error prevention)
    settings_panel.gd   Settings window (shared by main menu and pause menu)
    instructions_panel.gd
    difficulty_panel.gd Normal / Hard / Survival picker shown after Start Game
    menu_backdrop.gd    Live 3D corridor behind the main menu (creature crosses every 20-30 s)
    cutscene_stage.gd   3D "security-camera footage" for the cutscenes: 4 sets, 17 scripted shots
    story_player.gd     Cutscene player (white bottom-centre subtitles, SPACE next, ESC skip)
    hearts.gd           Lives widget
  game/
    game.gd             Rules, floors, cameras, John's radio hints, ending
    level_data.gd       The 3 floor maps (text grids) + John's floor lines
    story.gd            Prologue and ending cutscene scripts
    level_builder.gd    Turns a text map into 3D walls, lights, doors and props
    player.gd           First-person movement, stamina, flashlight
    monster.gd          Creature catalogue (model, size, speed, sight per kind) + AI: patrol, chase, search, stunned
    pickup.gd           Samples, keycards, med-kits
    hud.gd              Heads-up display + radio + camera-view overlay
    pause_menu.gd       Pause menu
    end_screen.gd       Win / Game Over screen
shaders/
  menu_bg.gdshader      CRT monitor background
  cctv.gdshader         Security-camera post effect
  cctv_feed.gdshader    Recorded-footage look for cutscenes (tint, grain, tearing, static)
  monitor_screen.gdshader  Camera-room monitors showing live feeds / SIGNAL LOST
  crt_overlay.gdshader  Menu overlay: dark band behind the buttons, vignette, scanlines
```

## 5. Requirements checklist

| Requirement (from the brief) | Where it is |
|---|---|
| **A. Main Menu**: title + logo, Start, Instructions, Settings, Exit | `main_menu.gd`. The logo is the team artwork `deep_room_screen_transparent.png`. |
| **B. Pause / Resume / Restart / Main Menu / Exit** | `pause_menu.gd`. There is also a clickable **PAUSE** button on the HUD. |
| **C. Score, lives, timer, level, win/game-over message** | `hud.gd` (always on screen) and `end_screen.gd` |
| **D. Confirmation before Exit / Restart** | `confirm_box.gd`, used by Restart, Main Menu and Exit |
| **E. ESC opens/closes the pause menu** | `pause_menu.gd` (`_unhandled_input` / `_on_escape`) |
| **F. Visible response to every important action** | See the Feedback row in the next table |

## 6. HCI principles: what to say in the presentation

| Principle | How DeepRoom applies it |
|---|---|
| **Visibility** | The HUD always shows the floor name, **Level X/3**, objective, keycard status (red MISSING / blue ACQUIRED), **timer**, **score**, **lives as hearts**, **threat level** (CALM / NEARBY / HUNTED), and the stamina and flashlight battery bars. A key-hint panel lists every control. The pause menu repeats the run status. The exit door's lamp shows locked (red) or unlocked (green). The camera view has a colour legend. |
| **Feedback** | Every button has hover, pressed and focus states, a sound and a "pop" animation. Pickups play a sound and show a floating "+100 SAMPLE" toast while the score counts up. Getting caught flashes the screen red, shakes the camera and pulses the hearts. A heartbeat speeds up as creatures get closer, and creature eyes glow brighter when they hunt. Pressing E on a locked door gives "ACCESS DENIED" plus a buzz. The transmit progress bar fills while E is held. Win and lose each get a banner, a sound and their own end screen. |
| **Error prevention** | Restart, Main Menu and Exit each open a confirmation that says exactly what will be lost (for example the current score). **Cancel has focus by default**, and the destructive button is red and on the right. ESC always means "cancel". Start Game locks the menu buttons so a double-click can't start two games. The game **auto-pauses when the window loses focus**. The transmit bar drains slowly instead of resetting if E is released. The flashlight refuses to turn on with an empty battery, with a sound. |
| **User control & freedom** | Start, Pause (ESC, P or the HUD button), Resume (ESC again or the button), Restart, Main Menu and Exit are always available. Everything works with the mouse **or** the keyboard alone (arrows + Enter). Settings (volume, mouse sensitivity, fullscreen, head-bob, operator hints) apply live and are saved. You choose when to open the cameras. |
| **Consistency** | One theme (`ui_theme.gd`) styles every screen. All dialogs share one base class (`overlay.gd`): same dim background, panel, title, button row, and ESC = back. Colours mean the same thing everywhere: **green** = safe/interactive, **red** = danger/destructive, **blue** = keycard/info, **yellow** = exit/warning. The same Settings window opens from the main menu and the pause menu. |
| **Simplicity** | The goal is the same on every floor: keycard, then door. The instructions fit on one screen in four short sections. The HUD sits in the corners so the centre stays clear. John's radio hints tell you what to do next in plain words ("The keycard is to your left, about 12 meters"), and they can be switched off for a harder game. |

## 7. Suggested demo video (2–3 min)

| Time | Show | Narrator (rotate across members) |
|---|---|---|
| 0:00–0:20 | Main menu with the theme song: hover buttons, open Instructions, open Settings and change volume | Main menu + consistency |
| 0:20–0:35 | Start Game: show a few lines of the Part I cutscene, then press ESC to skip it | Story + user control |
| (any time) | Click Exit, then **Cancel** | Error prevention |
| 0:35–1:10 | Start the game: HUD, radio, pick up a sample (+100), press E at the locked door (denied) | Visibility + feedback |
| 1:10–1:30 | Press TAB: camera view with red creatures, then TAB back | The two-survivor mechanic |
| 1:30–1:50 | Pick up the keycard (light turns green), open the stairwell, floor-cleared banner | Feedback |
| 1:50–2:10 | ESC: pause menu, Resume, ESC again, Restart, then Cancel in the confirmation | User control |
| 2:10–2:40 | Get caught: red flash, lose a heart. Then Floor 1: hold E on the emergency phone, show the rescue ending and the RESCUED screen | Win/lose messages |

## 8. Possible Q&A

* **Why 3D?** The idea of two survivors needs a contrast between Ryan's dark, limited first-person
  view and John's all-seeing camera view. The TAB switch between those two views is the core of the game.
* **How does the creature AI work?** Each floor is a grid. Creatures use breadth-first search to
  find paths, a raycast to check line of sight, and a small state machine
  (patrol → chase → search → patrol). Sprinting creates a noise event that makes nearby creatures search.
* **How would you add a new floor?** Add another text map to `level_data.gd`. The level builder
  creates the 3D geometry from it automatically.

## 9. Credits

Code, procedural art and synthesised sound effects were written for this project. Godot Engine
(MIT licence) and Godot's default font are used.

**Creatures** (all CC0 / public domain, by CDmir (Čestmír Dammer), from OpenGameArt.org, made
for the Kelgar project, www.kelgar.org). They were converted from Blender to .glb for this project.
Each time a floor loads it draws its creatures at random from these four, with no repeats on a
floor: 2 on Floor 3, 2 on Floor 2 and 3 on Floor 1.

| In game | Original asset |
|---|---|
| Giant Lab Rat | [Evil Giant Rat](https://opengameart.org/content/evil-giant-rat) |
| Spider Bug | [Alien Bug Animated](https://opengameart.org/content/alien-bug-animated) |
| Undead Squirrel | [Undead Squirrel (animated)](https://opengameart.org/content/undead-squirrel-animated) |
| Overgrowth | [Forest Monster](https://opengameart.org/content/forest-monster) (texture derived from work by Rick Hoppmann). Also appears in the main-menu backdrop. |

**People in the cutscenes** (CC0 / public domain, by Quaternius, from the *Ultimate Modular Men*
pack, downloaded via [Poly Pizza](https://poly.pizza)): Business Man (John), Casual Character (Ryan),
SWAT (rescue team), Astronaut (sealed-suit decontamination specialist).

**Voices:** generated with [ElevenLabs](https://elevenlabs.io) (free plan). Narrator: Brian; John:
Roger or George; Ryan: Liam; Dispatch: Sarah. The full recording script is in
`docs/voiceover_script.md`.

**Theme song:** "Saw Theme Song - Hello Zepp", uploaded by ROMEwolfboy357. "Hello Zepp" is
Charlie Clouser's theme from the film *Saw*. It is third-party, copyrighted music, credited here
as the brief requires ("acknowledge their sources").
