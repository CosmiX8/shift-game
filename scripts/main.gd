extends Node2D

# AFTERSHIFT — The City Between Seconds
# A neon-dystopian robot-thriller platformer with dual-reality traversal.

const AudioManagerScript := preload("res://scripts/audio_manager.gd")

const VIEW_W := 1280.0
const VIEW_H := 720.0
const WORLD_W := 3650.0
const PLAYER_W := 28.0
const PLAYER_H := 46.0
const GRAVITY := 1750.0
const JUMP_SPEED := -690.0
const MOVE_SPEED := 340.0
const MAX_AIR_JUMPS := 1
const DOUBLE_JUMP_SPEED := -620.0
const SAVE_PATH := "user://aftershift.cfg"
const DIGITAL_VOID_GRAVITY_START := 1820.0
const DIGITAL_VOID_GRAVITY_END := 2070.0
const DIGITAL_VOID_GRAVITY := -260.0
const DIGITAL_VOID_MAX_RISE_SPEED := -300.0
const EXIT_PORTAL_X := 3525.0
const EXIT_PORTAL_HALF_WIDTH := 55.0
const BOSS_MAX_HEALTH := 100.0
const PLAYER_MAX_HEALTH := 100.0
const BOSS_CHEST_CENTER := Vector2(3330.0, 438.0)
const BOSS_CHEST_HITBOX := Rect2(3312.0, 420.0, 36.0, 36.0)

var phase := 0
var level := 1
var boss_hp := 3
var boss_hits := 0
var boss_active := false
var campaign_shards := 0
var game_state := "title"   # title, playing, paused, won, game_over
var player := Vector2(100, 560)
var velocity := Vector2.ZERO
var grounded := false
var jumping := false
var air_jumps := MAX_AIR_JUMPS
var facing := 1
var camera: Camera2D
var audio
var hud: CanvasLayer
var info_label: Label
var hud_label: Label
var phase_label: Label
var toast_label: Label
var shards := []
var crawlers := []
var collected := 0
var total_shards := 8
var checkpoint := Vector2(100, 560)
var checkpoint_index := 0
var elapsed := 0.0
var deaths := 0
var best_time := -1.0
var new_record := false
var shift_cooldown := 0.0
var flash := 0.0
var shake := 0.0
var coyote := 0.0
var jump_buffer := 0.0
var toast_timer := 0.0
var step_timer := 0.0
var portal_msg_cd := 0.0
var squash := 0.0
var run_phase := 0.0
var particles: Array[Dictionary] = []
var stars: Array[Vector2] = []
var motes: Array[Vector2] = []
var hazard_phase := 0.0
var exit_unlocked := false
var emp_energy := 100.0
var emp_unlocked := false
var emp_cooldown := 0.0
var emp_projectiles: Array[Dictionary] = []
var boss_phase := 1
var boss_health := BOSS_MAX_HEALTH
var boss_attack_timer := 0.0
var boss_attack_animation := 0.0
var boss_projectiles: Array[Dictionary] = []
var boss_shockwaves: Array[Dictionary] = []
var emp_recharge_ready := false
var boss_invulnerable := true
var boss_shield := 1.0
var player_health := PLAYER_MAX_HEALTH
var player_invulnerability_timer := 0.0
var portal_open_amount := 0.0
var escape_timer := 0.0
var escape_active := false
var gravity_scale := 1.0
var level_name := "THE MACHINE GRID"
var level_theme := 1

# Checkpoints: reaching "trigger" x saves "pos" as the respawn anchor.
var checkpoints: Array[Dictionary] = [
	{"trigger": 1765.0, "pos": Vector2(1760, 620)},
	{"trigger": 2300.0, "pos": Vector2(2300, 565)},
	{"trigger": 3080.0, "pos": Vector2(3080, 555)}
]

# The two realities share a geography but not a route.
var platforms_zero: Array[Rect2] = [
	Rect2(0, 620, 480, 100),
	Rect2(590, 565, 245, 155),
	Rect2(930, 620, 350, 100),
	Rect2(1370, 555, 265, 165),
	Rect2(1740, 620, 390, 100),
	Rect2(2240, 565, 250, 155),
	Rect2(2600, 620, 300, 100),
	Rect2(3020, 555, 300, 165),
	Rect2(3420, 620, 230, 100),
	Rect2(330, 490, 125, 18),
	Rect2(1030, 475, 130, 18),
	Rect2(1870, 470, 135, 18),
	Rect2(2700, 475, 125, 18)
]
var platforms_echo: Array[Rect2] = [
	Rect2(0, 620, 480, 100),
	Rect2(520, 520, 245, 200),
	Rect2(840, 620, 330, 100),
	Rect2(1220, 500, 270, 220),
	Rect2(1580, 620, 400, 100),
	Rect2(2020, 520, 260, 200),
	Rect2(2390, 620, 360, 100),
	Rect2(2820, 500, 285, 220),
	Rect2(3200, 620, 450, 100),
	Rect2(700, 420, 120, 18),
	Rect2(1450, 400, 120, 18),
	Rect2(2170, 410, 120, 18),
	Rect2(2980, 390, 120, 18)
]
var hazards_zero: Array[Rect2] = [
	Rect2(970, 588, 70, 32), Rect2(1790, 588, 85, 32),
	Rect2(2640, 588, 75, 32)
]
var hazards_echo: Array[Rect2] = [
	Rect2(600, 488, 65, 32), Rect2(1260, 468, 70, 32),
	Rect2(2070, 488, 65, 32), Rect2(2860, 468, 70, 32)
]

func _ready() -> void:
	randomize()
	for i in range(100):
		stars.append(Vector2(randf_range(0, WORLD_W), randf_range(25, 550)))
	for i in range(170):
		motes.append(Vector2(randf_range(0, WORLD_W), randf_range(60, 700)))
	audio = AudioManagerScript.new()
	add_child(audio)
	_load_best()
	_build_ui()
	_reset_shards()
	_reset_crawlers()
	camera = Camera2D.new()
	camera.position = Vector2(640, 360)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5.0
	camera.limit_left = 0
	camera.limit_right = int(WORLD_W)
	camera.limit_top = 0
	camera.limit_bottom = 720
	add_child(camera)
	camera.make_current()
	audio.set_music("title")
	queue_redraw()

func _build_ui() -> void:
	hud = CanvasLayer.new()
	add_child(hud)

	hud_label = Label.new()
	hud_label.position = Vector2(28, 20)
	hud_label.add_theme_font_size_override("font_size", 17)
	hud_label.add_theme_color_override("font_color", Color(0.72, 1.0, 0.82))
	hud.add_child(hud_label)

	phase_label = Label.new()
	phase_label.position = Vector2(28, 48)
	phase_label.add_theme_font_size_override("font_size", 13)
	phase_label.add_theme_color_override("font_color", Color(0.18, 1.0, 0.48))
	hud.add_child(phase_label)

	info_label = Label.new()
	info_label.position = Vector2(28, 686)
	info_label.add_theme_font_size_override("font_size", 12)
	info_label.add_theme_color_override("font_color", Color(0.45, 0.58, 0.75, 0.8))
	hud.add_child(info_label)
	_update_info_label()

	toast_label = Label.new()
	toast_label.anchor_left = 0.5
	toast_label.anchor_right = 0.5
	toast_label.offset_left = -250
	toast_label.offset_right = 250
	toast_label.offset_top = 92
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 18)
	toast_label.add_theme_color_override("font_color", Color(1, 0.85, 0.45))
	hud.add_child(toast_label)

func _update_info_label() -> void:
	var snd := "SOUND OFF" if audio != null and audio.muted else "SOUND ON"
	var ability_controls := "[E] OR [SHIFT] PHASE BREACH"
	if emp_unlocked:
		ability_controls = "[E] PHASE BREACH    [SHIFT] FIRE EMP"
	info_label.text = "[M] %s    [P] PAUSE    [R] RESTART    %s" % [snd, ability_controls]

func _load_best() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best_time = float(cfg.get_value("records", "best_time", -1.0))

func _save_best() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("records", "best_time", best_time)
	cfg.save(SAVE_PATH)

func _reset_shards() -> void:
	var positions: Array[Vector2] = [
		Vector2(390, 445), Vector2(735, 365), Vector2(1110, 420), Vector2(1510, 345),
		Vector2(1940, 390), Vector2(2180, 350), Vector2(2780, 410), Vector2(3060, 335)
	]
	match level:
		5:
			positions = [
				Vector2(320, 592), Vector2(610, 472), Vector2(950, 497), Vector2(1200, 442),
				Vector2(1540, 472), Vector2(1860, 402), Vector2(2600, 502), Vector2(3400, 512)
			]
		6:
			positions = [
				Vector2(230, 592), Vector2(704, 392), Vector2(950, 472), Vector2(1170, 402),
				Vector2(1515, 322), Vector2(1810, 352), Vector2(2300, 422), Vector2(3350, 512)
			]
		7:
			positions = [
				Vector2(250, 592), Vector2(750, 442), Vector2(1035, 362), Vector2(1500, 402),
				Vector2(1810, 322), Vector2(2440, 472), Vector2(2890, 402), Vector2(3370, 512)
			]
		8:
			positions = [
				Vector2(250, 592), Vector2(850, 422), Vector2(1170, 542), Vector2(1740, 362),
				Vector2(2100, 332), Vector2(2440, 412), Vector2(2700, 322), Vector2(3370, 302)
			]
		9:
			positions = [
				Vector2(250, 592), Vector2(800, 472), Vector2(1140, 392), Vector2(1660, 442),
				Vector2(1900, 352), Vector2(2450, 402), Vector2(2850, 312), Vector2(3380, 352)
			]
		10:
			positions = [
				Vector2(250, 592), Vector2(500, 472), Vector2(940, 592), Vector2(1200, 422),
						Vector2(1600, 592), Vector2(1900, 392), Vector2(2580, 372), Vector2(3200, 452)
			]
	shards.clear()
	for shard_position in positions:
		shards.append({"pos": shard_position, "got": false})

