class_name Guests
extends TownPart
## One guest at the Sound Hotel and one at Meridian House. They come to sit there like the company in Shopkeepers, tell their story in three
## visits on different days, and then they are gone and have left something. GuestWords has what is said.
## guests() of TownBook: who -> {"stage": visits made, "day": of the last step, "done": what they asked for}

const APPEAR := 75.0
const LEAVE := 105.0
const TOO_NEAR := 9.0  # nobody arrives before her eyes
const VISITS := 3
const DECK := Vector3(0.36, MeridianHouse.DECK + MeridianHouse.FLOOR + 0.014, 8.2)  # her father's mark, from the front of the plot
const MASTS := 3
const FEE := 400  # when there is no mast left to put on her chart
const PORTERS_RATE := 60

## seat, turn and clip as in Shopkeepers.COMPANY, in room space; ask: where Ines stands to talk; stays: when they sit there.
const SEATS := {
	&"casimir": {"seat": Vector3(-12.95, 0, 5.25), "turn": -90.0, "clip": &"Sitting_Idle", "role": &"mourner", "seed": 4, "ask": [-11.75, 5.45, -12.95, 5.25], "stays": Vector2(7.0, 23.0)},
	&"philippa": {"seat": Vector3(-7.8, 0, 10.65), "turn": 0.0, "clip": &"Sitting_Idle", "role": &"office", "seed": 6, "ask": [-7.0, 9.3, -7.8, 10.65], "stays": Vector2(9.0, 19.0)},
}
## Jobs name the roof of Meridian House by a place of its own.
const ALSO := {&"meridian_house": &"meridian_terrace"}

var screen := GuestScreen.new()
var figures: Dictionary[StringName, Pedestrian] = {}

var _wait := 0.0
var _rng := RandomNumberGenerator.new()
var _left: Dictionary[StringName, Node3D] = {}  # what they leave behind


func _ready() -> void:
	screen.guests = self
	add_child(screen)
	screen.closed.connect(town._save)


# ---- how far each of them is -----------------------------------------------------------------------------------------

func _kept(who: StringName) -> Dictionary:
	return town.book.guests().get(who, {})


func stage(who: StringName) -> int:
	return _kept(who).get("stage", 0)


func has_done(who: StringName) -> bool:
	return town.book.has(&"bun") > 0 if who == &"casimir" and stage(who) == 1 else bool(_kept(who).get("done", false)) or stage(who) != 1


func is_over(who: StringName) -> bool:
	return stage(who) >= VISITS


## What there is to talk about: &"visit", &"waiting" while she has not done it, &"tomorrow" if it is the same day still.
func mood(who: StringName) -> StringName:
	if stage(who) == 0:
		return &"visit"
	if not has_done(who):
		return &"waiting"
	return &"tomorrow" if _kept(who).get("day", -1) == game.profile.day else &"visit"


func _step(who: StringName, note_: Dictionary) -> void:
	var kept: Dictionary = town.book.guests().get_or_add(who, {})
	kept.merge(note_, true)
	kept.day = game.profile.day


## The visit has been talked through to its end.
func finish_visit(who: StringName) -> void:
	if mood(who) != &"visit" or is_over(who):
		return
	if who == &"casimir" and stage(who) == 1 and not town.book.take(&"bun"):
		return
	_step(who, {"stage": stage(who) + 1, "done": false})
	if not is_over(who):
		return
	AudioDirector.play_ui(&"ui_notify")
	if who == &"casimir":
		game.hud.note("Sound Hotel", "A room is %d marks for you from now on" % PORTERS_RATE)
	else:
		_give_chart()
	_show_what_is_left()


## A room at what the porters paid, once Casimir has said so.
static func room_price(book: TownBook, full: int) -> int:
	return PORTERS_RATE if book.guests().get(&"casimir", {}).get("stage", 0) >= VISITS else full


func _give_chart() -> void:
	var front: Vector3 = game.places[&"meridian_house"].origin
	var silent := game.masts.all.filter(func(mast: MastSites.Mast) -> bool: return not game.masts.is_lit(mast.index) and not game.profile.masts_found.has(mast.index))
	silent.sort_custom(func(a: MastSites.Mast, b: MastSites.Mast) -> bool: return a.front.origin.distance_squared_to(front) < b.front.origin.distance_squared_to(front))
	for mast: MastSites.Mast in silent.slice(0, MASTS):
		game.profile.masts_found.append(mast.index)
	if silent.is_empty():
		game.profile.earn(FEE)
		game.hud.note("Philippa Renn", "You know every mast there is. Here are %d marks for looking" % FEE)
	else:
		game.hud.note("Philippa Renn", "%s on your chart, as they stand" % ("One mast is" if silent.size() == 1 else "%d masts are" % mini(silent.size(), MASTS)))


