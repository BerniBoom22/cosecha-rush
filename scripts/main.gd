extends Control
## Cosecha Rush — fruit catch arcade: atrapa fruta, esquiva avispas.
## Juego genérico e internacional (ES/EN), arte y audio procedurales.
## Sin datos personales, sin IP de terceros, sin lugares concretos.

const AudioManagerScript := preload("res://scripts/audio_manager.gd")

const W := 720.0
const H := 1280.0
const ROUND_SECONDS := 60.0
const TIMEATTACK_START := 20.0
const TIMEATTACK_CAP := 30.0
const BASKET_Y := 1130.0
const BASKET_W := 170.0
const SAVE_PATH := "user://cosecha_rush_save.cfg"
const XP_PER_LEVEL := 250

enum State { MENU, TUTORIAL, PLAYING, PAUSED, GAMEOVER, SHOP, MISSIONS }
enum ItemKind { FRUIT, GOLDEN, PINEAPPLE, ROTTEN, WASP, QUEEN }

var state: State = State.MENU
var audio: Node

# Persistente (compatible con guardados anteriores: claves nuevas con
# valores por defecto y migración del récord único a modo/fruta).
var best_score: int = 0
var best_by_mode: Dictionary = {"classic": 0, "zen": 0, "timeattack": 0}
var best_by_fruit: Dictionary = {}
var coins: int = 0
var farm_xp: int = 0
var muted: bool = false
var shake_enabled: bool = true
var lang: String = "es"
var skin_index: int = 0
var owned_skins: Array = [true, false, false, false]
var fruit_index: int = 0
var owned_fruits: Array = [true, false, false, false, false, false]
var mode_index: int = 0
var tutorial_seen: bool = false
var mission_date: String = ""
var mission_progress: Dictionary = {}
var mission_claimed: Dictionary = {}

# Partida
var score: int = 0
var lives: int = 3
var time_left: float = ROUND_SECONDS
var elapsed: float = 0.0
var combo: int = 0
var best_combo_run: int = 0
var caught_run: int = 0
var golden_run: int = 0
var pineapple_run: int = 0
var events_run: int = 0
var coins_run: int = 0
var xp_run: int = 0
var levelup_coins_run: int = 0
var revived: bool = false
var missions_counted: bool = false
var doubled: bool = false
var basket_x: float = W / 2.0
var basket_target_x: float = W / 2.0
var basket_tilt: float = 0.0
var dragging: bool = false
var spawn_timer: float = 0.0
var shake: float = 0.0
var basket_squash: float = 0.0
var basket_bounce: float = 0.0
var flash_timer: float = 0.0
var flash_color: Color = Color(1, 0.85, 0.25)
var particle_pool: Array = []
var leaves: Array = []
var leaf_timer: float = 0.0
var items: Array = []
var particles: Array = []
var floaters: Array = []
var clouds: Array = []
var tutorial_step: int = 0
var menu_msg: String = ""

# Eventos en partida: lluvia, viento, avispa reina.
var event_kind: String = ""
var event_timer: float = 0.0
var next_event_in: float = 14.0
var wind_dir: int = 1
var banner_text: String = ""
var banner_timer: float = 0.0

# Smoke test automático (-- --smoke): recorre frutas y modos.
var smoke: bool = false
var screenshot_mode: bool = false
var smoke_queue: Array = []
var smoke_results: Array = []
var smoke_event_cycle: int = 0

var ui_layer: CanvasLayer
var hud: Dictionary = {}

const MODES := [
	{"id": "classic", "emoji": "⏱️", "name_es": "Clásico 60 s", "name_en": "Classic 60s",
		"desc_es": "60 segundos · 3 vidas", "desc_en": "60 seconds · 3 lives"},
	{"id": "zen", "emoji": "🍃", "name_es": "Zen", "name_en": "Zen",
		"desc_es": "Sin vidas ni prisa: sal cuando quieras", "desc_en": "No lives, no rush: leave when you like"},
	{"id": "timeattack", "emoji": "⚡", "name_es": "Contrarreloj", "name_en": "Time Attack",
		"desc_es": "Empieza con 20 s: atrapar suma, fallar resta", "desc_en": "Start with 20s: catching adds, missing subtracts"},
]

# Frutas elegibles: cada una con estilo visual y pequeña ventaja.
const FRUITS := [
	{"id": "peach", "emoji": "🍑", "name_es": "Melocotón", "name_en": "Peach", "cost": 0,
		"points": 10, "radius": 34.0, "speed": 1.0, "basket": 1.0, "combo_step": 10,
		"adv_es": "Equilibrada · la de siempre", "adv_en": "Balanced · the classic"},
	{"id": "apple", "emoji": "🍎", "name_es": "Manzana", "name_en": "Apple", "cost": 200,
		"points": 10, "radius": 33.0, "speed": 1.0, "basket": 1.28, "combo_step": 10,
		"adv_es": "Caja un 28 % más ancha", "adv_en": "Crate is 28% wider"},
	{"id": "pear", "emoji": "🍐", "name_es": "Pera", "name_en": "Pear", "cost": 350,
		"points": 12, "radius": 33.0, "speed": 0.84, "basket": 1.0, "combo_step": 10,
		"adv_es": "Cae un 16 % más despacio · +12", "adv_en": "Falls 16% slower · +12"},
	{"id": "cherries", "emoji": "🍒", "name_es": "Cerezas", "name_en": "Cherries", "cost": 600,
		"points": 20, "radius": 24.0, "speed": 1.05, "basket": 1.0, "combo_step": 10,
		"adv_es": "Doble valor (+20) · caen en racimos de 3", "adv_en": "Double value (+20) · fall in bunches of 3"},
	{"id": "watermelon", "emoji": "🍉", "name_es": "Sandía", "name_en": "Watermelon", "cost": 900,
		"points": 25, "radius": 48.0, "speed": 1.18, "basket": 1.0, "combo_step": 10,
		"adv_es": "Grande y pesada: +25, pero cae rápido", "adv_en": "Big and heavy: +25, but falls fast"},
	{"id": "grapes", "emoji": "🍇", "name_es": "Uvas", "name_en": "Grapes", "cost": 1200,
		"points": 10, "radius": 32.0, "speed": 0.96, "basket": 1.0, "combo_step": 6,
		"adv_es": "El combo sube cada 6 (antes 10)", "adv_en": "Combo rises every 6 (was 10)"},
]

const SKINS := [
	{"name_es": "Caja clásica", "name_en": "Classic crate", "cost": 0, "wood": Color(0.71, 0.47, 0.23), "dark": Color(0.56, 0.35, 0.16), "hat": Color(0.95, 0.8, 0.45)},
	{"name_es": "Caja de la huerta", "name_en": "Orchard crate", "cost": 150, "wood": Color(0.35, 0.62, 0.3), "dark": Color(0.24, 0.45, 0.2), "hat": Color(0.85, 0.3, 0.25)},
	{"name_es": "Caja dorada", "name_en": "Golden crate", "cost": 400, "wood": Color(0.95, 0.72, 0.2), "dark": Color(0.78, 0.55, 0.1), "hat": Color(0.2, 0.35, 0.75)},
	{"name_es": "Caja arcoíris", "name_en": "Rainbow crate", "cost": 900, "wood": Color(0.75, 0.4, 0.85), "dark": Color(0.5, 0.25, 0.65), "hat": Color(0.95, 0.45, 0.65)},
]

const MISSIONS := [
	{"id": "catch", "target": 50, "reward": 60, "es": "Atrapa 50 frutas hoy", "en": "Catch 50 fruit today"},
	{"id": "golden", "target": 3, "reward": 80, "es": "Atrapa 3 doradas o piñas doradas", "en": "Catch 3 golden fruit or pineapples"},
	{"id": "score", "target": 500, "reward": 100, "es": "Llega a 500 puntos en una partida", "en": "Score 500 in one game"},
	{"id": "zen_catch", "target": 30, "reward": 60, "es": "Atrapa 30 frutas en modo Zen", "en": "Catch 30 fruit in Zen mode"},
	{"id": "timeattack_score", "target": 300, "reward": 90, "es": "300 puntos en Contrarreloj", "en": "Score 300 in Time Attack"},
	{"id": "events", "target": 3, "reward": 80, "es": "Juega 3 eventos (lluvia/viento/reina)", "en": "Play through 3 events (rain/wind/queen)"},
]

