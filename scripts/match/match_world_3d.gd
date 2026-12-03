extends Node3D

signal goal_scored(team_id: String, home_score: int, away_score: int, minute: int)
signal tactics_adapted(team_key: String, minute: int, message: String)
signal match_completed(home_score: int, away_score: int)

var match_data: Dictionary = {}
var players: Array = []
var controlled_index: int = 9
var ball_node: Node3D
var ball_velocity: Vector3 = Vector3.ZERO
var ball_holder_index: int = -1
var ai_decision_cooldown: float = 0.0
var ai_tactical_checkpoints: Array[int] = []
var camera_node: Camera3D
var home_score: int = 0
var away_score: int = 0
var match_clock: float = 0.0
var match_finished: bool = false
var user_club_id: String = ""
var hud_score: Label
var hud_hint: Label
var goal_banner: Label
var goal_banner_timer: float = 0.0
var intro_banner: Label
var fulltime_timer: float = 0.0
var pending_match_completion: bool = false
var _rng := RandomNumberGenerator.new()
var cinematic_timer: float = 0.0
var cinematic_side: float = 0.0
var celebration_timer: float = 0.0
var celebration_team: String = ""
var camera_base_fov: float = 49.0
var intro_timer: float = 3.6
var controls_hint: String = "WASD MOVIMENTO  ·  SHIFT SCATTO  ·  SPAZIO TIRO  ·  E PASSAGGIO  ·  TAB CAMBIA GIOCATORE  ·  R RESET"

const PITCH_LENGTH := 105.0
const PITCH_WIDTH := 68.0

func _ready() -> void:
	_rng.randomize()
	match_clock = float(match_data.get("minute",0))
	home_score = int(match_data.get("home_goals",0))
	away_score = int(match_data.get("away_goals",0))
	_build_environment()
	_build_pitch()
	_build_stadium()
	_build_goals()
	_spawn_players()
	_spawn_ball()
	_build_camera()
	_build_stadium_hud()
	if hud_hint != null:
		hud_hint.text = "PRESENTAZIONE UFFICIALE  ·  LE SQUADRE ENTRANO IN CAMPO"

func _process(delta: float) -> void:
	if match_finished:
		if fulltime_timer > 0.0:
			fulltime_timer = maxf(0.0,fulltime_timer-delta)
			if goal_banner != null:
				goal_banner.modulate.a = minf(1.0,fulltime_timer/0.4) if fulltime_timer < 0.4 else 1.0
		if fulltime_timer <= 0.0 and pending_match_completion:
			pending_match_completion = false
			match_completed.emit(home_score,away_score)
		return
	if intro_timer > 0.0:
		intro_timer = maxf(0.0,intro_timer-delta)
		if camera_node != null:
			var intro_progress: float = 1.0-intro_timer/3.6
			camera_node.position.x = sin(intro_progress*PI)*12.0
			camera_node.position.y = lerpf(78.0,58.0,intro_progress)
			camera_node.position.z = lerpf(100.0,77.0,intro_progress)
			camera_node.look_at(Vector3(0,0,0),Vector3.UP)
			camera_node.fov = lerpf(64.0,49.0,intro_progress)
		if intro_banner != null:
			intro_banner.modulate.a = clampf(minf((3.6-intro_timer)*1.5,intro_timer*1.5),0.0,1.0)
		if intro_timer <= 0.0 and hud_hint != null:
			hud_hint.text = controls_hint
		return
	match_clock += delta
	_adapt_3d_opponents()
	if goal_banner_timer > 0.0 and goal_banner != null:
		goal_banner_timer = maxf(0.0,goal_banner_timer-delta)
		goal_banner.modulate.a = minf(1.0,goal_banner_timer/0.55) if goal_banner_timer < 0.55 else 1.0
		if goal_banner_timer <= 0.0:
			goal_banner.visible = false

	if cinematic_timer > 0.0:
		cinematic_timer = maxf(0.0,cinematic_timer-delta)
		if camera_node != null:
			camera_node.fov = lerpf(camera_node.fov,40.0 if cinematic_timer > 0.0 else camera_base_fov,clampf(delta*2.8,0.0,1.0))
			camera_node.position.x += sin(match_clock*32.0)*delta*cinematic_timer*0.22
	else:
		if camera_node != null:
			camera_node.fov = lerpf(camera_node.fov,62.0 if intro_timer > 0.0 else camera_base_fov,clampf(delta*0.75,0.0,1.0))
	if hud_score != null:
		var displayed_minute: int = clampi(int(floor(match_clock))+1,1,90)
		hud_score.text = "%02d'   %s   %d  -  %d   %s" % [
			displayed_minute,
			str(match_data.get("home",{}).get("short","HOME")),
			home_score,away_score,
			str(match_data.get("away",{}).get("short","AWAY"))
		]
	if match_clock >= 90.0:
		match_finished = true
		pending_match_completion = true
		fulltime_timer = 1.7
		if goal_banner != null:
			goal_banner.text = "FINE PARTITA  ·  "+str(home_score)+" - "+str(away_score)
			goal_banner.visible = true
			goal_banner.modulate.a = 1.0
		if hud_hint != null:
			hud_hint.text = "FISCHIO FINALE  ·  RISULTATO UFFICIALE"
		return
	_update_players(delta)
	_update_ball(delta)
	_update_celebrations(delta)
	_update_camera(delta)

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#101D2A")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#B7C7D8")
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0,-32.0,0.0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	add_child(sun)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0,28,0)
	fill.light_color = Color("#C7E4FF")
	fill.light_energy = 0.75
	fill.omni_range = 95.0
	add_child(fill)

func _build_pitch() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(PITCH_LENGTH,PITCH_WIDTH)
	ground.mesh = plane
	ground.position.y = 0.0
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color("#167447")
	grass.roughness = 1.0
	ground.material_override = grass
	add_child(ground)
	for strip in range(14):
		var band := MeshInstance3D.new()
		var band_mesh := PlaneMesh.new()
		band_mesh.size = Vector2(PITCH_LENGTH/14.0,PITCH_WIDTH)
		band.mesh = band_mesh
		band.position = Vector3(-PITCH_LENGTH/2.0+(float(strip)+0.5)*(PITCH_LENGTH/14.0),0.015,0)
		var band_material := StandardMaterial3D.new()
		band_material.albedo_color = Color("#1A7D4D") if strip%2 == 0 else Color("#126A41")
		band_material.roughness = 1.0
		band.material_override = band_material
		add_child(band)
	_draw_pitch_lines()
	_add_pitch_mark(Vector3(0,0.055,0),0.12)

