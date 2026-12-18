# Cosecha Rush — Fruit Catch Game

Arcade casual vertical para móvil (y web): atrapa fruta que cae, esquiva
podridos y avispas, encadena combos y desbloquea frutas nuevas. Juego
genérico e internacional (ES/EN), sin lugares concretos.

Hecho con **Godot 4.8**, todo procedural: gráficos dibujados por código
(volumen, sombras, parallax, partículas con pooling), audio generado por
código, sin assets de terceros y sin datos personales. Versión 1.1.0.
Nota: el package id de Android en `export_presets.cfg` se mantiene tal
cual por compatibilidad con la build en curso; no cambiarlo sin migrar.

## Cómo jugar

- **Arrastra el dedo** (o el ratón) para mover la caja. En PC también valen
  las flechas ←/→ o A/D, y P/Esc para pausar.
- **Frutas elegibles** (selector en el menú, se desbloquean con monedas y
  la elección se guarda):
  - 🍑 Melocotón — gratis, equilibrada (+10).
  - 🍎 Manzana — 🪙200, caja un 28 % más ancha (+10).
  - 🍐 Pera — 🪙350, cae un 16 % más despacio (+12).
  - 🍒 Cerezas — 🪙600, doble valor (+20) y caen en racimos de 3.
  - 🍉 Sandía — 🪙900, grande y pesada (+25, cae rápido).
  - 🍇 Uvas — 🪙1200, el combo sube cada 6 en vez de cada 10 (+10).
  - 🍍 Piña dorada — especial rara en partida: +100 y +5 segundos.
    La fruta dorada ⭐ da +50 y tiempo extra.
- **Modos** (selector en el menú, récord por modo y por fruta):
  - ⏱️ **Clásico**: 60 segundos, 3 vidas. Podrido/avispa quitan una vida;
    dejar caer fruta rompe el combo.
  - 🍃 **Zen**: sin vidas ni prisa (atardecer); fallar no castiga. Termina
    desde Pausa → «Terminar y ver resumen».
  - ⚡ **Contrarreloj**: empiezas con 20 s; atrapar suma +1 s, fallar
    resta 1 s y podrido/avispa restan 3 s.
- **Eventos** anunciados con banner: 🌧️ lluvia de fruta (ráfaga),
  💨 viento que desvía la caída (con indicador de dirección) y
  👑🐝 avispa reina (grande, hay que esquivarla: −2 vidas o −6 s).
  En Zen solo hay versiones suaves (sin reina).
- **Progresión**: nivel de granja con XP por partida y fruta atrapada
  (recompensa en monedas al subir), 6 misiones diarias (por modo, fruta
  dorada/piña y eventos), tienda de cajas (skins) con monedas.
- Español por defecto; botón ES/EN en el menú. Sonido con mute y ajuste
  de temblor de pantalla (screen-shake) activable/desactivable, guardado.

## Probarlo ya (web)

La exportación web está en `build/web/`. Para servirla en local:

```bash
cd build/web && python3 -m http.server 8000
# abre http://localhost:8000 en el navegador (en el móvil, la IP de tu PC)
```

Para regenerarla tras cambios:

```bash
~/workspace/tools/godot-4.8/Godot_v4.8-stable_linux.x86_64 \
  --headless --path . --export-release "Web" build/web/index.html
```

Smoke test automático (6 partidas aceleradas con piloto: todas las frutas
y los tres modos, con eventos forzados; no toca el guardado real):

```bash
~/workspace/tools/godot-4.8/Godot_v4.8-stable_linux.x86_64 \
  --headless --path . -- --smoke
# debe imprimir SMOKE_OK runs=6 con el detalle por partida
```

Capturas de tienda (menú/selector, gameplay y cada modo):

```bash
godot --path . -- --screenshot-menu=menu.png --screenshot=gameplay.png
godot --path . -- --screenshot-zen=zen.png --screenshot-timeattack=ta.png
python3 tools/make_graphics.py  # icono 512/1024 y gráfico destacado
```

## Estado de la monetización (honesto)

La capa `scripts/ads_manager.gd` reproduce el flujo real —intersticial entre
partidas como máximo cada 3 partidas y cada 90 s, recompensado opcional para
revivir (Clásico) o doblar monedas, botón «Quitar anuncios» placeholder—.
En web/editor muestra «ANUNCIO SIMULADO»; en Android con el plugin de AdMob
instalado usa anuncios reales vía `scripts/admob_bridge.gd` (IDs en
`scripts/ads_config.gd`, de prueba por defecto; guía en
`docs/admob-instalacion.md`). Sin plugin ni IDs reales no hay ingresos, y
Play Billing sigue pendiente para «Quitar anuncios».

---

# Guía paso a paso para publicar en Google Play

## 0. Expectativas realistas (sin humo)

