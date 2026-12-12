"""Single source of truth for every expected audio asset (used by generator + verifier)."""
from __future__ import annotations

from .sfx import LOOPING_SFX, SFX

LICENSE = "Original, procedurally generated for this project (CC0-equivalent, owned by project)"

MUSIC = {
    "menu_theme": "Main theme — heroic-whimsical, F major 132 bpm; pulse lead, brass, strings, pluck arps (A A' B A'')",
    "hub_festival": "Festival town polka in 2/4 (G major) — accordion oom-pah, tuba, with a Balkan phrygian-dominant clarinet B section",
    "world1_workshop": "Overgrown workshop — bouncy D mixolydian marimba & kalimba, upright bass, woodblock/shaker groove",
    "world2_candy": "Candy clouds — swung Bb major music box, glockenspiel & celesta with lush 7th chords",
    "world3_gravity": "Upside-down neon city — E dorian synthwave/funk, slap synth bass, off-kilter 3+3+3+3+2+2 arps",
    "world4_carnival": "Underwater carnival — D minor / F major calliope waltz with watery chorus and bubbles",
    "world5_factory": "Clockless factory — C minor ticking clockwork groove, sneaky bassoon and clarinet, anvil clanks",
    "boss_theme": "Boss battle — urgent D harmonic minor at 168 bpm, galloping strings, brass, quotes the main theme",
    "final_theme": "Director Zero finale — C minor villain motif, main theme in minor then triumphant major, choir & organ",
    "victory_jingle": "Level-complete fanfare (F major, not looped)",
    "ending_theme": "Warm slow reprise of the main theme — flute, piano and strings (72 bpm)",
    "credits_theme": "Upbeat credits reprise (G major) — main theme, candy tune quote and a new farewell melody",
}
MUSIC_NOLOOP = {"victory_jingle"}

AMBIENCE = {
    "amb_town": "Festival town bed — gibberish crowd murmur, distant birds, far-off bell",
    "amb_workshop": "Overgrown workshop — birdsong, water trickle, wooden creaks",
    "amb_candy": "Candy clouds — breathy shifting wind and soft pentatonic chimes",
    "amb_city": "Neon city — low electrical hum, transformer buzz, passing whooshes, neon crackle",
    "amb_underwater": "Underwater — muffled low drones, bubble clusters, distant whale-like swells",
    "amb_factory": "Factory — machine hum, 1.5 s machine cycle thumps & ticks, steam hiss, clanks",
    "amb_heart": "Heart of Imagination — ethereal evolving lydian pad with shimmering sparkles",
}

VOICE_EMOTIONS = ["happy", "laugh", "surprise", "hurt", "effort", "confused", "cheer"]
VOICE = {}
for _c, _desc in (("caki", "Ćaki (high, quick)"), ("defko", "Defko (low, warm, chuckly)")):
    for _e in VOICE_EMOTIONS:
        VOICE[f"{_c}_{_e}"] = f"{_desc} gibberish voice reaction: {_e}"


def entries():
    """Yield (name, type, relative file, loop, description)."""
    for k, d in MUSIC.items():
        yield k, "music", f"music/{k}.ogg", k not in MUSIC_NOLOOP, d
    for k, d in AMBIENCE.items():
        yield k, "ambience", f"ambience/{k}.ogg", True, d
    for k, (_, d) in SFX.items():
        yield k, "sfx", f"sfx/{k}.wav", k in LOOPING_SFX, d
    for k, d in VOICE.items():
        yield k, "voice", f"voice/{k}.wav", False, d