func _draw_pitch_lines() -> void:
	var immediate := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#EAF3EC")
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = false
	immediate.surface_begin(Mesh.PRIMITIVE_LINES,material)
	var x: float = PITCH_LENGTH/2.0
	var z: float = PITCH_WIDTH/2.0
	_line(immediate,Vector3(-x,0.06,-z),Vector3(x,0.06,-z))
	_line(immediate,Vector3(x,0.06,-z),Vector3(x,0.06,z))
	_line(immediate,Vector3(x,0.06,z),Vector3(-x,0.06,z))
	_line(immediate,Vector3(-x,0.06,z),Vector3(-x,0.06,-z))
	_line(immediate,Vector3(0,0.06,-z),Vector3(0,0.06,z))
	_box_lines(immediate,-x,-x+16.5,20.16)
	_box_lines(immediate,x-16.5,x,20.16)
	_box_lines(immediate,-x,-x+5.5,9.16)
	_box_lines(immediate,x-5.5,x,9.16)
	for i in range(96):
		var angle_a: float = TAU*float(i)/96.0
		var angle_b: float = TAU*float(i+1)/96.0
		_line(immediate,Vector3(cos(angle_a)*9.15,0.06,sin(angle_a)*9.15),Vector3(cos(angle_b)*9.15,0.06,sin(angle_b)*9.15))
	immediate.surface_end()
	var lines := MeshInstance3D.new()
	lines.mesh = immediate
	add_child(lines)

func _line(mesh: ImmediateMesh,a: Vector3,b: Vector3) -> void:
	mesh.surface_add_vertex(a)
	mesh.surface_add_vertex(b)

func _box_lines(mesh: ImmediateMesh,goal_x: float,inner_x: float,half_width: float) -> void:
	var direction: float = 1.0 if goal_x < 0.0 else -1.0
	var end_x: float = goal_x+direction*(absf(goal_x-inner_x))
	_line(mesh,Vector3(goal_x,0.06,-half_width),Vector3(inner_x,0.06,-half_width))
	_line(mesh,Vector3(inner_x,0.06,-half_width),Vector3(inner_x,0.06,half_width))
	_line(mesh,Vector3(inner_x,0.06,half_width),Vector3(goal_x,0.06,half_width))
	_line(mesh,Vector3(goal_x,0.06,-half_width),Vector3(goal_x,0.06,half_width))
	_line(mesh,Vector3(end_x,0.06,-half_width),Vector3(end_x,0.06,half_width))

func _add_pitch_mark(position: Vector3,radius: float) -> void:
	var marker := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius*2.0
	marker.mesh = mesh
	marker.position = position
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#F7FAFC")
	marker.material_override = material
	add_child(marker)

func _build_stadium() -> void:
	_add_stand(Vector3(0,8,-43),Vector3(116,16,8),Color("#253548"))
	_add_stand(Vector3(0,8,43),Vector3(116,16,8),Color("#1B2B3E"))
	_add_stand(Vector3(-60,8,0),Vector3(8,16,82),Color("#253548"))
	_add_stand(Vector3(60,8,0),Vector3(8,16,82),Color("#1B2B3E"))
	# Continuous roof structure and illuminated fascia give the venue a broadcast-scale silhouette.
	var roof_material := StandardMaterial3D.new()
	roof_material.albedo_color = Color("#0D1A29")
	roof_material.metallic = 0.62
	roof_material.roughness = 0.34
	_add_box(self,Vector3(0,18.1,-46.8),Vector3(122,1.0,7.0),roof_material)
	_add_box(self,Vector3(0,18.1,46.8),Vector3(122,1.0,7.0),roof_material)
	_add_box(self,Vector3(-63.5,18.1,0),Vector3(7.0,1.0,94.0),roof_material)
	_add_box(self,Vector3(63.5,18.1,0),Vector3(7.0,1.0,94.0),roof_material)
	var roof_trim := StandardMaterial3D.new()
	roof_trim.albedo_color = Color("#6F9DB8")
	roof_trim.emission_enabled = true
	roof_trim.emission = Color("#316B9B")
	roof_trim.emission_energy_multiplier = 0.65
	_add_box(self,Vector3(0,17.35,-43.2),Vector3(116,0.22,0.22),roof_trim)
	_add_box(self,Vector3(0,17.35,43.2),Vector3(116,0.22,0.22),roof_trim)
	_add_box(self,Vector3(-60,17.35,0),Vector3(0.22,0.22,82),roof_trim)
	_add_box(self,Vector3(60,17.35,0),Vector3(0.22,0.22,82),roof_trim)
	# LED advertising ribbon around the field.
	var led_material := StandardMaterial3D.new()
	led_material.albedo_color = Color("#1C3446")
	led_material.emission_enabled = true
	led_material.emission = Color("#28A9C6")
	led_material.emission_energy_multiplier = 1.15
	_add_box(self,Vector3(0,1.25,-35.2),Vector3(101,0.78,0.42),led_material)
	_add_box(self,Vector3(0,1.25,35.2),Vector3(101,0.78,0.42),led_material)
	_add_box(self,Vector3(-51.2,1.25,0),Vector3(0.42,0.78,67),led_material)
	_add_box(self,Vector3(51.2,1.25,0),Vector3(0.42,0.78,67),led_material)
	# Tunnel-side dugouts and the stadium's central scoreboard.
	var dugout_material := StandardMaterial3D.new()
	dugout_material.albedo_color = Color("#0E1A27")
	dugout_material.metallic = 0.18
	_add_box(self,Vector3(-1.5,1.2,-39.2),Vector3(10,2.4,2.1),dugout_material)
	_add_box(self,Vector3(1.5,1.2,39.2),Vector3(10,2.4,2.1),dugout_material)
	var screen_material := StandardMaterial3D.new()
	screen_material.albedo_color = Color("#07121F")
	screen_material.emission_enabled = true
	screen_material.emission = Color("#0C354D")
	screen_material.emission_energy_multiplier = 0.8
	_add_box(self,Vector3(0,15.2,-47.0),Vector3(22,5.0,0.8),screen_material)
	var board_label := Label3D.new()
	board_label.text = "FOOTBALL DYNASTY 27   ·   MATCHDAY"
	board_label.position = Vector3(0,15.1,-46.48)
	board_label.font_size = 56
	board_label.pixel_size = 0.012
	board_label.modulate = Color("#B7F36B")
	board_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(board_label)
	_add_crowd()
	# Corner flags and touchline posts add pitch-side depth.
	for x in [-52.0,52.0]:
		for z in [-34.0,34.0]:
			_add_box(self,Vector3(x,0.95,z),Vector3(0.07,1.9,0.07),roof_trim)
			var flag_material := StandardMaterial3D.new()
			flag_material.albedo_color = Color("#B7F36B") if x*z > 0 else Color("#F3F6F9")
			_add_box(self,Vector3(x+0.22,1.62,z),Vector3(0.42,0.28,0.04),flag_material)
	for x in [-57.0,57.0]:
		for z in [-39.0,39.0]:
			var tower := MeshInstance3D.new()
			var post := CylinderMesh.new()
			post.top_radius = 0.18
			post.bottom_radius = 0.3
			post.height = 25.0
			tower.mesh = post
			tower.position = Vector3(x,12.5,z)
			var metal := StandardMaterial3D.new()
			metal.albedo_color = Color("#8796A8")
			metal.metallic = 0.45
			tower.material_override = metal
			add_child(tower)
			var lamp := SpotLight3D.new()
			lamp.position = Vector3(x,25,z)
			lamp.rotation_degrees = Vector3(-65,180 if x < 0 else 0,0)
			lamp.light_energy = 4.0
			lamp.spot_range = 82.0
			lamp.spot_angle = 52.0
			add_child(lamp)
	var atmosphere_light := OmniLight3D.new()
	atmosphere_light.position = Vector3(0,20,0)
	atmosphere_light.light_color = Color("#9ADFFF")
	atmosphere_light.light_energy = 0.45
	atmosphere_light.omni_range = 110.0
	add_child(atmosphere_light)

