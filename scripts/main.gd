extends Control

const BG := Color("#080E17")
const PANEL := Color("#101B29")
const PANEL_ALT := Color("#19293A")
const ACCENT := Color("#B7F36B")
const MUTED := Color("#96A8BA")
const TEXT := Color("#F3F6F8")
const GOLD := Color("#E6C16D")

var game := GameState.new()
var current_tab: String = "Home"
var _nav_buttons: Array[Button] = []
var _kickoff_confirmed: bool = false
var content_box: VBoxContainer
var title_label: Label
var subtitle_label: Label
var _setup_league: OptionButton
var _setup_club: OptionButton
var _setup_manager: LineEdit
var _match_pitch: FootballPitch
var _match_log: RichTextLabel
var _match_score: Label
var _match_action_box: HBoxContainer
var _match_clock_label: Label
var _match_stats_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var saved: Dictionary = SaveManager.load_game()
	if not saved.is_empty() and game.load_dict(saved):
		_build_shell()
		_show_tab("Home")
	else:
		_show_setup()

func _show_setup() -> void:
	_clear_root()
	var backdrop := TextureRect.new()
	if ResourceLoader.exists("res://user_assets/fd27_stadium_hero.svg"):
		backdrop.texture = load("res://user_assets/fd27_stadium_hero.svg") as Texture2D
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	var shade := ColorRect.new()
	shade.color = Color(0.025,0.055,0.09,0.76)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var outer := MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left",64)
	outer.add_theme_constant_override("margin_right",64)
	outer.add_theme_constant_override("margin_top",40)
	outer.add_theme_constant_override("margin_bottom",40)
	add_child(outer)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation",48)
	outer.add_child(layout)
	var intro := VBoxContainer.new()
	intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intro.alignment = BoxContainer.ALIGNMENT_CENTER
	intro.add_theme_constant_override("separation",12)
	layout.add_child(intro)
	intro.add_child(_label("FD  /  FOOTBALL DYNASTY",15,ACCENT,true))
	intro.add_child(_label("LA TUA\nDINASTIA.",58,TEXT,true))
	var line := ColorRect.new()
	line.color = ACCENT
	line.custom_minimum_size = Vector2(86,5)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	intro.add_child(line)
	intro.add_child(_label("Ogni stagione è una storia.\nOgni scelta cambia il futuro del club.",20,Color("#C4D0DC")))
	intro.add_child(_spacer(16))
	var feature_row := HBoxContainer.new()
	feature_row.add_theme_constant_override("separation",8)
	for feature in ["CARRIERA PROFONDA","MATCHDAY 3D","MERCATO DINAMICO"]:
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel",_style(Color(0.04,0.10,0.16,0.78),Color("#496176"),8,10))
		chip.add_child(_label(feature,9,TEXT,true))
		feature_row.add_child(chip)
	intro.add_child(feature_row)
	var form_panel := PanelContainer.new()
	form_panel.custom_minimum_size = Vector2(500,0)
	form_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	form_panel.add_theme_stylebox_override("panel",_style(Color("#0B1421"),Color("#3A536A"),18,28))
	layout.add_child(form_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	form_panel.add_child(column)
	column.add_child(_label("NUOVA CARRIERA  /  2026–27",11,ACCENT,true))
	column.add_child(_label("Scegli il tuo club",30,TEXT,true))
	column.add_child(_label("Prendi il controllo. Costruisci la rosa. Scrivi la storia.",12,MUTED))
	column.add_child(HSeparator.new())
	column.add_child(_label("PROFILO ALLENATORE",10,GOLD,true))
	_setup_manager = LineEdit.new()
	_setup_manager.placeholder_text = "Nome allenatore"
	_setup_manager.text = "Allenatore"
	_setup_manager.custom_minimum_size.y = 48
	column.add_child(_field_label("NOME",_setup_manager))
	column.add_child(_label("CAMPIONATO",10,GOLD,true))
	_setup_league = OptionButton.new()
	_setup_league.custom_minimum_size.y = 48
	for league in FootballDatabase.leagues():
		_setup_league.add_item(str(league.name)+"  ·  "+str(league.country))
		_setup_league.set_item_metadata(_setup_league.item_count-1,str(league.id))
	column.add_child(_field_label("DIVISIONE",_setup_league))
	_setup_club = OptionButton.new()
	_setup_club.custom_minimum_size.y = 48
	column.add_child(_field_label("SQUADRA",_setup_club))
	_setup_league.item_selected.connect(_refresh_setup_clubs)
	_refresh_setup_clubs(0)
	var info := _label("Rose 2026/27 e club delle principali divisioni europee. I dati non disponibili vengono completati con giocatori originali generati dal gioco.",10,MUTED)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(info)
	column.add_child(_spacer(5))
	var start := _button("INIZIA LA CARRIERA  →",Callable(self,"_start_career"),true)
	start.custom_minimum_size.y = 56
	column.add_child(start)
	column.add_child(_button("CARICA SALVATAGGIO",Callable(self,"_load_career"),false))
	column.add_child(_label("FOOTBALL DYNASTY 27  ·  PC",9,MUTED))

func _refresh_setup_clubs(index: int) -> void:
	if _setup_league == null or _setup_club == null:
		return
	_setup_club.clear()
	var league_id: String = str(_setup_league.get_item_metadata(index))
	for club in FootballDatabase.clubs_for_league(league_id):
		_setup_club.add_item(str(club.name)+"  ·  "+str(club.city))
		_setup_club.set_item_metadata(_setup_club.item_count-1,str(club.id))
	if _setup_club.item_count > 0:
		_setup_club.select(0)

func _start_career() -> void:
	var selected_id: String = str(_setup_club.get_item_metadata(_setup_club.selected))
	game.start_career(_setup_manager.text,selected_id)
	_build_shell()
	_show_tab("Home")

func _load_career() -> void:
	var data: Dictionary = SaveManager.load_game()
	if data.is_empty() or not game.load_dict(data):
		_show_setup()
		return
	_build_shell()
	_show_tab("Home")

func _build_shell() -> void:
	_clear_root()
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var shell := VBoxContainer.new()
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.add_theme_constant_override("separation",0)
	add_child(shell)
	var topbar := PanelContainer.new()
	topbar.custom_minimum_size.y = 78
	topbar.add_theme_stylebox_override("panel",_style(Color("#0B1420"),Color("#25394D"),0,18))
	shell.add_child(topbar)
	var top_row := HBoxContainer.new()
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_theme_constant_override("separation",14)
	topbar.add_child(top_row)
	var mark := PanelContainer.new()
	mark.custom_minimum_size = Vector2(44,44)
	mark.add_theme_stylebox_override("panel",_style(ACCENT,ACCENT,10,5))
	var mark_label := _label("FD",17,Color("#111A20"),true)
	mark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_child(mark_label)
	top_row.add_child(mark)
	var brand := VBoxContainer.new()
	brand.add_theme_constant_override("separation",0)
	brand.add_child(_label("FOOTBALL DYNASTY",17,TEXT,true))
	brand.add_child(_label("CAREER MODE  /  2026–27",9,MUTED,true))
	top_row.add_child(brand)
	top_row.add_child(_spacer(1))
	var club_identity := HBoxContainer.new()
	club_identity.add_theme_constant_override("separation",9)
	club_identity.add_child(_crest(game.club,42))
	var club_text := VBoxContainer.new()
	club_text.alignment = BoxContainer.ALIGNMENT_CENTER
	club_text.add_child(_label(str(game.club.get("name","Club")),14,TEXT,true))
	club_text.add_child(_label(str(game.club.get("city",""))+"  ·  "+str(game.league_id),9,MUTED))
	club_identity.add_child(club_text)
	top_row.add_child(club_identity)
	top_row.add_child(_spacer(1))
	top_row.add_child(_top_stat("BUDGET",_money(game.budget),ACCENT))
	top_row.add_child(_top_stat("INGAGGI",_money(game.wage_bill),GOLD))
	top_row.add_child(_top_stat("GIORNATA",str(game.week),TEXT))
	var save_button := _button("SALVA",Callable(self,"_save_career"),false)
	save_button.custom_minimum_size = Vector2(92,42)
	top_row.add_child(save_button)
	var nav_bar := PanelContainer.new()
	nav_bar.custom_minimum_size.y = 54
	nav_bar.add_theme_stylebox_override("panel",_style(Color("#101B29"),Color("#263A4E"),0,8))
	shell.add_child(nav_bar)
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation",5)
	nav_bar.add_child(nav)
	_nav_buttons.clear()
	for item in ["Home","Rosa","Tattiche","Mercato","Giovanili","Competizioni","Statistiche","Spogliatoio","Allenamento","Finanze","Posta","Partita"]:
		var nav_button: Button = _nav_button(item)
		_nav_buttons.append(nav_button)
		nav.add_child(nav_button)
	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation",0)
	shell.add_child(main)
	var page_header := PanelContainer.new()
	page_header.custom_minimum_size.y = 78
	page_header.add_theme_stylebox_override("panel",_style(Color("#0A121D"),Color("#0A121D"),0,20))
	main.add_child(page_header)
	var heading := VBoxContainer.new()
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	heading.add_theme_constant_override("separation",2)
	page_header.add_child(heading)
	title_label = _label("HOME",21,TEXT,true)
	subtitle_label = _label(str(game.season)+"  ·  GIORNATA "+str(game.week),10,MUTED)
	heading.add_child(title_label)
	heading.add_child(subtitle_label)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left",22)
	margin.add_theme_constant_override("margin_right",22)
	margin.add_theme_constant_override("margin_top",10)
	margin.add_theme_constant_override("margin_bottom",28)
	scroll.add_child(margin)
	content_box = VBoxContainer.new()
	content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation",18)
	margin.add_child(content_box)

func _show_tab(tab: String) -> void:
	current_tab = tab
	for nav_button in _nav_buttons:
		var active: bool = str(nav_button.get_meta("tab_name","")) == tab
		nav_button.add_theme_color_override("font_color",ACCENT if active else Color("#A7B5C4"))
		nav_button.add_theme_stylebox_override("normal",_style(Color("#1A2B3B") if active else Color("#101B29"),ACCENT if active else Color("#101B29"),7,8))
		nav_button.add_theme_stylebox_override("hover",_style(Color("#22394B"),Color("#52677A"),7,8))
	if content_box == null:
		return
	for child in content_box.get_children():
		content_box.remove_child(child)
		child.queue_free()
	title_label.text = tab.to_upper()
	subtitle_label.text = str(game.season)+"  ·  GIORNATA "+str(game.week)+"  ·  "+str(game.club.get("name",""))
	match tab:
		"Home": _show_home()
		"Rosa": _show_squad()
		"Tattiche": _show_tactics()
		"Mercato": _show_market()
		"Giovanili": _show_youth_academy()
		"Competizioni": _show_competitions()
		"Statistiche": _show_statistics()
		"Spogliatoio": _show_dressing_room()
		"Allenamento": _show_training()
		"Finanze": _show_finances()
		"Posta": _show_inbox()
		"Partita": _show_match()
		_: _show_home()

func _show_home() -> void:
	var next: Dictionary = game.next_fixture()
	var opponent: Dictionary = {}
	var venue := "PROSSIMA PARTITA"
	if not next.is_empty():
		var opponent_id: String = str(next.away) if str(next.home) == str(game.club.id) else str(next.home)
		opponent = game.club_for_id(opponent_id)
		venue = "GIORNATA "+str(game.week)+"   ·   "+("CASA" if str(next.home) == str(game.club.id) else "TRASFERTA")
	var hero := Control.new()
	hero.custom_minimum_size = Vector2(0,300)
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hero_art := TextureRect.new()
	if ResourceLoader.exists("res://user_assets/fd27_stadium_hero.svg"):
		hero_art.texture = load("res://user_assets/fd27_stadium_hero.svg") as Texture2D
	hero_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hero_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hero_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(hero_art)
	var hero_shade := ColorRect.new()
	hero_shade.color = Color(0.015,0.045,0.075,0.58)
	hero_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hero_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(hero_shade)
	var hero_margin := MarginContainer.new()
	hero_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hero_margin.add_theme_constant_override("margin_left",30)
	hero_margin.add_theme_constant_override("margin_right",30)
	hero_margin.add_theme_constant_override("margin_top",22)
	hero_margin.add_theme_constant_override("margin_bottom",22)
	hero.add_child(hero_margin)
	var hero_row := HBoxContainer.new()
	hero_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_row.add_theme_constant_override("separation",18)
	hero_margin.add_child(hero_row)
	var hero_text := VBoxContainer.new()
	hero_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_text.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_text.add_theme_constant_override("separation",6)
	hero_text.add_child(_label("THE ROAD TO GLORY  /  MANAGER CAREER",10,ACCENT,true))
	hero_text.add_child(_label(str(game.club.get("name","CLUB")).to_upper(),34,TEXT,true))
	hero_text.add_child(_label("La prossima sfida. Il prossimo capitolo.",14,Color("#D4DFE8")))
	hero_text.add_child(_spacer(12))
	var matchup := HBoxContainer.new()
	matchup.add_theme_constant_override("separation",12)
	matchup.add_child(_crest(game.club,62))
	var matchup_names := VBoxContainer.new()
	matchup_names.alignment = BoxContainer.ALIGNMENT_CENTER
	matchup_names.add_child(_label("MATCHDAY  "+str(game.week),10,ACCENT,true))
	matchup_names.add_child(_label("VS",20,TEXT,true))
	matchup_names.add_child(_label(venue,9,MUTED))
	matchup.add_child(matchup_names)
	if not opponent.is_empty():
		matchup.add_child(_crest(opponent,62))
		matchup_names.add_child(_label(str(opponent.get("name","AVVERSARIO")).to_upper(),12,TEXT,true))
	hero_text.add_child(matchup)
	hero_row.add_child(hero_text)
	var action_column := VBoxContainer.new()
	action_column.alignment = BoxContainer.ALIGNMENT_CENTER
	action_column.custom_minimum_size.x = 220
	action_column.add_child(_label("MATCH CENTRE",10,TEXT,true))
	action_column.add_child(_button("PREPARA LA PARTITA  →",Callable(self,"_open_match"),true))
	action_column.add_child(_button("FORMAZIONE",Callable(self,"_go_tactics"),false))
	hero_row.add_child(action_column)
	content_box.add_child(hero)
	var stats := GridContainer.new()
	stats.columns = 5
	stats.add_theme_constant_override("h_separation",10)
	stats.add_theme_constant_override("v_separation",10)
	stats.add_child(_stat_card("SQUAD RATING",str(_squad_average()),"Valutazione media rosa",ACCENT))
	stats.add_child(_stat_card("SQUAD VALUE",_money(_squad_value()),"Valore complessivo",GOLD))
	stats.add_child(_stat_card("BUDGET",_money(game.budget),"Disponibilità mercato",Color("#8FCBFF")))
	stats.add_child(_stat_card("BOARD CONFIDENCE",str(game.board_confidence)+"%","Fiducia dirigenza",ACCENT))
	stats.add_child(_stat_card("SQUAD SIZE",str(game.squad.size()),"Prima squadra",TEXT))
	content_box.add_child(stats)
	var lower := HBoxContainer.new()
	lower.add_theme_constant_override("separation",14)
	var standings_panel := _panel("LEAGUE TABLE  /  CLASSIFICA",Vector2(600,330))
	standings_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var standings_box: VBoxContainer = standings_panel.get_child(0)
	var table_header := HBoxContainer.new()
	table_header.add_child(_cell("#",30,true,MUTED))
	table_header.add_child(_cell("CLUB",250,true,MUTED))
	table_header.add_child(_cell("PG",42,true,MUTED))
	table_header.add_child(_cell("DR",48,true,MUTED))
	table_header.add_child(_cell("PTS",48,true,ACCENT))
	standings_box.add_child(table_header)
	standings_box.add_child(HSeparator.new())
	for i in range(mini(8,game.standings.size())):
		var row_data: Dictionary = game.standings[i]
		var line := HBoxContainer.new()
		line.add_child(_cell(str(i+1),30,i == 0,ACCENT if i < 4 else TEXT))
		line.add_child(_cell(str(row_data.get("club_name","Club")),250,i == 0))
		line.add_child(_cell(str(row_data.get("played",0)),42))
		line.add_child(_cell(_signed(int(row_data.get("gd",0))),48))
		line.add_child(_cell(str(row_data.get("points",0)),48,true,ACCENT))
		standings_box.add_child(line)
	lower.add_child(standings_panel)
	var news_panel := _panel("CLUB NEWS  /  ULTIME NOTIZIE",Vector2(420,330))
	news_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var news_box: VBoxContainer = news_panel.get_child(0)
	if game.inbox.is_empty():
		news_box.add_child(_label("Nessuna nuova comunicazione.",12,MUTED))
	for item in game.inbox.slice(0,5):
		news_box.add_child(_label(str(item.get("title","Aggiornamento")),12,TEXT,true))
		var body := _label(str(item.get("body","")),10,MUTED)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		news_box.add_child(body)
		news_box.add_child(HSeparator.new())
	lower.add_child(news_panel)
	content_box.add_child(lower)
	var quick := HBoxContainer.new()
	quick.add_theme_constant_override("separation",8)
	quick.add_child(_button("SQUAD HUB",Callable(self,"_go_squad"),false))
	quick.add_child(_button("TRANSFER MARKET",Callable(self,"_go_market"),false))
	quick.add_child(_button("TACTICAL BOARD",Callable(self,"_go_tactics"),false))
	quick.add_child(_button("TRAINING GROUND",Callable(self,"_go_training"),false))
	content_box.add_child(quick)

func _show_squad() -> void:
	content_box.add_child(_section_title("SQUAD HUB","La tua squadra, le gerarchie e l'undici titolare."))
	var summary := HBoxContainer.new()
	summary.add_theme_constant_override("separation",10)
	summary.add_child(_stat_card("PLAYERS",str(game.squad.size()),"Elementi in rosa",ACCENT))
	summary.add_child(_stat_card("OVERALL",str(_squad_average()),"Media generale",GOLD))
	summary.add_child(_stat_card("MARKET VALUE",_money(_squad_value()),"Valore stimato",TEXT))
	summary.add_child(_stat_card("WAGE BILL",_money(game.wage_bill),"Costo settimanale",Color("#8FCBFF")))
	content_box.add_child(summary)
	var formation_row := HBoxContainer.new()
	formation_row.add_theme_constant_override("separation",14)
	var pitch_panel := _panel("STARTING XI  /  "+game.formation,Vector2(850,330))
	pitch_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pitch := FootballPitch.new()
	pitch.custom_minimum_size = Vector2(900,286)
	pitch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pitch.set_lineup(game._starting_players(),game.formation,str(game.club.get("short","CLUB")),Color.from_string(str(game.club.get("primary","#20A56B")),Color("#20A56B")))
	pitch.lineup_swapped.connect(func(player_ids: Array):
		game.starting_xi_ids = player_ids.duplicate()
		SaveManager.save_game(game.save_dict())
		_show_toast("Undici titolare aggiornato.")
	)
	pitch_panel.get_child(0).add_child(pitch)
	formation_row.add_child(pitch_panel)
	var status_panel := _panel("SQUAD STATUS",Vector2(270,330))
	status_panel.custom_minimum_size.x = 270
	var status_box: VBoxContainer = status_panel.get_child(0)
	status_box.add_child(_label("XI RATING",10,MUTED,true))
	status_box.add_child(_label(str(_starting_xi_average())+"/99",32,ACCENT,true))
	status_box.add_child(_label("FORMAZIONE",10,MUTED,true))
	status_box.add_child(_label(game.formation,20,TEXT,true))
	status_box.add_child(_label("CAPITANO",10,MUTED,true))
	status_box.add_child(_label(str(game.dressing_room.get("captain_name","Da nominare")),13,GOLD,true))
	status_box.add_child(_button("MODIFICA TATTICHE",Callable(self,"_go_tactics"),true))
	formation_row.add_child(status_panel)
	content_box.add_child(formation_row)
	content_box.add_child(_section_title("PLAYER COLLECTION","Seleziona un calciatore per consultare la scheda o inserirlo nell'undici."))
	var filter_panel := _panel("FILTRI ROSA",Vector2(680,100))
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation",10)
	var position_filter := _option(["Tutti","Portieri","Difensori","Centrocampisti","Attaccanti"],"Tutti")
	position_filter.custom_minimum_size.x = 160
	filter_row.add_child(_field_label("RUOLO",position_filter))
	var search := LineEdit.new()
	search.placeholder_text = "Cerca giocatore..."
	search.custom_minimum_size = Vector2(240,42)
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_row.add_child(_field_label("RICERCA",search))
	var sort_filter := _option(["Valutazione","Potenziale","Età crescente","Valore"],"Valutazione")
	sort_filter.custom_minimum_size.x = 170
	filter_row.add_child(_field_label("ORDINA",sort_filter))
	filter_panel.get_child(0).add_child(filter_row)
	content_box.add_child(filter_panel)
	var count_label := _label("",10,MUTED,true)
	content_box.add_child(count_label)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",14)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_child(grid)
	var refresh := func() -> void:
		_refresh_squad_grid(grid,count_label,position_filter.get_item_text(position_filter.selected),search.text,sort_filter.get_item_text(sort_filter.selected))
	position_filter.item_selected.connect(func(_i: int): refresh.call())
	sort_filter.item_selected.connect(func(_i: int): refresh.call())
	search.text_changed.connect(func(_value: String): refresh.call())
	refresh.call()

func _refresh_squad_grid(grid: GridContainer,count_label: Label,position_filter: String,query: String,sort_mode: String) -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	var filtered: Array = []
	var normalized_query: String = query.strip_edges().to_lower()
	for player in game.squad:
		if position_filter != "Tutti" and FootballDatabase.position_group(str(player.get("position",""))) != position_filter:
			continue
		if not normalized_query.is_empty():
			var searchable: String = str(player.get("name","")).to_lower()+" "+str(player.get("number",0))
			if not searchable.contains(normalized_query):
				continue
		filtered.append(player)
	filtered.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		match sort_mode:
			"Potenziale":
				if int(a.get("potential",0)) != int(b.get("potential",0)):
					return int(a.get("potential",0)) > int(b.get("potential",0))
				return int(a.get("overall",0)) > int(b.get("overall",0))
			"Età crescente":
				if int(a.get("age",0)) != int(b.get("age",0)):
					return int(a.get("age",0)) < int(b.get("age",0))
				return int(a.get("overall",0)) > int(b.get("overall",0))
			"Valore":
				return int(a.get("value",0)) > int(b.get("value",0))
			_:
				return int(a.get("overall",0)) > int(b.get("overall",0))
	)
	count_label.text = str(filtered.size())+" GIOCATORI  /  "+str(game.squad.size())+" IN ROSA"
	if filtered.is_empty():
		var empty := _panel("NESSUN GIOCATORE",Vector2(420,100))
		empty.get_child(0).add_child(_label("Modifica la ricerca o il filtro ruolo.",12,MUTED))
		grid.add_child(empty)
		return
	for player in filtered:
		grid.add_child(_player_card(player))

