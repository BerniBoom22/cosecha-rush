extends Control
## Cosecha Rush — arcade casual vertical de melocotones del Bajo Aragón.
## Todo el arte se dibuja por código; el audio es procedural.
## Sin datos personales, sin IP de terceros.

const AudioManagerScript := preload("res://scripts/audio_manager.gd")

const W := 720.0
const H := 1280.0
const ROUND_SECONDS := 60.0
const BASKET_Y := 1130.0
const BASKET_W := 170.0
const SAVE_PATH := "user://cosecha_rush_save.cfg"

enum State { MENU, TUTORIAL, PLAYING, PAUSED, GAMEOVER, SHOP, MISSIONS }
enum ItemKind { PEACH, GOLDEN, ROTTEN, WASP }

var state: State = State.MENU
var audio: Node

# Persistente
var best_score: int = 0
var coins: int = 0
var muted: bool = false
var lang: String = "es"
var skin_index: int = 0
var owned_skins: Array = [true, false, false, false]
var tutorial_seen: bool = false
var mission_date: String = ""
var mission_progress: Dictionary = {"catch": 0, "golden": 0, "score": 0}
var mission_claimed: Dictionary = {"catch": false, "golden": false, "score": false}

# Partida
var score: int = 0
var lives: int = 3
var time_left: float = ROUND_SECONDS
var elapsed: float = 0.0
var combo: int = 0
var best_combo_run: int = 0
var caught_run: int = 0
var golden_run: int = 0
var coins_run: int = 0
var revived: bool = false
var doubled: bool = false
var basket_x: float = W / 2.0
var basket_target_x: float = W / 2.0
var basket_tilt: float = 0.0
var dragging: bool = false
var spawn_timer: float = 0.0
var shake: float = 0.0
var items: Array = []        # {pos:Vector2, vel:float, kind:int, rot:float, wobble:float}
var particles: Array = []    # {pos, vel, life, color, size}
var floaters: Array = []     # {pos, text, life, color}
var clouds: Array = []
var tutorial_step: int = 0

var ui_layer: CanvasLayer
var hud: Dictionary = {}

const SKINS := [
	{"name_es": "Caja clásica", "name_en": "Classic crate", "cost": 0, "wood": Color(0.71, 0.47, 0.23), "dark": Color(0.56, 0.35, 0.16), "hat": Color(0.95, 0.8, 0.45)},
	{"name_es": "Caja de la huerta", "name_en": "Orchard crate", "cost": 150, "wood": Color(0.35, 0.62, 0.3), "dark": Color(0.24, 0.45, 0.2), "hat": Color(0.85, 0.3, 0.25)},
	{"name_es": "Caja dorada", "name_en": "Golden crate", "cost": 400, "wood": Color(0.95, 0.72, 0.2), "dark": Color(0.78, 0.55, 0.1), "hat": Color(0.2, 0.35, 0.75)},
	{"name_es": "Caja arcoíris", "name_en": "Rainbow crate", "cost": 900, "wood": Color(0.75, 0.4, 0.85), "dark": Color(0.5, 0.25, 0.65), "hat": Color(0.95, 0.45, 0.65)},
]

const MISSIONS := [
	{"id": "catch", "target": 50, "reward": 60, "es": "Atrapa 50 melocotones hoy", "en": "Catch 50 peaches today"},
	{"id": "golden", "target": 3, "reward": 80, "es": "Atrapa 3 melocotones dorados", "en": "Catch 3 golden peaches"},
	{"id": "score", "target": 500, "reward": 100, "es": "Llega a 500 puntos en una partida", "en": "Score 500 in one game"},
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
		"tagline": "Atrapa melocotones del Bajo Aragón\nen rondas de 60 segundos",
		"tut1": "Arrastra el dedo para mover la caja",
		"tut2": "Atrapa melocotones 🍑 y dorados ⭐\nEl dorado da +50 y +2 segundos",
		"tut3": "Evita los podridos 🤢 y las avispas 🐝\n¡Te quitan una vida!",
		"next": "Siguiente →", "start": "¡A cosechar!",
		"placeholder_iap": "Compra simulada: en Google Play aquí irá\nla compra real (Play Billing). No se cobra nada.",
		"ads_removed": "Anuncios desactivados (simulado) ✓",
		"not_enough": "Te faltan monedas",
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
		"tagline": "Catch peaches from Bajo Aragón\nin 60-second rounds",
		"tut1": "Drag your finger to move the crate",
		"tut2": "Catch peaches 🍑 and golden ones ⭐\nGolden gives +50 and +2 seconds",
		"tut3": "Avoid rotten ones 🤢 and wasps 🐝\nThey cost you a life!",
		"next": "Next →", "start": "Start harvesting!",
		"placeholder_iap": "Simulated purchase: on Google Play this will be\nthe real purchase (Play Billing). Nothing is charged.",
		"ads_removed": "Ads disabled (simulated) ✓",
		"not_enough": "Not enough coins",
	},
}


