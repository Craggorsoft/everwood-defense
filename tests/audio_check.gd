extends Node

## Dev tool: verify the v0.3 audio wiring under Xvfb.
##   xvfb-run godot --path . res://tests/audio_check.tscn
## Checks: buses exist, all streams loaded, slider volume mapping, sound toggle mutes buses + stops ambience.

var failures := 0

func check(cond: bool, name: String) -> void:
	if cond:
		print("PASS: ", name)
	else:
		failures += 1
		printerr("FAIL: ", name)

func _ready() -> void:
	_run()

func _run() -> void:
	var packed: PackedScene = load("res://scenes/game.tscn")
	var m = packed.instantiate()
	add_child(m)
	for i in 10:
		await get_tree().process_frame
	check(AudioServer.get_bus_index("Effects") >= 0, "Effects bus exists")
	check(AudioServer.get_bus_index("Ambience") >= 0, "Ambience bus exists")
	check(m.sfx.size() == 31, "31 effect streams loaded (got %d)" % m.sfx.size())
	var all_ok := true
	for k in m.sfx.keys():
		if m.sfx[k] == null:
			all_ok = false
	check(all_ok, "no null streams")
	check(m.amb_player.stream != null and m.amb_player.stream.loop, "ambience stream loaded and looping")
	check(m.amb_player.playing, "ambience playing on fresh profile (sound default on)")
	# Music: the current score rides the Ambience bus beside the ambience bed
	check(m.music_player != null and m.music_player.stream != null and m.music_player.stream.loop, "music stream loaded and looping")
	check(m.music_player.bus == "Ambience", "music player rides the Ambience bus")
	check(m.music_player.playing, "music playing on fresh profile (sound default on)")
	# Music director (v2.0): one score per game state, crossfaded between two players
	check(m.music_tracks.size() == 8, "8 music tracks loaded (got %d)" % m.music_tracks.size())
	check(m.music_players.size() == 2, "two music players for crossfades")
	for k in ["title", "predawn", "boss", "camp", "endless"]:
		check(m.music_tracks.has(k) and m.music_tracks[k].loop, "%s track loops" % k)
	for k in ["victory", "gameover"]:
		check(m.music_tracks.has(k) and not m.music_tracks[k].loop, "%s track plays once" % k)
	var saved_state: int = m.state
	m.state = m.State.WAVE_CLEAR
	m._update_music()
	check(m.music_key == "camp" and m.music_player.stream == m.music_tracks["camp"], "wave clear crossfades to the camp track")
	check(m.music_player.playing, "camp track playing")
	m.state = m.State.GAME_OVER
	m._update_music()
	check(m.music_key == "gameover" and m.music_player.stream == m.music_tracks["gameover"], "game over plays the game-over sting")
	m.state = m.State.VICTORY
	check(m._music_key_for_state() == "victory", "victory picks the dawn track")
	m.state = saved_state
	m._update_music()
	check(m.music_player.stream.loop, "back on a looping track after returning to the menu")
	var fx_db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Effects"))
	check(absf(fx_db - linear_to_db(0.6)) < 0.6, "Effects bus at slider 6 default (%.1f dB)" % fx_db)
	m.settings["sound"] = false
	m._apply_audio_settings()
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects")), "sound off mutes Effects bus")
	check(not m.amb_player.playing, "sound off stops ambience")
	check(not m.music_player.playing, "sound off stops the music")
	m.settings["sound"] = true
	m.settings["effects"] = 0
	m._apply_audio_settings()
	check(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Effects")) <= -59.0, "slider 0 is effectively silent")
	m.settings["effects"] = 10
	m._apply_audio_settings()
	check(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Effects"))) < 0.6, "slider 10 is unity gain")
	# March (v0.5): four notes loaded, dedicated player on Effects, cycle advances
	check(m.march_notes.size() == 4, "4 march notes loaded (got %d)" % m.march_notes.size())
	var notes_ok := true
	for n in m.march_notes:
		if n == null:
			notes_ok = false
	check(notes_ok, "no null march notes")
	check(m.march_player.bus == "Effects", "march player rides the Effects bus")
	m.march_i = 0
	m._play_march()
	check(m.march_i == 1 and m.march_player.stream == m.march_notes[0], "first step plays note 1")
	m._play_march()
	m._play_march()
	m._play_march()
	check(m.march_player.stream == m.march_notes[3], "fourth step plays note 4")
	m._play_march()
	check(m.march_player.stream == m.march_notes[0], "fifth step cycles back to note 1")
	print("AUDIO CHECK ", "PASSED" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
