# ¿Quedamos? — Notas técnicas

Nombre provisional (alternativas: "Cuadramos"). Dominio y SEO: pendientes.

## Qué es

Web (después app) para que un grupo cierre **cuándo, dónde y a qué precio** quedar. Primero escapadas de finde (vuelos), después cenas (zona + restaurantes por precio). Un enlace al grupo, sin cuentas para los invitados.

## Estado

- 2026-12-06: **prototipo de diseño** (landing con demos interactivas), solo front, sin backend ni datos reales. Todo lo que se ve (findes, precios, restaurantes, nombres) es de ejemplo.

## Dónde está

- `diseno/index.html` — un único archivo (HTML + CSS + JS, sin build). Se abre en el navegador o con un servidor estático:
  `cd Proyectos/QUEDAMOS/diseno && python3 -m http.server 4173`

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