# Patrolling "crawlers" live in one reality each. Jump on them to stomp.
func _reset_crawlers() -> void:
	crawlers = []
	var defs := [ 
		[0, 1090.0, 1240.0, 620.0],
		[0, 3140.0, 3280.0, 555.0],
		[1, 920.0, 1100.0, 620.0],
		[1, 1700.0, 1900.0, 620.0],
		[1, 2480.0, 2680.0, 620.0],
		[0, 1960.0, 2090.0, 620.0]
	]
	if level == 9:
		defs = [
			[0, 780.0, 875.0, 500.0],
			[0, 1060.0, 1160.0, 420.0],
			[0, 1610.0, 1725.0, 470.0],
			[1, 2010.0, 2110.0, 440.0],
			[1, 2540.0, 2650.0, 520.0],
			[1, 2830.0, 2935.0, 400.0]
		]
	for d in defs:
		crawlers.append({
			"phase": d[0], "x0": d[1], "x1": d[2], "x": (float(d[1]) + float(d[2])) * 0.5,
			"y": d[3], "dir": 1 if randf() > 0.5 else -1, "speed": 70.0, "alive": true, "disabled": 0.0
		})

func _unhandled_input(event: InputEvent) -> void:
	if game_state == "game_over":
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if Rect2(490, 440, 300, 58).has_point(event.position):
				_restart_boss_level()
		elif event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ENTER or event.keycode == KEY_SPACE or event.keycode == KEY_R:
				_restart_boss_level()
			elif event.keycode == KEY_M:
				audio.toggle_mute()
				_update_info_label()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			audio.toggle_mute()
			_update_info_label()
			return
		if game_state == "title":
			if event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
				_start_game()
			return
		if game_state == "won":
			if event.keycode == KEY_ENTER or event.keycode == KEY_R:
				_restart_game()
			return
		if game_state == "paused":
			if event.keycode == KEY_P or event.keycode == KEY_ESCAPE:
				_set_paused(false)
			elif event.keycode == KEY_R:
				_restart_game()
			return
		if event.keycode == KEY_SHIFT:
			if emp_unlocked:
				_fire_emp()
			else:
				_shift_dimension()
		elif event.keycode == KEY_E:
			_shift_dimension()
		elif event.keycode == KEY_SPACE or event.keycode == KEY_W or event.keycode == KEY_UP:
			jump_buffer = 0.14
		elif event.keycode == KEY_P or event.keycode == KEY_ESCAPE:
			_set_paused(true)
		elif event.keycode == KEY_R:
			_restart_game()

func _set_paused(value: bool) -> void:
	game_state = "paused" if value else "playing"
	audio.set_ducked(value)
	audio.play("pause" if value else "resume")
	queue_redraw()

func _start_game() -> void:
	level = 1
	campaign_shards = 0
	_prepare_level()
	game_state = "playing"
	elapsed = 0.0
	audio.play("start")
	audio.set_music("zero")
	_show_toast("THE GRID IS WATCHING. STAY OFF THE NETWORK.")
	queue_redraw()

func _restart_game() -> void:
	level = 1
	campaign_shards = 0
	boss_hp = 3
	boss_hits = 0
	boss_active = false
	phase = 0
	player = Vector2(100, 560)
	velocity = Vector2.ZERO
	checkpoint = player
	checkpoint_index = 0
	collected = 0
	deaths = 0
	air_jumps = MAX_AIR_JUMPS
	exit_unlocked = false
	elapsed = 0
	new_record = false
	particles.clear()
	emp_energy = 100.0
	emp_unlocked = false
	emp_projectiles.clear()
	_prepare_level()
	game_state = "playing"
	flash = 0.5
	audio.set_ducked(false)
	audio.set_music("zero")
	audio.play("start")
	_show_toast("THE GRID IS WATCHING. STAY OFF THE NETWORK.")
	queue_redraw()

func _restart_boss_level() -> void:
	level = 10
	player_health = PLAYER_MAX_HEALTH
	player_invulnerability_timer = 0.0
	elapsed = 0.0
	deaths = 0
	particles.clear()
	_prepare_level()
	game_state = "playing"
	audio.set_ducked(false)
	audio.set_music("zero")
	audio.play("start")
	if camera:
		camera.position = Vector2(640, 360)
	_show_toast("SENTINEL PRIME // ENCOUNTER RESTARTED")
	queue_redraw()