func _add_stand(position: Vector3,dimensions: Vector3,colour: Color) -> void:
	var stand := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	stand.mesh = mesh
	stand.position = position
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.95
	stand.material_override = material
	add_child(stand)
	for tier in range(4):
		var ledge := MeshInstance3D.new()
		var ledge_mesh := BoxMesh.new()
		ledge_mesh.size = Vector3(dimensions.x+0.6,0.25,dimensions.z+0.5) if dimensions.x > dimensions.z else Vector3(dimensions.x+0.5,0.25,dimensions.z+0.6)
		ledge.mesh = ledge_mesh
		ledge.position = position+Vector3(0,-5.5+float(tier)*3.2,0)
		var ledge_mat := StandardMaterial3D.new()
		ledge_mat.albedo_color = Color("#566579") if tier%2 == 0 else Color("#34485C")
		ledge.material_override = ledge_mat
		add_child(ledge)

func _add_crowd() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.18
	sphere.height = 0.32
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.9
	sphere.material = material
	var crowd := MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.use_colors = true
	crowd.mesh = sphere
	crowd.instance_count = 1450
	var palette: Array[Color] = [Color("#E8EEF4"),Color("#E4B85A"),Color("#C75E65"),Color("#477EB2"),Color("#293849"),Color("#78A58E")]
	for i in range(crowd.instance_count):
		var side: int = i%4
		var x: float = _rng.randf_range(-53.0,53.0)
		var z: float = -42.0 if side == 0 else 42.0 if side == 1 else _rng.randf_range(-36.0,36.0)
		if side == 2:
			x = -58.0
		elif side == 3:
			x = 58.0
		var y: float = _rng.randf_range(3.0,14.0)
		var scale_value: float = _rng.randf_range(0.7,1.15)
		var basis := Basis().scaled(Vector3(scale_value,scale_value,scale_value))
		crowd.set_instance_transform(i,Transform3D(basis,Vector3(x,y,z)))
		crowd.set_instance_color(i,palette[_rng.randi_range(0,palette.size()-1)])
	var crowd_instance := MultiMeshInstance3D.new()
	crowd_instance.multimesh = crowd
	add_child(crowd_instance)

func _build_goals() -> void:
	for goal_x in [-52.5,52.5]:
		var sign_x: float = -1.0 if goal_x < 0.0 else 1.0
		for side_z in [-3.66,3.66]:
			_add_goal_post(Vector3(goal_x,1.22,side_z),Vector3(0.16,2.44,0.16))
		_add_goal_post(Vector3(goal_x,2.44,0),Vector3(0.16,0.16,7.32))
		for z_offset in [-4.3,4.3]:
			_add_goal_net_line(Vector3(goal_x+sign_x*2.0,1.2,z_offset),Vector3(goal_x,1.2,z_offset))
		_add_goal_net_line(Vector3(goal_x+sign_x*2.0,0.1,-4.3),Vector3(goal_x+sign_x*2.0,0.1,4.3))

func _add_goal_post(position: Vector3,dimensions: Vector3) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	node.mesh = mesh
	node.position = position
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#F5F7FA")
	material.metallic = 0.12
	node.material_override = material
	add_child(node)

func _add_goal_net_line(a: Vector3,b: Vector3) -> void:
	var mesh := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#AAB6C3")
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.surface_begin(Mesh.PRIMITIVE_LINES,material)
	mesh.surface_add_vertex(a)
	mesh.surface_add_vertex(b)
	mesh.surface_end()
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)

func _formation_positions(formation: String) -> Array[Vector3]:
	var positions: Array[Vector3] = [Vector3(-48,0,0)]
	var lines: PackedStringArray = formation.split("-")
	if lines.is_empty():
		lines = ["4","3","3"]
	var line_count: int = lines.size()
	for line_index in range(line_count):
		var slots: int = maxi(1,int(lines[line_index]))
		var line_progress: float = float(line_index)/float(maxi(1,line_count-1))
		var x_position: float = lerpf(-35.0,-6.0,line_progress)
		for slot in range(slots):
			var z_position: float = 0.0 if slots == 1 else lerpf(-22.0,22.0,float(slot)/float(slots-1))
			positions.append(Vector3(x_position,0,z_position))
	while positions.size() < 11:
		positions.append(Vector3(-6,0,0))
	if positions.size() > 11:
		positions.resize(11)
	return positions

