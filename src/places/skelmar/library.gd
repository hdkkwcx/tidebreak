class_name Library
extends TownPart
## The reading room on Court Hill: Osmund's old papers, some of which are the beginning of something. It is quiet there, and he sees to
## it. The room is OldCitySites', and the story plays in it, see Town.is_story_room().

const DOOR_Z := 10.0  # the doorway, from the front of the plot
const DESK := Vector3(-9.2, 0, 1.45)  # the sloping desk by the window
const TOO_FAST := Player.JOG + 0.7
const FIRST_WORD := 0.35  # seconds of running until he looks up, and until he has had enough
const LAST_WORD := 1.5
const HUSH := 0.12  # how fast that is forgiven, seconds in a second
const OAK := Color(0.30, 0.19, 0.11)
const PAPER := Color(0.80, 0.74, 0.58)

const TALK: Array[String] = ["'Nobody has asked for this one since it was printed. Mind the fold.'", "'Read it to the end. The end is where they put what they were not sure of.'",
	"'This one has been out twice. Once was the cat.'", "'It is all in there. They were paid by the line, so some of it is in there twice.'"]

var screen := LibraryScreen.new()
var paper := PaperScreen.new()

var _ran := 0.0
var _warned := false


func _ready() -> void:
	screen.library = self
	paper.library = self
	for one: Screen in [screen, paper]:
		add_child(one)
	screen.closed.connect(town._save)
	paper.closed.connect(town._save)
	Events.noise_made.connect(func(_at: Vector3, _radius: float, source: Node) -> void:
		if source == game.player:
			be_loud())
	Events.shot_fired.connect(func(muzzle: Vector3, _traces: Array[Dictionary], _weapon: StringName) -> void:
		if muzzle.distance_to(game.player.global_position) < 3.0:
			be_loud())
	Events.crime_committed.connect(func(_kind: StringName, at: Vector3, _severity: float) -> void:
		if at.distance_to(game.player.global_position) < 6.0:
			be_loud())


func fit_later(rooms: Dictionary) -> void:
	if not rooms.has(&"library"):
		return
	town._spot(&"library", [DESK.x, DESK.z + 1.05, DESK.x, DESK.z], _desk_words.bind("Read the old papers"), screen.show_list, 1.1)
	town._spot(&"library", [-4.6, 13.1 - DOOR_Z, -4.6, 15.2 - DOOR_Z], _desk_words.bind("Ask Osmund for a paper"), ask_osmund, 1.2)
	_build_desk(rooms[&"library"].door)


func _desk_words(words: String) -> Array:
	var served := town._served(&"library", words)
	return [&"", "Osmund has shut the papers for today"] if not served.is_empty() and is_sent_out() else served