func _show_tactics() -> void:
	content_box.add_child(_section_title("LAVAGNA TATTICA","Disegna la tua identità di gioco"))
	var row := HBoxContainer.new()
	var left := _panel("SISTEMA DI GIOCO",Vector2(330,490))
	var controls: VBoxContainer = left.get_child(0)
	var formation := _option(["4-3-3","4-2-3-1","3-5-2","3-4-3","4-4-2","4-1-4-1"],game.formation)
	controls.add_child(_field_label("Modulo",formation))
	formation.item_selected.connect(func(i: int): game.formation = formation.get_item_text(i))
	var mentality := _option(["Difensiva","Equilibrata","Offensiva"],game.mentality)
	controls.add_child(_field_label("Mentalità",mentality))
	mentality.item_selected.connect(func(i: int): game.mentality = mentality.get_item_text(i))
	var style := _option(["Possesso","Pressing alto","Contropiede","Ampiezza","Transizioni rapide"],game.play_style)
	controls.add_child(_field_label("Stile di gioco",style))
	style.item_selected.connect(func(i: int): game.play_style = style.get_item_text(i))
	controls.add_child(_label("INDICAZIONI",11,GOLD,true))
	for note in ["Linea difensiva: media","Pressing: organizzato","Ampiezza: equilibrata","Costruzione: dal basso"]:
		controls.add_child(_label("•  "+note,12,MUTED))
	controls.add_child(_button("SALVA IMPOSTAZIONI",Callable(self,"_save_career"),true))
	row.add_child(left)
	var board := _panel("DISPOSIZIONE IN CAMPO",Vector2(700,490))
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pitch := FootballPitch.new()
	pitch.custom_minimum_size = Vector2(720,440)
	pitch.home_name = str(game.club.get("short","CLUB"))
	pitch.away_name = "FORMAZIONE"
	pitch.set_lineup(game._starting_players(),game.formation,str(game.club.get("short","CLUB")),Color.from_string(str(game.club.get("primary","#20A56B")),Color("#20A56B")))
	pitch.lineup_swapped.connect(func(player_ids: Array):
		game.starting_xi_ids = player_ids.duplicate()
		SaveManager.save_game(game.save_dict())
		_show_toast("Formazione aggiornata: posizioni scambiate.")
	)
	formation.item_selected.connect(func(_i: int): pitch.set_lineup(game._starting_players(),game.formation,str(game.club.get("short","CLUB")),Color.from_string(str(game.club.get("primary","#20A56B")),Color("#20A56B"))))
	board.get_child(0).add_child(pitch)
	row.add_child(board)
	content_box.add_child(row)
	content_box.add_child(_label("TRASCINA I GIOCATORI SUL CAMPO PER SCAMBIARE I RUOLI. La nuova disposizione viene salvata automaticamente.",11,ACCENT,true))
	content_box.add_child(_label("Le impostazioni tattiche influenzano la probabilità di creare occasioni durante la simulazione.",12,MUTED))

	var bench_panel := _panel("PANCHINA  ·  CAMBIA L'UNDICI",Vector2(700,250))
	bench_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bench_box: VBoxContainer = bench_panel.get_child(0)
	bench_box.add_child(_label("Seleziona un calciatore per sostituire il titolare più debole del suo reparto. Gli indisponibili non possono essere schierati.",10,MUTED))
	var bench_grid := GridContainer.new()
	bench_grid.columns = 3
	bench_grid.add_theme_constant_override("h_separation",10)
	bench_grid.add_theme_constant_override("v_separation",10)
	var reserve_players: Array = game.squad.duplicate()
	reserve_players.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		return int(a.get("overall",0)) > int(b.get("overall",0))
	)
	var reserve_count: int = 0
	for player in reserve_players:
		if game.is_starter(str(player.get("id",""))):
			continue
		if int(player.get("injury_weeks",0)) > 0 or int(player.get("suspension_weeks",0)) > 0:
			continue
		var reserve_card := _panel(str(player.get("name","Calciatore")),Vector2(245,108))
		reserve_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var reserve_body: VBoxContainer = reserve_card.get_child(0)
		reserve_body.add_child(_label(str(player.get("position",""))+"  ·  GEN "+str(player.get("overall",0))+"  ·  POT "+str(player.get("potential",0)),10,MUTED))
		var reserve_id: String = str(player.get("id",""))
		reserve_body.add_child(_button("INSERISCI NELL'UNDICI",func(): _replace_tactical_starter(reserve_id),true))
		bench_grid.add_child(reserve_card)
		reserve_count += 1
		if reserve_count >= 9:
			break
	if reserve_count == 0:
		bench_box.add_child(_label("Nessuna riserva disponibile.",11,MUTED))
	else:
		bench_box.add_child(bench_grid)
	content_box.add_child(bench_panel)

