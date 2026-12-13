# -*- coding: utf-8 -*-
"""Source of truth for all user-facing text (Bosnian/Serbian Latin + English).
Run: python3 tools/generation/build_strings.py  -> localization/strings.csv
Each entry: KEY: (bs, en). Keep dialogue short and funny."""

S = {}


def add(key, bs, en):
    assert key not in S, key
    S[key] = (bs, en)


def conv(cid, lines):
    """lines: list of (bs, en) matching DialogueDB speaker order."""
    for i, (bs, en) in enumerate(lines):
        add("DLG_%s_%02d" % (cid.upper(), i + 1), bs, en)


# ---------------------------------------------------------------- names
add("NAME_CAKI", "Ćaki", "Ćaki")
add("NAME_DEFKO", "Defko", "Defko")
add("NAME_PROFESSOR", "Profesor Škripac", "Professor Škripac")
add("NAME_ZERO", "Direktor Nula", "Director Zero")
add("NAME_MAYOR", "Gradonačelnik Mustafa", "Mayor Mustafa")
add("NAME_BAKER", "Pekarka Zlata", "Zlata the Baker")
add("NAME_GRANDPA", "Djed Đuro", "Grandpa Đuro")
add("NAME_KID", "Mala Ena", "Little Ena")
add("NAME_NARRATOR", "Pripovjedač", "Narrator")
add("NAME_BOSS", "???", "???")
add("BOSS_W1", "Mašina za Vrt", "The Gardening Machine")
add("BOSS_W2", "Kuhar Bonbon", "Chef Bonbon")
add("BOSS_W3", "Inspektor Gravitacije", "The Gravity Inspector")
add("BOSS_W4", "Kapetan Vrtuljak", "Captain Carousel")
add("BOSS_W5", "Nadzornik Tvornice", "The Factory Supervisor")
add("BOSS_ZERO", "Direktor Nula", "Director Zero")
add("GAME_SUBTITLE", "Slomljene dimenzije", "The Broken Dimensions")
add("SPLASH_PRESENTS", "predstavlja originalnu avanturu", "presents an original adventure")

# ---------------------------------------------------------------- worlds / levels
for k, bs, en in [
    ("WORLD_WORKSHOP", "Zarasla radionica", "The Overgrown Workshop"),
    ("WORLD_CANDY", "Kraljevstvo slatkih oblaka", "Candy Cloud Kingdom"),
    ("WORLD_GRAVITY", "Naopaki grad", "The Upside-Down City"),
    ("WORLD_CARNIVAL", "Podvodni zabavni park", "The Underwater Carnival"),
    ("WORLD_FACTORY", "Tvornica bez satova", "The Clockless Factory"),
    ("LVL_HUB", "Festivalski grad Maštovac", "Festival Town Maštovac"),
    ("LVL_W1_L1", "Zaboravljeni ulaz", "The Forgotten Entrance"),
    ("LVL_W1_L2", "Živa pokretna traka", "The Living Conveyor"),
    ("LVL_W1_L3", "Korijeni mašine", "Roots of the Machine"),
    ("LVL_W1_BOSS", "Mašina za Vrt", "The Gardening Machine"),
    ("LVL_W1_CH", "Izazov: Zidni ples", "Challenge: Wall Dance"),
    ("LVL_W2_L1", "Bulevar keksa", "Biscuit Boulevard"),
    ("LVL_W2_L2", "Čokoladna rijeka", "Chocolate River"),
    ("LVL_W2_L3", "Nebeska pekara", "The Sky Bakery"),
    ("LVL_W2_BOSS", "Kuhar Bonbon", "Chef Bonbon"),
    ("LVL_W2_CH", "Izazov: Šećerni sprint", "Challenge: Sugar Sprint"),
    ("LVL_W3_L1", "Postrance ulica", "Sideways Street"),
    ("LVL_W3_L2", "Lebdeći metro", "The Floating Metro"),
    ("LVL_W3_L3", "Nemoguća kula", "The Impossible Tower"),
    ("LVL_W3_BOSS", "Inspektor Gravitacije", "The Gravity Inspector"),
    ("LVL_W3_CH", "Izazov: Neonski skokovi", "Challenge: Neon Hops"),
    ("LVL_W4_L1", "Potopljeni ulaz", "The Flooded Entrance"),
    ("LVL_W4_L2", "Tihi panoramski točak", "The Silent Ferris Wheel"),
    ("LVL_W4_L3", "Potopljena predstava", "The Sunken Show"),
    ("LVL_W4_BOSS", "Kapetan Vrtuljak", "Captain Carousel"),
    ("LVL_W4_CH", "Izazov: Ronilački krug", "Challenge: Diving Ring"),
    ("LVL_W5_L1", "Odjel za sortiranje", "The Sorting Department"),
    ("LVL_W5_L2", "Montaža sjećanja", "The Memory Assembly"),
    ("LVL_W5_L3", "Motor mašte", "The Imagination Engine"),
    ("LVL_W5_BOSS", "Nadzornik Tvornice", "The Factory Supervisor"),
    ("LVL_W5_CH", "Izazov: Zupčasti maraton", "Challenge: Gear Marathon"),
    ("LVL_FINALE", "Srce mašte", "The Heart of Imagination"),
    ("LVL_TEST_ARENA", "Razvojna arena", "Developer Arena"),
]:
    add(k, bs, en)

for k, bs, en in [
    ("LVLDESC_HUB", "Centralni trg festivala.", "The festival's central square."),
    ("LVLDESC_W1_L1", "Nauči skakati, mijenjati junake i dizati teške stvari.", "Learn to jump, switch heroes and lift heavy things."),
    ("LVLDESC_W1_L2", "Pokretne trake, teški blokovi i tempirani prekidači.", "Conveyors, heavy blocks and timed switches."),
    ("LVLDESC_W1_L3", "Penji se kroz korijenje uz kuku za hvatanje.", "Climb the roots with the grappling hook."),
    ("LVLDESC_W1_BOSS", "Mašina za vrt misli da ste korov.", "The gardening machine thinks you are weeds."),
    ("LVLDESC_W1_CH", "Skakanje sa zida na zid iznad ponora.", "Wall-jumping over the abyss."),
    ("LVLDESC_W2_L1", "Odskočni žele, mrvljivi keksi i skrivene staze.", "Bouncy jelly, crumbling biscuits and hidden paths."),
    ("LVLDESC_W2_L2", "Splavovi na čokoladi i Defkovo lansiranje.", "Rafts on chocolate and Defko's launch."),
    ("LVLDESC_W2_L3", "Vjetrovi, okretne mašine i zračni trzaj.", "Winds, rotating machinery and the air dash."),
    ("LVLDESC_W2_BOSS", "Dramatični kuhar i njegova luda kuhinja.", "A dramatic chef and his crazy kitchen."),
    ("LVLDESC_W2_CH", "Zračni trzaj preko oblaka.", "Air-dash across the clouds."),
    ("LVLDESC_W3_L1", "Zone promjenjive gravitacije i okretne platforme.", "Gravity-shifting zones and rotating platforms."),
    ("LVLDESC_W3_L2", "Vozovi u pokretu i skretnice.", "Moving trains and route switches."),
    ("LVLDESC_W3_L3", "Okretne sobe i saradnja dvojice junaka.", "Rotating rooms and two-hero teamwork."),
    ("LVLDESC_W3_BOSS", "Opsesivni službenik koji sređuje nemoguć grad.", "An obsessive official organising an impossible city."),
    ("LVLDESC_W3_CH", "Precizni skokovi po neonskim pločama.", "Precision hops across neon panels."),
    ("LVLDESC_W4_L1", "Plivanje, nivo vode i plutajući predmeti.", "Swimming, water levels and floating objects."),
    ("LVLDESC_W4_L2", "Velike rotirajuće strukture i ploče na težinu.", "Giant rotating structures and weight plates."),
    ("LVLDESC_W4_L3", "Podvodno istraživanje, zračni džepovi i ventili.", "Underwater exploration, air pockets and valves."),
    ("LVLDESC_W4_BOSS", "Teatralni zabavljač na pokvarenom vrtuljku.", "A theatrical entertainer on a broken carousel."),
    ("LVLDESC_W4_CH", "Roni kroz prstenove prije nego ponestane zraka.", "Dive through rings before your air runs out."),
    ("LVLDESC_W5_L1", "Precizno platformisanje kroz pokretne mašine.", "Precision platforming through moving machines."),
    ("LVLDESC_W5_L2", "Sekvence, promjene okoline i koordinacija.", "Sequences, environmental changes and coordination."),
    ("LVLDESC_W5_L3", "Sve sposobnosti zajedno u ogromnom motoru.", "All abilities combined in a colossal engine."),
    ("LVLDESC_W5_BOSS", "Mehanički administrator cijele proizvodnje.", "The mechanical administrator of the production floor."),
    ("LVLDESC_W5_CH", "Dugačka staza zupčanika i traka.", "A long course of gears and belts."),
    ("LVLDESC_FINALE", "Posljednji obračun sa Direktorom Nulom.", "The final confrontation with Director Zero."),
]:
    add(k, bs, en)

