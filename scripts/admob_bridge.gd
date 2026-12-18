extends Node
## Puente con el plugin AdMob de Poing Studios (godot-admob-plugin v5.x).
##
## Por qué es dinámico: las clases del plugin (MobileAds, InterstitialAdLoader,
## UserMessagingPlatform...) son class_name GDScript del addon. Nombrarlas en
## este archivo rompería el parseo en web/editor sin el plugin instalado.
## Aquí se resuelven en tiempo de ejecución desde la lista de clases globales
## y solo se usan en Android con el plugin presente. Sin plugin, este puente
## queda inerte y el juego usa los anuncios simulados de siempre.
##
## Flujo en Android con plugin:
##   1. Consentimiento UMP (update + formulario si es REQUIRED).
##   2. Solo si se pueden pedir anuncios (can_request_ads / estado
##      NOT_REQUIRED u OBTAINED): MobileAds.initialize() esperando su
##      callback (en v5 la inicialización es asíncrona y cargar antes
##      lanza excepción en el SDK).
##   3. Precarga de intersticial y recompensado; tras mostrar, se precarga
##      el siguiente.
## Fallback seguro: si UMP falla, no hay consentimiento, el SDK no inicializa
## o un anuncio no carga/muestra, NO se muestra publicidad real y las señales
## de cierre se emiten sin recompensa. El juego nunca se queda esperando.

signal interstitial_closed
signal rewarded_closed(earned: bool)

const Config := preload("ads_config.gd")

# Valores de ConsentInformation.ConsentStatus del SDK UMP de Google.
const CONSENT_UNKNOWN := 0
const CONSENT_NOT_REQUIRED := 1
const CONSENT_REQUIRED := 2
const CONSENT_OBTAINED := 3

const CONSENT_TIMEOUT_SEC := 12.0
const INIT_TIMEOUT_SEC := 15.0
const LOAD_TIMEOUT_SEC := 15.0

var _class_paths: Dictionary = {}  # nombre de clase global -> ruta del script
var _started := false
var _real_mode := false
var _unavailable := false  # plugin presente pero flujo falló: sin anuncios
var _initialized := false

var _interstitial_ad: Object = null
var _interstitial_loading := false
var _interstitial_showing := false
var _rewarded_ad: Object = null
var _rewarded_loading := false
var _rewarded_showing := false
var _rewarded_earned := false
var _rewarded_pending_show := false

# Referencias vivas a callbacks/loaders del plugin (evitar que el GC los
# libere mientras el SDK nativo aún puede llamarlos).
var _keep_alive: Array = []


## ¿Debe usarse AdMob real? Android (no editor) + flag + plugin presente.
func is_real_mode() -> bool:
	if not Config.ENABLE_REAL_ADS_ON_ANDROID:
		return false
	if OS.has_feature("editor") or not OS.has_feature("android"):
		return false
	return _plugin_present()


## Arranca consentimiento + inicialización. Devuelve is_real_mode().
func start() -> bool:
	_real_mode = is_real_mode()
	if _started or not _real_mode:
		return _real_mode
	_started = true
	if is_inside_tree():
		_request_consent()
	else:
		# El puente puede crearse antes de entrar en el árbol (autoloads,
		# add_child diferido): los timers de timeout necesitan el árbol.
		tree_entered.connect(_request_consent, CONNECT_ONE_SHOT)
	return true


## Muestra el intersticial precargado. Si no hay uno listo, devuelve false
## (el llamante emite el cierre y el juego sigue; se precarga para la próxima).
func show_interstitial() -> bool:
	if not _real_mode or _unavailable or not _initialized:
		return false
	if _interstitial_showing:
		return true
	if _interstitial_ad == null:
		_load_interstitial()
		return false
	_interstitial_showing = true
	var ad := _interstitial_ad
	_interstitial_ad = null
	var callback := _new_plugin_object("FullScreenContentCallback")
	if callback != null:
		callback.set("on_ad_dismissed_full_screen_content", func() -> void:
			_finish_interstitial(ad))
		callback.set("on_ad_failed_to_show_full_screen_content", func(_err: Object) -> void:
			_finish_interstitial(ad))
		ad.set("full_screen_content_callback", callback)
		_keep_alive.append(callback)
	ad.call("show")
	return true


## Muestra el recompensado; si aún no está cargado, lo carga y lo muestra
## al llegar (con timeout). Siempre emite rewarded_closed exactamente una vez.
func show_rewarded() -> void:
	if not _real_mode or _unavailable or not _initialized:
		rewarded_closed.emit(false)
		return
	if _rewarded_showing:
		return
	if _rewarded_ad != null:
		_present_rewarded()
		return
	_rewarded_pending_show = true
	_load_rewarded()
	_arm_timeout(LOAD_TIMEOUT_SEC, func() -> void:
		if _rewarded_pending_show:
			_rewarded_pending_show = false
			rewarded_closed.emit(false))