func t(key: String) -> String:
	return TEXTS[lang].get(key, key)


func _ready() -> void:
	randomize()
	audio = AudioManagerScript.new()
	add_child(audio)
	_load_save()
	audio.set_muted(muted)
	_reset_missions_if_new_day()
	for i in 6:
		clouds.append({"pos": Vector2(randf() * W, 60.0 + randf() * 260.0), "speed": 8.0 + randf() * 16.0, "scale": 0.7 + randf() * 0.9})
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	_show_menu()
	# Modo captura para la ficha de la tienda: --screenshot=<ruta>
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot="):
			_take_screenshot(arg.trim_prefix("--screenshot="))
		if arg.begins_with("--screenshot-menu="):
			_take_menu_screenshot(arg.trim_prefix("--screenshot-menu="))
		if arg == "--autoplay":
			_start_game()
		if arg == "--smoke":
			# Prueba automática: partida completa acelerada con piloto.
			Engine.time_scale = 20.0
			_start_game()


func _take_screenshot(path: String) -> void:
	_start_game()
	# Sembrar objetos para que la captura se vea viva.
	for i in 7:
		_spawn_item()
		items[i]["pos"] = Vector2(90.0 + i * 90.0, 240.0 + (i % 3) * 190.0)
	items[2]["kind"] = ItemKind.GOLDEN
	items[5]["kind"] = ItemKind.WASP
	score = 340
	combo = 8
	await get_tree().create_timer(0.6).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	get_tree().quit()


func _take_menu_screenshot(path: String) -> void:
	await get_tree().create_timer(0.6).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	get_tree().quit()


# ---------------------------------------------------------------- guardado

func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	best_score = int(cfg.get_value("game", "best", 0))
	coins = int(cfg.get_value("game", "coins", 0))
	muted = bool(cfg.get_value("game", "muted", false))
	lang = str(cfg.get_value("game", "lang", "es"))
	skin_index = int(cfg.get_value("game", "skin", 0))
	owned_skins = cfg.get_value("game", "owned_skins", [true, false, false, false])
	tutorial_seen = bool(cfg.get_value("game", "tutorial_seen", false))
	AdsManager.ads_removed = bool(cfg.get_value("game", "ads_removed", false))
	mission_date = str(cfg.get_value("missions", "date", ""))
	mission_progress = cfg.get_value("missions", "progress", mission_progress)
	mission_claimed = cfg.get_value("missions", "claimed", mission_claimed)


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "best", best_score)
	cfg.set_value("game", "coins", coins)
	cfg.set_value("game", "muted", muted)
	cfg.set_value("game", "lang", lang)
	cfg.set_value("game", "skin", skin_index)
	cfg.set_value("game", "owned_skins", owned_skins)
	cfg.set_value("game", "tutorial_seen", tutorial_seen)
	cfg.set_value("game", "ads_removed", AdsManager.ads_removed)
	cfg.set_value("missions", "date", mission_date)
	cfg.set_value("missions", "progress", mission_progress)
	cfg.set_value("missions", "claimed", mission_claimed)
	cfg.save(SAVE_PATH)


func _reset_missions_if_new_day() -> void:
	var today := Time.get_date_string_from_system()
	if mission_date != today:
		mission_date = today
		mission_progress = {"catch": 0, "golden": 0, "score": 0}
		mission_claimed = {"catch": false, "golden": false, "score": false}
		_save()


# ---------------------------------------------------------------- partida

func _start_game() -> void:
	state = State.PLAYING
	score = 0
	lives = 3
	time_left = ROUND_SECONDS
	elapsed = 0.0
	combo = 0
	best_combo_run = 0
	caught_run = 0
	golden_run = 0
	coins_run = 0
	revived = false
	doubled = false
	basket_x = W / 2.0
	basket_target_x = W / 2.0
	spawn_timer = 0.4
	items.clear()
	particles.clear()
	floaters.clear()
	_build_hud()
	audio.start_music()


func _difficulty() -> float:
	# 0 al principio → 1 al final de la ronda.
	return clampf(elapsed / ROUND_SECONDS, 0.0, 1.0)