func _replace_tactical_starter(player_id: String) -> void:
	var response: String = game.set_starting_xi(player_id)
	if response.contains("titolare al posto di"):
		SaveManager.save_game(game.save_dict())
		_show_toast(response)
		_show_tab("Tattiche")
	else:
		_show_toast(response)

func _show_market() -> void:
	content_box.add_child(_section_title("CALCIOMERCATO E SCOUTING","Ricerca, trattative e giocatori seguiti dagli osservatori"))
	var top := HBoxContainer.new()
	top.add_child(_stat_card("BUDGET TRASFERIMENTI",_money(game.budget),"Disponibilità residua",ACCENT))
	top.add_child(_stat_card("MONTE INGAGGI",_money(game.wage_bill),"Costo settimanale",GOLD))
	top.add_child(_stat_card("OSSERVATI",str(game.scouting_watchlist.size())+"/24","Obiettivi monitorati",Color("#91B9FF")))
	content_box.add_child(top)
	var filter_panel := _panel("RICERCA E FILTRI",Vector2(760,116))
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation",10)
	var position_filter := _option(["Tutti","Portieri","Difensori","Centrocampisti","Attaccanti"],"Tutti")
	position_filter.custom_minimum_size.x = 165
	filter_row.add_child(_field_label("REPARTO",position_filter))
	var search := LineEdit.new()
	search.placeholder_text = "Cerca calciatore, club o nazionalità..."
	search.custom_minimum_size = Vector2(280,42)
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_row.add_child(_field_label("CERCA",search))
	var sort_filter := _option(["Valutazione","Potenziale","Prezzo crescente","Età"],"Valutazione")
	sort_filter.custom_minimum_size.x = 170
	filter_row.add_child(_field_label("ORDINA PER",sort_filter))
	var only_watched := CheckBox.new()
	only_watched.text = "Solo osservati"
	only_watched.add_theme_color_override("font_color",TEXT)
	filter_row.add_child(only_watched)
	filter_panel.get_child(0).add_child(filter_row)
	content_box.add_child(filter_panel)
	var count_label := _label("",10,MUTED,true)
	content_box.add_child(count_label)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_child(grid)
	var refresh := func() -> void:
		for child in grid.get_children():
			grid.remove_child(child)
			child.queue_free()
		var filtered: Array = []
		var normalized_query: String = search.text.strip_edges().to_lower()
		var selected_position: String = position_filter.get_item_text(position_filter.selected)
		for player in game.transfer_targets:
			if selected_position != "Tutti" and FootballDatabase.position_group(str(player.get("position",""))) != selected_position:
				continue
			if only_watched.button_pressed and not game.is_scouting_player(str(player.get("id",""))):
				continue
			if not normalized_query.is_empty():
				var seller: Dictionary = game.club_for_id(str(player.get("seller_club_id","")))
				var searchable: String = str(player.get("name","")).to_lower()+" "+str(seller.get("name","")).to_lower()+" "+str(player.get("country","")).to_lower()
				if not searchable.contains(normalized_query):
					continue
			filtered.append(player)
		filtered.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
			match sort_filter.get_item_text(sort_filter.selected):
				"Potenziale":
					if int(a.get("potential",0)) != int(b.get("potential",0)):
						return int(a.get("potential",0)) > int(b.get("potential",0))
					return int(a.get("overall",0)) > int(b.get("overall",0))
				"Prezzo crescente":
					return int(a.get("asking_price",a.get("value",0))) < int(b.get("asking_price",b.get("value",0)))
				"Età":
					if int(a.get("age",0)) != int(b.get("age",0)):
						return int(a.get("age",0)) < int(b.get("age",0))
					return int(a.get("overall",0)) > int(b.get("overall",0))
				_:
					return int(a.get("overall",0)) > int(b.get("overall",0))
		)
		count_label.text = str(filtered.size())+" PROFILI MOSTRATI  ·  "+str(game.transfer_targets.size())+" DISPONIBILI"
		if filtered.is_empty():
			var empty := _panel("NESSUN CALCIATORE TROVATO",Vector2(420,100))
			empty.get_child(0).add_child(_label("Modifica i filtri oppure rimuovi il filtro Solo osservati.",11,MUTED))
			grid.add_child(empty)
			return
		for player in filtered:
			grid.add_child(_transfer_target_card(player))
	position_filter.item_selected.connect(func(_i: int): refresh.call())
	sort_filter.item_selected.connect(func(_i: int): refresh.call())
	search.text_changed.connect(func(_value: String): refresh.call())
	only_watched.toggled.connect(func(_enabled: bool): refresh.call())
	refresh.call()

func _transfer_target_card(player: Dictionary) -> PanelContainer:
	var player_id: String = str(player.get("id",""))
	var is_watched: bool = game.is_scouting_player(player_id)
	var seller: Dictionary = game.club_for_id(str(player.get("seller_club_id","")))
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(700,300)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tier_colour := Color("#A9B6C5")
	var overall := int(player.get("overall",0))
	if overall >= 85:
		tier_colour = Color("#D8B66B")
	elif overall >= 78:
		tier_colour = Color("#A8D9E8")
	card.add_theme_stylebox_override("panel",_style(Color("#101D2D"),Color("#344C61"),12,12))
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation",14)
	card.add_child(layout)
	var identity_column := VBoxContainer.new()
	identity_column.custom_minimum_size.x = 170
	identity_column.add_theme_constant_override("separation",5)
	var portrait := PlayerPortrait.new()
	portrait.setup(player,seller,Vector2(160,205))
	identity_column.add_child(portrait)
	var overall_label := _label("GEN  "+str(overall)+"   ·   POT "+str(player.get("potential",0)),13,tier_colour,true)
	overall_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	identity_column.add_child(overall_label)
	var club_label := _label(str(seller.get("name","Club")),9,MUTED,true)
	club_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	identity_column.add_child(club_label)
	layout.add_child(identity_column)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",5)
	layout.add_child(body)
	var top := HBoxContainer.new()
	top.add_child(_label(str(player.get("name","Calciatore")).to_upper(),18,TEXT,true))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	var pos := PanelContainer.new()
	pos.add_theme_stylebox_override("panel",_style(Color("#26394A"),Color("#52697D"),6,7))
	pos.add_child(_label(str(player.get("position","")),11,tier_colour,true))
	top.add_child(pos)
	body.add_child(top)
	body.add_child(_label(str(player.get("age",0))+" ANNI  ·  "+str(player.get("country",""))+"  ·  "+str(player.get("personality","Professionista")),9,MUTED))
	body.add_child(_label("VALORE  "+_money(int(player.get("value",0)))+"    RICHIESTA  "+_money(int(player.get("asking_price",0))),11,ACCENT,true))
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation",8)
	var offer := SpinBox.new()
	offer.min_value = 0
	offer.max_value = maxf(0.0,float(game.budget))
	offer.step = 50000
	offer.value = int(player.get("asking_price",0))
	offer.custom_minimum_size.x = 145
	controls.add_child(_field_label("OFFERTA  €",offer))
	var wage := SpinBox.new()
	wage.min_value = 1000
	wage.max_value = 1000000
	wage.step = 1000
	wage.value = int(player.get("wage",1000))
	wage.custom_minimum_size.x = 130
	controls.add_child(_field_label("INGAGGIO / SETT.",wage))
	var role := _option(["Fondamentale","Importante","Promessa","Turnover","Sporadico"],"Importante")
	role.custom_minimum_size.x = 150
	body.add_child(controls)
	body.add_child(_field_label("RUOLO PROMESSO",role))
	var terms_row := HBoxContainer.new()
	terms_row.add_theme_constant_override("separation",8)
	var contract_years := SpinBox.new()
	contract_years.min_value = 1
	contract_years.max_value = 5
	contract_years.value = 3
	contract_years.step = 1
	contract_years.custom_minimum_size.x = 72
	var signing_bonus := SpinBox.new()
	signing_bonus.min_value = 0
	signing_bonus.max_value = maxf(0.0,minf(5000000.0,float(game.budget)))
	signing_bonus.step = 25000
	signing_bonus.custom_minimum_size.x = 120
	var appearance_bonus := SpinBox.new()
	appearance_bonus.min_value = 0
	appearance_bonus.max_value = 100000
	appearance_bonus.step = 1000
	appearance_bonus.custom_minimum_size.x = 100
	terms_row.add_child(_field_label("ANNI",contract_years))
	terms_row.add_child(_field_label("BONUS FIRMA",signing_bonus))
	terms_row.add_child(_field_label("BONUS PRESENZA",appearance_bonus))
	body.add_child(terms_row)
	var has_session: bool = game.transfer_sessions.has(player_id)
	if has_session:
		var session: Dictionary = game.transfer_sessions[player_id]
		offer.value = int(session.get("asking_price",offer.value))
		wage.value = int(session.get("weekly_wage",wage.value))
		contract_years.value = int(session.get("contract_years",3))
		signing_bonus.value = int(session.get("signing_bonus",0))
		appearance_bonus.value = int(session.get("appearance_bonus",0))
		for role_index in range(role.item_count):
			if role.get_item_text(role_index) == str(session.get("role","Importante")):
				role.select(role_index)
		var is_seller_stage: bool = str(session.get("stage","")) == "club"
		offer.editable = is_seller_stage
		var stage_text: String = "CLUB VENDITORE" if is_seller_stage else "TRATTATIVA CON IL CALCIATORE"
		body.add_child(_label("TRATTATIVA APERTA  ·  "+stage_text+"  ·  TURNO "+str(session.get("round",1)),9,GOLD,true))
		if not is_seller_stage:
			body.add_child(_label("PREZZO CONCORDATO  "+_money(int(session.get("club_offer",0))),9,ACCENT))
		var session_actions := HBoxContainer.new()
		var action_caption: String = "RILANCIA AL CLUB" if is_seller_stage else "RILANCIA AL GIOCATORE"
		session_actions.add_child(_button(action_caption,func(): _respond_negotiation(player_id,int(offer.value),int(wage.value),role.get_item_text(role.selected),int(contract_years.value),int(signing_bonus.value),int(appearance_bonus.value)),true))
		session_actions.add_child(_button("INTERROMPI",func(): _cancel_negotiation(player_id),false))
		body.add_child(session_actions)
	else:
		var action_row := HBoxContainer.new()
		action_row.add_child(_button("AVVIA TRATTATIVA",func(): _start_negotiation(player_id,int(offer.value),int(wage.value),role.get_item_text(role.selected),int(contract_years.value),int(signing_bonus.value),int(appearance_bonus.value)),true))
		action_row.add_child(_button("★ OSSERVA" if not is_watched else "★ OSSERVATO",func(): _toggle_scouting_target(player_id),false))
		body.add_child(action_row)
	return card

func _start_negotiation(player_id: String,offer: int,wage: int,role: String,years: int,signing_bonus: int,appearance_bonus: int) -> void:
	var result: Dictionary = game.start_transfer_negotiation(player_id,offer,wage,role,years,signing_bonus,appearance_bonus)
	SaveManager.save_game(game.save_dict())
	_show_toast(str(result.get("status","Trattativa"))+" · "+str(result.get("message","")))
	_show_tab("Mercato")

func _respond_negotiation(player_id: String,offer: int,wage: int,role: String,years: int,signing_bonus: int,appearance_bonus: int) -> void:
	var session: Dictionary = game.transfer_sessions.get(player_id,{})
	var is_club_stage: bool = str(session.get("stage","")) == "club"
	var result: Dictionary = game.respond_transfer_negotiation(player_id,true,wage,role,offer if is_club_stage else -1,years,signing_bonus,appearance_bonus)
	SaveManager.save_game(game.save_dict())
	_show_toast(str(result.get("status","Trattativa"))+" · "+str(result.get("message","")))
	_show_tab("Mercato")
func _cancel_negotiation(player_id: String) -> void:
	var result: Dictionary = game.respond_transfer_negotiation(player_id,false)
	SaveManager.save_game(game.save_dict())
	_show_toast(str(result.get("message",result.get("status","Trattativa interrotta"))))
	_show_tab("Mercato")

func _toggle_scouting_target(player_id: String) -> void:
	var result: Dictionary = game.toggle_scouting_watch(player_id)
	SaveManager.save_game(game.save_dict())
	_show_toast(str(result.get("message",result.get("status","Aggiornamento lista osservati"))))
	_show_tab("Mercato")