func _prepare_level() -> void:
	# Each sector reuses the hand-crafted route language while adding pressure.
	# The challenge curve is deliberately gentle through 4, then accelerates.
	collected = 0
	total_shards = 8
	exit_unlocked = false
	boss_active = false
	boss_hp = int(BOSS_MAX_HEALTH)
	boss_hits = 0
	boss_health = BOSS_MAX_HEALTH
	boss_phase = 1
	boss_attack_timer = 1.2
	boss_attack_animation = 0.0
	boss_invulnerable = true
	boss_shield = 1.0
	boss_projectiles.clear()
	boss_shockwaves.clear()
	player_health = PLAYER_MAX_HEALTH
	player_invulnerability_timer = 0.0
	portal_open_amount = 0.0
	emp_projectiles.clear()
	emp_cooldown = 0.0
	escape_timer = 55.0 if level == 6 else 0.0
	if level >= 9:
		emp_unlocked = true
		emp_energy = 100.0
	phase = 0
	player = Vector2(100, 560)
	velocity = Vector2.ZERO
	checkpoint = player
	checkpoint_index = 0
	platforms_zero = [
		Rect2(0, 620, 480, 100), Rect2(590, 565, 245, 155),
		Rect2(930, 620, 350, 100), Rect2(1370, 555, 265, 165),
		Rect2(1740, 620, 390, 100), Rect2(2240, 565, 250, 155),
		Rect2(2600, 620, 300, 100), Rect2(3020, 555, 300, 165),
		Rect2(3420, 620, 230, 100), Rect2(330, 490, 125, 18),
		Rect2(1030, 475, 130, 18), Rect2(1870, 470, 135, 18),
		Rect2(2700, 475, 125, 18)
	]
	platforms_echo = [
		Rect2(0, 620, 480, 100), Rect2(520, 520, 245, 200),
		Rect2(840, 620, 330, 100), Rect2(1220, 500, 270, 220),
		Rect2(1580, 620, 400, 100), Rect2(2020, 520, 260, 200),
		Rect2(2390, 620, 360, 100), Rect2(2820, 500, 285, 220),
		Rect2(3200, 620, 450, 100), Rect2(700, 420, 120, 18),
		Rect2(1450, 400, 120, 18), Rect2(2170, 410, 120, 18),
		Rect2(2980, 390, 120, 18)
	]
	hazards_zero = [
		Rect2(970, 588, 70, 32), Rect2(1790, 588, 85, 32),
		Rect2(2640, 588, 75, 32)
	]
	hazards_echo = [
		Rect2(600, 488, 65, 32), Rect2(1260, 468, 70, 32),
		Rect2(2070, 488, 65, 32), Rect2(2860, 468, 70, 32)
	]
	level_name = "THE MACHINE GRID"
	gravity_scale = 1.0
	checkpoints = [
		{"trigger": 1765.0, "pos": Vector2(1760, 620)},
		{"trigger": 2300.0, "pos": Vector2(2300, 565)},
		{"trigger": 3080.0, "pos": Vector2(3080, 555)}
	]
	if level == 5:
		level_name = "THE ROBOT FACTORY"
		platforms_zero = [Rect2(0,620,420,100), Rect2(500,575,260,145), Rect2(850,525,230,195), Rect2(1160,580,220,140), Rect2(1460,500,280,220), Rect2(1830,550,230,170), Rect2(2140,470,260,250), Rect2(2490,530,250,190), Rect2(2820,450,220,270), Rect2(3120,540,530,180), Rect2(680,430,120,18), Rect2(1280,390,115,18), Rect2(1950,390,120,18), Rect2(2670,360,110,18)]
		platforms_echo = [Rect2(0,620,420,100), Rect2(460,500,210,220), Rect2(760,620,250,100), Rect2(1070,470,220,250), Rect2(1370,620,260,100), Rect2(1720,430,180,290), Rect2(1990,580,260,140), Rect2(2320,470,180,250), Rect2(2580,620,260,100), Rect2(2920,500,250,220), Rect2(3250,620,400,100), Rect2(880,390,110,18), Rect2(1520,390,110,18), Rect2(2200,350,120,18), Rect2(2780,390,110,18)]
		hazards_zero = [Rect2(530,543,70,32), Rect2(1185,548,68,32), Rect2(2165,438,80,32), Rect2(3140,508,70,32)]
		hazards_echo = [Rect2(780,588,75,32), Rect2(1740,398,70,32), Rect2(2600,588,75,32), Rect2(2940,468,80,32)]
		checkpoints = [{"trigger":1450,"pos":Vector2(1450,470)}, {"trigger":2360,"pos":Vector2(2360,440)}, {"trigger":3120,"pos":Vector2(3120,510)}]
	elif level == 6:
		level_name = "UNDERGROUND RESISTANCE"
		platforms_zero = [Rect2(0,620,520,100), Rect2(610,560,170,160), Rect2(870,500,150,220), Rect2(1120,430,180,290), Rect2(1400,560,150,160), Rect2(1650,500,180,220), Rect2(1930,440,170,280), Rect2(2210,560,160,160), Rect2(2480,500,180,220), Rect2(2760,420,170,300), Rect2(3030,540,620,180), Rect2(680,420,100,18), Rect2(1250,330,100,18), Rect2(1780,380,110,18), Rect2(2870,330,100,18)]
		platforms_echo = [Rect2(0,620,420,100), Rect2(520,490,180,230), Rect2(800,620,220,100), Rect2(1110,530,150,190), Rect2(1360,470,180,250), Rect2(1640,620,210,100), Rect2(1940,520,160,200), Rect2(2190,450,190,270), Rect2(2490,620,200,100), Rect2(2780,520,170,200), Rect2(3070,440,180,280), Rect2(3370,540,280,180), Rect2(900,400,100,18), Rect2(1500,350,110,18), Rect2(2320,330,100,18), Rect2(3200,360,110,18)]
		hazards_zero = [Rect2(720,528,60,32), Rect2(1430,528,55,32), Rect2(2240,528,70,32), Rect2(3060,508,80,32)]
		hazards_echo = [Rect2(560,458,60,32), Rect2(1980,488,65,32), Rect2(2810,488,60,32), Rect2(3100,408,70,32)]
		checkpoints = [{"trigger":1350,"pos":Vector2(1510,560)}, {"trigger":2190,"pos":Vector2(2340,560)}, {"trigger":3030,"pos":Vector2(3360,540)}]
	elif level == 7:
		level_name = "THE DIGITAL VOID"
		platforms_zero = [Rect2(0,620,300,100), Rect2(430,550,140,170), Rect2(680,470,150,250), Rect2(930,390,150,330), Rect2(1190,510,130,210), Rect2(1450,430,150,290), Rect2(1720,350,140,370), Rect2(1980,470,150,250), Rect2(2250,390,150,330), Rect2(2510,510,140,210), Rect2(2780,430,150,290), Rect2(3050,350,160,370), Rect2(3320,540,330,180)]
		platforms_echo = [Rect2(0,620,300,100), Rect2(360,480,130,240), Rect2(590,340,120,380), Rect2(820,560,140,160), Rect2(1070,400,130,320), Rect2(1320,300,120,420), Rect2(1580,520,130,200), Rect2(1840,380,130,340), Rect2(2100,280,120,440), Rect2(2360,500,140,220), Rect2(2640,360,130,360), Rect2(2920,480,130,240), Rect2(3200,320,150,400), Rect2(3420,560,230,160)]
		hazards_zero = [Rect2(930,358,70,32), Rect2(1720,318,70,32), Rect2(2780,398,70,32)]
		hazards_echo = [Rect2(590,308,60,32), Rect2(2100,248,60,32), Rect2(3200,288,70,32)]
		checkpoints = [{"trigger":1280,"pos":Vector2(1280,470)}, {"trigger":2100,"pos":Vector2(2100,250)}, {"trigger":3000,"pos":Vector2(3000,320)}]
	elif level == 8:
		level_name = "THE MACHINE KINGDOM"
		platforms_zero = [Rect2(0,620,380,100), Rect2(480,530,220,190), Rect2(800,450,180,270), Rect2(1080,570,220,150), Rect2(1400,480,180,240), Rect2(1680,390,210,330), Rect2(2000,530,230,190), Rect2(2320,440,180,280), Rect2(2600,350,210,370), Rect2(2920,500,180,220), Rect2(3200,400,450,320), Rect2(620,360,110,18), Rect2(1200,400,120,18), Rect2(2140,370,110,18), Rect2(3000,310,120,18)]
		platforms_echo = [Rect2(0,620,380,100), Rect2(430,430,170,290), Rect2(700,540,180,180), Rect2(980,350,150,370), Rect2(1230,520,180,200), Rect2(1510,400,160,320), Rect2(1780,530,180,190), Rect2(2060,360,170,360), Rect2(2330,500,180,220), Rect2(2620,410,160,310), Rect2(2900,520,220,200), Rect2(3200,330,450,390), Rect2(800,330,110,18), Rect2(1380,310,110,18), Rect2(2430,330,110,18), Rect2(3040,240,110,18)]
		hazards_zero = [Rect2(520,498,70,32), Rect2(1420,448,70,32), Rect2(2330,408,70,32), Rect2(3220,368,80,32)]
		hazards_echo = [Rect2(740,508,70,32), Rect2(1800,498,70,32), Rect2(2640,378,70,32), Rect2(3260,298,80,32)]
		checkpoints = [{"trigger":1300,"pos":Vector2(1300,540)}, {"trigger":2150,"pos":Vector2(2150,500)}, {"trigger":3000,"pos":Vector2(3000,470)}]
	elif level == 9:
		level_name = "SENTINEL'S CORE"
		emp_energy = 100.0
		emp_unlocked = true
		platforms_zero = [Rect2(0,620,360,100), Rect2(460,560,180,160), Rect2(740,500,180,220), Rect2(1020,420,180,300), Rect2(1300,560,180,160), Rect2(1580,470,180,250), Rect2(1860,380,180,340), Rect2(2140,520,180,200), Rect2(2420,430,180,290), Rect2(2700,340,180,380), Rect2(2980,520,180,200), Rect2(3260,440,390,280), Rect2(580,410,110,18), Rect2(1160,320,110,18), Rect2(2020,280,110,18), Rect2(2840,250,110,18)]
		platforms_echo = [Rect2(0,620,360,100), Rect2(400,480,160,240), Rect2(650,620,180,100), Rect2(920,400,160,320), Rect2(1170,540,170,180), Rect2(1440,360,160,360), Rect2(1700,620,180,100), Rect2(1980,440,170,280), Rect2(2260,330,160,390), Rect2(2520,520,170,200), Rect2(2800,400,170,320), Rect2(3080,560,180,160), Rect2(3370,380,280,340), Rect2(760,300,110,18), Rect2(1320,260,110,18), Rect2(2160,240,110,18), Rect2(2920,300,110,18)]
		hazards_zero = [Rect2(480,528,80,32), Rect2(1320,528,80,32), Rect2(2160,488,80,32), Rect2(3000,488,80,32)]
		hazards_echo = [Rect2(680,588,70,32), Rect2(1460,328,70,32), Rect2(2280,298,70,32), Rect2(3100,528,70,32)]
		checkpoints = [{"trigger":1250,"pos":Vector2(1450,560)}, {"trigger":2070,"pos":Vector2(2280,520)}, {"trigger":2960,"pos":Vector2(3100,520)}]
	elif level == 10:
		level_name = "FINAL JUDGMENT"
		emp_unlocked = true
		platforms_zero = [Rect2(0,620,300,100), Rect2(380,560,300,160), Rect2(780,620,260,100), Rect2(1120,540,220,180), Rect2(1440,620,260,100), Rect2(1780,500,220,220), Rect2(2100,620,260,100), Rect2(2450,520,230,200), Rect2(2780,620,270,100), Rect2(3140,555,510,165), Rect2(3260,470,180,18), Rect2(3480,430,140,18)]
		platforms_echo = [Rect2(0,620,300,100), Rect2(380,500,220,220), Rect2(700,620,260,100), Rect2(1060,450,220,270), Rect2(1380,620,260,100), Rect2(1740,420,220,300), Rect2(2060,620,260,100), Rect2(2380,400,220,320), Rect2(2700,620,260,100), Rect2(3060,480,590,240), Rect2(3220,390,180,18), Rect2(3460,350,140,18)]
		hazards_zero = [Rect2(820,588,80,32), Rect2(1460,588,80,32), Rect2(2460,488,80,32)]
		hazards_echo = [Rect2(720,588,80,32), Rect2(1760,388,80,32), Rect2(2400,368,80,32)]
		checkpoints = [{"trigger":1500,"pos":Vector2(1500,590)}, {"trigger":2350,"pos":Vector2(2350,490)}, {"trigger":3050,"pos":Vector2(3050,590)}]
	if level >= 5 and level != 9:
		var extra := level - 4
		for i in range(extra):
			var x := 760.0 + float(i) * 430.0
			hazards_zero.append(Rect2(x, 588, 48.0 + level * 2.0, 32))
	if level != 9:
		var extra := maxi(0, level - 4)
		for i in range(extra):
			var x := 760.0 + float(i) * 430.0
			if i % 2 == 0:
				hazards_zero.append(Rect2(x, 588, 48.0 + level * 2.0, 32))
			else:
				hazards_echo.append(Rect2(x, 488, 48.0 + level * 2.0, 32))
	_reset_shards()
	_reset_crawlers()
	var speed_scale := 1.0 + maxf(0, level - 4) * 0.11
	for crawler in crawlers:
		crawler["speed"] = 70.0 * speed_scale
	if level >= 7 and level != 9:
		crawlers.append({"phase": level % 2, "x0": 2850.0, "x1": 3020.0,
			"x": 2935.0, "y": 500.0, "dir": 1, "speed": 95.0 * speed_scale, "alive": true, "disabled": 0.0})
	if level == 10:
		# Arena approach is intentionally clear enough to read the boss pattern.
		hazards_zero.append(Rect2(3130, 588, 55, 32))
		hazards_echo.append(Rect2(3130, 468, 55, 32))
	queue_redraw()

func _advance_level() -> void:
	if level >= 10:
		return
	level += 1
	_prepare_level()
	flash = 0.65
	shake = 9.0
	audio.play("unlock")
	audio.set_music("zero")
	_show_toast("SECTOR %02d UNSEALED" % level)
	_update_info_label()
	if camera:
		camera.position = Vector2(640, 360)
	if level == 9:
		_show_toast("EMP ELEMENT ACQUIRED  //  [SHIFT] FIRE  //  [E] BREACH REALITY")
	queue_redraw()

func _body_rect() -> Rect2:
	return Rect2(player.x - PLAYER_W * 0.5, player.y - PLAYER_H, PLAYER_W, PLAYER_H)

func _fire_emp() -> void:
	if not emp_unlocked:
		_show_toast("EMP ELEMENT NOT FOUND — EXPLORE SENTINEL'S CORE")
		return
	if level == 10 and boss_health <= 0:
		_show_toast("SENTINEL PRIME DEFEATED — ENTER THE OPEN PORTAL")
		return
	if emp_cooldown > 0 or emp_energy < 20:
		_show_toast("EMP RECHARGING")
		return
	emp_energy -= 20.0
	emp_cooldown = 0.85
	var shot_origin := player + Vector2(0, -30)
	var shot_direction := Vector2(facing, 0)
	if level == 10 and boss_active:
		shot_direction = (BOSS_CHEST_CENTER - shot_origin).normalized()
		facing = int(signf(shot_direction.x))
	emp_projectiles.append({
		"p": shot_origin + shot_direction * 18,
		"v": shot_direction * 760,
		"life": 1.5
	})
	audio.play("emp_fire", 1.0, -2.0)
	_burst(shot_origin + shot_direction * 20, Color(0.15, 0.78, 1.0), 12)