func _spawn_players() -> void:
	var home_colour := Color.from_string(str(match_data.get("home",{}).get("primary","#1765A5")),Color("#1765A5"))
	var away_colour := Color.from_string(str(match_data.get("away",{}).get("primary","#D33A42")),Color("#D33A42"))
	var home_formation: String = str(match_data.get("home_tactics",{}).get("formation","4-3-3"))
	var away_formation: String = str(match_data.get("away_tactics",{}).get("formation","4-2-3-1"))
	var home_positions: Array[Vector3] = _formation_positions(home_formation)
	var away_shape: Array[Vector3] = _formation_positions(away_formation)
	var away_positions: Array[Vector3] = []
	for p in away_shape:
		away_positions.append(Vector3(-p.x,0,-p.z))
	var home_data: Array = match_data.get("home_squad",[])
	var away_data: Array = match_data.get("away_squad",[])
	for i in range(11):
		var home_player: Dictionary = home_data[i] if i < home_data.size() else {"name":"Home "+str(i+1),"number":i+1}
		var away_player: Dictionary = away_data[i] if i < away_data.size() else {"name":"Away "+str(i+1),"number":i+1}
		players.append(_create_player(home_player,home_colour,Color("#ECF1F6"),home_positions[i],"home",i))
		players.append(_create_player(away_player,away_colour,Color("#F3D0A7"),away_positions[i],"away",i))
	controlled_index = 18 if str(match_data.get("home",{}).get("id","")) == str(match_data.get("user_club_id","")) else 19

func _create_player(data: Dictionary,shirt_colour: Color,skin_colour: Color,position: Vector3,team: String,index: int) -> Dictionary:
	var root := Node3D.new()
	root.position = position
	add_child(root)
	var identity_seed: int = absi(str(data.get("id","player")).hash())
	var skin_palette: Array[Color] = [
		Color("#F2C9A8"),Color("#DCA47F"),Color("#BB805E"),
		Color("#986044"),Color("#704735"),Color("#E8B993")
	]
	var hair_palette: Array[Color] = [
		Color("#211B1B"),Color("#493126"),Color("#765039"),
		Color("#B59A70"),Color("#252B38"),Color("#342C27")
	]
	var selected_skin: Color = skin_palette[identity_seed % skin_palette.size()]
	var selected_hair: Color = hair_palette[(identity_seed / 7) % hair_palette.size()]
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = shirt_colour
	body_material.roughness = 0.78
	var dark_material := StandardMaterial3D.new()
	dark_material.albedo_color = shirt_colour.darkened(0.48)
	var trim_material := StandardMaterial3D.new()
	trim_material.albedo_color = Color.from_string(str(match_data.get(team,{}).get("secondary","#F2F4F7")),Color("#F2F4F7"))
	var shorts_material := StandardMaterial3D.new()
	shorts_material.albedo_color = Color("#172333") if identity_seed % 2 == 0 else shirt_colour.darkened(0.32)
	var skin_material := StandardMaterial3D.new()
	skin_material.albedo_color = selected_skin
	var hair_material := StandardMaterial3D.new()
	hair_material.albedo_color = selected_hair
	var boot_material := StandardMaterial3D.new()
	boot_material.albedo_color = Color("#111820")
	var sock_material := StandardMaterial3D.new()
	sock_material.albedo_color = trim_material.albedo_color
	var eye_material := StandardMaterial3D.new()
	eye_material.albedo_color = Color("#171B22")
	var mouth_material := StandardMaterial3D.new()
	mouth_material.albedo_color = selected_skin.darkened(0.48)
	var number_material := StandardMaterial3D.new()
	number_material.albedo_color = Color("#FFFFFF")
	number_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var armband_material := StandardMaterial3D.new()
	armband_material.albedo_color = Color("#D94D59")

	# Upper body, tailored kit and a consistent 3D face.
	_add_capsule(root,Vector3(0,1.08,0),0.29,1.02,body_material)
	_add_capsule(root,Vector3(0,0.48,0),0.235,0.36,shorts_material)
	_add_capsule(root,Vector3(0,1.61,0),0.075,0.22,skin_material)
	_add_sphere(root,Vector3(0,1.81,0),0.185,skin_material)
	_add_sphere(root,Vector3(-0.177,1.81,-0.015),0.052,skin_material)
	_add_sphere(root,Vector3(0.177,1.81,-0.015),0.052,skin_material)
	_add_sphere(root,Vector3(-0.063,1.835,-0.164),0.018,eye_material)
	_add_sphere(root,Vector3(0.063,1.835,-0.164),0.018,eye_material)
	_add_sphere(root,Vector3(0,1.785,-0.185),0.023,skin_material)
	_add_box(root,Vector3(0,1.728,-0.173),Vector3(0.052,0.012,0.012),mouth_material)
	_add_box(root,Vector3(0,1.12,-0.282),Vector3(0.095,0.55,0.018),trim_material)
	_add_box(root,Vector3(-0.14,1.12,-0.278),Vector3(0.018,0.36,0.02),dark_material)
	_add_box(root,Vector3(0.14,1.12,-0.278),Vector3(0.018,0.36,0.02),dark_material)
	_add_box(root,Vector3(0,0.78,-0.235),Vector3(0.34,0.055,0.018),trim_material)
	_add_box(root,Vector3(-0.14,0.47,-0.236),Vector3(0.022,0.25,0.018),trim_material)
	_add_box(root,Vector3(0.14,0.47,-0.236),Vector3(0.022,0.25,0.018),trim_material)
	# Collar shape and a small chest badge.
	_add_box(root,Vector3(0,1.54,-0.22),Vector3(0.19,0.055,0.025),trim_material)
	_add_sphere(root,Vector3(-0.20,1.34,-0.205),0.052,trim_material)
	_add_sphere(root,Vector3(-0.20,1.34,-0.245),0.036,body_material)

	# Individual arm and leg pivots allow a visible running cycle.
	var left_arm := Node3D.new()
	left_arm.position = Vector3(-0.31,1.43,0)
	root.add_child(left_arm)
	_add_capsule(left_arm,Vector3(0,-0.25,0),0.105,0.72,body_material,Vector3(0,0,0.16))
	_add_box(left_arm,Vector3(0,-0.49,-0.015),Vector3(0.17,0.035,0.21),trim_material)
	_add_capsule(left_arm,Vector3(0,-0.56,-0.005),0.078,0.38,skin_material,Vector3(0,0,0.10))
	if identity_seed % 5 == 0:
		_add_box(left_arm,Vector3(0,-0.31,-0.03),Vector3(0.19,0.055,0.22),armband_material)
	var right_arm := Node3D.new()
	right_arm.position = Vector3(0.31,1.43,0)
	root.add_child(right_arm)
	_add_capsule(right_arm,Vector3(0,-0.25,0),0.105,0.72,body_material,Vector3(0,0,-0.16))
	_add_box(right_arm,Vector3(0,-0.49,-0.015),Vector3(0.17,0.035,0.21),trim_material)
	_add_capsule(right_arm,Vector3(0,-0.56,-0.005),0.078,0.38,skin_material,Vector3(0,0,-0.10))

	var left_leg := Node3D.new()
	left_leg.position = Vector3(-0.13,0.62,0)
	root.add_child(left_leg)
	_add_capsule(left_leg,Vector3(0,-0.17,0),0.108,0.61,shorts_material)
	_add_capsule(left_leg,Vector3(0,-0.41,0),0.092,0.31,sock_material)
	_add_box(left_leg,Vector3(0,-0.36,-0.086),Vector3(0.16,0.025,0.022),trim_material)
	_add_box(left_leg,Vector3(0,-0.57,-0.09),Vector3(0.19,0.105,0.34),boot_material)
	_add_box(left_leg,Vector3(0,-0.505,-0.15),Vector3(0.11,0.012,0.07),trim_material)
	for stud in range(3):
		_add_sphere(left_leg,Vector3(-0.055+float(stud)*0.055,-0.60,-0.18),0.012,boot_material)
	var right_leg := Node3D.new()
	right_leg.position = Vector3(0.13,0.62,0)
	root.add_child(right_leg)
	_add_capsule(right_leg,Vector3(0,-0.17,0),0.108,0.61,shorts_material)
	_add_capsule(right_leg,Vector3(0,-0.41,0),0.092,0.31,sock_material)
	_add_box(right_leg,Vector3(0,-0.36,-0.086),Vector3(0.16,0.025,0.022),trim_material)
	_add_box(right_leg,Vector3(0,-0.57,-0.09),Vector3(0.19,0.105,0.34),boot_material)
	_add_box(right_leg,Vector3(0,-0.505,-0.15),Vector3(0.11,0.012,0.07),trim_material)
	for stud in range(3):
		_add_sphere(right_leg,Vector3(-0.055+float(stud)*0.055,-0.624,-0.18),0.012,boot_material)

	# Small visual variation keeps generated teammates from looking like clones.
	var hair_style: int = identity_seed % 3
	if hair_style == 0:
		_add_sphere(root,Vector3(0,1.92,-0.015),0.19,hair_material)
	elif hair_style == 1:
		_add_sphere(root,Vector3(0,1.91,0.015),0.177,hair_material)
		_add_box(root,Vector3(0,1.955,-0.095),Vector3(0.27,0.045,0.12),hair_material)
	else:
		_add_sphere(root,Vector3(0,1.91,0.0),0.188,hair_material)
		_add_box(root,Vector3(0,1.83,-0.17),Vector3(0.27,0.12,0.06),hair_material)

	var name_label := Label3D.new()
	name_label.text = str(data.get("number",index+1))+"  "+str(data.get("name","Player"))
	name_label.position = Vector3(0,2.25,0)
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.font_size = 22
	name_label.pixel_size = 0.0038
	name_label.modulate = Color("#FFFFFF")
	root.add_child(name_label)
	var shirt_number := Label3D.new()
	shirt_number.text = str(data.get("number",index+1))
	shirt_number.position = Vector3(0,1.08,0.292)
	shirt_number.rotation_degrees.y = 180.0
	shirt_number.font_size = 28
	shirt_number.pixel_size = 0.003
	shirt_number.modulate = Color("#FFFFFF")
	root.add_child(shirt_number)
	return {
		"node":root,"base":position,"team":team,"index":index,"data":data,
		"left_leg":left_leg,"right_leg":right_leg,"left_arm":left_arm,"right_arm":right_arm,
		"last_position":position,"animation_phase":float(identity_seed % 100) * 0.01
	}