func _show_youth_academy() -> void:
	content_box.add_child(_section_title("SETTORE GIOVANILE","Scopri talenti, sviluppali e portali in prima squadra"))
	var summary := HBoxContainer.new()
	summary.add_child(_stat_card("PROSPETTI",str(game.academy_candidates.size()),"Giovani osservati",ACCENT))
	summary.add_child(_stat_card("POSTI ROSA",str(maxi(0,30-game.squad.size())),"Disponibili in prima squadra",TEXT))
	summary.add_child(_stat_card("BUDGET INGAGGI",_money(maxi(0,game.wage_budget-game.wage_bill)),"Margine settimanale",GOLD))
	content_box.add_child(summary)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",12)
	for player in game.academy_candidates:
		var card := _panel(str(player.name),Vector2(280,190))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var body: VBoxContainer = card.get_child(0)
		var portrait := PlayerPortrait.new()
		portrait.setup(player,game.club,Vector2(72,100))
		var row := HBoxContainer.new()
		row.add_child(portrait)
		var stats := VBoxContainer.new()
		stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats.add_child(_label(str(player.position)+"  ·  "+str(player.age)+" ANNI",10,MUTED,true))
		stats.add_child(_label("GEN "+str(player.overall),18,TEXT,true))
		stats.add_child(_label("POT "+str(player.potential),18,ACCENT,true))
		stats.add_child(_label("VAL "+_money(int(player.value)),10,GOLD))
		stats.add_child(_label("Contratto: da definire",9,MUTED))
		row.add_child(stats)
		body.add_child(row)
		body.add_child(_button("PROMUOVI IN PRIMA SQUADRA",func(): _sign_youth(str(player.id)),true))
		grid.add_child(card)
	content_box.add_child(grid)
	if game.academy_candidates.is_empty():
		content_box.add_child(_label("Non ci sono prospetti disponibili. Il vivaio verrà aggiornato alla prossima stagione.",12,MUTED))

func _show_competitions() -> void:
	content_box.add_child(_section_title("COMPETIZIONI","Campionato nazionale e percorso stagionale"))
	var summary := HBoxContainer.new()
	summary.add_child(_stat_card("CAMPIONATO",str(FootballDatabase.LEAGUES[game.league_id].name),"Stagione "+game.season,ACCENT))
	summary.add_child(_stat_card("GIORNATA",str(game.week),"Calendario andata e ritorno",TEXT))
	summary.add_child(_stat_card("PARTITE GIOCATE",str(_played_fixtures()),"Nel campionato",GOLD))
	content_box.add_child(summary)
	if not game.last_playoff.is_empty():
		var playoff_panel := _panel("PLAYOFF PROMOZIONE · ULTIMO TABELLONE",Vector2(780,210))
		var playoff_body: VBoxContainer = playoff_panel.get_child(0)
		var playoff_winner_id: String = str(game.last_playoff.get("winner",""))
		var playoff_winner: Dictionary = game.club_for_id(playoff_winner_id)
		playoff_body.add_child(_label("PROMOSSA: "+str(playoff_winner.get("name",playoff_winner_id)),14,GOLD,true))
		for playoff_index in range(game.last_playoff.get("matches",[]).size()):
			var playoff_match: Dictionary = game.last_playoff.matches[playoff_index]
			var playoff_home: Dictionary = game.club_for_id(str(playoff_match.get("home","")))
			var playoff_away: Dictionary = game.club_for_id(str(playoff_match.get("away","")))
			var playoff_winner_club: Dictionary = game.club_for_id(str(playoff_match.get("winner","")))
			var playoff_label: String = "FINALE" if playoff_index == 2 else "SEMIFINALE "+str(playoff_index+1)
			var playoff_score: String = str(playoff_match.get("home_goals",playoff_match.get("home_aggregate",0)))+" - "+str(playoff_match.get("away_goals",playoff_match.get("away_aggregate",0)))
			var tie_note: String = " · "+str(playoff_match.get("decided_by","")) if str(playoff_match.get("decided_by","")) in ["extra_time","penalties"] else ""
			playoff_body.add_child(_label(playoff_label+"  ·  "+str(playoff_home.get("name",""))+"  "+playoff_score+"  "+str(playoff_away.get("name",""))+"  ·  Vince "+str(playoff_winner_club.get("name",""))+tie_note,10,TEXT))
		content_box.add_child(playoff_panel)
	content_box.add_child(_label("COPPE NAZIONALI ED EUROPEE",14,TEXT,true))
	var cup_grid := GridContainer.new()
	cup_grid.columns = 2
	cup_grid.add_theme_constant_override("h_separation",12)
	cup_grid.add_theme_constant_override("v_separation",12)
	for cup_id in ["domestic","champions","europa","conference"]:
		if not game.cups.has(cup_id):
			continue
		var cup: Dictionary = game.cups[cup_id]
		var card := _panel(str(cup.name),Vector2(360,190))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var body: VBoxContainer = card.get_child(0)
		var status: String = "COMPLETATA" if bool(cup.get("completed",false)) else str(cup.get("teams",[]).size())+" SQUADRE RIMASTE"
		body.add_child(_label(status,10,GOLD,true))
		if bool(cup.get("completed",false)):
			var champion: Dictionary = FootballDatabase.club_by_id(str(cup.get("champion","")))
			body.add_child(_label("Vincitore: "+str(champion.get("name","—")),14,ACCENT,true))
		else:
			body.add_child(_label("Fase: "+str(cup.get("round_name","Turno preliminare")),12,TEXT))
		var history: Array = cup.get("history",[])
		if not history.is_empty():
			var last_round: Dictionary = history.back()
			body.add_child(_label("Ultimo turno: "+str(last_round.get("round_name","")),10,MUTED))
			var matches: Array = last_round.get("matches",[])
			for cup_fixture in matches.slice(0,3):
				var home: Dictionary = FootballDatabase.club_by_id(str(cup_fixture.home))
				var away: Dictionary = FootballDatabase.club_by_id(str(cup_fixture.away))
				body.add_child(_label(str(home.get("short",cup_fixture.home))+"  "+str(cup_fixture.home_goals)+" - "+str(cup_fixture.away_goals)+"  "+str(away.get("short",cup_fixture.away)),10,MUTED))
		else:
			body.add_child(_label("La competizione inizierà durante la stagione.",10,MUTED))
		cup_grid.add_child(card)
	content_box.add_child(cup_grid)
	var table_panel := _panel("CLASSIFICA COMPLETA",Vector2(780,700))
	var box: VBoxContainer = table_panel.get_child(0)
	_add_table_header(box,["POS","SQUADRA","PG","V","N","P","GF","GS","DR","PT"])
	for i in range(game.standings.size()):
		var row: Dictionary = game.standings[i]
		var line := HBoxContainer.new()
		line.add_child(_cell(str(i+1),42))
		line.add_child(_cell(str(row.club_name),210,true))
		for key in ["played","won","drawn","lost","gf","ga","gd","points"]:
			line.add_child(_cell(_signed(int(row[key])) if key == "gd" else str(row[key]),46,key=="points",ACCENT if key=="points" else TEXT))
		box.add_child(line)
	content_box.add_child(table_panel)
	if not game.paired_standings.is_empty():
		var paired_league_data: Dictionary = FootballDatabase.LEAGUES.get(game.paired_league_id,{})
		var paired_title: String = str(paired_league_data.get("name",game.paired_league_id))
		var paired_panel := _panel(paired_title.to_upper()+"  ·  CLASSIFICA COLLEGATA",Vector2(780,420))
		var paired_box: VBoxContainer = paired_panel.get_child(0)
		paired_box.add_child(_label("La divisione collegata viene simulata in parallelo. A fine stagione si applicano promozioni e retrocessioni.",10,MUTED))
		_add_table_header(paired_box,["POS","SQUADRA","PG","DR","PT"])
		for i in range(mini(8,game.paired_standings.size())):
			var paired_row: Dictionary = game.paired_standings[i]
			var paired_line := HBoxContainer.new()
			paired_line.add_child(_cell(str(i+1),42))
			paired_line.add_child(_cell(str(paired_row.get("club_name","")),260,true))
			paired_line.add_child(_cell(str(paired_row.get("played",0)),54))
			paired_line.add_child(_cell(_signed(int(paired_row.get("gd",0))),54))
			paired_line.add_child(_cell(str(paired_row.get("points",0)),54,true,ACCENT))
			paired_box.add_child(paired_line)
		content_box.add_child(paired_panel)
	var fixture_panel := _panel("PROSSIMI RISULTATI",Vector2(780,240))
	var fixture_box: VBoxContainer = fixture_panel.get_child(0)
	var shown: int = 0
	for fixture in game.fixtures:
		if int(fixture.week) >= game.week and shown < 12:
			var home: Dictionary = game.club_for_id(str(fixture.home))
			var away: Dictionary = game.club_for_id(str(fixture.away))
			var score: String = "vs" if not bool(fixture.played) else str(fixture.home_goals)+" - "+str(fixture.away_goals)
			fixture_box.add_child(_label("G"+str(fixture.week)+"     "+str(home.get("name",""))+"   "+score+"   "+str(away.get("name","")),11,MUTED))
			shown += 1
	content_box.add_child(fixture_panel)

func _show_training() -> void:
	content_box.add_child(_section_title("CENTRO ALLENAMENTO","Programmazione settimanale e sviluppo individuale dei calciatori"))
	var summary := HBoxContainer.new()
	summary.add_child(_stat_card("CENTRO SPORTIVO","LIV. "+str(game.facility_level)+"/5","Qualità delle strutture",ACCENT))
	summary.add_child(_stat_card("FOCUS SETTIMANALE",game.training_focus,"Si applica alla prossima settimana",GOLD))
	var development_ready: int = 0
	for player in game.squad:
		if int(player.get("overall",0)) < int(player.get("potential",0)) and int(player.get("age",25)) < 36:
			development_ready += 1
	summary.add_child(_stat_card("IN SVILUPPO",str(development_ready),"Calciatori con margine di crescita",TEXT))
	content_box.add_child(summary)
	var programme := _panel("PROGRAMMA DELLA SQUADRA",Vector2(720,190))
	var programme_box: VBoxContainer = programme.get_child(0)
	var focus := _option(["Equilibrato","Recupero","Tecnica","Tattica"],game.training_focus)
	programme_box.add_child(_field_label("OBIETTIVO SETTIMANALE",focus))
	programme_box.add_child(_label("La scelta viene applicata quando concludi la prossima giornata: recupero migliora condizione e tempi di rientro, tecnica aumenta la brillantezza, tattica sostiene morale e preparazione.",11,MUTED))
	programme_box.add_child(_button("SALVA PROGRAMMA SETTIMANALE",func():
		game.change_training_focus(focus.get_item_text(focus.selected))
		SaveManager.save_game(game.save_dict())
		_show_toast("Programma "+game.training_focus+" salvato per la prossima settimana.")
		_show_tab("Allenamento")
	,true))
	content_box.add_child(programme)
	content_box.add_child(_section_title("PIANI INDIVIDUALI","Assegna un percorso specifico a ogni giocatore. La crescita dipende da età, potenziale e strutture."))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for player in game.squad:
		var card := _panel(str(player.get("name","Calciatore")),Vector2(270,190))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var body: VBoxContainer = card.get_child(0)
		var row := HBoxContainer.new()
		var portrait := PlayerPortrait.new()
		portrait.setup(player,game.club,Vector2(58,78))
		row.add_child(portrait)
		var player_info := VBoxContainer.new()
		player_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		player_info.add_child(_label(str(player.get("position",""))+"  ·  "+str(player.get("age",0))+" ANNI",9,MUTED,true))
		player_info.add_child(_label("GEN "+str(player.get("overall",0))+"   POT "+str(player.get("potential",0)),13,GOLD,true))
		player_info.add_child(_label("FIT "+str(player.get("fitness",0))+"%   FOR "+str(player.get("sharpness",0))+"%",9,ACCENT))
		row.add_child(player_info)
		body.add_child(row)
		var focus_options: Array = ["Equilibrato","Velocità","Finalizzazione","Regia","Dribbling","Difesa","Fisico"]
		if str(player.get("position","")) == "POR":
			focus_options.append("Portiere")
		var selected_focus: String = str(player.get("development_focus","Equilibrato"))
		if not focus_options.has(selected_focus):
			selected_focus = "Equilibrato"
		var individual_focus := _option(focus_options,selected_focus)
		body.add_child(_field_label("PIANO INDIVIDUALE",individual_focus))
		var progress := ProgressBar.new()
		progress.min_value = 0
		progress.max_value = 100
		progress.value = float(player.get("development_progress",0.0))
		progress.show_percentage = false
		progress.custom_minimum_size.y = 8
		body.add_child(progress)
		var focus_label: String = selected_focus.to_upper()
		var status_text: String = "POTENZIALE RAGGIUNTO" if int(player.get("overall",0)) >= int(player.get("potential",0)) else "PROGRESSO ALLENAMENTO  "+str(int(progress.value))+"%"
		if int(player.get("age",25)) >= 36:
			status_text = "FASE ESPERIENZA"
		body.add_child(_label(focus_label+"  ·  "+status_text,9,MUTED))
		var player_id: String = str(player.get("id",""))
		individual_focus.item_selected.connect(func(index: int):
			_set_player_development_plan(player_id,individual_focus.get_item_text(index))
		)
		grid.add_child(card)
	content_box.add_child(grid)

func _set_player_development_plan(player_id: String,focus: String) -> void:
	var result: Dictionary = game.set_player_development_focus(player_id,focus)
	if str(result.get("status","")) == "Piano aggiornato":
		SaveManager.save_game(game.save_dict())
		_show_toast(str(result.get("message","Piano aggiornato")))
		_show_tab("Allenamento")
	else:
		_show_toast(str(result.get("message",result.get("status","Piano non aggiornato"))))


