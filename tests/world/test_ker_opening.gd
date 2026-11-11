extends SceneTree

# Supplied verse with only the user's later "It's the first page" removal.
const APPROVED_KER := """I'm Ker, I'm rare
I care for the village
Welcome to this passage

You dare, my dear friend?
It's nightmare and warfare
Don't compare your world and my world
This world is old and cold.



 If you get into my mind's gateway...
I'm sure you get away
If you resume you assume
you're in a museum


My creation is my grenade
i made or explode my inside
​And they say stay and stray
that way I slay
this way my light
bright my inside

My amateur homie
Has field only
His name Raze and he has craze
Call him lazy, a few crazy and wavy"""

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var demo = load("res://scenes/demo.tscn").instantiate()
	root.add_child(demo)
	await process_frame
	expect(demo.opening_lines.size() == 1 and demo.opening_lines[0].speaker == "Ker" and demo.opening_lines[0].text == APPROVED_KER,
		"The production opening uses Ker's supplied verse with exactly the user's requested line removed")
	var ker = demo.get_node_or_null("Exploration/Village/Ker")
	expect(ker != null and ker.is_visible_in_tree(), "Ker actually appears in the village where he introduces himself")
	var pages: Array[String] = []
	var dialogue: Control = demo.get_node("UI/DialogueDock/DialogueBox")
	var speaker: Label = dialogue.find_child("Speaker", true, false)
	var body: RichTextLabel = dialogue.find_child("Body", true, false)
	for step in range(40):
		if demo.get_demo_state().mode != &"dialogue":
			break
		demo.advance_dialogue()
		await process_frame
		var text: String = demo.get_demo_state().dialogue_text
		pages.append(text)
		expect(speaker.text == "Ker", "Every page of the supplied introduction is spoken by Ker")
		expect(body.get_content_height() <= body.size.y, "The authored verse page fits the compact dialogue body without clipping")
		await capture("ker-%02d" % pages.size())
		demo.advance_dialogue()
	expect(pages.size() == 11 and pages[0] == "I'm Ker, I'm rare\nI care for the village",
		"The approved opening is paginated into eleven readable pages of up to two lines")
	var displayed := "\n".join(pages)
	expect(not displayed.contains("It's the first page"), "The removed line never appears in actual dialogue pages")
	var authored_lines := PackedStringArray()
	for verse_line in APPROVED_KER.split("\n"):
		if not verse_line.is_empty():
			authored_lines.append(verse_line)
	expect(displayed == "\n".join(authored_lines), "All supplied nonblank lines display once, in order, without a wording rewrite")
	expect(demo.opening_lines[0].text == APPROVED_KER, "Pagination does not mutate the approved authored verse Resource")
	expect(demo.get_demo_state().mode == &"exploration", "Finishing Ker's complete introduction restores exploration")
	expect(demo.get_node("UI/DialogueDock/DialogueBox").get_current_text().is_empty(), "No stale prototype line remains after the introduction")
	demo.queue_free()
	await process_frame
	await create_timer(0.1, true, false, true).timeout
	if not failed:
		print("PASS: Supplied Ker opening in the actual village, complete wording, pagination and exploration handoff.")
	quit(1 if failed else 0)

func capture(label: String) -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(arguments[0])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(arguments[0].path_join(label + ".png"))

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FAIL: " + message)