func _add_capsule(parent: Node3D,position: Vector3,radius: float,height: float,material: Material,rotation: Vector3 = Vector3.ZERO) -> void:
	var part := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	part.mesh = mesh
	part.position = position
	part.rotation = rotation
	part.material_override = material
	parent.add_child(part)

func _add_sphere(parent: Node3D,position: Vector3,radius: float,material: Material) -> void:
	var part := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius*2.0
	part.mesh = mesh
	part.position = position
	part.material_override = material
	parent.add_child(part)

func _add_box(parent: Node3D,position: Vector3,dimensions: Vector3,material: Material) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	part.mesh = mesh
	part.position = position
	part.material_override = material
	parent.add_child(part)

func _spawn_ball() -> void:
	ball_node = Node3D.new()
	add_child(ball_node)
	var ball_mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	ball_mesh.mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#F7F9FC")
	material.roughness = 0.45
	ball_mesh.material_override = material
	ball_node.add_child(ball_mesh)
	ball_node.position = Vector3(0,0.25,0)
	var panel_material := StandardMaterial3D.new()
	panel_material.albedo_color = Color("#17202B")
	panel_material.roughness = 0.8
	for panel_index in range(6):
		var angle: float = TAU*float(panel_index)/6.0
		_add_sphere(ball_node,Vector3(cos(angle)*0.145,sin(angle)*0.12,0.135),0.055,panel_material)
	_add_sphere(ball_node,Vector3(0.0,0.12,-0.14),0.048,panel_material)

func _build_camera() -> void:
	camera_node = Camera3D.new()
	camera_node.position = Vector3(0,53,68)
	camera_node.rotation_degrees = Vector3(-34,0,0)
	camera_node.fov = 62
	camera_node.current = true
	camera_node.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(camera_node)
	camera_node.look_at(Vector3(0,0,0),Vector3.UP)

