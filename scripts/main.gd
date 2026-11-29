extends Control

const CombatEngineScript = preload("res://scripts/combat_engine.gd")
var combat
var page := "menu"
var content: VBoxContainer
var title_label: Label
var status_label: Label
var name_input: LineEdit
var selected_origin := "Esperimento"
var selected_power := "Energia cosmica"
var selected_difficulty := "Normale"
var current_quest := 0
var combat_action_busy := false
var battle_hero_art: TextureRect
var battle_enemy_art: TextureRect
var battle_ally_art: TextureRect

const BG := Color("#090e1c")
const PANEL := Color("#141e35")
const ACCENT := Color("#8b5cf6")
const CYAN := Color("#38bdf8")
const TEXT := Color("#e8edff")

func _ready() -> void:
	_build_shell()
	show_menu()

func _build_shell() -> void:
	var background := ColorRect.new()
	background.set_script(preload("res://scripts/nexus_backdrop.gd"))
	background.color = BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	move_child(background, 0)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var brand := Label.new()
	brand.text = "✦  MULTIVERSE  /  INFINITE LEGACY"
	brand.add_theme_font_size_override("font_size", 25)
	brand.add_theme_color_override("font_color", CYAN)
	header.add_child(brand)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	status_label = Label.new()
	status_label.add_theme_color_override("font_color", TEXT)
	header.add_child(status_label)
	var rule := HSeparator.new()
	root.add_child(rule)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	root.add_child(body)
	var nav_panel := PanelContainer.new()
	nav_panel.custom_minimum_size.x = 224
	nav_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nav_panel.add_theme_stylebox_override("panel", _make_panel_style(Color("#101a30"), Color("#293b62")))
	body.add_child(nav_panel)
	var nav := VBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	nav_panel.add_child(nav)
	var nav_title := Label.new()
	nav_title.text = "NEXUS NETWORK"
	nav_title.add_theme_font_size_override("font_size", 17)
	nav_title.add_theme_color_override("font_color", CYAN)
	nav.add_child(nav_title)
	var nav_subtitle := Label.new()
	nav_subtitle.text = "CENTRO DI COMANDO"
	nav_subtitle.add_theme_font_size_override("font_size", 10)
	nav_subtitle.add_theme_color_override("font_color", Color("#8295bb"))
	nav.add_child(nav_subtitle)
	nav.add_child(HSeparator.new())
	for pair in [["CENTRALE","menu"],["PERSONAGGIO","character"],["COMBATTIMENTO","combat"],["DIMENSIONI","world"],["SQUADRA","team"],["INVENTARIO","inventory"],["POTERI","powers"],["MISSIONI","quests"],["DIARIO","journal"],["SALVATAGGI","saves"]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size.y = 44
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style_button(b)
		b.pressed.connect(_navigate.bind(str(pair[1])))
		nav.add_child(b)
	var nav_spacer := Control.new()
	nav_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nav.add_child(nav_spacer)
	var nav_footer := Label.new()
	nav_footer.text = "MULTIVERSE LINK  •  ONLINE"
	nav_footer.add_theme_font_size_override("font_size", 10)
	nav_footer.add_theme_color_override("font_color", Color("#6d83ac"))
	nav.add_child(nav_footer)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var content_panel := PanelContainer.new()
	content_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_panel.add_theme_stylebox_override("panel", _make_panel_style(Color("#111c33"), Color("#293b62")))
	scroll.add_child(content_panel)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	content_panel.add_child(content)
	
func _clear(title: String) -> void:
	for child in content.get_children(): child.queue_free()
	content.modulate.a = 0.0
	var screen_fade := create_tween()
	screen_fade.tween_property(content, "modulate:a", 1.0, 0.24)
	title_label = Label.new()
	title_label.text = title
	title_label.add_theme_font_size_override("font_size", 30)
	title_label.add_theme_color_override("font_color", TEXT)
	content.add_child(title_label)
	_refresh_status()

func _refresh_status() -> void:
	if GameState.player.is_empty():
		status_label.text = "Nessun eroe attivo"
	else:
		status_label.text = "%s  •  Lv.%d  •  ◈ %d" % [GameState.player.name, GameState.player.level, GameState.credits]

func _label(text: String, size: int = 16) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(l)
	return l

func _make_panel_style(panel_color: Color, border_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = panel_color
	style.border_color = border_color
	style.set_border_width_all(1)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	return style

func _add_metric_card(parent: Control, caption: String, value: String, tint: Color) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size.y = 76
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color("#17243d"), tint))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	panel.add_child(column)
	var caption_label := Label.new()
	caption_label.text = caption
	caption_label.add_theme_font_size_override("font_size", 11)
	caption_label.add_theme_color_override("font_color", Color("#93a6c8"))
	column.add_child(caption_label)
	var value_label := Label.new()
	value_label.text = value
	value_label.add_theme_font_size_override("font_size", 19)
	value_label.add_theme_color_override("font_color", TEXT)
	column.add_child(value_label)
	parent.add_child(panel)

func _style_button(button: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = PANEL
	normal.border_color = Color("#33466f")
	normal.border_width_bottom = 1
	normal.border_width_left = 1
	normal.border_width_right = 1
	normal.border_width_top = 1
	normal.corner_radius_top_left = 7
	normal.corner_radius_top_right = 7
	normal.corner_radius_bottom_left = 7
	normal.corner_radius_bottom_right = 7
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 9
	normal.content_margin_bottom = 9
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#243454")
	hover.border_color = ACCENT
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#31245a")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", CYAN)
	button.add_theme_color_override("font_pressed_color", Color("#ffffff"))

func _button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 42
	_style_button(b)
	b.pressed.connect(callback)
	content.add_child(b)
	return b

func _section(text: String) -> void:
	var l := _label(text, 20)
	l.add_theme_color_override("font_color", CYAN)

func _autosave_progress() -> void:
	if not GameState.player.is_empty():
		GameState.save_slot(9)

func _navigate(target: String) -> void:
	if target != "menu" and GameState.player.is_empty():
		show_menu()
		return
	match target:
		"menu": show_menu()
		"character": show_character()
		"combat": start_combat(false)
		"world": show_world()
		"team": show_team()
		"inventory": show_inventory()
		"powers": show_powers()
		"quests": show_quests()
		"journal": show_journal()
		"saves": show_saves()

func _add_art_banner(asset_path: String, kicker: String, headline: String, description: String, image_height: int = 176) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color("#101a31"), Color("#45628e")))
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 18)
	panel.add_child(layout)
	var portrait := TextureRect.new()
	var artwork: Resource = load(asset_path)
	if artwork is Texture2D:
		portrait.texture = artwork
	portrait.custom_minimum_size = Vector2(310, image_height)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(portrait)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	copy.add_theme_constant_override("separation", 8)
	layout.add_child(copy)
	var eyebrow := Label.new()
	eyebrow.text = kicker.to_upper()
	eyebrow.add_theme_font_size_override("font_size", 11)
	eyebrow.add_theme_color_override("font_color", CYAN)
	copy.add_child(eyebrow)
	var heading := Label.new()
	heading.text = headline
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", TEXT)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(heading)
	var body := Label.new()
	body.text = description
	body.add_theme_font_size_override("font_size", 14)
	body.add_theme_color_override("font_color", Color("#aebfdf"))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(body)
	content.add_child(panel)
	var pulse := portrait.create_tween().set_loops()
	pulse.tween_property(portrait, "modulate", Color(0.82, 0.91, 1.0, 1.0), 1.7)
	pulse.tween_property(portrait, "modulate", Color.WHITE, 1.7)

func _dimension_art_path(dimension: String) -> String:
	if dimension.contains("Asgard"):
		return "res://assets/dimension_asgard.svg"
	if dimension.contains("Knowhere"):
		return "res://assets/dimension_knowhere.svg"
	if dimension.contains("K'un-Lun"):
		return "res://assets/dimension_kunlun.svg"
	if dimension.contains("Negativa"):
		return "res://assets/dimension_negative.svg"
	if dimension.contains("Nexus"):
		return "res://assets/dimension_nexus.svg"
	return "res://assets/dimension_new_york.svg"

