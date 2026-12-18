# Ficha de Google Play · Cosecha Rush

Textos listos para copiar y pegar en Play Console. Idioma predeterminado de la ficha: **español (España)**; traducción añadida: **inglés (Estados Unidos)**.
Juego genérico e internacional, orientado a búsquedas «fruit catch game» / «catch fruit». Recuentos de caracteres verificados por código (incluyen espacios y saltos de línea en la descripción larga).

## Título (máx. 30 caracteres)

- ES (25/30): `Cosecha Rush: Fruit Catch`
- EN (25/30): `Cosecha Rush: Fruit Catch`

## Descripción corta (máx. 80 caracteres)

- ES (66/80): Fruit catch game: atrapa fruta, esquiva avispas y encadena combos.
- EN (65/80): Fruit catch game: catch falling fruit, dodge wasps, chain combos!

## Descripción larga ES (1426/4000 caracteres)

```
Cosecha Rush es un fruit catch game casual y rápido: la fruta cae sin parar y tu caja tiene que atraparla. Arrastra el dedo, encadena combos y supera tu récord en partidas cortas, perfectas para un descanso.

ELIGE TU FRUTA
• Melocotón equilibrado, manzana con caja más ancha, pera que cae despacio, cerezas de doble valor en racimos, sandía grande de muchos puntos y uvas que suben el combo más rápido.
• Desbloquéalas con las monedas que ganas jugando. Y ojo a la piña dorada: es rara y da un bonus enorme.

TRES MODOS DE JUEGO
• Clásico: 60 segundos y 3 vidas, cada vez más rápido.
• Zen: sin vidas ni prisa, a tu ritmo, con luz de atardecer.
• Contrarreloj: empiezas con 20 segundos; atrapar suma tiempo y fallar lo resta.

EVENTOS Y PELIGROS
• Lluvia de fruta, viento que desvía la caída y la avispa reina, que hay que esquivar sí o sí.
• Fruta podrida y avispas rompen tu combo. Las rachas suben el multiplicador hasta x5.

PROGRESIÓN
• Nivel de granja con XP y recompensas al subir de nivel.
• Misiones diarias por modo, fruta y eventos.
• Tienda de cajas, récords por modo y por fruta, todo guardado en tu dispositivo, sin cuentas.
• Español e inglés (botón ES/EN), sonido con silencio y temblor de pantalla desactivable.

Funciona sin conexión para jugar. Contiene anuncios: intersticiales ocasionales entre partidas y anuncios recompensados opcionales (revivir o doblar monedas). Tú decides si ves los recompensados.
```

## Descripción larga EN (1375/4000 caracteres)

```
Cosecha Rush is a fast, casual fruit catch game: fruit keeps falling and your crate has to catch it. Drag your finger, chain combos and beat your high score in short games, perfect for a quick break.

PICK YOUR FRUIT
• Balanced peach, apple with a wider crate, slow-falling pear, double-value cherries in bunches, big high-scoring watermelon and grapes that raise your combo faster.
• Unlock them with coins you earn by playing. And watch for the golden pineapple: it is rare and worth a huge bonus.

THREE GAME MODES
• Classic: 60 seconds and 3 lives, faster and faster.
• Zen: no lives and no rush, at your own pace in sunset light.
• Time Attack: you start with 20 seconds; catching adds time and missing takes it away.

EVENTS AND DANGERS
• Fruit rain, wind that pushes the fall sideways and the queen wasp, which you really must dodge.
• Rotten fruit and wasps break your combo. Streaks raise your multiplier up to x5.

PROGRESSION
• Farm level with XP and coin rewards when you level up.
• Daily missions by mode, fruit and events.
• Crate shop, best scores by mode and by fruit, all saved on your device, no accounts.
• English and Spanish (ES/EN button), mute option and screen shake you can turn off.

Playable offline. Contains ads: occasional interstitials between games and optional rewarded ads (revive or double your coins). Rewarded ads are always your choice.
```

## Categoría y etiquetas

- Tipo: **Juego**, gratuito.
- Categoría: **Juegos > Arcade**
- Etiquetas (elegir hasta 5 en la consola; si alguna no existe con ese nombre exacto, elegir la equivalente más cercana): Arcade, Casual, Reflejos, Sin conexión, Un jugador

## Público objetivo

Público objetivo declarado en Play Console: **13 años o más** (grupos de edad 13-15, 16-17 y 18+; **no** marcar menores de 13).
El juego es apto en contenido para todas las edades, pero **no está dirigido principalmente a niños**: declararlo así evita el programa Families de Google Play (que impone requisitos extra de anuncios y datos). Si algún día se quiere declarar para menores de 13, hay que cumplir Families, usar solo SDK de anuncios certificados y revisar la configuración de AdMob para menores antes de cambiar la declaración.

## Declaración de anuncios

**Sí, contiene anuncios** (declarar «Sí» en Play Console → Contenido de la app → Anuncios).
- **Intersticiales**: entre partidas, con límites de frecuencia (como máximo cada 3 partidas y cada 90 segundos, según el diseño actual).
- **Recompensados opcionales**: el jugador elige verlos, por ejemplo para revivir o doblar las monedas ganadas.
Nota de estado: hoy los anuncios son **simulados** (sin SDK de AdMob). Esta declaración «sí» es la correcta para la build de producción con AdMob activo; si se subiera una build sin AdMob real, habría que declarar «No» y quitar de la descripción la mención a anuncios.

## Compras integradas

**Previsto, aún placeholder** (sin Play Billing real todavía):
- Compra única **«Quitar anuncios»** (producto no consumible; id sugerido `remove_ads`; precio orientativo 1,99 €, a decidir).
- Las frutas y las cajas/skins se desbloquean con monedas del juego; no hay moneda de pago prevista.
Mientras la compra no esté integrada y probada en la build que se sube, en Play Console hay que declarar **«No»** en compras integradas y no anunciar la función en la ficha. Cuando Play Billing esté activo: declarar «Sí», indicar el rango de precios que pida la consola y añadir la frase a la descripción.

## Gráficos de la ficha (en `graficos/`)

- `icono-512.png` — icono 512×512 (varias frutas y caja).
- `grafico-destacado-1024x500.png` — gráfico destacado 1024×500.
- `captura-*.png` — capturas de teléfono 1080×1920: menú/selector de
  fruta y modo, gameplay Clásico, Zen y Contrarreloj (mínimo 2; subir
  todas las preparadas). También en `assets/store/` a 720×1280.

## Datos de contacto de la ficha (rellenar al crear la cuenta)

- Nombre de desarrollador público: `[NOMBRE_DESARROLLADOR]`
- Email de contacto público: `[EMAIL_CONTACTO]`
- URL de política de privacidad: la de `privacidad.html` una vez publicada en una URL pública (ver checklist maestra).