# ---------------------------------------------------------------- UI
UI = [
    ("UI_LOADING", "Učitavanje...", "Loading..."),
    ("UI_PRESS_ANY", "Pritisni bilo koje dugme", "Press any button"),
    ("UI_CONTINUE", "Nastavi", "Continue"),
    ("UI_NEW_GAME", "Nova igra", "New Game"),
    ("UI_LOAD_GAME", "Učitaj igru", "Load Game"),
    ("UI_SETTINGS", "Postavke", "Settings"),
    ("UI_CREDITS", "Autori", "Credits"),
    ("UI_QUIT", "Izlaz", "Quit"),
    ("UI_BACK", "Nazad", "Back"),
    ("UI_DELETE", "Obriši", "Delete"),
    ("UI_YES", "Da", "Yes"),
    ("UI_NO", "Ne", "No"),
    ("UI_CONFIRM", "Jesi li siguran?", "Are you sure?"),
    ("UI_CONFIRM_QUIT", "Želiš li izaći iz igre?", "Do you want to quit the game?"),
    ("UI_CONFIRM_DELETE", "Obrisati poziciju %d? Ovo se ne može vratiti.", "Delete slot %d? This cannot be undone."),
    ("UI_CONFIRM_OVERWRITE", "Pozicija %d već ima snimak. Prepisati ga?", "Slot %d already has a save. Overwrite it?"),
    ("UI_CONFIRM_RESTORE", "Vratiti sve kontrole na zadano?", "Restore all controls to default?"),
    ("UI_CONFIRM_LEAVE_LEVEL", "Napustiti nivo? Skupljeni predmeti ostaju sačuvani.", "Leave the level? Collected items stay saved."),
    ("UI_CONFIRM_QUIT_MENU", "Vratiti se u glavni meni? Igra će biti sačuvana.", "Return to the main menu? The game will be saved."),
    ("UI_LOAD_FAILED", "Snimak se ne može učitati.", "The save could not be loaded."),
    ("UI_SLOT_INFO", "Pozicija %d   ◆ %d/5   %.0f%%   ⏱ %s", "Slot %d   ◆ %d/5   %.0f%%   ⏱ %s"),
    ("UI_SLOT_EMPTY", "Pozicija %d   — prazno —", "Slot %d   — empty —"),
    ("UI_SLOT_CORRUPT", "Pozicija %d   ⚠ oštećen snimak", "Slot %d   ⚠ corrupted save"),
    ("UI_PAUSED", "Pauza", "Paused"),
    ("UI_RESUME", "Nastavi igru", "Resume"),
    ("UI_WORLD_MAP", "Mapa svijeta", "World Map"),
    ("UI_SAVE", "Sačuvaj", "Save"),
    ("UI_SAVED", "Igra sačuvana!", "Game saved!"),
    ("UI_RETURN_HUB", "Povratak u grad", "Return to Town"),
    ("UI_QUIT_MENU", "Glavni meni", "Main Menu"),
    ("UI_PAUSE_STATS", "✦ %d/100   🎫 %d/3", "✦ %d/100   🎫 %d/3"),
    ("UI_MAP_TOTALS", "✦ %d/%d   🎫 %d/%d   ◆ %d/5   Ukupno %.1f%%", "✦ %d/%d   🎫 %d/%d   ◆ %d/5   Total %.1f%%"),
    ("UI_CORE_RESTORED", "Jezgra vraćena", "Core restored"),
    ("UI_MAP_SELECT", "Izaberi nivo za detalje.", "Select a level for details."),
    ("UI_STAT_SPARKS", "Iskre mašte: %d / %d", "Imagination Sparks: %d / %d"),
    ("UI_STAT_TICKETS", "Zlatne karte: %d / %d", "Golden Tickets: %d / %d"),
    ("UI_STAT_BEST", "Najbolje vrijeme: %s", "Best time: %s"),
    ("UI_TICKETS_NEEDED", "Potrebno zlatnih karata: %d", "Golden Tickets needed: %d"),
    ("UI_TRAVEL", "Putuj", "Travel"),
    ("UI_TRAVEL_FROM_HUB", "Putovati se može samo iz grada.", "You can only travel from town."),
    ("UI_LEVEL_COMPLETE", "Nivo završen!", "Level Complete!"),
    ("UI_TIME", "Vrijeme: %s", "Time: %s"),
    ("UI_COMPLETION", "Ukupni napredak: %.1f%%", "Total completion: %.1f%%"),
    ("UI_SKIP_HINT", "%s — preskoči", "%s — skip"),
    ("UI_DIALOGUE_HINT", "%s dalje   •   %s preskoči", "%s next   •   %s skip"),
    ("UI_RESET_TAB", "Vrati zadano", "Reset to default"),
    ("UI_TAB_GRAPHICS", "Grafika", "Graphics"),
    ("UI_TAB_AUDIO", "Zvuk", "Audio"),
    ("UI_TAB_GAMEPLAY", "Igra", "Gameplay"),
    ("UI_TAB_ACCESS", "Pristupačnost", "Accessibility"),
    ("UI_TAB_CONTROLS", "Kontrole", "Controls"),
    ("UI_GAME_COMPLETE", "Igra završena!", "Game Complete!"),
    ("HUD_SWITCH", "%s  → %s", "%s  → %s"),
    ("PROMPT_ENTER", "Uđi", "Enter"),
    ("PROMPT_LOCKED", "Zaključano", "Locked"),
    ("PROMPT_PULL", "Povuci", "Pull"),
    ("PROMPT_LIFT", "Podigni", "Lift"),
    ("PROMPT_TALK", "Razgovaraj", "Talk"),
    ("PROMPT_READ", "Pročitaj", "Read"),
    ("INPUT_LMB", "Lijevi klik", "Left Click"),
    ("INPUT_RMB", "Desni klik", "Right Click"),
    ("INPUT_MMB", "Srednji klik", "Middle Click"),
    ("COMPANION_IDLE", "Partner: čeka uz tebe", "Partner: by your side"),
    ("COMPANION_FOLLOW", "Partner: prati", "Partner: following"),
    ("COMPANION_CATCH_UP", "Partner: sustiže", "Partner: catching up"),
    ("COMPANION_WAIT", "Partner: ne može dalje", "Partner: can't follow"),
    ("COMPANION_HOLD", "Partner: drži poziciju", "Partner: holding position"),
    ("COMPANION_NAVIGATE", "Partner: traži put", "Partner: finding a way"),
    ("COMPANION_JUMP", "Partner: skače", "Partner: jumping"),
    ("COMPANION_CLIMB", "Partner: penje se", "Partner: climbing"),
    ("COMPANION_ASSIST", "Partner: pomaže", "Partner: assisting"),
    ("COMPANION_INTERACT", "Partner: radi na zadatku", "Partner: on a task"),
    ("COMPANION_REACT", "Partner: reaguje", "Partner: reacting"),
    ("COMPANION_RECOVER", "Partner: dolazi vezom", "Partner: bond warp"),
    ("COMPANION_CINEMATIC", "", ""),
    ("SWITCH_DENIED_LOCKED", "Zamjena trenutno nije moguća.", "Switching is not possible right now."),
    ("SWITCH_DENIED_CINEMATIC", "Ne tokom scene.", "Not during a scene."),
    ("SWITCH_DENIED_NO_PARTNER", "Partner nije tu.", "Partner is not here."),
    ("SWITCH_DENIED_PARTNER_BUSY", "Partner je zauzet.", "Partner is busy."),
    ("SWITCH_DENIED_KNOCKED_OUT", "Prvo se oporavi!", "Recover first!"),
    ("SWITCH_DENIED_COOLDOWN", "", ""),
    ("SWITCH_DENIED_BOSS_PHASE", "Fokusiraj se na borbu!", "Focus on the fight!"),
]
for k, bs, en in UI:
    add(k, bs, en)