func _spawn_item() -> void:
	var roll := randf()
	var kind := ItemKind.PEACH
	var bad_chance := 0.16 + 0.16 * _difficulty()
	if roll < 0.06:
		kind = ItemKind.GOLDEN
	elif roll < 0.06 + bad_chance * 0.55:
		kind = ItemKind.ROTTEN
	elif roll < 0.06 + bad_chance:
		kind = ItemKind.WASP
	var speed := randf_range(300.0, 430.0) + 330.0 * _difficulty()
	items.append({
		"pos": Vector2(randf_range(56.0, W - 56.0), -50.0),
		"vel": speed,
		"kind": kind,
		"rot": randf_range(-0.4, 0.4),
		"wobble": randf() * TAU,
	})


func _process(delta: float) -> void:
	for c in clouds:
		c["pos"].x += c["speed"] * delta
		if c["pos"].x > W + 160.0:
			c["pos"].x = -160.0
	if state == State.PLAYING:
		if Engine.time_scale > 1.0:  # piloto del smoke test
			var nearest: Dictionary = {}
			for item in items:
				if item["kind"] == ItemKind.PEACH or item["kind"] == ItemKind.GOLDEN:
					if nearest.is_empty() or item["pos"].y > nearest["pos"].y:
						nearest = item
			if not nearest.is_empty():
				basket_target_x = clampf(nearest["pos"].x, BASKET_W / 2.0, W - BASKET_W / 2.0)
		elapsed += delta
		time_left -= delta
		if time_left <= 0.0:
			time_left = 0.0
			_end_game()
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			_spawn_item()
			spawn_timer = lerpf(0.85, 0.42, _difficulty()) * randf_range(0.8, 1.2)
		# Cesta: sigue el dedo con suavizado y se inclina al moverse.
		var prev_x := basket_x
		basket_x = lerpf(basket_x, basket_target_x, clampf(delta * 14.0, 0.0, 1.0))
		basket_tilt = clampf((basket_x - prev_x) * 0.012, -0.35, 0.35)
		_update_items(delta)
	_update_fx(delta)
	shake = maxf(0.0, shake - delta * 30.0)
	_update_hud()
	queue_redraw()


func _update_items(delta: float) -> void:
	var basket_rect := Rect2(basket_x - BASKET_W / 2.0, BASKET_Y - 26.0, BASKET_W, 60.0)
	var remaining: Array = []
	for item in items:
		item["wobble"] += delta * 6.0
		item["pos"].y += item["vel"] * delta
		if item["kind"] == ItemKind.WASP:
			item["pos"].x += sin(item["wobble"]) * 130.0 * delta
		var pos: Vector2 = item["pos"]
		if basket_rect.has_point(pos):
			_catch_item(item)
			continue
		if pos.y > H - 90.0:
			if item["kind"] == ItemKind.PEACH or item["kind"] == ItemKind.GOLDEN:
				combo = 0
				_spawn_particles(Vector2(pos.x, H - 80.0), Color(1, 0.62, 0.35), 8)
			continue
		remaining.append(item)
	items = remaining


func _catch_item(item: Dictionary) -> void:
	var pos: Vector2 = item["pos"]
	match item["kind"]:
		ItemKind.PEACH:
			combo += 1
			best_combo_run = maxi(best_combo_run, combo)
			caught_run += 1
			var mult := 1 + mini(combo / 10, 4)
			var points := 10 * mult
			score += points
			_add_floater(pos, "+%d" % points, Color(1, 1, 1))
			if combo > 0 and combo % 10 == 0:
				_add_floater(Vector2(basket_x, BASKET_Y - 130.0), t("combo") % mult, Color(1, 0.85, 0.25))
				audio.play("combo")
			else:
				audio.play("catch")
			_spawn_particles(pos, Color(1, 0.62, 0.35), 10)
		ItemKind.GOLDEN:
			combo += 1
			caught_run += 1
			golden_run += 1
			score += 50
			time_left = minf(time_left + 2.0, ROUND_SECONDS)
			_add_floater(pos, "+50  +2s", Color(1, 0.85, 0.2))
			audio.play("golden")
			_spawn_particles(pos, Color(1, 0.85, 0.2), 22)
		ItemKind.ROTTEN, ItemKind.WASP:
			combo = 0
			lives -= 1
			shake = 14.0
			_add_floater(pos, "💔", Color(1, 0.4, 0.4))
			audio.play("bad" if item["kind"] == ItemKind.ROTTEN else "wasp")
			_spawn_particles(pos, Color(0.55, 0.7, 0.3), 14)
			if OS.has_feature("mobile"):
				Input.vibrate_handheld(90)
			if lives <= 0:
				_end_game()


