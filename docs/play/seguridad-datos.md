# Seguridad de datos (Data Safety) · Cosecha Rush

Formulario de Play Console → Contenido de la app → Seguridad de datos.
**Escenario principal: build de producción CON Google AdMob activo.** Al final, qué cambia si se publica sin AdMob.

## Resumen honesto

- El juego **no tiene cuentas ni servidor propio** y **no recoge datos por su cuenta**: el progreso (récord/monedas/misiones o partida guardada, ajustes) se guarda **solo en el dispositivo**.
- Quien sí recoge datos es el **SDK de Google Mobile Ads (AdMob)**, integrado para mostrar anuncios (intersticiales entre partidas y recompensados opcionales). Google documenta qué recoge su SDK; hay que declarar eso en el formulario, aunque no lo recojamos «nosotros» directamente.
- No se vende ningún dato. No hay analíticas propias ni de terceros aparte de AdMob.

## Respuestas del formulario (con AdMob activo)

1. ¿Tu app recoge o comparte alguno de los tipos de datos de usuario obligatorios? → **Sí** (por el SDK de AdMob).
2. ¿Todos los datos de usuario recogidos por tu app están cifrados en tránsito? → **Sí** (el SDK de Google transmite por HTTPS/TLS).
3. ¿Ofreces a los usuarios una forma de solicitar que se eliminen sus datos? → **Sí**: sin cuentas, el usuario puede borrar los datos locales desinstalando la app o borrando sus datos en Ajustes de Android, restablecer/borrar su ID de publicidad en los ajustes del dispositivo, y solicitar la eliminación escribiendo a `[EMAIL_CONTACTO]` (ver política de privacidad). Indicar esa vía en el campo que pida la consola.
4. ¿Tu app ha sido revisada de forma independiente según un estándar de seguridad global? → **No** (salvo que se haga esa revisión).

## Tipos de datos a declarar (recogidos por el SDK de AdMob)

| Tipo de dato (categoría Play) | ¿Recogido? | ¿Compartido? | Finalidad | Obligatorio u opcional |
|---|---|---|---|---|
| ID de dispositivo u otros ID (identificador de publicidad) | Sí | Sí (con Google / socios publicitarios de AdMob) | Publicidad o marketing; prevención de fraude, seguridad y cumplimiento | Obligatorio para mostrar anuncios; el usuario puede limitarlo/borrarlo en ajustes del dispositivo y, en el EEE, rechazar anuncios personalizados en el consentimiento UMP |
| Actividad en la app — interacciones con anuncios (impresiones, clics, vídeos vistos) y aperturas de la app | Sí | Sí (con Google / socios de AdMob) | Publicidad o marketing; análisis (medición de anuncios) | Obligatorio para mostrar/medir anuncios |
| Información y rendimiento de la app — registros de fallos y diagnósticos | Sí (diagnóstico del SDK) | Sí (con Google) | Análisis; prevención de fraude, seguridad y cumplimiento | Obligatorio |
| Ubicación aproximada (estimada por Google a partir de la dirección IP; el juego **no** pide permiso de ubicación) | Sí, si el SDK la deriva de la IP | Sí (con Google / socios de AdMob) | Publicidad o marketing; prevención de fraude | Obligatorio para anuncios; sin permiso de ubicación del dispositivo |

No declarar: nombre, email, teléfono, ubicación precisa, fotos, contactos, mensajes, datos de salud, datos financieros (los pagos, si algún día hay compras, los procesa Google Play y no recibimos datos de pago), ni ningún dato recogido por código propio, porque no existe.

> Antes de enviar el formulario, contrastar esta tabla con la documentación vigente de Google sobre divulgación de datos del SDK de Mobile Ads y con la versión concreta del plugin/SDK integrado: si Google añade o quita tipos de datos, manda su documentación, no esta nota.

## Consentimiento (EEE/Reino Unido)

Con AdMob hay que mostrar el formulario de consentimiento **UMP** de Google antes del primer anuncio personalizado y respetar la elección (anuncios no personalizados si el usuario rechaza). Esto no es una casilla del Data Safety, pero es requisito para servir anuncios en Europa y debe estar en la build.

## Qué cambia SIN AdMob

Si se publica una build sin SDK de anuncios (como la actual, con anuncios simulados) y sin analíticas:

- ¿Recoge o comparte datos? → **No, no se recogen datos** (todo queda en el dispositivo).
- La ficha no mostrará la sección de datos recogidos/compartidos.
- Declaración de anuncios: «No». Descripción y política de privacidad sin mención a AdMob (la política sigue siendo obligatoria en Play aunque no se recoja nada).
- Al conectar AdMob en una actualización hay que **actualizar el formulario y la política antes de subir esa build**: publicar con AdMob y el formulario en «no se recoge nada» es motivo de rechazo/suspensión.