const TEXTS := {
	"es": {
		"play": "▶  JUGAR", "shop": "🧺 Tienda", "missions": "🎯 Misiones diarias",
		"best": "Récord", "coins": "monedas", "pause": "⏸", "resume": "▶ Seguir",
		"restart": "↻ Reiniciar", "menu": "🏠 Menú", "retry": "↻ Otra vez",
		"game_over": "¡Fin de la cosecha!", "score": "Puntos", "new_best": "¡Nuevo récord!",
		"revive": "📺 Revivir (anuncio)", "double": "📺 Doble monedas (anuncio)",
		"remove_ads": "🚫 Quitar anuncios", "sound_on": "🔊", "sound_off": "🔇",
		"back": "← Volver", "buy": "Comprar", "equip": "Usar", "equipped": "En uso ✓",
		"claim": "Reclamar", "claimed": "Reclamado ✓", "combo": "¡Combo x%d!",
		"tagline": "Fruit catch game: atrapa fruta,\nesquiva avispas y encadena combos",
		"tut1": "Arrastra el dedo para mover la caja.\nElige fruta y modo en el menú.",
		"tut2": "Atrapa fruta 🍑🍎🍐 y la piña dorada 🍍\nLa piña da +100 y tiempo extra",
		"tut3": "Evita podridos 🤢, avispas 🐝 y la reina 👑\n¡Ojo con la lluvia y el viento!",
		"next": "Siguiente →", "start": "¡A cosechar!",
		"placeholder_iap": "Compra simulada: en Google Play aquí irá\nla compra real (Play Billing). No se cobra nada.",
		"ads_removed": "Anuncios desactivados (simulado) ✓",
		"not_enough": "Te faltan monedas: necesitas 🪙%d",
		"mode": "Modo", "fruit": "Fruta", "level": "Granja nivel %d",
		"best_mode": "Récord del modo", "best_fruit": "Récord con la fruta",
		"locked_buy": "🔒 Desbloquear 🪙%d", "unlocked": "¡%s desbloqueada! 🎉",
		"selected": "Elegida ✓", "finish": "✔ Terminar y ver resumen",
		"rain": "🌧️ ¡Lluvia de fruta!", "wind_l": "💨 ¡Viento hacia la izquierda!",
		"wind_r": "💨 ¡Viento hacia la derecha!", "queen": "👑🐝 ¡Avispa reina: esquívala!",
		"xp_gained": "+%d XP de granja", "level_up": "¡Nivel %d! Recompensa 🪙+%d",
		"zen_hud": "🍃 Zen", "ta_hud": "⚡ +1 s/fruta", "shake_on": "Temblor ✓", "shake_off": "Temblor ✕",
	},
	"en": {
		"play": "▶  PLAY", "shop": "🧺 Shop", "missions": "🎯 Daily missions",
		"best": "Best", "coins": "coins", "pause": "⏸", "resume": "▶ Resume",
		"restart": "↻ Restart", "menu": "🏠 Menu", "retry": "↻ Play again",
		"game_over": "Harvest over!", "score": "Score", "new_best": "New best!",
		"revive": "📺 Revive (ad)", "double": "📺 Double coins (ad)",
		"remove_ads": "🚫 Remove ads", "sound_on": "🔊", "sound_off": "🔇",
		"back": "← Back", "buy": "Buy", "equip": "Use", "equipped": "Equipped ✓",
		"claim": "Claim", "claimed": "Claimed ✓", "combo": "Combo x%d!",
		"tagline": "Fruit catch game: catch fruit,\ndodge wasps and chain combos",
		"tut1": "Drag your finger to move the crate.\nPick your fruit and mode in the menu.",
		"tut2": "Catch fruit 🍑🍎🍐 and the golden pineapple 🍍\nPineapple gives +100 and extra time",
		"tut3": "Avoid rotten fruit 🤢, wasps 🐝 and the queen 👑\nWatch out for rain and wind!",
		"next": "Next →", "start": "Start harvesting!",
		"placeholder_iap": "Simulated purchase: on Google Play this will be\nthe real purchase (Play Billing). Nothing is charged.",
		"ads_removed": "Ads disabled (simulated) ✓",
		"not_enough": "Not enough coins: you need 🪙%d",
		"mode": "Mode", "fruit": "Fruit", "level": "Farm level %d",
		"best_mode": "Mode best", "best_fruit": "Best with this fruit",
		"locked_buy": "🔒 Unlock 🪙%d", "unlocked": "%s unlocked! 🎉",
		"selected": "Selected ✓", "finish": "✔ Finish and see summary",
		"rain": "🌧️ Fruit rain!", "wind_l": "💨 Wind blowing left!",
		"wind_r": "💨 Wind blowing right!", "queen": "👑🐝 Queen wasp: dodge her!",
		"xp_gained": "+%d farm XP", "level_up": "Level %d! Reward 🪙+%d",
		"zen_hud": "🍃 Zen", "ta_hud": "⚡ +1s/fruit", "shake_on": "Shake ✓", "shake_off": "Shake ✕",
	},
}


func t(key: String) -> String:
	return TEXTS[lang].get(key, key)


func fruit() -> Dictionary:
	return FRUITS[fruit_index]


func mode_id() -> String:
	return str(MODES[mode_index]["id"])


func basket_w() -> float:
	return BASKET_W * float(fruit()["basket"])


func farm_level() -> int:
	return 1 + farm_xp / XP_PER_LEVEL


func _ready() -> void:
	randomize()
	audio = AudioManagerScript.new()
	add_child(audio)
	for arg in OS.get_cmdline_user_args():
		if arg == "--smoke":
			smoke = true
		if arg.begins_with("--screenshot"):
			screenshot_mode = true
	_load_save()
	audio.set_muted(muted)
	_reset_missions_if_new_day()
	for i in 6:
		clouds.append({"pos": Vector2(randf() * W, 60.0 + randf() * 260.0), "speed": 8.0 + randf() * 16.0, "scale": 0.7 + randf() * 0.9})
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	_show_menu()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot-zen="):
			_take_screenshot(arg.trim_prefix("--screenshot-zen="), 1)
		elif arg.begins_with("--screenshot-timeattack="):
			_take_screenshot(arg.trim_prefix("--screenshot-timeattack="), 2)
		elif arg.begins_with("--screenshot="):
			_take_screenshot(arg.trim_prefix("--screenshot="), 0)
		if arg.begins_with("--screenshot-menu="):
			_take_menu_screenshot(arg.trim_prefix("--screenshot-menu="))
		if arg == "--autoplay":
			_start_game()
		if arg == "--smoke":
			# Partidas completas aceleradas con piloto: todas las frutas
			# y los tres modos, con eventos forzados.
			Engine.time_scale = 20.0
			for i in FRUITS.size():
				owned_fruits[i] = true
			smoke_queue = [
				{"mode": 0, "fruit": 0}, {"mode": 1, "fruit": 1},
				{"mode": 2, "fruit": 2}, {"mode": 0, "fruit": 3},
				{"mode": 1, "fruit": 4}, {"mode": 2, "fruit": 5},
			]
			_smoke_next()


func _smoke_next() -> void:
	if smoke_queue.is_empty():
		print("SMOKE_OK runs=%d details=%s" % [smoke_results.size(), " | ".join(smoke_results)])
		get_tree().quit()
		return
	var cfg: Dictionary = smoke_queue.pop_front()
	mode_index = int(cfg["mode"])
	fruit_index = int(cfg["fruit"])
	_start_game()
	next_event_in = 2.0


func _setup_screenshot_state() -> void:
	lang = "es"
	coins = 1250
	farm_xp = 320
	best_by_mode = {"classic": 840, "zen": 620, "timeattack": 710}
	for f in FRUITS:
		best_by_fruit[f["id"]] = 840 if f["id"] == "peach" else 0
	AdsManager.ads_removed = false
	shake_enabled = true
	muted = false


func _take_screenshot(path: String, mode: int = 0) -> void:
	_setup_screenshot_state()
	mode_index = mode
	fruit_index = 0
	_start_game()
	# Sembrar objetos variados para que la captura se vea viva.
	var kinds := [ItemKind.FRUIT, ItemKind.FRUIT, ItemKind.PINEAPPLE, ItemKind.FRUIT,
		ItemKind.GOLDEN, ItemKind.WASP, ItemKind.FRUIT,
		ItemKind.FRUIT if mode == 1 else ItemKind.QUEEN]
	var fruits := [0, 1, 0, 4, 0, 0, 5, 2]
	var spots := [Vector2(90, 330), Vector2(150, 560), Vector2(255, 760), Vector2(345, 400),
		Vector2(430, 610), Vector2(520, 800), Vector2(565, 360), Vector2(610, 560)]
	for i in kinds.size():
		_spawn_forced(kinds[i], fruits[i], spots[i])
	score = 640
	combo = 12
	_show_banner(t("rain"))
	await get_tree().create_timer(0.6).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	get_tree().quit()


func _take_menu_screenshot(path: String) -> void:
	_setup_screenshot_state()
	mode_index = 0
	fruit_index = 0
	_show_menu()
	await get_tree().create_timer(0.6).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	get_tree().quit()


# ---------------------------------------------------------------- guardado

func _default_missions() -> void:
	mission_progress = {}
	mission_claimed = {}
	for m in MISSIONS:
		mission_progress[m["id"]] = 0
		mission_claimed[m["id"]] = false


func _load_save() -> void:
	_default_missions()
	for f in FRUITS:
		best_by_fruit[f["id"]] = 0
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	best_score = int(cfg.get_value("game", "best", 0))
	coins = int(cfg.get_value("game", "coins", 0))
	farm_xp = int(cfg.get_value("game", "farm_xp", 0))
	muted = bool(cfg.get_value("game", "muted", false))
	shake_enabled = bool(cfg.get_value("game", "shake_enabled", true))
	lang = str(cfg.get_value("game", "lang", "es"))
	if lang not in ["es", "en"]:
		lang = "es"
	skin_index = clampi(int(cfg.get_value("game", "skin", 0)), 0, SKINS.size() - 1)
	var saved_skins: Array = cfg.get_value("game", "owned_skins", [true, false, false, false])
	for i in SKINS.size():
		owned_skins[i] = bool(saved_skins[i]) if i < saved_skins.size() else i == 0
	fruit_index = clampi(int(cfg.get_value("game", "fruit", 0)), 0, FRUITS.size() - 1)
	var saved_fruits: Array = cfg.get_value("game", "owned_fruits", [true])
	for i in FRUITS.size():
		owned_fruits[i] = bool(saved_fruits[i]) if i < saved_fruits.size() else i == 0
	owned_fruits[0] = true
	if not owned_fruits[fruit_index]:
		fruit_index = 0
	mode_index = clampi(int(cfg.get_value("game", "mode", 0)), 0, MODES.size() - 1)
	tutorial_seen = bool(cfg.get_value("game", "tutorial_seen", false))
	AdsManager.ads_removed = bool(cfg.get_value("game", "ads_removed", false))
	# Récords por modo/fruta; migración: el récord único antiguo pasa a
	# Clásico + melocotón si aún no hay datos nuevos.
	var saved_modes: Dictionary = cfg.get_value("records", "by_mode", {})
	for m in MODES:
		best_by_mode[m["id"]] = int(saved_modes.get(m["id"], 0))
	var saved_fruit_best: Dictionary = cfg.get_value("records", "by_fruit", {})
	for f in FRUITS:
		best_by_fruit[f["id"]] = int(saved_fruit_best.get(f["id"], 0))
	if saved_modes.is_empty() and best_score > 0:
		best_by_mode["classic"] = best_score
		best_by_fruit["peach"] = best_score
	mission_date = str(cfg.get_value("missions", "date", ""))
	var saved_progress: Dictionary = cfg.get_value("missions", "progress", {})
	var saved_claimed: Dictionary = cfg.get_value("missions", "claimed", {})
	for m in MISSIONS:
		mission_progress[m["id"]] = int(saved_progress.get(m["id"], 0))
		mission_claimed[m["id"]] = bool(saved_claimed.get(m["id"], false))