func _show_finances() -> void:
	content_box.add_child(_section_title("FINANZE DEL CLUB","Bilancio, stipendi, investimenti e fiducia della dirigenza"))
	var row := HBoxContainer.new()
	row.add_child(_stat_card("BUDGET TRASFERIMENTI",_money(game.budget),"Disponibile",ACCENT))
	row.add_child(_stat_card("MONTE INGAGGI",_money(game.wage_bill),"Costo settimanale",GOLD))
	row.add_child(_stat_card("LIMITE INGAGGI",_money(game.wage_budget),"Budget settimanale",TEXT))
	row.add_child(_stat_card("FIDUCIA DIRIGENZA",str(game.board_confidence)+"%","Obiettivo: "+game.season_objective,Color("#91B9FF")))
	content_box.add_child(row)
	var flow := HBoxContainer.new()
	flow.add_child(_stat_card("RICAVI SETTIMANALI",_money(game.weekly_income),"Sponsor, TV e botteghino",ACCENT))
	flow.add_child(_stat_card("COSTI SETTIMANALI",_money(game.weekly_expenses),"Stipendi e strutture",GOLD))
	flow.add_child(_stat_card("SALDO SOCIETÀ",_money(game.club_balance),"Cassa cumulativa",TEXT))
	content_box.add_child(flow)
	var panel := _panel("REPORT ECONOMICO",Vector2(720,300))
	var box: VBoxContainer = panel.get_child(0)
	box.add_child(_label("Valore stimato rosa     "+_money(_squad_value()),15,TEXT,true))
	box.add_child(_label("Stadio: "+str(game.club.get("stadium",""))+"  ·  Capienza "+str(game.stadium_capacity),12,MUTED))
	box.add_child(_label("Prezzo medio biglietto: "+_money(game.ticket_price),12,MUTED))
	var selectable_prices: Array = ["10","15","20","25","30","35","40","45","50","60","70","80","90","100"]
	if not selectable_prices.has(str(game.ticket_price)):
		selectable_prices.append(str(game.ticket_price))
	var price_options := _option(selectable_prices,str(game.ticket_price))
	box.add_child(_field_label("Modifica il prezzo del biglietto",price_options))
	price_options.item_selected.connect(func(index: int):
		var result: Dictionary = game.set_ticket_price(int(price_options.get_item_text(index)))
		SaveManager.save_game(game.save_dict())
		_show_toast(str(result.get("message","Prezzo aggiornato")))
		_show_tab("Finanze")
	)
	box.add_child(_label("Centro sportivo: livello "+str(game.facility_level)+"/5",12,MUTED))
	box.add_child(_label("Margine salariale: "+_money(maxi(0,game.wage_budget-game.wage_bill)),12,MUTED))
	box.add_child(_button("MIGLIORA IL CENTRO SPORTIVO",Callable(self,"_upgrade_facilities"),true))
	content_box.add_child(panel)

func _show_dressing_room() -> void:
	content_box.add_child(_section_title("SPOGLIATOIO","Equilibrio del gruppo, morale e leadership"))
	var room: Dictionary = game.dressing_room
	var summary := HBoxContainer.new()
	summary.add_child(_stat_card("UMORE",str(room.get("mood",65))+"/100","Clima generale",ACCENT))
	summary.add_child(_stat_card("CHIMICA",str(room.get("chemistry",58))+"/100","Fiducia tra compagni",GOLD))
	summary.add_child(_stat_card("COESIONE",str(room.get("cohesion",55))+"/100","Intesa tattica",Color("#91B9FF")))
	content_box.add_child(summary)
	var leadership_panel := _panel("CAPITANO E RUOLI DELLA ROSA",Vector2(760,190))
	var leadership_body: VBoxContainer = leadership_panel.get_child(0)
	var captain_row := HBoxContainer.new()
	var captain_option := OptionButton.new()
	captain_option.custom_minimum_size = Vector2(280,42)
	for player_index in range(game.squad.size()):
		var captain_player: Dictionary = game.squad[player_index]
		captain_option.add_item(str(captain_player.get("name","Calciatore"))+" · GEN "+str(captain_player.get("overall",0)))
		captain_option.set_item_metadata(player_index,str(captain_player.get("id","")))
		if str(captain_player.get("id","")) == str(room.get("captain_id","")): captain_option.select(player_index)
	captain_row.add_child(_field_label("CAPITANO",captain_option))
	captain_row.add_child(_button("NOMINA CAPITANO",func(): _appoint_captain(str(captain_option.get_item_metadata(captain_option.selected))),false))
	leadership_body.add_child(captain_row)
	var role_row := HBoxContainer.new()
	var role_player := OptionButton.new()
	role_player.custom_minimum_size = Vector2(260,42)
	for player_index in range(game.squad.size()):
		var role_player_data: Dictionary = game.squad[player_index]
		role_player.add_item(str(role_player_data.get("name","Calciatore"))+" · "+str(role_player_data.get("role","Rotazione")))
		role_player.set_item_metadata(player_index,str(role_player_data.get("id","")))
	var role_option := _option(["Fondamentale","Importante","Promessa","Rotazione","Sporadico"],"Importante")
	role_option.custom_minimum_size.x = 150
	role_row.add_child(_field_label("CALCIATORE",role_player))
	role_row.add_child(_field_label("RUOLO PROMESSO",role_option))
	role_row.add_child(_button("CONFERMA",func(): _set_selected_squad_role(str(role_player.get_item_metadata(role_player.selected)),role_option.get_item_text(role_option.selected)),true))
	leadership_body.add_child(role_row)
	content_box.add_child(leadership_panel)
	var morale_panel := _panel("ATTENZIONE ALLO SPOGLIATOIO · MORALE PIÙ BASSO",Vector2(760,190))
	var morale_body: VBoxContainer = morale_panel.get_child(0)
	var morale_players: Array = game.squad.duplicate()
	morale_players.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return int(a.get("morale",65)) < int(b.get("morale",65)))
	for player_index in range(mini(5,morale_players.size())):
		var unhappy: Dictionary = morale_players[player_index]
		var morale_color: Color = Color("#F18B8B") if int(unhappy.get("morale",65)) < 45 else GOLD if int(unhappy.get("morale",65)) < 60 else ACCENT
		morale_body.add_child(_label(str(unhappy.get("name","Calciatore"))+"  ·  "+str(unhappy.get("role","Rotazione"))+"  ·  MORALE "+str(unhappy.get("morale",65))+"/100",11,morale_color))
	content_box.add_child(morale_panel)
	var talk_panel := _panel("DISCORSO ALLA SQUADRA",Vector2(760,150))
	var talk_body: VBoxContainer = talk_panel.get_child(0)
	talk_body.add_child(_label("Scegli il tono del discorso: gli effetti sul morale dipendono anche dai risultati e dai ruoli.",11,MUTED))
	var talk_row := HBoxContainer.new()
	for tone in ["Motivazionale","Calmo","Esigente","Duro"]:
		talk_row.add_child(_button(tone,Callable(self,"_team_talk").bind(tone),tone == "Motivazionale"))
	talk_body.add_child(talk_row)
	content_box.add_child(talk_panel)
	var mood_panel := _panel("ULTIMO CLIMA DI SQUADRA",Vector2(760,110))
	mood_panel.get_child(0).add_child(_label(str(room.get("last_event","Nessun evento registrato.")),13,TEXT))
	content_box.add_child(mood_panel)
	var history_panel := _panel("DIARIO DELLO SPOGLIATOIO",Vector2(760,260))
	var history_box: VBoxContainer = history_panel.get_child(0)
	for event in room.get("events",[]):
		history_box.add_child(_label("SETTIMANA "+str(event.get("week",0))+"  ·  "+str(event.get("text","")),11,MUTED))
	if room.get("events",[]).is_empty(): history_box.add_child(_label("Gli eventi appariranno dopo le prime partite.",11,MUTED))
	content_box.add_child(history_panel)
	var scouting_panel := _panel("ULTIMO REPORT AVVERSARI",Vector2(760,180))
	var scouting_box: VBoxContainer = scouting_panel.get_child(0)
	for report in game.opponent_reports.slice(0,5):
		var tactics: Dictionary = report.get("tactics",{})
		scouting_box.add_child(_label("G"+str(report.get("week",0))+"  ·  "+str(report.get("club","Avversario"))+"  ·  "+str(tactics.get("formation",""))+" / "+str(tactics.get("mentality",""))+" / "+str(tactics.get("style","")),11,MUTED))
	if game.opponent_reports.is_empty(): scouting_box.add_child(_label("I report tattici compariranno dopo aver preparato le partite.",11,MUTED))
	content_box.add_child(scouting_panel)

func _appoint_captain(player_id: String) -> void:
	var result: Dictionary = game.appoint_captain(player_id)
	SaveManager.save_game(game.save_dict())
	_show_toast(str(result.get("message",result.get("status","Capitano aggiornato"))))
	_show_tab("Spogliatoio")

func _set_selected_squad_role(player_id: String,new_role: String) -> void:
	var result: Dictionary = game.set_player_squad_role(player_id,new_role)
	SaveManager.save_game(game.save_dict())
	_show_toast(str(result.get("message",result.get("status","Ruolo aggiornato"))))
	_show_tab("Spogliatoio")
func _team_talk(tone: String) -> void:
	var result: Dictionary = game.give_team_talk(tone)
	SaveManager.save_game(game.save_dict())
	_show_toast(str(result.get("status","Spogliatoio"))+" · "+str(result.get("message","")))
	_show_tab("Spogliatoio")
func _show_statistics() -> void:
	content_box.add_child(_section_title("STATISTICHE E RECORD","Rendimento della prima squadra e archivio delle ultime partite"))
	var club_row: Dictionary = {}
	for row in game.standings:
		if str(row.get("club_id","")) == str(game.club.get("id","")):
			club_row = row
			break
	var summary := HBoxContainer.new()
	summary.add_child(_stat_card("GOL FATTI",str(club_row.get("gf",0)),"Campionato",ACCENT))
	summary.add_child(_stat_card("GOL SUBITI",str(club_row.get("ga",0)),"Campionato",Color("#F18B8B")))
	summary.add_child(_stat_card("DIFFERENZA RETI",_signed(int(club_row.get("gd",0))),"Campionato",GOLD))
	summary.add_child(_stat_card("PUNTI",str(club_row.get("points",0)),"Classifica",TEXT))
	summary.add_child(_stat_card("PRESENZE",str(_total_squad_appearances()),"Prima squadra",Color("#91B9FF")))
	content_box.add_child(summary)
	content_box.add_child(_section_title("CLASSIFICHE INDIVIDUALI","Leader della rosa per gol, assist e rendimento medio"))
	var boards := GridContainer.new()
	boards.columns = 2
	boards.add_theme_constant_override("h_separation",12)
	boards.add_theme_constant_override("v_separation",12)
	boards.add_child(_player_leaderboard_panel("MARCATORI","goals","GOL"))
	boards.add_child(_player_leaderboard_panel("ASSIST-MEN","assists","ASSIST"))
	boards.add_child(_player_leaderboard_panel("MIGLIOR MEDIA VOTO","average_rating","MEDIA"))
	boards.add_child(_player_leaderboard_panel("PRESENZE","appearances","PG"))
	content_box.add_child(boards)
	var history_panel := _panel("ULTIMI RISULTATI",Vector2(760,300))
	var history_box: VBoxContainer = history_panel.get_child(0)
	if game.history.is_empty():
		history_box.add_child(_label("Non hai ancora disputato partite ufficiali. I risultati compariranno qui dopo il fischio finale.",11,MUTED))
	else:
		var first_index: int = maxi(0,game.history.size()-10)
		for index in range(game.history.size()-1,first_index-1,-1):
			var result: Dictionary = game.history[index]
			var score: String = str(result.get("home_goals",0))+" - "+str(result.get("away_goals",0))
			var line := HBoxContainer.new()
			line.add_child(_cell("G"+str(result.get("week",0)),48,true,GOLD))
			line.add_child(_cell(str(result.get("home","Casa")),230,true))
			line.add_child(_cell(score,80,true,ACCENT))
			line.add_child(_cell(str(result.get("away","Trasferta")),230,true))
			history_box.add_child(line)
	content_box.add_child(history_panel)

func _player_leaderboard_panel(title_text: String,statistic: String,value_label: String) -> PanelContainer:
	var panel := _panel(title_text,Vector2(360,290))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var body: VBoxContainer = panel.get_child(0)
	var players: Array = game.player_leaderboard(statistic,8,1)
	if players.is_empty():
		body.add_child(_label("Dati non ancora disponibili.",10,MUTED))
		return panel
	for index in range(players.size()):
		var player: Dictionary = players[index]
		var line := HBoxContainer.new()
		line.add_child(_cell(str(index+1),28,true,GOLD))
		var name_label := _cell(str(player.get("name","Calciatore")),190,true)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(name_label)
		var value: String = str(snappedf(float(player.get(statistic,0.0)),0.01)) if statistic == "average_rating" else str(player.get(statistic,0))
		line.add_child(_cell(value+" "+value_label,76,true,ACCENT))
		body.add_child(line)
	return panel

func _total_squad_appearances() -> int:
	var total: int = 0
	for player in game.squad:
		total += int(player.get("appearances",0))
	return total