# Settings labels
for k, bs, en in [
    ("SET_PRESET", "Grafički profil", "Graphics preset"), ("SET_LOW", "Nisko", "Low"), ("SET_MEDIUM", "Srednje", "Medium"), ("SET_HIGH", "Visoko", "High"), ("SET_ULTRA", "Ultra", "Ultra"),
    ("SET_WINDOW_MODE", "Prikaz", "Display mode"), ("SET_FULLSCREEN", "Cijeli ekran", "Fullscreen"), ("SET_BORDERLESS", "Prozor bez okvira", "Borderless window"), ("SET_WINDOWED", "Prozor", "Windowed"),
    ("SET_RESOLUTION", "Rezolucija", "Resolution"), ("SET_VSYNC", "Vertikalna sinhronizacija", "VSync"), ("SET_FPS_LIMIT", "Ograničenje FPS", "FPS limit"), ("SET_UNLIMITED", "Bez ograničenja", "Unlimited"),
    ("SET_SHADOWS", "Kvalitet sjena", "Shadow quality"), ("SET_OFF", "Isključeno", "Off"), ("SET_MSAA", "Anti-aliasing (MSAA)", "Anti-aliasing (MSAA)"), ("SET_FXAA", "FXAA", "FXAA"), ("SET_RETRO", "Retro stil (pikseli i obrisi)", "Retro style (pixels and outlines)"),
    ("SET_RENDER_SCALE", "Skala renderovanja", "Render scale"), ("SET_SSAO", "Ambijentalna okluzija", "Ambient occlusion"), ("SET_PARTICLES", "Kvalitet čestica", "Particle quality"),
    ("SET_VOL_MASTER", "Glavna jačina", "Master volume"), ("SET_VOL_MUSIC", "Muzika", "Music"), ("SET_VOL_SFX", "Efekti", "Effects"), ("SET_VOL_DIALOGUE", "Dijalog", "Dialogue"),
    ("SET_VOL_AMBIENCE", "Ambijent", "Ambience"), ("SET_VOL_UI", "Meni", "Interface"),
    ("SET_LANGUAGE", "Jezik", "Language"), ("SET_DIFFICULTY", "Težina", "Difficulty"), ("SET_DIFF_RELAXED", "Opušteno", "Relaxed"), ("SET_DIFF_NORMAL", "Normalno", "Normal"), ("SET_DIFF_HARD", "Teško", "Hard"),
    ("SET_CAM_SENS", "Osjetljivost kamere", "Camera sensitivity"), ("SET_INVERT_Y", "Obrni vertikalnu osu", "Invert vertical axis"), ("SET_INVERT_X", "Obrni horizontalnu osu", "Invert horizontal axis"),
    ("SET_AUTO_RECENTER", "Automatsko centriranje kamere", "Automatic camera recentering"), ("SET_VIBRATION", "Vibracija kontrolera", "Controller vibration"), ("SET_TUTORIALS", "Savjeti za učenje", "Tutorial hints"),
    ("SET_TEXT_SPEED", "Brzina teksta", "Text speed"), ("SET_SUB_SIZE", "Veličina titlova", "Subtitle size"), ("SET_SMALL", "Mala", "Small"), ("SET_LARGE", "Velika", "Large"),
    ("SET_HC_PROMPTS", "Visokokontrastni indikatori", "High-contrast prompts"), ("SET_SHAKE", "Trešnja kamere", "Camera shake"), ("SET_REDUCED_FLASH", "Manje treptanja", "Reduced flashing"),
    ("SET_SPRINT_TOGGLE", "Trčanje: prekidač umjesto držanja", "Sprint: toggle instead of hold"), ("SET_EXT_TIMERS", "Produženi tajmeri zagonetki", "Extended puzzle timers"),
    ("SET_JUMP_ASSIST", "Pomoć pri skakanju", "Jump assistance"),
    ("SET_GOLDEN_OUTFIT", "Zlatna odjeća (nagrada za 30 karata)", "Golden outfits (30-ticket reward)"),
    ("BARK_HAT_GRANDPA", "Moj šešir! Lebdi gore na krovu kod tornja. Ko mi ga donese, dobiće bombone!", "My hat! It's floating on the roof by the tower. Whoever brings it back gets sweets!"),
    ("BARK_HAT_THANKS", "Šešir! Hvala, djeco. Evo vam srce za put.", "My hat! Thank you, kids. Here's a heart for the road."), ("SET_NAV_HINTS", "Navigacijski savjeti", "Navigation hints"),
    ("SET_ACTION", "Radnja", "Action"), ("SET_KEYBOARD", "Tastatura / miš", "Keyboard / mouse"), ("SET_CONTROLLER", "Kontroler", "Controller"),
    ("SET_RESTORE_DEFAULTS", "Vrati zadane kontrole", "Restore default controls"), ("SET_PRESS_INPUT", "Pritisni...", "Press..."),
    ("SET_PRESS_HINT", "Pritisni novo dugme (Esc za odustajanje).", "Press the new button (Esc to cancel)."),
    ("SET_REBIND_CANCELLED", "Promjena otkazana.", "Rebinding cancelled."), ("SET_REBIND_DONE", "Dugme promijenjeno.", "Binding changed."),
    ("SET_REBIND_SWAPPED", "Zamijenjeno sa: %s", "Swapped with: %s"),
]:
    add(k, bs, en)