func _build_stadium_hud() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 5
	add_child(canvas)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(root)
	var score_panel := PanelContainer.new()
	score_panel.anchor_left = 0.5
	score_panel.anchor_right = 0.5
	score_panel.offset_left = -300
	score_panel.offset_right = 300
	score_panel.offset_top = 18
	score_panel.offset_bottom = 78
	var score_style := StyleBoxFlat.new()
	score_style.bg_color = Color(0.035,0.07,0.11,0.92)
	score_style.border_color = Color("#47718E")
	score_style.set_border_width_all(1)
	score_style.set_corner_radius_all(12)
	score_style.content_margin_left = 20
	score_style.content_margin_right = 20
	score_style.content_margin_top = 10
	score_style.content_margin_bottom = 10
	score_panel.add_theme_stylebox_override("panel",score_style)
	root.add_child(score_panel)
	hud_score = Label.new()
	hud_score.text = "FOOTBALL DYNASTY"
	hud_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_score.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud_score.add_theme_font_size_override("font_size",24)
	hud_score.add_theme_color_override("font_color",Color("#FFFFFF"))
	score_panel.add_child(hud_score)
	goal_banner = Label.new()
	goal_banner.anchor_left = 0.5
	goal_banner.anchor_right = 0.5
	goal_banner.anchor_top = 0.0
	goal_banner.anchor_bottom = 0.0
	goal_banner.offset_left = -470
	goal_banner.offset_right = 470
	goal_banner.offset_top = 104
	goal_banner.offset_bottom = 176
	goal_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	goal_banner.add_theme_font_size_override("font_size",38)
	goal_banner.add_theme_color_override("font_color",Color("#F0C36A"))
	goal_banner.add_theme_color_override("font_outline_color",Color("#09131E"))
	goal_banner.add_theme_constant_override("outline_size",7)
	goal_banner.visible = false
	root.add_child(goal_banner)
	intro_banner = Label.new()
	intro_banner.anchor_left = 0.5
	intro_banner.anchor_right = 0.5
	intro_banner.anchor_top = 0.5
	intro_banner.anchor_bottom = 0.5
	intro_banner.offset_left = -500
	intro_banner.offset_right = 500
	intro_banner.offset_top = -36
	intro_banner.offset_bottom = 36
	intro_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	intro_banner.text = str(match_data.get("home",{}).get("name","HOME")).to_upper()+"   VS   "+str(match_data.get("away",{}).get("name","AWAY")).to_upper()
	intro_banner.add_theme_font_size_override("font_size",25)
	intro_banner.add_theme_color_override("font_color",Color("#FFFFFF"))
	intro_banner.add_theme_color_override("font_outline_color",Color("#09131E"))
	intro_banner.add_theme_constant_override("outline_size",6)
	root.add_child(intro_banner)
	var hint_panel := PanelContainer.new()
	hint_panel.anchor_left = 0.5
	hint_panel.anchor_right = 0.5
	hint_panel.anchor_top = 1.0
	hint_panel.anchor_bottom = 1.0
	hint_panel.offset_left = -420
	hint_panel.offset_right = 420
	hint_panel.offset_top = -52
	hint_panel.offset_bottom = -12
	var hint_style := StyleBoxFlat.new()
	hint_style.bg_color = Color(0.035,0.07,0.11,0.82)
	hint_style.set_corner_radius_all(8)
	hint_style.content_margin_left = 12
	hint_style.content_margin_right = 12
	hint_style.content_margin_top = 6
	hint_style.content_margin_bottom = 6
	hint_panel.add_theme_stylebox_override("panel",hint_style)
	root.add_child(hint_panel)
	hud_hint = Label.new()
	hud_hint.text = controls_hint
	hud_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_hint.add_theme_font_size_override("font_size",12)
	hud_hint.add_theme_color_override("font_color",Color("#E2EBF4"))
	hint_panel.add_child(hud_hint)

func _update_players(delta: float) -> void:
	var ball_position: Vector3 = ball_node.position if ball_node != null else Vector3.ZERO
	var nearest_by_team: Dictionary = {"home":-1,"away":-1}
	var nearest_distance: Dictionary = {"home":INF,"away":INF}
	for i in range(players.size()):
		var entry: Dictionary = players[i]
		var actor: Node3D = entry.node
		var distance: float = actor.position.distance_to(ball_position)
		var team: String = str(entry.team)
		if distance < float(nearest_distance[team]):
			nearest_distance[team] = distance
			nearest_by_team[team] = i
	for i in range(players.size()):
		var entry: Dictionary = players[i]
		var actor: Node3D = entry.node
		var base: Vector3 = entry.base
		var team: String = str(entry.team)
		var toward: float = 1.0 if team == "home" else -1.0
		var target: Vector3 = base+Vector3((ball_position.x-base.x)*0.11,0,(ball_position.z-base.z)*0.10)
		var nearest_index: int = int(nearest_by_team[team])
		if i == nearest_index and i != controlled_index and ball_position.distance_to(actor.position) < 38.0:
			var pressure_offset := Vector3(-toward*1.1,0,0.0)
			target = ball_position+pressure_offset
			target.y = 0.0
			var ai_speed: float = 6.4 if ball_position.distance_to(actor.position) > 10.0 else 4.2
			actor.position = actor.position.move_toward(target,ai_speed*delta)
		if i == controlled_index:
			var movement := Vector3.ZERO
			if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
				movement.z -= 1.0
			if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
				movement.z += 1.0
			if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
				movement.x -= 1.0
			if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
				movement.x += 1.0
			if movement.length() > 0.0:
				movement = movement.normalized()
				var speed: float = 8.5 if Input.is_key_pressed(KEY_SHIFT) else 5.2
				actor.position += movement*speed*delta
				actor.position.x = clampf(actor.position.x,-51.0,51.0)
				actor.position.z = clampf(actor.position.z,-32.0,32.0)
				target = actor.position
			if Input.is_key_pressed(KEY_SPACE) and ball_position.distance_to(actor.position) < 3.5 and ball_velocity.length() < 1.0:
				_kick_ball(team,true,controlled_index)
			if Input.is_key_pressed(KEY_E) and ball_position.distance_to(actor.position) < 3.5 and ball_velocity.length() < 1.0:
				_kick_ball(team,false,controlled_index)
		if i != nearest_index or i == controlled_index:
			var movement_speed: float = 1.7 if i != controlled_index else 0.0
			if i != controlled_index:
				actor.position = actor.position.lerp(target,clampf(delta*movement_speed,0.0,1.0))
		actor.position.x = clampf(actor.position.x,-51.0,51.0)
		actor.position.z = clampf(actor.position.z,-32.0,32.0)
		var previous_position: Vector3 = entry.get("last_position",actor.position)
		var travelled: float = actor.position.distance_to(previous_position)
		var movement_intensity: float = clampf(travelled / maxf(delta,0.001) / 5.5,0.0,1.0)
		var phase: float = float(entry.get("animation_phase",0.0)) + delta * lerpf(3.0,13.0,movement_intensity)
		entry["animation_phase"] = phase
		entry["last_position"] = actor.position
		var stride: float = sin(phase) * 0.68 * movement_intensity
		var left_leg: Node3D = entry.get("left_leg")
		var right_leg: Node3D = entry.get("right_leg")
		var left_arm: Node3D = entry.get("left_arm")
		var right_arm: Node3D = entry.get("right_arm")
		left_leg.rotation.z = stride
		right_leg.rotation.z = -stride
		left_arm.rotation.z = -stride * 0.72
		right_arm.rotation.z = stride * 0.72
		var look_target := Vector3(ball_position.x,actor.position.y,ball_position.z)
		if actor.position.distance_to(look_target) > 0.25:
			actor.look_at(look_target,Vector3.UP)

