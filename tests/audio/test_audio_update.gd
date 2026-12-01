extends SceneTree

const AUDIO := "res://assets/cavepave/audio_update/"
var failed := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	check_imports()
	await check_menu_and_world()
	await check_footsteps()
	await check_combat()
	# Let the renderer/audio server release the last queued fixture's resources.
	await create_timer(0.1, true, false, true).timeout
	if not failed:
		print("PASS: All 24 audio imports, distinct title/pause music, biome music/ambience/footsteps, speaker blips, real combat impact timing, music-only mute, pause/resume and bounded cleanup.")
	quit(1 if failed else 0)

func check_imports() -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(AUDIO + "manifest.json"))
	expect(manifest.files.size() == 24, "All 24 handoff files are represented")
	for entry: Dictionary in manifest.files:
		var stream := load("res://" + entry.asset) as AudioStream
		expect(stream != null and absf(stream.get_length() - entry.duration_seconds) < 0.1, entry.source + " imports at its authored duration")
		if stream is AudioStreamWAV:
			expect(stream.loop_mode == AudioStreamWAV.LOOP_DISABLED, entry.source + " is a non-looping one-shot")

func check_menu_and_world() -> void:
	var screen = load("res://scenes/ui/main_screen.tscn").instantiate()
	root.add_child(screen)
	await frames(2)
	var menu_music: AudioStreamPlayer = screen.get_node("Music")
	expect(menu_music.playing and menu_music.stream.loop and menu_music.stream.resource_path.is_empty(), "Title plays a private looping copy")
	var title_stream: AudioStream = menu_music.stream
	# Authored resources retain identity even though runtime copies have no path.
	var authored = load("res://scenes/ui/main_screen.tscn").instantiate()
	expect(authored.get_node("Music").stream.resource_path == AUDIO + "music/titlescreen.ogg", "Title scene uses the new title track")
	authored.free()
	var play = screen.find_child("PlayButton", true, false)
	expect(play.sound.resource_path == AUDIO + "ui/ui_button1.wav" and play.focus_sound.resource_path == AUDIO + "ui/ui_button2.wav", "Menu activation and focus use the two new UI sounds")
	expect(screen.play_game(), "START opens the production game")
	var game = screen.get_node("Game").get_child(0)
	var music: AudioStreamPlayer = game.get_node("Music")
	var ambience: AudioStreamPlayer = game.get_node("Ambience")
	var dialogue = game.get_node("UI/DialogueDock/DialogueBox")
	var blip: AudioStreamPlayer = dialogue.get_node("DialogueBlip")
	expect(not menu_music.playing and music.playing and music.stream.loop, "START hands off to one looping world track")
	expect(game.get_demo_state().music.track == AUDIO + "music/cave.ogg", "Boat keeps the updated shoreline/cave track")
	dialogue.set_process(false)
	dialogue._process(0.1)
	expect(blip.playing and blip.stream.resource_path == AUDIO + "ui/ui_kerblip.wav", "Opening Ker dialogue blips while revealing text")
	dialogue._process(0.03)
	expect(blip.max_polyphony == 1 and blip.volume_db < 10.0 and dialogue._blip_remaining < dialogue.blip_interval, "Rapid glyphs do not restart or stack a new blip each frame")
	expect(screen.open_menu() and menu_music.playing and music.stream_paused and blip.stream_paused, "Menu pauses world music and the current blip")
	expect(menu_music.stream != title_stream and menu_music.stream.loop and screen.in_game_menu_music.resource_path == AUDIO + "music/mainmenu.ogg", "In-game menu uses its own looping track, not the title copy")
	var text: String = dialogue.get_current_text()
	await frames(12)
	expect(dialogue.get_current_text() == text, "No typewriter progress or new blips while the menu is open")
	screen.set_music_muted(true)
	expect(music.volume_db <= -80.0 and ambience.volume_db <= -80.0 and menu_music.volume_db <= -80.0 and blip.volume_db > -80.0, "Music mute covers music/ambience, not dialogue/SFX")
	expect(screen.resume_game() and not menu_music.playing and not blip.stream_paused, "Resume restores the same audio owners without menu music overlap")
	screen.set_music_muted(false)
	for speaker in ["Scar", "Raze", "Arthur", "Haze", "Thrantis", "Field notes"]:
		var line := DialogueLine.new()
		line.speaker = speaker
		line.text = "Testing speaker voice"
		var lines: Array[DialogueLine] = [line]
		dialogue.open(lines)
		dialogue.set_process(false)
		dialogue._process(0.1)
		var filename: String = {"Scar": "ui_scarblip.wav", "Raze": "ui_razeblip.wav"}.get(speaker, "ui_textbilp.wav")
		expect(blip.playing and blip.stream.resource_path == AUDIO + "ui/" + filename, speaker + " selects the supplied voice or generic fallback")
		dialogue.advance()
		expect(not blip.playing, "Skip-to-full-text stops, rather than queues, blips")
		dialogue._process(0.3)
		expect(not blip.playing, "Fully revealed text stays quiet")
		dialogue.advance()
		expect(not dialogue.is_active() and not blip.playing, "Closing dialogue stops the voice")
	var empty_lines: Array[DialogueLine] = []
	dialogue.open(empty_lines)
	expect(not dialogue.is_active() and not dialogue.is_processing() and not blip.playing, "An empty dialogue request cannot leave a typewriter voice running")
	# Restore normal production state after exercising the public dialogue box.
	finish_dialogue(game)
	var world = game.get_node("Exploration")
	var previous_path := ""
	var previous_stream: AudioStream
	for zone in [&"village", &"forest", &"wheatmaze", &"wheatfield", &"cavern", &"depths", &"cave"]:
		var room = world.get_node(str(zone).capitalize() if zone not in [&"wheatmaze", &"wheatfield"] else ("WheatMaze" if zone == &"wheatmaze" else "WheatField"))
		game._set_zone(zone, room.get_node("Arrival").global_position)
		var expected_music := "firstbiome.ogg" if room.biome == &"forest" else "cave.ogg"
		expect(game.get_demo_state().music.track == AUDIO + "music/" + expected_music and music.stream.loop, "Updated looping music in " + str(zone))
		if previous_path == game.get_demo_state().music.track:
			expect(music.stream == previous_stream, "Walking across rooms with the same music does not restart the track")
		previous_path = game.get_demo_state().music.track
		previous_stream = music.stream
		expect(ambience.playing == (room.ambience != null), "No stale outdoor ambience in " + str(zone))
		if room.ambience != null:
			expect(room.ambience.resource_path == AUDIO + "ambient/ambient_forest.ogg" and ambience.stream.loop, "New forest ambience loops")
	game._set_zone(&"wheatmaze", world.get_node("WheatMaze/Scar").global_position + Vector2(0, 100))
	expect(game.interact(), "Approaching authored Scar opens the encounter")
	finish_dialogue(game)
	expect(game.get_demo_state().mode == &"battle" and game.get_demo_state().music.track == AUDIO + "music/scar.ogg", "Actual Scar encounter uses Scar's new theme")
	expect(ambience.stream_paused, "Outdoor ambience is silent in combat")
	screen.open_menu()
	screen.resume_game()
	expect(ambience.stream_paused and not music.stream_paused and not menu_music.playing, "Resuming combat does not accidentally unpause outdoor ambience")
	expect(game.return_from_battle(), "Return ends combat")
	finish_dialogue(game)
	expect(game.get_demo_state().music.track == AUDIO + "music/firstbiome.ogg" and not ambience.stream_paused, "Return restores room music and ambience")
	var battle = game.get_node("UI/Battle")
	expect(battle.encounter_music(&"haze").resource_path == AUDIO + "music/raze.ogg", "Other encounters retain the existing Raze-theme fallback with updated audio")
	screen.queue_free()
	await process_frame