func _shift_dimension() -> void:
	if shift_cooldown > 0:
		return
	var next_phase := 1 - phase
	var box := _body_rect()
	for p in _platforms(next_phase):
		if box.intersects(p):
			_show_toast("REALITY COLLISION — SHIFT BLOCKED")
			audio.play("blocked")
			shake = 3.0
			return
	phase = next_phase
	var shift_message := "REALITY " + ("ZERO" if phase == 0 else "ECHO")
	if level == 10 and boss_active and absf(player.x - 3330.0) < 235.0:
		if boss_phase == 3:
			shift_message += "  //  EXPOSED CORE: FIRE EMP WITH [SHIFT]"
		elif boss_phase == 4:
			shift_message += "  //  FINAL PHASE: TIME THE EMP STRIKE"
		elif boss_invulnerable:
			shift_message += "  //  SENTINEL SHIELD ACTIVE"
		else:
			shift_message += "  //  SHIELD OPEN: FIRE EMP WITH [SHIFT]"
	shift_cooldown = 0.22
	flash = 0.22
	shake = 5.0
	audio.play("shift_echo" if phase == 1 else "shift_zero")
	audio.set_music("echo" if phase == 1 else "zero")
	_burst(player + Vector2(0, -PLAYER_H * 0.5), _accent(), 20)
	_show_toast(shift_message)
	queue_redraw()

func _platforms(which: int) -> Array[Rect2]:
	return platforms_zero if which == 0 else platforms_echo

func _exit_surface_y(which: int) -> float:
	var surface_y := VIEW_H
	for platform in _platforms(which):
		if EXIT_PORTAL_X >= platform.position.x + PLAYER_W * 0.5 and EXIT_PORTAL_X <= platform.end.x - PLAYER_W * 0.5:
			surface_y = minf(surface_y, platform.position.y)
	return surface_y

func _is_at_exit_portal() -> bool:
	var surface_y := _exit_surface_y(phase)
	return grounded and absf(player.y - surface_y) <= 2.0 and absf(player.x - EXIT_PORTAL_X) <= EXIT_PORTAL_HALF_WIDTH

func _hazards(which: int) -> Array[Rect2]:
	return hazards_zero if which == 0 else hazards_echo

func _accent() -> Color:
	return Color(0.18, 1.0, 0.48) if phase == 0 else Color(0.0, 0.78, 0.92)

func _show_toast(message: String) -> void:
	toast_label.text = message
	toast_timer = 2.6

func _burst(at: Vector2, tint: Color, amount: int) -> void:
	for i in range(amount):
		var a := randf() * TAU
		var speed := randf_range(70, 330)
		particles.append({
			"p": at, "v": Vector2(cos(a), sin(a)) * speed,
			"life": randf_range(0.25, 0.8), "max": 0.8,
			"color": tint, "size": randf_range(2, 5)
		})

func _dust(at: Vector2, amount: int) -> void:
	for i in range(amount):
		var dir := -1.0 if randf() > 0.5 else 1.0
		particles.append({
			"p": at, "v": Vector2(dir * randf_range(20, 90), randf_range(-45, -5)),
			"life": randf_range(0.2, 0.45), "max": 0.45,
			"color": Color(0.6, 0.75, 0.9), "size": randf_range(1.5, 3.0)
		})

func _update_particles(delta: float) -> void:
	for i in range(particles.size() - 1, -1, -1):
		particles[i]["life"] -= delta
		particles[i]["p"] += particles[i]["v"] * delta
		particles[i]["v"] *= 0.97
		if particles[i]["life"] <= 0:
			particles.remove_at(i)

func _update_motes(delta: float) -> void:
	for i in range(motes.size()):
		var m := motes[i]
		m.y -= (10.0 + float(i % 7) * 2.0) * delta
		m.x += sin(hazard_phase * 0.6 + float(i)) * 6.0 * delta
		if m.y < 30:
			m.y = 700
		motes[i] = m

func _physics_process(delta: float) -> void:
	hazard_phase += delta
	portal_open_amount = move_toward(portal_open_amount,
		1.0 if level == 10 and boss_health <= 0 else 0.0, delta * 1.5)
	toast_timer = maxf(0, toast_timer - delta)
	toast_label.modulate.a = clampf(toast_timer / 0.5, 0.0, 1.0)
	_update_motes(delta)

	if game_state != "playing":
		if game_state != "paused":
			_update_particles(delta)
		if camera:
			camera.offset = Vector2.ZERO
		queue_redraw()
		return

	elapsed += delta
	shift_cooldown = maxf(0, shift_cooldown - delta)
	emp_cooldown = maxf(0, emp_cooldown - delta)
	player_invulnerability_timer = maxf(0.0, player_invulnerability_timer - delta)
	boss_attack_animation = maxf(0.0, boss_attack_animation - delta)
	emp_energy = minf(100.0, emp_energy + 7.0 * delta)
	if level == 6:
		escape_timer = maxf(0.0, escape_timer - delta)
		if escape_timer <= 0:
			_die()
	if emp_energy >= 20.0 and emp_recharge_ready:
		emp_recharge_ready = false
		audio.play("emp_recharge", 1.0, -4)
	elif emp_energy < 20.0:
		emp_recharge_ready = true
	flash = maxf(0, flash - delta)
	shake = move_toward(shake, 0, 25 * delta)
	jump_buffer = maxf(0, jump_buffer - delta)
	coyote = maxf(0, coyote - delta)
	portal_msg_cd = maxf(0, portal_msg_cd - delta)
	squash = move_toward(squash, 0, 3.5 * delta)

	var direction := Input.get_axis("ui_left", "ui_right")
	if Input.is_key_pressed(KEY_A):
		direction -= 1
	if Input.is_key_pressed(KEY_D):
		direction += 1
	direction = clampf(direction, -1, 1)
	if direction != 0:
		facing = int(sign(direction))
	velocity.x = move_toward(velocity.x, direction * MOVE_SPEED, 2100 * delta)
	if level == 5 and grounded:
		player.x += 55.0 * delta

	var jump_held := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	if grounded:
		coyote = 0.11
		air_jumps = MAX_AIR_JUMPS
	if jump_buffer > 0 and coyote <= 0 and air_jumps > 0:
		# Double jump: a second, slightly weaker jump in mid-air.
		velocity.y = DOUBLE_JUMP_SPEED
		air_jumps -= 1
		jumping = true
		jump_buffer = 0
		squash = -0.4
		audio.play("jump", 1.45, -2.0)
		_burst(player + Vector2(0, -4), _accent(), 14)
		_dust(player, 6)
	elif jump_buffer > 0 and coyote > 0:
		velocity.y = JUMP_SPEED
		grounded = false
		jumping = true
		coyote = 0
		jump_buffer = 0
		squash = -0.5
		audio.play_varied("jump", -3.0)
		_burst(player + Vector2(0, -PLAYER_H), _accent(), 7)
	# Variable jump height: release early for a short hop.
	if jumping and not jump_held and velocity.y < JUMP_SPEED * 0.45:
		velocity.y = JUMP_SPEED * 0.45

	var in_void_gravity_zone := level == 7 and player.x >= DIGITAL_VOID_GRAVITY_START and player.x < DIGITAL_VOID_GRAVITY_END
	var applied_gravity := GRAVITY * gravity_scale
	if in_void_gravity_zone:
		applied_gravity = DIGITAL_VOID_GRAVITY
		velocity.y = maxf(velocity.y, DIGITAL_VOID_MAX_RISE_SPEED)
	velocity.y += applied_gravity * delta
	if in_void_gravity_zone:
		velocity.y = maxf(velocity.y, DIGITAL_VOID_MAX_RISE_SPEED)
	velocity.y = minf(velocity.y, 1050)

	# Horizontal movement, with solid walls
	player.x += velocity.x * delta
	player.x = clampf(player.x, 15, WORLD_W - 15)
	var body := _body_rect()
	for p in _platforms(phase):
		if body.intersects(p) and player.y > p.position.y + 8.0:
			if player.x < p.get_center().x:
				player.x = p.position.x - PLAYER_W * 0.5
			else:
				player.x = p.end.x + PLAYER_W * 0.5
			velocity.x = 0
			body = _body_rect()

	# Vertical movement and platform landing
	var fall_speed := velocity.y
	var old_bottom := player.y
	var was_grounded := grounded
	player.y += velocity.y * delta
	if level == 7 and player.y < PLAYER_H + 12.0:
		player.y = PLAYER_H + 12.0
		if velocity.y < 0:
			velocity.y = 0
	grounded = false
	body = _body_rect()
	for p in _platforms(phase):
		if body.intersects(p):
			if velocity.y >= 0 and old_bottom <= p.position.y + 8:
				player.y = p.position.y
				velocity.y = 0
				grounded = true
				body.position.y = player.y - PLAYER_H
			elif velocity.y < 0:
				player.y = p.end.y + PLAYER_H
				velocity.y = 0
				body.position.y = player.y - PLAYER_H
	if grounded:
		jumping = false
		if not was_grounded and fall_speed > 260:
			audio.play_varied("land", -2.0)
			squash = clampf(fall_speed / 900.0, 0.2, 0.9)
			_dust(player, 6)

	# Footsteps and run animation
	if grounded and absf(velocity.x) > 120:
		run_phase += absf(velocity.x) * delta * 0.045
		step_timer -= delta
		if step_timer <= 0:
			step_timer = 0.27
			audio.play_varied("step", -6.0)
			_dust(player, 1)
	else:
		step_timer = 0.0

	# Crawlers patrol
	for c in crawlers:
		if c.has("disabled") and float(c["disabled"]) > 0:
			c["disabled"] = float(c["disabled"]) - delta
			continue
		if not c["alive"]:
			continue
		c["x"] += c["dir"] * c["speed"] * delta
		if c["x"] > c["x1"]:
			c["x"] = c["x1"]
			c["dir"] = -1
		elif c["x"] < c["x0"]:
			c["x"] = c["x0"]
			c["dir"] = 1

	_update_emp(delta)
	_update_boss(delta)
	if game_state != "playing":
		return

	if _check_hazards(old_bottom):
		return

	# Fall recovery
	if player.y > 850:
		_die()
		return

	# Checkpoints
	if checkpoint_index < checkpoints.size():
		var cp: Dictionary = checkpoints[checkpoint_index]
		if player.x > float(cp["trigger"]):
			var cp_pos: Vector2 = cp["pos"]
			checkpoint = cp_pos
			checkpoint_index += 1
			_show_toast("CHECKPOINT REACHED")
			audio.play("checkpoint")
			_burst(cp_pos, Color(1, 0.8, 0.35), 28)

	# Collect memory fragments
	for i in range(shards.size()):
		if not shards[i]["got"]:
			if player.distance_to(shards[i]["pos"]) < 42:
				shards[i]["got"] = true
				collected += 1
				audio.play("shard", 0.9 + float(collected) * 0.04)
				_burst(shards[i]["pos"], Color(1, 0.83, 0.35), 18)
				_show_toast("DATA FRAGMENT RECOVERED  %02d/%02d" % [collected, total_shards])
				if collected >= total_shards:
					audio.play("unlock")
					_show_toast("ALL DATA RECOVERED — THE EXIT GATE IS OPEN")
	exit_unlocked = collected >= total_shards if level < 10 else boss_hp <= 0

	# Level 10 replaces the shard gate with the Cyber Warden encounter.
	if level == 10 and player.x > 3020 and boss_health > 0:
		boss_active = true
	# Exit / sector transition
	var at_exit := player.x > 3470.0 if level < 5 else _is_at_exit_portal()
	if level == 10 and player.x > EXIT_PORTAL_X - EXIT_PORTAL_HALF_WIDTH and boss_hp > 0:
		player.x = EXIT_PORTAL_X - EXIT_PORTAL_HALF_WIDTH - 10.0
		velocity.x = 0
		if portal_msg_cd <= 0:
			portal_msg_cd = 2.0
			_show_toast("SENTINEL PRIME BLOCKS THE EXIT — BREACH ITS PHASE")
	elif level == 10 and boss_hp <= 0 and portal_open_amount < 1.0 and player.x > EXIT_PORTAL_X - EXIT_PORTAL_HALF_WIDTH - 10.0:
		player.x = EXIT_PORTAL_X - EXIT_PORTAL_HALF_WIDTH - 10.0
		velocity.x = 0
	elif at_exit:
		if level < 10 and exit_unlocked:
			_advance_level()
		elif level == 10 and boss_hp <= 0 and portal_open_amount >= 1.0:
			_win()
		elif portal_msg_cd <= 0:
			portal_msg_cd = 2.5
			audio.play("blocked")
			_show_toast("GATE SEALED — %d DATA FRAGMENTS MISSING" % (total_shards - collected))

	_update_particles(delta)

	if camera:
		camera.position.x = lerpf(camera.position.x, clampf(player.x + 180, 640, WORLD_W - 640), 1.0 - exp(-4.5 * delta))
		camera.position.y = lerpf(camera.position.y, 360, 1.0 - exp(-3.0 * delta))
		if shake > 0.1:
			camera.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
		else:
			camera.offset = Vector2.ZERO
	var emp_text := "EMP: " + ("LOCKED" if not emp_unlocked else str(int(emp_energy)) + "%")
	var timer_text := ""
	if level == 6:
		timer_text = "  //  ESCAPE " + str(int(ceil(escape_timer))) + "s"
	hud_label.text = "LEVEL %02d / 10  //  %s  //  DATA %02d / %02d  //  %s  //  FALLS %d  //  %s%s" % [level, level_name, collected, total_shards, _time_string(elapsed), deaths, emp_text, timer_text]
	var breach_control := "[E] / [SHIFT] BREACH"
	var emp_control := ""
	if emp_unlocked:
		breach_control = "[E] BREACH"
		emp_control = "     [SHIFT] EMP"
	phase_label.text = "REALITY " + ("ZERO" if phase == 0 else "ECHO") + "     %s%s" % [breach_control, emp_control]
	phase_label.add_theme_color_override("font_color", _accent())
	queue_redraw()