func _update_ball(delta: float) -> void:
	if ball_node == null:
		return
	ai_decision_cooldown = maxf(0.0,ai_decision_cooldown-delta)
	if ball_velocity.length() > 0.05:
		ball_node.position += ball_velocity*delta
		ball_velocity = ball_velocity.move_toward(Vector3.ZERO,delta*2.7)
		ball_node.position.y = maxf(0.22,ball_node.position.y+sin(match_clock*8.0)*0.01)
		ball_holder_index = -1
	else:
		var nearest_index: int = -1
		var nearest_distance: float = 100000.0
		for i in range(players.size()):
			var actor: Node3D = players[i].node
			var distance: float = ball_node.position.distance_to(actor.position+Vector3(0,0.2,0))
			if distance < nearest_distance:
				nearest_distance = distance
				nearest_index = i
		if nearest_index >= 0 and nearest_distance < 2.3:
			ball_holder_index = nearest_index
			var holder: Node3D = players[nearest_index].node
			ball_node.position = holder.position+Vector3(0,0.25,-0.55)
			if nearest_index != controlled_index and ai_decision_cooldown <= 0.0:
				_ai_play_ball(nearest_index)
		elif ball_holder_index >= 0 and ball_holder_index < players.size():
			var holder: Node3D = players[ball_holder_index].node
			ball_node.position = holder.position+Vector3(0,0.25,-0.55)
	if absf(ball_node.position.x) > PITCH_LENGTH*0.52 or absf(ball_node.position.z) > PITCH_WIDTH*0.52:
		_reset_ball()
	if ball_node.position.x > PITCH_LENGTH*0.5 and absf(ball_node.position.z) < 3.7:
		home_score += 1
		if hud_hint != null:
			hud_hint.text = "GOAL!  ·  PALLONE AL CENTRO  ·  WASD MOVIMENTO  ·  SPACE TIRO"
		_trigger_goal_cinematic(1.0)
		goal_scored.emit(str(match_data.get("home",{}).get("id","home")),home_score,away_score,int(match_clock))
		_reset_ball()
	elif ball_node.position.x < -PITCH_LENGTH*0.5 and absf(ball_node.position.z) < 3.7:
		away_score += 1
		if hud_hint != null:
			hud_hint.text = "GOAL OSPITE!  ·  PALLONE AL CENTRO"
		_trigger_goal_cinematic(-1.0)
		goal_scored.emit(str(match_data.get("away",{}).get("id","away")),home_score,away_score,int(match_clock))
		_reset_ball()

func _update_celebrations(delta: float) -> void:
	if celebration_timer <= 0.0:
		return
	celebration_timer = maxf(0.0,celebration_timer-delta)
	var celebration_wave: float = sin(match_clock*10.0)*0.22
	for entry in players:
		if str(entry.get("team","")) != celebration_team:
			continue
		var left_arm: Node3D = entry.get("left_arm")
		var right_arm: Node3D = entry.get("right_arm")
		if left_arm != null:
			left_arm.rotation.z = -1.05-celebration_wave
		if right_arm != null:
			right_arm.rotation.z = 1.05+celebration_wave

func _trigger_goal_cinematic(side: float) -> void:
	cinematic_timer = 3.2
	cinematic_side = side
	celebration_team = "home" if side > 0.0 else "away"
	celebration_timer = 2.2
	if camera_node != null:
		camera_node.fov = 40.0
		camera_node.position.x = clampf(ball_node.position.x*0.24,-11.0,11.0)
	if goal_banner != null:
		var scoring_club: Dictionary = match_data.get("home",{}) if side > 0.0 else match_data.get("away",{})
		goal_banner.text = "GOOOOOOL!  "+str(scoring_club.get("name","RETE")).to_upper()
		goal_banner.visible = true
		goal_banner.modulate.a = 1.0
		goal_banner.scale = Vector2(1.0,1.0)
		goal_banner_timer = 2.4
	if hud_hint != null:
		hud_hint.text = "⚽  GOOOOOL!  ·  LO STADIO ESPLODE  ·  RIPRESA CINEMATOGRAFICA"