func check_footsteps() -> void:
	var arthur = load("res://scenes/characters/arthur.tscn").instantiate()
	root.add_child(arthur)
	arthur.set_physics_process(false)
	var player: AudioStreamPlayer = arthur.get_node("Footsteps")
	for biome in [&"forest", &"shore", &"cave", &"unknown"]:
		arthur.set_footstep_biome(biome)
		var filename: String = {&"forest": "grassfootstep", &"shore": "sandfootstep", &"cave": "cavefootstep"}.get(biome, "footstep")
		expect(player.stream.resource_path == AUDIO + "sfx/sfx_" + filename + ".wav", "Surface-specific footstep for " + str(biome))
	var count := [0]
	arthur.footstep.connect(func(): count[0] += 1)
	arthur.set_physics_process(true)
	Input.action_press(&"move_right")
	await frames(30)
	Input.action_release(&"move_right")
	await frames(8)
	expect(count[0] > 0 and player.playing, "Actual grounded displacement plays the new footstep")
	var stopped: int = count[0]
	await frames(30)
	expect(count[0] == stopped, "Stationary input never generates footsteps")
	arthur.start_jump()
	Input.action_press(&"move_right")
	await frames(8)
	Input.action_release(&"move_right")
	expect(count[0] == stopped, "No footsteps while airborne")
	arthur.queue_free()
	await process_frame