func _play_cinematic_art(asset_path: String, title: String, duration: float = 2.2) -> void:
	var cinematic_layer := CanvasLayer.new()
	cinematic_layer.layer = 20
	add_child(cinematic_layer)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.025, 0.07, 0.97)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cinematic_layer.add_child(shade)
	var center := VBoxContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	center.position = Vector2(-410, -280)
	center.size = Vector2(820, 560)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 14)
	shade.add_child(center)
	var cinematic_art := TextureRect.new()
	var art_resource: Resource = load(asset_path)
	if art_resource is Texture2D:
		cinematic_art.texture = art_resource
	cinematic_art.custom_minimum_size = Vector2(780, 438)
	cinematic_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cinematic_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	center.add_child(cinematic_art)
	var chapter := Label.new()
	chapter.text = title
	chapter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chapter.add_theme_font_size_override("font_size", 22)
	chapter.add_theme_color_override("font_color", Color("#dff7ff"))
	center.add_child(chapter)
	shade.modulate.a = 0.0
	var fade_in := cinematic_layer.create_tween()
	fade_in.tween_property(shade, "modulate:a", 1.0, 0.55)
	await fade_in.finished
	await get_tree().create_timer(duration).timeout
	var fade_out := cinematic_layer.create_tween()
	fade_out.tween_property(shade, "modulate:a", 0.0, 0.65)
	await fade_out.finished
	cinematic_layer.queue_free()

func _play_intro_cinematic() -> void:
	await _play_cinematic_art("res://assets/hero_nova.svg", "UN'ALTRA REALTÀ. UN'ULTIMA POSSIBILITÀ.", 2.4)
	show_hub()

func _play_dimension_cinematic(destination: String) -> void:
	await _play_cinematic_art(_dimension_art_path(destination), "PORTALE STABILIZZATO  •  " + destination, 1.8)
	_show_dimension_arrival(destination)

func _play_boss_cinematic() -> void:
	await _play_cinematic_art("res://assets/void_archon.svg", "ALLERTA NEXUS  •  L'ARCONTE DEL VUOTO", 2.6)

func show_menu() -> void:
	page = "menu"
	_clear("IL MULTIVERSO È IN PERICOLO")
	_add_art_banner("res://assets/hero_nova.svg", "Prologo / Il richiamo del Nexus", "La frattura sta arrivando", "Una nuova generazione di eroi deve attraversare sei realtà e fermare il nemico del Vuoto.", 190)
	_label("Una frattura impossibile attraversa le realtà. Crea il tuo eroe, scegli il tuo destino e decidi quali universi sopravvivranno.", 19)
	_section("NUOVA PARTITA")
	name_input = LineEdit.new()
	name_input.placeholder_text = "Nome del protagonista"
	name_input.text = "Nova"
	content.add_child(name_input)
	_add_picker("Origine", ["Esperimento","Erede mistico","Tecnologia aliena","Mutazione","Variante temporale"], "selected_origin")
	_add_picker("Potere", ["Energia cosmica","Telecinesi","Magia runica","Manipolazione temporale","Nanotecnologia","Forza primordiale","Controllo elementale","Telepatia","Guarigione","Manipolazione della realtà","Super velocità","Magnetismo","Elettrocinesi","Criocinesi","Invisibilità","Intangibilità","Teletrasporto","Controllo delle ombre","Assorbimento energetico","Clonazione"], "selected_power")
	_add_picker("Difficoltà", ["Storia","Normale","Eroica","Leggendaria"], "selected_difficulty")
	_button("INIZIA L'AVVENTURA", func():
		GameState.start_new_game(name_input.text, selected_origin, selected_power, selected_difficulty)
		_play_intro_cinematic())
	if not GameState.player.is_empty():
		_section("CONTINUA")
		_label("Eroe: %s — Livello %d" % [GameState.player.name, GameState.player.level])
		_button("TORNA ALLA CAMPAGNA", show_hub)

func _add_picker(caption: String, values: Array, variable: String) -> void:
	var row := HBoxContainer.new()
	content.add_child(row)
	var label := Label.new()
	label.text = caption
	label.custom_minimum_size.x = 130
	row.add_child(label)
	var option := OptionButton.new()
	for value in values: option.add_item(value)
	row.add_child(option)
	option.item_selected.connect(func(index): _set_picker_value(variable, index, values))

func _set_picker_value(variable: String, index: int, values: Array) -> void:
	if variable == "selected_origin":
		selected_origin = str(values[index])
	elif variable == "selected_power":
		selected_power = str(values[index])
	elif variable == "selected_difficulty":
		selected_difficulty = str(values[index])

func show_hub() -> void:
	page = "hub"
	_clear("CENTRALE OPERATIVA")
	_add_art_banner(_dimension_art_path(str(GameState.current_dimension)), "Nexus Network / Area attiva", str(GameState.current_dimension), "Il tessuto dimensionale è instabile. Controlla le anomalie, prepara la squadra e scegli la prossima missione.", 164)
	_label("Benvenuto, %s. La realtà è instabile: ogni decisione lascia una traccia." % GameState.player.name, 19)
	_section("STATO DELL'EROE")
	var metrics := HBoxContainer.new()
	metrics.add_theme_constant_override("separation", 10)
	content.add_child(metrics)
	_add_metric_card(metrics, "LIVELLO / ESPERIENZA", "Lv.%d  •  %d / %d XP" % [GameState.player.level,GameState.player.xp,GameState.player.xp_next], ACCENT)
	_add_metric_card(metrics, "SALUTE", "%d / %d" % [GameState.player.hp,GameState.player.max_hp], Color("#22c55e"))
	_add_metric_card(metrics, "ENERGIA", "%d / %d" % [GameState.player.energy,GameState.player.max_energy], CYAN)
	_add_metric_card(metrics, "CREDITI", "◈ %d" % GameState.credits, Color("#fbbf24"))
	_label("DIMENSIONE ATTUALE: %s  •  REPUTAZIONE: %d" % [GameState.current_dimension,GameState.reputation],15)
	for quest in GameState.quests:
		if str(quest.get("status", "")) == "active":
			var active_steps: Array = quest.get("steps", [])
			var active_step: int = int(quest.get("step", 0))
			if active_step < active_steps.size():
				_section("OBIETTIVO ATTIVO")
				_label(str(quest.get("name", "Missione")) + " — " + str(active_steps[active_step]),16)
			break
	_section("OPERAZIONI DISPONIBILI")
	_button("Continua missione principale", func(): start_combat(false))
	_button("Esplora il multiverso", show_world)
	var boss_button := _button("Affronta l'Arconte — Boss", func(): start_combat(true))
	if bool(GameState.world_flags.get("arconte_defeated", false)):
		boss_button.text = "ARCONTE DEL VUOTO — SCONFITTO"
		boss_button.disabled = true
	_button("Gestisci squadra e alleati", show_team)
	var rest_button := _button("Riposo al rifugio — 30 crediti, recupero completo", _rest_at_refuge)
	rest_button.disabled = GameState.credits < 30 or (int(GameState.player.hp) >= int(GameState.player.max_hp) and int(GameState.player.energy) >= int(GameState.player.max_energy))
	_button("Salva la partita", func(): GameState.save_slot(1); _label("Partita salvata nello slot 1."))

func _rest_at_refuge() -> void:
	if GameState.credits < 30 or GameState.player.is_empty():
		return
	if int(GameState.player.hp) >= int(GameState.player.max_hp) and int(GameState.player.energy) >= int(GameState.player.max_energy):
		return
	GameState.credits -= 30
	GameState.player["hp"] = int(GameState.player["max_hp"])
	GameState.player["energy"] = int(GameState.player["max_energy"])
	GameState.add_log("Riposo completato: salute ed energia ripristinate.")
	_autosave_progress()
	show_hub()

func show_character() -> void:
	_clear("SCHEDA EROE")
	_add_art_banner("res://assets/hero_nova.svg", "Identità / Profilo operativo", str(GameState.player.get("name", "Eroe")), "La tua origine e il tuo potere definiscono il modo in cui cambierà il destino del multiverso.", 190)
	var p = GameState.player
	_label("%s — %s" % [p.name,p.origin], 22)
	_label("Potere: %s  •  Forma: %s  •  Fazione: %s" % [p.power,p.form,p.faction])
	_label("Livello %d | HP %d/%d | Energia %d/%d | ATK %d | DEF %d" % [p.level,p.hp,p.max_hp,p.energy,p.max_energy,p.attack,p.defense])
	_label("Punti talento: %d | Reputazione: %d" % [p.talent_points,GameState.reputation])
	_section("EQUIPAGGIAMENTO")
	var equipment: Dictionary = p.get("equipment", {})
	for slot_data in [{"key":"weapon","label":"Arma"},{"key":"armor","label":"Armatura"},{"key":"artifact","label":"Artefatto"}]:
		var equipped: Dictionary = equipment.get(str(slot_data["key"]), {})
		_label("%s: %s" % [slot_data["label"], str(equipped.get("name", "Vuoto"))])
	_button("Sblocca talento (+2 ATK)", func():
		if int(GameState.player.talent_points)>0:
			GameState.player.talent_points -= 1
			GameState.player.attack += 2
			GameState.player.base_attack = int(GameState.player.get("base_attack", 16)) + 2
			show_character())