func _adapt_3d_opponents() -> void:
	var minute: int = int(floor(match_clock))
	if not [30,45,60,75].has(minute) or ai_tactical_checkpoints.has(minute):
		return
	ai_tactical_checkpoints.append(minute)
	for team_key in ["home","away"]:
		var team_club: Dictionary = match_data.get(team_key,{})
		if str(team_club.get("id","")) == user_club_id:
			continue
		var own_goals: int = home_score if team_key == "home" else away_score
		var rival_goals: int = away_score if team_key == "home" else home_score
		var tactics: Dictionary = match_data.get(team_key+"_tactics",{}).duplicate(true)
		var old_formation: String = str(tactics.get("formation","4-2-3-1"))
		var old_mentality: String = str(tactics.get("mentality","Equilibrata"))
		var old_style: String = str(tactics.get("style","Possesso"))
		var tactical_message: String = ""
		if own_goals < rival_goals and minute >= 45:
			tactics["formation"] = "4-3-3"
			tactics["mentality"] = "Offensiva"
			tactics["style"] = "Pressing alto"
			tactical_message = str(team_club.get("name","L'avversario"))+" passa al 4-3-3 e al pressing alto per recuperare."
		elif own_goals > rival_goals and minute >= 60:
			tactics["formation"] = "4-1-4-1"
			tactics["mentality"] = "Difensiva"
			tactics["style"] = "Contropiede"
			tactical_message = str(team_club.get("name","L'avversario"))+" si compatta e cerca ripartenze."
		elif own_goals == rival_goals and minute >= 60 and int(team_club.get("rating",65)) >= 78:
			tactics["formation"] = "3-4-3"
			tactics["mentality"] = "Offensiva"
			tactics["style"] = "Ampiezza"
			tactical_message = str(team_club.get("name","L'avversario"))+" aumenta la spinta sulle fasce."
		if tactical_message.is_empty():
			continue
		if old_formation == str(tactics.get("formation","")) and old_mentality == str(tactics.get("mentality","")) and old_style == str(tactics.get("style","")):
			continue
		match_data[team_key+"_tactics"] = tactics
		_apply_3d_formation(team_key,str(tactics.get("formation","4-2-3-1")))
		tactics_adapted.emit(team_key,minute,tactical_message)
		if hud_hint != null:
			hud_hint.text = "CAMBIO TATTICO  ·  "+tactical_message

func _apply_3d_formation(team_key: String,formation: String) -> void:
	var positions: Array[Vector3] = _formation_positions(formation)
	for slot in range(11):
		var player_index: int = slot*2 if team_key == "home" else slot*2+1
		if player_index >= players.size():
			continue
		var entry: Dictionary = players[player_index]
		var new_position: Vector3 = positions[slot]
		if team_key == "away":
			new_position = Vector3(-new_position.x,0,-new_position.z)
		entry["base"] = new_position
		var actor: Node3D = entry.get("node")
		if actor != null:
			actor.position = actor.position.lerp(new_position,0.35)
		players[player_index] = entry

func _ai_play_ball(player_index: int) -> void:
	if player_index < 0 or player_index >= players.size():
		return
	var team: String = str(players[player_index].team)
	var attack_direction: float = 1.0 if team == "home" else -1.0
	var actor: Node3D = players[player_index].node
	var distance_to_goal: float = absf((PITCH_LENGTH*0.5*attack_direction)-actor.position.x)
	var can_shoot: bool = distance_to_goal < 27.0 and absf(actor.position.z) < 22.0
	var tactics: Dictionary = match_data.get(team+"_tactics",{})
	var style: String = str(tactics.get("style","Possesso"))
	var mentality: String = str(tactics.get("mentality","Equilibrata"))
	var player_data: Dictionary = players[player_index].get("data",{})
	var attributes: Dictionary = player_data.get("attributes",{})
	var shooting: float = float(attributes.get("shooting",player_data.get("overall",60)))
	var shot_probability: float = 0.52+(shooting-70.0)*0.004
	if mentality == "Offensiva":
		shot_probability += 0.16
	elif mentality == "Difensiva":
		shot_probability -= 0.16
	if style == "Contropiede":
		shot_probability += 0.12
	elif style == "Possesso":
		shot_probability -= 0.08
	elif style == "Ampiezza" and absf(actor.position.z) > 12.0:
		shot_probability += 0.08
	var shoot: bool = can_shoot and _rng.randf() < clampf(shot_probability,0.18,0.86)
	if shoot:
		_kick_ball(team,true,player_index)
	else:
		_kick_ball(team,false,player_index)
	ai_decision_cooldown = _rng.randf_range(0.45,0.9)


func _kick_ball(team: String,shoot: bool,player_index: int = -1) -> void:
	var direction: float = 1.0 if team == "home" else -1.0
	var origin_index: int = player_index if player_index >= 0 and player_index < players.size() else controlled_index
	if shoot:
		var lateral: float = _rng.randf_range(-3.2,3.2)
		ball_velocity = Vector3(direction*22.0,2.4,lateral)
	else:
		var passer: Node3D = players[origin_index].node
		var target: Vector3 = passer.position+Vector3(direction*_rng.randf_range(7.0,13.0),0,_rng.randf_range(-9.0,9.0))
		var nearest_team_mate: int = -1
		var best_distance: float = INF
		for i in range(players.size()):
			if i == origin_index or str(players[i].team) != team:
				continue
			var candidate: Node3D = players[i].node
			var candidate_distance: float = candidate.position.distance_to(target)
			if candidate_distance < best_distance:
				best_distance = candidate_distance
				nearest_team_mate = i
		if nearest_team_mate >= 0:
			target = players[nearest_team_mate].node.position
		ball_velocity = (target-ball_node.position).normalized()*12.0
	ball_velocity.y = 1.0
	ball_holder_index = -1

func _reset_ball() -> void:
	ball_node.position = Vector3(0,0.25,0)
	ball_velocity = Vector3.ZERO
	ball_holder_index = -1

func _update_camera(delta: float) -> void:
	if ball_node == null or camera_node == null:
		return
	var is_goal_cinematic: bool = cinematic_timer > 0.0
	var target_height: float = 46.0 if is_goal_cinematic else 53.0
	var target_depth: float = 58.0 if is_goal_cinematic else 68.0
	var target_x: float = clampf(ball_node.position.x*0.22,-10.0,10.0)
	var target_z: float = clampf(ball_node.position.z*0.22,-9.0,9.0)
	var desired := Vector3(target_x,target_height,target_depth+target_z)
	camera_node.position = camera_node.position.lerp(desired,clampf(delta*(1.55 if is_goal_cinematic else 0.48),0.0,1.0))
	var look_target := Vector3(ball_node.position.x*0.16,0,ball_node.position.z*0.13)
	camera_node.look_at(look_target,Vector3.UP)

func _input(event: InputEvent) -> void:
	if intro_timer > 0.0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB and not players.is_empty():
			var base_team: String = str(players[controlled_index].team)
			var next_index: int = controlled_index
			for i in range(11):
				next_index = (next_index+2)%players.size()
				if str(players[next_index].team) == base_team:
					controlled_index = next_index
					break
		elif event.keycode == KEY_R:
			_reset_ball()