func _end_game() -> void:
	if state != State.PLAYING:
		return
	state = State.GAMEOVER
	audio.stop_music()
	audio.play("gameover")
	coins_run = score / 10 + caught_run / 5
	coins += coins_run
	var is_best := score > best_score
	if is_best:
		best_score = score
	# Misiones diarias
	mission_progress["catch"] = int(mission_progress["catch"]) + caught_run
	mission_progress["golden"] = int(mission_progress["golden"]) + golden_run
	mission_progress["score"] = maxi(int(mission_progress["score"]), score)
	_save()
	AdsManager.notify_game_finished()
	_show_gameover(is_best)
	if Engine.time_scale > 1.0:
		print("SMOKE_OK score=%d caught=%d golden=%d lives=%d coins_run=%d" % [score, caught_run, golden_run, lives, coins_run])
		get_tree().quit()


func _spawn_particles(pos: Vector2, color: Color, count: int) -> void:
	for i in count:
		var angle := randf() * TAU
		var speed := randf_range(60.0, 260.0)
		particles.append({
			"pos": pos, "vel": Vector2(cos(angle), sin(angle)) * speed,
			"life": randf_range(0.3, 0.7), "color": color, "size": randf_range(4.0, 9.0),
		})


func _add_floater(pos: Vector2, text: String, color: Color) -> void:
	floaters.append({"pos": pos + Vector2(0, -30), "text": text, "life": 0.9, "color": color})


func _update_fx(delta: float) -> void:
	var alive: Array = []
	for p in particles:
		p["life"] -= delta
		p["pos"] += p["vel"] * delta
		p["vel"].y += 520.0 * delta
		if p["life"] > 0.0:
			alive.append(p)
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
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		if dragging:
			basket_target_x = clampf(event.position.x, BASKET_W / 2.0, W - BASKET_W / 2.0)
	elif event is InputEventMouseMotion and dragging:
		basket_target_x = clampf(event.position.x, BASKET_W / 2.0, W - BASKET_W / 2.0)
	elif event is InputEventScreenTouch:
		dragging = event.pressed
		if dragging:
			basket_target_x = clampf(event.position.x, BASKET_W / 2.0, W - BASKET_W / 2.0)
	elif event is InputEventScreenDrag:
		basket_target_x = clampf(event.position.x, BASKET_W / 2.0, W - BASKET_W / 2.0)
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_LEFT or event.keycode == KEY_A:
			basket_target_x = clampf(basket_target_x - 90.0, BASKET_W / 2.0, W - BASKET_W / 2.0)
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
			basket_target_x = clampf(basket_target_x + 90.0, BASKET_W / 2.0, W - BASKET_W / 2.0)
		elif event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			_pause()


# ---------------------------------------------------------------- dibujo

func _draw() -> void:
	var offset := Vector2(randf_range(-shake, shake), randf_range(-shake, shake)) if shake > 0.0 else Vector2.ZERO
	draw_set_transform(offset, 0.0, Vector2.ONE)
	_draw_background()
	for item in items:
		_draw_item(item)
	if state in [State.PLAYING, State.PAUSED, State.GAMEOVER]:
		_draw_basket()
	for p in particles:
		var c: Color = p["color"]
		c.a = clampf(p["life"] * 2.0, 0.0, 1.0)
		draw_circle(p["pos"], p["size"], c)
	var font := get_theme_default_font()
	for f in floaters:
		var c: Color = f["color"]
		c.a = clampf(f["life"] * 1.6, 0.0, 1.0)
		draw_string(font, f["pos"] + Vector2(-60, 0), f["text"], HORIZONTAL_ALIGNMENT_CENTER, 120, 40, c)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_background() -> void:
	# Cielo degradado por franjas
	for i in 16:
		var f := float(i) / 16.0
		var col := Color(0.45, 0.78, 0.96).lerp(Color(0.88, 0.96, 1.0), f)
		draw_rect(Rect2(0, f * H * 0.72, W, H * 0.72 / 16.0 + 2.0), col)
	# Sol
	draw_circle(Vector2(618, 108), 52, Color(1, 0.9, 0.45))
	draw_circle(Vector2(618, 108), 66, Color(1, 0.9, 0.45, 0.25))
	# Nubes
	for c in clouds:
		var p: Vector2 = c["pos"]
		var s: float = c["scale"]
		var col := Color(1, 1, 1, 0.92)
		draw_circle(p, 34 * s, col)
		draw_circle(p + Vector2(38 * s, 6 * s), 26 * s, col)
		draw_circle(p + Vector2(-38 * s, 8 * s), 24 * s, col)
	# Colinas y huerta
	draw_circle(Vector2(90, 1010), 330, Color(0.55, 0.78, 0.42))
	draw_circle(Vector2(650, 1030), 360, Color(0.48, 0.72, 0.38))
	draw_rect(Rect2(0, 1050, W, H - 1050), Color(0.42, 0.68, 0.34))
	for i in 7:  # surcos
		var y := 1080.0 + i * 30.0
		draw_line(Vector2(0, y), Vector2(W, y), Color(0.36, 0.6, 0.3), 5.0)
	# Melocotoneros laterales
	_draw_tree(Vector2(58, 1010), 1.15)
	_draw_tree(Vector2(668, 990), 1.3)
	_draw_tree(Vector2(150, 930), 0.75)
	_draw_tree(Vector2(580, 920), 0.7)