func start_combat(boss: bool) -> void:
	if GameState.player.is_empty(): show_menu(); return
	page = "combat"
	if boss:
		await _play_boss_cinematic()
	combat = CombatEngineScript.new()
	combat.combat_updated.connect(_render_combat)
	combat.combat_finished.connect(func(victory):
		_autosave_progress()
		_refresh_status())
	combat.begin(GameState.player, boss)
	_render_combat(combat.snapshot())

func _add_stat_bar(caption: String, current: int, maximum: int, fill_color: Color) -> void:
	var wrapper := VBoxContainer.new()
	wrapper.add_theme_constant_override("separation", 3)
	content.add_child(wrapper)
	var caption_label := Label.new()
	caption_label.text = "%s  %d / %d" % [caption, current, maximum]
	caption_label.add_theme_color_override("font_color", TEXT)
	wrapper.add_child(caption_label)
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = maxi(1, maximum)
	bar.value = clampi(current, 0, maxi(1, maximum))
	bar.show_percentage = false
	bar.custom_minimum_size.y = 14
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#202b42")
	track.corner_radius_top_left = 5
	track.corner_radius_top_right = 5
	track.corner_radius_bottom_left = 5
	track.corner_radius_bottom_right = 5
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.corner_radius_top_left = 5
	fill.corner_radius_top_right = 5
	fill.corner_radius_bottom_left = 5
	fill.corner_radius_bottom_right = 5
	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", fill)
	wrapper.add_child(bar)

func _render_combat(state: Dictionary) -> void:
	_clear("ARENA TATTICA — ROUND %d" % int(state.get("round", 1)))
	var e: Dictionary = state.get("enemy", {})
	var p: Dictionary = state.get("hero", {})
	var is_boss: bool = bool(e.get("boss", false))
	_label("MINACCIA: %s  •  FASE %d  •  INTENZIONE: %s" % [str(e.get("name", "Nemico")), int(state.get("phase", 1)), str(e.get("intent", "In attesa"))], 17)
	_add_battle_stage(state)
	_section("STATO DELLA BATTAGLIA")
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 12)
	content.add_child(stats)
	_add_compact_combat_bar(stats, "NEMICO", int(e.get("hp", 0)), int(e.get("max_hp", 1)), Color("#ef4444"))
	_add_compact_combat_bar(stats, "EROE", int(p.get("hp", 0)), int(p.get("max_hp", 1)), Color("#22c55e"))
	_add_compact_combat_bar(stats, "ENERGIA", int(p.get("energy", 0)), int(p.get("max_energy", 1)), Color("#38bdf8"))
	_label("COMBO  ×%d / 8" % int(state.get("combo", 0)), 17)
	var effects: Array = []
	for effect in state.get("hero_effects", []):
		effects.append(str(effect.get("name", "Effetto")) + " (" + str(effect.get("turns", 0)) + ")")
	if not effects.is_empty():
		_label("EFFETTI ATTIVI: " + ", ".join(PackedStringArray(effects)), 14)
	_section("SCEGLI LA TUA MOSSA")
	if not bool(state.get("finished", false)):
		var basic := _button("⚔  ATTACCO BASE", _execute_combat_action.bind("basic"))
		basic.disabled = combat_action_busy
		var power := _button("✦  ABILITÀ SPECIALE  •  18 EN", _execute_combat_action.bind("power"))
		power.disabled = combat_action_busy or int(p.get("energy", 0)) < (25 if str(p.get("power", "")) == "Manipolazione della realtà" else 18)
		var finisher := _button("✧  FINISHER COMBO  •  %d / 4  •  12 EN" % int(state.get("combo", 0)), _execute_combat_action.bind("combo"))
		finisher.disabled = combat_action_busy or int(state.get("combo", 0)) < 4 or int(p.get("energy", 0)) < 12
		var defend := _button("🛡  DIFESA / RECUPERA 10 EN", _execute_combat_action.bind("defend"))
		defend.disabled = combat_action_busy
		var item := _button("＋  USA KIT MEDICO", _execute_combat_action.bind("item"))
		item.disabled = combat_action_busy or int(p.get("hp", 0)) >= int(p.get("max_hp", 100)) or not GameState.has_item("medkit")
	else:
		var outcome := _label("VITTORIA — REALTÀ STABILIZZATA" if int(e.get("hp", 0)) <= 0 else "SCONFITTA — RITIRATA STRATEGICA", 20)
		outcome.add_theme_color_override("font_color", Color("#86efac") if int(e.get("hp", 0)) <= 0 else Color("#fca5a5"))
		_button("TORNA ALLA CENTRALE", show_hub)
	_section("CRONACA DELLO SCONTRO")
	for line in state.get("log", []):
		_label("› " + str(line), 14)

func _add_battle_stage(state: Dictionary) -> void:
	var enemy: Dictionary = state.get("enemy", {})
	var hero: Dictionary = state.get("hero", {})
	var stage := PanelContainer.new()
	stage.custom_minimum_size.y = 286
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.add_theme_stylebox_override("panel", _make_panel_style(Color("#090f20"), Color("#53658d")))
	var stage_column := VBoxContainer.new()
	stage_column.add_theme_constant_override("separation", 8)
	stage.add_child(stage_column)
	var arena := HBoxContainer.new()
	arena.alignment = BoxContainer.ALIGNMENT_CENTER
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena.add_theme_constant_override("separation", 18)
	stage_column.add_child(arena)
	var hero_card := _battle_actor_card(str(hero.get("name", "Eroe")), "EROE / " + str(hero.get("power", "Potere")), "res://assets/hero_nova.svg", Color("#38bdf8"), false)
	hero_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena.add_child(hero_card)
	var versus := Label.new()
	versus.text = "VS"
	versus.add_theme_font_size_override("font_size", 28)
	versus.add_theme_color_override("font_color", Color("#c4b5fd"))
	versus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arena.add_child(versus)
	var enemy_path := "res://assets/void_archon.svg" if bool(enemy.get("boss", false)) else "res://assets/rift_stalker.svg"
	var enemy_card := _battle_actor_card(str(enemy.get("name", "Nemico")), "MINACCIA / " + str(enemy.get("intent", "In attesa")), enemy_path, Color("#fb7185"), true)
	enemy_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena.add_child(enemy_card)
	var ally: Dictionary = {}
	for candidate in GameState.roster:
		if str(candidate.get("id", "")) == GameState.active_companion_id:
			ally = candidate
			break
	if not ally.is_empty():
		var ally_row := HBoxContainer.new()
		ally_row.add_theme_constant_override("separation", 10)
		stage_column.add_child(ally_row)
		var ally_portrait := TextureRect.new()
		ally_portrait.texture = load(_companion_art_path(str(ally.get("role", ""))))
		ally_portrait.custom_minimum_size = Vector2(54, 54)
		ally_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ally_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		ally_portrait.name = "BattleAllyPortrait"
		battle_ally_art = ally_portrait
		ally_row.add_child(ally_portrait)
		var ally_text := Label.new()
		ally_text.text = "SUPPORTO ATTIVO  •  %s  /  %s  •  LEALTÀ %d" % [str(ally.get("name", "Alleato")), str(ally.get("role", "Alleato")), int(ally.get("loyalty", 0))]
		ally_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ally_text.add_theme_color_override("font_color", Color("#a5b4fc"))
		ally_row.add_child(ally_text)
	content.add_child(stage)

func _battle_actor_card(actor_name: String, subtitle: String, art_path: String, accent: Color, is_enemy: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(260, 214)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color("#121d35"), accent))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	card.add_child(column)
	var portrait := TextureRect.new()
	var resource: Resource = load(art_path)
	if resource is Texture2D:
		portrait.texture = resource
	portrait.custom_minimum_size = Vector2(240, 150)
	portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.name = "BattleEnemyPortrait" if is_enemy else "BattleHeroPortrait"
	column.add_child(portrait)
	if is_enemy:
		battle_enemy_art = portrait
	else:
		battle_hero_art = portrait
	var name_label := Label.new()
	name_label.text = actor_name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 18)
	name_label.add_theme_color_override("font_color", TEXT)
	column.add_child(name_label)
	var sub := Label.new()
	sub.text = subtitle
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", accent)
	column.add_child(sub)
	return card

