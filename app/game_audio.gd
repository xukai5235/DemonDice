extends Node

signal sound_changed(enabled: bool)

const SETTINGS := "user://sound.cfg"
const MUSIC_DB := -10.0
const TRACKS := ["sky","menu","atelier","deploy","board","climax","victory","defeat"]
const AMBIENCE := ["isles","arena"]
const ENDINGS := ["victory","defeat"]
const ELEMENTS := {"火":"flame","水":"splash","木":"vines","岩":"rock","雷":"spark"}
const MIX := {
	"hit_light":-8.0,"hit_solid":-9.0,"hit_heavy":-6.0,"hit_guard":-9.0,"hit_gravel":-11.0,
	"page":-15.0,"step":-16.0,"versus":-9.0,"ready":-12.0,"enemy":-13.0,
	"summon":-10.0,"ace":-9.0,"parry":-12.0,"shatter":-8.0,"vanish":-10.0,
	"flame":-10.0,"splash":-10.0,"vines":-10.0,"rock":-10.0,"spark":-10.0,
	"slash":-9.0,"bolt":-9.0,"strike":-9.0,"equip":-10.0,"absorb":-9.0,
	"click":-14.0, "shake":-12.0, "cast":-14.0, "impact":-9.0, "impact_soft":-10.0, "stone_clack":-10.0, "unfold":-8.0, "reveal":-10.0}
const SIZES := [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]
var music_level := 100
var effects_level := 100
var resolution := 2
var fullscreen := false
var ai_speed := 1
var enabled := true
var music := {}
var effects := {}
var voices: Array[AudioStreamPlayer] = []
var active_track := ""
var ambience := ""
var gains := {}
var quiet := 0.0
var duck_until := 0
var cooldown := {}
var combat_started := false
var critical := false
var next_impact := 0
var variation := RandomNumberGenerator.new()

func _stream(id: String) -> AudioStreamOggVorbis:
	var folder := "sfx/battle"
	if id in TRACKS:
		folder = "music"
	elif id in AMBIENCE:
		folder = "ambience"
	elif id in ["click","page"]:
		folder = "sfx/ui"
	elif id in ["shake","cast","impact","impact_soft","stone_clack","unfold","reveal"]:
		folder = "sfx/dice"
	elif id.begins_with("hit_") or id in ELEMENTS.values() or id in ["slash","bolt","strike"]:
		folder = "sfx/attack"
	var path := "res://assets/audio/%s/%s.ogg" % [folder,id]
	# The direct launcher also works before the first editor import.
	if ResourceLoader.exists(path):
		return load(path) as AudioStreamOggVorbis
	return AudioStreamOggVorbis.load_from_file(path)

func _ready() -> void:
	var settings := ConfigFile.new()
	if settings.load(SETTINGS) == OK:
		enabled = settings.get_value("sound","enabled",true)
		music_level = clampi(settings.get_value("sound","music",100),0,100)
		effects_level = clampi(settings.get_value("sound","effects",100),0,100)
		resolution = clampi(settings.get_value("display","size",2),0,2)
		fullscreen = settings.get_value("display","fullscreen",false)
		ai_speed = clampi(settings.get_value("play","speed",1),1,3)
		if settings.has_section("display"):
			apply_display()
	variation.randomize()
	process_mode = PROCESS_MODE_ALWAYS
	for id in TRACKS + AMBIENCE:
		var player := AudioStreamPlayer.new()
		var track := _stream(id)
		if track:
			track.loop = id not in ENDINGS
			player.stream = track
		player.volume_db = -100.0
		add_child(player)
		music[id] = player
		gains[id] = 0.0
	for id in MIX:
		effects[id] = _stream(id)
	for i in 10:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	scene_music("sky")

func scene_music(id: String) -> void:
	if id == active_track:
		return
	active_track = id
	ambience = "isles" if id in ["sky","menu","atelier"] else "arena"
	if enabled:
		_start_layers()

func _start_layers() -> void:
	for key in [active_track,ambience]:
		var player: AudioStreamPlayer = music[key]
		if player.stream and (not player.playing or key in ENDINGS):
			player.volume_db = -100.0
			gains[key] = 0.0
			player.play()

func start_match(boss := false) -> void:
	combat_started = false
	critical = boss
	scene_music("climax" if boss else "deploy")

func battle_phase(round_no: int, remaining: int, attack := false) -> void:
	combat_started = combat_started or attack or round_no >= 4
	# Stay in the final movement even if a repair brings the core above ten.
	critical = critical or remaining <= 10 or round_no >= 35
	scene_music("climax" if critical else ("board" if combat_started else "deploy"))

func finish_match(winner: int) -> void:
	scene_music(["victory","defeat","menu"][winner])