func _show_inbox() -> void:
	content_box.add_child(_section_title("CENTRO NOTIFICHE","Comunicazioni della dirigenza e aggiornamenti"))
	for item in game.inbox:
		var panel := _panel(str(item.title),Vector2(760,118))
		var box: VBoxContainer = panel.get_child(0)
		box.add_child(_label(str(item.date),10,GOLD,true))
		var body := _label(str(item.body),13,MUTED)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(body)
		content_box.add_child(panel)

func _show_match_preview() -> void:
	var match_data: Dictionary = game.current_match
	var user_is_home: bool = bool(match_data.get("user_is_home",true))
	var rival_key: String = "away" if user_is_home else "home"
	var rival_team: Dictionary = match_data.get(rival_key,{})
	var rival_squad: Array = match_data.get(rival_key+"_squad",[])
	var rival_tactics: Dictionary = match_data.get("opponent_tactics",{})
	var hero := Control.new()
	hero.custom_minimum_size = Vector2(0,230)
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var art := TextureRect.new()
	if ResourceLoader.exists("res://user_assets/fd27_stadium_hero.svg"):
		art.texture = load("res://user_assets/fd27_stadium_hero.svg") as Texture2D
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(art)
	var shade := ColorRect.new()
	shade.color = Color(0.01,0.035,0.06,0.58)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left",28)
	margin.add_theme_constant_override("margin_right",28)
	margin.add_theme_constant_override("margin_top",18)
	margin.add_theme_constant_override("margin_bottom",18)
	hero.add_child(margin)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",24)
	margin.add_child(row)
	var home_column := VBoxContainer.new()
	home_column.alignment = BoxContainer.ALIGNMENT_CENTER
	home_column.add_child(_crest(match_data.get("home",{}),70))
	home_column.add_child(_label(str(match_data.get("home",{}).get("name","CASA")).to_upper(),13,TEXT,true))
	row.add_child(home_column)
	var centre := VBoxContainer.new()
	centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre.alignment = BoxContainer.ALIGNMENT_CENTER
	centre.add_child(_label("MATCHDAY  /  GIORNATA "+str(game.week),10,ACCENT,true))
	var vs := _label("VS",39,TEXT,true)
	vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	centre.add_child(vs)
	var venue_text := "IN CASA" if user_is_home else "IN TRASFERTA"
	var venue_label := _label(venue_text+"  ·  "+str(game.season),10,MUTED,true)
	venue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	centre.add_child(venue_label)
	row.add_child(centre)
	var away_column := VBoxContainer.new()
	away_column.alignment = BoxContainer.ALIGNMENT_CENTER
	away_column.add_child(_crest(match_data.get("away",{}),70))
	away_column.add_child(_label(str(match_data.get("away",{}).get("name","OSPITI")).to_upper(),13,TEXT,true))
	row.add_child(away_column)
	content_box.add_child(hero)
	var summary := HBoxContainer.new()
	summary.add_theme_constant_override("separation",10)
	summary.add_child(_stat_card("SQUAD RATING",str(_starting_xi_average()),"Il tuo undici",ACCENT))
	summary.add_child(_stat_card("FORMAZIONE",game.formation,"Modulo selezionato",GOLD))
	summary.add_child(_stat_card("AVVERSARIO",str(rival_tactics.get("formation","4-2-3-1")),"Modulo previsto",Color("#8FCBFF")))
	summary.add_child(_stat_card("MENTALITÀ CPU",str(rival_tactics.get("mentality","Equilibrata")),"Piano gara",TEXT))
	content_box.add_child(summary)
	var setup_row := HBoxContainer.new()
	setup_row.add_theme_constant_override("separation",14)
	var pitch_panel := _panel("TEAM SETUP  /  FORMAZIONE TITOLARE",Vector2(760,350))
	pitch_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pitch := FootballPitch.new()
	pitch.custom_minimum_size = Vector2(800,300)
	pitch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pitch.set_lineup(game._starting_players(),game.formation,str(game.club.get("short","CLUB")),Color.from_string(str(game.club.get("primary","#20A56B")),Color("#20A56B")))
	pitch.lineup_swapped.connect(func(player_ids: Array):
		game.starting_xi_ids = player_ids.duplicate()
		SaveManager.save_game(game.save_dict())
		_show_toast("Undici titolare aggiornato.")
	)
	pitch_panel.get_child(0).add_child(pitch)
	setup_row.add_child(pitch_panel)
	var rival_panel := _panel("SCOUTING REPORT  /  AVVERSARIO",Vector2(340,350))
	rival_panel.custom_minimum_size.x = 340
	var rival_box: VBoxContainer = rival_panel.get_child(0)
	rival_box.add_child(_label(str(rival_team.get("name","Avversario")).to_upper(),16,TEXT,true))
	rival_box.add_child(_label("MODULO  "+str(rival_tactics.get("formation","4-2-3-1")),12,ACCENT,true))
	rival_box.add_child(_label("MENTALITÀ  "+str(rival_tactics.get("mentality","Equilibrata")),11,GOLD,true))
	rival_box.add_child(_label("STILE  "+str(rival_tactics.get("style","Possesso")),11,TEXT))
	rival_box.add_child(_label("CHIMICA  "+str(rival_tactics.get("chemistry",50))+"%",10,MUTED))
	rival_box.add_child(HSeparator.new())
	rival_box.add_child(_label("ULTIMI 5 RISULTATI",9,MUTED,true))
	rival_box.add_child(_label("Analisi generata in base a forma, qualità della rosa e tattiche osservate.",10,MUTED))
	if not rival_squad.is_empty():
		rival_box.add_child(HSeparator.new())
		rival_box.add_child(_label("GIOCATORI CHIAVE",9,MUTED,true))
		var key_players: Array = rival_squad.duplicate()
		key_players.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return int(a.get("overall",0)) > int(b.get("overall",0)))
		for i in range(mini(3,key_players.size())):
			var key_player: Dictionary = key_players[i]
			rival_box.add_child(_label(str(key_player.get("position",""))+"  ·  "+str(key_player.get("name","Calciatore"))+"  ·  GEN "+str(key_player.get("overall",0)),10,TEXT))
	setup_row.add_child(rival_panel)
	content_box.add_child(setup_row)
	var action_row := HBoxContainer.new()
	action_row.add_child(_button("MODIFICA TATTICHE",Callable(self,"_go_tactics"),false))
	var kickoff := _button("CALCIO D'INIZIO  →",Callable(self,"_launch_kickoff"),true)
	kickoff.custom_minimum_size.y = 56
	action_row.add_child(kickoff)
	content_box.add_child(action_row)

func _launch_kickoff() -> void:
	var user_key: String = "home" if bool(game.current_match.get("user_is_home",true)) else "away"
	game.current_match[user_key+"_squad"] = game._starting_players()
	game.current_match[user_key+"_tactics"] = {
		"formation":game.formation,
		"mentality":game.mentality,
		"style":game.play_style,
		"chemistry":int(game.dressing_room.get("chemistry",58)),
		"cohesion":int(game.dressing_room.get("cohesion",55))
	}
	SaveManager.save_game(game.save_dict())
	_kickoff_confirmed = true
	_show_tab("Partita")

func _show_match() -> void:
	_match_score = null
	_match_clock_label = null
	_match_stats_label = null
	_match_log = null
	_match_action_box = null
	content_box.add_child(_section_title("MATCHDAY","Live match centre  /  Controlla la partita, leggi il campo, cambia il destino."))
	if game.current_match.is_empty():
		if not game.begin_match():
			var empty_panel := _panel("NESSUNA PARTITA IN PROGRAMMA",Vector2(600,150))
			empty_panel.get_child(0).add_child(_label("Non ci sono altre partite da giocare in questa giornata. Puoi simulare il resto del turno.",12,MUTED))
			empty_panel.get_child(0).add_child(_button("SIMULA IL RESTO DELLA GIORNATA  →",Callable(self,"_finish_week"),true))
			content_box.add_child(empty_panel)
			return
	var match_data: Dictionary = game.current_match
	if not bool(match_data.get("finished",false)) and not _kickoff_confirmed:
		_show_match_preview()
		return
	if bool(match_data.get("finished",false)):
		var finished := PanelContainer.new()
		finished.add_theme_stylebox_override("panel",_style(Color("#142337"),Color("#526C81"),16,24))
		var finished_box := VBoxContainer.new()
		finished_box.add_theme_constant_override("separation",12)
		finished.add_child(finished_box)
		finished_box.add_child(_label("FULL TIME  /  RISULTATO UFFICIALE",10,ACCENT,true))
		var result: Dictionary = game.last_result
		var result_row := HBoxContainer.new()
		result_row.alignment = BoxContainer.ALIGNMENT_CENTER
		result_row.add_theme_constant_override("separation",22)
		result_row.add_child(_crest(match_data.get("home",{}),72))
		var result_text := _label(str(result.get("home","CASA"))+"   "+str(result.get("home_goals",0))+"  —  "+str(result.get("away_goals",0))+"   "+str(result.get("away","OSPITI")),25,TEXT,true)
		result_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		result_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		result_row.add_child(result_text)
		result_row.add_child(_crest(match_data.get("away",{}),72))
		finished_box.add_child(result_row)
		finished_box.add_child(_label("La partita è stata registrata nella classifica ufficiale. La cronaca completa è salvata nella carriera.",11,MUTED))
		content_box.add_child(finished)
		var stats_panel := _panel("MATCH STATISTICS",Vector2(760,125))
		var final_stats := _label(_match_statistics_text(match_data),11,MUTED)
		final_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stats_panel.get_child(0).add_child(final_stats)
		content_box.add_child(stats_panel)
		var event_panel := _panel("MATCH TIMELINE  /  EVENTI E SVOLTE TATTICHE",Vector2(760,260))
		var event_log := RichTextLabel.new()
		event_log.custom_minimum_size.y = 205
		event_log.bbcode_enabled = true
		event_log.scroll_active = true
		event_log.add_theme_color_override("default_color",MUTED)
		var saved_events: Array = match_data.get("events",[])
		if saved_events.is_empty():
			event_log.append_text("[color=#91A0B1]Nessun evento dettagliato registrato per questa partita.[/color]")
		else:
			var first_event: int = maxi(0,saved_events.size()-32)
			for event_index in range(first_event,saved_events.size()):
				var saved_event: Dictionary = saved_events[event_index]
				var event_type: String = str(saved_event.get("type",""))
				var event_colour: String = "#91B9FF" if event_type == "ai_tactical_adaptation" else "#D8B66B" if event_type == "goal" else "#A9BBCD"
				event_log.append_text("[color="+event_colour+"]%02d'[/color]  %s\n" % [int(saved_event.get("minute",0)),str(saved_event.get("text",""))])
		event_panel.get_child(0).add_child(event_log)
		content_box.add_child(event_panel)
		content_box.add_child(_button("CONCLUDI LA GIORNATA  →",Callable(self,"_finish_week"),true))
		return
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel",_style(Color("#101D2D"),Color("#354C61"),14,16))
	var clubs_row := HBoxContainer.new()
	clubs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	clubs_row.add_theme_constant_override("separation",18)
	header.add_child(clubs_row)
	var home_column := VBoxContainer.new()
	home_column.alignment = BoxContainer.ALIGNMENT_CENTER
	home_column.add_child(_crest(match_data.get("home",{}),72))
	var home_name := _label(str(match_data.get("home",{}).get("name","CASA")).to_upper(),11,TEXT,true)
	home_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_column.add_child(home_name)
	clubs_row.add_child(home_column)
	var score_column := VBoxContainer.new()
	score_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_column.alignment = BoxContainer.ALIGNMENT_CENTER
	score_column.add_child(_label("LEAGUE MATCH  ·  GIORNATA "+str(game.week),9,ACCENT,true))
	_match_score = _label(str(match_data.get("home_goals",0))+"   —   "+str(match_data.get("away_goals",0)),38,TEXT,true)
	_match_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_column.add_child(_match_score)
	_match_clock_label = _label("MIN "+str(match_data.get("minute",0))+"   ·   POSSESSO "+str(match_data.get("home_possession",50))+"% — "+str(100-int(match_data.get("home_possession",50)))+"%",10,MUTED)
	_match_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_column.add_child(_match_clock_label)
	clubs_row.add_child(score_column)
	var away_column := VBoxContainer.new()
	away_column.alignment = BoxContainer.ALIGNMENT_CENTER
	away_column.add_child(_crest(match_data.get("away",{}),72))
	var away_name := _label(str(match_data.get("away",{}).get("name","OSPITI")).to_upper(),11,TEXT,true)
	away_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	away_column.add_child(away_name)
	clubs_row.add_child(away_column)
	content_box.add_child(header)
	var stats_panel := _panel("LIVE MATCH DATA",Vector2(760,92))
	_match_stats_label = _label(_match_statistics_text(match_data),10,MUTED)
	_match_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_match_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_panel.get_child(0).add_child(_match_stats_label)
	content_box.add_child(stats_panel)
	var viewport_panel := _panel("LIVE BROADCAST  /  3D MATCH ENGINE",Vector2(1100,570))
	viewport_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var viewport_holder := SubViewportContainer.new()
	viewport_holder.custom_minimum_size = Vector2(1120,520)
	viewport_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	viewport_holder.stretch = true
	var match_viewport := SubViewport.new()
	match_viewport.size = Vector2i(1280,720)
	match_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	match_viewport.handle_input_locally = true
	viewport_holder.add_child(match_viewport)
	var match_world := Node3D.new()
	match_world.set_script(load("res://scripts/match/match_world_3d.gd"))
	match_world.set("match_data",match_data)
	match_world.set("user_club_id",str(game.club.get("id","")))
	match_world.connect("goal_scored",Callable(self,"_on_3d_goal"))
	match_world.connect("tactics_adapted",Callable(self,"_on_3d_tactics_adapted"))
	match_world.connect("match_completed",Callable(self,"_on_3d_match_completed"))
	match_viewport.add_child(match_world)
	viewport_panel.get_child(0).add_child(viewport_holder)
	content_box.add_child(viewport_panel)
	content_box.add_child(_build_live_manager_panel(match_data))
	var controls_panel := _panel("MATCH SIMULATION",Vector2(760,88))
	var controls_row := HBoxContainer.new()
	controls_row.add_child(_button("SIMULA 1 MINUTO",Callable(self,"_advance_match"),true))
	controls_row.add_child(_button("SIMULA 5 MINUTI",Callable(self,"_advance_five"),false))
	controls_row.add_child(_button("SIMULA FINO AL 90'",Callable(self,"_simulate_match"),false))
	controls_panel.get_child(0).add_child(controls_row)
	content_box.add_child(controls_panel)
	content_box.add_child(_label("CONTROLLI 3D  ·  WASD/FRECCE MOVIMENTO  ·  SHIFT SCATTO  ·  SPAZIO TIRO  ·  E PASSAGGIO  ·  TAB CAMBIA GIOCATORE  ·  R RESET",9,ACCENT,true))
	var commentary_panel := _panel("COMMENTARY  /  CRONACA LIVE",Vector2(760,200))
	_match_log = RichTextLabel.new()
	_match_log.custom_minimum_size.y = 160
	_match_log.bbcode_enabled = true
	_match_log.add_theme_color_override("default_color",MUTED)
	_match_log.add_theme_stylebox_override("normal",_style(Color("#0B1420"),Color("#2D4257"),8,12))
	for event in match_data.get("events",[]):
		_match_log.append_text("[color=#A6D96B]%02d'[/color]  %s\n" % [int(event.get("minute",0)),str(event.get("text",""))])
	commentary_panel.get_child(0).add_child(_match_log)
	content_box.add_child(commentary_panel)