func _add_compact_combat_bar(parent: Control, caption: String, current: int, maximum: int, tint: Color) -> void:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 3)
	parent.add_child(column)
	var label := Label.new()
	label.text = "%s  %d / %d" % [caption, current, maximum]
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", TEXT)
	column.add_child(label)
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = maxi(1, maximum)
	bar.value = clampi(current, 0, maxi(1, maximum))
	bar.show_percentage = false
	bar.custom_minimum_size.y = 13
	var fill := StyleBoxFlat.new()
	fill.bg_color = tint
	fill.corner_radius_top_left = 5
	fill.corner_radius_top_right = 5
	fill.corner_radius_bottom_left = 5
	fill.corner_radius_bottom_right = 5
	bar.add_theme_stylebox_override("fill", fill)
	column.add_child(bar)

func _execute_combat_action(action: String) -> void:
	if combat == null or combat.finished or combat_action_busy:
		return
	combat_action_busy = true
	await _animate_battle_action(action)
	combat_action_busy = false
	if is_instance_valid(combat):
		combat.use_action(action)

func _power_fx_profile(power_name: String) -> Array:
	match power_name:
		"Energia cosmica": return ["✦", Color("#fde68a")]
		"Telecinesi": return ["◈", Color("#c4b5fd")]
		"Magia runica": return ["ᚱ", Color("#a78bfa")]
		"Manipolazione temporale": return ["◷", Color("#67e8f9")]
		"Nanotecnologia": return ["⌘", Color("#86efac")]
		"Forza primordiale": return ["✹", Color("#fb923c")]
		"Controllo elementale": return ["❖", Color("#f97316")]
		"Telepatia": return ["◎", Color("#f0abfc")]
		"Guarigione": return ["✚", Color("#4ade80")]
		"Manipolazione della realtà": return ["✧", Color("#f0abfc")]
		"Super velocità": return ["➤", Color("#fef08a")]
		"Magnetismo": return ["⟲", Color("#f87171")]
		"Elettrocinesi": return ["ϟ", Color("#fde047")]
		"Criocinesi": return ["❄", Color("#7dd3fc")]
		"Invisibilità": return ["◌", Color("#cbd5e1")]
		"Intangibilità": return ["◇", Color("#a5f3fc")]
		"Teletrasporto": return ["✣", Color("#818cf8")]
		"Controllo delle ombre": return ["☾", Color("#a78bfa")]
		"Assorbimento energetico": return ["⦿", Color("#34d399")]
		"Clonazione": return ["⧉", Color("#f9a8d4")]
	return ["✦", CYAN]

func _spawn_power_fx(action: String) -> void:
	if action not in ["power", "combo"] or not is_instance_valid(battle_enemy_art):
		return
	var profile: Array = _power_fx_profile(str(GameState.player.get("power", "Energia cosmica")))
	var burst := Label.new()
	burst.text = str(profile[0]) if action == "power" else str(profile[0]) + "  " + str(profile[0]) + "  " + str(profile[0])
	burst.add_theme_font_size_override("font_size", 42 if action == "power" else 30)
	burst.add_theme_color_override("font_color", profile[1])
	burst.add_theme_color_override("font_shadow_color", profile[1])
	burst.add_theme_constant_override("shadow_offset_x", 0)
	burst.add_theme_constant_override("shadow_offset_y", 0)
	burst.position = battle_enemy_art.global_position + battle_enemy_art.size * 0.5 - Vector2(22, 18)
	burst.z_index = 30
	burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(burst)
	var fx_tween := create_tween()
	fx_tween.set_parallel(true)
	fx_tween.tween_property(burst, "position:y", burst.position.y - 78, 0.52).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fx_tween.tween_property(burst, "scale", Vector2(1.65, 1.65), 0.52).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fx_tween.tween_property(burst, "modulate:a", 0.0, 0.52).set_delay(0.12)
	fx_tween.chain().tween_callback(burst.queue_free)