- Publicar cuesta **25 USD una sola vez** (cuenta de desarrollador de por vida).
- Un juego casual nuevo sin marketing suele conseguir **decenas o cientos de
  descargas**, no miles. Con anuncios, el ingreso típico es de céntimos a
  pocos euros al mes hasta que hay miles de jugadores activos.
- El dinero, si llega, viene de: retención (que la gente vuelva cada día),
  búsquedas tipo «fruit catch game» en la tienda (ficha ES/EN orientada a
  eso), compartir en redes/comunidades de juegos casuales, y publicar
  también en portales web (CrazyGames/Poki) donde ellos ponen el tráfico.
- Google exige a las cuentas personales nuevas una **prueba cerrada con
  12 testers durante 14 días** antes de publicar en producción. Cuenta con
  ese plazo: recluta familia/amigos con Android cuanto antes.
- Nada de esto es ingreso garantizado. Trátalo como experimento barato de
  aprendizaje: el coste real es tu tiempo.

## 1. Cuenta de desarrollador (25 USD, una vez)

1. Entra en https://play.google.com/console y crea la cuenta de desarrollador
   (personal). Paga los 25 USD con tarjeta.
2. Verifica tu identidad (DNI) y completa el perfil de pagos si quieres
   cobrar: Google paga por transferencia a partir de 100 USD acumulados
   (umbral habitual; revísalo en tu consola).
3. El **nombre de desarrollador público lo eliges tú** (puede ser un alias,
   un alias de estudio); no tiene que ser tu nombre real.

## 2. Preparar el PC para exportar Android

En esta máquina no hay Java/Android SDK, por eso el AAB no está generado.
En tu PC (o aquí, instalándolo):

1. **JDK 17** (Temurin/OpenJDK): https://adoptium.net — Godot 4.8 pide JDK 17.
2. **Android SDK**: instala Android Studio o solo las command-line tools.
   Necesitas: platform-tools, build-tools 34+, platform android-34,
   cmdline-tools. Acepta las licencias: `sdkmanager --licenses`.
3. En Godot: *Editor → Editor Settings → Export → Android* y apunta
   `Java SDK Path` y `Android SDK Path`.
4. Plantillas de exportación: *Editor → Manage Export Templates → Download*
   (versión 4.8). Aquí ya están las de web; faltan las de Android, que
   vienen en el mismo paquete `.tpz`.
5. Instala la plantilla de build de Android en el proyecto:
   *Project → Install Android Build Template* (crea la carpeta `android/`).

## 3. Keystore de firma (¡guárdalo como oro!)

```bash
keytool -genkeypair -v -keystore cosecha-rush.keystore -alias cosecharush \
  -keyalg RSA -keysize 2048 -validity 10000
```

- Pon contraseñas fuertes y **haz copia de seguridad del `.keystore` fuera
  del PC**. Si lo pierdes, no podrás actualizar la app nunca más (con Play
  App Signing, Google guarda la clave de firma final y la tuya es de subida,
  recuperable con soporte, pero no te arriesgues).
- En Godot, preset Android → *Keystore*: ruta, usuario (alias) y contraseñas.
  El preset ya está creado en `export_presets.cfg` (AAB, arm64+armv7,
  versión 1.0.0, código 1, permiso VIBRATE, internet desactivado porque
  aún no hay anuncios reales: actívalo al conectar AdMob).

## 4. Exportar el AAB firmado

En Godot: *Project → Export → Android → Export Project* → genera
`build/android/cosecha-rush.aab`. O por línea de comandos:

```bash
godot --headless --path . --export-release "Android" build/android/cosecha-rush.aab
```

Sube primero a **prueba interna/cerrada**, instálalo en tu móvil desde el
enlace de tester y comprueba: arranque, arrastre, sonido, vibración,
guardado al cerrar y reabrir.

## 5. Crear la app en Play Console

1. *Crear app*: nombre «Cosecha Rush», idioma predeterminado español,
   tipo Juego, gratuita.
2. Completa el panel de tareas: acceso a la app (sin login → «todas las
   funciones disponibles sin restricciones»), anuncios (declara que **sí**
   contiene anuncios cuando conectes AdMob; si publicas antes sin anuncios
   reales, declara que no), clasificación de contenido (cuestionario:
   violencia leve de caricatura contra avispas → probablemente PEGI 3/7;
   responde con sinceridad), público objetivo (no dirigido a niños salvo
   que quieras cumplir el programa Families, que limita anuncios),
   seguridad de datos y política de privacidad (abajo).
3. **Prueba cerrada**: crea una pista cerrada, sube el AAB, añade al menos
   **12 testers** (correos de cuentas Google) y mantén la prueba **14 días**
   con la app instalada por ellos. Después solicita acceso a producción.
4. Producción: sube el mismo AAB (o uno nuevo con `version/code` mayor),
   notas de la versión y envía a revisión. La primera revisión puede tardar
   de días a ~2 semanas.

## 6. Ficha de la tienda (ya redactada)