func _save() -> void:
	if smoke or screenshot_mode:
		return  # smoke/capturas no deben tocar el guardado real
	var cfg := ConfigFile.new()
	cfg.set_value("game", "best", best_score)
	cfg.set_value("game", "coins", coins)
	cfg.set_value("game", "farm_xp", farm_xp)
	cfg.set_value("game", "muted", muted)
	cfg.set_value("game", "shake_enabled", shake_enabled)
	cfg.set_value("game", "lang", lang)
	cfg.set_value("game", "skin", skin_index)
	cfg.set_value("game", "owned_skins", owned_skins)
	cfg.set_value("game", "fruit", fruit_index if owned_fruits[fruit_index] else 0)
	cfg.set_value("game", "owned_fruits", owned_fruits)
	cfg.set_value("game", "mode", mode_index)
	cfg.set_value("game", "tutorial_seen", tutorial_seen)
	cfg.set_value("game", "ads_removed", AdsManager.ads_removed)
	cfg.set_value("records", "by_mode", best_by_mode)
	cfg.set_value("records", "by_fruit", best_by_fruit)
	cfg.set_value("missions", "date", mission_date)
	cfg.set_value("missions", "progress", mission_progress)
	cfg.set_value("missions", "claimed", mission_claimed)
	cfg.save(SAVE_PATH)


func _reset_missions_if_new_day() -> void:
	var today := Time.get_date_string_from_system()
	if mission_date != today:
		mission_date = today
		_default_missions()
		_save()


# ---------------------------------------------------------------- partida

func _start_game() -> void:
	state = State.PLAYING
	score = 0
	lives = 3
	elapsed = 0.0
	combo = 0
	best_combo_run = 0
	caught_run = 0
	golden_run = 0
	pineapple_run = 0
	events_run = 0
	coins_run = 0
	xp_run = 0
	levelup_coins_run = 0
	revived = false
	missions_counted = false
	doubled = false
	basket_x = W / 2.0
	basket_target_x = W / 2.0
	spawn_timer = 0.4
	event_kind = ""
	event_timer = 0.0
	banner_timer = 0.0
	next_event_in = randf_range(13.0, 18.0)
	match mode_id():
		"classic":
			time_left = ROUND_SECONDS
		"timeattack":
			time_left = TIMEATTACK_START
		"zen":
			time_left = 0.0
			next_event_in = randf_range(22.0, 30.0)
	items.clear()
	particles.clear()
	floaters.clear()
	_build_hud()
	audio.start_music()


func _difficulty() -> float:
	match mode_id():
		"zen":
			return clampf(elapsed / 150.0, 0.0, 0.55)
		"timeattack":
			return clampf(elapsed / 75.0, 0.0, 1.0)
		_:
			return clampf(elapsed / ROUND_SECONDS, 0.0, 1.0)


func _spawn_forced(kind: int, fruit_idx: int, pos: Vector2) -> void:
	var speed := (randf_range(300.0, 430.0) + 330.0 * _difficulty())
	if kind == ItemKind.FRUIT:
		speed *= float(FRUITS[fruit_idx]["speed"])
	elif kind == ItemKind.QUEEN:
		speed *= 0.8
	items.append({
		"pos": pos, "vel": speed, "kind": kind, "fruit": fruit_idx,
		"rot": randf_range(-0.4, 0.4), "wobble": randf() * TAU,
	})


func _spawn_item() -> void:
	var roll := randf()
	var kind := ItemKind.FRUIT
	var bad_chance := 0.16 + 0.16 * _difficulty()
	if mode_id() == "zen":
		bad_chance *= 0.45  # Zen: pocos peligros, ritmo relajado
	if event_kind == "rain":
		bad_chance = 0.0  # la lluvia es solo fruta buena
	if roll < 0.018:
		kind = ItemKind.PINEAPPLE  # piña dorada: especial rara
	elif roll < 0.018 + 0.045:
		kind = ItemKind.GOLDEN
	elif roll < 0.063 + bad_chance * 0.55:
		kind = ItemKind.ROTTEN
	elif roll < 0.063 + bad_chance:
		kind = ItemKind.WASP
	var x := randf_range(56.0, W - 56.0)
	if kind == ItemKind.FRUIT and fruit()["id"] == "cherries":
		# Racimo de 3 cerezas escalonadas.
		for i in 3:
			_spawn_forced(kind, fruit_index, Vector2(clampf(x + (i - 1) * 52.0, 40.0, W - 40.0), -50.0 - i * 78.0))
	else:
		_spawn_forced(kind, fruit_index, Vector2(x, -50.0))


func _show_banner(text: String) -> void:
	banner_text = text
	banner_timer = 2.2
	if hud.has("banner") and is_instance_valid(hud["banner"]):
		hud["banner"].text = text


func _start_event() -> void:
	# En Zen solo versiones suaves (lluvia/viento flojo, sin reina).
	var options := ["rain", "wind"] if mode_id() == "zen" else ["rain", "wind", "queen"]
	var kind: String
	if smoke:
		kind = options[smoke_event_cycle % options.size()]
		smoke_event_cycle += 1
	else:
		kind = options[randi() % options.size()]
	event_kind = kind
	events_run += 1
	match kind:
		"rain":
			event_timer = 4.0
			_show_banner(t("rain"))
		"wind":
			event_timer = 6.0
			wind_dir = 1 if randf() < 0.5 else -1
			_show_banner(t("wind_r") if wind_dir > 0 else t("wind_l"))
		"queen":
			event_timer = 1.0
			_show_banner(t("queen"))
			_spawn_forced(ItemKind.QUEEN, fruit_index, Vector2(randf_range(110.0, W - 110.0), -70.0))
	audio.play("combo")


func _process(delta: float) -> void:
	for c in clouds:
		c["pos"].x += c["speed"] * delta
		if c["pos"].x > W + 160.0:
			c["pos"].x = -160.0
	if state == State.PLAYING:
		if smoke:  # piloto del smoke test
			var nearest: Dictionary = {}
			for item in items:
				if item["kind"] in [ItemKind.FRUIT, ItemKind.GOLDEN, ItemKind.PINEAPPLE]:
					if nearest.is_empty() or item["pos"].y > nearest["pos"].y:
						nearest = item
			if not nearest.is_empty():
				basket_target_x = clampf(nearest["pos"].x, basket_w() / 2.0, W - basket_w() / 2.0)
		elapsed += delta
		if mode_id() != "zen":
			time_left -= delta
			if time_left <= 0.0:
				time_left = 0.0
				_end_game()
		if smoke and ((mode_id() == "zen" and elapsed >= 16.0) or (mode_id() == "timeattack" and elapsed >= 28.0)):
			_end_game()
		if state == State.PLAYING:
			# Eventos
			if event_timer > 0.0:
				event_timer -= delta
				if event_timer <= 0.0:
					event_kind = ""
			else:
				next_event_in -= delta
				if next_event_in <= 0.0:
					_start_event()
					next_event_in = randf_range(22.0, 32.0) if mode_id() == "zen" else randf_range(15.0, 23.0)
			if banner_timer > 0.0:
				banner_timer -= delta
				if banner_timer <= 0.0 and hud.has("banner") and is_instance_valid(hud["banner"]):
					hud["banner"].text = ""
			spawn_timer -= delta
			if spawn_timer <= 0.0:
				_spawn_item()
				var base := lerpf(0.85, 0.42, _difficulty())
				if mode_id() == "zen":
					base *= 1.35
				if fruit()["id"] == "cherries":
					base *= 3.4  # racimos de 3: menos spawns, mismo ritmo
				if event_kind == "rain":
					base = 0.16
				spawn_timer = base * randf_range(0.8, 1.2)
			var prev_x := basket_x
			basket_x = lerpf(basket_x, basket_target_x, clampf(delta * 14.0, 0.0, 1.0))
			basket_tilt = clampf((basket_x - prev_x) * 0.012, -0.35, 0.35)
			_update_items(delta)
	leaf_timer -= delta
	if leaf_timer <= 0.0 and leaves.size() < 26:
		leaf_timer = randf_range(0.25, 0.7)
		leaves.append({"pos": Vector2(randf_range(20.0, W - 20.0), randf_range(520.0, 900.0)),
			"vel": Vector2(randf_range(-26.0, 26.0), randf_range(28.0, 58.0)),
			"rot": randf() * TAU, "spin": randf_range(-2.2, 2.2), "life": randf_range(3.0, 5.5)})
	var alive_leaves: Array = []
	for lf in leaves:
		lf["life"] -= delta
		lf["rot"] += lf["spin"] * delta
		lf["pos"] += lf["vel"] * delta + Vector2(sin(Time.get_ticks_msec() / 420.0 + lf["rot"]) * 22.0 * delta, 0)
		if lf["life"] > 0.0 and lf["pos"].y < H - 60.0:
			alive_leaves.append(lf)
	leaves = alive_leaves
	_update_fx(delta)
	basket_squash = maxf(0.0, basket_squash - delta * 5.0)
	basket_bounce = maxf(0.0, basket_bounce - delta * 4.0)
	flash_timer = maxf(0.0, flash_timer - delta)
	shake = maxf(0.0, shake - delta * 30.0)
	_update_hud()
	queue_redraw()


func _is_good(kind: int) -> bool:
	return kind in [ItemKind.FRUIT, ItemKind.GOLDEN, ItemKind.PINEAPPLE]


func _update_items(delta: float) -> void:
	var bw := basket_w()
	var basket_rect := Rect2(basket_x - bw / 2.0, BASKET_Y - 26.0, bw, 60.0)
	var remaining: Array = []
	for item in items:
		item["wobble"] += delta * 6.0
		item["pos"].y += item["vel"] * delta
		if item["kind"] in [ItemKind.WASP, ItemKind.QUEEN]:
			item["pos"].x += sin(item["wobble"]) * (90.0 if item["kind"] == ItemKind.QUEEN else 130.0) * delta
		if event_kind == "wind":
			var strength := 75.0 if mode_id() == "zen" else 150.0
			item["pos"].x += wind_dir * strength * delta
		item["pos"].x = clampf(item["pos"].x, 24.0, W - 24.0)
		var pos: Vector2 = item["pos"]
		if basket_rect.has_point(pos):
			_catch_item(item)
			if state != State.PLAYING:
				return
			continue
		if pos.y > H - 90.0:
			if _is_good(item["kind"]):
				_miss_item(pos)
			continue
		remaining.append(item)
	items = remaining


func _miss_item(pos: Vector2) -> void:
	match mode_id():
		"zen":
			pass  # Zen: fallar no castiga ni rompe el combo
		"timeattack":
			combo = 0
			time_left = maxf(0.0, time_left - 1.0)
			_add_floater(Vector2(pos.x, H - 150.0), "-1s", Color(1, 0.45, 0.4))
			if time_left <= 0.0:
				_end_game()
		_:
			combo = 0
	_spawn_particles(Vector2(pos.x, H - 80.0), _fruit_color(fruit_index), 16)