func _animate_battle_action(action: String) -> void:
	if not is_instance_valid(battle_hero_art) or not is_instance_valid(battle_enemy_art):
		return
	_spawn_power_fx(action)
	var hero_origin: Vector2 = battle_hero_art.position
	var enemy_origin: Vector2 = battle_enemy_art.position
	var hero_tween := create_tween()
	hero_tween.set_parallel(true)
	if action in ["basic", "power", "combo"]:
		hero_tween.tween_property(battle_hero_art, "position:x", hero_origin.x + 34, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		hero_tween.tween_property(battle_hero_art, "scale", Vector2(1.07, 1.07), 0.16)
		hero_tween.tween_property(battle_hero_art, "modulate", Color("#a5f3fc") if action == "power" else Color("#ffffff"), 0.12)
	elif action == "defend":
		hero_tween.tween_property(battle_hero_art, "scale", Vector2(0.94, 1.04), 0.16)
		hero_tween.tween_property(battle_hero_art, "modulate", Color("#93c5fd"), 0.16)
	elif action == "item":
		hero_tween.tween_property(battle_hero_art, "modulate", Color("#86efac"), 0.22)
	await hero_tween.finished
	if action in ["basic", "power", "combo"]:
		var impact := create_tween()
		impact.set_parallel(true)
		impact.tween_property(battle_enemy_art, "position:x", enemy_origin.x - 12, 0.055)
		impact.tween_property(battle_enemy_art, "modulate", Color("#fecaca"), 0.07)
		await impact.finished
	var reset := create_tween()
	reset.set_parallel(true)
	reset.tween_property(battle_hero_art, "position", hero_origin, 0.18)
	reset.tween_property(battle_hero_art, "scale", Vector2.ONE, 0.18)
	reset.tween_property(battle_hero_art, "modulate", Color.WHITE, 0.18)
	reset.tween_property(battle_enemy_art, "position", enemy_origin, 0.18)
	reset.tween_property(battle_enemy_art, "modulate", Color.WHITE, 0.18)
	await reset.finished

func _add_dimension_tile(destination: String, unlocked: bool, lock_reason: String) -> void:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_stylebox_override("panel", _make_panel_style(Color("#111b32"), Color("#354c74")))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	tile.add_child(column)
	var artwork := TextureRect.new()
	var art_resource: Resource = load(_dimension_art_path(destination))
	if art_resource is Texture2D:
		artwork.texture = art_resource
	artwork.custom_minimum_size = Vector2(280, 116)
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	column.add_child(artwork)
	var name_label := Label.new()
	name_label.text = destination
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", TEXT)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(name_label)
	var action := Button.new()
	action.text = "APRI PORTALE" if unlocked else "BLOCCATO — " + lock_reason
	action.disabled = not unlocked
	action.custom_minimum_size.y = 42
	_style_button(action)
	action.pressed.connect(_travel_to_dimension.bind(destination))
	column.add_child(action)
	content.add_child(tile)

func _companion_art_path(role: String) -> String:
	match role:
		"Supporto", "Arcanista":
			return "res://assets/star_oracle.svg"
		"Controllore":
			return "res://assets/dimension_negative.svg"
		"Difensore":
			return "res://assets/dimension_asgard.svg"
	return "res://assets/hero_nova.svg"

func show_world() -> void:
	_clear("ATLANTE DELLE DIMENSIONI")
	_add_art_banner(_dimension_art_path(str(GameState.current_dimension)), "Atlante / Coordinate dimensionali", "Sei realtà. Una sola guerra.", "Ogni mondo ha un ecosistema, una storia e risorse uniche. I portali si aprono con la tua progressione.", 180)
	_label("I portali collegano realtà differenti. Le destinazioni si sbloccano con le missioni e le scelte.",17)
	var destinations := [
		{"name":"New York — Terra-616","level":1},
		{"name":"Asgard — I Nove Regni","level":2},
		{"name":"Knowhere — Orlo Cosmico","level":3},
		{"name":"K'un-Lun — Dimensione Mistica","level":3},
		{"name":"La Zona Negativa","level":4},
		{"name":"Il Nexus del Vuoto","level":5}
	]
	for destination_data in destinations:
		var destination: String = str(destination_data["name"])
		var required_level: int = int(destination_data["level"])
		var unlocked: bool = _is_dimension_unlocked(destination, required_level)
		var lock_reason: String = _dimension_lock_reason(destination, required_level)
		_add_dimension_tile(destination, unlocked, lock_reason)
	_button("Torna alla centrale",show_hub)

func _is_dimension_unlocked(destination: String, required_level: int) -> bool:
	if int(GameState.player.get("level", 1)) < required_level:
		return false
	match destination:
		"Knowhere — Orlo Cosmico":
			return GameState.world_flags.has("nucleus_owner")
		"K'un-Lun — Dimensione Mistica":
			return GameState.reputation >= 10 or int(GameState.factions.get("Guardians", 0)) >= 10
		"La Zona Negativa":
			return GameState.world_flags.has("fracture_choice")
		"Il Nexus del Vuoto":
			for quest in GameState.quests:
				if str(quest.get("id", "")) == "last_singularity":
					return true
			return false
	return true

func _dimension_lock_reason(destination: String, required_level: int) -> String:
	if int(GameState.player.get("level", 1)) < required_level:
		return "richiede Lv. " + str(required_level)
	match destination:
		"Knowhere — Orlo Cosmico":
			return "completa la scelta del nucleo"
		"K'un-Lun — Dimensione Mistica":
			return "reputazione 10 o favore dei Guardiani"
		"La Zona Negativa":
			return "completa l'atto 2"
		"Il Nexus del Vuoto":
			return "sblocca l'ultima missione"
	return "requisito non soddisfatto"

func _travel_to_dimension(destination: String) -> void:
	GameState.current_dimension = destination
	var visit_flag: String = "visited_" + destination
	if not bool(GameState.world_flags.get(visit_flag, false)):
		GameState.world_flags[visit_flag] = true
		GameState.reputation += 1
		GameState.add_log("Prima visita alla dimensione: " + destination + ".")
	else:
		GameState.add_log("Sei tornato in " + destination + ".")
	_autosave_progress()
	_play_dimension_cinematic(destination)

func _show_dimension_arrival(destination: String) -> void:
	_clear("ESPLORAZIONE")
	_add_art_banner(_dimension_art_path(destination), "Coordinate confermate", destination, "Un segnale anomalo pulsa nelle vicinanze. Puoi investigare per recuperare dati e risorse.", 180)
	_button("Indaga sull'anomalia", _investigate_dimension.bind(destination))
	_button("Torna all'atlante", show_world)

func _investigate_dimension(destination: String) -> void:
	var flag: String = "investigated_" + destination
	if bool(GameState.world_flags.get(flag, false)):
		GameState.add_log("Hai già esplorato questa anomalia: non ci sono altre ricompense.")
		show_world()
		return
	GameState.world_flags[flag] = true
	GameState.gain_xp(20)
	GameState.credits += 25
	GameState.add_item("data_fragment","Frammento dati","Non comune","material")
	GameState.add_log("Hai recuperato un frammento di dati dimensionali in " + destination + ".")
	var all_dimensions_investigated: bool = true
	for dimension_name in ["New York — Terra-616","Asgard — I Nove Regni","Knowhere — Orlo Cosmico","K'un-Lun — Dimensione Mistica","La Zona Negativa","Il Nexus del Vuoto"]:
		if not bool(GameState.world_flags.get("investigated_" + dimension_name, false)):
			all_dimensions_investigated = false
			break
	if all_dimensions_investigated:
		GameState.unlock_achievement("Cartografo del multiverso")
	_autosave_progress()
	show_world()

func show_team() -> void:
	_clear("SQUADRA E RELAZIONI")
	_add_art_banner("res://assets/star_oracle.svg", "Roster / Legami e tattica", "Nessun eroe combatte da solo", "Recluta alleati, coltiva la fiducia e scegli il ruolo più adatto alla battaglia.", 170)
	_label("Scegli un compagno attivo: ogni ruolo offre un supporto tattico diverso durante i combattimenti.",16)
	for ally in GameState.roster:
		var ally_id: String = str(ally.get("id", ""))
		var is_active: bool = ally_id == GameState.active_companion_id
		_add_art_banner(_companion_art_path(str(ally.get("role", ""))), "Compagno / " + str(ally.get("role", "Alleato")), str(ally.get("name", "Alleato")), "Lealtà %d / 100 • Legame %d / 100" % [int(ally.get("loyalty", 0)), int(ally.get("bond", 0))], 116)
		_section(("★ ATTIVO — " if is_active else "") + str(ally.get("name", "Alleato")))
		_label("%s | Lv.%d | Lealtà %d | Legame %d" % [ally.get("role", "Alleato"),ally.get("level", 1),ally.get("loyalty", 0),ally.get("bond", 0)])
		if not is_active:
			_button("Assegna come compagno attivo", _select_active_companion.bind(ally_id))
		var talk_button := _button("Parla e rafforza il legame", _talk_to_companion.bind(ally_id))
		talk_button.disabled = int(ally.get("loyalty", 0)) >= 100 and int(ally.get("bond", 0)) >= 100
	_section("EROI RECLUTABILI")
	var catalog: Array = _load_character_catalog()
	var recruitable_count: int = 0
	for character in catalog:
		if not bool(character.get("recruitable", false)) or _is_companion_recruited(str(character.get("id", ""))):
			continue
		recruitable_count += 1
		_add_art_banner(_companion_art_path(str(character.get("role", ""))), "Reclutabile / " + str(character.get("rarity", "Comune")), str(character.get("name", "Eroe")), str(character.get("description", "")), 108)
		_label("%s — %s | %s | %d crediti" % [character.get("name", "Eroe"),character.get("role", "Alleato"),character.get("rarity", "Comune"),character.get("cost", 0)])
		_label(str(character.get("description", "")),14)
		var recruit_button := _button("Recluta " + str(character.get("name", "Eroe")), _recruit_catalog_companion.bind(str(character.get("id", ""))))
		recruit_button.disabled = GameState.credits < int(character.get("cost", 0)) or GameState.roster.size() >= 5
	if recruitable_count == 0:
		_label("Hai già reclutato tutti gli eroi disponibili.")
	_button("Torna alla centrale", show_hub)

func _load_character_catalog() -> Array:
	var file := FileAccess.open("res://data/characters.json", FileAccess.READ)
	if file == null:
		return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("characters", [])) != TYPE_ARRAY:
		return []
	return parsed.get("characters", [])

func _is_companion_recruited(companion_id: String) -> bool:
	for ally in GameState.roster:
		if str(ally.get("id", "")) == companion_id:
			return true
	return false

func _select_active_companion(companion_id: String) -> void:
	if GameState.set_active_companion(companion_id):
		_autosave_progress()
		show_team()

func _talk_to_companion(companion_id: String) -> void:
	for ally in GameState.roster:
		if str(ally.get("id", "")) != companion_id:
			continue
		var dialogue: Dictionary = _load_companion_dialogue(str(ally.get("role", "")))
		var loyalty: int = int(ally.get("loyalty", 0))
		var tier: String = "high" if loyalty >= 80 else ("mid" if loyalty >= 50 else "low")
		_clear("DIALOGO — " + str(ally.get("name", "ALLEATO")))
		_label(str(dialogue.get(tier, "Il compagno ti osserva in silenzio.")),19)
		_label("Lealtà %d / 100  •  Legame %d / 100" % [loyalty, int(ally.get("bond", 0))],15)
		_section("COME RISPONDI?")
		var promise_flag: String = "dialogue_%s_promise" % companion_id
		var past_flag: String = "dialogue_%s_past" % companion_id
		var promise_button := _button(str(dialogue.get("promise", "Stringi un patto.")), _resolve_companion_dialogue.bind(companion_id, "promise"))
		promise_button.disabled = bool(GameState.world_flags.get(promise_flag, false))
		var past_button := _button(str(dialogue.get("past", "Chiedi del passato.")), _resolve_companion_dialogue.bind(companion_id, "past"))
		past_button.disabled = bool(GameState.world_flags.get(past_flag, false))
		_button("Torna alla squadra", show_team)
		return