# ---- the rooms -------------------------------------------------------------------------------------------------------

func fit_later(rooms: Dictionary) -> void:
	for who: StringName in SEATS:
		var place: StringName = GuestWords.ALL[who].place
		if rooms.has(place):
			town._spot(place, SEATS[who].ask, _words.bind(who), meet.bind(who), 1.2)
	if rooms.has(&"grand_hotel"):
		town._spot(&"grand_hotel", [-3.9, 9.0, -3.9, 10.4], _left_words.bind(&"casimir", "Look at badge number one"), Events.message.emit.bind(GuestWords.BADGE, 6.0), 0.8)
	if rooms.has(&"meridian_house"):
		var door: Transform3D = rooms[&"meridian_house"].door
		var mark := door * (DECK - Vector3(0, MeridianHouse.FLOOR, MeridianHouse.FRONT))
		town.fixtures.add(&"", mark + door.basis.z * 0.55, mark, _mark_words, _look_at_mark, 1.2)
		_scratch(door.affine_inverse() * mark, door, 0.0)
		town._spot(&"meridian_house", [1.0, 5.6, 0.3, 5.6], _left_words.bind(&"philippa", "Look at the small cross"), Events.message.emit.bind(GuestWords.CROSS, 6.0), 0.9)
	_make_what_is_left(rooms)


## A mark made with a nail: two thin lines and two letters, flat on the floor. turn: PI for whoever comes from the street, 0 for whoever looks toward it.
func _scratch(at: Vector3, door: Transform3D, turn := PI) -> Node3D:
	var mark := Label3D.new()
	mark.text = "+\nJ. R."
	mark.font = UiStyle.title()
	mark.font_size = 64
	mark.pixel_size = 0.0022
	mark.line_spacing = -26.0
	mark.outline_size = 0
	mark.modulate = Color(0.13, 0.10, 0.08)
	mark.shaded = true
	mark.visibility_range_end = 14.0
	mark.transform = door * Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3.UP * 0.012)
	add_child(mark)
	return mark


func _make_what_is_left(rooms: Dictionary) -> void:
	if rooms.has(&"meridian_house"):
		var door: Transform3D = rooms[&"meridian_house"].door
		_left[&"philippa"] = _scratch(Vector3(0.3, 0, 5.6), door)
		(_left[&"philippa"] as Label3D).text = "+\nP. R."
	if rooms.has(&"grand_hotel"):
		var batch := MeshBatch.new()
		batch.box(Transform3D.IDENTITY, Vector3(-0.17, 0.0, -0.012), Vector3(0.17, 0.26, 0.012), MeshBatch.tint(Color(0.24, 0.15, 0.09), 11))
		batch.box(Transform3D.IDENTITY, Vector3(-0.145, 0.025, -0.016), Vector3(0.145, 0.235, -0.012), MeshBatch.tint(Color(0.16, 0.22, 0.20), 11))
		batch.box(Transform3D.IDENTITY, Vector3(-0.075, 0.08, -0.024), Vector3(0.075, 0.18, -0.016), MeshBatch.tint(Color(0.80, 0.60, 0.26), 11))
		var badge := _mesh(batch, 0.35)
		badge.transform = (rooms[&"grand_hotel"].door as Transform3D) * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(-3.9, 1.16, 9.95))
		var number := Label3D.new()
		number.text = "1"
		number.font = UiStyle.title()
		number.font_size = 64
		number.pixel_size = 0.0013
		number.outline_size = 0
		number.shaded = true
		number.modulate = Color(0.20, 0.13, 0.06)
		number.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.13, -0.027))
		number.visibility_range_end = 10.0
		badge.add_child(number)
		add_child(badge)
		_left[&"casimir"] = badge
	_show_what_is_left()


static func _mesh(batch: MeshBatch, roughness := 0.75) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = roughness
	batch.add_to(mesh, paint)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.visibility_range_end = 40.0
	return node


func _show_what_is_left() -> void:
	for who in _left:
		_left[who].visible = is_over(who)


func _left_words(who: StringName, words: String) -> Array:
	return town._always(words) if is_over(who) else []