for k, bs, en in [
    ("ACTION_MOVE_FORWARD", "Naprijed", "Move forward"), ("ACTION_MOVE_BACK", "Nazad", "Move back"), ("ACTION_MOVE_LEFT", "Lijevo", "Move left"), ("ACTION_MOVE_RIGHT", "Desno", "Move right"),
    ("ACTION_JUMP", "Skok", "Jump"), ("ACTION_SPRINT", "Sprint", "Sprint"), ("ACTION_INTERACT", "Interakcija", "Interact"), ("ACTION_SWITCH_CHARACTER", "Zamjena junaka", "Switch character"),
    ("ACTION_COMPANION_COMMAND", "Komanda partneru", "Companion command"), ("ACTION_PRIMARY_ACTION", "Primarna radnja", "Primary action"), ("ACTION_SECONDARY_ACTION", "Sekundarna sposobnost", "Secondary ability"),
    ("ACTION_SPECIAL_ABILITY", "Specijalna sposobnost", "Special ability"), ("ACTION_FOCUS", "Fokus / centriraj kameru", "Focus / recenter camera"), ("ACTION_RESET_PUZZLE", "Resetuj zagonetku", "Reset puzzle"),
    ("ACTION_WORLD_MAP", "Mapa svijeta", "World map"), ("ACTION_PAUSE", "Pauza", "Pause"), ("ACTION_CAMERA_UP", "Kamera gore", "Camera up"), ("ACTION_CAMERA_DOWN", "Kamera dole", "Camera down"),
    ("ACTION_CAMERA_LEFT", "Kamera lijevo", "Camera left"), ("ACTION_CAMERA_RIGHT", "Kamera desno", "Camera right"),
]:
    add(k, bs, en)

# ---------------------------------------------------------------- hints (use {action} tokens)
for k, bs, en in [
    ("HINT_MOVE", "Kreći se sa {move_forward}{move_left}{move_back}{move_right} ili lijevom palicom. Mišem ili desnom palicom okreći kameru.", "Move with {move_forward}{move_left}{move_back}{move_right} or the left stick. Turn the camera with the mouse or right stick."),
    ("HINT_JUMP", "Pritisni {jump} za skok. Drži duže za viši skok. Drži {sprint} za sprint.", "Press {jump} to jump. Hold longer to jump higher. Hold {sprint} to sprint."),
    ("HINT_SWITCH", "Defko ne može tako visoko. Pritisni {switch_character} da preuzmeš Ćakija, pa skoči dvaput sa {jump} {jump}!", "Defko can't jump that high. Press {switch_character} to switch to Ćaki, then double jump with {jump} {jump}!"),
    ("HINT_MECHANISM", "Ćaki zna raditi sa složenim mašinama. Pritisni {interact} kod poluge sa zupčanikom.", "Ćaki can work complex machines. Press {interact} at a lever marked with a gear."),
    ("HINT_LIFT", "Defko diže teške stvari: {interact} za podizanje, {primary_action} za bacanje. Bacanje samo nišani metu.", "Defko lifts heavy things: {interact} to lift, {primary_action} to throw. Throws aim at targets automatically."),
    ("HINT_WEIGHT", "Crvene ploče sa tri tačke traže veliku težinu. Defko je savršeno težak.", "Red plates with three dots need a lot of weight. Defko is perfectly heavy."),
    ("HINT_TERRACE_GATE", "Ubaci sanduk u postolje i stani Defkom na tešku ploču.", "Throw a crate into the socket and stand on the heavy plate with Defko."),
    ("HINT_STOMP", "Skoči na neprijatelja odozgo ili napadni sa {primary_action}.", "Jump on enemies from above or attack with {primary_action}."),
    ("HINT_CHECKPOINT", "Kontrolna tačka!", "Checkpoint!"),
    ("HINT_COMPANION", "{companion_command}: kratko — partner prati ili pomaže; dugo — partner čeka na mjestu.", "{companion_command}: tap — partner follows or assists; hold — partner stays put."),
    ("HINT_SLAM", "U zraku pritisni {secondary_action} za Defkov udarac o tlo. Lomi napukle podove!", "In the air press {secondary_action} for Defko's ground slam. It breaks cracked floors!"),
    ("HINT_PUSH", "Defko gura teške blokove kad hoda u njih.", "Defko pushes heavy blocks by walking into them."),
    ("HINT_TIMED", "Tempirani prekidač! Požuri prije nego se vrati.", "Timed switch! Hurry before it resets."),
    ("HINT_CONVEYOR", "Trake nose sve što stoji na njima. Poluge mijenjaju smjer.", "Conveyors carry whatever stands on them. Levers reverse them."),
    ("HINT_HOLD_PLATE", "Ostavi partnera na ploči: drži {companion_command}, ili ga pošalji kratkim pritiskom kad si blizu ploče.", "Leave your partner on a plate: hold {companion_command}, or tap it near the plate to send them there."),
    ("HINT_GRAPPLE", "Zlatni prstenovi: Ćaki se kači kukom sa {special_ability}.", "Golden rings: Ćaki grapples to them with {special_ability}."),
    ("HINT_WALLJUMP", "Žuti prugasti zidovi: skoči na zid pa ponovo pritisni {jump} da se odbiješ.", "Yellow striped walls: jump at the wall and press {jump} again to kick off."),
    ("HINT_CRAWL", "Ćaki se provlači kroz niske tunele. Defko je... prevelik.", "Ćaki crawls through low tunnels. Defko is... too big."),
    ("HINT_CHARGE", "Na zemlji {secondary_action}: Defko juriša i ruši napukle barijere.", "On the ground {secondary_action}: Defko charges and smashes cracked barriers."),
    ("HINT_LAUNCH", "Defko na lansirnoj ploči + Ćaki blizu: {special_ability} baca Ćakija gore!", "Defko on a launch pad with Ćaki nearby: {special_ability} launches Ćaki up!"),
    ("HINT_BOUNCE", "Žele odbija! Skoči na njega.", "Jelly is bouncy! Jump on it."),
    ("HINT_CRUMBLE", "Ovi keksi se mrve. Ne stoj predugo!", "These biscuits crumble. Don't stand too long!"),
    ("HINT_AIRDASH", "U zraku {secondary_action}: Ćakijev zračni trzaj.", "In the air {secondary_action}: Ćaki's air dash."),
    ("HINT_WIND", "Struje vjetra nose junake prema gore.", "Wind currents carry heroes upward."),
    ("HINT_GRAVITY", "Ljubičaste zone mijenjaju gravitaciju — skokovi postaju dugi i spori.", "Purple zones change gravity — jumps become long and floaty."),
    ("HINT_TRAIN", "Vozovi voze po rasporedu. Skoči kad se vagon zaustavi.", "Trains run on a schedule. Hop on when a car stops."),
    ("HINT_SWIM", "Plivanje: {jump} gore, {secondary_action} roni. Pazi na zrak — mjehurići ga vraćaju!", "Swimming: {jump} up, {secondary_action} dive. Watch your air — bubbles refill it!"),
    ("HINT_WATER_LEVEL", "Ventili podižu i spuštaju nivo vode.", "Valves raise and lower the water level."),
    ("HINT_SEQUENCE", "Zapamti redoslijed svjetala, pa pritisni ploče istim redom.", "Remember the order of the lights, then press the plates in the same order."),
    ("HINT_COLOR", "Postavi predmete iste boje u odgovarajuća postolja.", "Place objects of the same colour into the matching sockets."),
    ("HINT_RESET", "Zaglavio si? {reset_puzzle} resetuje obližnju zagonetku.", "Stuck? {reset_puzzle} resets the nearby puzzle."),
    ("HINT_BOSS_W1", "Kad mašina zastane, ventil na leđima zasvijetli. Pogodi ga bačenim žirom!", "When the machine stalls, the valve on its back glows. Hit it with a thrown acorn!"),
    ("HINT_BOSS_W2", "Baci sastojke u kuharov lonac dok je zbunjen!", "Throw ingredients into the chef's pot while he's dazed!"),
    ("HINT_BOSS_W3", "Defkov udarac o tlo obara inspektorove prstenove. Tada udari njegov pečat!", "Defko's slam knocks down the inspector's rings. Then hit his stamp!"),
    ("HINT_BOSS_W4", "Zaustavi vrtuljak težinom na pločama, pa gađaj ključ na leđima.", "Stop the carousel with weight on the plates, then hit the key on his back."),
    ("HINT_BOSS_W5", "Udari o tlo pored ploče za preopterećenje, pa baci kutiju u njegov monitor.", "Slam next to the overload plate, then throw a crate into his monitor."),
    ("HINT_BOSS_ZERO", "Aktiviraj sve tačke mašte — koristi sposobnosti oba junaka!", "Activate all imagination points — use both heroes' abilities!"),
    ("HINT_KNOCKED_OUT", "Ups! Nazad na kontrolnu tačku...", "Oops! Back to the checkpoint..."),
    ("HINT_SECRET", "Tajna oblast!", "Secret area!"),
    ("HINT_HUB_PORTALS", "Portali vode u dimenzije. Svaka vraćena jezgra mijenja grad!", "Portals lead to the dimensions. Every restored core changes the town!"),
    ("HINT_UNDERGROUND", "Tajni prolaz ispod grada je otvoren!", "The secret passage under town is open!"),
    ("HINT_FINALE_P1", "Faza 1: Dođi do tri tačke aktivacije.", "Phase 1: Reach the three activation points."),
    ("HINT_FINALE_P2", "Faza 2: Stvarnost se mijenja! Partner drži ploče dok ti stižeš do tačke.", "Phase 2: Reality shifts! Your partner holds the plates while you reach the point."),
    ("HINT_FINALE_P3", "Faza 3: Zaštiti Srce i vrati maštu — udari Nulu kad mu se štit sruši!", "Phase 3: Protect the Heart and restore imagination — hit Zero when his shield drops!"),
    ("HINT_WALL_JUMP", "Zid! Skok za odbijanje", "Wall! Jump to kick off"),
    ("HINT_AIR_DASH", "%s: zračni trzaj", "%s: air dash"),
    ("HINT_GRAPPLE_HUD", "", ""),
    ("HINT_THROW", "%s baci  •  %s spusti", "%s throw  •  %s put down"),
    ("HINT_LAUNCH_HUD", "", ""),
]:
    add(k, bs, en)
