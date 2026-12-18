# Everwood Defense

**One bow, four stockades, twelve waves until dawn.**

A fixed-shooter in the classic mould (a descending formation, eroding
cover, one arrow in flight) rebuilt as a full campaign: twelve waves,
four bosses, a prologue, an ending and an endless mode beyond it.
Made with Godot 4.7 for Windows and macOS.

![Wave 1: the formation of bats, wolves and rats marches on four wooden stockades while the dragon crosses the night sky](store/shots/gameplay.png)

## The game

Everwood sat sealed behind a collapsed pass for a hundred years, until a
child found the cave. Now, every night, the things of the deep come up
in ranks: bats, wolves, rats, and the old armour of the vanished Vaelith,
walking again. You are the captain of the watch, with one bow, four
wooden walls and a valley that has nowhere else to go. The sky turns
from midnight to dawn as the waves fall.

- **A 12-wave campaign** with a prologue and an ending, then an endless
  watch where every wave draws an omen (fog, gale, blood moon, swarm,
  starless).
- **Four bosses:** Greymaw the wolf alpha (wave 3), the Bat Matriarch
  (wave 6), the Warden (wave 9) and the Custodian (wave 12).
- **Companions between waves.** Serra mends the stockades, Pell arms a
  spare archer, Thal slows the march, Bram lends a second bow and Edwin
  reads the dragon. Pick the same companion again to rank their aid up
  from I to III.
- **Streaks and bonuses:** chain hits for up to ×4 score; clear a wave
  untouched, pristine or swiftly for more.
- **Wolf raids, the dragon's gold and the pack train:** shoot raiding
  wolves in the open, bring down the dragon and spend its hoard on
  timber, twin arrows, spells or another archer.
- **Caught magic:** some kills drop a spell. Catch it (you can hold two)
  and cast Ember Volley, Frost Nova, Gale Charm or Starfall.
- **Three difficulties** (Easy, Normal, Arcade) sharing one high-score
  ledger.
- **The cabinet:** a carved wooden bezel and CRT filter (both optional),
  a video splash and an orchestral score that follows the night.

## Controls

| Action | Keyboard (rebindable) | Gamepad |
|---|---|---|
| Move | Arrow keys or A / D | Left stick or D-pad |
| Fire | Space | A |
| Cast spell | X or E | X or Y |
| Menu | Esc | Start |
| Choose an aid or a shop item | 1–0 | D-pad, then A |

## Playing a build

Builds are not stored in the repository; export them as described
below.

- **Windows:** unzip and run `EverwoodDefense.exe`. The build is
  unsigned, so SmartScreen may ask: choose **More info → Run anyway**.
- **macOS:** unzip and open the app. It is not notarized; if Gatekeeper
  objects, right-click the app and choose **Open**.

No install, account or internet connection is needed. Scores and
settings are saved locally.

## Working on the project

### Requirements

- [Godot 4.7](https://godotengine.org/download) (standard build, not .NET).
  The project uses the GL Compatibility renderer.
- Godot 4.7 export templates, only if you want to export builds.

### Run it

Open `project.godot` in the Godot editor and press **F5**, or from a
terminal:

```bash
godot --path .
```

The first time you open the project, Godot imports the assets into a
`.godot/` folder (ignored by git).

### Export

`export_presets.cfg` has two presets, **Windows Desktop** and **macOS**.
Exports go to `builds/` (ignored by git):

```bash
godot --headless --path . --export-release "Windows Desktop" builds/windows/EverwoodDefense.exe
```

```bash
godot --headless --path . --export-release "macOS" builds/macos/EverwoodDefense.zip
```

Ship the font licences (`fonts/OFL-*.txt`) alongside each build.

### Tests

Every test is a Godot scene or script that prints `PASS` / `FAIL` lines
and a final summary, and exits non-zero on failure. Most run headless:

```bash
godot --headless --path . --script tests/test_defense.gd
```

```bash
godot --headless --path . tests/boss_flow.tscn
```

| Test | What it covers |
|---|---|
| `tests/test_defense.gd` | Core rules in `logic.gd` (run with `--script`) |
| `boss_flow`, `v16_flow`, `diff_flow` | Bosses, campaign flow, difficulties |
| `aid_flow`, `spell_flow`, `store_flow` | Companions, spells, pack-train shop |
| `pad_aid`, `pad_menu` | Gamepad navigation of the aid panel and menus |
| `audio_check` | Audio buses, every sound effect, the music director |
| `shell_probe` | The cabinet (bezel and CRT) around the game |

These need a real display and frame pacing, so run them under Xvfb on
Linux (or normally on a desktop), not headless:

| Test | What it covers |
|---|---|
| `sim` | A bot plays real waves and must score without crashing |
| `soak` | Endurance play, then a full walk through all 12 waves, victory and endless mode |
| `store_shots` | Renders the store screenshots |

```bash
xvfb-run -a godot --path . --audio-driver Dummy tests/soak.tscn
```

### Layout

| Path | Contents |
|---|---|
| `scenes/main.tscn` | Entry scene: the cabinet shell around the game |
| `scenes/game.tscn` | The game itself |
| `scripts/logic.gd` | `DefenseLogic`: pure game rules, no scene dependencies |
| `scripts/main.gd` | Rendering, input, menus, audio and the music director |
| `scripts/shell.gd`, `scripts/crt.gdshader` | Bezel and CRT filter |
| `scripts/story.gd` | Prologue, boss lines and endless-mode lore |
| `scripts/portraits.gd` | Companion portrait medallions |
| `sprites/` | Monsters, bosses, archer, background, bezel, portraits |
| `audio/` | Sound effects, music, and manifests listing where each came from |
| `video/splash.ogv` | Opening splash |
| `fonts/` | Pixelify Sans and Cinzel, with their licences |
| `store/` | Store-page copy and screenshots |
| `tests/` | The test scenes above |
| `BUILD_NOTES.md` | Version-by-version change log and design notes |

## Credits

- Made with [Godot Engine](https://godotengine.org) (MIT licence).
- Art, sound and music were created with generative AI tools and
  finished by hand; no AI runs in the game. `audio/sfx-manifest.json`,
  `audio/music-manifest.json` and `sprites/portraits/spritecook-assets.json`
  record the source of each generated asset.
- Fonts: [Pixelify Sans](https://fonts.google.com/specimen/Pixelify+Sans)
  and [Cinzel](https://fonts.google.com/specimen/Cinzel), both under the
  SIL Open Font License (see `fonts/OFL-*.txt`).

## Licence

No licence has been chosen for the game's code and assets yet, so all
rights are reserved. The fonts keep their own SIL Open Font License.