func _build_live_manager_panel(match_data: Dictionary) -> Control:
	var panel := _panel("GESTIONE DALLA PANCHINA",Vector2(760,230))
	var body: VBoxContainer = panel.get_child(0)
	var team_key: String = "home" if bool(match_data.get("user_is_home",true)) else "away"
	var active_players: Array = match_data.get(team_key+"_squad",[])
	var bench_players: Array = match_data.get(team_key+"_bench",[])
	var used: int = int(match_data.get("substitutions_used",0))
	var windows: Array = match_data.get("substitution_windows_used",[])
	body.add_child(_label("CAMBI UTILIZZATI  "+str(used)+" / 5    ·    FINESTRE UTILIZZATE  "+str(windows.size())+" / 3    ·    MINUTO "+str(match_data.get("minute",0)),10,GOLD,true))
	var substitution_row := HBoxContainer.new()
	substitution_row.add_theme_constant_override("separation",10)
	var outgoing := OptionButton.new()
	outgoing.custom_minimum_size = Vector2(250,42)
	for player in active_players:
		outgoing.add_item(str(player.get("position",""))+" · "+str(player.get("name","Calciatore"))+"  ("+str(player.get("overall",0))+")")
		outgoing.set_item_metadata(outgoing.item_count-1,str(player.get("id","")))
	if outgoing.item_count > 0:
		outgoing.select(0)
	var incoming := OptionButton.new()
	incoming.custom_minimum_size = Vector2(250,42)
	for player in bench_players:
		incoming.add_item(str(player.get("position",""))+" · "+str(player.get("name","Calciatore"))+"  ("+str(player.get("overall",0))+")")
		incoming.set_item_metadata(incoming.item_count-1,str(player.get("id","")))
	if incoming.item_count > 0:
		incoming.select(0)
	else:
		incoming.add_item("Nessuna riserva disponibile")
	incoming.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	substitution_row.add_child(_field_label("ESCE",outgoing))
	substitution_row.add_child(_field_label("ENTRA",incoming))
	var substitute_button := _button("EFFETTUA CAMBIO",func():
		if outgoing.item_count > 0 and incoming.item_count > 0 and outgoing.selected >= 0 and incoming.selected >= 0:
			_make_live_substitution(str(outgoing.get_item_metadata(outgoing.selected)),str(incoming.get_item_metadata(incoming.selected)))
	,true)
	substitute_button.disabled = bench_players.is_empty() or used >= 5 or active_players.is_empty()
	substitution_row.add_child(substitute_button)
	body.add_child(substitution_row)
	var tactical_row := HBoxContainer.new()
	tactical_row.add_theme_constant_override("separation",10)
	var tactics: Dictionary = match_data.get(team_key+"_tactics",{})
	var formation := _option(["4-3-3","4-2-3-1","3-5-2","3-4-3","4-4-2","4-1-4-1"],str(tactics.get("formation",game.formation)))
	var mentality := _option(["Difensiva","Equilibrata","Offensiva"],str(tactics.get("mentality",game.mentality)))
	var style := _option(["Possesso","Pressing alto","Contropiede","Ampiezza","Transizioni rapide"],str(tactics.get("style",game.play_style)))
	formation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mentality.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	style.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tactical_row.add_child(_field_label("MODULO",formation))
	tactical_row.add_child(_field_label("MENTALITÀ",mentality))
	tactical_row.add_child(_field_label("STILE",style))
	tactical_row.add_child(_button("APPLICA",func():
		_apply_live_match_tactics(formation.get_item_text(formation.selected),mentality.get_item_text(mentality.selected),style.get_item_text(style.selected))
	,true))
	body.add_child(tactical_row)
	body.add_child(_label("I cambi incidono sulla formazione attiva e sulle valutazioni; le istruzioni modificano subito il rendimento simulato della squadra.",10,MUTED))
	return panel

func _make_live_substitution(outgoing_id: String,incoming_id: String) -> void:
	var result: Dictionary = game.make_match_substitution(outgoing_id,incoming_id)
	if str(result.get("status","")) != "Cambio effettuato":
		_show_toast(str(result.get("message",result.get("status","Cambio non riuscito"))))
		return
	SaveManager.save_game(game.save_dict())
	_show_toast(str(result.get("message","Cambio effettuato")))
	_show_tab("Partita")

func _apply_live_match_tactics(new_formation: String,new_mentality: String,new_style: String) -> void:
	var result: Dictionary = game.apply_match_tactics(new_formation,new_mentality,new_style)
	if str(result.get("status","")) != "Tattiche aggiornate":
		_show_toast(str(result.get("message",result.get("status","Modifica non riuscita"))))
		return
	SaveManager.save_game(game.save_dict())
	_show_toast(str(result.get("message","Tattiche aggiornate")))
	_show_tab("Partita")

func _upgrade_facilities() -> void:
	var result: Dictionary = game.upgrade_facilities()
	SaveManager.save_game(game.save_dict())
	_show_toast(str(result.get("message",result.get("status",""))))
	_show_tab("Finanze")

func _sign_youth(player_id: String) -> void:
	var result: Dictionary = game.sign_youth(player_id)
	SaveManager.save_game(game.save_dict())
	_show_toast(str(result.get("message",result.get("status",""))))
	_show_tab("Giovanili")

func _renew_player(player_id: String,new_wage: int,years: int) -> void:
	var result: Dictionary = game.renew_contract(player_id,new_wage,years)
	SaveManager.save_game(game.save_dict())
	_show_toast(str(result.get("message",result.get("status",""))))
	_show_tab("Rosa")

func _on_3d_goal(team_id: String,home_score: int,away_score: int,minute: int) -> void:
	if game.current_match.is_empty():
		return
	if _match_score != null:
		_match_score.text = str(game.current_match.home.name)+"   "+str(home_score)+" - "+str(away_score)+"   "+str(game.current_match.away.name)
	var is_home_goal: bool = team_id == str(game.current_match.get("home",{}).get("id",""))
	var scoring_club: Dictionary = game.current_match.get("home",{}) if is_home_goal else game.current_match.get("away",{})
	var team_name: String = str(scoring_club.get("name","Squadra"))
	var goal_text: String = "GOAL! "+team_name+" segna. "+str(home_score)+" - "+str(away_score)
	var goal_events: Array = game.current_match.get("events",[])
	goal_events.append({"minute":minute,"type":"goal","team":"home" if is_home_goal else "away","text":goal_text})
	game.current_match["events"] = goal_events
	if _match_log != null:
		_match_log.append_text("[color=#F0C36A]%02d'  GOAL  ·  %s  %d - %d[/color]\n" % [minute,team_name,home_score,away_score])

func _on_3d_tactics_adapted(team_key: String,minute: int,message: String) -> void:
	if game.current_match.is_empty():
		return
	var tactical_events: Array = game.current_match.get("events",[])
	tactical_events.append({"minute":minute,"type":"ai_tactical_adaptation","team":team_key,"text":message})
	game.current_match["events"] = tactical_events
	if _match_log != null:
		_match_log.append_text("[color=#91B9FF]%02d'  ANALISI TATTICA  ·  %s[/color]\n" % [minute,message])

func _on_3d_match_completed(home_score: int,away_score: int) -> void:
	if game.finish_direct_match(home_score,away_score):
		_save_career()
		_show_tab("Partita")

func _advance_match() -> void:
	var event: Dictionary = game.advance_match_minute()
	if not event.is_empty() and _match_log != null:
		_match_log.append_text("[color=#66E3A4]%02d'[/color]  %s\n" % [int(event.minute),str(event.text)])
	_refresh_match_header()
	if bool(game.current_match.get("finished",false)):
		_show_tab("Partita")

func _advance_five() -> void:
	for i in range(5):
		if bool(game.current_match.get("finished",false)):
			break
		_advance_match()
	if not bool(game.current_match.get("finished",false)):
		_show_tab("Partita")

func _simulate_match() -> void:
	while not bool(game.current_match.get("finished",false)):
		var event: Dictionary = game.advance_match_minute()
		if not event.is_empty() and _match_log != null:
			_match_log.append_text("[color=#66E3A4]%02d'[/color]  %s\n" % [int(event.minute),str(event.text)])
	_show_tab("Partita")

func _refresh_match_header() -> void:
	if game.current_match.is_empty():
		return
	var m: Dictionary = game.current_match
	if _match_score != null:
		_match_score.text = str(m.home.name)+"   "+str(m.home_goals)+"  -  "+str(m.away_goals)+"   "+str(m.away.name)
	if _match_clock_label != null:
		_match_clock_label.text = "MINUTO "+str(m.get("minute",0))+"  ·  POSSESSO "+str(m.get("home_possession",50))+"% - "+str(100-int(m.get("home_possession",50)))+"%"
	if _match_pitch != null:
		_match_pitch.set_match_data(m)
	if _match_stats_label != null:
		_match_stats_label.text = _match_statistics_text(m)


func _match_statistics_text(match_data: Dictionary) -> String:
	var home_possession: int = int(match_data.get("home_possession",50))
	var away_possession: int = 100-home_possession
	var home_name: String = str(match_data.get("home",{}).get("short",match_data.get("home",{}).get("name","CASA")))
	var away_name: String = str(match_data.get("away",{}).get("short",match_data.get("away",{}).get("name","OSPITI")))
	return "POSSESSO  %d%% — %d%%\nTIRI  %d — %d    IN PORTA  %d — %d    PARATE  %d — %d\nCORNER  %d — %d    FALLI  %d — %d    GIALLE  %d — %d    ROSSE  %d — %d" % [
		home_possession,away_possession,
		int(match_data.get("home_shots",0)),int(match_data.get("away_shots",0)),
		int(match_data.get("home_shots_on_target",0)),int(match_data.get("away_shots_on_target",0)),
		int(match_data.get("home_saves",0)),int(match_data.get("away_saves",0)),
		int(match_data.get("home_corners",0)),int(match_data.get("away_corners",0)),
		int(match_data.get("home_fouls",0)),int(match_data.get("away_fouls",0)),
		int(match_data.get("home_yellows",0)),int(match_data.get("away_yellows",0)),
		int(match_data.get("home_reds",0)),int(match_data.get("away_reds",0))
	]

func _finish_week() -> void:
	game.simulate_entire_week()
	game.current_match.clear()
	_kickoff_confirmed = false
	game.train_week()
	_save_career()
	_build_shell()
	_show_tab("Home")

func _make_offer(player_id: String,offer: int,wage: int) -> void:
	var result: Dictionary = game.make_transfer_offer(player_id,offer,wage)
	_show_toast(str(result.get("message",result.get("status","Nessuna risposta"))))
	_build_shell()
	_show_tab("Mercato")

func _save_career() -> void:
	var ok: bool = SaveManager.save_game(game.save_dict())
	_show_toast("Carriera salvata" if ok else "Errore durante il salvataggio")

func _show_toast(message: String) -> void:
	var dialog := AcceptDialog.new()
	dialog.dialog_text = message
	add_child(dialog)
	dialog.popup_centered()

