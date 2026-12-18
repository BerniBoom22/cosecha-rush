class_name AdsConfig
extends RefCounted
## ÚNICO archivo de configuración de AdMob de este juego.
##
## Por defecto se usan los IDs de PRUEBA oficiales de Google: sirven
## anuncios de prueba y son seguros durante el desarrollo. Pulsar
## anuncios reales de tu propia app puede suspender la cuenta AdMob.
##
## Para producción (cuando exista la cuenta AdMob):
##   1. Pega los IDs reales en los campos REAL_* de abajo
##      (sustituye el texto PEGAR_ID_REAL... completo).
##   2. Pon USE_TEST_IDS := false.
##   3. Pon también el App ID real en Project Settings del plugin
##      (admob/general/android/app_id): es el que acaba en el
##      AndroidManifest. Ver docs/admob-instalacion.md.
## Sin esos pasos el juego sigue con anuncios de prueba en Android
## y con anuncios simulados en web/editor.

## Feature flag maestro: si es false, siempre simulado (también en Android).
const ENABLE_REAL_ADS_ON_ANDROID := true

## true = IDs de prueba de Google. Cambiar a false SOLO en la build
## de producción, con los IDs reales pegados abajo.
const USE_TEST_IDS := true

# --- IDs de PRUEBA oficiales de Google (Android) ---
const TEST_APP_ID := "ca-app-pub-3940256099942544~3347511713"
const TEST_INTERSTITIAL_ID := "ca-app-pub-3940256099942544/1033173712"
const TEST_REWARDED_ID := "ca-app-pub-3940256099942544/5224354917"

# --- IDs REALES: pegar aquí los de tu consola AdMob ---
const REAL_APP_ID := "PEGAR_ID_REAL_APP_ID"  # formato ca-app-pub-XXXX~YYYY
const REAL_INTERSTITIAL_ID := "PEGAR_ID_REAL_INTERSTICIAL"  # ca-app-pub-XXXX/YYYY
const REAL_REWARDED_ID := "PEGAR_ID_REAL_RECOMPENSADO"  # ca-app-pub-XXXX/YYYY


static func app_id() -> String:
	return _pick(TEST_APP_ID, REAL_APP_ID)


static func interstitial_id() -> String:
	return _pick(TEST_INTERSTITIAL_ID, REAL_INTERSTITIAL_ID)


static func rewarded_id() -> String:
	return _pick(TEST_REWARDED_ID, REAL_REWARDED_ID)


static func _pick(test_id: String, real_id: String) -> String:
	# Si aún no se pegó el ID real, se cae al de prueba: nunca se
	# envía un ID inválido al SDK.
	if USE_TEST_IDS or real_id.begins_with("PEGAR_ID_REAL"):
		return test_id
	return real_id
