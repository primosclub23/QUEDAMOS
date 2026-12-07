# ¿Quedamos? — Notas técnicas

Nombre provisional (alternativas: "Cuadramos"). Dominio y SEO: pendientes.

## Qué es

Web (después app) para que un grupo cierre **cuándo, dónde y a qué precio** quedar. Primero escapadas de finde (vuelos), después cenas (zona + restaurantes por precio). Un enlace al grupo, sin cuentas para los invitados.

## Estado

- 2026-12-06: **prototipo de diseño** (landing con demos interactivas), solo front, sin backend ni datos reales. Todo lo que se ve (findes, precios, restaurantes, nombres) es de ejemplo.

- 2026-12-06: **recorrido de la app** (`app/index.html`): 60 pantallas clicables, del registro al plan cerrado, más los fallos.
- 2026-12-07: la persona **acepta provisionalmente las 43 pantallas** del recorrido («de momento me parecen bien»). Pendiente: pantalla para «Prefiero que no» al pasar el cargo; flujos de Cena y Otro plan.
- 2026-12-07: **aceptados** los flujos de cena y de otro plan (60 pantallas en total).

## Dónde está

- `diseno/index.html` — landing, un único archivo (HTML + CSS + JS, sin build).
- `app/index.html` — recorrido de la app, un único archivo. Dos vistas: **Probar en vivo** (un móvil clicable con estado real) y **Ver todas las pantallas** (tablero por carriles). Enlace directo a una pantalla: `app/#g3`.
- Para verlo en local, desde la raíz del proyecto: `python3 -m http.server 4174` y abrir `/diseno/` o `/app/`.
- Publicado con GitHub Pages: `/QUEDAMOS/diseno/` y `/QUEDAMOS/app/`.

## Recorrido de la app

Siete carriles: **A** registro (8: crear cuenta e iniciar sesión separados), **B** crear plan (7), **C** invitado por enlace (7), **D** resultado, confirmación, capitán y gastos (11), **E** cuando algo sale mal (10), **F** plan de cena (10: días, dónde y precio, revisar; invitado marca días, zona y restricciones; resultado con 3 restaurantes, reserva de mesa por el capitán mesa reservada y la cuenta de la cena al día siguiente), **G** otro plan (6: qué vais a hacer, qué día y franja, revisar; invitado marca días; ya hay fecha; fecha fijada). Cada pantalla tiene su nota «Por qué así».

Reglas de diseño para que no induzca al error:
1. Una decisión por pantalla.
2. Nada empieza vacío: siempre hay una sugerencia puesta (aeropuerto detectado, nombre del plan, código pegable).
3. No se avanza a ciegas: el botón gris no se bloquea en silencio, al pulsarlo dice qué falta y marca esas filas en rojo.
4. Se revisa antes de enviar y cada línea tiene «Editar».
5. Lenguaje de amigos (Puedo / Quizá / No), sin jerga.
6. Quien recibe un enlace **no necesita cuenta**; quien organiza entra con Apple, Google o código por email (sin contraseñas).
7. **Los amigos se eligen por plan**, no en el registro (con unos apetece un plan y con otros otro): B1 «¿Qué organizáis?» y B1B «¿Con quién vas?». El invitado toca su nombre en la lista (G2) en vez de escribirlo.
8. **Presupuesto opcional** (G5): «Con tope» o «Sin límite»; el plan se calcula con el tope más bajo de quienes lo pongan.
9. **Persona imprescindible** (★ en «¿Con quién vas?»): si el plan depende de alguien (despedida, cumple), el capitán no puede reservar hasta que confirme (pantalla E10).
10. **Capitán**: quien organiza reserva el alojamiento y adelanta el dinero (C6) y puede pasar el cargo pidiéndolo: la otra persona debe aceptar (C9–C11) y hasta entonces sigue siendo capitán. **Gastos** (C7/C8, también accesibles desde el inicio y el plan cerrado durante todo el viaje): cada gasto se reparte entre quienes participaron (se quita a quien no) y se simplifican las deudas al mínimo de pagos; se marcan como pagados a mano, la app no mueve dinero.
11. Los findes no vienen marcados por defecto: así nadie dice «no puedo» sin querer.

Cómo está hecho: cada pantalla es una función `render(estado)` registrada con `add(id, carril, título, nota, render, {st, tip})`. Las variantes de error reutilizan la pantalla normal con un estado distinto (`st`). El tablero pinta todas con un estado de ejemplo y animaciones desactivadas.