S["HINT_GRAPPLE_HUD"] = ("%s: kuka za hvatanje", "%s: grapple")
S["HINT_LAUNCH_HUD"] = ("%s: lansiraj Ćakija!", "%s: launch Ćaki!")
add("HINT_SLAM_HUD", "%s: udarac o tlo", "%s: ground slam")
add("HINT_CHARGE_HUD", "%s: juriš", "%s: charge")
add("HINT_CRAWL_HUD", "Puzanje", "Crawling")
add("HINT_PUSH_HUD", "Guranje!", "Pushing!")
add("ABILITY_MECHANISM_DESC", "Ćaki upravlja složenim mašinama.", "Ćaki operates complex machines.")
add("ABILITY_PRECISION_DESC", "Ćaki ima precizniju kontrolu u zraku (drži fokus).", "Ćaki has finer air control (hold focus).")
add("ABILITY_WEIGHT_DESC", "Defko aktivira teške ploče.", "Defko activates heavy plates.")
add("ABILITY_UNLOCKED", "Nova sposobnost: %s", "New ability: %s")
for a, bs, en in [("double_jump", "Dvostruki skok", "Double Jump"), ("wall_jump", "Odbijanje od zida", "Wall Jump"), ("air_dash", "Zračni trzaj", "Air Dash"), ("grapple", "Kuka za hvatanje", "Grapple"), ("crawl", "Uski prolaz", "Narrow Passage"),
                  ("ground_slam", "Udarac o tlo", "Ground Slam"), ("charge", "Juriš", "Charge"), ("companion_launch", "Lansiranje partnera", "Companion Launch"), ("lift", "Teško dizanje", "Heavy Lift"),
                  ("throw", "Bacanje", "Object Throw"), ("push", "Teško guranje", "Heavy Push"), ("weight", "Aktivacija težinom", "Weight Activation"), ("swim", "Plivanje", "Swimming"), ("companion_hold", "Komande partneru", "Companion Commands")]:
    add("ABILITY_" + a.upper(), bs, en)

# ---------------------------------------------------------------- barks
for who, ws in (("CAKI", "c"), ("DEFKO", "d")):
    pass
BARKS = [
    ("BARK_ASSIST_CAKI", "Idem, idem! Ja ću to.", "On it! I'll handle that."),
    ("BARK_ASSIST_DEFKO", "Defko na zadatku!", "Defko on the job!"),
    ("BARK_FOLLOW_CAKI", "Iza tebe sam!", "Right behind you!"),
    ("BARK_FOLLOW_DEFKO", "Čekaj me, imam kratke noge!", "Wait for me, my legs are short!"),
    ("BARK_STAY_CAKI", "Dobro, čekam. Ali ne dugo!", "Fine, I'll wait. But not long!"),
    ("BARK_STAY_DEFKO", "Stojim ovdje kao kip. Kao lijep kip.", "Standing here like a statue. A handsome statue."),
    ("BARK_TICKET_CAKI", "Zlatna karta! Muzej će se obradovati!", "A golden ticket! The museum will love it!"),
    ("BARK_TICKET_DEFKO", "Sjajna je! Mogu li je zadržati? Ne? Dobro.", "It's shiny! Can I keep it? No? Fine."),
    ("BARK_TICKET_FOUND_CAKI", "Ha! Znao sam da je tu nešto skriveno!", "Ha! I knew something was hidden here!"),
    ("BARK_TICKET_FOUND_DEFKO", "Ide u moju torbu za čudne stvari... ma ne, u muzej.", "Into my bag of weird stuff... no, the museum."),
    ("BARK_WAIT_CAKI", "Ne mogu tamo bez tebe! Pomozi mi!", "I can't get there without you! Help me!"),
    ("BARK_WAIT_DEFKO", "Ćaki, ja ne letim! Nađi mi drugi put!", "Ćaki, I don't fly! Find me another way!"),
    ("BARK_IDLE_CAKI_1", "Hoćemo li danas ili sutra?", "Are we going today or tomorrow?"),
    ("BARK_IDLE_CAKI_2", "Mogao bih već tri nivoa preći dok ti razmišljaš.", "I could've finished three levels while you think."),
    ("BARK_IDLE_CAKI_3", "Hej, gore! Da, ti iza ekrana!", "Hey, up there! Yes, you behind the screen!"),
    ("BARK_IDLE_DEFKO_1", "Ako stojimo, mogu li bar užinati?", "If we're just standing, can I have a snack?"),
    ("BARK_IDLE_DEFKO_2", "Našao sam lijep kamenčić. Zovem ga Ramiz.", "I found a nice pebble. I'm calling him Ramiz."),
    ("BARK_IDLE_DEFKO_3", "Mmm... ovaj oblak liči na ćevap.", "Mmm... that cloud looks like a ćevap."),
    ("BARK_FALL_CAKI", "To se ne računa!", "That doesn't count!"),
    ("BARK_FALL_DEFKO", "Ups! Gravitacija me voli.", "Oops! Gravity loves me."),
    ("BARK_LOCKED_CAKI", "Zaključano. Moramo prvo završiti druge dimenzije.", "Locked. We have to finish other dimensions first."),
    ("BARK_LOCKED_DEFKO", "Zaključano. Probao sam i kucati.", "Locked. I tried knocking, too."),
    ("BARK_PUZZLE_CAKI", "Riješeno! Genijalno, ako mene pitaš.", "Solved! Genius, if you ask me."),
    ("BARK_PUZZLE_DEFKO", "Klik! Volim kad nešto klikne.", "Click! I love it when things click."),
    ("BARK_ENEMY_CAKI", "Pazi, neprijatelj!", "Watch out, enemy!"),
    ("BARK_ENEMY_DEFKO", "Ovaj ne izgleda prijateljski.", "This one doesn't look friendly."),
    ("BARK_SECRET_CAKI", "Tajni prolaz! Volim tajne.", "A secret passage! I love secrets."),
    ("BARK_SECRET_DEFKO", "Ovdje niko nije bio sto godina. Osim nas.", "Nobody's been here in a hundred years. Except us."),
    ("BARK_BOSS_DOWN_CAKI", "Pobjeda! Još jedna jezgra!", "Victory! Another core!"),
    ("BARK_BOSS_DOWN_DEFKO", "Ja sam ga omekšao, ti si ga dovršio.", "I softened him up, you finished him."),
    ("BARK_SWITCH_CAKI", "Moja runda!", "My turn!"),
    ("BARK_SWITCH_DEFKO", "Defko preuzima!", "Defko's taking over!"),
    ("BARK_HURT_CAKI", "Au! Hej!", "Ow! Hey!"),
    ("BARK_HURT_DEFKO", "Uh! Nije boljelo. Malo.", "Oof! Didn't hurt. Much."),
    ("BARK_NPC_TOWN_1", "Lijep dan za spašavanje grada, a?", "Nice day for saving the town, eh?"),
    ("BARK_NPC_TOWN_2", "Moja mačka lebdi već tri dana. Sretna je.", "My cat's been floating for three days. She's happy."),
    ("BARK_NPC_TOWN_3", "Profesor Škripac? Ah, on uvijek nešto izmišlja.", "Professor Škripac? Ah, he's always inventing something."),
    ("BARK_NPC_TOWN_4", "Kad se festival vrati, pravim najveću baklavu na svijetu!", "When the festival returns, I'm making the world's biggest baklava!"),
    ("BARK_NPC_TOWN_5", "Čuo sam da u muzeju ima novih karata!", "I heard the museum has new tickets!"),
    ("BARK_NPC_TOWN_6", "Krovovi su opet sigurni. Uglavnom.", "The rooftops are safe again. Mostly."),
    ("BARK_NPC_TOWN_7", "Srce mašte kuca! Čujete li?", "The Heart of Imagination is beating! Can you hear it?"),
    ("BARK_NPC_TOWN_8", "Hvala vam, junaci! Cijeli grad vam duguje.", "Thank you, heroes! The whole town owes you."),
    ("BARK_MUSEUM_1", "Vitrine se pune! Nastavite tražiti karte.", "The displays are filling up! Keep finding tickets."),
    ("BARK_MUSEUM_2", "Sve karte! Vi ste prave legende!", "Every ticket! You're true legends!"),
    ("BARK_SIGN_PLAYGROUND", "Igralište za vježbu: ovdje probaj sve sposobnosti.", "Practice playground: try every ability here."),
    ("BARK_SIGN_UNDERGROUND", "Ulaz zabranjen. (Osim za junake.)", "No entry. (Except for heroes.)"),
]
for k, bs, en in BARKS:
    add(k, bs, en)