func _update_emp(delta: float) -> void:
	for i in range(emp_projectiles.size() - 1, -1, -1):
		var shot: Dictionary = emp_projectiles[i]
		shot["p"] += shot["v"] * delta
		shot["life"] -= delta
		var hit_box := Rect2(shot["p"].x - 18, shot["p"].y - 18, 36, 36)

		for c in crawlers:
			if c["alive"] and c["phase"] == phase:
				var cb := Rect2(float(c["x"]) - 18, float(c["y"]) - 40, 36, 40)
				if hit_box.intersects(cb):
					c["disabled"] = 5.0
					_burst(Vector2(float(c["x"]), float(c["y"]) - 20), Color(0.18, 0.82, 1), 26)
					audio.play("blocked", 1.4, -3)
					shot["life"] = 0
					_show_toast("ANDROID DISABLED")
					break

		if level == 10 and boss_active and boss_health > 0:
			if hit_box.intersects(BOSS_CHEST_HITBOX):
				shot["life"] = 0
				if boss_phase == 3 and boss_shield > 0:
					boss_shield = 0.0
					boss_invulnerable = false
					_burst(BOSS_CHEST_CENTER, Color(0.15, 0.85, 1), 38)
					audio.play("emp_impact", 1.0, -1)
					_show_toast("SENTINEL SHIELD DISABLED — CORE EXPOSED")
				elif boss_invulnerable:
					_burst(BOSS_CHEST_CENTER, Color(1, 0.35, 0.18), 18)
					_show_toast("EMP DEFLECTED — WAIT FOR THE SHIELD OPENING")
				elif boss_phase == 3:
					_apply_boss_damage(12.0)
					_burst(BOSS_CHEST_CENTER, Color(0.15, 0.85, 1), 38)
					audio.play("emp_impact", 1.0, -1)
					_show_toast("EXPOSED CORE STRUCK")
				elif boss_phase == 4:
					_apply_boss_damage(14.0)
					_burst(BOSS_CHEST_CENTER, Color(0.15, 0.85, 1), 44)
					audio.play("emp_impact", 1.0, -1)
					_show_toast("FINAL ARMOUR BREACHED")
				elif boss_phase == 2:
					_apply_boss_damage(8.0)
					_burst(BOSS_CHEST_CENTER, Color(0.15, 0.85, 1), 32)
					audio.play("emp_impact", 1.0, -1)
					_show_toast("ARMOUR FRACTURE")
				elif boss_phase == 1:
					_apply_boss_damage(5.0)
					_burst(BOSS_CHEST_CENTER, Color(0.35, 0.55, 1), 20)
					audio.play("emp_impact", 1.0, -3)
					_show_toast("SENTINEL ARMOUR — EMP DAMAGE")

		if shot["life"] <= 0 or absf(shot["p"].x - player.x) > 1600:
			emp_projectiles.remove_at(i)
	if level == 10 and boss_health <= 0:
		emp_projectiles.clear()

func _update_boss(delta: float) -> void:
	if level != 10 or not boss_active:
		return
	if boss_health <= 0:
		_defeat_boss()
		return
	if boss_health > 75:
		boss_phase = 1
		boss_shield = 1.0 if fposmod(hazard_phase, 3.2) >= 0.75 else 0.0
		boss_invulnerable = boss_shield > 0
	elif boss_health > 50:
		boss_phase = 2
		boss_shield = 1.0 if fposmod(hazard_phase, 2.6) >= 0.7 else 0.0
		boss_invulnerable = boss_shield > 0
	elif boss_health > 25:
		if boss_phase != 3:
			boss_shield = 1.0
		boss_phase = 3
		boss_invulnerable = boss_shield > 0
	else:
		boss_phase = 4
		boss_shield = 0.0
		boss_invulnerable = false

	boss_attack_timer -= delta
	if boss_attack_timer <= 0:
		boss_attack_animation = 0.42
		boss_attack_timer = 2.2 if boss_phase == 1 else (1.55 if boss_phase == 2 else (1.15 if boss_phase == 3 else 0.82))
		if boss_phase >= 2:
			var dir: float = signf(player.x - 3330.0)
			boss_projectiles.append({
				"p": Vector2(3330, 430),
				"v": Vector2(dir * (380.0 + boss_phase * 45), -80.0 - boss_phase * 15),
				"life": 3.5
			})
		if boss_phase >= 3:
			boss_shockwaves.append({"x":3330.0, "y":555.0, "life":1.4, "dir":-1})
			boss_shockwaves.append({"x":3330.0, "y":555.0, "life":1.4, "dir":1})

	for i in range(boss_projectiles.size() - 1, -1, -1):
		var orb: Dictionary = boss_projectiles[i]
		orb["p"] += orb["v"] * delta
		orb["v"].y += 420.0 * delta
		orb["life"] -= delta
		if Rect2(orb["p"].x - 12, orb["p"].y - 12, 24, 24).intersects(_body_rect()):
			_damage_player(24.0)
			if game_state != "playing":
				return
			boss_projectiles.remove_at(i)
			continue
		if orb["life"] <= 0:
			boss_projectiles.remove_at(i)

	for i in range(boss_shockwaves.size() - 1, -1, -1):
		var wave: Dictionary = boss_shockwaves[i]
		wave["x"] += float(wave["dir"]) * (230.0 + boss_phase * 35) * delta
		wave["life"] -= delta
		if absf(player.x - float(wave["x"])) < 28 and absf(player.y - 555) < 90:
			_damage_player(18.0)
			if game_state != "playing":
				return
			boss_shockwaves.remove_at(i)
			continue
		if wave["life"] <= 0:
			boss_shockwaves.remove_at(i)

func _apply_boss_damage(amount: float) -> void:
	boss_health = clampf(boss_health - amount, 0.0, BOSS_MAX_HEALTH)
	boss_hp = int(ceil(boss_health))
	if boss_health <= 0:
		_defeat_boss()

func _defeat_boss() -> void:
	boss_health = 0.0
	boss_hp = 0
	exit_unlocked = true
	boss_active = false
	boss_projectiles.clear()
	boss_shockwaves.clear()
	boss_attack_animation = 0.0
	portal_open_amount = maxf(portal_open_amount, 0.05)
	_burst(BOSS_CHEST_CENTER, Color(0.2, 1.0, 0.82), 72)
	audio.play("emp_impact", 1.2, -2.0)
	_show_toast("SENTINEL PRIME DEFEATED — PORTAL OPENING")