# ---------------------------------------------------------------- plugin ---

func _plugin_present() -> bool:
	_refresh_class_paths()
	if _class_paths.has("MobileAds") and _class_paths.has("InterstitialAdLoader") \
			and _class_paths.has("RewardedAdLoader"):
		return true
	# Señales secundarias (diagnóstico): singleton nativo o addon en disco.
	# Sin las clases GDScript de arriba no se puede operar, así que no bastan.
	return false


func _refresh_class_paths() -> void:
	if not _class_paths.is_empty():
		return
	for entry in ProjectSettings.get_global_class_list():
		var class_name_str := String(entry.get("class", ""))
		var path := String(entry.get("path", ""))
		if class_name_str != "" and path != "":
			_class_paths[class_name_str] = path


func _new_plugin_object(class_name_str: String) -> Object:
	_refresh_class_paths()
	var path := String(_class_paths.get(class_name_str, ""))
	if path == "" or not ResourceLoader.exists(path):
		return null
	var script: Resource = load(path)
	if script == null or not script.has_method("new"):
		return null
	var instance: Object = script.call("new")
	if instance != null:
		_keep_alive.append(instance)
	return instance


func _fail_safe(reason: String) -> void:
	if _unavailable:
		return
	_unavailable = true
	push_warning("AdMob: sin anuncios reales esta sesión (%s)." % reason)
	if _rewarded_pending_show:
		_rewarded_pending_show = false
		rewarded_closed.emit(false)


func _arm_timeout(seconds: float, on_timeout: Callable) -> void:
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = seconds
	add_child(timer)
	timer.timeout.connect(func() -> void:
		timer.queue_free()
		on_timeout.call())
	timer.start()


# --------------------------------------------------------------- consent ---

func _request_consent() -> void:
	var ump := _new_plugin_object("UserMessagingPlatform")
	var params := _new_plugin_object("ConsentRequestParameters")
	if ump == null or params == null:
		_fail_safe("clases UMP no encontradas")
		return
	params.set("tag_for_under_age_of_consent", false)
	var consent_info: Object = ump.get("consent_information")
	if consent_info == null or not consent_info.has_method("update"):
		_fail_safe("consent_information no disponible")
		return
	_keep_alive.append(consent_info)
	var resolved := {"done": false}
	_arm_timeout(CONSENT_TIMEOUT_SEC, func() -> void:
		if not bool(resolved["done"]):
			resolved["done"] = true
			_after_consent(ump, consent_info, "timeout UMP"))
	consent_info.call("update", params,
		func() -> void:
			if bool(resolved["done"]):
				return
			resolved["done"] = true
			_on_consent_info_updated(ump, consent_info),
		func(_form_error: Object) -> void:
			if bool(resolved["done"]):
				return
			resolved["done"] = true
			_after_consent(ump, consent_info, "error al actualizar consentimiento"))


func _on_consent_info_updated(ump: Object, consent_info: Object) -> void:
	var status := _consent_status(consent_info)
	var form_available := false
	if consent_info.has_method("get_is_consent_form_available"):
		form_available = bool(consent_info.call("get_is_consent_form_available"))
	if status == CONSENT_REQUIRED and form_available and ump.has_method("load_consent_form"):
		ump.call("load_consent_form",
			func(consent_form: Object) -> void:
				_keep_alive.append(consent_form)
				if consent_form != null and consent_form.has_method("show"):
					consent_form.call("show", func(_form_error: Object) -> void:
						_after_consent(ump, consent_info, "formulario cerrado"))
				else:
					_after_consent(ump, consent_info, "formulario no mostrable"),
			func(_form_error: Object) -> void:
				_after_consent(ump, consent_info, "error al cargar formulario"))
	else:
		_after_consent(ump, consent_info, "sin formulario requerido")


func _after_consent(_ump: Object, consent_info: Object, context: String) -> void:
	if _initialized or _unavailable:
		return
	if _can_request_ads(consent_info):
		_initialize_sdk()
	else:
		# Sin consentimiento válido no se piden anuncios (EEE/Reino Unido).
		# Revisa que exista un mensaje UMP creado en AdMob > Privacidad y
		# mensajería para esta app; ver docs/admob-instalacion.md.
		_fail_safe("consentimiento no permite pedir anuncios: " + context)


func _consent_status(consent_info: Object) -> int:
	if consent_info != null and consent_info.has_method("get_consent_status"):
		return int(consent_info.call("get_consent_status"))
	return CONSENT_UNKNOWN