Textos ES/EN listos para copiar, con recuentos de caracteres dentro de
los límites de Play y orientados a búsquedas «fruit catch game»:
**`docs/play/ficha.md`**. Gráficos en `docs/play/graficos/` (icono
512×512, gráfico destacado 1024×500 y capturas 1080×1920 de menú,
gameplay y modos) y en `assets/store/`.

## 7. Seguridad de datos y privacidad

- Sin AdMob y sin analíticas, el juego **no recoge ni comparte datos**:
  todo se guarda en el dispositivo. En el formulario de Seguridad de datos
  marca «No se recogen datos» (revisa que siga siendo cierto).
- **Al conectar AdMob**, el SDK recoge el ID de publicidad y datos de uso:
  actualiza el formulario (recogida/compartido con terceros con fines
  publicitarios) y muestra el consentimiento GDPR (UMP) en el EEE.
- Política de privacidad: Play exige una URL pública. Borrador listo abajo;
  publícalo en tu GitHub Pages o en tu propio servidor y pega la URL.

### Borrador de política de privacidad (copiar y publicar)

> # Política de privacidad — Cosecha Rush
>
> Última actualización: [fecha]
>
> Cosecha Rush es un juego casual que funciona sin cuentas de usuario.
>
> **Datos que guardamos:** únicamente en tu dispositivo (récord, monedas,
> ajustes y progreso de misiones). No se envían a ningún servidor nuestro.
>
> **Publicidad:** el juego puede mostrar anuncios de Google AdMob. Google
> puede usar el identificador de publicidad de tu dispositivo para mostrar
> anuncios y medir su rendimiento, conforme a su política:
> https://policies.google.com/technologies/ads. En el Espacio Económico
> Europeo pediremos tu consentimiento antes de mostrar anuncios
> personalizados; puedes cambiarlo en los ajustes del juego/dispositivo.
>
> **Compras:** la compra «Quitar anuncios» se procesa mediante Google Play;
> no recibimos tus datos de pago.
>
> **Menores:** el juego es apto para todos los públicos y no recoge datos
> personales de menores.
>
> **Contacto:** [tu correo de contacto de desarrollador]

## 8. AdMob (cuando quieras anuncios reales)

1. Crea cuenta en https://admob.google.com (gratis), da de alta la app
   Android con el package id del preset y enlázala con la
   ficha de Play cuando exista.
2. Crea bloques **Intersticial** y **Recompensado**; copia sus IDs.
3. Instala un plugin de AdMob para Godot 4 (p. ej. Godot AdMob Plugin de
   Poing Studios, desde AssetLib/GitHub) y sigue su guía: añade el App ID
   de AdMob al manifiesto Android y activa el permiso INTERNET en el preset.
4. En `scripts/ads_manager.gd`: pega los IDs reales en `PROD_*_ID` y
   sustituye el cuerpo de `show_interstitial()`/`show_rewarded()` por las
   llamadas del plugin manteniendo las señales. Los TODO del archivo lo
   detallan paso a paso.
5. **Durante el desarrollo usa solo los IDs de prueba de Google** (están en
   el código). Pulsar tus propios anuncios reales puede suspender tu cuenta.
6. Añade el consentimiento **UMP** (GDPR) antes del primer anuncio y
   actualiza Seguridad de datos + política de privacidad.
7. «Quitar anuncios»: crea el producto en Play Console (*Monetizar →
   Productos → Productos integrados*, id sugerido `remove_ads`, precio
   p. ej. 1,99 €) e integra Play Billing con un plugin; sustituye
   `_on_remove_ads()` en `scripts/main.gd` (TODO marcado).

## 9. Después de publicar

- Responde reseñas, corrige fallos (Play Console → Calidad → Android Vitals).
- Cada actualización: sube `version/code` (2, 3…) y `version/name` en el
  preset, exporta AAB nuevo y súbelo a producción.
- Ideas de crecimiento sin gastar: vídeo corto de gameplay, versión web
  en portales (CrazyGames/Poki) con su SDK de anuncios, eventos de
  temporada genéricos (primavera, Halloween, invierno) y nuevas frutas.

## Estructura del proyecto

```
project.godot          configuración (portrait 720x1280)
main.tscn              escena principal
scripts/main.gd        juego completo (frutas, modos, eventos, dibujo, interfaz)
scripts/ads_manager.gd monetización (simulada + puente AdMob)
scripts/admob_bridge.gd puente con el plugin AdMob de Android
scripts/ads_config.gd  IDs de anuncios (prueba por defecto)
scripts/audio_manager.gd audio procedural
icon.svg               icono vectorial
assets/store/          icono PNG 512/1024 y capturas para la ficha
docs/play/             ficha Play ES/EN, gráficos y documentos de publicación
tools/make_graphics.py regenera icono y gráfico destacado (PIL)
build/web/             exportación web lista para servir
export_presets.cfg     presets Web y Android (AAB)
```