func _damage_player(amount: float) -> void:
	if game_state != "playing" or player_invulnerability_timer > 0.0:
		return
	player_health = maxf(0.0, player_health - amount)
	player_invulnerability_timer = 0.9
	flash = 0.4
	shake = 9.0
	audio.play("blocked", 0.9, -2.0)
	_burst(player + Vector2(0, -PLAYER_H * 0.5), Color(1.0, 0.18, 0.28), 22)
	if player_health <= 0.0:
		game_state = "game_over"
		boss_active = false
		exit_unlocked = false
		boss_projectiles.clear()
		boss_shockwaves.clear()
		emp_projectiles.clear()
		portal_open_amount = 0.0
		audio.set_music("zero")
		_show_toast("VITALS DEPLETED")
		queue_redraw()

# Returns true if the player died this frame.
func _check_hazards(old_bottom: float) -> bool:
	var feet_box := Rect2(player.x - 14, player.y - PLAYER_H + 8, 28, PLAYER_H - 8)
	for h in _hazards(phase):
		if feet_box.intersects(h):
			_die()
			return true
	for c in crawlers:
		if c.has("disabled") and float(c["disabled"]) > 0:
			continue
		if not c["alive"] or c["phase"] != phase:
			continue
		var cb := Rect2(float(c["x"]) - 14.0, float(c["y"]) - 20.0, 28.0, 20.0)
		if feet_box.intersects(cb):
			if velocity.y > 80.0 and old_bottom <= cb.position.y + 10.0:
				c["alive"] = false
				air_jumps = MAX_AIR_JUMPS
				velocity.y = -430.0
				grounded = false
				jumping = false
				shake = 4.0
				audio.play_varied("stomp")
				_burst(Vector2(float(c["x"]), float(c["y"]) - 10.0), Color(1, 0.3, 0.5), 16)
			else:
				_die()
				return true
	return false

func _win() -> void:
	game_state = "won"
	boss_active = false
	boss_projectiles.clear()
	boss_shockwaves.clear()
	emp_projectiles.clear()
	new_record = best_time < 0 or elapsed < best_time
	if new_record:
		best_time = elapsed
		_save_best()
	audio.play("win")
	audio.set_music("won")
	_burst(player, Color(0.4, 1, 0.8), 80)

func _time_string(t: float) -> String:
	var secs := int(t)
	return "%02d:%02d" % [int(secs / 60.0), secs % 60]

func _rank() -> String:
	if deaths <= 1 and elapsed <= 75.0:
		return "S"
	if deaths <= 4 and elapsed <= 110.0:
		return "A"
	if elapsed <= 180.0:
		return "B"
	return "C"

func _die() -> void:
	deaths += 1
	player = checkpoint
	velocity = Vector2.ZERO
	phase = 0
	if level == 6:
		escape_timer = 55.0
	flash = 0.45
	shake = 12
	audio.play("death")
	audio.set_music("zero")
	_burst(player, Color(1, 0.25, 0.35), 24)
	_show_toast("SIGNAL LOST — RESTORING LAST ANCHOR")
	queue_redraw()