func _nav_button(label: String) -> Button:
	var active: bool = label == current_tab
	var button := Button.new()
	button.set_meta("tab_name",label)
	button.text = label.to_upper()
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(78,40)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size",9)
	button.add_theme_color_override("font_color",ACCENT if active else Color("#A7B5C4"))
	button.add_theme_color_override("font_hover_color",TEXT)
	button.add_theme_stylebox_override("normal",_style(Color("#1A2B3B") if active else Color("#101B29"),ACCENT if active else Color("#101B29"),7,8))
	button.add_theme_stylebox_override("hover",_style(Color("#22394B"),Color("#52677A"),7,8))
	button.add_theme_stylebox_override("pressed",_style(Color("#243A4A"),ACCENT,7,8))
	button.pressed.connect(func(): _show_tab(label))
	return button

func _top_stat(caption: String,value: String,colour: Color) -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 112
	box.add_theme_constant_override("separation",2)
	box.add_child(_label(caption,8,MUTED,true))
	box.add_child(_label(value,13,colour,true))
	return box

func _stat_card(caption: String,value: String,detail: String,colour: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(160,94)
	panel.add_theme_stylebox_override("panel",_style(Color("#121E2D"),Color("#2A3C50"),10,14))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",3)
	var label := _label(caption.to_upper(),9,MUTED,true)
	box.add_child(label)
	box.add_child(_label(value,22,colour,true))
	box.add_child(_label(detail,9,MUTED))
	panel.add_child(box)
	return panel

func _player_card(player: Dictionary) -> PanelContainer:
	var player_id: String = str(player.get("id",""))
	var overall: int = int(player.get("overall",0))
	var tier_colour := Color("#A9B6C5")
	if overall >= 85:
		tier_colour = Color("#D8B66B")
	elif overall >= 78:
		tier_colour = Color("#A8D9E8")
	elif overall >= 70:
		tier_colour = Color("#C7D2DB")
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(210,330)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel",_style(Color("#101D2D"),tier_colour,13,10))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",5)
	card.add_child(body)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(_label(str(overall),31,tier_colour,true))
	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_spacer)
	var position_badge := PanelContainer.new()
	position_badge.add_theme_stylebox_override("panel",_style(Color("#26394A"),Color("#42586B"),6,6))
	position_badge.add_child(_label(str(player.get("position","")),11,TEXT,true))
	top.add_child(position_badge)
	body.add_child(top)
	var portrait := PlayerPortrait.new()
	portrait.setup(player,game.club,Vector2(210,145))
	portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(portrait)
	var name_label := _label(str(player.get("name","Calciatore")).to_upper(),14,TEXT,true)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(name_label)
	var club_meta := _label("#"+str(player.get("number",0))+"  ·  "+str(player.get("age",0))+" ANNI  ·  POT "+str(player.get("potential",0)),9,MUTED)
	club_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(club_meta)
	var attr: Dictionary = player.get("attributes",{})
	var stat_line := HBoxContainer.new()
	stat_line.alignment = BoxContainer.ALIGNMENT_CENTER
	stat_line.add_theme_constant_override("separation",9)
	for spec in [["VEL","pace"],["TIR","shooting"],["PAS","passing"],["DIF","defending"]]:
		var value_box := VBoxContainer.new()
		value_box.add_theme_constant_override("separation",0)
		var value := int(attr.get(str(spec[1]),0))
		var value_label := _label(str(value),12,ACCENT if value >= 75 else TEXT,true)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var caption := _label(str(spec[0]),8,MUTED,true)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value_box.add_child(value_label)
		value_box.add_child(caption)
		stat_line.add_child(value_box)
	body.add_child(stat_line)
	var availability := "FIT "+str(player.get("fitness",0))+"%  ·  MOR "+str(player.get("morale",0))
	var availability_colour := ACCENT
	if int(player.get("injury_weeks",0)) > 0:
		availability = "INFORTUNATO  ·  "+str(player.get("injury_weeks",0))+" SETT."
		availability_colour = Color("#F18B8B")
	elif int(player.get("suspension_weeks",0)) > 0:
		availability = "SQUALIFICATO"
		availability_colour = GOLD
	var availability_label := _label(availability,8,availability_colour,true)
	availability_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(availability_label)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",5)
	actions.add_child(_button("SCHEDA",func(): _show_player_profile(player),false))
	if int(player.get("injury_weeks",0)) > 0 or int(player.get("suspension_weeks",0)) > 0:
		var unavailable := _button("STOP",func(): _show_toast("Giocatore non disponibile."),false)
		unavailable.disabled = true
		actions.add_child(unavailable)
	elif game.is_starter(player_id):
		actions.add_child(_button("TITOLARE",func(): _show_toast("Già presente nell'undici."),true))
	else:
		actions.add_child(_button("SCHIERA",func(): _promote_player(player_id),true))
	body.add_child(actions)
	card.set_meta("player_id",player_id)
	return card

func _show_player_profile(player: Dictionary) -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "PLAYER PROFILE  /  "+str(player.get("name","Calciatore")).to_upper()
	dialog.dialog_text = ""
	dialog.min_size = Vector2i(610,720)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",9)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",16)
	var portrait := PlayerPortrait.new()
	portrait.setup(player,game.club,Vector2(142,178))
	header.add_child(portrait)
	var identity := VBoxContainer.new()
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_child(_label(str(player.get("name","Calciatore")).to_upper(),24,TEXT,true))
	identity.add_child(_label(str(player.get("position",""))+"  ·  "+str(player.get("age",0))+" ANNI  ·  "+str(player.get("country","")),11,MUTED))
	identity.add_child(_label("GEN  "+str(player.get("overall",0))+"     POT  "+str(player.get("potential",0)),19,GOLD,true))
	identity.add_child(_label("VALORE  "+_money(int(player.get("value",0))),12,ACCENT,true))
	identity.add_child(_label("RUOLO  "+str(player.get("role","Rotazione"))+"  ·  "+str(player.get("personality","Professionista")),10,MUTED))
	header.add_child(identity)
	content.add_child(header)
	content.add_child(HSeparator.new())
	var attributes: Dictionary = player.get("attributes",{})
	var categories := [["PACE","pace"],["SHOOTING","shooting"],["PASSING","passing"],["DRIBBLING","dribbling"],["DEFENDING","defending"],["PHYSICAL","physical"],["KEEPING","keeping"]]
	for category in categories:
		var line := HBoxContainer.new()
		line.add_child(_label(str(category[0]),10,TEXT,true))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(spacer)
		var bar := ProgressBar.new()
		bar.min_value = 0
		bar.max_value = 99
		bar.value = int(attributes.get(str(category[1]),0))
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(240,12)
		bar.add_theme_stylebox_override("background",_style(Color("#1A2635"),Color("#26384B"),5,0))
		bar.add_theme_stylebox_override("fill",_style(ACCENT,ACCENT,5,0))
		line.add_child(bar)
		line.add_child(_label(str(int(bar.value)),12,GOLD,true))
		content.add_child(line)
	content.add_child(HSeparator.new())
	content.add_child(_label("FITNESS  "+str(player.get("fitness",0))+"%    FORMA  "+str(player.get("sharpness",0))+"%    MORALE  "+str(player.get("morale",0)),11,ACCENT,true))
	content.add_child(_label("CONTRATTO  "+str(player.get("contract_years",0))+" ANNI    INGAGGIO  "+_money(int(player.get("wage",0)))+"/SETT.",10,MUTED))
	content.add_child(_label("PRESENZE  "+str(player.get("appearances",0))+"    GOL  "+str(player.get("goals",0))+"    ASSIST  "+str(player.get("assists",0)),11,TEXT,true))
	var renewal_controls := HBoxContainer.new()
	var wage_offer := SpinBox.new()
	wage_offer.min_value = int(float(player.get("wage",0))*1.03)
	wage_offer.max_value = maxi(wage_offer.min_value,int(float(player.get("wage",0))*1.5))
	wage_offer.step = 500
	wage_offer.value = int(float(player.get("wage",0))*1.1)
	wage_offer.custom_minimum_size.x = 160
	renewal_controls.add_child(wage_offer)
	var contract_years := _option(["1","2","3","4","5"],"3")
	contract_years.custom_minimum_size.x = 100
	renewal_controls.add_child(contract_years)
	renewal_controls.add_child(_button("RINNOVA CONTRATTO",func(): _renew_player(str(player.get("id","")),int(wage_offer.value),int(contract_years.get_item_text(contract_years.selected))),true))
	content.add_child(_field_label("PROPOSTA RINNOVO  /  €/SETTIMANA · ANNI",renewal_controls))
	dialog.add_child(content)
	add_child(dialog)
	dialog.popup_centered()

func _crest(club_data: Dictionary,diameter: int) -> Control:
	var crest := ClubCrest.new()
	crest.setup(club_data,diameter)
	return crest

func _panel(title: String,min_size: Vector2 = Vector2(300,120)) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = min_size
	panel.add_theme_stylebox_override("panel",_style(Color("#111C2A"),Color("#2B4054"),12,16))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",9)
	box.add_child(_label(title.to_upper(),11,ACCENT,true))
	panel.add_child(box)
	return panel

func _section_title(title: String,subtitle: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",2)
	box.add_child(_label(title.to_upper(),24,TEXT,true))
	box.add_child(_label(subtitle,11,MUTED))
	return box

func _field_label(caption: String,field: Control) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",4)
	box.add_child(_label(caption.to_upper(),9,MUTED,true))
	box.add_child(field)
	return box

func _option(options: Array,selected: String) -> OptionButton:
	var control := OptionButton.new()
	control.custom_minimum_size.y = 42
	control.add_theme_font_size_override("font_size",11)
	control.add_theme_color_override("font_color",TEXT)
	control.add_theme_stylebox_override("normal",_style(Color("#18283A"),Color("#3A5167"),7,9))
	control.add_theme_stylebox_override("hover",_style(Color("#21364B"),ACCENT,7,9))
	for option in options:
		control.add_item(str(option))
	for i in range(control.item_count):
		if control.get_item_text(i) == selected:
			control.select(i)
	return control

func _button(caption: String,callback: Callable,primary: bool) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(142,46)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size",10)
	button.add_theme_color_override("font_color",Color("#111A20") if primary else TEXT)
	button.add_theme_color_override("font_hover_color",Color("#111A20") if primary else ACCENT)
	button.add_theme_stylebox_override("normal",_style(ACCENT if primary else Color("#1A2B3D"),ACCENT if primary else Color("#3A5067"),8,11))
	button.add_theme_stylebox_override("hover",_style(Color("#D2FF8C") if primary else Color("#263D52"),Color("#D2FF8C") if primary else ACCENT,8,11))
	button.add_theme_stylebox_override("pressed",_style(Color("#93C84E") if primary else Color("#0D1824"),ACCENT,8,11))
	button.pressed.connect(callback)
	return button

func _label(text_value: String,size_value: int,colour: Color,bold: bool = false) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size",size_value)
	label.add_theme_color_override("font_color",colour)
	label.add_theme_color_override("font_shadow_color",Color(0,0,0,0.26))
	label.add_theme_constant_override("shadow_offset_x",1)
	label.add_theme_constant_override("shadow_offset_y",1)
	if bold:
		label.add_theme_color_override("font_outline_color",Color(0,0,0,0.25))
		label.add_theme_constant_override("outline_size",1)
	return label

func _cell(value: String,width: int,bold: bool = false,colour: Color = TEXT) -> Label:
	var label := _label(value,11,colour,bold)
	label.custom_minimum_size.x = width
	label.clip_text = true
	return label

func _add_table_header(parent: VBoxContainer,columns: Array) -> void:
	var row := HBoxContainer.new()
	for i in range(columns.size()):
		var width: int = 210 if i == 1 else 46
		row.add_child(_cell(str(columns[i]),width,true,MUTED))
	parent.add_child(row)
	parent.add_child(HSeparator.new())

func _style(background: Color,border: Color,radius: int,padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	style.shadow_color = Color(0,0,0,0.18)
	style.shadow_size = 5
	style.shadow_offset = Vector2(0,2)
	return style

func _spacer(height: int) -> Control:
	var control := Control.new()
	control.custom_minimum_size.y = height
	return control

func _squad_value() -> int:
	var total: int = 0
	for player in game.squad:
		total += int(player.value)
	return total

func _squad_average() -> int:
	if game.squad.is_empty():
		return 0
	var total: int = 0
	for player in game.squad:
		total += int(player.overall)
	return int(round(float(total)/float(game.squad.size())))

func _league_target() -> String:
	var average: int = int(game.club.get("rating",70))
	return game.season_objective



func _starting_xi_average() -> int:
	var starters: Array = game._starting_players()
	if starters.is_empty():
		return 0
	var total := 0
	for player in starters:
		total += int(player.get("overall",0))
	return int(round(float(total)/float(starters.size())))

func _played_fixtures() -> int:
	var count: int = 0
	for fixture in game.fixtures:
		if bool(fixture.played):
			count += 1
	return count

func _signed(value: int) -> String:
	return ("+" if value > 0 else "")+str(value)

func _money(value: int) -> String:
	if value >= 1000000:
		return "€ "+str(snappedf(float(value)/1000000.0,0.1))+"M"
	if value >= 1000:
		return "€ "+str(snappedf(float(value)/1000.0,0.1))+"K"
	return "€ "+str(value)

func _clear_root() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

func _promote_player(player_id: String) -> void:
	var response: String = game.set_starting_xi(player_id)
	_show_toast(response)
	_show_tab("Rosa")

func _go_squad() -> void:
	_show_tab("Rosa")

func _go_market() -> void:
	_show_tab("Mercato")

func _go_tactics() -> void:
	_show_tab("Tattiche")

func _go_training() -> void:
	_show_tab("Allenamento")

func _open_match() -> void:
	_show_tab("Partita")