func _combo_mult() -> int:
	return 1 + mini(combo / int(fruit()["combo_step"]), 4)


func _add_time(seconds: float) -> void:
	match mode_id():
		"classic":
			time_left = minf(time_left + seconds, ROUND_SECONDS)
		"timeattack":
			time_left = minf(time_left + seconds, TIMEATTACK_CAP)


func _catch_item(item: Dictionary) -> void:
	var pos: Vector2 = item["pos"]
	match item["kind"]:
		ItemKind.FRUIT:
			basket_squash = 1.0
			basket_bounce = 1.0
			combo += 1
			best_combo_run = maxi(best_combo_run, combo)
			caught_run += 1
			var mult := _combo_mult()
			var points := int(fruit()["points"]) * mult
			score += points
			if mode_id() == "timeattack":
				_add_time(1.0)
				_add_floater(pos, "+%d  +1s" % points, Color(1, 1, 1))
			else:
				_add_floater(pos, "+%d" % points, Color(1, 1, 1))
			if combo > 0 and combo % int(fruit()["combo_step"]) == 0:
				_add_floater(Vector2(basket_x, BASKET_Y - 140.0), t("combo") % mult, Color(1, 0.55 + 0.1 * mult, 0.15), 40 + mult * 9)
				audio.play("combo")
			else:
				audio.play("catch")
			_spawn_particles(pos, _fruit_color(int(item["fruit"])), 10)
		ItemKind.GOLDEN:
			basket_squash = 1.0
			flash_timer = 0.3
			flash_color = Color(1, 0.9, 0.4)
			combo += 1
			caught_run += 1
			golden_run += 1
			score += 50
			_add_time(2.0 if mode_id() == "classic" else 3.0)
			_add_floater(pos, "+50  +2s", Color(1, 0.85, 0.2))
			audio.play("golden")
			_spawn_particles(pos, Color(1, 0.85, 0.2), 22)
		ItemKind.PINEAPPLE:
			basket_squash = 1.0
			flash_timer = 0.45
			flash_color = Color(1, 0.82, 0.2)
			combo += 1
			caught_run += 1
			pineapple_run += 1
			score += 100
			_add_time(5.0)
			_add_floater(pos, "🍍 +100  +5s", Color(1, 0.8, 0.2))
			audio.play("golden")
			_spawn_particles(pos, Color(1, 0.75, 0.2), 34)
		ItemKind.ROTTEN, ItemKind.WASP, ItemKind.QUEEN:
			var queen: bool = item["kind"] == ItemKind.QUEEN
			combo = 0
			shake = (22.0 if queen else 14.0) if shake_enabled else 0.0
			audio.play("bad" if item["kind"] == ItemKind.ROTTEN else "wasp")
			_spawn_particles(pos, Color(0.9, 0.75, 0.2) if queen else Color(0.55, 0.7, 0.3), 26 if queen else 14)
			if OS.has_feature("mobile"):
				Input.vibrate_handheld(160 if queen else 90)
			match mode_id():
				"zen":
					_add_floater(pos, "🐝", Color(1, 0.6, 0.4))
				"timeattack":
					var penalty := 6.0 if queen else 3.0
					time_left = maxf(0.0, time_left - penalty)
					_add_floater(pos, "-%ds" % int(penalty), Color(1, 0.4, 0.4))
					if time_left <= 0.0:
						_end_game()
				_:
					lives = maxi(0, lives - (2 if queen else 1))
					_add_floater(pos, "💔💔" if queen else "💔", Color(1, 0.4, 0.4))
					if lives <= 0:
						_end_game()


func _end_game() -> void:
	if state not in [State.PLAYING, State.PAUSED]:
		return
	state = State.GAMEOVER
	audio.stop_music()
	audio.play("gameover")
	coins_run = score / 10 + caught_run / 5
	coins += coins_run
	# Progresión: XP por partida y fruta atrapada; recompensa al subir.
	var level_before := farm_level()
	xp_run = 10 + caught_run + score / 50
	farm_xp += xp_run
	var level_after := farm_level()
	levelup_coins_run = 0
	if level_after > level_before:
		levelup_coins_run = 50 * (level_after - level_before)
		coins += levelup_coins_run
	var is_best := score > int(best_by_mode[mode_id()])
	if is_best:
		best_by_mode[mode_id()] = score
	if score > int(best_by_fruit[fruit()["id"]]):
		best_by_fruit[fruit()["id"]] = score
	best_score = maxi(best_score, score)
	# Misiones diarias (una sola vez por partida, aunque revivas)
	if not missions_counted:
		missions_counted = true
		mission_progress["catch"] = int(mission_progress["catch"]) + caught_run
		mission_progress["golden"] = int(mission_progress["golden"]) + golden_run + pineapple_run
		mission_progress["score"] = maxi(int(mission_progress["score"]), score)
		if mode_id() == "zen":
			mission_progress["zen_catch"] = int(mission_progress["zen_catch"]) + caught_run
		if mode_id() == "timeattack":
			mission_progress["timeattack_score"] = maxi(int(mission_progress["timeattack_score"]), score)
		mission_progress["events"] = int(mission_progress["events"]) + events_run
	_save()
	if smoke:
		smoke_results.append("%s/%s score=%d caught=%d golden=%d pineapple=%d events=%d lives=%d coins=%d xp=%d" % [
			mode_id(), fruit()["id"], score, caught_run, golden_run, pineapple_run,
			events_run, lives, coins_run, xp_run])
		_smoke_next()
		return
	AdsManager.notify_game_finished()
	_show_gameover(is_best)


func _spawn_particles(pos: Vector2, color: Color, count: int) -> void:
	# Pooling: reutiliza diccionarios de partículas muertas (tope 320).
	for i in count:
		if particles.size() >= 320:
			return
		var angle := randf() * TAU
		var speed := randf_range(60.0, 280.0)
		var p: Dictionary = particle_pool.pop_back() if not particle_pool.is_empty() else {}
		p["pos"] = pos
		p["vel"] = Vector2(cos(angle), sin(angle) - 0.6) * speed
		p["life"] = randf_range(0.3, 0.75)
		p["color"] = color
		p["size"] = randf_range(4.0, 10.0)
		particles.append(p)


func _add_floater(pos: Vector2, text: String, color: Color, size_px: int = 40) -> void:
	floaters.append({"pos": pos + Vector2(0, -30), "text": text, "life": 0.9, "color": color, "size": size_px})


func _update_fx(delta: float) -> void:
	var alive: Array = []
	for p in particles:
		p["life"] -= delta
		p["pos"] += p["vel"] * delta
		p["vel"].y += 520.0 * delta
		if p["life"] > 0.0:
			alive.append(p)
		elif particle_pool.size() < 320:
			particle_pool.append(p)
	particles = alive
	var alive_f: Array = []
	for f in floaters:
		f["life"] -= delta
		f["pos"].y -= 90.0 * delta
		if f["life"] > 0.0:
			alive_f.append(f)
	floaters = alive_f


func _input(event: InputEvent) -> void:
	if state != State.PLAYING:
		return
	var half := basket_w() / 2.0
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		if dragging:
			basket_target_x = clampf(event.position.x, half, W - half)
	elif event is InputEventMouseMotion and dragging:
		basket_target_x = clampf(event.position.x, half, W - half)
	elif event is InputEventScreenTouch:
		dragging = event.pressed
		if dragging:
			basket_target_x = clampf(event.position.x, half, W - half)
	elif event is InputEventScreenDrag:
		basket_target_x = clampf(event.position.x, half, W - half)
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_LEFT or event.keycode == KEY_A:
			basket_target_x = clampf(basket_target_x - 90.0, half, W - half)
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
			basket_target_x = clampf(basket_target_x + 90.0, half, W - half)
		elif event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			_pause()


# ---------------------------------------------------------------- dibujo

func _fruit_color(idx: int) -> Color:
	return [Color(1, 0.62, 0.35), Color(0.92, 0.22, 0.2), Color(0.62, 0.82, 0.32),
		Color(0.85, 0.12, 0.28), Color(0.25, 0.72, 0.35), Color(0.55, 0.32, 0.85)][idx]


func _draw() -> void:
	var offset := Vector2(randf_range(-shake, shake), randf_range(-shake, shake)) if shake > 0.0 else Vector2.ZERO
	draw_set_transform(offset, 0.0, Vector2.ONE)
	_draw_background()
	if state == State.MENU:
		for i in FRUITS.size():
			_draw_fruit_shape(Vector2(300 + i * 52, 54), i, 21.0, 0.0)
		pass  # la fruta del selector va como emoji en la etiqueta (capa UI)
	for item in items:
		# Sombra suave en el suelo: crece y se oscurece al acercarse.
		var ip: Vector2 = item["pos"]
		var prox := clampf(ip.y / BASKET_Y, 0.0, 1.0)
		var sh_r := lerpf(16.0, 40.0, prox)
		var sh := PackedVector2Array()
		for k in 20:
			var a := TAU * float(k) / 20.0
			sh.append(Vector2(ip.x + cos(a) * sh_r, H - 88.0 + sin(a) * sh_r * 0.28))
		draw_colored_polygon(sh, Color(0.1, 0.25, 0.1, lerpf(0.08, 0.3, prox)))
		_draw_item(item)
	if flash_timer > 0.0:
		draw_rect(Rect2(0, 0, W, H), Color(flash_color, flash_timer * 0.55))
	if state in [State.PLAYING, State.PAUSED, State.GAMEOVER]:
		_draw_basket()
	if state == State.PLAYING and event_kind == "wind":
		# Indicador de dirección del viento.
		var font0 := get_theme_default_font()
		var arrow := "💨 ➡️➡️➡️" if wind_dir > 0 else "⬅️⬅️⬅️ 💨"
		draw_string(font0, Vector2(160, 190), arrow, HORIZONTAL_ALIGNMENT_CENTER, 400, 44, Color(1, 1, 1, 0.9))
	for p in particles:
		var c: Color = p["color"]
		c.a = clampf(p["life"] * 2.0, 0.0, 1.0)
		draw_circle(p["pos"], p["size"], c)
	var font := get_theme_default_font()
	for f in floaters:
		var c: Color = f["color"]
		c.a = clampf(f["life"] * 1.6, 0.0, 1.0)
		draw_string(font, f["pos"] + Vector2(-140, 0), f["text"], HORIZONTAL_ALIGNMENT_CENTER, 280, int(f.get("size", 40)), c)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _sky_colors() -> Array:
	match mode_id():
		"zen":  # atardecer
			return [Color(0.98, 0.55, 0.42), Color(1.0, 0.82, 0.58), Color(1, 0.62, 0.35), Vector2(360, 430)]
		"timeattack":  # mediodía intenso
			return [Color(0.25, 0.68, 0.98), Color(0.75, 0.93, 1.0), Color(1, 0.95, 0.55), Vector2(360, 92)]
		_:  # clásico: día
			return [Color(0.45, 0.78, 0.96), Color(0.88, 0.96, 1.0), Color(1, 0.9, 0.45), Vector2(618, 108)]