func _draw() -> void:
	var accent := _accent()
	var cam_x := camera.position.x if camera else 640.0
	var par := cam_x * 0.35
	# Deep space sky
	draw_rect(Rect2(-1000, -1000, WORLD_W + 2000, 2500), Color(0.012, 0.016, 0.043))
	# Distant skyline with parallax
	for i in range(25):
		var bx := float(i) * 225.0 - 700.0 + par
		var bh := 120.0 + float((i * 47) % 190)
		var col := Color(0.018, 0.075, 0.045) if phase == 0 else Color(0.012, 0.045, 0.075)
		draw_rect(Rect2(bx, 620 - bh, 145, bh), col)
		for wy in range(3, int(bh / 24)):
			for wx in range(2, 6):
				if (wx * 7 + wy * 11 + i) % 4 != 0:
					var wc := Color(0.12, 0.72, 0.30, 0.48) if phase == 0 else Color(0.05, 0.55, 0.78, 0.55)
					draw_rect(Rect2(bx + wx * 19, 620 - bh + wy * 24, 5, 9), wc)

	# Stars
	for s in stars:
		var twinkle := 0.35 + 0.25 * sin(hazard_phase * 2 + s.x)
		draw_circle(s, 1.2, Color(0.65, 0.82, 1, twinkle))

	# Digital rain: animated streams of code falling through the skyline.
	# Each stream is deterministic, so the simulation feels dense without
	# allocating particles every frame.
	for col in range(58):
		var rx := float(col) * 68.0 + float((col * 37) % 23)
		var stream_speed := 75.0 + float((col * 19) % 95)
		var head_y := fposmod(hazard_phase * stream_speed + float(col * 83), 820.0) - 80.0
		var stream_len := 5 + (col % 7)
		for glyph in range(stream_len):
			var gy := head_y - float(glyph) * 19.0
			var alpha := 0.72 - float(glyph) * (0.62 / float(stream_len))
			var gx := rx + par * 0.18
			var code := "1" if (col + glyph + int(hazard_phase * 3.0)) % 2 == 0 else "0"
			draw_string(ThemeDB.fallback_font, Vector2(gx, gy), code,
				HORIZONTAL_ALIGNMENT_LEFT, 12, 12,
				Color(0.18, 1.0, 0.42, alpha * (0.75 if phase == 0 else 0.45)))
		draw_line(Vector2(rx + par * 0.18, head_y - float(stream_len) * 19.0),
			Vector2(rx + par * 0.18, head_y), Color(0.08, 0.8, 0.3, 0.08), 1)

	if level == 9:
		_draw_reactor_environment()

	# Horizon glow
	draw_rect(Rect2(0, 612, WORLD_W, 3), Color(accent.r, accent.g, accent.b, 0.5))
	for k in range(5):
		draw_rect(Rect2(0, 615 + k * 3, WORLD_W, 1), Color(accent.r, accent.g, accent.b, 0.10 - k * 0.015))

	# Drifting motes
	for m in motes:
		if absf(m.x - cam_x) < 700:
			draw_circle(m, 1.5, Color(accent.r, accent.g, accent.b, 0.22))

	# Inactive reality ghost geometry
	var inactive := _platforms(1 - phase)
	for p in inactive:
		draw_rect(p, Color(0.42, 0.5, 0.7, 0.045))
		draw_rect(Rect2(p.position.x, p.position.y, p.size.x, 2), Color(0.55, 0.68, 0.9, 0.16))
	for h in _hazards(1 - phase):
		draw_rect(h, Color(1, 0.2, 0.36, 0.07))

	# Active platforms
	for p in _platforms(phase):
		var base := Color(0.045, 0.09, 0.16) if phase == 0 else Color(0.12, 0.035, 0.12)
		draw_rect(p, base)
		draw_rect(Rect2(p.position.x, p.position.y, p.size.x, 4), accent)
		draw_rect(Rect2(p.position.x, p.position.y + 5, p.size.x, 1), Color(accent.r, accent.g, accent.b, 0.28))
		for x in range(int(p.position.x) + 20, int(p.end.x) - 10, 42):
			draw_line(Vector2(x, p.position.y + 10), Vector2(x + 12, p.position.y + 10), Color(accent.r, accent.g, accent.b, 0.14), 1)

	# Hazards
	for h in _hazards(phase):
		var pulse := 0.65 + 0.35 * sin(hazard_phase * 7 + h.position.x)
		draw_rect(h, Color(0.22, 0.025, 0.08, 0.95))
		for x in range(int(h.position.x), int(h.end.x), 14):
			draw_colored_polygon(PackedVector2Array([
				Vector2(x, h.position.y + 3), Vector2(x + 7, h.position.y + 3),
				Vector2(x + 3.5, h.position.y - 9)
			]), Color(1, 0.18, 0.38, pulse))
		draw_rect(Rect2(h.position.x, h.position.y, h.size.x, 2), Color(1, 0.2, 0.36, pulse))

	# Crawlers (faint ghosts when in the other reality)
	for c in crawlers:
		if c["alive"]:
			var crawler_alpha := 1.0 if c["phase"] == phase else 0.13
			if c.has("disabled") and float(c["disabled"]) > 0:
				crawler_alpha *= 0.35
			_draw_crawler(c, crawler_alpha)

	# Shards
	for shard_index in range(shards.size()):
		var shard: Dictionary = shards[shard_index]
		if not shard["got"]:
			var sp: Vector2 = shard["pos"]
			var bob := sin(hazard_phase * 2.6 + sp.x) * 5
			var center := sp + Vector2(0, bob)
			var reactor_key := level == 9 and shard_index == 7
			var shard_color := Color(0.1, 0.9, 1.0) if reactor_key else Color(1, 0.84, 0.42)
			draw_circle(center, 21 if reactor_key else 17,
				Color(shard_color.r, shard_color.g, shard_color.b, 0.14 if reactor_key else 0.08))
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(0, -14 if reactor_key else -12),
				center + Vector2(9 if reactor_key else 8, 0),
				center + Vector2(0, 14 if reactor_key else 12),
				center + Vector2(-9 if reactor_key else -8, 0)
			]), shard_color)
			draw_line(center + Vector2(0, -8), center + Vector2(0, 8),
				Color(0.85, 1.0, 1.0) if reactor_key else Color(1, 1, 0.85), 1)
			if reactor_key:
				draw_string(ThemeDB.fallback_font, center + Vector2(16, 5), "REACTOR KEY",
					HORIZONTAL_ALIGNMENT_LEFT, 110, 10, Color(0.35, 0.95, 1.0, 0.9))

	# Checkpoint beacons
	for i in range(checkpoints.size()):
		var cp_pos: Vector2 = checkpoints[i]["pos"]
		var lit := i < checkpoint_index
		var beacon := Color(1, 0.78, 0.32, 0.8) if lit else Color(0.5, 0.55, 0.65, 0.4)
		draw_rect(Rect2(cp_pos.x - 1, cp_pos.y - 135, 3, 135), Color(beacon.r, beacon.g, beacon.b, beacon.a * 0.8))
		var glow := 8.0 + (sin(hazard_phase * 4) * 2.0 if lit else 0.0)
		draw_circle(Vector2(cp_pos.x, cp_pos.y - 135), glow, beacon)

	# Exit portal
	var portal_color := Color(0.25, 1, 0.78) if exit_unlocked else Color(0.45, 0.3, 0.65)
	var portal_surface_y := _exit_surface_y(phase) if level >= 5 else 620.0
	var portal_height := 130.0 if level >= 5 else 150.0
	var portal_top := portal_surface_y - portal_height
	var portal_center := Vector2(EXIT_PORTAL_X, portal_top + 65.0)
	for r in range(3):
		var radius := 35.0 + r * 10.0 + sin(hazard_phase * 2.0) * 3.0 + portal_open_amount * 14.0
		draw_arc(portal_center, radius, 0, TAU, 48,
			Color(portal_color.r, portal_color.g, portal_color.b, 0.55 - r * 0.12), 3)
	draw_rect(Rect2(EXIT_PORTAL_X - 35, portal_top, 70, portal_height),
		Color(portal_color.r, portal_color.g, portal_color.b, 0.07 + portal_open_amount * 0.18))
	draw_line(Vector2(EXIT_PORTAL_X, portal_top + 5), Vector2(EXIT_PORTAL_X, portal_top + 125),
		portal_color, maxf(0.1, 2.0 * (1.0 - portal_open_amount)))
	if level == 10 and portal_open_amount < 1.0:
		var gate_width := 28.0 * (1.0 - portal_open_amount)
		draw_line(Vector2(EXIT_PORTAL_X - gate_width, portal_top + 65),
			Vector2(EXIT_PORTAL_X + gate_width, portal_top + 65),
			Color(0.75, 0.35, 1.0, 0.85 * (1.0 - portal_open_amount)), 4)

	if level == 10 and (boss_active or game_state == "game_over"):
		var pulse := 0.5 + 0.5 * sin(hazard_phase * 3.0)
		var boss_col := Color(1.0, 0.18, 0.24) if boss_invulnerable else Color(0.15, 0.9, 1.0)
		var attack_reach := 18.0 * boss_attack_animation / 0.42
		draw_circle(Vector2(3330, 430), 92 + pulse * 8, Color(boss_col.r, boss_col.g, boss_col.b, 0.09))
		# Towering humanoid machine: porcelain shell, black joints, red optic.
		draw_colored_polygon(PackedVector2Array([
			Vector2(3292, 492), Vector2(3300, 414), Vector2(3310, 382),
			Vector2(3350, 382), Vector2(3360, 414), Vector2(3368, 492)
		]), Color(0.55, 0.66, 0.64))
		draw_circle(Vector2(3330, 370), 29, Color(0.72, 0.82, 0.78))
		draw_arc(Vector2(3330, 370), 30, 0, TAU, 40, boss_col, 4)
		draw_rect(Rect2(3308, 365, 44, 8), Color(0.025, 0.045, 0.045))
		draw_rect(Rect2(3316, 367, 28, 4), Color(1.0, 0.08, 0.12))
		draw_line(Vector2(3300, 420), Vector2(3268 - attack_reach, 462), Color(0.48, 0.6, 0.58), 13)
		draw_line(Vector2(3360, 420), Vector2(3392 + attack_reach, 462), Color(0.48, 0.6, 0.58), 13)
		draw_line(Vector2(3310, 490), Vector2(3300, 535), Color(0.12, 0.18, 0.18), 14)
		draw_line(Vector2(3350, 490), Vector2(3360, 535), Color(0.12, 0.18, 0.18), 14)
		draw_circle(BOSS_CHEST_CENTER, 10 + pulse * 4, Color(1, 0.12, 0.16))
		draw_string(ThemeDB.fallback_font, Vector2(3250, 345), "SENTINEL PRIME", HORIZONTAL_ALIGNMENT_CENTER, 160, 16, boss_col)
		var phase_name: String = ["ARMOURED", "HUNT", "EXPOSED CORE", "FINAL JUDGMENT"][boss_phase - 1]
		draw_string(ThemeDB.fallback_font, Vector2(3250, 370), "PHASE %d  //  %s" % [boss_phase, phase_name], HORIZONTAL_ALIGNMENT_CENTER, 160, 12, Color(0.9, 0.95, 1))
	_draw_player(accent)

	# Particles
	for part in particles:
		var alpha: float = clampf(part["life"] / part["max"], 0, 1)
		draw_circle(part["p"], part["size"] * alpha, Color(part["color"].r, part["color"].g, part["color"].b, alpha))

	# EMP Element energy projectiles
	for shot in emp_projectiles:
		var shot_direction: Vector2 = shot["v"].normalized()
		draw_circle(shot["p"], 8, Color(0.08, 0.55, 1, 0.85))
		draw_circle(shot["p"], 14, Color(0.28, 0.9, 1, 0.22))
		draw_line(shot["p"] - shot_direction * 22, shot["p"], Color(0.35, 0.92, 1), 4)

	# Sentinel Prime ranged attacks and shockwaves
	for orb in boss_projectiles:
		draw_circle(orb["p"], 13, Color(1, 0.08, 0.18, 0.22))
		draw_circle(orb["p"], 7, Color(1, 0.22, 0.12))
	for wave in boss_shockwaves:
		draw_circle(Vector2(wave["x"], wave["y"]), 18 + (1.4 - wave["life"]) * 45, Color(1, 0.12, 0.32, 0.42))

	# World labels
	_draw_world_label(Vector2(100, 580), "SECTOR %02d  //  %s" % [level, level_name])
	_draw_world_label(Vector2(150, 530), ("[E]" if emp_unlocked else "[E] / [SHIFT]") + " BREACH THE SIMULATION")
	_draw_world_label(Vector2(150, 505), "[SPACE] x2  DOUBLE JUMP")
	_draw_world_label(Vector2(560, 540), "THE SIMULATION HIDES NEW GROUND")
	_draw_world_label(Vector2(1700, 580), "ANCHOR POINT")
	_draw_world_label(Vector2(2260, 540), "SECTOR 02  //  THE SPLIT")
	_draw_world_label(Vector2(3290, 580), "EXIT GATE")
	if level == 7:
		_draw_world_label(Vector2(DIGITAL_VOID_GRAVITY_START, 250), "INVERSION FIELD // NORMAL GRAVITY RESTORED AT EXIT")

	# Full-screen overlays are drawn relative to the camera.
	var origin := Vector2.ZERO
	if camera:
		origin = camera.get_screen_center_position() - Vector2(VIEW_W, VIEW_H) * 0.5
	draw_set_transform(origin, 0, Vector2.ONE)
	if flash > 0:
		draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(accent.r, accent.g, accent.b, flash * 0.16))
	# Vignette
	draw_rect(Rect2(0, 0, VIEW_W, 36), Color(0, 0, 0, 0.18))
	draw_rect(Rect2(0, VIEW_H - 36, VIEW_W, 36), Color(0, 0, 0, 0.18))
	if level == 10:
		_draw_boss_hud()
	if game_state == "title":
		_draw_title()
	elif game_state == "paused":
		_draw_pause()
	elif game_state == "won":
		_draw_win()
	elif game_state == "game_over":
		_draw_game_over()
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _draw_boss_hud() -> void:
	draw_string(ThemeDB.fallback_font, Vector2(0, 138), "SENTINEL PRIME",
		HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 13, Color(0.9, 0.95, 1.0))
	draw_rect(Rect2(260, 145, 760, 16), Color(0.04, 0.05, 0.08, 0.95))
	draw_rect(Rect2(262, 147, 756.0 * clampf(boss_health / BOSS_MAX_HEALTH, 0.0, 1.0), 12),
		Color(1.0, 0.12, 0.24))
	var health_color := Color(0.2, 1.0, 0.55) if player_health > 50.0 else Color(1.0, 0.72, 0.2)
	if player_health <= 25.0:
		health_color = Color(1.0, 0.2, 0.28)
	draw_string(ThemeDB.fallback_font, Vector2(28, 78), "VITALS  %d%%" % int(ceil(player_health)),
		HORIZONTAL_ALIGNMENT_LEFT, 180, 13, health_color)
	draw_rect(Rect2(28, 84, 184, 12), Color(0.04, 0.05, 0.08, 0.95))
	draw_rect(Rect2(30, 86, 180.0 * clampf(player_health / PLAYER_MAX_HEALTH, 0.0, 1.0), 8),
		health_color)