## Whether a job in hand plays where this guest sits. Then there is no guest.
func is_taken(who: StringName) -> bool:
	var place: StringName = GuestWords.ALL[who].place
	var job := game.director.mission
	return town.is_story_room(place) or job != null and ALSO.has(place) and job.steps.any(func(step: Dictionary) -> bool: return step.get("place", &"") == ALSO[place])


func is_there(who: StringName) -> bool:
	var figure: Variant = figures.get(who)
	return is_instance_valid(figure) and figure.mood != Pedestrian.Mood.DOWN and figure.mood != Pedestrian.Mood.FLEE


func _words(who: StringName) -> Array:
	if is_over(who) or is_taken(who) or not is_there(who):
		return []
	return town._always("Talk to %s" % (GuestWords.ALL[who].name if stage(who) > 0 else GuestWords.ALL[who].unknown))


func meet(who: StringName) -> void:
	screen.meet(who)


func _mark_words() -> Array:
	return town._always("Look at the scratch in the boards") if stage(&"philippa") == 1 and not has_done(&"philippa") and not is_taken(&"philippa") else []


func _look_at_mark() -> void:
	game.player.act(&"Fixing_Kneeling", 2.2)
	Events.message.emit(GuestWords.SCRATCH, 7.0)
	AudioDirector.play_ui(&"ui_notify")
	_step(&"philippa", {"done": true})
	town._save()


# ---- the two of them -------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.3
	_show_what_is_left()
	var here := game.player.global_position
	for who: StringName in SEATS:
		var place: StringName = GuestWords.ALL[who].place
		if game.map == null or not game.map.interiors.has(place):
			continue
		var at := _seat(who)
		var away := at.origin.distance_to(here)
		var stays: Vector2 = SEATS[who].stays
		var expected := not is_over(who) and not is_taken(who) and game.profile.hour >= stays.x and game.profile.hour < stays.y
		if is_instance_valid(figures.get(who)):
			if away > LEAVE or not expected and (is_taken(who) or away > 20.0):
				figures[who].queue_free()
				figures.erase(who)
			elif figures[who].model and is_there(who):
				if away < 7.0:
					figures[who].model.look_toward(here + Vector3.UP * 1.55)
				else:
					figures[who].model.stop_looking()
		elif expected and away < APPEAR and away > TOO_NEAR and game.heat.level == 0 and game.dispatch.is_ready.call(at.origin):
			_come(who, at)


func _seat(who: StringName) -> Transform3D:
	return (game.map.interiors[GuestWords.ALL[who].place].door as Transform3D) * Transform3D(Basis(Vector3.UP, deg_to_rad(SEATS[who].turn)), SEATS[who].seat)


func _come(who: StringName, at: Transform3D) -> void:
	var person := Pedestrian.new()
	_rng.seed = SEATS[who].seed
	person.rng.seed = SEATS[who].seed
	person.pose = SEATS[who].clip
	person.model = CharacterModel.create(CharacterModel.random_look(_rng, SEATS[who].role))
	person.model.simple_from = Shopkeepers.BEHIND_GLASS
	person.transform = at
	game.add_child(person)
	figures[who] = person
	# What they have with them: his suitcase stands by his foot, her roll of paper lies beside her.
	var batch := MeshBatch.new()
	if who == &"casimir":
		var hide := MeshBatch.tint(Color(0.33, 0.19, 0.10), 11)
		batch.box(Transform3D.IDENTITY, Vector3(-0.68, 0.0, -0.72), Vector3(-0.48, 0.44, -0.10), hide)
		for z: float in [-0.60, -0.26]:
			batch.box(Transform3D.IDENTITY, Vector3(-0.69, -0.0, z), Vector3(-0.47, 0.45, z + 0.045), MeshBatch.tint(Color(0.18, 0.10, 0.06), 11))
		batch.box(Transform3D.IDENTITY, Vector3(-0.60, 0.44, -0.48), Vector3(-0.56, 0.49, -0.34), MeshBatch.tint(Color(0.18, 0.10, 0.06), 11))
	else:
		batch.rod(Vector3(0.55, 0.50, -0.25), Vector3(0.62, 0.50, 0.35), 0.045, MeshBatch.tint(Color(0.88, 0.85, 0.74), 11), 10)
		batch.rod(Vector3(0.575, 0.50, -0.02), Vector3(0.585, 0.50, 0.05), 0.049, MeshBatch.tint(Color(0.52, 0.13, 0.12), 11), 10)
	person.add_child(_mesh(batch))
	Interiors.light_up(person)