func _draw_background() -> void:
	var sky := _sky_colors()
	for i in 24:
		var f := float(i) / 24.0
		var col: Color = sky[0].lerp(sky[1], f)
		draw_rect(Rect2(0, f * H * 0.72, W, H * 0.72 / 24.0 + 2.0), col)
	var sun_pos: Vector2 = sky[3]
	var sun_col: Color = sky[2]
	draw_circle(sun_pos, 52, sun_col)
	draw_circle(sun_pos, 78, Color(sun_col, 0.22))
	draw_circle(sun_pos, 110, Color(sun_col, 0.1))
	for c in clouds:
		var p: Vector2 = c["pos"]
		var s: float = c["scale"]
		var col := Color(1, 1, 1, 0.92)
		draw_circle(p, 34 * s, col)
		draw_circle(p + Vector2(38 * s, 6 * s), 26 * s, col)
		draw_circle(p + Vector2(-38 * s, 8 * s), 24 * s, col)
	# Colinas con parallax según la posición de la caja.
	var par := (basket_x - W / 2.0) * 0.045
	var hill_far := Color(0.62, 0.8, 0.5) if mode_id() != "zen" else Color(0.72, 0.55, 0.45)
	var hill_near := Color(0.48, 0.72, 0.38) if mode_id() != "zen" else Color(0.55, 0.48, 0.36)
	draw_circle(Vector2(60 - par * 0.5, 960), 300, hill_far)
	draw_circle(Vector2(680 - par * 0.5, 980), 320, hill_far)
	draw_circle(Vector2(90 - par, 1030), 330, hill_near.lightened(0.08))
	draw_circle(Vector2(650 - par, 1050), 360, hill_near)
	draw_rect(Rect2(0, 1050, W, H - 1050), Color(0.5, 0.55, 0.32) if mode_id() == "zen" else Color(0.42, 0.68, 0.34))
	for i in 7:
		var y := 1080.0 + i * 30.0
		draw_line(Vector2(0, y), Vector2(W, y), Color(0.36, 0.6, 0.3), 5.0)
	_draw_tree(Vector2(58, 1010), 1.15, 0)
	_draw_tree(Vector2(668, 990), 1.3, 1)
	_draw_tree(Vector2(150, 930), 0.75, 3)
	_draw_tree(Vector2(580, 920), 0.7, 5)
	for lf in leaves:
		var lp: Vector2 = lf["pos"]
		var d := Vector2(cos(lf["rot"]), sin(lf["rot"]))
		var n := Vector2(-d.y, d.x)
		var alpha := clampf(lf["life"], 0.0, 1.0) * 0.85
		draw_colored_polygon(PackedVector2Array([
			lp + d * 13.0, lp + n * 6.0, lp - d * 13.0, lp - n * 6.0]),
			Color(0.35, 0.68, 0.3, alpha))


func _draw_tree(base: Vector2, s: float, fruit_idx: int) -> void:
	draw_rect(Rect2(base.x - 13 * s, base.y - 130 * s, 26 * s, 130 * s), Color(0.45, 0.3, 0.17))
	var canopy := base + Vector2(0, -190 * s)
	for off in [Vector2(0, 0), Vector2(-62, 34), Vector2(62, 34), Vector2(-34, -44), Vector2(36, -40)]:
		draw_circle(canopy + off * s, 66 * s, Color(0.3, 0.62, 0.28))
	for off in [Vector2(-40, -10), Vector2(30, 20), Vector2(0, -58), Vector2(58, -24), Vector2(-66, 30)]:
		draw_circle(canopy + off * s, 15 * s, _fruit_color(fruit_idx))
		draw_circle(canopy + off * s + Vector2(-4, -4) * s, 6 * s, Color(1, 1, 1, 0.45))


func _draw_leaf(pos: Vector2, r: float) -> void:
	draw_line(pos + Vector2(0, -r * 0.85), pos + Vector2(5, -r * 1.2), Color(0.45, 0.3, 0.17), 5.0)
	var leaf := PackedVector2Array([
		pos + Vector2(4, -r * 1.1), pos + Vector2(r * 0.85, -r * 1.4),
		pos + Vector2(r * 0.95, -r * 0.9), pos + Vector2(r * 0.3, -r * 0.8)])
	draw_colored_polygon(leaf, Color(0.3, 0.66, 0.3))


func _draw_fruit_shape(pos: Vector2, idx: int, r: float, rot: float) -> void:
	match str(FRUITS[idx]["id"]):
		"peach":
			draw_circle(pos, r, Color(0.94, 0.48, 0.28))
			draw_circle(pos + Vector2(-r * 0.14, -r * 0.16), r * 0.86, Color(1, 0.62, 0.35))
			draw_circle(pos + Vector2(-r * 0.34, -r * 0.36), r * 0.5, Color(1, 0.82, 0.5))
			draw_arc(pos, r * 0.92, -1.2 + rot, 1.2 + rot, 24, Color(0.85, 0.42, 0.24), 4.0)
			_draw_leaf(pos, r)
		"apple":
			draw_circle(pos + Vector2(-r * 0.34, r * 0.14), r * 0.8, Color(0.78, 0.14, 0.14))
			draw_circle(pos + Vector2(r * 0.34, r * 0.14), r * 0.8, Color(0.84, 0.17, 0.15))
			draw_circle(pos + Vector2(-r * 0.36, -r * 0.02), r * 0.72, Color(0.93, 0.24, 0.2))
			draw_circle(pos + Vector2(r * 0.32, -r * 0.02), r * 0.72, Color(0.96, 0.3, 0.24))
			draw_circle(pos + Vector2(-r * 0.42, -r * 0.3), r * 0.3, Color(1, 0.65, 0.55))
			_draw_leaf(pos + Vector2(0, -r * 0.35), r * 0.9)
		"pear":
			draw_circle(pos + Vector2(0, r * 0.38), r * 0.82, Color(0.66, 0.85, 0.34))
			draw_circle(pos + Vector2(0, -r * 0.42), r * 0.52, Color(0.72, 0.88, 0.4))
			draw_circle(pos + Vector2(-r * 0.3, r * 0.15), r * 0.28, Color(0.88, 0.96, 0.6))
			_draw_leaf(pos + Vector2(0, -r * 0.55), r * 0.85)
		"cherries":
			draw_line(pos + Vector2(-r * 0.55, r * 0.25), pos + Vector2(r * 0.7, -r * 1.25), Color(0.3, 0.55, 0.25), 5.0)
			draw_line(pos + Vector2(r * 0.65, r * 0.55), pos + Vector2(r * 0.7, -r * 1.25), Color(0.3, 0.55, 0.25), 5.0)
			draw_circle(pos + Vector2(-r * 0.58, r * 0.55), r * 0.78, Color(0.85, 0.1, 0.26))
			draw_circle(pos + Vector2(r * 0.68, r * 0.82), r * 0.72, Color(0.78, 0.08, 0.22))
			draw_circle(pos + Vector2(-r * 0.82, r * 0.3), r * 0.24, Color(1, 0.7, 0.72))
			draw_circle(pos + Vector2(r * 0.45, r * 0.58), r * 0.2, Color(1, 0.7, 0.72))
			_draw_leaf(pos + Vector2(r * 0.45, -r * 0.85), r * 0.8)
		"watermelon":
			# Elipse grande con franjas y corte rosado.
			var pts := PackedVector2Array()
			for i in 36:
				var a := TAU * float(i) / 36.0
				pts.append(pos + Vector2(cos(a) * r, sin(a) * r * 0.82))
			draw_colored_polygon(pts, Color(0.22, 0.66, 0.32))
			for sx in [-0.62, -0.3, 0.0, 0.3, 0.62]:
				draw_arc(pos + Vector2(sx * r, 0), r * 0.62, -1.25, 1.25, 20, Color(0.13, 0.45, 0.22), 7.0)
			draw_circle(pos + Vector2(r * 0.42, -r * 0.34), r * 0.2, Color(0.98, 0.45, 0.52))
			draw_circle(pos + Vector2(r * 0.42, -r * 0.34), r * 0.12, Color(1, 0.6, 0.62))
			_draw_leaf(pos + Vector2(-r * 0.2, -r * 0.55), r * 0.7)
		"grapes":
			var offsets := [Vector2(-0.55, -0.45), Vector2(0.05, -0.62), Vector2(0.62, -0.4),
				Vector2(-0.62, 0.08), Vector2(0.0, -0.05), Vector2(0.62, 0.12),
				Vector2(-0.32, 0.58), Vector2(0.34, 0.6), Vector2(0.0, 1.05)]
			for off in offsets:
				draw_circle(pos + off * r * 0.72, r * 0.46, Color(0.52, 0.3, 0.85))
				draw_circle(pos + off * r * 0.72 + Vector2(-r * 0.14, -r * 0.14), r * 0.15, Color(0.82, 0.68, 1.0))
			_draw_leaf(pos + Vector2(0, -r * 0.75), r * 0.9)


func _draw_pineapple(pos: Vector2, r: float) -> void:
	draw_circle(pos, r * 1.45, Color(1, 0.85, 0.2, 0.3 + 0.15 * sin(Time.get_ticks_msec() / 120.0)))
	var pts := PackedVector2Array()
	for i in 36:
		var a := TAU * float(i) / 36.0
		pts.append(pos + Vector2(cos(a) * r * 0.82, sin(a) * r * 1.08))
	draw_colored_polygon(pts, Color(0.98, 0.72, 0.16))
	for d in [-0.55, -0.18, 0.18, 0.55]:
		draw_line(pos + Vector2(d * r - r * 0.45, -r * 0.75), pos + Vector2(d * r + r * 0.45, r * 0.85), Color(0.82, 0.52, 0.1), 5.0)
		draw_line(pos + Vector2(d * r + r * 0.45, -r * 0.75), pos + Vector2(d * r - r * 0.45, r * 0.85), Color(0.82, 0.52, 0.1), 5.0)
	for a in [-0.7, -0.35, 0.0, 0.35, 0.7]:
		var tip := pos + Vector2(sin(a) * r * 0.95, -r * 1.75)
		draw_colored_polygon(PackedVector2Array([
			pos + Vector2(-r * 0.18, -r * 0.95), pos + Vector2(r * 0.18, -r * 0.95), tip]),
			Color(0.24, 0.66, 0.3))
	_draw_star(pos + Vector2(r * 0.85, -r * 1.1), 13.0, Color(1, 0.95, 0.6))