func _draw_game_over() -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.006, 0.009, 0.028, 0.88))
	draw_string(ThemeDB.fallback_font, Vector2(0, 275), "GAME OVER!",
		HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 58, Color(1.0, 0.2, 0.3))
	draw_string(ThemeDB.fallback_font, Vector2(0, 330), "VITALS DEPLETED // SENTINEL PRIME SURVIVES // PORTAL SEALED",
		HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 17, Color(0.72, 0.82, 0.94))
	draw_rect(Rect2(490, 440, 300, 58), Color(0.04, 0.16, 0.2, 0.96))
	draw_rect(Rect2(490, 440, 300, 58), Color(0.2, 0.9, 1.0, 0.9), false, 2)
	draw_string(ThemeDB.fallback_font, Vector2(490, 476), "RESTART LEVEL",
		HORIZONTAL_ALIGNMENT_CENTER, 300, 20, Color(0.85, 0.98, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(0, 540), "CLICK RESTART OR PRESS ENTER / R",
		HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 14, Color(0.55, 0.7, 0.86))

func _draw_reactor_environment() -> void:
	var pulse := 0.65 + 0.35 * sin(hazard_phase * 2.4)
	draw_rect(Rect2(0, 84, WORLD_W, 18), Color(0.018, 0.045, 0.055, 0.9))
	draw_rect(Rect2(0, 100, WORLD_W, 2), Color(0.08, 0.75, 0.58, 0.5))
	for beam_x in range(180, int(WORLD_W), 430):
		draw_rect(Rect2(beam_x, 102, 12, 210), Color(0.035, 0.11, 0.12, 0.62))
		draw_rect(Rect2(beam_x + 12, 120, 3, 150), Color(0.08, 0.75, 0.58, 0.32))
		draw_circle(Vector2(beam_x + 6, 112), 7, Color(0.15, 1.0, 0.74, pulse * 0.55))

	for core_index in range(4):
		var core_x := 470.0 + float(core_index) * 900.0
		var core_y := 252.0 + float(core_index % 2) * 24.0
		var core_radius := 78.0 + float(core_index % 2) * 10.0
		draw_line(Vector2(core_x, 110), Vector2(core_x, core_y - core_radius - 28), Color(0.05, 0.52, 0.48, 0.38), 8)
		draw_line(Vector2(core_x - 8, 115), Vector2(core_x - 8, core_y - core_radius - 28), Color(0.1, 0.85, 0.7, 0.2), 2)
		draw_circle(Vector2(core_x, core_y), core_radius + 28, Color(0.0, 0.75, 0.58, 0.045))
		draw_arc(Vector2(core_x, core_y), core_radius + 16, 0, TAU, 56, Color(0.08, 0.92, 0.7, 0.3), 5)
		draw_arc(Vector2(core_x, core_y), core_radius, 0, TAU, 56, Color(0.05, 0.65, 1.0, 0.55), 3)
		draw_circle(Vector2(core_x, core_y), 34 + pulse * 5, Color(0.04, 0.9, 0.67, 0.12))
		draw_circle(Vector2(core_x, core_y), 19 + pulse * 3, Color(0.12, 0.95, 1.0, 0.55))
		for offset in [-1, 1]:
			var rail_x := core_x + float(offset) * (core_radius + 38)
			draw_rect(Rect2(rail_x - 5, core_y - 72, 10, 144), Color(0.025, 0.07, 0.09, 0.78))
			draw_rect(Rect2(rail_x - 2, core_y - 58, 4, 116), Color(0.12, 0.8, 0.72, 0.45))
		draw_string(ThemeDB.fallback_font, Vector2(core_x - 78, core_y + core_radius + 36),
			"REACTOR %02d  //  LIVE" % (core_index + 1), HORIZONTAL_ALIGNMENT_CENTER, 156, 11,
			Color(0.28, 0.85, 0.78, 0.72))

	for screen_x in [850.0, 1760.0, 2660.0, 3520.0]:
		draw_rect(Rect2(screen_x - 54, 126, 108, 48), Color(0.012, 0.035, 0.05, 0.86))
		draw_rect(Rect2(screen_x - 50, 130, 100, 40), Color(0.02, 0.2, 0.2, 0.45))
		for line_index in range(3):
			var screen_y := 138.0 + float(line_index) * 10.0
			draw_line(Vector2(screen_x - 42, screen_y), Vector2(screen_x + 28 - float(line_index) * 9, screen_y),
				Color(0.12, 0.9, 0.78, 0.35 + pulse * 0.18), 2)
		draw_circle(Vector2(screen_x + 39, 151), 3, Color(1.0, 0.12, 0.2, pulse))

func _draw_player(accent: Color) -> void:
	# Human resistance operative: dark coat, sharp silhouette, green visor.
	var px := player.x
	var py := player.y
	var sx := 1.0 + squash * 0.22
	var sy := 1.0 - squash * 0.22
	draw_circle(Vector2(px, py - 34), 21, Color(accent.r, accent.g, accent.b, 0.12))
	draw_set_transform(Vector2(px, py), 0, Vector2(sx, sy))
	var leg := sin(run_phase) * 4.0 if grounded else 0.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(-8, -34), Vector2(8, -34), Vector2(13, -5),
		Vector2(9, 0), Vector2(-10, 0), Vector2(-14, -5)
	]), Color(0.018, 0.035, 0.04))
	draw_rect(Rect2(-7, -31, 14, 22), Color(0.035, 0.075, 0.07))
	draw_circle(Vector2(0, -43), 9, Color(0.035, 0.045, 0.05))
	draw_rect(Rect2(-8, -46, 16, 5), Color(0.10, 0.16, 0.13))
	draw_line(Vector2(facing * 1, -43), Vector2(facing * 8, -42), accent, 3)
	draw_line(Vector2(-7, -8 - maxf(0, leg)), Vector2(-10 + leg * 0.5, 0), Color(0.025, 0.04, 0.045), 5)
	draw_line(Vector2(7, -8 - maxf(0, -leg)), Vector2(10 - leg * 0.5, 0), Color(0.025, 0.04, 0.045), 5)
	draw_line(Vector2(-8, -27), Vector2(-15, -14 + leg * 0.3), Color(0.025, 0.045, 0.045), 4)
	draw_line(Vector2(8, -27), Vector2(15, -16 - leg * 0.3), Color(0.025, 0.045, 0.045), 4)
	draw_line(Vector2(-8, -3), Vector2(8, -3), accent, 1)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if flash > 0:
		draw_circle(Vector2(px, py - 25), 28 + (0.22 - flash) * 120, Color(accent.r, accent.g, accent.b, flash * 0.6))

func _draw_crawler(c: Dictionary, alpha: float) -> void:
	# Patrol units are now sleek enforcement androids rather than insects.
	var cx := float(c["x"])
	var cy := float(c["y"])
	var dir := float(c["dir"])
	var step := sin(hazard_phase * 12.0 + cx * 0.2) * 3.0
	var shell := Color(0.68, 0.78, 0.76, alpha)
	var dark := Color(0.055, 0.085, 0.085, alpha)
	var optic := Color(1.0, 0.12, 0.16, alpha)
	draw_circle(Vector2(cx, cy - 26), 15, Color(1.0, 0.08, 0.12, alpha * 0.12))
	draw_rect(Rect2(cx - 8, cy - 23, 16, 18), shell)
	draw_circle(Vector2(cx, cy - 31), 8, shell)
	draw_rect(Rect2(cx - 7, cy - 33, 14, 4), dark)
	draw_rect(Rect2(cx - 5, cy - 32, 10, 2), optic)
	draw_line(Vector2(cx - 6, cy - 8), Vector2(cx - 9 + step, cy), dark, 4)
	draw_line(Vector2(cx + 6, cy - 8), Vector2(cx + 9 - step, cy), dark, 4)
	draw_line(Vector2(cx - 8, cy - 19), Vector2(cx - 13, cy - 11), shell, 3)
	draw_line(Vector2(cx + 8, cy - 19), Vector2(cx + 13, cy - 11), shell, 3)
	draw_line(Vector2(cx, cy - 20), Vector2(cx + dir * 5, cy - 20), optic, 2)

func _draw_world_label(at: Vector2, label: String) -> void:
	draw_string(ThemeDB.fallback_font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.5, 0.72, 0.9, 0.5))

func _draw_title() -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.006, 0.009, 0.028, 0.78))
	draw_rect(Rect2(0, 0, VIEW_W, 5), Color(0.18, 1.0, 0.42, 0.8))
	draw_string(ThemeDB.fallback_font, Vector2(0, 185), "AN ARTIFICIAL CITY. A HUMAN ERROR.", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 14, Color(0.42, 0.78, 0.94))
	draw_string(ThemeDB.fallback_font, Vector2(0, 275), "AFTERSHIFT", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 66, Color(0.88, 0.96, 1))
	draw_string(ThemeDB.fallback_font, Vector2(0, 320), "ESCAPE THE MACHINE CITY", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 17, Color(0.95, 0.28, 0.78))
	draw_line(Vector2(450, 350), Vector2(830, 350), Color(0.18, 1.0, 0.42, 0.55), 2)
	draw_string(ThemeDB.fallback_font, Vector2(0, 415), "TEN SECTORS. TWO SIMULATIONS. ONE HUMAN OUTLIER.", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 18, Color(0.78, 0.85, 1))
	draw_string(ThemeDB.fallback_font, Vector2(0, 470), "A / D MOVE     SPACE JUMP     SHIFT / E BREACH (EMP UNLOCKS IN SECTOR 9)", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 15, Color(0.55, 0.7, 0.86))
	draw_string(ThemeDB.fallback_font, Vector2(0, 500), "DISABLE SENTINELS     P  PAUSE     M  MUTE", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 13, Color(0.45, 0.58, 0.75))
	if best_time >= 0:
		draw_string(ThemeDB.fallback_font, Vector2(0, 535), "BEST TIME  " + _time_string(best_time), HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 14, Color(1, 0.82, 0.42))
	var blink := 0.55 + 0.45 * sin(hazard_phase * 3)
	draw_string(ThemeDB.fallback_font, Vector2(0, 580), "PRESS ENTER TO BEGIN", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 20, Color(0.18, 1.0, 0.42, blink))
	draw_string(ThemeDB.fallback_font, Vector2(0, 670), "INTRUSION PROTOCOL  //  GRID STATUS: COMPROMISED  //  10 SECTORS", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 12, Color(0.38, 0.48, 0.65))

func _draw_pause() -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.006, 0.009, 0.028, 0.72))
	draw_string(ThemeDB.fallback_font, Vector2(0, 330), "PAUSED", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 52, Color(0.88, 0.96, 1))
	draw_string(ThemeDB.fallback_font, Vector2(0, 390), "P / ESC  RESUME      R  RESTART      M  MUTE", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 16, Color(0.55, 0.7, 0.86))

func _draw_win() -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.006, 0.012, 0.035, 0.83))
	draw_string(ThemeDB.fallback_font, Vector2(0, 235), "YOU WIN!", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 62, Color(0.25, 1, 0.78))
	draw_string(ThemeDB.fallback_font, Vector2(0, 290), "SENTINEL PRIME DISABLED  //  ALL 10 SECTORS CLEARED", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 22, Color(0.9, 0.98, 1))
	draw_string(ThemeDB.fallback_font, Vector2(0, 345), "DATA FRAGMENTS  %02d / %02d" % [collected, total_shards], HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 19, Color(1, 0.82, 0.42))
	draw_string(ThemeDB.fallback_font, Vector2(0, 385), "TIME  " + _time_string(elapsed) + "     FALLS  %d" % deaths, HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 17, Color(0.65, 0.78, 0.92))
	var rank := _rank()
	draw_string(ThemeDB.fallback_font, Vector2(0, 470), "RANK  " + rank, HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 40, Color(0.95, 0.28, 0.78))
	if new_record:
		draw_string(ThemeDB.fallback_font, Vector2(0, 510), "NEW BEST TIME!", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 16, Color(1, 0.85, 0.45))
	elif best_time >= 0:
		draw_string(ThemeDB.fallback_font, Vector2(0, 510), "BEST  " + _time_string(best_time), HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 15, Color(0.55, 0.7, 0.86))
	draw_string(ThemeDB.fallback_font, Vector2(0, 590), "PRESS ENTER TO PLAY AGAIN", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 17, Color(0.25, 0.92, 1))