func _process(delta: float) -> void:
	# AI speed affects the board clock only. Keep fades in real seconds.
	var dt := delta / maxf(Engine.time_scale,0.01)
	var dim := 0.0
	if get_tree().paused and active_track not in ENDINGS:
		dim = -7.0
	if Time.get_ticks_msec() < duck_until:
		dim = minf(dim,-4.0)
	quiet = move_toward(quiet,dim,dt*(56.0 if dim < quiet else 9.0))
	for key: String in music:
		var player: AudioStreamPlayer = music[key]
		if not player.playing:
			continue
		var ambient: bool = key in AMBIENCE
		var chosen: bool = key == active_track or key == ambience
		var seconds := 1.5 if ambient else (0.24 if active_track in ENDINGS else 1.1)
		var gain := move_toward(float(gains[key]),1.0 if chosen else 0.0,dt/seconds)
		gains[key] = gain
		if not chosen and gain == 0:
			player.stop()
			continue
		var base := (-23.0 if key == "arena" else -21.0) if ambient else MUSIC_DB
		var level := effects_level if ambient else music_level
		player.volume_db = base+quiet+level_db(level)+linear_to_db(maxf(gain,0.0001)) if enabled else -100.0

func accent(id: String, gain := 0.0) -> void:
	var now := Time.get_ticks_msec()
	if now < cooldown.get(id,0):
		return
	cooldown[id] = now + (90 if id == "step" else 170)
	if enabled and effects_level > 0 and id in ["ace","shatter","versus","vanish"]:
		duck_until = now+620
	cue(id,variation.randf_range(0.96,1.04),gain)

func cue(id: String, pitch := 1.0, gain := 0.0) -> void:
	if not enabled or effects_level == 0 or not effects.get(id):
		return
	for voice in voices:
		if not voice.playing:
			voice.stream = effects[id]
			voice.set_meta("gain",MIX[id]+gain)
			voice.volume_db = MIX[id]+gain+level_db(effects_level)
			voice.pitch_scale = pitch
			voice.play()
			return

func click() -> void:
	cue("click",variation.randf_range(0.84,0.95))

func launch_attack(element: String) -> void:
	var pitch: float = {"火":1.13,"木":1.08,"水":0.94,"雷":1.36,"岩":0.79}[element]
	cue(ELEMENTS[element],pitch*variation.randf_range(0.97,1.03),-1.0)
	if element=="岩":
		cue("hit_gravel",0.9)

static func hit_id(amount: int) -> String:
	if amount<=0:
		return "hit_guard"
	if amount<=3:
		return "hit_light"
	return "hit_solid" if amount<=7 else "hit_heavy"

func damage_cue(amount: int) -> void:
	var pitch := clampf(1.13-0.023*amount,0.80,1.12) if amount>0 else 1.0
	cue(hit_id(amount),pitch*variation.randf_range(0.98,1.02))
	if amount>=8:
		duck_until = Time.get_ticks_msec()+350

func combat_cue(id: String, heavy := false) -> void:
	cue(id,variation.randf_range(0.95,1.04)*(0.88 if heavy else 1.0),1.5 if heavy else 0.0)

func impact(speed: float, dice_contact: bool) -> void:
	# One pair of dice reports two contacts. Suppress duplicate and resting taps.
	var now := Time.get_ticks_msec()
	if speed < 0.8 or now < next_impact:
		return
	next_impact = now+50
	var gain := lerpf(-15.0,0.0,clampf(speed/9.0,0.0,1.0))
	var id := "stone_clack" if dice_contact else ("impact" if speed >= 5.0 else "impact_soft")
	cue(id,variation.randf_range(0.90,1.06),gain)

func level_db(percent: int) -> float:
	return linear_to_db(percent*0.01) if percent > 0 else -80.0

func apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var win := get_window()
	win.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	if not fullscreen:
		var area := DisplayServer.screen_get_usable_rect(win.current_screen)
		var desired: Vector2i = SIZES[resolution]
		var fit := minf(1.0,minf(area.size.x/float(desired.x),(area.size.y-48)/float(desired.y)))
		win.size = Vector2i(Vector2(desired)*fit)
		win.position = area.position+(area.size-win.size)/2

func save_preferences() -> void:
	var settings := ConfigFile.new()
	settings.set_value("sound","enabled",enabled)
	settings.set_value("sound","music",music_level)
	settings.set_value("sound","effects",effects_level)
	settings.set_value("display","size",resolution)
	settings.set_value("display","fullscreen",fullscreen)
	settings.set_value("play","speed",ai_speed)
	if settings.save(SETTINGS) != OK:
		push_warning("无法保存设置")
	for voice in voices:
		if voice.playing:
			voice.volume_db = voice.get_meta("gain",0.0)+level_db(effects_level)

func toggle() -> void:
	enabled = not enabled
	save_preferences()
	if enabled:
		_start_layers()
	else:
		for player: AudioStreamPlayer in music.values():
			player.stop()
		for voice in voices:
			voice.stop()
	sound_changed.emit(enabled)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		if get_viewport().gui_get_focus_owner() is LineEdit:
			return
		toggle()
		get_viewport().set_input_as_handled()