func _can_request_ads(consent_info: Object) -> bool:
	if consent_info != null and consent_info.has_method("can_request_ads"):
		return bool(consent_info.call("can_request_ads"))
	var status := _consent_status(consent_info)
	return status == CONSENT_NOT_REQUIRED or status == CONSENT_OBTAINED


# ------------------------------------------------------------------ init ---

func _initialize_sdk() -> void:
	var mobile_ads := _new_plugin_object("MobileAds")
	if mobile_ads == null or not mobile_ads.has_method("initialize"):
		_fail_safe("MobileAds no disponible")
		return
	var listener := _new_plugin_object("OnInitializationCompleteListener")
	var resolved := {"done": false}
	_arm_timeout(INIT_TIMEOUT_SEC, func() -> void:
		if not bool(resolved["done"]):
			resolved["done"] = true
			_fail_safe("timeout inicializando el SDK"))
	if listener != null:
		listener.set("on_initialization_complete", func(_status: Object) -> void:
			if bool(resolved["done"]):
				return
			resolved["done"] = true
			_on_sdk_initialized())
		mobile_ads.call("initialize", listener)
	else:
		mobile_ads.call("initialize")
		resolved["done"] = true
		_on_sdk_initialized()


func _on_sdk_initialized() -> void:
	if _initialized or _unavailable:
		return
	_initialized = true
	_load_interstitial()
	_load_rewarded()


# ----------------------------------------------------------- interstitial ---

func _load_interstitial() -> void:
	if not _initialized or _unavailable or _interstitial_loading \
			or _interstitial_ad != null or _interstitial_showing:
		return
	var loader := _new_plugin_object("InterstitialAdLoader")
	var callback := _new_plugin_object("InterstitialAdLoadCallback")
	var request := _new_plugin_object("AdRequest")
	if loader == null or callback == null or request == null:
		_fail_safe("clases de intersticial no encontradas")
		return
	_interstitial_loading = true
	callback.set("on_ad_loaded", func(ad: Object) -> void:
		_interstitial_loading = false
		_interstitial_ad = ad
		_keep_alive.append(ad))
	callback.set("on_ad_failed_to_load", func(_err: Object) -> void:
		_interstitial_loading = false)
	loader.call("load", Config.interstitial_id(), request, callback)


func _finish_interstitial(ad: Object) -> void:
	if not _interstitial_showing:
		return
	_interstitial_showing = false
	if ad != null and ad.has_method("destroy"):
		ad.call("destroy")
	interstitial_closed.emit()
	_load_interstitial()


# --------------------------------------------------------------- rewarded ---

func _load_rewarded() -> void:
	if not _initialized or _unavailable or _rewarded_loading \
			or _rewarded_ad != null or _rewarded_showing:
		return
	var loader := _new_plugin_object("RewardedAdLoader")
	var callback := _new_plugin_object("RewardedAdLoadCallback")
	var request := _new_plugin_object("AdRequest")
	if loader == null or callback == null or request == null:
		_fail_safe("clases de recompensado no encontradas")
		return
	_rewarded_loading = true
	callback.set("on_ad_loaded", func(ad: Object) -> void:
		_rewarded_loading = false
		_rewarded_ad = ad
		_keep_alive.append(ad)
		if _rewarded_pending_show:
			_rewarded_pending_show = false
			_present_rewarded())
	callback.set("on_ad_failed_to_load", func(_err: Object) -> void:
		_rewarded_loading = false
		if _rewarded_pending_show:
			_rewarded_pending_show = false
			rewarded_closed.emit(false))
	loader.call("load", Config.rewarded_id(), request, callback)


func _present_rewarded() -> void:
	if _rewarded_ad == null or _rewarded_showing:
		rewarded_closed.emit(false)
		return
	_rewarded_showing = true
	_rewarded_earned = false
	var ad := _rewarded_ad
	_rewarded_ad = null
	var callback := _new_plugin_object("FullScreenContentCallback")
	if callback != null:
		callback.set("on_ad_dismissed_full_screen_content", func() -> void:
			_finish_rewarded(ad))
		callback.set("on_ad_failed_to_show_full_screen_content", func(_err: Object) -> void:
			_rewarded_earned = false
			_finish_rewarded(ad))
		ad.set("full_screen_content_callback", callback)
		_keep_alive.append(callback)
	var listener := _new_plugin_object("OnUserEarnedRewardListener")
	if listener != null:
		listener.set("on_user_earned_reward", func(_item: Object) -> void:
			_rewarded_earned = true)
		_keep_alive.append(listener)
		ad.call("show", listener)
	else:
		ad.call("show")


func _finish_rewarded(ad: Object) -> void:
	if not _rewarded_showing:
		return
	_rewarded_showing = false
	if ad != null and ad.has_method("destroy"):
		ad.call("destroy")
	rewarded_closed.emit(_rewarded_earned)
	_load_rewarded()
