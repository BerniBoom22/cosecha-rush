extends Node
## AdsManager — capa de monetización de Cosecha Rush.
##
## Dos modos tras la misma interfaz (señales de abajo):
##  - Android con el plugin AdMob de Poing Studios instalado: anuncios
##    reales vía scripts/admob_bridge.gd (consentimiento UMP antes de
##    cargar; IDs en scripts/ads_config.gd, de prueba por defecto).
##  - Web, editor o Android sin plugin: anuncios SIMULADOS, como hasta
##    ahora. Sin SDK no hay publicidad de verdad ni ingresos.
##
## Instalación del plugin y paso a IDs reales: docs/admob-instalacion.md.
## Nunca inventes IDs reales: salen de tu consola de AdMob.

signal interstitial_closed
signal rewarded_earned
signal rewarded_closed(earned: bool)

const AdmobBridge := preload("admob_bridge.gd")

const INTERSTITIAL_EVERY_N_GAMES := 3
const INTERSTITIAL_MIN_SECONDS := 90.0

var ads_removed: bool = false  # Lo activa la compra "Quitar anuncios" (placeholder).
var _games_since_interstitial: int = 0
var _last_interstitial_msec: int = -1000000
var _overlay: CanvasLayer = null
var _bridge: Node = null  # AdmobBridge; inerte fuera de Android con plugin.


func _ready() -> void:
	_bridge = AdmobBridge.new()
	add_child(_bridge)
	_bridge.interstitial_closed.connect(func() -> void: interstitial_closed.emit())
	_bridge.rewarded_closed.connect(func(earned: bool) -> void:
		if earned:
			rewarded_earned.emit()
		rewarded_closed.emit(earned))
	_bridge.start()


func _using_real_ads() -> bool:
	return _bridge != null and _bridge.is_real_mode()


func notify_game_finished() -> void:
	_games_since_interstitial += 1


func should_show_interstitial() -> bool:
	if ads_removed:
		return false
	if _games_since_interstitial < INTERSTITIAL_EVERY_N_GAMES:
		return false
	var elapsed := (Time.get_ticks_msec() - _last_interstitial_msec) / 1000.0
	return elapsed >= INTERSTITIAL_MIN_SECONDS


## Muestra el intersticial (real en Android con plugin; simulado en el
## resto). Al cerrar emite interstitial_closed. Si no toca mostrarlo o
## el anuncio real no está listo, emite la señal inmediatamente.
func show_interstitial() -> void:
	if not should_show_interstitial():
		interstitial_closed.emit()
		return
	_games_since_interstitial = 0
	_last_interstitial_msec = Time.get_ticks_msec()
	if _using_real_ads():
		if not _bridge.show_interstitial():
			interstitial_closed.emit()
		return
	_show_simulated_ad("ANUNCIO SIMULADO\n(intersticial)", 3, false)


## Muestra el recompensado (real en Android con plugin; simulado en el
## resto). Solo concede la recompensa si el jugador lo completa.
func show_rewarded() -> void:
	if _using_real_ads():
		_bridge.show_rewarded()
		return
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
