class_name Goods
extends RefCounted
## Things that fit in Ines's bag. `heals` makes something food; anything can be given away.

const ALL := {
	&"bun": {"title": "Harbour bun", "detail": "Steamed, with smoked fish. Good cold, better warm.", "heals": 35.0},
	&"tin_ferry": {"title": "Tin ferry", "detail": "Wind it up and it goes in circles. So does the real one."},
	&"glass_float": {"title": "Glass float", "detail": "Green, the size of a fist, with a bubble in it."},
	&"token": {"title": "Old brass token", "detail": "From the arcade's first year. No machine takes it any more."},
	&"postcard": {"title": "Hand-tinted postcard", "detail": "Keel Street in 1931. Somebody has coloured the sea far too blue."},
	# From Vesper's and Penrose's, over the counter.
	&"pin": {"title": "Silver pin", "detail": "A gull, wings up. Vesper's own work."},
	&"comb": {"title": "Pearl comb", "detail": "For somebody with more hair than sense, says Vesper."},
	&"signet": {"title": "Signet ring", "detail": "Uncut. Whoever wears it decides what it says."},
	&"music_box": {"title": "Music box", "detail": "Plays eleven notes of something. The twelfth is missing."},
	&"barometer": {"title": "Ship's barometer", "detail": "It has pointed to 'Change' since 1950, and been right."},
	&"sextant": {"title": "Smuggler's sextant", "detail": "From the room behind the cabinet. The initials have been filed off."},
	&"umbrella": {"title": "Somebody's umbrella", "detail": "Handed in, never asked for. The handle is a heron."},
	&"music_box_whole": {"title": "Music box, mended", "detail": "All twelve notes. It turns out to be a lullaby."},
	&"pick": {"title": "Bent wire", "detail": "For locks that have lost their owner. Breaks at the worst moment."},
	# What nobody may see her with. `worth` is what it is worth to those who do not ask.
	&"hot_ring": {"title": "Ring with a green stone", "detail": "From a glass case that is no longer whole.", "worth": 260},
	&"hot_chain": {"title": "Gold chain", "detail": "Heavy, and warm from the pocket already.", "worth": 210},
	&"hot_watch": {"title": "Lady's watch", "detail": "Still running. It does not know yet.", "worth": 180},
	&"hot_brooch": {"title": "Ferry brooch", "detail": "Enamel. There are twelve of these, all numbered.", "worth": 150},
	&"hot_stones": {"title": "Paper of loose stones", "detail": "From the safe. Folded the way jewellers fold.", "worth": 950},
	# Out of the pockets at Greywater's. They are for somebody, and cannot be given to anyone else.
	&"note_step": {"title": "Scrap from a hem", "detail": "'Top of the west stairs, behind the last stone.'", "kept": true},
	&"note_ticket": {"title": "Ticket number 88", "detail": "Penrose Antiques. Paid.", "kept": true},
	&"note_brother": {"title": "Washed-out note", "detail": "For Halina, at the Pilot's Rest. Signed R.", "kept": true},
	&"note_locker": {"title": "Key with a 9", "detail": "A locker at the ferry terminal.", "kept": true},
	&"bank_key": {"title": "Key on a tag, COAL", "detail": "From a drawer at Harrier & Lowe. They have not burnt coal for years.", "kept": true},
}
const MOST_BUNS := 3


static func title(id: StringName) -> String:
	return ALL[id].title if ALL.has(id) else String(id).capitalize()


static func is_stolen(id: StringName) -> bool:
	return ALL.has(id) and ALL[id].has("worth")


static func is_kept(id: StringName) -> bool:
	return ALL.has(id) and ALL[id].has("kept")


static func is_food(id: StringName) -> bool:
	return ALL.has(id) and ALL[id].has("heals")
