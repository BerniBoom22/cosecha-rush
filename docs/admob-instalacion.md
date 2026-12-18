# AdMob: instalación del plugin y paso a producción — Cosecha Rush

Estado: el código ya está conectado tras la interfaz existente
(`scripts/ads_manager.gd`). En Android **con el plugin instalado** se usa AdMob real
(con consentimiento UMP antes de cargar anuncios); en web, editor o
Android sin plugin, los anuncios siguen siendo los simulados de siempre.
El plugin **no viene instalado** en el repo: hay que añadirlo siguiendo
esta guía (ver «Por qué no viene instalado» al final).

## Plugin elegido

- **Godot AdMob Plugin de Poing Studios**, versión **v5.1.0**
  (2026-09-13), licencia **MIT**. Es el plugin comunitario mantenido
  para Godot 4.x (Android e iOS, GDScript y C#), envuelve el Google
  Mobile Ads SDK (Android: Next-Gen SDK 1.4.0 en esta versión) e
  incluye UMP para el consentimiento GDPR.
- Compatibilidad declarada: Godot 4.5+ (mínimo de exportación 4.4+),
  **probado hasta Godot 4.7.2** según las notas de la release;
  `minSdkVersion` 24+, `compileSdkVersion` 35+ (la guía v5.0 pide 36+).
  Este proyecto usa **Godot 4.8**: aún no consta como probado por el
  plugin, así que la primera exportación Android con plugin hay que
  validarla en dispositivo antes de publicar.
- Fuentes:
  - Release: https://github.com/poingstudios/godot-admob-plugin/releases/latest
  - Guía de inicio: https://poingstudios.github.io/godot-admob-plugin/5.0/
  - Intersticial: https://poingstudios.github.io/godot-admob-plugin/5.0/ad_formats/interstitial/
  - Recompensado: https://poingstudios.github.io/godot-admob-plugin/5.0/ad_formats/rewarded/
  - UMP: https://poingstudios.github.io/godot-admob-plugin/latest/privacy/user_messaging_tools/get_started/
  - Migración v4→v5: https://poingstudios.github.io/godot-admob-plugin/stable/migration/
  - Asset Store: https://store.godotengine.org/asset/poingstudios/admob/
  - Asset Library: https://godotengine.org/asset-library/asset/2063

## Qué ya hace el código (no hay que tocarlo)

- `scripts/ads_config.gd` es el único archivo de configuración: flag
  `ENABLE_REAL_ADS_ON_ANDROID`, `USE_TEST_IDS` (true por defecto) e
  IDs de **prueba oficiales de Google** (App ID
  `ca-app-pub-3940256099942544~3347511713`, intersticial
  `ca-app-pub-3940256099942544/1033173712`, recompensado
  `ca-app-pub-3940256099942544/5224354917`). Los campos `REAL_*`
  llevan el marcador `PEGAR_ID_REAL...`.
- `scripts/admob_bridge.gd` resuelve las clases del plugin en tiempo de ejecución
  (sin nombrarlas en el código, para que web/editor sin plugin sigan
  parseando y funcionando), pide consentimiento UMP, inicializa el
  SDK esperando su callback (en v5 es asíncrono) y precarga anuncios.
- Fallback seguro: si UMP no permite pedir anuncios, el SDK no
  inicializa o un anuncio no carga, no se muestra publicidad real y
  el juego sigue sin recompensa. Nunca se queda esperando.

## Pasos para instalar el plugin (una vez)

1. Abre el proyecto en Godot 4.8. En **AssetLib/Asset Store** busca
   `AdMob` de **Poing Studios**, descárgalo e instálalo (deja la
   carpeta `addons/admob/` en la raíz del proyecto). Alternativa
   manual: descarga el zip `poing-godot-admob-v*.zip` de la release
   de GitHub (enlace arriba) y descomprímelo en la raíz del proyecto
   (`res://`), de forma que quede `res://addons/admob/`.
2. Activa el plugin: **Project → Project Settings → Plugins → AdMob
   → Enabled**. Al activarse descarga las librerías nativas; si no,
   fuérzalo con **Project → Tools → AdMob Manager → Android →
   Download & Install** (quedan en `res://addons/admob/android/bin/`).
   Ojo: las librerías nativas van ligadas a la versión de Godot; si
   el gestor no ofrece binario para 4.8, espera a una release del
   plugin que lo soporte o exporta con la última versión probada.
3. Instala la plantilla de build de Android si no existe:
   **Project → Install Android Build Template** (crea `android/`).
   El preset Android ya tiene **Use Gradle Build** activado, que es
   lo que exige el plugin; las dependencias Gradle (Google Mobile
   Ads Next-Gen SDK y UMP) las inyecta el propio plugin al exportar,
   no hay que editar `build.gradle` a mano.
4. App ID en Project Settings: **Project → Project Settings →
   General → Admob → General → Android**: marca **Enabled** y pega
   el App ID (de momento el de prueba
   `ca-app-pub-3940256099942544~3347511713`). Equivale a esta sección
   en `project.godot`:

   ```ini
   [admob]
   general/android/enabled=true
   general/android/app_id="ca-app-pub-3940256099942544~3347511713"
   ```

   El plugin inyecta ese App ID en el `AndroidManifest.xml` al
   exportar (meta-data `com.google.android.gms.ads.APPLICATION_ID`).
   Si alguna vez exportas sin el plugin y necesitas ponerlo a mano,
   va dentro de `<application>` en
   `android/build/AndroidManifest.xml`:

   ```xml
   <meta-data
       android:name="com.google.android.gms.ads.APPLICATION_ID"
       android:value="ca-app-pub-3940256099942544~3347511713"/>
   ```
5. Permisos en el preset Android (**Project → Export → Android →
   Permissions**): activa **Internet** y **Access Network State**.
   En `export_presets.cfg` equivale a:

   ```ini
   permissions/internet=true
   permissions/access_network_state=true
   ```

   (No aplicado aún en el repo para no interferir con la exportación
   AAB en curso; aplícalo al instalar el plugin.) El permiso
   `com.google.android.gms.permission.AD_ID` no tiene casilla en el
   preset de Godot: comprueba en el manifiesto fusionado del AAB
   (Android Studio / `aapt2 dump xmltree`) que viene del SDK de
   anuncios; si faltara, añádelo al `AndroidManifest.xml` de la
   plantilla y decláralo en Play Console.
6. `minSdkVersion` 24 o superior: si el preset lo deja vacío usa el
   de la plantilla; verifícalo antes de exportar.
7. Exporta el AAB, instálalo en un móvil real y comprueba con los
   IDs de prueba: formulario UMP (si aplica), anuncio de prueba
   intersticial entre partidas y recompensado (revivir/doblar) y que al cerrar el juego continúa. Nunca pruebes
   con IDs reales pulsando tus propios anuncios: puede suspender la
   cuenta AdMob.

## Pasar a IDs reales (cuando exista la cuenta AdMob)

1. Crea la cuenta en https://admob.google.com, da de alta la app
   Android y crea los bloques **Intersticial** y **Recompensado**. En **Privacidad y
   mensajería** crea el mensaje de consentimiento UMP para la app:
   sin él, en el EEE/Reino Unido el SDK no permitirá pedir anuncios
   y el juego caerá al fallback sin publicidad.
2. En `scripts/ads_config.gd`: pega los IDs reales en `REAL_APP_ID`,
   `REAL_INTERSTITIAL_ID` y `REAL_REWARDED_ID` (sustituyendo el
   marcador `PEGAR_ID_REAL...` completo) y pon `USE_TEST_IDS := false`.
3. Pon el App ID real también en Project Settings
   (`admob/general/android/app_id`, paso 4 de arriba): es el que va
   al manifiesto; el de `scripts/ads_config.gd` solo documenta/selecciona IDs.
4. Actualiza Play Console: declara que la app contiene anuncios,
   completa **Seguridad de datos** (el SDK recoge ID de publicidad y
   datos de uso con fines publicitarios) y la política de privacidad.
5. Reexporta, prueba en dispositivo con un dispositivo de prueba
   registrado en AdMob y sube a pista cerrada antes que a producción.

## Por qué no viene instalado en el repo

- La v5.1.0 consta probada hasta Godot 4.7.2 y este proyecto va con
  4.8; las librerías nativas del plugin se descargan por versión de
  Godot desde el editor, así que instalarlo a ciegas podía romper la
  exportación web/Android actual.
- Había una exportación AAB en paralelo: añadir `addons/`, activar el
  plugin en `project.godot` y tocar permisos del preset en caliente
  podía romper ese build.
- Con el puente dinámico, instalarlo después es solo seguir los pasos
  de arriba: no hay que cambiar código del juego.
