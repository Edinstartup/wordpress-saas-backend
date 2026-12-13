extends TestCase
## Localization completeness (bs + en), dialogue keys and font glyph coverage.


func test_all_keys_have_both_languages() -> void:
	var f := FileAccess.open("res://localization/strings.csv", FileAccess.READ)
	check(f != null, "strings.csv exists")
	var header: PackedStringArray = f.get_csv_line()
	check(header.size() == 3 and header[1] == "bs" and header[2] == "en", "columns keys,bs,en")
	var n: int = 0
	var bad: Array[String] = []
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.size() < 3 or row[0] == "":
			continue
		n += 1
		if (row[1] == "" or row[2] == "") and not row[0].begins_with("COMPANION_CINEMATIC") and not row[0].begins_with("SWITCH_DENIED_COOLDOWN") and not row[0].ends_with("_HUD") and row[0] != "HINT_GRAPPLE_HUD":
			bad.append(row[0])
	check(n > 400, "has hundreds of strings (%d)" % n)
	check(bad.is_empty(), "no empty translations: %s" % ", ".join(bad))


func test_dialogue_keys_exist() -> void:
	TranslationServer.set_locale("bs")
	for key: String in DialogueDB.all_keys():
		check(tr(key) != key, "translation for %s" % key)
	TranslationServer.set_locale("en")
	for key: String in DialogueDB.all_keys():
		check(tr(key) != key, "english for %s" % key)
	TranslationServer.set_locale(str(SettingsManager.get_value("gameplay", "language")))


func test_bosnian_glyphs_in_fonts() -> void:
	for path: String in [UITheme.DISPLAY_FONT, UITheme.BODY_FONT]:
		var font: FontFile = load(path)
		for ch: String in "ČčĆćŠšŽžĐđ":
			check(font.has_char(ch.unicode_at(0)), "%s has %s" % [path.get_file(), ch])


func test_locale_switch() -> void:
	TranslationServer.set_locale("bs")
	check(tr("UI_NEW_GAME") == "Nova igra", "Bosnian menu text")
	TranslationServer.set_locale("en")
	check(tr("UI_NEW_GAME") == "New Game", "English menu text")
	TranslationServer.set_locale(str(SettingsManager.get_value("gameplay", "language")))