func _draw_wasp(pos: Vector2, scale_f: float, queen: bool) -> void:
	var flap := sin(Time.get_ticks_msec() / 28.0) * 0.5
	draw_circle(pos + Vector2(-20, -18 + flap * 8.0) * scale_f, 15 * scale_f, Color(1, 1, 1, 0.75))
	draw_circle(pos + Vector2(20, -18 - flap * 8.0) * scale_f, 15 * scale_f, Color(1, 1, 1, 0.75))
	draw_circle(pos, 24 * scale_f, Color(0.98, 0.8, 0.15))
	for sx in [-12.0, 2.0, 15.0]:
		draw_line(pos + Vector2(sx, -20) * scale_f, pos + Vector2(sx, 20) * scale_f, Color(0.15, 0.12, 0.1), 8.0 * scale_f)
	draw_circle(pos + Vector2(-26, 2) * scale_f, 13 * scale_f, Color(0.2, 0.16, 0.12))
	draw_circle(pos + Vector2(-30, -2) * scale_f, 4 * scale_f, Color(1, 0.3, 0.3))
	var sting := PackedVector2Array([pos + Vector2(22, -6) * scale_f, pos + Vector2(42, 0) * scale_f, pos + Vector2(22, 6) * scale_f])
	draw_colored_polygon(sting, Color(0.15, 0.12, 0.1))
	if queen:
		# Corona dorada de la reina.
		var base := pos + Vector2(-26, -22) * scale_f
		var crown := PackedVector2Array([
			base + Vector2(-18, 8) * scale_f, base + Vector2(-18, -14) * scale_f,
			base + Vector2(-6, -2) * scale_f, base + Vector2(0, -20) * scale_f,
			base + Vector2(7, -2) * scale_f, base + Vector2(18, -14) * scale_f,
			base + Vector2(18, 8) * scale_f])
		draw_colored_polygon(crown, Color(1, 0.82, 0.15))
		draw_circle(base + Vector2(0, -22) * scale_f, 5 * scale_f, Color(0.92, 0.25, 0.35))


func _draw_item(item: Dictionary) -> void:
	var pos: Vector2 = item["pos"]
	match item["kind"]:
		ItemKind.FRUIT:
			var fr := float(FRUITS[int(item["fruit"])]["radius"])
			_draw_fruit_shape(pos, int(item["fruit"]), fr, item["rot"])
			draw_circle(pos + Vector2(-fr * 0.38, -fr * 0.42), fr * 0.15, Color(1, 1, 1, 0.4))
			draw_circle(pos + Vector2(-fr * 0.44, -fr * 0.5), fr * 0.09, Color(1, 1, 1, 0.85))
		ItemKind.GOLDEN:
			draw_circle(pos, 46, Color(1, 0.85, 0.2, 0.3 + 0.15 * sin(Time.get_ticks_msec() / 120.0)))
			_draw_fruit_shape(pos, int(item["fruit"]), 35.0, item["rot"])
			_draw_star(pos + Vector2(28, -32), 12.0, Color(1, 0.95, 0.6))
		ItemKind.PINEAPPLE:
			_draw_pineapple(pos, 36.0)
		ItemKind.ROTTEN:
			_draw_fruit_shape(pos, int(item["fruit"]), 34.0, item["rot"])
			draw_circle(pos, 34, Color(0.5, 0.58, 0.28, 0.55))
			draw_circle(pos + Vector2(-12, 8), 9, Color(0.4, 0.48, 0.24))
			draw_circle(pos + Vector2(14, -6), 7, Color(0.4, 0.48, 0.24))
			for ex in [-12.0, 12.0]:
				draw_line(pos + Vector2(ex - 6, -16), pos + Vector2(ex + 6, -4), Color(0.25, 0.3, 0.15), 4.0)
				draw_line(pos + Vector2(ex - 6, -4), pos + Vector2(ex + 6, -16), Color(0.25, 0.3, 0.15), 4.0)
		ItemKind.WASP:
			_draw_wasp(pos, 1.0, false)
		ItemKind.QUEEN:
			draw_circle(pos, 58, Color(0.95, 0.3, 0.3, 0.22 + 0.1 * sin(Time.get_ticks_msec() / 110.0)))
			_draw_wasp(pos, 1.65, true)


func _draw_star(center: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var angle := -PI / 2.0 + i * PI / 5.0
		var rad := r if i % 2 == 0 else r * 0.45
		pts.append(center + Vector2(cos(angle), sin(angle)) * rad)
	draw_colored_polygon(pts, color)


func _draw_basket() -> void:
	var skin: Dictionary = SKINS[skin_index]
	var bw := basket_w()
	var squash_y := 1.0 - 0.16 * basket_squash
	var bounce_y := -14.0 * sin(basket_bounce * PI)
	draw_set_transform(Vector2(basket_x, BASKET_Y + bounce_y), basket_tilt, Vector2(1.0 + 0.1 * basket_squash, squash_y))
	draw_circle(Vector2(0, -78), 34, Color(0.96, 0.76, 0.6))
	draw_arc(Vector2(0, -84), 34, PI, TAU, 24, skin["hat"], 20.0)
	draw_rect(Rect2(-52, -92, 104, 12), skin["hat"])
	for ex in [-12.0, 12.0]:
		draw_circle(Vector2(ex, -74), 4.5, Color(0.15, 0.12, 0.1))
	draw_arc(Vector2(0, -64), 13, 0.25, PI - 0.25, 16, Color(0.6, 0.35, 0.25), 4.0)
	draw_circle(Vector2(-22, -62), 7, Color(1, 0.62, 0.55, 0.7))
	draw_circle(Vector2(22, -62), 7, Color(1, 0.62, 0.55, 0.7))
	var half := bw / 2.0
	var box := PackedVector2Array([
		Vector2(-half, -34), Vector2(half, -34), Vector2(half - 22, 58), Vector2(-half + 22, 58)])
	draw_colored_polygon(box, skin["wood"])
	draw_rect(Rect2(-half - 6, -48, bw + 12, 22), skin["dark"])
	var slats := int(bw / 42.0)
	for i in slats:
		var x := -half + 24.0 + i * 42.0
		draw_line(Vector2(x, -24), Vector2(x - 6, 52), skin["dark"], 6.0)
	draw_line(Vector2(-half + 8, 14), Vector2(half - 8, 14), skin["dark"], 6.0)
	# Vetas de madera y nudos.
	var grain: Color = skin["dark"]
	grain.a = 0.45
	for gy in [-12.0, 2.0, 30.0, 44.0]:
		var pts := PackedVector2Array()
		for k in 13:
			var gx := -half + 14.0 + (bw - 28.0) * float(k) / 12.0
			pts.append(Vector2(gx, gy + sin(float(k) * 1.7 + gy) * 3.0))
		draw_polyline(pts, grain, 2.5)
	draw_arc(Vector2(-half * 0.45, 24), 8.0, 0, TAU, 20, grain, 2.5)
	draw_arc(Vector2(half * 0.5, -4), 6.0, 0, TAU, 20, grain, 2.5)
	if combo >= 5:
		_draw_fruit_shape(Vector2(-42, -54), fruit_index, 21.0, 0.0)
		_draw_fruit_shape(Vector2(6, -60), fruit_index, 23.0, 0.0)
		_draw_fruit_shape(Vector2(50, -52), fruit_index, 19.0, 0.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------- interfaz

func _clear_ui() -> void:
	for child in ui_layer.get_children():
		child.queue_free()
	hud.clear()


func _label(text: String, pos: Vector2, size_px: int, color := Color.WHITE, width := 640.0) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(width, size_px * 2.2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 3)
	ui_layer.add_child(l)
	return l


func _button(text: String, pos: Vector2, btn_size: Vector2, color: Color, font_px := 36) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = btn_size
	b.add_theme_font_size_override("font_size", font_px)
	var normal := StyleBoxFlat.new()
	normal.bg_color = color
	normal.corner_radius_top_left = 26
	normal.corner_radius_top_right = 26
	normal.corner_radius_bottom_left = 26
	normal.corner_radius_bottom_right = 26
	normal.shadow_color = Color(0, 0, 0, 0.3)
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0, 4)
	normal.border_color = Color(1, 1, 1, 0.35)
	normal.set_border_width_all(2)
	var hover := normal.duplicate()
	hover.bg_color = color.lightened(0.12)
	var pressed := normal.duplicate()
	pressed.bg_color = color.darkened(0.12)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_color_override("font_color", Color.WHITE)
	ui_layer.add_child(b)
	return b


func _panel(pos: Vector2, panel_size: Vector2) -> void:
	var p := Panel.new()
	p.position = pos
	p.size = panel_size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 0.98, 0.94, 0.96)
	style.corner_radius_top_left = 32
	style.corner_radius_top_right = 32
	style.corner_radius_bottom_left = 32
	style.corner_radius_bottom_right = 32
	style.shadow_color = Color(0, 0, 0, 0.3)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 5)
	style.border_color = Color(0.85, 0.7, 0.5, 0.6)
	style.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", style)
	ui_layer.add_child(p)


