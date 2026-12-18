# Everwood Defense — Build Notes

## v2.0 (Dec 18, 2026) — the overhaul. Supersedes v1.1.2.
The designer asked for a review of graphics, gameplay, animation and story, then "a total overhaul using your recommendations." Repeats of the approved set are pitch-wobbled so they don't drone.
- **Branding:** "Space Invaders" removed from the page tagline, the feature list and the code header (Taito IP risk, see LAUNCH_PLAN). The game describes itself as a fixed-shooter.
- **Crisp rendering:** project default texture filter is now Nearest; the window grew to 1448×1086 so the 1024×768 game renders 1:1 in the bezel (bezel rescaled, SCREEN_RECT 212,165). Real fonts: Pixelify Sans (UI) and Cinzel (titles), OFL, in fonts/ with their licences (exported via include_filter). A shared carved-wood Theme for buttons, sliders, checkboxes and text fields.
- **Readable monsters:** 1px ink outlines, a soft per-row glow, sprites centred in their cells. Hit rects now come from each sprite's used rect, so the wide wolves and the armour hit where they are drawn. Gloom bolts are violet so they no longer read as the teal gems and magic.
- **The world:** a textured ground strip, stockades with depth, a cast shadow and scorch/embers where cells are lost. The sky runs from midnight to dawn across the twelve waves (moon sets, warm ramp rises, sun glow from wave 9) and the archer warms with it.
- **Gameplay:** streak multiplier (×2 at 5, ×3 at 10, ×4 at 20; a missed arrow breaks it; a spark every 15 hits). Wave bonuses UNTOUCHED / PRISTINE / SWIFT plus best streak, tallied at the intermission. Two spell slots. Companion ranks I–III when the same ally is picked again (Serra 36/60/100 cells, Thal slows harder, Bram's second bow lasts longer, Pell III adds a Starfall). Shop prices rise 8% a wave. Wolf raids from wave 2 (howl, leap onto a stockade, bite; double points in the open). Rat bolts gnaw deeper. Endless omens from wave 13: fog, gale (wind on arrows), blood moon, swarm, starless.
- **Feel:** hit-stop on kills, armour breaks, boss phases and the archer's fall; corpses squash instead of vanishing; neighbours flinch; the formation breathes; the archer squashes on loose, the bowstring hums, the fallen archer lies there while the relief walks in. Pitch-wobbled SFX so repeats don't drone.
- **Bosses:** a 2.2s name-card descent (no attacks during it), and a 1.5s death ceremony (jitter, pops, shatter into shards, last words) before the wave closes. The Custodian: "The setting is not finished."
- **Companion portraits (the designer: "generate real portraits for the companions"):** SpriteCook pixel busts, Nano Banana 3, styled from the game's own background and archer sprites (uploaded as style guides). Two variations each; picks: Serra B, Pell B, Thal A, Bram B. Edwin was regenerated once — the first pair (round glasses, messy black hair) read too close to a famous boy wizard, so he now has copper hair, a brass sighting-lens and an astrolabe. 144 credits in all (787 → 643). Files in sprites/portraits/ with spritecook-assets.json (asset ids + sha12). EverwoodPortraits.portrait() resamples each 128px bust to the inlay (Lanczos) and masks it to a circle once; the carved rim draws over its edge; a missing file falls back to the carved emblem. The intermission medallion grew 92 → 124px, the panel to 940×656, nudged 40px down so the HUD's ARCHERS line stays visible.
- **New sound effects (the designer: "generate new sound effects for the game"):** 20 dedicated effects from ElevenLabs SFX v3 (168 credits, 38,355 → 38,523 of 132,427), for the events that used to borrow "watcher", "crack" or "waveclear" at odd pitches: wolf howl and bite (raids), spark catch, the four spells (ember, frost, gale, starfall), dragon fly-over and dragon down, bat screech, boss horn (arrival) and roar (phase turn), brood, motes, lance, shatter (end of the death ceremony), the Warden's shield clang, streak, prologue page and omen. Four takes each; picks made from measured envelopes (immediate onset, shape matching the prompt), not by ear. Mastered to the approved set: trimmed to onset, 80 ms fade-out, -23..-31 LUFS, limiter near -7 dBFS. "watcher" now plays only for the Matriarch's dive warning. Manifest: audio/sfx-manifest.json (take, generation id, sha12). audio_check expects 31 streams. Every take is in the audition pack (builds/everwood-defense-sfx-audition.zip, not in git).
- **New music (the designer: "generate new music for the game", then "Generate two takes"):** seven new tracks from ElevenLabs Music v2.5, two takes each (7,408 credits, 38,523 → 45,931 of 132,427). "Night Watch" is kept for waves 1–6. The new tracks are title (menus), predawn (waves 7–11), boss (all four boss fights), camp (between waves and the aid pick), endless (wave 13+), victory (dawn, plays once) and game over (plays once). Picks were made by measurement (steady bed level, no dropouts, length), not by ear. Loops are trimmed to the steady region, given an equal-power tail-into-head crossfade (4 s; predawn 8 s and endless 6 s, so levels match across the seam within 0.6 dB), mastered to -22..-23.5 LUFS to sit with Night Watch (-22.8) and encoded as OGG Vorbis, because MP3 encoder padding clicks at a loop point. main.gd has a small music director: `_music_key_for_state()` maps game state to a track, and `_update_music()` crossfades between two players on the Ambience bus (0.5 s into boss and one-shots, 1.6 s otherwise). A soak-run trace showed the expected order: night → camp → boss (waves 3/6/9/12) → predawn from wave 7 → victory → endless → game over. audio_check gained 13 music checks. pad_menu now pins the Ambience slider at mid-scale, because a saved profile at 10 made it fail. Manifest: audio/music-manifest.json (take, alternate take, generation ids). Every take is in the audition pack (builds/everwood-defense-music-audition.zip, not in git).
- **Story:** a four-panel prologue on the first run (replayable from the title, P), the captain names themself (N; companions use the name), companion medallion portraits and situational lines at every intermission, named watches ("THE NINTH WATCH IS HELD"), boss arrival/fall lines, Edwin's lore fragments in the endless watch, and new victory/game-over text.
- **Layout trap, again:** wrapped Labels measured at zero width balloon their PanelContainer (the aid panel reached 940×2767, the name panel ran off the screen). Fixed by pinning wrap widths with custom_minimum_size instead of a blanket _wrap_labels. How to Play was tightened (13px rules, a 2×2 binding grid) so BACK fits on screen.
- **Tests:** shell_probe and pad_menu seed a captain and seen_prologue; boss_flow checks that the ceremony holds the wave open, then skips it (debug_skip_ceremony); soak/shot/trailer skip intros and ceremonies. Full suite green: logic, boss, v16, diff, store, audio, aid, spell, pad_aid, pad_menu, shell, sim, soak. store_shots regenerated (screen rect 212,165).
- Export presets: version 2.0.


## M0 v0.12 (Nov 10, 2026) — SHIPPED, supersedes v0.11. Two honest regressions, fixed at the root.
The designer reported: (1) "Start screen still off center", (2) "Sparks remain on screen and don't animate or go away." Both were v0.11 self-inflicted wounds:
1. **The v0.11 shake fix MOVED `_update_fx` instead of ADDING it.** The call ended up only in the non-PLAYING branch of _process, so during actual gameplay nothing ever decayed: every particle, burst, float, flash and shake froze in place and accumulated forever (sparks hanging mid-air — the designer's report, verbatim). Fix: `_update_fx(delta)` now runs in BOTH branches. Regression guard added to spell_flow: a gold burst spawned mid-game must be gone ~1.2 s later (ambient gem motes, which are teal and long-lived by design, are excluded by colour). Also found while in there: spell_flow's fizzle check was latently flaky — a slow spark dropped by a volley kill could land in the archer several sections later; the section now clears the field first.
2. **The v0.11 wrap calls landed in the wrong functions.** The text patch anchored on the first `title_panel.visible = false` / `over_panel.visible = false` in the file, which live in start_game() and _show_title() — so the title panel was built WITHOUT wrapping labels, grew from 560 to ~784 px during layout (position pinned at the centred-for-560 spot, right border pushed off the tube), and only gained wrap after the first run started. In windowed dev captures the grown panel read as "wide but fine"; in fullscreen (fresh profile, exported binary, 1080p) its text centred at logical x≈625 against the screen's 512 — the designer's "still off center", reproduced exactly before fixing. Fix: `_wrap_labels` is now called at the end of _build_title and _build_gameover (aid/menu were already correct), the stray late calls removed. **Verified in the failing environment itself**: fresh-profile fullscreen 1080p export capture — panel compact, both borders visible, long lines wrap to centred pairs, centre dead on.
- Full suite green after the fixes: logic, audio, aid flow, spell flow (×2 runs), pad aid, shell probe, bot soak.
- Packages: everwood-defense-M0-v0.12-{WINDOWS,MAC}-PLAYABLE.zip + -SOURCE-project.zip in builds/ (listings verified).


## M0 v0.11 (Nov 10, 2026) — SHIPPED, supersedes v0.10. The designer's five playtest fixes.
1. **"Title information and options aren't centered"** — root cause found by measuring the render: a long unwrapped Label inflates its PanelContainer's minimum size, so panels ballooned past their designed width (title panel 560 → ~800, starting at the centred position and running off the right edge; its content then centred on the balloon, not the screen). Fix: labels inside panels wrap (`_wrap_labels` walks title/game-over/aid/menu panels at build; HUD labels deliberately excluded — a first pass wrapped everything and the SCORE label collapsed into a vertical stack, caught in the shell capture before shipping). Panels also re-centre on show via `_centre_panel`. Verified numerically: panel borders at texture x 205/700, centre 452.5 vs screen centre 453.
2. **"The screen keeps shaking fast at game over"** — shake/particle decay (`_update_fx`) ran only in the PLAYING branch of _process, so on the game-over screen the shake value froze mid-decay and _draw kept applying fresh random offsets every frame — a permanent jitter. _update_fx now runs in the non-PLAYING branch too. Probe asserts shake == 0.00 shortly after the final fall.
3. **"The magical gems need to be more impressive"** — the cliff gems now carry layered breathing halos (to 54px), a light spill down the cliff face, bright white-teal cores, slow four-point flares as each pulse peaks, and a shed sparkle mote every ~0.33s that drifts up the cliff.
4. **"The magical effects need to pop more"** — falling sparks leave a coloured trail and wear a rotating sparkle cross over a bigger halo; Ember Volley bursts and rings at the bow; Frost Nova flashes the screen ice-blue, throws a 380px shockwave ring across the formation, and leaves frozen monsters glittering; Gale Charm rings and bursts at the formation's heart; Starfall strikes now ride visible beams of light down and land with rings; armour deaths ring out in pale steel.
5. **"I can't select things with the controller in between rounds"** — two causes, both fixed. (a) Godot's built-in `ui_accept` action ships with NO gamepad binding (verified against the InputMap: Enter/Space only), so a pad could never press a focused button — the game now adds Joypad A to ui_accept at startup when missing (helps title/menu/game-over buttons too). (b) The aid pick now has a deterministic pad path in the game's input: D-pad moves an explicit selection (focus follows for the highlight), A confirms; `_pick_aid` gained a state guard so a stray activation can't double-pick. New **tests/pad_aid.tscn PASSED 6/6** driving the real shell with injected pad events (selection moves, A confirms and play resumes, shake settles at game over). Full suite otherwise green: logic, audio, aid flow, spell flow, shell probe, bot soak.
- Packages: everwood-defense-M0-v0.11-{WINDOWS,MAC}-PLAYABLE.zip + -SOURCE-project.zip in builds/ (listings verified).


## M0 v0.10 (Nov 10, 2026) — SHIPPED, supersedes v0.9. The arcade cabinet: bezel, CRT, gamepad.
The designer's brief: "Now we add a bezel, crt filter, joystick support."
- **Architecture:** the game now lives in scenes/game.tscn (unchanged logic/rendering) inside a new shell, scenes/main.tscn + scripts/shell.gd. The window grew to 1280×960; the game renders into a 1024×768 SubViewport placed in the bezel's window, and the carved bezel texture draws OVER it, so the frame's lip (and the wolf's snout) overlap the glass like a real cabinet. **Trap found and fixed:** without `size_2d_override` (+ stretch) on the SubViewport, the project's canvas_items stretch lays the game canvas out at the root's 1280×960 and crops it — panels centre on the wrong width and right-anchored HUD runs off the edge; the raw viewport capture (tests/shell_shot.gd) isolated it from the shader before the fix was made.
- **Bezel:** generated carved-wood frame (wolf top-left, bat top-right, pine carvings, glowing teal gems down both sides, blank brass plaque). The first generation came back portrait and was regenerated landscape. Mastered in PIL: scaled to 1280×960, the art's own black window measured by contiguous-span scan from centre (952×689 at 164,141), punched with rounded corners + a baked inner shadow; SCREEN_RECT (187,146,906,680) preserves the game's 4:3 inside it.
- **CRT filter** (scripts/crt.gdshader on the screen container): barrel curvature with overscan compensation (zoom 1.06 expanding samples — the first attempt at 0.94 had the direction backwards and magnified the centre), scanlines, faint grille, slight chromatic fringe, vignette, 1.2% flicker, brightness lift. Two GLES3 lessons baked in: no early `return` in fragment() (compilation fails on gl_compatibility — caught by the export run, not the editor path), and the shader is a clean passthrough when disabled.
- **Settings:** Esc menu gains "Arcade bezel" and "CRT filter" checkboxes (persist in defense.cfg; the game pushes them to the shell via the "game_shell" group; the shell also reads the cfg at boot). Bezel off = the screen fills the whole 1280×960 window.
- **Gamepad:** left stick (analogue, 0.35 deadzone) or D-pad moves the archer on any connected pad; **A** looses an arrow / starts / confirms, **X or Y** casts a stored spell, **Start** opens/closes the menu, **B** backs out of the menu; the aid panel grabs focus on its first button so pad UI navigation works. Title hints now list the pad controls.
- Verification: **new tests/shell_probe.tscn PASSED 11/11** — it drives the real shell with injected events: keyboard Enter through the container starts the game, pad A fires exactly one arrow, Start toggles the menu exactly once per press (double-delivery check), the stick walks the archer 490→955, and both display toggles land on the shell/shader. Logic tests, audio check, aid flow, spell flow (13/13) and bot soak all PASSED against game.tscn. Cabinet captures eyeballed at every step (that is how the stretch-crop bug was caught).
- Packages: everwood-defense-M0-v0.10-{WINDOWS,MAC}-PLAYABLE.zip + -SOURCE-project.zip in builds/ (listings verified).


## M0 v0.9 (Nov 10, 2026) — SHIPPED, supersedes v0.8. Stockades, a living archer, and SPELL DROPS.
The designer's three-part brief: (1) "the barriers at the bottom to be wooden stockades", (2) "a bit more animation on the archer", (3) "random drops from the monsters that if caught by the archer give him a spell to use."
- **Stockades (amends the cover decision again: rocks → castle wall → stockade):** same 14×8 erosion grid underneath. Template: logs in pairs, odd pairs one cell shorter (106 cells) — the top edge alternates tall/short. Rendering: per-log shading with dark seams between logs, grain knots, a darker binding crossbeam row, and a sharpened point drawn on ANY exposed log top, so erosion leaves jagged splintered ends. Wording follows ("Hold the stockade until dawn", Serra "re-raises the logs", chips are wood now). Serra's restore works unchanged on the new template.
- **Archer animation:** he breathes at rest (slow 0.8px sway), bobs and leans into his stride while moving (walk cycle driven from real movement), and dips with a slight counter-lean for 0.16s after loosing. Drawn around a pivot at his feet so his plant on the line never shifts; the invulnerability blink still applies on top.
- **Spell drops (the headline):** a kill has a 10% chance (max 2 falling at once) to shake loose a **falling spark** — a glowing orb with a spell glyph that drifts down with a sway. Catch it with the archer to store the spell (one held at a time; a new catch replaces it; an uncaught spark fizzles on the ground). The HUD shows "* SPELL READY: <name> — press X"; **X or E casts**. Four spells, random: **Ember Volley** (three arrows loosed as a fan — arrows gained a vx drift), **Frost Nova** (march fully frozen 4s, enemy bolts crawl at 0.35×, formation drawn ice-tinted), **Gale Charm** (formation hurled back: one descent undone + pushed toward the start column — logic.push_back(), unit-tested), **Starfall** (five sky strikes on random living monsters over ~0.8s, full kill effects/score). Drops clear on wave end; spell state resets per run.
- Verification: logic tests ALL PASSED (new: stockade shape asserts, gale push-back incl. the no-op at start); **new tests/spell_flow.tscn PASSED 13/13** (catch stores, HUD shows it, frost holds the march, volley fans 3 arrows, gale y 300→280, starfall 55→49 alive with score, uncaught fizzle grants nothing); audio check PASSED; aid flow PASSED (Serra still mends the new template); bot soak PASSED (400). Screenshots eyeballed (stockade close-up, spells frame with two sparks falling + STARFALL ready in the HUD). Export-level check: exported Linux binary title captured (M0 v0.9, stockade visible) before packaging; preset removed after.
- Packages: everwood-defense-M0-v0.9-{WINDOWS,MAC}-PLAYABLE.zip + -SOURCE-project.zip in builds/ (listings verified).


## M0 v0.8 (Nov 10, 2026) — SHIPPED, supersedes v0.7. The "Alive" pass.
The designer: "The basics are there. I want to polish it and make it more alive and modern compared to the older version" — with an example: a YouTube Short of **Invaders X** (a modern Space Invaders homage). The developer watched it (frames in art-tests/ref/) and distilled the transferable lessons: kills shower sparks/fire instead of blinking out; nothing teleports — motion is smooth; hits flash and the world kicks; the background itself lives (fire, smoke, atmosphere). NOT copied: its sci-fi city, 3D tank, and meta-progression scope. All changes are presentation-layer in main.gd; **logic.gd is byte-identical** and collisions still use the discrete logic grid.
- **Particle showers:** a capped (600) particle pool with gravity/fade. Monster kills burst in kind colours (KIND_PARTS: bat slate/ice, wolf tan, rat pale + a teal glint, armour steel/bronze — bigger burst + shake), armour cracks spark steel, the Watcher bursts teal, wall erosion throws stone chips, bolts fizzle teal on the ground, the archer's falls burst amber/red, firing pops 3 muzzle sparks, and the archer kicks up dust puffs while moving.
- **Gliding march:** the formation no longer teleports 8px per step. prev_origin is captured each step and the DRAWN origin eases (smoothstep) to the logic origin across the march interval; the sprite frame flips at the glide's midpoint. Wave changes and new games snap prev_origin so nothing swoops. The march SOUND still fires per logic step — the heartbeat is unchanged, only the feet glide.
- **Hit flash + screen shake:** a cracked armour flashes white-hot for 0.12s (draw_texture_rect with a 2.2 modulate); shake (decaying, applied as a _draw transform) on armour falls (2.5), Watcher kills (2), archer hits (5), archer death (9).
- **The valley breathes:** over the v0.7 painting — the cliff's gem clusters pulse (positions measured from the mastered PNG: (1013,438) + (1010,470)), stars twinkle (painting-safe band, y<250), two mist layers drift through the bowl at different speeds (code-made radial blob texture), 14 firefly/ember motes rise and wander, and a shooting star crosses every 7–15s. Wave clear fires a teal light sweep down the field.
- Verification: logic tests ALL PASSED (logic untouched); audio check PASSED; aid flow PASSED; bot soak headless PASSED (400); screenshot pass incl. a staged "alive" frame (white-flashed wolf, two bursts mid-shower, gem pulses lit). **Export-level check:** temporary Linux preset → exported binary title captured (M0 v0.8, valley + wall + monsters) before packaging; preset removed after.
- Packages: everwood-defense-M0-v0.8-{WINDOWS,MAC}-PLAYABLE.zip + -SOURCE-project.zip in builds/ (listings verified).


## M0 v0.7 (Nov 10, 2026) — SHIPPED, supersedes v0.6.1. Everwood backdrop + castle walls.
The designer, after confirming v0.6.1: "Let's have a better background that gives the feeling of Everwood. Also, the barriers on the bottom should look more like parts of a castle wall."
- **Background:** one generated scene (media pipeline, no credits) — moonlit valley bowl, layered ridges, pine treelines, and a right-edge cliff carrying glowing teal gems (the generator put the designer's mystery in unasked). Mastered in PIL: scaled/cropped to 1024×768 with a gentle centre vignette (×0.78 at the middle of the play band) so the formation pops; moon and gem cliff sit outside the vignette and stay bright. Lives at sprites/background.png, loaded via ResourceLoader.exists (the v0.6 lesson), drawn instead of the flat sky bands/stars/ridge/side-cliffs when present; the code-drawn scene remains the fallback.
- **Barriers → castle wall (amends Decision 1's "rocks only"):** the cell system is untouched — same 14×8 grid, same erosion, same Serra math — only the template silhouette and the rendering changed. Template row 0 is now battlements: merlons on odd columns, gaps between; rows below are full wall (105 cells vs the boulder's 106; the one shape-sensitive test still passes — top corner is a battlement gap). Rendering: each cell a stone block with dark mortar joint and a bevel (lit top edge, dark bottom), merlons drawn 2px proud, palette aged after the first screenshot pass (darker blue-grey stone + ~1-in-11 weathered dark cells). Player-facing wording updated: "Hold the wall until dawn", "The wall keeps its scars; Serra can mend them", Serra "rebuilds the most-damaged wall section". The aid's internal name and the "rock" SFX key are unchanged.
- Verification: logic tests ALL PASSED (template/Serra asserts hold against the wall); audio check PASSED; aid flow PASSED; bot soak headless PASSED (420). Fresh screenshots eyeballed (background reads, formation contrast holds, damaged wall shows holes). **Export-level check:** temporary Linux preset → real exported binary → title crops show the painted valley, generated monsters, and a battlemented wall (preset removed after). Packaging note: /tmp is a 512 MB tmpfs and filled during staging — packages are now staged under builds/ (home disk), never /tmp.
- Packages: everwood-defense-M0-v0.7-{WINDOWS,MAC}-PLAYABLE.zip + -SOURCE-project.zip in builds/ (listings verified).


## M0 v0.6.1 (Nov 10, 2026) — SHIPPED, supersedes v0.6. THE ART ACTUALLY LOADS NOW.
The designer ran v0.6 in the morning: "it has the old art." He was right — v0.6's shipped builds silently fell back to the code-drawn sprites. Root cause, proven with a debug build writing to user://artdbg.txt inside a real exported binary: `_build_textures()` guarded each sprite load with `FileAccess.file_exists("res://sprites/<kind>.png")`, and **in an exported PCK, FileAccess cannot see imported resources by their source .png path** (only the .import remap exists) — the guard returned false for all 11 files while `ResourceLoader.exists()` returned true. In the editor the same code worked, so every project-side check passed. The v0.6 entry below claims the sprites were "confirmed inside the Windows exe's embedded pack" — true about presence, but presence was never the failing step; the loader guard was.
- **Fix:** guard swapped to `ResourceLoader.exists(pth)` with a comment naming the trap. Debug scaffolding fully removed (restored from the pre-debug backup, then the one fix applied).
- **Verification, this time at the level that failed:** a temporary Linux export preset (added, used, removed) produced a real exported binary; its title screen was captured under xvfb with ffmpeg x11grab BEFORE the fix (code art — bug reproduced end-to-end) and AFTER (generated bats/wolves/rats/archer + "M0 v0.6.1" — fixed). Logic tests still ALL PASSED. Windows/Mac exports share the same script + pack layout as the verified Linux binary.
- Packages: everwood-defense-M0-v0.6.1-{WINDOWS,MAC}-PLAYABLE.zip + -SOURCE-project.zip in builds/ (listings verified).
- **Standing lesson (also in AGENTS.md):** never guard a load() with FileAccess.file_exists on an imported resource path; and a ship claim needs an exported-binary check, not only project-side tests — project runs resolve res:// from loose files and will happily mask a pack-side failure.


## M0 v0.6 (Nov 10, 2026) — SHIPPED, supersedes v0.5. The full generated art set.
The designer approved the art direction at 12:07 AM ("Direction approved — bat redesign, bigger archer, then the full set").
- **Generation (media pipeline, no Runway credits):** chunky silhouette-first prompts throughout. Bat A (wings up) + Bat B (wings down) — the redesign worked: big ears/head, flat slate-blue, teal eyes, reads at 48px. Rat A (profile) + Rat B (mid-scurry, tail arched). Wolf B generated from the approved Wolf A as a reference image — same animal, opposite stride. Watcher: teal crystal ring + floating eye. All on clean white; no checkerboard failures this round.
- **Two honest derivations, not generations:** the generated Armour frame 2 came back as a DIFFERENT suit (open void chest, different proportions — alternating would morph), so armour frame B is frame A mirrored with a 2px bob, made in PIL. Cracked variants are the keyed armour canvases + PIL crack strokes (dark jagged polylines, code-art crack colour) — visible at zoom as a slash across helm/breastplate; at 1× the amber CRACKED floater still carries the read.
- **Keying:** art-tests/key_full.py — reuses key_test.py's key() (border flood-fill, edge feather, large-enclosed clearing — the Watcher's ring interior needed it). Sprites fitted to fixed canvases in sprites/: bat 48×32, wolf 57×33, rat 51×27, armour 36×36, watcher 51×24, archer 40×60.
- **Wiring:** main.gd `_build_textures()` now loads sprites/<kind>.png + <kind>_b.png when present (any missing kind keeps its code-drawn maps as fallback). Archer drawn centred in his 45px slot and bottom-anchored, so the taller 40×60 sprite plants its feet on the same ground line; the code texture would land identically.
- **Near-miss caught in verification:** the first v0.6 wiring had `var pth := "res://sprites/" + f` — GDScript can't infer a type from String + Variant, so main.gd failed to PARSE, and the screenshot pass quietly rendered stale art-test shots (the tiny 4.9 KB title.png and a gdscript load-error fragment in the chain log were the tells). Stale shots deleted, `pth` explicitly typed, textures verified in-engine (headless texcheck: all 7 kinds at generated-canvas sizes). Lesson recorded: after any script edit, confirm shot timestamps are fresh before eyeballing.
- Verification: 71/71 logic tests; audio check PASSED (unchanged); aid flow PASSED (unchanged); bot soak PASSED headless (420 / 480 pts) — the same soak under throttled xvfb scored 50–70 because the bot's alignment check is per-frame (Godot was starved that night; the game logic is delta-based and unaffected); fresh screenshot pass eyeballed: bats read, wolves excellent, rats soft but fine, Watcher ring-eye clearly new, wave-3 armours are the generated knights with cracked slashes on the two damaged ones, archer bigger and grounded.
- Packages: everwood-defense-M0-v0.6-{WINDOWS,MAC}-PLAYABLE.zip + -SOURCE-project.zip in builds/ (listings verified; sprites/armour.png + archer.png confirmed inside the Windows exe's embedded pack).


## Art test set (Nov 9–10, 2026) — DONE, approved by the designer Nov 10 (direction approved 12:07 AM; full set shipped as v0.6, above).
The designer picked "real art pass" as the next frontier just before midnight. Per his standing art protocol: small test set first, composited at game size in a real scene, his approval before a full set.
- Generated (media pipeline, no Runway credits): bat, wolf, archer in the Everwood crisp pixel style. **Bat #1 arrived on a fake checkerboard** (the known failure) — regenerated per protocol, but #2 came back chibi/cute; the developer salvaged #1 instead with a two-tone checker key (border tones sampled as bg candidates; the ink outline pens the fill). Keying: art-tests/key_test.py — border flood-fill, edge-only feather, PLUS a new step clearing LARGE enclosed near-white regions (the archer's bow+string loop trapped white; teeth/eye glints are small and survive).
- **In-scene verdicts (shots/arttest.png, art-tests/strip.png):** WOLF — excellent, reads perfectly in formation, the style anchor. ARCHER — lovely art, but the tall narrow design draws at 25×51 vs the code archer's 45×51 footprint, so he reads small; fix is a draw-scale bump (~1.3×), plus he carries a tiny anachronistic shoulder badge (invisible at game size). BAT — the weak one: at 48×24 the detailed art crushes to a blue smudge; needs a chunkier silhouette-first redesign ("readable at 48 px wide, oversized head/ears, minimal internal detail"). Code-drawn rats in the same shot read better than the detailed bat — the classic small-sprite lesson.
- Wiring: main.gd `_build_textures()` prefers art-tests/game/<kind>.png when present; art-tests/* added to both export exclude_filters, so v0.5 and any export stay pure code-art until an approved set moves into a real sprites/ folder.
- Next step is the designer's call: approve direction → bat redesign + archer scale fix + full set (rat, armour + cracked, watcher, second frames for monsters).


## M0 v0.5 (Nov 9, 2026) — SHIPPED, supersedes v0.4. The four-note march.
The designer's v0.4 verdict: "Looks good. Let's keep rolling." Last fork item. Balance checked first per his guardrail: 2,000. The developer recommended one pitch-shifted sample (~2 credits); **the designer chose four separately generated notes (~8 credits) for richer tone.**
- **Generation:** 4 × 2s Runway `sound-effects` generations (same soft wooden hand-drum prompt, only the pitch line differing: F2 / Eb2 / D2 / C2). Spend exactly 8 credits: **2,000 → 1,992**. Script kept at tools/gen_march.py; raws + task ids in audio/raw/ (tasks_march.txt).
- **The honest catch, measured:** FFT of the raws showed the model essentially played the same ~87 Hz note four times (85.7 / 91.4 / 88.6 / 88.6 Hz — only note 1 near target). Each note was therefore pitch-corrected with ffmpeg `asetrate` + `atempo` (tempo restored, decay character kept): +0.32 / −2.79 / −3.25 / −5.25 semitones. Post-correction fundamentals measured 88.6 / 80.0 / 71.4 / 65.7 Hz against targets 87.3 / 77.8 / 73.4 / 65.4 — within FFT resolution (~3 Hz at this window). So the delivered march is four genuinely separate generated timbres, tuned onto the descending line in mastering.
- **Mastering:** trimmed to 0.9s with a 0.3s fade tail, every note peaked at −18 dB (deliberately under the SFX band — it plays on every step). One earlier measurement scare (mono downmix read −27 dB) was channel phase in the analysis, not the files; per-channel peaks confirmed −18.
- **Wiring:** dedicated `march_player` on the Effects bus (Esc slider + sound toggle govern it); `_play_march()` fires inside the march-step block — one note per `march_step()`, cycling 1→2→3→4, cycle resets each wave. No loop file and no separate tempo code: the tempo IS `march_interval()` (1.0s → 0.06s), so the heartbeat accelerates as the formation thins, and at the fastest the 0.9s notes overlap-restart into the arcade's frantic rattle. Notes live in `march_notes`, NOT the `sfx` dict, so the v0.3 audio-check count (11) stayed meaningful.
- Verification: 71/71 logic tests (unchanged); audio check extended with 7 march checks (4 notes loaded non-null, player on Effects, steps 1/4/5 play notes 1/4/1) — all pass; aid flow 15/15 still; bot soak passed (170 pts); screenshot pass clean, title reads "M0 v0.5".
- Packages: everwood-defense-M0-v0.5-{WINDOWS,MAC}-PLAYABLE.zip + -SOURCE-project.zip in builds/ (listings verified; sfx_march resources confirmed packed in the exe).
- **The original five-decision queue is now fully built.** Open threads are the designer's calls only: bolt-pressure tuning (bot signal, never complained), an AI-art pass if he ever wants one, or calling M0 done.


## M0 v0.4 (Nov 9, 2026) — SHIPPED, supersedes v0.3. Companion aids (Decision 5 = YES).
The designer's v0.3 audio verdict: "good enough for now." Then "Let's keep going" → he picked "Build companion aids as v0.4" from the fork (aids / march music / close-5-as-no).
- **Aid-pick flow:** clearing a wave opens THE VALLEY HOLDS panel — pick ONE aid for the next wave (buttons or keys 1–5), or NO AID (0). One wave only; nothing carries or accumulates. The pick advances the wave (`_pick_aid` calls `next_wave()` then `set_aid()` — order matters, the formation reset clears old flags).
- **The five aids, as drafted in the concept:** Serra re-stacks up to 36 silhouette cells on the most-damaged boulder (bottom-up, centre-out = stable rebuild); Pell arms a spare archer — the next fall consumes the blessing, not a life (`lose_archer()` → "temp"/"life"/"dead"); Thal multiplies the march interval ×1.35 for the wave; Bram allows 2 arrows in flight for the wave's first 10 s (single `arrow` dict refactored to an `arrows` array; `_advance_arrow` returns still-flying); Edwin reveals the Watcher's score as text above it while it crosses, plus a call-out message at spawn.
- **RULE CHANGE (disclosed to the designer in the delivery message):** boulder damage now CARRIES between waves instead of resetting each wave — otherwise Serra's rebuild would be meaningless (a pick happens exactly when a reset would have wiped the damage). Rocks are now a run-long resource; Serra is the way back; a fresh run still starts whole. The v0.1 logic test asserting reset-on-next-wave was rewritten to assert persistence.
- HUD shows the active aid (`WAVE 3 · AID: THAL`) and Pell's spare (`ARCHERS 3 (+1)`). Title screen gained one line explaining aids + rock scars.
- Housekeeping: the macOS export preset still carried Singing Stones' bundle id (`com.craigger.singingstones`) and version 0.6.1 from the template — fixed to `com.craigger.everwooddefense` / 0.4. Godot user:// saves key off the project name, not the bundle id, so the Watch Ledger and settings are unaffected.
- Verification: **71/71 headless logic tests** (aid set: Serra find/restore/cap, Thal ×1.35 + flag clearing, Pell consume order through "dead", Bram/Edwin flags, set-after-next_wave survival, can_fire count/limit form); **audio check 11/11** unchanged; **new aid-flow scene check 15/15** (tests/aid_flow.tscn — panel opens on clear, Serra visibly restores 92→106 cells, Pell absorbs a real `_archer_hit`, Bram admits exactly 2 arrows then refuses, no-aid advances clean); bot soak passed (160 pts — lower than v0.3's run because the bot never dodges and the soak window ends mid-Wave-1); screenshot pass incl. new shots/aidpick.png (first panel pass overflowed the right edge — button text too long for the panel's min size; shortened the aid descriptions and widened the panel to 700 before shipping).
- Packages: everwood-defense-M0-v0.4-{WINDOWS,MAC}-PLAYABLE.zip + -SOURCE-project.zip in builds/. Win exe single embedded-PCK ~110 MB; one named top folder per zip (verified by listing).
- Still owed by design: music (the four-note march whose rate follows the formation) — the remaining fork item.


## M0 v0.3 (Nov 9, 2026) — SHIPPED, supersedes v0.2. Real audio.
The designer chose the audio route, approved the full set in one go. Balance checked first (2,047) per his guardrail.
- **11 Runway generations, 47 credits total (2,047 → 2,000):** arrow (1s), monster hit (1s), armour crack (1s), armour fall (2s), rock chip (1s), bolt spit (1s), archer down (2s), Watcher chime (2s), wave-clear (3s), game-over (3s), night ambience loop (30s, loop=true). Default `sound-effects` model = 1 credit/sec, so durations ARE the budget. UI click reused free from the crawler's approved 1.14 set.
- **Mastered soft, Crawler-1.14 style, and measured:** raw peaks ran 0.0 to −24 dB (arrow and crack were at ~0 dB — would have blasted); ffmpeg gain staging brought every file into a −9…−16 dB peak band, frequent sounds quietest (arrow −14.5, rock −13, bolt −13.7), ambience lifted to −16 peak so it's present at low slider.
- **Wiring:** runtime-created Effects + Ambience buses; Esc sliders now live (0 = −60 dB, 10 = unity, default Effects 6 / Ambience 4 as the designer settled on the crawler); sound toggle mutes both buses and stops ambience; settings persist in user://defense.cfg as before. Rock-erosion sound throttled to one per 0.18s. Ambience loops from title onward.
- Call sites: fire→arrow, bolt spawn→bolt, beast death→hit, Armour crack→crack, Armour death→fall, rock erode→rock, archer down→down, Watcher spawn/death→watcher, wave clear→waveclear, game over→gameover, menu open/close→click.
- Exports exclude audio/raw/* and tools/* (raw masters + generation scripts stay out of the game packages; they ARE in the source zip).
- Verification: 52/52 logic tests; new audio check 11/11 (buses exist, 11 streams non-null, ambience looping + playing on a fresh profile, slider mapping 0/6/10, toggle mutes + stops ambience); sim passed; screenshot pass clean.
- Build gotcha: piping the Godot import through `head` SIGPIPE-killed it mid-scan and left half the MP3s unimported ("No loader found") — re-ran the import un-piped, all 12 audio imports landed. Don't pipe long Godot passes into head.
- Still no music (the speeding four-note march is its own future design), no companion aids (the designer's decision 5 still open).


## M0 v0.2 (Nov 9, 2026) — SHIPPED, supersedes v0.1; the designer's verdict same night: "Works great!"
The designer, after his positive v0.1 verdict: "Let's keep going!" First post-M0 queue item, per his Nov 9 decision 4.
- **Animated Armours, Wave 3+:** the front row (row 5) becomes Armours on waves ≥3 — 2 HP each, first arrow shows a visible cracked sprite + "CRACKED" floater (no points), second fells it for **20 pts** (the developer's call: double the 10-pt rat it replaces; easy to retune). Wave 3 formation worth 1,100 (vs 990). Wave-3 arrival gets its own banner line: "the Armours have woken."
- Logic: per-monster `hp[]`, `kind_for(row)` / `score_for(row)` / `damage()` in logic.gd; waves 1–2 byte-identical rules to v0.1. Cracked Armour remains its column's front and keeps firing.
- Armour sprite: code-drawn steel suit, amber eye-slit (matches the Singing Stones Armour portrait), bronze crest/belt; first sprite pass read as a UFO bell in the screenshot check and was redrawn (dark arms, belt, leg split, bolder jagged crack) before shipping.
- Verification: **52/52 headless logic tests** (15 new Armour tests: wave gating via the real next_wave flow, crack/fell sequence, front-of-column hand-off, wave-3 total); screenshot pass incl. new shots/wave3.png (two cracked Armours visibly distinct); bot soak passed again (270 pts).
- Still silent (no audio), still no companion aids (the designer's decision 5 stays open), title/version signal now "M0 v0.2".
- Packages: everwood-defense-M0-v0.2-{WINDOWS,MAC}-PLAYABLE.zip + -SOURCE-project.zip in builds/.


## M0 v0.1 (Nov 9, 2026) — SHIPPED; the designer's first verdict same night: "Great job! I like it so far."
The designer's Space Invaders clone idea (same day), all five design decisions settled with him that evening:
rocks-only cover, unnamed watch archer, gloom bolts, Wave 1 pure classic, companions left open until after M0.
Concept: ~/workspace/ruins-of-everwood/EVERWOOD_DEFENSE_CONCEPT.md

- Godot 4.7.2, 2D, GL Compatibility. New project ~/workspace/everwood-defense-game/.
- Pure logic in scripts/logic.gd (headless-testable), rendering/input in scripts/main.gd (Node2D, code-generated pixel sprites from string maps — no AI art, no credits spent; sprite polish is a later art pass if the designer wants it).
- Rules as decided: 5×11 formation (Bats 30 / Wolves 20 / Rats 10 = 990 pts full), one arrow in flight, march interval 1.0s → ~0.06s as the formation thins (pow curve), edge reverse+drop from *living* columns, only the front monster of each column fires, 4 boulders eroded cell-by-cell by bolts AND arrows, monster reaching the defense line = game over, 3 archers + extra at 1,500 (once), waves restart lower/faster with fresh rocks.
- Gloom bolts in the original's three shapes by row: bat plunging (fast), wolf wavy, rat straight. Max concurrent bolts = min(2+wave, 5); spawn attempt every 0.35–0.95s (×0.9^wave).
- The Vaelith Watcher crosses the top every ~22–38s, mystery score from {50,100,150,200,300}; kill shows score + a rotating un-attributed log line.
- High scores: local top-10 "Watch Ledger" (user://defense_scores.json), seeded WCH 1500 / ELD 1000 / ARC 750 / SCO 500 / GAT 250; 3-initial entry on game over when qualifying.
- Esc GAME MENU mirroring Singing Stones/Crawler: Effects + Ambience sliders 0–10 (persisted; no audio exists yet to route), fullscreen checkbox (default ON), sound toggle, Save & Exit to Title, Exit to Desktop; settings in user://defense.cfg.
- SILENT BUILD: no synthesised audio, no generated audio (standing rule). Audio is owed: real Runway set only with the designer's credit approval.
- Verification: 37/37 headless logic tests (tests/test_defense.gd); screenshot pass (shots/title.png, shots/gameplay.png — formation, eroded boulder, bolts, Watcher all read correctly); bot soak (tests/sim.gd, 4× speed, 80 game-sec): bot scored 250, killed 14, lost 2 archers standing under fire without dodging — bolt pressure is the first tuning lever if the designer finds Wave 1 hot.
- Packages: everwood-defense-M0-v0.1-{WINDOWS,MAC}-PLAYABLE.zip + -SOURCE-project.zip in builds/. Win exe is a single embedded-PCK file (~109 MB); each zip has one clearly named top folder.
- NOT in M0 (by design): Animated Armours (Wave 3+, post-M0 step), companion aids (the designer left open), power-ups, story, touch, any audio.

## M0 v0.13 — review fixes (Nov 10, 2026)
The designer had Claude + ChatGPT review the project (full texts in
art-tests/review/), then said "Do the suggestions you agree with." The developer
endorsed two as cheap and high-value; both are in this build:
- **Russet wolf row** (Claude): the two wolf rows both score 20 but were
  visually identical. Row 2 now draws wolf_dark.png/wolf_dark_b.png —
  PIL-tinted russet variants (RGB x0.78/0.60/0.50) of the approved wolf
  art. Verified in a fresh gameplay capture and in an exported binary's
  title legend: pale pack above, russet pack below, unmistakable.
- **Art loader hardening** (ChatGPT): _build_textures tracks which kinds
  actually loaded PNGs; art_fallbacks lists any kind running on code-drawn
  maps, prints "ART OK" when clean and "ART FALLBACK ACTIVE" (printerr +
  push_warning) when not. tests/shot.gd prints SHOT ART FALLBACKS each run
  ([] today). A v0.6-style silent old-art export now fails loudly.
- Left as the designer's calls (endorsed as real, not as urgent): the main.gd
  split and Claude's difficulty levels.
- Test-suite root-cause fix: spell_flow's fizzle wait and pad_aid's shake
  wait used fixed frame counts against time-based processes; headless
  frames run faster than 60 fps, so both were marginal and flaked. Both
  are now condition-waits with generous budgets; suites green repeatedly.
  (Also: tests/shot.tscn must run under xvfb, NOT --headless — it awaits
  RenderingServer.frame_post_draw, which the headless dummy never emits.)

## M0 v0.14 — bosses begin: Greymaw (Nov 10, 2026)
The designer's design call: mini-bosses with a mind to a final end boss; on the
stage-shape question he picked **boss fights with a reduced formation as
escort**. The developer's defaults stood unvetoed: boss every 3rd wave, victory
ending at the final boss (v0.16), endless continues after.
- Framework: logic.is_boss_wave(n) = n % 3 == 0. Boss waves field a 3x11
  escort (rows 2-4: wolves, rats, armour front on wave 3+) starting at
  y=252; logic.clear_formation() scatters it. Wave-clear in main is
  guarded by boss.is_empty() — clearing the escort first does NOT end
  the wave while the boss lives (he enrages: +30% speed, faster bolts).
- Greymaw (all boss slots this build, tier-scaled): HP 8 + 3/tier,
  score 500 x tier, speed 66 + 10/tier. Prowls the y=118 band, spits
  two-bolt bursts, and LUNGES: 0.5s pale-flash telegraph, drops one row
  for ~0.45s (his bolts start closer), climbs back. Frost slows him,
  Starfall strikes him at 45% per bolt of sky, Gale leaves him (it moves
  the horde). Death: ring + double burst, shake 6, escort scatters in
  particle bursts, wave clears to the aid pick.
- Boss HP bar: name + ember bar at top centre, drawn in _draw.
- Art: generated Greymaw (charcoal alpha, russet mane — the dark wolf
  row's pack, by design), keyed by the standard pipeline, fitted 150x74
  on a 150x88 canvas (BOSS_SIZE 150x88; bumped up from 124x74 after the
  first at-size capture read small). ART OK in all runs.
- Title screen gained a boss line. Tests: logic +5 boss checks, new
  tests/boss_flow.tscn (spawn/HP/escort count, bolts, prowl, escort-first
  no-clear, 8 hits -> AID_PICK, score banked) PASSED; full suite green;
  exported-binary title verified (M0 v0.14).
- Next: v0.15 the Bat Matriarch (wave 6) + the Warden (wave 9); v0.16
  the Custodian (wave 12) + THE VALLEY HOLDS ending, endless after.

## M0 v0.14.1 — boss escort tuning (Nov 11, 2026)
The designer's playtest: on boss waves the escort "starts too low so it is much
harder." He was right — the escort origin (252) sat below even a wave-7
normal start (240) and exactly at Greymaw's lunge depth. Boss-wave
escort origin raised 252 -> 224 (gap under the prowl band kept; a lunging
boss now overlaps his own wolf row briefly, which reads as dropping into
the pack). Logic test updated to pin 224. Suite green.
Also Nov 11: three animated splash-screen examples generated for the designer
to choose from (art-tests/splash/ A valley / B cave / C the watch);
integration (loop before title, any key/click/pad -> title) waits on his
pick.

## M0 v0.14.2 — the Valley splash (Nov 11, 2026)
The designer picked splash **A — The Valley** of the three examples. Integration:
source MP4 (1280x720, 10s) centre-cropped to 4:3 and converted to
Theora (video/splash.ogv, 1024x768, 6.5 MB; generated audio stripped —
the game's own night ambience carries the sound). New State.SPLASH (5,
appended so no existing state numbers moved): the game boots into the
looping video inside the cabinet (SubViewport + CRT + bezel all apply),
game-drawn overlay ("EVERWOOD DEFENSE" / "THE VALLEY HOLDS ITS BREATH"
/ pulsing "press any key"), HUD hidden. ANY key (non-echo), click or pad
press leaves to the title and is consumed — it cannot also start the
game (shell_probe now asserts exactly that chain: boot 5 -> Enter 0 ->
Enter 1). start_game() hides the splash as a backstop. shot.gd snaps
"splash" before "title". Full suite green; exported binary verified
booting into the splash, bats mid-flight across the moon.
Boss roadmap unchanged: v0.15 Matriarch + Warden, v0.16 Custodian.

## M0 v0.15 — the Matriarch + the Warden (Nov 11, 2026)
The designer's pick from the roadmap. The boss framework is generalized by
kind: spawn tables (BOSS_KINDS/NAMES/BASE_HP/BASE_SCORE/SIZES/BANDS/
SPEEDS/PARTS) pick by cycle position — Greymaw holds wave 3, the
Matriarch takes 6, the Warden takes 9; waves 15/18/21 repeat them a
cycle stronger (+3 HP, x2 score per cycle). Wave 12 still fields
Greymaw until the Custodian lands in v0.16.
- THE MATRIARCH (12 HP, 750 pts, 176x84): sine-bobbing cruise across
  the sky, plunging bolts; every ~4 s she hangs screaming for 0.5 s
  (the archer's position is marked at the SCREAM) then dives at that
  spot at 430 px/s — connect with the watch line and the dive costs
  an archer. At 2/3 and 1/3 health she looses her BROOD: pairs of
  loose bats (30 pts each, shootable) that flap off into the dark.
- THE WARDEN (16 HP, 1,000 pts, 124x124): slow wall-to-wall march;
  shield cycle — ~2.2 s raised (teal ring drawn; arrows spark off as
  BLOCKED, no wound, Starfall included), ~4-5 s lowered, when he
  fires three-bolt spreads. Crack stages at 2/3 and 1/3 swap in the
  PIL-cracked sprite with a CRACKED call-out. His sprite wears the
  glowing teal gem in its chest — worn, not explained.
- Sprites generated via the media pipeline and keyed (matriarch wing
  holes read as tears); Matriarch frame B is a PIL vertical squash
  for the wing flap, flipped on anim_t in the draw.
- Bug fixed from v0.14: start_game()/_show_title() never cleared the
  boss dict — dying on a boss wave and restarting would have haunted
  wave 1 with the old boss. Both now clear boss + brood.
- Debug: debug_setup_boss(wave) parametrized; shot.gd snaps boss6
  and boss9 (shield forced up). boss_flow extended to 26 checks
  (spawn kinds/HP, dive phases, brood thresholds, shield block,
  crack stage, all three deaths -> aid pick). Full suite green:
  logic, boss_flow, audio, aid, spell, pad_aid, shell_probe, sim,
  shot (ART FALLBACKS: []). Export-verified: fresh-profile binary
  boots into the cabinet splash; title reads M0 v0.15.
- Packaging catch: the macOS export's loose builds/macos/*.app
  folder is NOT refreshed by export — the real product is the
  distribution zip beside it. The first v0.15 Mac zip held a stale
  Nov 10 app; caught on the Info.plist version (0.12) and rebuilt
  from the distribution zip (plist 0.15, PCK 19.7 MB). See AGENTS.md.

## M0 v0.16 — armor, the screech, and the dragon's gold (Nov 12, 2026)
The designer's playtest verdict on v0.15 (bosses too thin) plus three ideas of
his, designed by the developer and green-lit as a package; the Custodian slides
to v0.17, where he'll wear armor too.
- BOSS ARMOR: every boss spawns with an armor pool (Greymaw 5,
  Matriarch 6, Warden 8; +2 per cycle) over bumped HP (10/14/18).
  Arrows chew plates first (steel sparks, crack sound, no wound);
  ARMOR BROKEN call-out at zero. Warden's raised shield still trumps
  armor (blocks before it). The boss bar is one bar, two metals:
  gold-to-red health with a steel segment ahead of it + ARMOR n label.
  Brood/crack thresholds key on wounds, not armor chips.
- THE SCREECH: every 7-12 s (while row-0 bats live) a formation bat
  breaks ranks and dives to screech height over the archer's marked
  position, then blasts a visible cone (0.45 s). Inside the cone at
  the blast: STUNNED 1.2 s — no movement, no loosing, stars circling.
  Its cell is empty sky meanwhile (drawn, collided, targetable only
  as the swooper; monster fire and Starfall skip the cell); shooting
  it mid-swoop pays the usual 30 + drop chance; it climbs home after.
- THE DRAGON replaces the Watcher outright: same cadence/route,
  generated gold-dragon sprite (coins stuck to its tail), one arrow
  brings it down for 25-75 GOLD — a new currency in logic.gd, shown
  in the HUD ("HI n · GOLD n"), no score. Edwin's aid now calls the
  dragon's gold at spawn and labels it overhead as it crosses.
- THE PACK TRAIN: the aid panel is now two columns — the companions'
  free aid (left) and a shop (right): TIMBER 50g (every stockade
  rebuilt whole), QUIVER 60g (two arrows all wave), STARFIRE 45g (a
  stored Starfall), BLESSING 120g (+1 real archer). Each once per
  intermission; buying never closes the stall. Keys 1-6 aid, 7-0 buy
  (NO AID moved from 0 to 6); pad D-pad walks all ten buttons and A
  confirms either kind. A note line under the title shows the
  focused/hovered item's description.
- Tests: boss_flow rebalanced for armor/HP (Greymaw 15 hits,
  Matriarch 20, Warden 26, shield-blocks-armor check); new v16_flow
  (18 checks: dragon gold/no-score, cone stun in/out, stunned can't
  fire, shop refusals/once-per-visit/till/timber). Full suite green;
  shot adds the screech capture. Export-verified; Mac packaged from
  the distribution zip (plist 0.16).

## M0 v0.16.1 — the beam descends (Nov 13, 2026)
The designer's tweak on the screech: "have the bat stun beam move down more
slowly so it doesn't happen all at once. Sort of like in Galaga when
the enemy ship tries to capture your fighter." The instant cone is
gone. The swooping bat now hovers and pours a beam that grows
downward at 230 px/s (just over a second to cross to the archer),
widening as it descends, with a slight wobble, inner streaks and a
bright leading rim. The stun is tested as the beam ARRIVES: caught
standing under it when its edge reaches you = STUNNED 1.2 s as
before; step out during the descent and it washes past empty ground.
A catch ends the beam early (0.3 s); a miss lingers 0.25 s at full
reach, then the bat climbs home. v16_flow gained the mid-descent
checks (a young beam stuns nobody); full suite green; export
verified; Mac plist 0.16.1.

## M0 v0.17 — difficulty levels (Nov 16, 2026)
The designer picked Claude's shelved suggestion off the roadmap: Easy /
Normal / Arcade, ahead of the Custodian (now v0.18). Title screen
gains a difficulty row (buttons + keys 1-3), persisted in
defense.cfg; NORMAL is the game exactly as it always played. One
table in logic.gd (DIFFICULTIES) turns existing knobs only: march
interval x1.3 / x1.0 / x0.8, starting archers 4/3/3, formation start
one row higher / same / one row lower (boss escorts keep their
tuned 224 on every level), boss armor+HP x0.75 / x1.0 / x1.25
(Greymaw 4+8 / 5+10 / 6+13), bolt interval x1.35 / x1.0 / x0.75 with
caps 3/5/6, screech cadence 12-18s / 7-12s / 5-9s. Aids, shop
prices, dragon gold and spell drops are identical across levels;
one shared Watch Ledger, and the HUD and game-over screen name the
difficulty. New tests/diff_flow (13 checks) pins the numbers; full
suite green; export verified; Mac plist 0.17.

Also fixed, found along the way: the title panel had been silently
ballooning since the v0.16 legend text grew — the first layout pass
measures a wrapped label at full text width and the panel inherits
the inflated size (560 -> 928 wide), and labels whose text is set
after build measured against zero width and exploded the height.
Fixes: the two dynamic labels (difficulty note, ledger) no longer
autowrap, panels remember their built size ("want_size" meta) and
_centre_panel re-asserts it, and _show_title re-centres deferred
once layout settles. The title is a tidy centred box again.

## M0 v0.18 — the Custodian + THE VALLEY HOLDS (Nov 19, 2026)
The last piece of the original design, green-lit with the designer's "I
want him." Wave 12 (and every 12th wave) now fields THE CUSTODIAN:
the Vaelith construct that sets the valley's glowing gems — a
generated stone-and-iron giant (160x176) with a breathing teal chest
gem, 24 HP behind 10 armor, worth 2,500. Three phases turning at
2/3 and 1/3 strength, each turn flaring a 1 s WARDING invulnerability
with the phase name announced: THE SETTING (chest bolts + gem
lances — a ring gathers on the ground line for 0.75 s, then the sky
strikes that column), THE TENDING (adds gem motes: slow homing orbs,
50 pts, that burst on the archer), THE UNMAKING (double bolts,
paired lances, faster, and his sprite cracks). Difficulty scaling
applies like every boss; his own 12-wave cycle returns him sterner
(wave 24: 30 HP / 13 armor / 5,000). Felling him at wave 12 opens
THE VALLEY HOLDS — victory panel, the gems pointedly unexplained —
then HOLD THE ENDLESS WATCH (the ordinary intermission into wave 13)
or STAND DOWN (the ledger initials flow under a victory title).
Endless Custodians just die like bosses. boss_flow grew a full
Custodian section (spawn stats, armor order, phase turns, warding,
motes, lance strike, victory state, endless handoff, wave-24
return); new shots boss12 + victory; full suite green; export
verified; Mac plist 0.18. The roadmap is now complete.

## v1.0 — the store pass (Nov 19, 2026)

Launch plan P1, on the designer's go (plan: LAUNCH_PLAN.md; D1 itch-only and
D2 pay-what-you-want $0/$3 already decided). The "M0" internal identity
is retired: VERSION is "v1.0" on the title, in the export presets
(Windows file/product version, macOS short version — plist verified
1.0). New: a HOW TO PLAY panel on the title (button or H) covering the
watch, the march, the stockade, spells, aids + pack train, the dragon,
and the bosses, with the title's keys swallowed while it is open.
Rebindable controls: move left/right, loose, cast — click a binding in
How to Play and press the new key (Esc cancels); persisted in
defense.cfg under "keys"; A/D and E remain permanent alternates; the
title footer renders from the live bindings. Accessibility: "Screen
shake" and "Flash effects" toggles in the Esc menu, persisted — every
shake request routes through _shake_it(), _flash() is gated, and the
Custodian's lance columns draw at 30% alpha with flash off. New test
tests/store_flow.gd (19 checks); shot.gd gained a "howto" snap; full
suite green (logic, boss, v16, diff, store, audio, aid, spell,
pad_aid, shell_probe, sim); exported binary verified booting into the
cabinet splash from a fresh profile. Packaging note: this export
refreshed the macOS .app folder (plist 1.0) but left the distribution
zip beside it stale at 0.18 — the Mac package was built from the
plist-verified folder. The AGENTS.md lesson stands in spirit: trust
neither artifact, verify the plist.

## v1.1 — the score (Nov 19, 2026)

Launch plan P2. "Night Watch": a dark orchestral bed (low strings,
sparse piano, distant horn) generated via Runway eleven-music-v2.5 —
The designer's pick of three 90-second candidates (90 credits total; balance
1,992 -> 1,902), the runners-up ("Valley Mist", "Deep Places") kept in
audio/music-candidates/. All three measured as true beds (RMS steady
within ~0.6 dB end to end). Mastering: 5 s tail-into-head crossfade
makes a seamless 85 s loop (audio/music_night_watch.mp3), leveled to
RMS -25 dB so the march stays the heartbeat. Mastering lesson: ffmpeg's
alimiter auto level compensation silently added ~+10 dB of makeup gain
and defeated both the volume cut and its own ceiling — dropped; peaks
sit -10.9 to -14.1 dB without it. Wiring: a dedicated music_player on
the Ambience bus (the Ambience slider governs wind + score together),
loop on, playing from boot through title and game, stopping with the
sound toggle like the ambience. audio_check grew music assertions
(stream loaded/looping, bus, playing, stops with sound off); full
suite green; Mac plist verified 1.1.

## P3 — the testing sweep (Nov 19, 2026; no version change)

Resolution/aspect matrix on the exported v1.1 binary (shots/matrix/):
1920x1080 and 2560x1440 scale and letterbox perfectly; 1920x800
ultrawide pillarboxes with the full cabinet intact. At 3840x2160 and
1280x720 the VM's bare X display never resized the OS window (it
stayed 1280x960 — overflowing the small screen, sitting centred on
the big one); whenever the window does take the display size, the
rendering is correct at every aspect, and stretch is "keep" — flagged
for the designer's real-hardware checklist rather than chased as a game bug.
New tests/soak.tscn (xvfb, like sim): phase 1 endurance — six fresh
bot runs totalling 240 game-seconds, aggregate 1,870 pts, no invalid
states (the bot never dodges, so it dies on wave 1 inside a minute;
that's a bot limit, noted, not a balance verdict — the designer's own
playtests have never flagged wave 1). Phase 2 campaign walk — all 12
waves through their real transitions, all four bosses in sequence,
the Custodian's fall opening THE VALLEY HOLDS, the endless handoff,
wave 13, and a forced game over: 30/30 structural checks. Full suite
green. WINDOWS_CHECKLIST.md written for the designer's hardware pass.

## v1.1.1 — D-pad menus (Nov 19, 2026)

The designer's P3 checklist ask: "You should be able to pick menu items
with the controller d pad." The aid panel already had it; the title,
How to Play, the Esc menu and the game-over panel did not — no panel
held GUI focus, so the D-pad had nothing to walk. Fix, on Godot's
native focus system: panels grab a focus home when they open (title
-> START THE WATCH, HowTo -> BACK, menu -> the Effects slider,
game over -> STAND AGAIN once initials are carved, victory already
did), the D-pad bindings on ui_up/down/left/right are now bound
explicitly at startup beside the v0.11 ui_accept binding, and focus
is released when a panel closes so a hidden menu control can never
eat a confirm press during play. _input's own confirm shortcuts
(title Enter/Space/A, game-over Enter/A, victory Enter) now defer to
a focused button — A on HOW TO PLAY opens the panel instead of
starting the game. Sliders answer D-pad Left/Right while focused.
New tests/pad_menu.tscn drives the whole thing through the shell:
19/19. Verification lesson, hard-won: BaseButton fires on RELEASE —
a press-only synthetic probe reads as a button that never activates;
shell_probe and pad_menu now send press+release like real hardware.
Full suite + soak green; Mac plist verified 1.1.1.

## v1.1.2 — HUD wave label fix (Nov 19, 2026)

Found by P4's store screenshots, which are staged through the shell
(the true player view) instead of the bare dev scene: the wave
label's one-line string ("WAVE 12 · NORMAL · AID: EDWIN   ARCHERS 3
(+1)" = 523px at font 22) had outgrown its 276px rect — right-aligned
overflow spilled past the 1024-wide view and clipped "ARCHERS" for
players. The bare-scene shots never caught it because the dev window
is 1280 wide. Fix: the label is two lines now ("WAVE 12 · NORMAL" /
"ARCHERS 3 (+1) · AID: EDWIN") in a 340x64 rect at the top right.
store_flow asserts both longest lines fit the rect. Full suite
green; Mac plist verified 1.1.2.

## P4 — store kit (Nov 19, 2026)

Everything in store/, drafted for the designer's approval, nothing uploaded.
- Screenshots (store/shots/, tests/store_shots.gd): six, staged
  through the SHELL so the framing is the true player view — the
  bare dev scene lays the HUD out to its 1280-wide window and crops
  wrong. That discipline caught a real bug (see v1.1.2): the wave
  label's ARCHERS text had been clipping off the right edge of the
  real 1024 view, invisible in every dev shot since v0.17.
- Covers (store/make_covers.py): B, a landscape reframe of generated
  Custodian key art (media pipeline, no Runway credits); B2, the
  same art as a portrait poster; A, composed from the game's own
  sprites over the splash painting. The designer picks.
- Trailer (store/trailer.mp4, 46s): tests/trailer.gd plays a staged
  session (splash, title, wave 1 + dragon, aid panel, Greymaw,
  screech, Custodian, victory) rendered with Godot's --write-movie
  at --fixed-fps 30 — deterministic frames AND the game's real
  audio mix. (An x11grab take ran at ~0.3x speed under this VM's
  CPU and was discarded; the debug helpers' "boss debug" bar text
  had to be cleared in the driver before the final render.)
  Gameplay first, per the Chalice lesson; Night Watch is the game's
  own score, already in the mix; end card carries the PWYW line.
- Page copy (store/page-copy.md): description, features, controls,
  run notes for the unsigned builds, PWYW wording, 8 tags, and the
  D5 disclosure line as a draft for P5.

## P5 — admin & terms (Nov 19, 2026)

Runway Terms of Use (Oct 23, 2026) s.4.4 verified firsthand and
quoted into LAUNCH_PLAN.md: no ownership claim, commercial use of
outputs unrestricted (subject to compliance) — the game's SFX,
march notes, ambience and Night Watch score are clear to sell.
itch's quality guidelines verified the same day: tag generative-AI
use via the AI Disclosure section on the edit page; P6 sets it and
carries the D5 line in the description. Payout/tax already live
from Chalice. Support-address recommendation (Muse mailbox) and
the D5 wording pick both rest with the designer at page time.

## P6 — LAUNCHED (Nov 19, 2026)

Everwood Defense is PUBLIC on itch.io:
https://finglar.itch.io/everwood-defense — published Nov 19,
9:09 PM ET on the designer's word, after he uploaded both v1.1.2 zips
himself (automated uploader failed on both, same as Chalice) and
the publish check ticked the Mac file's missing macOS flag.
Live page verified: both downloads, PWYW $0/$3, trailer embedded
(YouTube unlisted, FZq6p8C0sXk), six screenshots, AI disclosure
(Graphics + Sounds + short statement), Cover A as the link image.
The launch plan (D1–D5, P1–P6) is complete.