func _draw_tree(base: Vector2, s: float) -> void:
	draw_rect(Rect2(base.x - 13 * s, base.y - 130 * s, 26 * s, 130 * s), Color(0.45, 0.3, 0.17))
	var canopy := base + Vector2(0, -190 * s)
	for off in [Vector2(0, 0), Vector2(-62, 34), Vector2(62, 34), Vector2(-34, -44), Vector2(36, -40)]:
		draw_circle(canopy + off * s, 66 * s, Color(0.3, 0.62, 0.28))
	for off in [Vector2(-40, -10), Vector2(30, 20), Vector2(0, -58), Vector2(58, -24), Vector2(-66, 30)]:
		draw_circle(canopy + off * s, 15 * s, Color(1, 0.62, 0.35))
		draw_circle(canopy + off * s + Vector2(-4, -4) * s, 6 * s, Color(1, 0.8, 0.5))


func _draw_item(item: Dictionary) -> void:
	var pos: Vector2 = item["pos"]
	match item["kind"]:
		ItemKind.PEACH:
			_draw_peach(pos, 34.0, Color(1, 0.62, 0.35), Color(1, 0.82, 0.5), item["rot"])
		ItemKind.GOLDEN:
			draw_circle(pos, 46, Color(1, 0.85, 0.2, 0.3 + 0.15 * sin(Time.get_ticks_msec() / 120.0)))
			_draw_peach(pos, 36.0, Color(1, 0.8, 0.15), Color(1, 0.95, 0.55), item["rot"])
			_draw_star(pos + Vector2(26, -30), 12.0, Color(1, 0.95, 0.6))
		ItemKind.ROTTEN:
			_draw_peach(pos, 34.0, Color(0.55, 0.62, 0.32), Color(0.68, 0.72, 0.42), item["rot"])
			draw_circle(pos + Vector2(-12, 8), 9, Color(0.4, 0.48, 0.24))
			draw_circle(pos + Vector2(14, -6), 7, Color(0.4, 0.48, 0.24))
			# Ojos X
			for ex in [-12.0, 12.0]:
				draw_line(pos + Vector2(ex - 6, -16), pos + Vector2(ex + 6, -4), Color(0.25, 0.3, 0.15), 4.0)
				draw_line(pos + Vector2(ex - 6, -4), pos + Vector2(ex + 6, -16), Color(0.25, 0.3, 0.15), 4.0)
		ItemKind.WASP:
			var flap := sin(Time.get_ticks_msec() / 28.0) * 0.5
			draw_circle(pos + Vector2(-20, -18 + flap * 8.0), 15, Color(1, 1, 1, 0.75))
			draw_circle(pos + Vector2(20, -18 - flap * 8.0), 15, Color(1, 1, 1, 0.75))
			draw_circle(pos, 24, Color(0.98, 0.8, 0.15))
			for sx in [-12.0, 2.0, 15.0]:
				draw_line(pos + Vector2(sx, -20), pos + Vector2(sx, 20), Color(0.15, 0.12, 0.1), 8.0)
			draw_circle(pos + Vector2(-26, 2), 13, Color(0.2, 0.16, 0.12))
			draw_circle(pos + Vector2(-30, -2), 4, Color(1, 0.3, 0.3))
			var sting := PackedVector2Array([pos + Vector2(22, -6), pos + Vector2(42, 0), pos + Vector2(22, 6)])
			draw_colored_polygon(sting, Color(0.15, 0.12, 0.1))


