extends Node
## AdsManager — capa de monetización de Cosecha Rush.
##
## ESTADO ACTUAL: anuncios SIMULADOS (placeholder). No hay SDK real,
## no se muestra publicidad de verdad y no se genera ningún ingreso.
## La simulación reproduce el flujo real (intersticial entre partidas
## con frecuencia limitada y recompensado opcional) para poder probar
## el diseño antes de conectar AdMob.
##
## TODO(AdMob) — pasos exactos para conectar publicidad real:
##  1. Crear cuenta en https://admob.google.com y dar de alta la app
##     (Android, package es.bernatcloud.cosecharush).
##  2. Crear dos bloques de anuncios: uno "Intersticial" y uno
##     "Recompensado". Copiar sus IDs (formato ca-app-pub-XXXX/YYYY).
##  3. Instalar el plugin de AdMob para Godot 4 (p. ej. el plugin
##     oficial de la comunidad "Godot AdMob Plugin" de Poing Studios,
##     vía AssetLib o GitHub) y seguir su guía de instalación Android.
##  4. Sustituir los IDs de PRUEBA de abajo por los reales SOLO en la
##     build de producción. Durante el desarrollo usa siempre los IDs
##     de prueba de Google: pulsar anuncios reales de tu propia app
##     puede provocar la suspensión de la cuenta AdMob.
##  5. Reemplazar el cuerpo de show_interstitial() y show_rewarded()
##     por las llamadas del plugin, manteniendo las señales de abajo.
##  6. Añadir el consentimiento GDPR (UMP de Google) antes de pedir
##     el primer anuncio: obligatorio para usuarios del EEE.
##
## IDs de PRUEBA oficiales de Google (documentación AdMob):
##  - App ID de prueba (Android): ca-app-pub-3940256099942544~3347511713
##  - Intersticial de prueba:     ca-app-pub-3940256099942544/1033173712
##  - Recompensado de prueba:     ca-app-pub-3940256099942544/5224354917
## Nunca inventes IDs reales: salen de tu consola de AdMob.

signal interstitial_closed
signal rewarded_earned
signal rewarded_closed(earned: bool)

const TEST_APP_ID := "ca-app-pub-3940256099942544~3347511713"
const TEST_INTERSTITIAL_ID := "ca-app-pub-3940256099942544/1033173712"
const TEST_REWARDED_ID := "ca-app-pub-3940256099942544/5224354917"

# TODO(AdMob): pegar aquí los IDs reales cuando existan.
const PROD_INTERSTITIAL_ID := ""
const PROD_REWARDED_ID := ""

const INTERSTITIAL_EVERY_N_GAMES := 3
const INTERSTITIAL_MIN_SECONDS := 90.0

var ads_removed: bool = false  # Lo activa la compra "Quitar anuncios" (placeholder).
var _games_since_interstitial: int = 0
var _last_interstitial_msec: int = -1000000
var _overlay: CanvasLayer = null


func notify_game_finished() -> void:
	_games_since_interstitial += 1


func should_show_interstitial() -> bool:
	if ads_removed:
		return false
	if _games_since_interstitial < INTERSTITIAL_EVERY_N_GAMES:
		return false
	var elapsed := (Time.get_ticks_msec() - _last_interstitial_msec) / 1000.0
	return elapsed >= INTERSTITIAL_MIN_SECONDS


## Muestra el intersticial simulado. Al cerrar emite interstitial_closed.
## Si no toca mostrarlo, emite la señal inmediatamente.
func show_interstitial() -> void:
	if not should_show_interstitial():
		interstitial_closed.emit()
		return
	_games_since_interstitial = 0
	_last_interstitial_msec = Time.get_ticks_msec()
	_show_simulated_ad("ANUNCIO SIMULADO\n(intersticial)", 3, false)


## Muestra el recompensado simulado. Solo concede la recompensa si el
## jugador espera a que termine; puede cerrarlo antes sin premio.
func show_rewarded() -> void:
	_show_simulated_ad("ANUNCIO SIMULADO\n(recompensado)", 5, true)


func _show_simulated_ad(title: String, seconds: int, rewarded: bool) -> void:
	if _overlay != null:
		return
	_overlay = CanvasLayer.new()
	_overlay.layer = 100
	add_child(_overlay)

	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.1, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(bg)

	var label := Label.new()
	label.text = title + "\n\nAquí irá el anuncio real de AdMob.\nEsto es solo una simulación."
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 34)
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.position = Vector2(-320, -160)
	label.size = Vector2(640, 260)
	bg.add_child(label)

	var countdown := Label.new()
	countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown.add_theme_font_size_override("font_size", 44)
	countdown.set_anchors_preset(Control.PRESET_CENTER)
	countdown.position = Vector2(-100, 90)
	countdown.size = Vector2(200, 70)
	bg.add_child(countdown)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.add_theme_font_size_override("font_size", 36)
	close_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close_btn.position = Vector2(-96, 24)
	close_btn.size = Vector2(72, 72)
	close_btn.visible = false
	bg.add_child(close_btn)

	var state := {"remaining": seconds, "done": false}
	countdown.text = str(seconds)
	var timer := Timer.new()
	timer.wait_time = 1.0
	bg.add_child(timer)
	timer.timeout.connect(func() -> void:
		state["remaining"] = int(state["remaining"]) - 1
		if int(state["remaining"]) <= 0:
			timer.stop()
			countdown.text = "✓"
			close_btn.visible = true
			state["done"] = true
		else:
			countdown.text = str(state["remaining"])
	)
	timer.start()

	# En el recompensado se puede salir antes, pero sin premio.
	if rewarded:
		var skip_btn := Button.new()
		skip_btn.text = "Cerrar sin recompensa"
		skip_btn.add_theme_font_size_override("font_size", 28)
		skip_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		skip_btn.position = Vector2(-220, -140)
		skip_btn.size = Vector2(440, 72)
		bg.add_child(skip_btn)
		skip_btn.pressed.connect(func() -> void:
			if not bool(state["done"]):
				_close_overlay()
				rewarded_closed.emit(false)
		)

	close_btn.pressed.connect(func() -> void:
		_close_overlay()
		if rewarded:
			rewarded_earned.emit()
			rewarded_closed.emit(true)
		else:
			interstitial_closed.emit()
	)


func _close_overlay() -> void:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null