Hecho solo con ejemplos: no hay backend, ni envío real de email, ni vuelos reales.

## Bugs y lecciones

- **`st` en una pantalla pisa el estado en vivo** (2026-12-07): las pantallas con `st` lo reaplican al navegar, así que borraban los gastos añadidos. `st` solo para variantes de error; el estado de ejemplo va en `DEMO`.
- **Letras cortadas en titulares** (2026-12-06): el contenedor de cada palabra del efecto de aparición tenía `overflow:hidden` con casi nada de margen, y recortaba cursivas, acentos y trazos que bajan. Solución: margen interior por los cuatro lados compensado con margen negativo.
- **Animación que pisaba `scale`**: una animación con `fill-mode: forwards` que animaba `scale` anulaba el `scale` fijo en CSS de las pegatinas en móvil. Se anima `translate`/`opacity` y se deja `scale` solo para el tamaño.
- **Verificar «Verificar» con el código vacío** decía «código incorrecto» y ocultaba el botón de pegar. Ahora distingue «faltan cifras» de «incorrecto».
- **Animaciones y captura**: con el panel del navegador oculto las animaciones se pausan y las capturas salen grises; en el tablero se desactivan las animaciones.

- **Título que confunde** (2026-12-07): «¿Cómo te llaman tus amigos?» parecía pedir los nombres de los amigos. Ahora «¿Cómo te llamas?» y los amigos van en su propio paso.
- **Cenas y dinero** (2026-12-07): en una cena nadie adelanta nada, así que los gastos no salen al reservar: al día siguiente la app pregunta quién pagó la cuenta (F10) y se reparte entre quienes fueron.

## Dirección visual

- **Tono**: gente joven, atrevido, premium. Fondo tinta oscura con manchas de color y grano; secciones alternas en crema y lima.
- **Paleta**: tinta `#0E0B14`, crema `#F4EEE2`, lima `#D7FF3D`, coral `#FF5B3A`, lila `#B7A2FF`, celeste `#8ED1FF`.
- **Tipografías** (Google Fonts): *Bricolage Grotesque* (variable: peso, ancho y tamaño óptico) para titulares y texto, *Instrument Serif* cursiva como acento emocional, *DM Mono* para etiquetas.
- **Detalles**: título cuyas letras cambian de peso con el cursor (o en onda si no hay ratón), pegatinas flotantes con parallax a distintas velocidades y respuesta al ratón, bandas con marquesina, scroll pegajoso de 3 pasos con móvil que cambia de pantalla, matriz de disponibilidad que recalcula en vivo, mapa con punto medio, tarjetas bento con inclinación 3D, botones magnéticos, cursor propio (solo escritorio), cuenta atrás.
- Respeta `prefers-reduced-motion`. Solo se animan `transform` y `opacity` (salvo el peso de las letras del título).

## Demos interactivas

1. **Findes**: 5 amigas con disponibilidad fija + la fila de "Tú"; el mejor finde = más gente, y en empate el más barato. Si falta alguien, lo dice.
2. **Cenas**: punto medio calculado como centroide de 6 pines, zonas, tope de precio (€/€€/€€€) y restaurantes inventados.

## Pendiente / ideas

- Elegir nombre y dominio; mirar SEO (landing por intención: "organizar viaje con amigos", "cuadrar fechas").
- Backend: grupos con enlace sin cuenta, respuestas por persona, plazo para confirmar.
- Datos de vuelos: **verificar qué APIs siguen abiertas** (Amadeus, Duffel, Travelpayouts…). Precios en caché (baratos, aproximados) vs. en vivo (caros). Precalcular combinaciones.
- Restaurantes: fuente por decidir (Google Places u otra) y cómo se reparten las zonas.
- Modelo de ingresos: afiliados (vuelos, alojamiento, reservas). No reservar dentro de la app (responsabilidad legal de paquetes turísticos).
- Alojamiento compartido: fuera del MVP; empezar con enlaces filtrados por capacidad y precio por persona.
- Formulario de email del prototipo: **no guarda nada**.

## Nota de entorno

El servidor de vista previa de la app no pudo arrancar desde la carpeta `Desktop` por permisos de macOS; se sirvió con `python3 -m http.server` desde Bash.