func _draw_peach(pos: Vector2, r: float, base: Color, light: Color, rot: float) -> void:
	draw_circle(pos, r, base)
	draw_circle(pos + Vector2(-r * 0.32, -r * 0.32), r * 0.55, light)
	draw_arc(pos, r * 0.92, -1.2 + rot, 1.2 + rot, 24, base.darkened(0.22), 4.0)
	# Hoja y tallo
	draw_line(pos + Vector2(0, -r * 0.9), pos + Vector2(6, -r * 1.25), Color(0.45, 0.3, 0.17), 5.0)
	var leaf := PackedVector2Array([
		pos + Vector2(4, -r * 1.15), pos + Vector2(r * 0.85, -r * 1.45),
		pos + Vector2(r * 0.95, -r * 0.95), pos + Vector2(r * 0.3, -r * 0.85)])
	draw_colored_polygon(leaf, Color(0.3, 0.66, 0.3))


func _draw_star(center: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var angle := -PI / 2.0 + i * PI / 5.0
		var rad := r if i % 2 == 0 else r * 0.45
		pts.append(center + Vector2(cos(angle), sin(angle)) * rad)
	draw_colored_polygon(pts, color)


func _draw_basket() -> void:
	var skin: Dictionary = SKINS[skin_index]
	draw_set_transform(Vector2(basket_x, BASKET_Y), basket_tilt, Vector2.ONE)
	# Agricultor/a tras la caja: cabeza con sombrero
	draw_circle(Vector2(0, -78), 34, Color(0.96, 0.76, 0.6))
	draw_arc(Vector2(0, -84), 34, PI, TAU, 24, skin["hat"], 20.0)
	draw_rect(Rect2(-52, -92, 104, 12), skin["hat"])
	for ex in [-12.0, 12.0]:
		draw_circle(Vector2(ex, -74), 4.5, Color(0.15, 0.12, 0.1))
	draw_arc(Vector2(0, -64), 13, 0.25, PI - 0.25, 16, Color(0.6, 0.35, 0.25), 4.0)
	draw_circle(Vector2(-22, -62), 7, Color(1, 0.62, 0.55, 0.7))
	draw_circle(Vector2(22, -62), 7, Color(1, 0.62, 0.55, 0.7))
	# Caja
	var half := BASKET_W / 2.0
	var box := PackedVector2Array([
		Vector2(-half, -34), Vector2(half, -34), Vector2(half - 22, 58), Vector2(-half + 22, 58)])
	draw_colored_polygon(box, skin["wood"])
	draw_rect(Rect2(-half - 6, -48, BASKET_W + 12, 22), skin["dark"])
	for i in 4:
		var x := -half + 24.0 + i * 40.0
		draw_line(Vector2(x, -24), Vector2(x - 6, 52), skin["dark"], 6.0)
	draw_line(Vector2(-half + 8, 14), Vector2(half - 8, 14), skin["dark"], 6.0)
	# Melocotones dentro si hay combo
	if combo >= 5:
		_draw_peach(Vector2(-40, -52), 22.0, Color(1, 0.62, 0.35), Color(1, 0.82, 0.5), 0.0)
		_draw_peach(Vector2(8, -58), 24.0, Color(1, 0.62, 0.35), Color(1, 0.82, 0.5), 0.0)
		_draw_peach(Vector2(48, -50), 20.0, Color(1, 0.62, 0.35), Color(1, 0.82, 0.5), 0.0)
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
	p.add_theme_stylebox_override("panel", style)
	ui_layer.add_child(p)


func _show_menu() -> void:
	state = State.MENU
	items.clear()
	_clear_ui()
	audio.stop_music()
	_label("🍑", Vector2(260, 90), 110)
	_label("COSECHA\nRUSH", Vector2(40, 230), 96, Color(0.85, 0.35, 0.15))
	_label(t("tagline"), Vector2(40, 470), 32, Color(0.25, 0.4, 0.2))
	_label("🏆 %s: %d      🪙 %d" % [t("best"), best_score, coins], Vector2(40, 560), 36, Color(0.3, 0.25, 0.15))
	var play := _button(t("play"), Vector2(160, 650), Vector2(400, 110), Color(0.92, 0.45, 0.18), 48)
	play.pressed.connect(func() -> void:
		audio.play("click")
		if tutorial_seen:
			_start_game()
		else:
			_show_tutorial(0)
	)
	var shop := _button(t("shop"), Vector2(90, 800), Vector2(260, 84), Color(0.35, 0.62, 0.3))
	shop.pressed.connect(func() -> void: audio.play("click"); _show_shop())
	var missions := _button(t("missions"), Vector2(370, 800), Vector2(260, 84), Color(0.25, 0.5, 0.8), 30)
	missions.pressed.connect(func() -> void: audio.play("click"); _show_missions())
	if not AdsManager.ads_removed:
		var no_ads := _button(t("remove_ads"), Vector2(185, 920), Vector2(350, 76), Color(0.55, 0.4, 0.75), 30)
		no_ads.pressed.connect(_on_remove_ads)
	var sound := _button(t("sound_off") if muted else t("sound_on"), Vector2(24, 24), Vector2(84, 84), Color(0.3, 0.45, 0.6), 40)
	sound.pressed.connect(func() -> void:
		muted = not muted
		audio.set_muted(muted)
		_save()
		_show_menu()
	)
	var lang_btn := _button("EN" if lang == "es" else "ES", Vector2(612, 24), Vector2(84, 84), Color(0.3, 0.45, 0.6), 34)
	lang_btn.pressed.connect(func() -> void:
		lang = "en" if lang == "es" else "es"
		_save()
		_show_menu()
	)
	_label("v1.0.0", Vector2(260, 1210), 24, Color(1, 1, 1, 0.8), 200)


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
	_label(["👆", "🍑⭐", "🤢🐝"][step], Vector2(210, 400), 90, Color.WHITE, 300)
	_label(t("tut%d" % (step + 1)), Vector2(90, 540), 34, Color(0.3, 0.25, 0.15), 540)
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
	hud["lives"] = _label("❤️❤️❤️", Vector2(470, 26), 38, Color.WHITE, 180)
	var pause_btn := _button(t("pause"), Vector2(632, 96), Vector2(72, 72), Color(0.3, 0.45, 0.6, 0.9), 36)
	pause_btn.pressed.connect(_pause)
	# Barra de tiempo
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
	hud["time"].text = str(int(ceil(time_left)))
	hud["time"].add_theme_color_override("font_color", Color(1, 0.35, 0.3) if time_left <= 10.0 else Color.WHITE)
	hud["lives"].text = "❤️".repeat(maxi(lives, 0)) + "🖤".repeat(maxi(3 - lives, 0))
	var bar: ColorRect = hud["time_bar"]
	bar.size.x = 500.0 * clampf(time_left / ROUND_SECONDS, 0.0, 1.0)
	bar.color = Color(0.9, 0.3, 0.25) if time_left <= 10.0 else Color(0.45, 0.85, 0.35)


func _pause() -> void:
	if state != State.PLAYING:
		return
	state = State.PAUSED
	audio.stop_music()
	_panel(Vector2(110, 400), Vector2(500, 470))
	_label("⏸", Vector2(260, 425), 64, Color.WHITE, 200)
	var resume := _button(t("resume"), Vector2(185, 530), Vector2(350, 88), Color(0.35, 0.62, 0.3), 38)
	resume.pressed.connect(func() -> void:
		state = State.PLAYING
		_build_hud()
		audio.start_music()
	)
	var restart := _button(t("restart"), Vector2(185, 640), Vector2(350, 88), Color(0.92, 0.45, 0.18), 38)
	restart.pressed.connect(func() -> void: _start_game())
	var menu := _button(t("menu"), Vector2(185, 750), Vector2(350, 88), Color(0.3, 0.45, 0.6), 38)
	menu.pressed.connect(func() -> void: _show_menu())


func _show_gameover(is_best: bool) -> void:
	_clear_ui()
	_panel(Vector2(60, 250), Vector2(600, 780))
	_label(t("game_over"), Vector2(80, 285), 52, Color(0.85, 0.35, 0.15), 560)
	if is_best and score > 0:
		_label("⭐ " + t("new_best") + " ⭐", Vector2(80, 360), 38, Color(0.9, 0.65, 0.1), 560)
	_label("%s\n%d" % [t("score"), score], Vector2(80, 415), 44, Color(0.3, 0.25, 0.15), 560)
	_label("🍑 %d    🔥 x%d    🪙 +%d" % [caught_run, best_combo_run, coins_run], Vector2(80, 565), 36, Color(0.4, 0.35, 0.3), 560)
	_label("🏆 %s: %d      🪙 %d" % [t("best"), best_score, coins], Vector2(80, 625), 32, Color(0.4, 0.35, 0.3), 560)
	var y := 695.0
	if lives <= 0 and not revived:
		var revive := _button(t("revive"), Vector2(135, y), Vector2(450, 80), Color(0.55, 0.4, 0.75), 32)
		revive.pressed.connect(_on_revive)
		y += 96.0
	elif not doubled and coins_run > 0:
		var double_btn := _button(t("double"), Vector2(135, y), Vector2(450, 80), Color(0.55, 0.4, 0.75), 32)
		double_btn.pressed.connect(_on_double_coins)
		y += 96.0
	var retry := _button(t("retry"), Vector2(135, y), Vector2(450, 92), Color(0.92, 0.45, 0.18), 42)
	retry.pressed.connect(func() -> void:
		audio.play("click")
		# Intersticial simulado entre partidas (frecuencia limitada).
		if AdsManager.should_show_interstitial():
			AdsManager.interstitial_closed.connect(_start_game, CONNECT_ONE_SHOT)
			AdsManager.show_interstitial()
		else:
			_start_game()
	)
	var menu := _button(t("menu"), Vector2(235, y + 112.0), Vector2(250, 76), Color(0.3, 0.45, 0.6), 34)
	menu.pressed.connect(func() -> void: audio.play("click"); _show_menu())


func _on_revive() -> void:
	AdsManager.rewarded_closed.connect(func(earned: bool) -> void:
		if earned:
			revived = true
			lives = 1
			time_left = maxf(time_left, 15.0)
			coins -= coins_run  # Se recalcula al terminar de verdad.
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


func _show_shop() -> void:
	state = State.SHOP
	_clear_ui()
	_label(t("shop"), Vector2(40, 60), 56, Color(0.25, 0.45, 0.2))
	_label("🪙 %d %s" % [coins, t("coins")], Vector2(40, 150), 38, Color(0.3, 0.25, 0.15))
	for i in SKINS.size():
		var skin: Dictionary = SKINS[i]
		var y := 250.0 + i * 215.0
		_panel(Vector2(60, y), Vector2(600, 190))
		# Muestra de la caja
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
				_add_floater(Vector2(W / 2, 220), t("not_enough"), Color(0.9, 0.3, 0.25))
				return
			_save()
			_show_shop()
		)
	var back := _button(t("back"), Vector2(235, 1130), Vector2(250, 80), Color(0.3, 0.45, 0.6), 36)
	back.pressed.connect(func() -> void: audio.play("click"); _show_menu())


func _show_missions() -> void:
	state = State.MISSIONS
	_reset_missions_if_new_day()
	_clear_ui()
	_label(t("missions"), Vector2(40, 60), 52, Color(0.2, 0.4, 0.65))
	_label("🪙 %d %s" % [coins, t("coins")], Vector2(40, 150), 38, Color(0.3, 0.25, 0.15))
	for i in MISSIONS.size():
		var mission: Dictionary = MISSIONS[i]
		var id: String = mission["id"]
		var progress := mini(int(mission_progress[id]), int(mission["target"]))
		var done := progress >= int(mission["target"])
		var claimed: bool = mission_claimed[id]
		var y := 270.0 + i * 250.0
		_panel(Vector2(60, y), Vector2(600, 220))
		_label(mission[lang], Vector2(85, y + 30), 34, Color(0.3, 0.25, 0.15), 550)
		# Barra de progreso
		var bg := ColorRect.new()
		bg.color = Color(0.88, 0.85, 0.8)
		bg.position = Vector2(110, y + 105)
		bg.size = Vector2(500, 26)
		ui_layer.add_child(bg)
		var fill := ColorRect.new()
		fill.color = Color(0.45, 0.85, 0.35)
		fill.position = Vector2(110, y + 105)
		fill.size = Vector2(500.0 * float(progress) / float(mission["target"]), 26)
		ui_layer.add_child(fill)
		_label("%d / %d" % [progress, int(mission["target"])], Vector2(210, y + 138), 30, Color(0.45, 0.4, 0.35), 300)
		if done and not claimed:
			var claim := _button("%s 🪙%d" % [t("claim"), int(mission["reward"])], Vector2(385, y + 140), Vector2(250, 64), Color(0.92, 0.65, 0.15), 30)
			claim.pressed.connect(func() -> void:
				mission_claimed[id] = true
				coins += int(mission["reward"])
				_save()
				audio.play("coin")
				_show_missions()
			)
		elif claimed:
			_label(t("claimed"), Vector2(385, y + 150), 30, Color(0.35, 0.62, 0.3), 250)
	var back := _button(t("back"), Vector2(235, 1060), Vector2(250, 80), Color(0.3, 0.45, 0.6), 36)
	back.pressed.connect(func() -> void: audio.play("click"); _show_menu())