func _load_companion_dialogue(role: String) -> Dictionary:
	var file := FileAccess.open("res://data/dialogues.json", FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	for entry in parsed.get("roles", []):
		if typeof(entry) == TYPE_DICTIONARY and str(entry.get("id", "")) == role:
			return entry
	return {}

func _resolve_companion_dialogue(companion_id: String, topic: String) -> void:
	var flag: String = "dialogue_%s_%s" % [companion_id, topic]
	if bool(GameState.world_flags.get(flag, false)):
		return
	for ally in GameState.roster:
		if str(ally.get("id", "")) != companion_id:
			continue
		if topic == "promise":
			ally["bond"] = mini(100, int(ally.get("bond", 0)) + 10)
			ally["loyalty"] = mini(100, int(ally.get("loyalty", 0)) + 4)
			GameState.add_log("Hai stretto un patto con " + str(ally.get("name", "il compagno")) + ".")
		elif topic == "past":
			ally["bond"] = mini(100, int(ally.get("bond", 0)) + 7)
			ally["loyalty"] = mini(100, int(ally.get("loyalty", 0)) + 2)
			GameState.add_log(str(ally.get("name", "Il compagno")) + " ti ha confidato una parte del proprio passato.")
		else:
			return
		GameState.world_flags[flag] = true
		break
	_autosave_progress()
	show_team()

func _recruit_catalog_companion(companion_id: String) -> void:
	if GameState.roster.size() >= 5 or _is_companion_recruited(companion_id):
		return
	for character in _load_character_catalog():
		if str(character.get("id", "")) != companion_id or not bool(character.get("recruitable", false)):
			continue
		var cost: int = int(character.get("cost", 0))
		if GameState.credits < cost:
			return
		GameState.credits -= cost
		var ally := {"id":companion_id,"name":str(character.get("name", "Alleato")),
			"role":str(character.get("role", "Assaltatore")),"level":int(character.get("level", 1)),
			"loyalty":int(character.get("loyalty", 50)),"bond":0,"hp":int(character.get("hp", 100))}
		GameState.roster.append(ally)
		if GameState.roster.size() >= 3:
			GameState.unlock_achievement("Squadra d'élite")
		if GameState.active_companion_id.is_empty():
			GameState.active_companion_id = companion_id
		GameState.add_log(str(character.get("name", "Un eroe")) + " si è unito alla squadra.")
		_autosave_progress()
		show_team()
		return

func show_inventory() -> void:
	_clear("INVENTARIO / MERCATO")
	_label("Crediti disponibili: %d" % GameState.credits)
	for item in GameState.inventory:
		_label("%s [%s] ×%d — %s" % [item.name,item.rarity,item.count,item.type])
		if str(item.get("type", "")) in ["weapon", "armor", "artifact"]:
			var item_id: String = str(item.get("id", ""))
			_button("Equipaggia " + str(item.get("name", item_id)), _equip_inventory_item.bind(item_id))
	_section("NEGOZIO")
	_button("Acquista kit medico — 60 crediti", func():
		if GameState.credits >= 60:
			GameState.credits -= 60
			GameState.add_item("medkit","Kit medico","Comune","consumable",1,45)
			show_inventory())
	_button("Acquista artefatto: Nucleo quantico — 180 crediti", func():
		if GameState.credits >= 180:
			GameState.credits -= 180
			GameState.add_item("quantum_core","Nucleo quantico","Epico","artifact",1,15)
			show_inventory())
	_button("Acquista Lama in Riftsteel (+8 ATK) — 140 crediti", func():
		if GameState.credits >= 140:
			GameState.credits -= 140
			GameState.add_item("riftsteel","Lama in Riftsteel","Raro","weapon",1,0,8,0)
			show_inventory())
	_button("Acquista Corazza Aegis (+12 DEF) — 160 crediti", func():
		if GameState.credits >= 160:
			GameState.credits -= 160
			GameState.add_item("aegis","Corazza Aegis","Epico","armor",1,0,0,12)
			show_inventory())
	_section("CRAFTING")
	var catalyst_button := _button("Crea catalizzatore quantico — 2 Schegge / 40 crediti", _craft_recipe.bind("catalyst"))
	catalyst_button.disabled = GameState.credits < 40 or not GameState.has_item("quantum_shard", 2)
	var riftsteel_button := _button("Forgia Lama Riftsteel (+8 ATK) — 2 Leghe Kree + 1 Frammento / 120 crediti", _craft_recipe.bind("riftsteel"))
	riftsteel_button.disabled = GameState.credits < 120 or not GameState.has_item("kree_alloy", 2) or not GameState.has_item("bifrost_fragment", 1)
	var aegis_button := _button("Forgia Corazza Aegis (+12 DEF) — 2 Essenze del Chi + 1 Nucleo / 140 crediti", _craft_recipe.bind("aegis"))
	aegis_button.disabled = GameState.credits < 140 or not GameState.has_item("chi_essence", 2) or not GameState.has_item("antimatter_core", 1)
	var void_button := _button("Crea Sigillo del Vuoto (+8 ATK / +8 DEF) — 2 Residui + 2 Schegge / 180 crediti", _craft_recipe.bind("void_seal"))
	void_button.disabled = GameState.credits < 180 or not GameState.has_item("void_residue", 2) or not GameState.has_item("quantum_shard", 2)

func _craft_recipe(recipe_id: String) -> void:
	var recipe: Dictionary = {}
	match recipe_id:
		"catalyst":
			recipe = {"cost":40,"requirements":{"quantum_shard":2}}
		"riftsteel":
			recipe = {"cost":120,"requirements":{"kree_alloy":2,"bifrost_fragment":1}}
		"aegis":
			recipe = {"cost":140,"requirements":{"chi_essence":2,"antimatter_core":1}}
		"void_seal":
			recipe = {"cost":180,"requirements":{"void_residue":2,"quantum_shard":2}}
	if recipe.is_empty() or GameState.credits < int(recipe["cost"]):
		return
	var requirements: Dictionary = recipe["requirements"]
	for item_id in requirements:
		if not GameState.has_item(str(item_id), int(requirements[item_id])):
			return
	for item_id in requirements:
		GameState.remove_item(str(item_id), int(requirements[item_id]))
	GameState.credits -= int(recipe["cost"])
	match recipe_id:
		"catalyst":
			GameState.add_item("catalyst","Catalizzatore quantico","Raro","material")
		"riftsteel":
			GameState.add_item("riftsteel","Lama in Riftsteel","Raro","weapon",1,0,8,0)
		"aegis":
			GameState.add_item("aegis","Corazza Aegis","Epico","armor",1,0,0,12)
		"void_seal":
			GameState.add_item("void_seal","Sigillo del Vuoto","Leggendario","artifact",1,8,0,8)
	GameState.add_log("Creazione completata: " + recipe_id + ".")
	GameState.unlock_achievement("Artigiano dimensionale")
	_autosave_progress()
	show_inventory()

func _equip_inventory_item(item_id: String) -> void:
	if GameState.equip_item(item_id):
		show_inventory()

func show_powers() -> void:
	_clear("ALBERO EVOLUTIVO DEI POTERI")
	_label("Potere attivo: %s | Evoluzione %d | Punti talento: %d" % [GameState.player.power,GameState.player.evolution,GameState.player.talent_points],18)
	_label("Questo albero è dedicato al tuo archetipo: ogni ramo sviluppa una tecnica diversa.",15)
	var branches: Array = _load_power_branches(str(GameState.player.get("power", "")))
	var required_levels := [1, 2, 3, 5, 7]
	var attack_bonuses := [0, 3, 0, 0, 5]
	var defense_bonuses := [0, 0, 2, 0, 1]
	var energy_bonuses := [0, 0, 0, 10, 0]
	for index in range(mini(branches.size(), 5)):
		var skill_data := {"name":str(branches[index]),"level":required_levels[index],
			"attack":attack_bonuses[index],"defense":defense_bonuses[index],"energy":energy_bonuses[index]}
		var skill_name: String = str(skill_data["name"])
		var required_level: int = int(skill_data["level"])
		var already_unlocked: bool = GameState.player.skills.has(skill_name)
		var description: String = "Lv.%d richiesto" % required_level
		if already_unlocked:
			description = "APPRESA"
		else:
			description += " • +%d ATK • +%d DEF • +%d EN max" % [skill_data["attack"],skill_data["defense"],skill_data["energy"]]
		var skill_button := _button(skill_name + " — " + description, _unlock_skill.bind(skill_data))
		skill_button.disabled = already_unlocked or int(GameState.player.level) < required_level or int(GameState.player.talent_points) <= 0
	if branches.is_empty():
		_label("Albero non disponibile: verrà usato il ramo base.")
	_section("TRASFORMAZIONE")
	var transform_button := _button("Attiva Forma trascendente (+8 ATK, costa 20 energia)", _activate_transformation)
	transform_button.disabled = str(GameState.player.form) == "Trascendente" or int(GameState.player.energy) < 20

func _load_power_branches(power_name: String) -> Array:
	var file := FileAccess.open("res://data/powers.json", FileAccess.READ)
	if file == null:
		return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return []
	for tree in parsed.get("trees", []):
		if typeof(tree) == TYPE_DICTIONARY and str(tree.get("name", "")) == power_name:
			var branches: Variant = tree.get("branches", [])
			return branches if typeof(branches) == TYPE_ARRAY else []
	return []

func _unlock_skill(skill_data: Dictionary) -> void:
	var skill_name: String = str(skill_data["name"])
	if GameState.player.skills.has(skill_name) or int(GameState.player.talent_points) <= 0 or int(GameState.player.level) < int(skill_data["level"]):
		return
	GameState.player.talent_points -= 1
	GameState.player.skills.append(skill_name)
	GameState.player.evolution = int(GameState.player.get("evolution", 0)) + 1
	GameState.player.base_attack = int(GameState.player.get("base_attack", GameState.player.attack)) + int(skill_data["attack"])
	GameState.player.base_defense = int(GameState.player.get("base_defense", GameState.player.defense)) + int(skill_data["defense"])
	GameState.player.attack += int(skill_data["attack"])
	GameState.player.defense += int(skill_data["defense"])
	GameState.player.max_energy += int(skill_data["energy"])
	GameState.player.energy += int(skill_data["energy"])
	GameState.add_log("Nuova abilità appresa: " + skill_name + ".")
	show_powers()

func _activate_transformation() -> void:
	if int(GameState.player.energy) < 20 or str(GameState.player.form) == "Trascendente":
		return
	GameState.player.energy -= 20
	GameState.player.form = "Trascendente"
	GameState.player.form_bonus_attack = int(GameState.player.get("form_bonus_attack", 0)) + 8
	GameState.player.attack += 8
	GameState.add_log("Hai raggiunto la Forma trascendente.")
	show_powers()


func _load_side_quest_catalog() -> Array:
	var file := FileAccess.open("res://data/side_quests.json", FileAccess.READ)
	if file == null:
		return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("quests", [])) != TYPE_ARRAY:
		return []
	return parsed.get("quests", [])