func _show_menu() -> void:
	state = State.MENU
	items.clear()
	_clear_ui()
	audio.stop_music()
	_label("COSECHA RUSH", Vector2(20, 92), 78, Color(0.85, 0.35, 0.15), 680)
	_label(t("tagline"), Vector2(40, 182), 30, Color(0.25, 0.4, 0.2))
	# Nivel de granja + barra de XP
	var xp_in_level := farm_xp % XP_PER_LEVEL
	_label("🌱 %s   ·   %d/%d XP" % [t("level") % farm_level(), xp_in_level, XP_PER_LEVEL],
		Vector2(40, 268), 32, Color(0.25, 0.45, 0.2))
	var xp_bg := ColorRect.new()
	xp_bg.color = Color(0, 0, 0, 0.25)
	xp_bg.position = Vector2(160, 318)
	xp_bg.size = Vector2(400, 16)
	ui_layer.add_child(xp_bg)
	var xp_fill := ColorRect.new()
	xp_fill.color = Color(0.45, 0.85, 0.35)
	xp_fill.position = Vector2(160, 318)
	xp_fill.size = Vector2(400.0 * float(xp_in_level) / XP_PER_LEVEL, 16)
	ui_layer.add_child(xp_fill)
	_label("🪙 %d      🏆 %s: %d" % [coins, t("best_mode"), int(best_by_mode[mode_id()])],
		Vector2(40, 342), 34, Color(0.3, 0.25, 0.15))
	_panel(Vector2(24, 390), Vector2(672, 132))
	_panel(Vector2(24, 530), Vector2(672, 122))
	# Selector de modo
	for i in MODES.size():
		var m: Dictionary = MODES[i]
		var selected := i == mode_index
		var btn := _button("%s %s" % [m["emoji"], m["name_" + lang]],
			Vector2(36 + i * 222, 404), Vector2(210, 70),
			Color(0.92, 0.45, 0.18) if selected else Color(0.45, 0.55, 0.65), 27)
		btn.pressed.connect(func() -> void:
			mode_index = i
			menu_msg = ""
			audio.play("click")
			_save()
			_show_menu()
		)
	_label(str(MODES[mode_index]["desc_" + lang]), Vector2(40, 480), 26, Color(0.3, 0.35, 0.25))
	# Selector de fruta (con compra si está bloqueada)
	var f := fruit()
	var owned: bool = owned_fruits[fruit_index]
	var prev := _button("◀", Vector2(36, 542), Vector2(76, 92), Color(0.35, 0.62, 0.3), 40)
	prev.pressed.connect(func() -> void:
		fruit_index = (fruit_index + FRUITS.size() - 1) % FRUITS.size()
		menu_msg = ""
		audio.play("click")
		if owned_fruits[fruit_index]:
			_save()
		_show_menu()
	)
	var next := _button("▶", Vector2(608, 542), Vector2(76, 92), Color(0.35, 0.62, 0.3), 40)
	next.pressed.connect(func() -> void:
		fruit_index = (fruit_index + 1) % FRUITS.size()
		menu_msg = ""
		audio.play("click")
		if owned_fruits[fruit_index]:
			_save()
		_show_menu()
	)
	var center := _button("", Vector2(128, 542), Vector2(464, 92),
		Color(0.98, 0.62, 0.2) if owned else Color(0.62, 0.58, 0.62), 34)
	var name_text := "%s %s" % [f["emoji"], f["name_" + lang]]
	if not owned:
		name_text += "\n" + (t("locked_buy") % int(f["cost"]))
	var name_label := _label(name_text, Vector2(128, 556 if owned else 548), 38 if owned else 32, Color.WHITE, 464)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.pressed.connect(_on_fruit_center)
	if menu_msg != "":
		_label(menu_msg, Vector2(40, 656), 28, Color(0.85, 0.3, 0.2))
	else:
		_label("%s   ·   🏆 %d" % [f["adv_" + lang], int(best_by_fruit[f["id"]])],
			Vector2(20, 656), 25, Color(0.25, 0.35, 0.2), 680)
	var play := _button(t("play"), Vector2(160, 690), Vector2(400, 104), Color(0.92, 0.45, 0.18), 48)
	play.pressed.connect(func() -> void:
		audio.play("click")
		if not owned_fruits[fruit_index]:
			menu_msg = t("locked_buy") % int(fruit()["cost"])
			audio.play("bad")
			_show_menu()
		elif tutorial_seen:
			_start_game()
		else:
			_show_tutorial(0)
	)
	var shop := _button(t("shop"), Vector2(90, 818), Vector2(260, 80), Color(0.35, 0.62, 0.3))
	shop.pressed.connect(func() -> void: audio.play("click"); _show_shop())
	var missions := _button(t("missions"), Vector2(370, 818), Vector2(260, 80), Color(0.25, 0.5, 0.8), 30)
	missions.pressed.connect(func() -> void: audio.play("click"); _show_missions())
	if not AdsManager.ads_removed:
		var no_ads := _button(t("remove_ads"), Vector2(185, 922), Vector2(350, 72), Color(0.55, 0.4, 0.75), 30)
		no_ads.pressed.connect(_on_remove_ads)
	var shake_btn := _button(t("shake_on") if shake_enabled else t("shake_off"),
		Vector2(116, 24), Vector2(132, 64), Color(0.3, 0.45, 0.6), 24)
	shake_btn.pressed.connect(func() -> void:
		shake_enabled = not shake_enabled
		_save()
		_show_menu()
	)
	var sound := _button(t("sound_off") if muted else t("sound_on"), Vector2(24, 24), Vector2(80, 80), Color(0.3, 0.45, 0.6), 38)
	sound.pressed.connect(func() -> void:
		muted = not muted
		audio.set_muted(muted)
		_save()
		_show_menu()
	)
	var lang_btn := _button("EN" if lang == "es" else "ES", Vector2(616, 24), Vector2(80, 80), Color(0.3, 0.45, 0.6), 32)
	lang_btn.pressed.connect(func() -> void:
		lang = "en" if lang == "es" else "es"
		menu_msg = ""
		_save()
		_show_menu()
	)
	_label("v1.1.0", Vector2(260, 1210), 24, Color(1, 1, 1, 0.8), 200)


func _on_fruit_center() -> void:
	var f := fruit()
	if owned_fruits[fruit_index]:
		menu_msg = "%s %s" % [f["emoji"], t("selected")]
		audio.play("click")
		_save()
	elif coins >= int(f["cost"]):
		coins -= int(f["cost"])
		owned_fruits[fruit_index] = true
		menu_msg = t("unlocked") % str(f["name_" + lang])
		audio.play("coin")
		_save()
	else:
		menu_msg = t("not_enough") % int(f["cost"])
		audio.play("bad")
	_show_menu()


func _on_remove_ads() -> void:
	# TODO(Play Billing): sustituir por la compra real "remove_ads"
	# con el plugin de Google Play Billing. Ahora es solo simulación.
	_clear_ui()
	_panel(Vector2(70, 420), Vector2(580, 380))
	_label(t("remove_ads"), Vector2(90, 450), 40, Color(0.3, 0.25, 0.15), 540)
	_label(t("placeholder_iap"), Vector2(90, 530), 28, Color(0.4, 0.35, 0.3), 540)
	var ok := _button("OK", Vector2(230, 680), Vector2(260, 80), Color(0.55, 0.4, 0.75))
	ok.pressed.connect(func() -> void:
		AdsManager.ads_removed = true
		_save()
		_show_menu()
	)


func _show_tutorial(step: int) -> void:
	state = State.TUTORIAL
	tutorial_step = step
	_clear_ui()
	_panel(Vector2(70, 360), Vector2(580, 460))
	_label(["👆🍑", "🍍⭐", "🤢🐝👑"][step], Vector2(210, 400), 84, Color.WHITE, 300)
	_label(t("tut%d" % (step + 1)), Vector2(90, 540), 32, Color(0.3, 0.25, 0.15), 540)
	_label("● ○ ○" if step == 0 else ("○ ● ○" if step == 1 else "○ ○ ●"), Vector2(260, 650), 30, Color(0.6, 0.55, 0.5), 200)
	var is_last := step >= 2
	var btn := _button(t("start") if is_last else t("next"), Vector2(200, 710), Vector2(320, 84), Color(0.92, 0.45, 0.18), 36)
	btn.pressed.connect(func() -> void:
		audio.play("click")
		if is_last:
			tutorial_seen = true
			_save()
			_start_game()
		else:
			_show_tutorial(step + 1)
	)


func _build_hud() -> void:
	_clear_ui()
	hud["score"] = _label("0", Vector2(20, 18), 54, Color.WHITE, 240)
	hud["score"].horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hud["time"] = _label("60", Vector2(260, 18), 54, Color.WHITE, 200)
	hud["lives"] = _label("❤️❤️❤️", Vector2(455, 26), 36, Color.WHITE, 210)
	hud["banner"] = _label(banner_text if banner_timer > 0.0 else "", Vector2(40, 128), 40, Color(1, 0.92, 0.4))
	var pause_btn := _button(t("pause"), Vector2(632, 96), Vector2(72, 72), Color(0.3, 0.45, 0.6, 0.9), 36)
	pause_btn.pressed.connect(_pause)
	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0, 0, 0, 0.3)
	bar_bg.position = Vector2(110, 96)
	bar_bg.size = Vector2(500, 20)
	ui_layer.add_child(bar_bg)
	var bar := ColorRect.new()
	bar.color = Color(0.45, 0.85, 0.35)
	bar.position = Vector2(110, 96)
	bar.size = Vector2(500, 20)
	ui_layer.add_child(bar)
	hud["time_bar"] = bar


func _update_hud() -> void:
	if hud.is_empty() or not is_instance_valid(hud.get("score")):
		return
	hud["score"].text = str(score)
	var bar: ColorRect = hud["time_bar"]
	match mode_id():
		"zen":
			hud["time"].text = "%d:%02d" % [int(elapsed) / 60, int(elapsed) % 60]
			hud["time"].add_theme_color_override("font_color", Color.WHITE)
			hud["lives"].text = t("zen_hud")
			bar.size.x = 500.0
			bar.color = Color(0.45, 0.85, 0.6)
		"timeattack":
			hud["time"].text = str(int(ceil(time_left)))
			hud["time"].add_theme_color_override("font_color", Color(1, 0.35, 0.3) if time_left <= 6.0 else Color.WHITE)
			hud["lives"].text = t("ta_hud")
			bar.size.x = 500.0 * clampf(time_left / TIMEATTACK_CAP, 0.0, 1.0)
			bar.color = Color(0.9, 0.3, 0.25) if time_left <= 6.0 else Color(0.95, 0.7, 0.2)
		_:
			hud["time"].text = str(int(ceil(time_left)))
			hud["time"].add_theme_color_override("font_color", Color(1, 0.35, 0.3) if time_left <= 10.0 else Color.WHITE)
			hud["lives"].text = "❤️".repeat(maxi(lives, 0)) + "🖤".repeat(maxi(3 - lives, 0))
			bar.size.x = 500.0 * clampf(time_left / ROUND_SECONDS, 0.0, 1.0)
			bar.color = Color(0.9, 0.3, 0.25) if time_left <= 10.0 else Color(0.45, 0.85, 0.35)