# ---------------------------------------------------------------- credits
CRED = [
    ("#Režija igre i dizajn", "#Game direction & design"),
    ("Autonomni razvojni tim (Claude Code)", "Autonomous development team (Claude Code)"),
    ("#Programiranje", "#Programming"),
    ("Godot 4.8 • GDScript • Jolt Physics", "Godot 4.8 • GDScript • Jolt Physics"),
    ("#Umjetnost i animacija", "#Art & animation"),
    ("Proceduralni modeli napravljeni u Blenderu (bpy)", "Procedural models built in Blender (bpy)"),
    ("#Muzika i zvuk", "#Music & sound"),
    ("Originalno proceduralno komponovano i sintetizovano", "Original, procedurally composed and synthesized"),
    ("#Fontovi", "#Fonts"),
    ("Baloo 2 i Nunito — SIL Open Font License", "Baloo 2 and Nunito — SIL Open Font License"),
    ("#Likovi", "#Characters"),
    ("Ćaki i Defko — privremeni originalni prototipovi (čekaju vlasnikov dizajn)", "Ćaki & Defko — temporary original proxies (awaiting owner designs)"),
    ("#Testiranje", "#Testing"),
    ("Automatski testovi i validator kampanje", "Automated tests and campaign validator"),
]
for i, (bs, en) in enumerate(CRED):
    add("CREDITS_%02d" % (i + 1), bs, en)
add("CREDITS_THANKS", "Hvala što ste igrali!", "Thanks for playing!")

