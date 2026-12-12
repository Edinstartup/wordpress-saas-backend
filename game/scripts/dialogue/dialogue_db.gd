class_name DialogueDB
extends RefCounted
## Conversation database. Every line references a translation key in
## localization/strings.csv — no user-facing text is hardcoded here.

const SPEAKERS: Dictionary = {
	&"caki": {"name": "NAME_CAKI", "color": Color("e8742c"), "blip": "dialogue_blip_caki"},
	&"defko": {"name": "NAME_DEFKO", "color": Color("3e8e41"), "blip": "dialogue_blip_defko"},
	&"professor": {"name": "NAME_PROFESSOR", "color": Color("6b5ca5"), "blip": "dialogue_blip_professor"},
	&"zero": {"name": "NAME_ZERO", "color": Color("2a9fb5"), "blip": "dialogue_blip_zero"},
	&"mayor": {"name": "NAME_MAYOR", "color": Color("c0392b"), "blip": "dialogue_blip_npc"},
	&"baker": {"name": "NAME_BAKER", "color": Color("b7793f"), "blip": "dialogue_blip_npc"},
	&"grandpa": {"name": "NAME_GRANDPA", "color": Color("6e6a7c"), "blip": "dialogue_blip_npc"},
	&"kid": {"name": "NAME_KID", "color": Color("2fa4a9"), "blip": "dialogue_blip_npc"},
	&"narrator": {"name": "NAME_NARRATOR", "color": Color("5a4a6a"), "blip": "dialogue_blip_npc"},
	&"boss": {"name": "NAME_BOSS", "color": Color("c0392b"), "blip": "dialogue_blip_zero"},
}


static func speaker(id: StringName) -> Dictionary:
	return SPEAKERS.get(id, SPEAKERS[&"narrator"])


## Conversation lines are generated from compact key ranges:
## an entry "DLG_<ID>" with speakers list S produces keys DLG_<ID>_01.. etc.
const CONVERSATIONS: Dictionary = {
	# Opening + hub
	&"intro": ["narrator", "narrator", "professor", "caki", "defko", "caki", "defko", "professor", "narrator"],
	&"intro_bond": ["caki", "defko", "caki", "defko", "caki"],
	&"hub_welcome": ["mayor", "caki", "defko", "mayor", "caki"],
	&"tutorial_playground": ["caki", "defko", "caki"],
	&"museum": ["kid", "defko", "kid"],
	# World intros
	&"w1_intro": ["caki", "defko", "caki", "defko"],
	&"w2_intro": ["defko", "caki", "defko", "caki"],
	&"w3_intro": ["caki", "defko", "caki", "defko"],
	&"w4_intro": ["defko", "caki", "defko", "caki"],
	&"w5_intro": ["caki", "defko", "professor", "caki"],
	# Level beats
	&"w1_l2_intro": ["caki", "defko"],
	&"w1_l3_intro": ["defko", "caki", "defko"],
	&"w2_l2_intro": ["caki", "defko", "caki"],
	&"w2_l3_intro": ["defko", "caki"],
	&"w3_l2_intro": ["caki", "defko"],
	&"w3_l3_intro": ["defko", "caki", "defko"],
	&"w4_l2_intro": ["caki", "defko"],
	&"w4_l3_intro": ["defko", "caki"],
	&"w5_l2_intro": ["caki", "professor", "defko"],
	&"w5_l3_intro": ["professor", "caki", "defko", "caki"],
	# Bosses
	&"w1_boss_intro": ["boss", "defko", "caki", "boss"],
	&"w1_boss_outro": ["caki", "defko", "professor", "caki"],
	&"w2_boss_intro": ["boss", "caki", "defko", "boss"],
	&"w2_boss_outro": ["defko", "caki", "professor", "defko"],
	&"w3_boss_intro": ["boss", "caki", "defko", "boss"],
	&"w3_boss_outro": ["zero", "caki", "defko", "zero", "professor", "caki"],
	&"w4_boss_intro": ["boss", "defko", "caki", "boss"],
	&"w4_boss_outro": ["professor", "caki", "professor", "defko", "professor"],
	&"w5_boss_intro": ["boss", "caki", "defko", "boss"],
	&"w5_boss_outro": ["zero", "professor", "caki", "defko"],
	# Hub restoration beats
	&"hub_core_1": ["mayor", "defko", "caki"],
	&"hub_core_2": ["baker", "defko", "caki"],
	&"hub_core_3": ["professor", "caki", "defko", "professor"],
	&"hub_core_4": ["grandpa", "caki", "defko"],
	&"hub_core_5": ["professor", "caki", "defko", "professor", "caki"],
	# Finale
	&"finale_pre": ["zero", "caki", "defko", "zero"],
	&"finale_p2": ["zero", "defko", "caki"],
	&"finale_p3": ["zero", "caki", "defko", "caki", "zero"],
	&"ending": ["professor", "mayor", "caki", "defko", "caki", "defko", "narrator"],
	&"postgame": ["mayor", "defko", "caki"],
	# Challenges
	&"challenge_intro": ["caki", "defko"],
	&"challenge_locked": ["defko"],
}


## Segments of longer conversations used by cinematics: id -> [base, first, last] (1-based).
const SEGMENTS: Dictionary = {
	&"intro_01_02": [&"intro", 1, 2],
	&"intro_03": [&"intro", 3, 3],
	&"intro_04_08": [&"intro", 4, 8],
	&"intro_09": [&"intro", 9, 9],
	&"ending_01_02": [&"ending", 1, 2],
	&"ending_03_06": [&"ending", 3, 6],
	&"ending_07": [&"ending", 7, 7],
}


static func get_lines(id: StringName) -> Array:
	if SEGMENTS.has(id):
		var seg: Array = SEGMENTS[id]
		return get_lines(seg[0]).slice(int(seg[1]) - 1, int(seg[2]))
	if not CONVERSATIONS.has(id):
		return []
	var out: Array = []
	var speakers: Array = CONVERSATIONS[id]
	for i: int in speakers.size():
		out.append({"speaker": speakers[i], "key": "DLG_%s_%02d" % [String(id).to_upper(), i + 1]})
	return out


## All keys referenced by conversations (used by the localization validator).
static func all_keys() -> PackedStringArray:
	var keys: PackedStringArray = []
	for id: StringName in CONVERSATIONS:
		for line: Dictionary in get_lines(id):
			keys.append(line["key"])
	return keys