func _side_quest_status(quest_id: String) -> String:
	for quest in GameState.side_quests:
		if str(quest.get("id", "")) == quest_id:
			return str(quest.get("status", "active"))
	return "available"

func _side_quest_requirement_met(quest_id: String) -> bool:
	match quest_id:
		"lost_signal":
			return bool(GameState.world_flags.get("investigated_Asgard — I Nove Regni", false)) and GameState.has_item("data_fragment", 1)
		"rift_survey":
			return bool(GameState.world_flags.get("investigated_Knowhere — Orlo Cosmico", false)) and GameState.has_item("kree_alloy", 1)
		"echoes_of_chi":
			if not bool(GameState.world_flags.get("investigated_K'un-Lun — Dimensione Mistica", false)):
				return false
			for ally in GameState.roster:
				if int(ally.get("bond", 0)) >= 10:
					return true
			return false
		"antimatter_protocol":
			return GameState.has_item("antimatter_core", 1)
		"last_watch":
			return bool(GameState.world_flags.get("arconte_defeated", false))
	return false

func _accept_side_quest(quest_id: String) -> void:
	if _side_quest_status(quest_id) != "available":
		return
	for definition in _load_side_quest_catalog():
		if str(definition.get("id", "")) == quest_id:
			GameState.side_quests.append({"id":quest_id,"status":"active","accepted_at":GameState.current_dimension})
			GameState.add_log("Contratto accettato: " + str(definition.get("title", quest_id)) + ".")
			_autosave_progress()
			show_quests()
			return

func _claim_side_quest(quest_id: String) -> void:
	if _side_quest_status(quest_id) != "active" or not _side_quest_requirement_met(quest_id):
		return
	for definition in _load_side_quest_catalog():
		if str(definition.get("id", "")) != quest_id:
			continue
		for quest in GameState.side_quests:
			if str(quest.get("id", "")) == quest_id:
				quest["status"] = "completed"
				break
		var rewards: Dictionary = definition.get("rewards", {})
		var credit_reward: int = int(rewards.get("credits", 0))
		var xp_reward: int = int(rewards.get("xp", 0))
		GameState.credits += credit_reward
		GameState.gain_xp(xp_reward)
		var item_reward: Dictionary = rewards.get("item", {})
		if not item_reward.is_empty():
			GameState.add_item(str(item_reward.get("id", "")), str(item_reward.get("name", "Ricompensa")), str(item_reward.get("rarity", "Comune")), str(item_reward.get("type", "material")), int(item_reward.get("amount", 1)))
		GameState.reputation += int(rewards.get("reputation", 0))
		GameState.unlock_achievement("Agente del multiverso")
		GameState.add_log("Contratto completato: %s. Ricompense: %d crediti, %d XP." % [definition.get("title", quest_id), credit_reward, xp_reward])
		_autosave_progress()
		show_quests()
		return

func show_quests() -> void:
	_clear("MISSIONI E SCELTE")
	for quest in GameState.quests:
		_label("%s — %s" % [quest.get("name", "Missione"), quest.get("status", "attiva")],20)
		_label(str(quest.get("description", "")))
		if str(quest.get("status", "")) == "active":
			var steps: Array = quest.get("steps", [])
			var step_index: int = int(quest.get("step", 0))
			if step_index < steps.size():
				_label("Obiettivo: " + str(steps[step_index]))
				var quest_id: String = str(quest.get("id", ""))
				_button("Aggiorna obiettivo", _advance_quest.bind(quest_id))
	if not GameState.world_flags.has("nucleus_owner") and not GameState.quests.is_empty() and int(GameState.quests[0].get("step", 0)) >= 2:
		_section("SCELTA IRREVERSIBILE — IL NUCLEO")
		_button("Affidalo a S.H.I.E.L.D.", _choose_nucleus.bind("S.H.I.E.L.D."))
		_button("Consegnalo agli Avengers", _choose_nucleus.bind("Avengers"))
		_button("Tienilo per te", _choose_nucleus.bind("hero"))
	if GameState.world_flags.has("nucleus_owner"):
		_label("Destino del nucleo: " + str(GameState.world_flags["nucleus_owner"]),18)
	if not GameState.world_flags.has("fracture_choice"):
		for quest in GameState.quests:
			if str(quest.get("id", "")) == "fractured_realities" and str(quest.get("status", "")) == "active" and int(quest.get("step", 0)) >= 3:
				_section("SCELTA — IL DESTINO DEL RIFUGIO")
				_button("Salva il rifugio dimensionale", _choose_fracture.bind("refuge"))
				_button("Insegui il traditore", _choose_fracture.bind("pursuit"))
	if not GameState.world_flags.has("final_ending"):
		for quest in GameState.quests:
			if str(quest.get("id", "")) == "last_singularity" and str(quest.get("status", "")) == "active" and int(quest.get("step", 0)) >= 2:
				_section("SCELTA FINALE — IL MULTIVERSO")
				_button("Sigilla il Nexus", _choose_ending.bind("seal"))
				_button("Assorbi il potere", _choose_ending.bind("ascend"))
				_button("Sacrificati per il multiverso", _choose_ending.bind("sacrifice"))
	if GameState.world_flags.has("final_ending"):
		_section("EPILOGO")
		_label("Finale raggiunto: " + str(GameState.world_flags["final_ending"]),20)
	_section("CONTRATTI SECONDARI")
	_label("Operazioni facoltative: esplora le dimensioni, recupera risorse e rafforza i legami.",14)
	for definition in _load_side_quest_catalog():
		var side_id: String = str(definition.get("id", ""))
		var side_status: String = _side_quest_status(side_id)
		_section(str(definition.get("title", "Contratto")) + " — " + side_status.to_upper())
		_label(str(definition.get("description", "")),14)
		if side_status == "available":
			_button("Accetta contratto", _accept_side_quest.bind(side_id))
		elif side_status == "active":
			var ready_to_claim: bool = _side_quest_requirement_met(side_id)
			_label("Obiettivo: " + str(definition.get("objective", "Completa l'operazione")) + (" — COMPLETATO" if ready_to_claim else " — IN CORSO"),14)
			var claim_button := _button("Riscatta ricompensa", _claim_side_quest.bind(side_id))
			claim_button.disabled = not ready_to_claim
		else:
			_label("Ricompensa già riscattata.",14)