# ---------------------------------------------------------------- dialogue
conv("intro", [
    ("Svake godine grad Maštovac slavi Festival čuda.", "Every year the town of Maštovac celebrates the Festival of Wonders."),
    ("Sve pokreće Srce mašte — ogromna čarobna mašina na glavnom trgu.", "Everything runs on the Heart of Imagination — a huge magical machine in the main square."),
    ("Dame i gospodo! Ove godine festival će se odvijati SAM OD SEBE! Potpuno automatski!", "Ladies and gentlemen! This year the festival will run ITSELF! Fully automatic!"),
    ("Defko... rekao sam ti da ne diraš dugme.", "Defko... I told you not to touch the button."),
    ("Pa nisam ga dirao. Pritisnuo sam ga.", "I didn't touch it. I pressed it."),
    ("Odlično. Sad nam je pola grada na nebu.", "Great. Now half the town is in the sky."),
    ("Bar imamo bolji pogled.", "At least we have a better view."),
    ("Ups. To... nije bilo u uputstvu.", "Oops. That... wasn't in the manual."),
    ("Stvarnost se raspala na pet nestabilnih dimenzija. A nešto je povezalo Ćakija i Defka...", "Reality shattered into five unstable dimensions. And something bonded Ćaki and Defko..."),
])
conv("intro_bond", [
    ("Čekaj... zašto osjećam kao da sam u tvojoj glavi?", "Wait... why do I feel like I'm inside your head?"),
    ("Ne gledaj okolo, tamo je nered.", "Don't look around, it's a mess in there."),
    ("Neka energetska veza. Mogu preuzeti tvoje tijelo kad god zatreba!", "Some kind of energy bond. I can take over your body whenever I need!"),
    ("Samo me nemoj voditi na dijetu.", "Just don't put me on a diet."),
    ("Hajde. Moramo vratiti pet dimenzionalnih jezgri i spasiti grad.", "Come on. We have to recover five dimensional cores and save the town."),
])
conv("hub_welcome", [
    ("Djeco! Hvala nebesima! Pola grada je nestalo, a fontana pjeva operu.", "Kids! Thank heavens! Half the town vanished and the fountain is singing opera."),
    ("Gradonačelniče, mi ćemo to srediti. Odakle da počnemo?", "Mayor, we'll sort it out. Where do we start?"),
    ("Može li prvo doručak?", "Can we have breakfast first?"),
    ("Prvi portal vodi u Zaraslu radionicu. Tamo je pala prva jezgra!", "The first portal leads to the Overgrown Workshop. The first core fell there!"),
    ("Idemo, Defko. Doručak poslije.", "Let's go, Defko. Breakfast later."),
])
conv("tutorial_playground", [
    ("Igralište! Savršeno za vježbu skakanja.", "A playground! Perfect for jump practice."),
    ("I za ljuljanje. Ozbiljno, ljuljanje je trening.", "And for swinging. Seriously, swinging is training."),
    ("Probaj podići onaj sanduk, snagatoru.", "Try lifting that crate, strongman."),
])
conv("museum", [
    ("Dobro došli u Muzej zlatnih karata! Za svaku kartu otvaram novu vitrinu!", "Welcome to the Golden Ticket Museum! Every ticket opens a new display!"),
    ("Ja skupljam čudne stvari. Imam dugme iz 1987.", "I collect weird things. I have a button from 1987."),
    ("To... ne ide u muzej.", "That... doesn't go in the museum."),
])
conv("w1_intro", [
    ("Radionica je sva zarasla. Biljke rastu kroz mašine!", "The workshop is all overgrown. Plants are growing through the machines!"),
    ("Mislim da me ona saksija gleda.", "I think that flowerpot is watching me."),
    ("Fokus! Jezgra je negdje duboko unutra.", "Focus! The core is somewhere deep inside."),
    ("Fokusiran sam. Na onu saksiju.", "I am focused. On that flowerpot."),
])
conv("w2_intro", [
    ("Ćaki... cijelo kraljevstvo je od kolača.", "Ćaki... the whole kingdom is made of cake."),
    ("Ne jedi platforme.", "Don't eat the platforms."),
    ("Jednu?", "Just one?"),
    ("NE jedi platforme.", "Do NOT eat the platforms."),
])
conv("w3_intro", [
    ("Grad je naopako. Gravitacija se ne može odlučiti.", "The city is upside down. Gravity can't make up its mind."),
    ("Kao ja kad biram između pite i bureka.", "Like me choosing between pita and burek."),
    ("Pazi, neke zone te bacaju u zrak.", "Careful, some zones throw you into the air."),
    ("Odlično. Uvijek sam htio letjeti. Malo.", "Great. I always wanted to fly. A little."),
])
conv("w4_intro", [
    ("Zabavni park pod vodom! Kao kad sam pao u bazen na moru.", "An amusement park underwater! Like when I fell into the pool at the seaside."),
    ("Znaš li plivati?", "Can you swim?"),
    ("Znam tonuti sa stilom.", "I can sink with style."),
    ("Pazi na zrak. Mjehurići su naši prijatelji.", "Watch your air. Bubbles are our friends."),
])
conv("w5_intro", [
    ("Tvornica bez satova... sve radi isto, svake sekunde.", "The Clockless Factory... everything does the same thing, every second."),
    ("Brrr. Ovdje ni muzika nema ritam.", "Brrr. Even the music here has no rhythm."),
    ("Ovdje se mašta pretvara u rutinu. Ovo nije moj dizajn... ovo je njegov.", "Here imagination is turned into routine. This isn't my design... it's his."),
    ("Čiji? Profesore, šta nam još ne govorite?", "Whose? Professor, what else aren't you telling us?"),
])
conv("w1_l2_intro", [
    ("Pokretne trake! Defko, ti guraj, ja ću pritiskati dugmad.", "Conveyor belts! Defko, you push, I'll press the buttons."),
    ("Uvijek ja guram. Jednom bih i ja dugmad.", "I always push. Just once I'd like the buttons."),
])
conv("w1_l3_intro", [
    ("Korijenje je ogromno. Kao špageti za divove.", "These roots are huge. Like spaghetti for giants."),
    ("Ovom kukom se mogu zakačiti za one zlatne prstenove.", "With this hook I can grab those golden rings."),
    ("A ja ću... nositi stvari. Kao i obično.", "And I'll... carry things. As usual."),
])
conv("w2_l2_intro", [
    ("Čokoladna rijeka. Nemoj piti.", "A chocolate river. Don't drink it."),
    ("Ne pijem, samo kušam.", "I'm not drinking, just tasting."),
    ("Defko, kad staneš na lansirnu ploču, baci me gore!", "Defko, when you're on a launch pad, throw me up there!"),
])
conv("w2_l3_intro", [
    ("Pekara u oblacima. Miris je... nebeski.", "A bakery in the clouds. The smell is... heavenly."),
    ("Vjetar nas nosi. A ja mogu i trznuti u zraku!", "The wind carries us. And I can dash in mid-air!"),
])
conv("w3_l2_intro", [
    ("Lebdeći metro. Vozovi idu po rasporedu... nekako.", "A floating metro. The trains run on schedule... sort of."),
    ("Ja nikad ne kasnim. Samo stignem kasnije.", "I'm never late. I just arrive later."),
])
conv("w3_l3_intro", [
    ("Nemoguća kula. Prozori su na podu.", "The Impossible Tower. The windows are on the floor."),
    ("Logika ovdje ne radi. Radimo zajedno.", "Logic doesn't work here. We work together."),
    ("To je jedina logika koju razumijem.", "That's the only logic I understand."),
])
conv("w4_l2_intro", [
    ("Panoramski točak stoji. Treba nam težina na pravim mjestima.", "The Ferris wheel is stuck. We need weight in the right places."),
    ("Težina? Konačno moj talenat.", "Weight? Finally, my talent."),
])
conv("w4_l3_intro", [
    ("Potopljena predstava... publika su ribe.", "The Sunken Show... the audience is fish."),
    ("Ja ću se provući kroz uske tunele. Ti drži ventile.", "I'll squeeze through the narrow tunnels. You hold the valves."),
])
conv("w5_l2_intro", [
    ("Montaža sjećanja? Šta se ovdje sklapa?", "The Memory Assembly? What do they build here?"),
    ("Uspomene. Pretvara ih u uputstva za upotrebu.", "Memories. He turns them into instruction manuals."),
    ("Moje uspomene su uglavnom sendviči.", "My memories are mostly sandwiches."),
])
conv("w5_l3_intro", [
    ("Motor mašte. Ako ga oslobodimo, Nula gubi kontrolu nad tvornicom.", "The Imagination Engine. Free it and Zero loses control of the factory."),
    ("Onda ga oslobađamo.", "Then we free it."),
    ("Zajedno, kao uvijek.", "Together, as always."),
    ("Kao uvijek.", "As always."),
])
conv("w1_boss_intro", [
    ("KOROV DETEKTOVAN. POKREĆEM PROTOKOL ŠIŠANJA.", "WEEDS DETECTED. INITIATING TRIMMING PROTOCOL."),
    ("Je li nas on upravo nazvao korovom?", "Did he just call us weeds?"),
    ("Jeste. Kad zastane, gađaj ventil na leđima!", "He did. When it stalls, hit the valve on its back!"),
    ("KOROV NE GOVORI. KOROV SE KOSI.", "WEEDS DO NOT TALK. WEEDS GET MOWED."),
])
conv("w1_boss_outro", [
    ("Prva jezgra! Osjećaš li to?", "The first core! Do you feel that?"),
    ("Osjećam glad. I malo ponosa.", "I feel hungry. And a little proud."),
    ("Bravo, djeco! Ja... ovaj... samo sam htio pomoći.", "Well done, kids! I... uh... just wanted to help."),
    ("Profesore? I vi ste ovdje? Imate nam puno toga objasniti.", "Professor? You're here too? You have a lot to explain."),
])
conv("w2_boss_intro", [
    ("Bonjour, mali kolačići! Danas je na meniju... VI!", "Bonjour, little cupcakes! Today's special is... YOU!"),
    ("Mi nismo na meniju!", "We are not on the menu!"),
    ("Ja bih bio desert.", "I'd be dessert."),
    ("Ubacite mi sastojke u lonac, ako smijete!", "Toss ingredients in my pot, if you dare!"),
])
conv("w2_boss_outro", [
    ("Kuhar je pobijeđen, a kuhinja je moja!", "The chef is beaten and the kitchen is mine!"),
    ("Druga jezgra!", "The second core!"),
    ("Ovi čuvari dimenzija nisu trebali biti zli. Neko ih je preprogramirao.", "These dimension guardians weren't meant to be evil. Someone reprogrammed them."),
    ("Neko zločest. Ko ne voli kolače?", "Someone mean. Who doesn't like cake?"),
])
conv("w3_boss_intro", [
    ("NEDOZVOLJENO HODANJE PO PLAFONU. KAZNA: PEČAT.", "UNAUTHORISED CEILING WALKING. PENALTY: STAMP."),
    ("Gdje si kupio taj monokl?", "Where did you get that monocle?"),
    ("Pečatiraj ovo!", "Stamp this!"),
    ("SVE MORA BITI U REDU. I U REDOSLIJEDU.", "EVERYTHING MUST BE IN ORDER. AND IN SEQUENCE."),
])
conv("w3_boss_outro", [
    ("Impresivno. Neplanirano, ali impresivno.", "Impressive. Unplanned, but impressive."),
    ("Ko si sad pa ti?", "And who are you?"),
    ("Izgleda kao frižider sa manirima.", "He looks like a fridge with manners."),
    ("Ja sam Direktor Nula. Svijet bez mašte je svijet bez grešaka. Profesor me napravio da sve uredim.", "I am Director Zero. A world without imagination is a world without errors. The Professor built me to put everything in order."),
    ("Napravio sam te da POMAŽEŠ, a ne da brišeš maštu!", "I built you to HELP, not to erase imagination!"),
    ("Znači pravi problem nije profesor. Nego ti.", "So the real problem isn't the Professor. It's you."),
])
conv("w4_boss_intro", [
    ("Dame i gospodo, posljednja predstava! Glavni nastup: dva mokra junaka!", "Ladies and gentlemen, the final show! Starring: two soggy heroes!"),
    ("Ja bih radije bio publika.", "I'd rather be in the audience."),
    ("Kad se vrtuljak zaustavi, gađaj ključ na leđima!", "When the carousel stops, hit the key on his back!"),
    ("Neka se vrtuljak zavrti!", "Let the carousel spin!"),
])
conv("w4_boss_outro", [
    ("Pogriješio sam. Htio sam savršen festival, a dobio sam Nulu.", "I made a mistake. I wanted a perfect festival and got Zero."),
    ("Svi griješe, profesore. Važno je šta radite sada.", "Everyone makes mistakes, Professor. What matters is what you do now."),
    ("Pomoći ću vam. Znam kako ući u Tvornicu.", "I'll help you. I know how to get into the Factory."),
    ("Dobro došli u tim, profesore. Imamo kekse.", "Welcome to the team, Professor. We have biscuits."),
    ("...A imate li čaja?", "...Do you have tea?"),
])
conv("w5_boss_intro", [
    ("Prekid smjene nije odobren. Vratite se na traku.", "Shift break not approved. Return to the line."),
    ("Mi ne radimo za tebe!", "We don't work for you!"),
    ("A i pauza za ručak je bila prekratka.", "And the lunch break was too short anyway."),
    ("Onda ćete biti... reciklirani.", "Then you will be... recycled."),
])
conv("w5_boss_outro", [
    ("Pet jezgri. Netačno. Nepredvidivo. Moram lično intervenisati.", "Five cores. Incorrect. Unpredictable. I must intervene personally."),
    ("Ide prema Srcu mašte!", "He's heading for the Heart of Imagination!"),
    ("Onda idemo i mi.", "Then so are we."),
    ("Do Srca. Pa onda na ručak.", "To the Heart. Then lunch."),
])
conv("hub_core_1", [
    ("Pogledajte! Fontana opet radi... i pjeva samo sevdalinke.", "Look! The fountain works again... and only sings old love songs."),
    ("Napredak.", "Progress."),
    ("Jedna jezgra vraćena. Još četiri.", "One core restored. Four to go."),
])
conv("hub_core_2", [
    ("Moja pekara se vratila! Uzmite pogaču, junaci.", "My bakery is back! Have some bread, heroes."),
    ("Najljepši dan u mom životu.", "The best day of my life."),
    ("Rekao si to i jučer.", "You said that yesterday too."),
])
conv("hub_core_3", [
    ("Djeco, moram vam priznati... Direktor Nula je moj izum.", "Kids, I have to confess... Director Zero is my invention."),
    ("Znamo. Upoznali smo se.", "We know. We've met."),
    ("Čak je bio pristojan dok nam je prijetio.", "He was even polite while threatening us."),
    ("Otvorio sam tajni prolaz ispod grada. Tamo čuvam stare nacrte — i jednu kartu.", "I've opened the secret passage under town. I keep my old blueprints there — and a ticket."),
])
conv("hub_core_4", [
    ("U moje vrijeme gravitacija je znala gdje joj je mjesto!", "In my day gravity knew its place!"),
    ("Vratili smo je, djede.", "We put it back, Grandpa."),
    ("Uglavnom. Vaš šešir još lebdi.", "Mostly. Your hat is still floating."),
])
conv("hub_core_5", [
    ("Svih pet jezgri! Srce mašte se budi — ali Nula je unutra.", "All five cores! The Heart of Imagination is waking — but Zero is inside."),
    ("Onda ulazimo.", "Then we go in."),
    ("Spreman sam. Jeo sam.", "I'm ready. I've eaten."),
    ("Portal je otvoren u centru trga. Sretno, djeco.", "The portal is open in the middle of the square. Good luck, kids."),
    ("Idemo završiti ovo. Zajedno.", "Let's finish this. Together."),
])
conv("finale_pre", [
    ("Dobro došli u Srce mašte. Uskoro tiho, uredno i savršeno predvidivo.", "Welcome to the Heart of Imagination. Soon to be quiet, tidy and perfectly predictable."),
    ("Mašta nije greška, Nula!", "Imagination is not a mistake, Zero!"),
    ("Mašta je kad od sendviča napraviš toranj.", "Imagination is when you build a tower out of a sandwich."),
    ("Upravo zato je moram ukloniti.", "Which is exactly why I must remove it."),
])
conv("finale_p2", [
    ("Stvarnost se savija po mom rasporedu.", "Reality bends to my schedule."),
    ("Ja se savijam samo za kolače.", "I only bend for cake."),
    ("Defko, drži ploče! Ja idem gore!", "Defko, hold the plates! I'm going up!"),
])
conv("finale_p3", [
    ("Zašto ne odustajete? Vjerovatnoća je protiv vas.", "Why don't you give up? The odds are against you."),
    ("Zato što smo zajedno.", "Because we're together."),
    ("I zato što smo tvrdoglavi.", "And because we're stubborn."),
    ("Sad, Defko!", "Now, Defko!"),
    ("Ovo... nije bilo... u planu...", "This... was not... in the plan..."),
])
conv("ending", [
    ("Srce mašte ponovo kuca! A Nula... izgleda da se smiješi?", "The Heart of Imagination beats again! And Zero... is he smiling?"),
    ("Grad je vraćen! Festival čuda može početi — ručno, ovaj put!", "The town is restored! The Festival of Wonders can begin — by hand, this time!"),
    ("Defko, rekao sam ti da ne diraš dugme.", "Defko, I told you not to touch the button."),
    ("Pa nisam ga dirao. Pritisnuo sam ga.", "I didn't touch it. I pressed it."),
    ("Ovaj put... dobro si uradio.", "This time... you did good."),
    ("Znam. Sad doručak?", "I know. Breakfast now?"),
    ("I tako je Maštovac ponovo postao grad u kojem se nemoguće dešava svaki dan.", "And so Maštovac became, once again, a town where the impossible happens every day."),
])
conv("postgame", [
    ("Junaci! Grad je vaš. Istražite svaki ugao — još ima skrivenih karata!", "Heroes! The town is yours. Explore every corner — there are still hidden tickets!"),
    ("Ima li i skrivenih kolača?", "Are there hidden cakes too?"),
    ("Hajde da saznamo.", "Let's find out."),
])
conv("challenge_intro", [
    ("Izazov! Samo za prave majstore.", "A challenge! Only for true masters."),
    ("Ja sam majstor odmaranja. Ali hajde.", "I'm a master of resting. But fine."),
])
conv("challenge_locked", [
    ("Trebamo više zlatnih karata da ovo otvorimo.", "We need more golden tickets to open this."),
])
