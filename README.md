# 🍑 Cosecha Rush

Arcade casual vertical para móvil (y web): atrapa melocotones del Bajo Aragón
que caen de los árboles, esquiva los podridos y las avispas, y aguanta rondas
de 60 segundos cada vez más rápidas.

Hecho con **Godot 4.8**, todo procedural: gráficos dibujados por código,
audio generado por código, sin assets de terceros y sin datos personales.
Versión 1.0.0 · Package Android: `es.bernatcloud.cosecharush`

## Cómo jugar

- **Arrastra el dedo** (o el ratón) para mover la caja. En PC también valen
  las flechas ←/→ o A/D, y P/Esc para pausar.
- 🍑 Melocotón: +10 puntos. Las rachas suben el multiplicador (x2 a x5).
- ⭐ Melocotón dorado: +50 puntos y +2 segundos.
- 🤢 Podrido y 🐝 avispa: te quitan una vida (tienes 3) y rompen el combo.
- Dejar caer un melocotón rompe el combo, pero no quita vida.
- Al terminar ganas monedas para desbloquear cajas (skins) en la tienda.
- Misiones diarias con recompensa en monedas. Récord y progreso guardados
  en el dispositivo.
- Español por defecto; botón ES/EN en el menú. Sonido con mute 🔊/🔇.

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

Smoke test automático (partida completa acelerada con piloto):

```bash
~/workspace/tools/godot-4.8/Godot_v4.8-stable_linux.x86_64 \
  --headless --path . -- --smoke
# debe imprimir SMOKE_OK con la puntuación
```

## Estado de la monetización (honesto)

**Todavía no hay ingresos posibles**: los anuncios son **simulados**.
La capa `scripts/ads_manager.gd` reproduce el flujo real —intersticial entre
partidas como máximo cada 3 partidas y cada 90 s, recompensado opcional para
revivir o doblar monedas, botón «Quitar anuncios»— pero muestra una pantalla
de «ANUNCIO SIMULADO». No hay SDK de AdMob ni Play Billing instalados, y no
se cobra nada a nadie. Los TODO exactos están comentados en ese archivo.

---

# Guía paso a paso para publicar en Google Play

## 0. Expectativas realistas (sin humo)

- Publicar cuesta **25 USD una sola vez** (cuenta de desarrollador de por vida).
- Un juego casual nuevo sin marketing suele conseguir **decenas o cientos de
  descargas**, no miles. Con anuncios, el ingreso típico es de céntimos a
  pocos euros al mes hasta que hay miles de jugadores activos.
- El dinero, si llega, viene de: retención (que la gente vuelva cada día),
  compartir en redes/comunidades locales (el tema melocotón/Bajo Aragón es
  tu gancho), y publicar también en portales web (CrazyGames/Poki) donde
  ellos ponen el tráfico.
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
   p. ej. «BernatCloud»); no tiene que ser tu nombre real.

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

Sube primero a **prueba interna/cerrada**, instálalo en tu Pixel desde el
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

- **Título** (máx. 30): `Cosecha Rush: Melocotones`
- **Icono**: `assets/store/icon-512.png` (512×512). Capturas:
  `assets/store/screenshot-1-gameplay.png` y `screenshot-2-menu.png`
  (720×1280; Play pide mínimo 2, ratio 16:9 o 9:16).
- **Gráfico destacado** (1024×500): pendiente de crear (puedes componerlo
  con el icono y el título sobre fondo de huerta).

**Descripción corta ES** (máx. 80):
> Atrapa melocotones, esquiva avispas y supera tu récord en 60 segundos 🍑

**Descripción larga ES:**

> 🍑 ¡La cosecha del Bajo Aragón está en tus manos!
>
> Los melocotoneros están cargados y la fruta cae sin parar. Mueve tu caja,
> atrapa melocotones, encadena combos y aguanta rondas de 60 segundos cada
> vez más rápidas. ¿Serás capaz de batir tu récord?
>
> ⭐ Melocotones dorados que dan puntos extra y tiempo
> 🤢 ¡Cuidado con los podridos! Y con las avispas 🐝
> 🔥 Multiplicador por rachas: x2, x3… ¡hasta x5!
> 🧺 Desbloquea cajas nuevas con las monedas de cada cosecha
> 🎯 Misiones diarias con recompensa
> 🏆 Récord guardado en tu móvil, sin cuentas ni registros
>
> Un arcade casual, rápido y para todas las edades, inspirado en la huerta
> del Bajo Aragón. Partidas de un minuto: perfectas para un descanso.
>
> Sin conexión necesaria. Contiene anuncios opcionales (revivir y doble
> monedas) que puedes quitar con una compra única.

**Short description EN** (max 80):
> Catch peaches, dodge wasps and beat your record in 60 seconds 🍑

**Full description EN:**

> 🍑 The Bajo Aragón peach harvest is in your hands!
>
> The trees are loaded and fruit is falling fast. Move your crate, catch
> peaches, chain combos and survive 60-second rounds that keep getting
> quicker. Can you beat your own record?
>
> ⭐ Golden peaches for bonus points and extra time
> 🤢 Watch out for rotten ones — and the wasps 🐝
> 🔥 Streak multiplier: x2, x3… up to x5!
> 🧺 Unlock new crates with the coins from every harvest
> 🎯 Daily missions with rewards
> 🏆 High score saved on your phone, no accounts needed
>
> A fast, casual arcade for all ages, inspired by the orchards of Bajo
> Aragón in Spain. One-minute games, perfect for a quick break.
>
> Works offline. Contains optional ads (revive and double coins) that can
> be removed with a one-time purchase.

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
   Android con el package `es.bernatcloud.cosecharush` y enlázala con la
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
- Ideas de crecimiento sin gastar: compartir en comunidades de Calanda/
  Bajo Aragón, vídeo corto de gameplay, versión web en portales
  (CrazyGames/Poki) con su SDK de anuncios, y eventos de temporada
  (fiestas del Pilar, Rompida) dentro del juego.

## Estructura del proyecto

```
project.godot          configuración (portrait 720x1280)
main.tscn              escena principal
scripts/main.gd        juego completo (estados, dibujo, interfaz)
scripts/ads_manager.gd monetización simulada + TODOs de AdMob
scripts/audio_manager.gd audio procedural
icon.svg               icono vectorial
assets/store/          icono PNG 512/1024 y capturas para la ficha
build/web/             exportación web lista para servir
export_presets.cfg     presets Web y Android (AAB)
```