func check_combat() -> void:
	var arena = load("res://scenes/combat/arena.tscn").instantiate()
	arena.patterns.clear()
	root.add_child(arena)
	expect(arena.start(), "Audio fixture starts with unchanged valid combat rules")
	arena.set_physics_process(false)
	var audio = arena.get_node("Audio")
	var fields = arena.get_node("Fields")
	var occupants: Array[Dictionary] = []
	var player = arena.get_node("Fighters/Arthur")
	var enemy = arena.get_node("Fighters/Scar")
	var paths := {"Weapon": "sfx/sfx_gunshot.wav", "Damage": "sfx/sfx_damagesound.wav", "Hit": "sfx/sfx_hitsound.wav", "Sword": "sfx/sfx_sword.wav", "Explosion": "sfx/sfx_explode.wav", "Collapse": "sfx/sfx_fallingblocks.wav", "Cast": "ui/ui_button2.wav"}
	for key in paths:
		expect(audio.get_node(key).stream.resource_path == AUDIO + paths[key], "Combat routes the updated " + key)
	var slash := SpellCard.new()
	slash.effect = SpellCard.Effect.SLASH
	slash.windup_seconds = 0.25
	arena._cast_spell(slash, 1)
	expect(not audio.get_node("Sword").playing, "A sword windup does not play its impact early")
	fields.advance(0.3, occupants)
	expect(audio.get_node("Sword").playing, "Sword sounds when its actual hit region resolves")
	audio.reset()
	var blast := SpellCard.new()
	blast.effect = SpellCard.Effect.BLAST
	blast.windup_seconds = 0.25
	arena._cast_spell(blast, 1)
	expect(not audio.get_node("Explosion").playing and audio.get_node("Cast").playing, "Delayed blast has a cast cue, not an early explosion")
	fields.advance(0.3, occupants)
	expect(audio.get_node("Explosion").playing, "Delayed blast sounds at detonation")
	audio.reset()
	fields.clear()
	var trap := SpellCard.new()
	trap.effect = SpellCard.Effect.TRAP
	trap.windup_seconds = 0.0
	arena._cast_spell(trap, 1)
	fields.advance(0.1, occupants)
	expect(not audio.get_node("Explosion").playing, "An empty armed trap stays quiet")
	var cell: Vector2i = fields.snapshot()[0].cells[0]
	occupants.append({"team": 1, "cell": cell})
	fields.advance(0.1, occupants)
	expect(audio.get_node("Explosion").playing, "A trap sounds only when an opponent triggers it")
	audio.reset()
	arena._damage(enemy, 1)
	expect(audio.get_node("Hit").playing and not audio.get_node("Damage").playing, "Actual enemy damage uses hit sound")
	arena._damage(player, 1)
	expect(audio.get_node("Damage").playing, "Actual Arthur damage uses damage sound")
	audio.reset()
	arena._damage(player, 1)
	expect(not audio.get_node("Damage").playing, "Invulnerable rejected hits do not sound")
	var pattern := AttackPattern.new()
	pattern.damage = 1
	arena._fire_pattern({"spawn_bombs": [Vector2i(5, 0)], "cells": [Vector2i(5, 0)]}, pattern)
	var bomb = arena.get_node("Bombs").get_child(0)
	arena._damage(bomb, bomb.hp)
	expect(audio.get_node("Explosion").playing, "A destroyed bomb sounds on its real explosion")
	audio.reset()
	arena._leave_tile(Vector2i(0, 0))
	expect(not audio.get_node("Collapse").playing, "Intact ground does not make collapsing-block sounds")
	arena._cracked.append(Vector2i(0, 0))
	arena._leave_tile(Vector2i(0, 0))
	expect(audio.get_node("Collapse").playing, "Cracked ground sounds only when it actually collapses")
	audio.reset()
	var burst := SpellCard.new()
	burst.effect = SpellCard.Effect.BURST
	burst.shot_interval = 0.3
	arena._cast_spell(burst, 2)
	expect(not audio.get_node("Weapon").playing, "Scheduling a burst does not sound before its first projectile")
	arena._physics_process(0.01)
	expect(audio.get_node("Weapon").playing and arena._pending_shots.size() == 1, "The first launched burst shot sounds")
	audio.reset()
	arena._physics_process(0.3)
	expect(audio.get_node("Weapon").playing and arena._pending_shots.is_empty(), "The delayed burst shot sounds when launched, not all at cast time")
	for sound in audio.get_children():
		sound.play()
	arena.set_suspended(true)
	for sound in audio.get_children():
		expect(sound.stream_paused, "Combat pause freezes " + sound.name)
	arena.set_suspended(false)
	for sound in audio.get_children():
		expect(not sound.stream_paused, "Combat resume restores " + sound.name)
	expect(arena.start(), "Retry restarts combat")
	for sound in audio.get_children():
		expect(not sound.playing, "Retry clears old " + sound.name)
	audio.get_node("Explosion").play()
	arena.stop()
	for sound in audio.get_children():
		expect(not sound.playing, "Return/outcome clears " + sound.name)
	expect(audio.get_child_count() == 7, "Combat audio uses a bounded seven-player pool, not leaking temporary voices")
	arena.queue_free()
	await process_frame

func finish_dialogue(game: Node) -> void:
	for page in range(80):
		if game.get_demo_state().mode != &"dialogue":
			return
		game.advance_dialogue()

func frames(count: int) -> void:
	for tick in range(count):
		await physics_frame
	await process_frame

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