func _advance_quest(quest_id: String) -> void:
	for quest in GameState.quests:
		if str(quest.get("id", "")) != quest_id or str(quest.get("status", "")) != "active":
			continue
		var steps: Array = quest.get("steps", [])
		var step_index: int = int(quest.get("step", 0))
		if quest_id == "fractured_realities" and step_index == 0 and GameState.current_dimension != "Asgard — I Nove Regni":
			GameState.add_log("Raggiungi prima Asgard attraverso l'atlante dimensionale.")
			show_quests()
			return
		if quest_id == "fractured_realities" and step_index == 1 and GameState.current_dimension != "Knowhere — Orlo Cosmico":
			GameState.add_log("Raggiungi Knowhere e recupera le coordinate dimensionali.")
			show_quests()
			return
		if quest_id == "last_singularity" and step_index == 0 and GameState.current_dimension != "Il Nexus del Vuoto":
			GameState.add_log("Devi attraversare il portale del Nexus del Vuoto prima di procedere.")
			show_quests()
			return
		if (quest_id == "first_signal" and step_index == 1 or quest_id == "fractured_realities" and step_index == 2) and not bool(GameState.world_flags.get("dimensional_enemy_defeated", false)):
			GameState.add_log("Devi prima vincere un combattimento contro un nemico dimensionale.")
			show_quests()
			return
		if step_index == 1 and quest_id == "last_singularity" and not bool(GameState.world_flags.get("arconte_defeated", false)):
			GameState.add_log("L'Arconte del Vuoto deve essere sconfitto prima della scelta finale.")
			show_quests()
			return
		if step_index < steps.size() - 1:
			quest["step"] = step_index + 1
			GameState.add_log("Obiettivo aggiornato: " + str(steps[step_index + 1]))
		else:
			GameState.add_log("Obiettivi completati: è il momento di prendere una decisione.")
		break
	_autosave_progress()
	show_quests()

func _choose_nucleus(owner: String) -> void:
	if GameState.world_flags.has("nucleus_owner"):
		return
	GameState.world_flags["nucleus_owner"] = owner
	GameState.world_flags["dimensional_enemy_defeated"] = false
	if owner == "S.H.I.E.L.D.":
		GameState.factions["S.H.I.E.L.D."] += 10
		GameState.world_flags["story_path"] = "alliance"
		GameState.add_item("shield_clearance","Credenziale S.H.I.E.L.D.","Raro","key_item")
		GameState.add_log("Hai affidato il nucleo a S.H.I.E.L.D. La credenziale apre nuove operazioni.")
	elif owner == "Avengers":
		GameState.factions["Avengers"] += 10
		GameState.world_flags["story_path"] = "avengers"
		var recruited := false
		for ally in GameState.roster:
			if str(ally.get("id", "")) == "avengers_champion":
				recruited = true
		if not recruited:
			GameState.roster.append({"id":"avengers_champion","name":"Campione degli Avengers","role":"Assaltatore","level":2,"loyalty":65,"bond":10,"hp":110})
		GameState.add_log("Hai consegnato il nucleo agli Avengers. Un campione si unisce alla tua squadra.")
	else:
		GameState.factions["Avengers"] -= 5
		GameState.world_flags["story_path"] = "sovereign"
		GameState.add_item("quantum_core","Nucleo quantico","Epico","artifact",1,15,5,0)
		GameState.add_log("Hai trattenuto il nucleo: ottieni un artefatto, ma la fiducia vacilla.")
	for quest in GameState.quests:
		if str(quest.get("id", "")) == "first_signal":
			quest["status"] = "completata"
	GameState.gain_xp(80)
	GameState.reputation += 10
	GameState.unlock_achievement("Prima frattura")
	GameState.quests.append({"id":"fractured_realities","name":"Realtà spezzate","description":"Le fratture si propagano tra Asgard e Knowhere. Una scelta determinerà chi potrai salvare.","status":"active","step":0,"steps":["Raggiungi Asgard e stabilizza il portale","Esplora Knowhere e recupera le coordinate","Affronta il predone dimensionale","Decidi il destino del rifugio"]})
	GameState.add_log("Missione completata: Un segnale dall'impossibile.")
	_autosave_progress()
	show_quests()

func _choose_fracture(choice: String) -> void:
	if GameState.world_flags.has("fracture_choice"):
		return
	GameState.world_flags["fracture_choice"] = choice
	GameState.world_flags["dimensional_enemy_defeated"] = false
	GameState.world_flags["arconte_defeated"] = false
	if choice == "refuge":
		GameState.factions["Guardians"] += 10
		GameState.add_item("refuge_core","Nucleo del rifugio","Epico","artifact",1,0,0,8)
		GameState.add_log("Hai salvato il rifugio: i Guardiani ti devono un favore.")
	else:
		GameState.reputation += 15
		GameState.credits += 120
		GameState.add_log("Hai inseguito il traditore e recuperato risorse preziose.")
	for quest in GameState.quests:
		if str(quest.get("id", "")) == "fractured_realities":
			quest["status"] = "completata"
	GameState.gain_xp(140)
	GameState.quests.append({"id":"last_singularity","name":"L'ultima singolarità","description":"Il Nexus del Vuoto minaccia ogni realtà. La tua ultima decisione determinerà il destino del multiverso.","status":"active","step":0,"steps":["Raggiungi il Nexus del Vuoto","Sconfiggi l'Arconte del Vuoto","Scegli il destino del multiverso"]})
	_autosave_progress()
	show_quests()

func _choose_ending(ending: String) -> void:
	if GameState.world_flags.has("final_ending"):
		return
	var ending_names := {"seal":"Custode del Multiverso","ascend":"Sovrano della Frattura","sacrifice":"Sacrificio Infinito"}
	GameState.world_flags["final_ending"] = str(ending_names.get(ending, "Equilibrio Impossibile"))
	if ending == "seal":
		GameState.reputation += 30
		GameState.add_item("nexus_seal","Sigillo del Nexus","Mitico","artifact",1,0,0,12)
	elif ending == "ascend":
		GameState.player["base_attack"] = int(GameState.player.get("base_attack", 16)) + 20
		GameState.player["attack"] = int(GameState.player.get("attack", 16)) + 20
		GameState.credits += 300
	else:
		GameState.player["max_hp"] = int(GameState.player.get("max_hp", 120)) + 40
		GameState.player["hp"] = int(GameState.player.get("hp", 120)) + 40
		GameState.reputation += 50
	for quest in GameState.quests:
		if str(quest.get("id", "")) == "last_singularity":
			quest["status"] = "completata"
	GameState.gain_xp(300)
	GameState.unlock_achievement(str(GameState.world_flags["final_ending"]))
	GameState.add_log("Il multiverso ricorderà la tua scelta: " + str(GameState.world_flags["final_ending"]) + ".")
	_autosave_progress()
	show_quests()

func show_journal() -> void:
	_clear("DIARIO / ACHIEVEMENT / FAZIONI")
	_section("CRONOLOGIA")
	for entry in GameState.story_log: _label("• "+entry,15)
	_section("FAZIONI")
	for faction in GameState.factions: _label("%s: %d" % [faction,GameState.factions[faction]])
	_section("ACHIEVEMENT")
	for achievement in GameState.achievements: _label("✦ "+achievement)

func show_saves() -> void:
	_clear("GESTIONE SALVATAGGI")
	_label("Otto slot manuali e uno slot dedicato al backup. Se un file si danneggia, il gioco prova automaticamente la copia di sicurezza.",16)
	for slot in range(1, 9):
		var slot_number: int = slot
		var exists: bool = GameState.slot_exists(slot_number)
		_section("SLOT %d — %s" % [slot_number, "DATI PRESENTI" if exists else "VUOTO"])
		var save_button := _button("Salva partita nello slot %d" % slot_number, _save_game_slot.bind(slot_number))
		save_button.disabled = GameState.player.is_empty()
		var load_button := _button("Carica slot %d" % slot_number, _load_game_slot.bind(slot_number))
		load_button.disabled = not exists
	_section("AUTOSAVE / BACKUP DI SICUREZZA")
	var backup_exists: bool = GameState.slot_exists(9)
	_label("Slot 9 — " + ("checkpoint disponibile" if backup_exists else "nessun checkpoint creato"))
	var backup_button := _button("Crea / aggiorna checkpoint", _save_game_slot.bind(9))
	backup_button.disabled = GameState.player.is_empty()
	var restore_button := _button("Ripristina checkpoint", _load_game_slot.bind(9))
	restore_button.disabled = not backup_exists
	_button("Torna alla centrale", show_hub)

func _save_game_slot(slot_number: int) -> void:
	if GameState.save_slot(slot_number):
		GameState.add_log("Salvataggio completato nello slot %d." % slot_number)
	else:
		GameState.add_log("Errore: impossibile salvare nello slot %d." % slot_number)
	show_saves()

func _load_game_slot(slot_number: int) -> void:
	if GameState.load_slot(slot_number):
		GameState.add_log("Partita caricata dallo slot %d." % slot_number)
		show_hub()
	else:
		GameState.add_log("Slot %d vuoto o non valido." % slot_number)
		show_saves()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and page != "menu":
		show_hub()