func _pause() -> void:
	if state != State.PLAYING:
		return
	state = State.PAUSED
	audio.stop_music()
	_panel(Vector2(100, 330), Vector2(520, 630))
	_label("⏸", Vector2(260, 380), 60, Color.WHITE, 200)
	var resume := _button(t("resume"), Vector2(175, 480), Vector2(370, 84), Color(0.35, 0.62, 0.3), 38)
	resume.pressed.connect(func() -> void:
		state = State.PLAYING
		_build_hud()
		audio.start_music()
	)
	var finish := _button(t("finish"), Vector2(145, 580), Vector2(430, 84), Color(0.25, 0.5, 0.8), 31)
	finish.pressed.connect(func() -> void: _end_game())
	var restart := _button(t("restart"), Vector2(175, 680), Vector2(370, 84), Color(0.92, 0.45, 0.18), 38)
	restart.pressed.connect(func() -> void: _start_game())
	var menu := _button(t("menu"), Vector2(175, 780), Vector2(370, 84), Color(0.3, 0.45, 0.6), 38)
	menu.pressed.connect(func() -> void: _show_menu())
	var shake_btn := _button(t("shake_on") if shake_enabled else t("shake_off"),
		Vector2(235, 878), Vector2(250, 64), Color(0.45, 0.55, 0.65), 28)
	shake_btn.pressed.connect(func() -> void:
		shake_enabled = not shake_enabled
		_save()
		shake_btn.text = t("shake_on") if shake_enabled else t("shake_off")
	)


func _show_gameover(is_best: bool) -> void:
	_clear_ui()
	_panel(Vector2(50, 215), Vector2(620, 850))
	_label(t("game_over"), Vector2(70, 245), 50, Color(0.85, 0.35, 0.15), 580)
	_label("%s %s · %s %s" % [MODES[mode_index]["emoji"], MODES[mode_index]["name_" + lang],
		fruit()["emoji"], fruit()["name_" + lang]], Vector2(70, 312), 32, Color(0.4, 0.35, 0.3), 580)
	if is_best and score > 0:
		_label("⭐ " + t("new_best") + " ⭐", Vector2(70, 352), 36, Color(0.9, 0.65, 0.1), 580)
	_label("%s\n%d" % [t("score"), score], Vector2(70, 398), 44, Color(0.3, 0.25, 0.15), 580)
	_label("%s %d    🔥 x%d    🪙 +%d" % [fruit()["emoji"], caught_run, best_combo_run, coins_run],
		Vector2(70, 548), 36, Color(0.4, 0.35, 0.3), 580)
	var xp_line := "🌱 %s · %s" % [t("xp_gained") % xp_run, t("level") % farm_level()]
	if levelup_coins_run > 0:
		xp_line += "\n🎉 " + (t("level_up") % [farm_level(), levelup_coins_run])
	_label(xp_line, Vector2(70, 602), 31, Color(0.3, 0.5, 0.25), 580)
	_label("🏆 %s: %d · %s: %d\n🪙 %d" % [t("best_mode"), int(best_by_mode[mode_id()]),
		t("best_fruit"), int(best_by_fruit[fruit()["id"]]), coins],
		Vector2(70, 682), 30, Color(0.4, 0.35, 0.3), 580)
	var y := 782.0
	if mode_id() == "classic" and lives <= 0 and not revived:
		var revive := _button(t("revive"), Vector2(135, y), Vector2(450, 78), Color(0.55, 0.4, 0.75), 32)
		revive.pressed.connect(_on_revive)
		y += 92.0
	elif not doubled and coins_run > 0:
		var double_btn := _button(t("double"), Vector2(135, y), Vector2(450, 78), Color(0.55, 0.4, 0.75), 32)
		double_btn.pressed.connect(_on_double_coins)
		y += 92.0
	var retry := _button(t("retry"), Vector2(135, y), Vector2(450, 88), Color(0.92, 0.45, 0.18), 42)
	retry.pressed.connect(func() -> void:
		audio.play("click")
		# Intersticial simulado entre partidas (frecuencia limitada).
		if AdsManager.should_show_interstitial():
			AdsManager.interstitial_closed.connect(_start_game, CONNECT_ONE_SHOT)
			AdsManager.show_interstitial()
		else:
			_start_game()
	)
	var menu := _button(t("menu"), Vector2(235, y + 104.0), Vector2(250, 74), Color(0.3, 0.45, 0.6), 34)
	menu.pressed.connect(func() -> void: audio.play("click"); _show_menu())


func _on_revive() -> void:
	AdsManager.rewarded_closed.connect(func(earned: bool) -> void:
		if earned:
			revived = true
			lives = 1
			time_left = maxf(time_left, 15.0)
			coins -= coins_run + levelup_coins_run  # Se recalcula al terminar de verdad.
			farm_xp -= xp_run
			if missions_counted:
				missions_counted = false
				mission_progress["catch"] = maxi(0, int(mission_progress["catch"]) - caught_run)
				mission_progress["golden"] = maxi(0, int(mission_progress["golden"]) - golden_run - pineapple_run)
				mission_progress["events"] = maxi(0, int(mission_progress["events"]) - events_run)
			state = State.PLAYING
			_build_hud()
			audio.start_music()
		else:
			_show_gameover(false)
	, CONNECT_ONE_SHOT)
	AdsManager.show_rewarded()


func _on_double_coins() -> void:
	AdsManager.rewarded_closed.connect(func(earned: bool) -> void:
		if earned:
			doubled = true
			coins += coins_run
			coins_run *= 2
			_save()
			audio.play("coin")
		_show_gameover(false)
	, CONNECT_ONE_SHOT)
	AdsManager.show_rewarded()


func _show_shop(msg: String = "") -> void:
	state = State.SHOP
	_clear_ui()
	_label(t("shop"), Vector2(40, 50), 54, Color(0.25, 0.45, 0.2))
	_label("🪙 %d %s" % [coins, t("coins")], Vector2(40, 132), 38, Color(0.3, 0.25, 0.15))
	if msg != "":
		_label(msg, Vector2(40, 182), 32, Color(0.85, 0.3, 0.2))
	for i in SKINS.size():
		var skin: Dictionary = SKINS[i]
		var y := 235.0 + i * 210.0
		_panel(Vector2(60, y), Vector2(600, 185))
		var swatch := ColorRect.new()
		swatch.color = skin["wood"]
		swatch.position = Vector2(95, y + 45)
		swatch.size = Vector2(110, 100)
		ui_layer.add_child(swatch)
		var rim := ColorRect.new()
		rim.color = skin["dark"]
		rim.position = Vector2(88, y + 32)
		rim.size = Vector2(124, 24)
		ui_layer.add_child(rim)
		var name_label := _label(skin["name_" + lang], Vector2(230, y + 40), 38, Color(0.3, 0.25, 0.15), 300)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var owned: bool = owned_skins[i]
		var btn_text: String
		if skin_index == i:
			btn_text = t("equipped")
		elif owned:
			btn_text = t("equip")
		else:
			btn_text = "🪙 %d" % int(skin["cost"])
		var btn := _button(btn_text, Vector2(440, y + 95), Vector2(190, 72), Color(0.35, 0.62, 0.3) if skin_index != i else Color(0.6, 0.6, 0.6), 30)
		btn.pressed.connect(func() -> void:
			if owned_skins[i]:
				skin_index = i
				audio.play("click")
			elif coins >= int(skin["cost"]):
				coins -= int(skin["cost"])
				owned_skins[i] = true
				skin_index = i
				audio.play("coin")
			else:
				audio.play("bad")
				_show_shop(t("not_enough") % int(skin["cost"]))
				return
			_save()
			_show_shop()
		)
	var back := _button(t("back"), Vector2(235, 1095), Vector2(250, 80), Color(0.3, 0.45, 0.6), 36)
	back.pressed.connect(func() -> void: audio.play("click"); _show_menu())


func _show_missions() -> void:
	state = State.MISSIONS
	_reset_missions_if_new_day()
	_clear_ui()
	_label(t("missions"), Vector2(40, 44), 50, Color(0.2, 0.4, 0.65))
	_label("🪙 %d %s" % [coins, t("coins")], Vector2(40, 122), 36, Color(0.3, 0.25, 0.15))
	for i in MISSIONS.size():
		var mission: Dictionary = MISSIONS[i]
		var id: String = mission["id"]
		var progress := mini(int(mission_progress[id]), int(mission["target"]))
		var done := progress >= int(mission["target"])
		var claimed: bool = mission_claimed[id]
		var y := 196.0 + i * 148.0
		_panel(Vector2(50, y), Vector2(620, 132))
		_label(mission[lang], Vector2(70, y + 12), 30, Color(0.3, 0.25, 0.15), 580)
		var bg := ColorRect.new()
		bg.color = Color(0.88, 0.85, 0.8)
		bg.position = Vector2(90, y + 62)
		bg.size = Vector2(360, 22)
		ui_layer.add_child(bg)
		var fill := ColorRect.new()
		fill.color = Color(0.45, 0.85, 0.35)
		fill.position = Vector2(90, y + 62)
		fill.size = Vector2(360.0 * float(progress) / float(mission["target"]), 22)
		ui_layer.add_child(fill)
		_label("%d / %d" % [progress, int(mission["target"])], Vector2(90, y + 88), 27, Color(0.45, 0.4, 0.35), 360)
		if done and not claimed:
			var claim := _button("%s 🪙%d" % [t("claim"), int(mission["reward"])], Vector2(468, y + 52), Vector2(190, 62), Color(0.92, 0.65, 0.15), 27)
			claim.pressed.connect(func() -> void:
				mission_claimed[id] = true
				coins += int(mission["reward"])
				_save()
				audio.play("coin")
				_show_missions()
			)
		elif claimed:
			_label(t("claimed"), Vector2(468, y + 62), 28, Color(0.35, 0.62, 0.3), 190)
		else:
			_label("🪙%d" % int(mission["reward"]), Vector2(468, y + 62), 30, Color(0.6, 0.5, 0.3), 190)
	var back := _button(t("back"), Vector2(235, 1100), Vector2(250, 80), Color(0.3, 0.45, 0.6), 36)
	back.pressed.connect(func() -> void: audio.play("click"); _show_menu())