## A slope of oak under the window, with one paper lying open on it.
func _build_desk(door: Transform3D) -> void:
	var batch := MeshBatch.new()
	var oak := MeshBatch.tint(OAK, 11)
	batch.box(Transform3D.IDENTITY, Vector3(-1.1, 0.0, -0.3), Vector3(-1.02, 0.92, 0.3), oak)
	batch.box(Transform3D.IDENTITY, Vector3(1.02, 0.0, -0.3), Vector3(1.1, 0.92, 0.3), oak)
	batch.box(Transform3D.IDENTITY, Vector3(-1.02, 0.12, -0.04), Vector3(1.02, 0.2, 0.04), oak)
	var slope := Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0, 1.0, 0))
	batch.box(slope, Vector3(-1.18, -0.03, -0.4), Vector3(1.18, 0.0, 0.42), oak)
	batch.box(slope, Vector3(-1.18, 0.0, 0.38), Vector3(1.18, 0.035, 0.42), oak)
	batch.box(slope, Vector3(-0.62, 0.0, -0.32), Vector3(-0.01, 0.008, 0.34), MeshBatch.tint(PAPER, 11))
	batch.box(slope, Vector3(0.01, 0.0, -0.32), Vector3(0.62, 0.008, 0.34), MeshBatch.tint(PAPER.darkened(0.06), 11))
	for side: float in [-0.56, 0.07]:  # print, as one sees it from a step away
		batch.box(slope, Vector3(side, 0.008, -0.28), Vector3(side + 0.5, 0.0095, -0.22), MeshBatch.tint(Color(0.16, 0.14, 0.12), 11))
		for i in 3:
			for k in 9:
				batch.box(slope, Vector3(side + i * 0.172, 0.008, -0.18 + k * 0.05), Vector3(side + i * 0.172 + 0.15, 0.0095, -0.158 + k * 0.05), MeshBatch.tint(Color(0.42, 0.38, 0.31), 11))
	var mesh := ArrayMesh.new()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.7
	batch.add_to(mesh, paint)
	var desk := MeshInstance3D.new()
	desk.mesh = mesh
	desk.visibility_range_end = 60.0
	desk.transform = door * Transform3D(Basis.IDENTITY, DESK)
	add_child(desk)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.36, 1.1, 0.8)
	shape.shape = box
	shape.position.y = 0.55
	body.add_child(shape)
	desk.add_child(body)


# ---- reading ---------------------------------------------------------------------------------------------------------

func has_read(id: StringName) -> bool:
	return town.book.count(StringName("paper_" + id)) > 0


## Opens a paper. The first time, one with a lead leaves it in her book.
func read(id: StringName, back := Callable()) -> void:
	town.book.add(StringName("paper_" + id))
	var lead := LibraryPapers.lead_of(id)
	if lead != &"" and town.book.count(StringName("lead_" + lead)) == 0:
		town.book.add(StringName("lead_" + lead))
	paper.show_paper(id, back)


## He gives her one she has not read, those that lead somewhere sooner than others.
func ask_osmund() -> void:
	var left := LibraryPapers.in_order().filter(func(id: StringName) -> bool: return not has_read(id))
	if left.is_empty():
		Events.message.emit("Osmund: You have read them all. That makes two of us, and the cat.", 4.0)
		screen.show_list()
		return
	var better := left.filter(func(id: StringName) -> bool: return LibraryPapers.lead_of(id) != &"")
	var from: Array = better if not better.is_empty() else left
	Events.message.emit("Osmund: " + TALK[town.book.add(&"osmund_asked") % TALK.size()].trim_prefix("'").trim_suffix("'"), 4.0)
	read(from[town.book.count(&"osmund_asked") * 5 % from.size()])


# ---- quiet, please ---------------------------------------------------------------------------------------------------

func is_sent_out() -> bool:
	return town.book.done_today(&"library_loud")


## Whether anybody minds: she is in there, he is at his desk, and the story has no use for the room.
func _is_quiet_here() -> bool:
	return game.player.car == null and game.map != null and game.map.interior_at(game.player.global_position) == &"library" and town.is_open.call(&"library") and not town.is_story_room(&"library")


func _physics_process(delta: float) -> void:
	var player := game.player
	var running := player.car == null and Vector2(player.velocity.x, player.velocity.z).length() > TOO_FAST
	if not running:
		_ran = maxf(_ran - delta * HUSH, 0.0)
		_warned = _warned and _ran > 0.0
		return
	if is_sent_out() or not _is_quiet_here():
		return
	_ran += delta
	if _ran > LAST_WORD:
		be_loud()
	elif _ran > FIRST_WORD and not _warned:
		_warned = true
		Events.message.emit("Osmund: Walking, please. The floor is listed.", 3.0)


func be_loud() -> void:
	if not _is_quiet_here() or not town.book.once_today(&"library_loud"):
		return
	_ran = 0.0
	AudioDirector.play_ui(&"ui_error")
	Events.message.emit("Osmund: Out, please. Quietly, if that can be managed. The papers are shut for you until tomorrow.", 5.0)
