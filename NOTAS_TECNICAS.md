# ¿Quedamos? — Notas técnicas

Nombre provisional (alternativas: "Cuadramos"). Dominio y SEO: pendientes.

## Qué es

Web (después app) para que un grupo cierre **cuándo, dónde y a qué precio** quedar. Primero escapadas de finde (vuelos), después cenas (zona + restaurantes por precio). Un enlace al grupo, sin cuentas para los invitados.

## Estado

- 2026-12-06: **prototipo de diseño** (landing con demos interactivas), solo front, sin backend ni datos reales. Todo lo que se ve (findes, precios, restaurantes, nombres) es de ejemplo.

- 2026-12-06: **recorrido de la app** (`app/index.html`): 61 pantallas clicables, del registro al plan cerrado, más los fallos.
- 2026-12-07: la persona **acepta provisionalmente las 43 pantallas** del recorrido («de momento me parecen bien»). Pendiente: pantalla para «Prefiero que no» al pasar el cargo; flujos de Cena y Otro plan.
- 2026-12-07: **aceptados** los flujos de cena y de otro plan (61 pantallas en total).

## Dónde está

- `diseno/index.html` — landing, un único archivo (HTML + CSS + JS, sin build).
- `app/index.html` — recorrido de la app, un único archivo. Dos vistas: **Probar en vivo** (un móvil clicable con estado real) y **Ver todas las pantallas** (tablero por carriles). Enlace directo a una pantalla: `app/#g3`.
- Para verlo en local, desde la raíz del proyecto: `python3 -m http.server 4174` y abrir `/diseno/` o `/app/`.
- Publicado con GitHub Pages: `/QUEDAMOS/diseno/` y `/QUEDAMOS/app/`.

## Recorrido de la app

Siete carriles: **A** registro (8: crear cuenta e iniciar sesión separados), **B** crear plan (7), **C** invitado por enlace (7), **D** resultado, confirmación, capitán y gastos (12), **E** cuando algo sale mal (10), **F** plan de cena (11: días, dónde y precio, revisar; invitado marca días, zona y restricciones; resultado con 3 restaurantes, reserva de mesa por el capitán mesa reservada y la cuenta de la cena al día siguiente), **G** otro plan (6: qué vais a hacer, qué día y franja, revisar; invitado marca días; ya hay fecha; fecha fijada). Cada pantalla tiene su nota «Por qué así».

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
10. **Sitio propio**: si el restaurante o el alojamiento que queréis no sale entre las recomendaciones, se añade a mano (F11 y C12) y el resto del flujo (reserva, gastos) usa ese sitio igual.
11. **Capitán**: quien organiza reserva el alojamiento y adelanta el dinero (C6) y puede pasar el cargo pidiéndolo: la otra persona debe aceptar (C9–C11) y hasta entonces sigue siendo capitán. **Gastos** (C7/C8, también accesibles desde el inicio y el plan cerrado durante todo el viaje): cada gasto se reparte entre quienes participaron (se quita a quien no) y se simplifican las deudas al mínimo de pagos; se marcan como pagados a mano, la app no mueve dinero.
12. Los findes no vienen marcados por defecto: así nadie dice «no puedo» sin querer.

Cómo está hecho: cada pantalla es una función `render(estado)` registrada con `add(id, carril, título, nota, render, {st, tip})`. Las variantes de error reutilizan la pantalla normal con un estado distinto (`st`). El tablero pinta todas con un estado de ejemplo y animaciones desactivadas.

Hecho solo con ejemplos: no hay backend, ni envío real de email, ni vuelos reales.

## Bugs y lecciones

- **Foursquare gratis no da precio** (2026-12-07): precio y valoración son campos Premium (error 429 sin créditos) y el crédito de 200 $/mes no aparece en cuentas nuevas. Probar los campos clave de una API con la cuenta real antes de diseñar sobre ellos.
- **Resultados de búsqueda desbordaban la pantalla** (2026-12-07): con 5 resultados, A5 y G4 pasaban de 660 px. Se limitó a 4. Con datos reales hay que revisar el peor caso (nombres largos, 0 resultados).
- **Contador de pantallas** (2026-12-07): se anunció 54 y 60 cuando eran 53 y 59. Contar siempre con el tablero (`.bwrap .sc`), no sumando a mano.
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

## Fuentes de datos (investigado 2026-12-07)

Verificado en las páginas de cada proveedor o en resultados de búsqueda; lo marcado «sin verificar» hay que comprobarlo antes de construir.

| Dato | Opción | Estado |
|---|---|---|
| Aeropuertos | OurAirports (CSV diario, dominio público) | Usable sin restricciones. OpenFlights es ODbL (exige atribución y share-alike): evitarlo |
| Vuelos | **Amadeus Self-Service: cerrado el 17-jul-2026** | Descartado |
| Vuelos | Travelpayouts / Aviasales **Data API** (precios más baratos en caché, 2–7 días) | Abierto al registrarse y conectar el programa Aviasales. Sirve para «¿cuánto cuesta aprox.?» y para enlaces de afiliado. La Search API en tiempo real exige 50.000 usuarios/mes |
| Vuelos | Duffel | Autoservicio, pago por uso (~3 $ por pedido + 1 %, sin coste inicial), sandbox gratis. Solo tiene sentido si la app reserva vuelos (no es el plan). Precio **sin verificar** en su web |
| Vuelos | Skyscanner API | Solo socios aprobados (>100k visitas/mes) y prohíbe cachear precios. No viable al empezar |
| Vuelos | Kiwi Tequila | Cerrado al público desde 2024; solo socios B2B. Queda su programa de afiliados (sin verificar) |
| Restaurantes | Google Places (New) | Cuota gratis mensual por nivel (10.000 Essentials, 5.000 Pro, 1.000 Enterprise). Pedir un campo Pro sube toda la respuesta a Pro. Condiciones de caché **sin verificar** |
| Restaurantes | Foursquare Places | 200 $/mes de crédito gratis, pueden cambiarlo con 30 días de aviso. Precio de restaurante **sin verificar** |
| Restaurantes | OpenStreetMap (Overpass) | Gratis, ODbL (atribución + share-alike), pero sin dato de precio estándar y cobertura irregular |
| Reservar mesa | TheFork / ElTenedor | API solo por aprobación (integrations@thefork.com); la API de partners figura «próximamente» |
| Alojamiento | Booking Demand API | Exige ser Managed Affiliate Partner con contrato. Empezar con enlaces de afiliado filtrados |

Conclusión provisional: la app **no necesita reservar**. Para el MVP basta Travelpayouts (precios orientativos + enlaces), OurAirports para el listado de aeropuertos, y Google Places o Foursquare para los restaurantes (con cuota gratis) más enlaces de reserva. El punto medio de una cena se calcula en la propia app a partir de las zonas.

**Aeropuertos reales ya integrados** (2026-12-07): `app/airports.json` (226 KB) sale de `airports.csv` de OurAirports (12,8 MB, dominio público), filtrado a aeropuertos grandes y medianos con servicio regular e IATA. Buscador por ciudad o código en A5 y G4, más «Usar mi ubicación» (aeropuerto más cercano; **sin probar en móvil**, solo existe en navegadores con geolocalización). Los nombres en español salen de Wikidata (consulta SPARQL por código IATA, ~300 KB; CC0): 2.366 de 3.245 aeropuertos tienen ciudad en español, el resto queda con el nombre de OurAirports (inglés). El buscador entiende ambos idiomas (`Lisbon` y `Lisboa`). Orden de los resultados: coincidencia (código exacto > ciudad que empieza > resto), luego aeropuerto grande, España y popularidad (nº de idiomas de su página en Wikidata, `wikibase:sitelinks`). Esa consulta va aparte de la de nombres porque descartaba aeropuertos sin enlaces. Cada aeropuerto del JSON es `[iata, nombre, ciudad, país, lat, lon, ciudad en inglés, grande, popularidad]`. Para regenerar: bajar el CSV a una carpeta aparte y filtrar columnas `scheduled_service=yes`, `iata_code` no vacío y `type` large/medium.

**Restaurantes con OpenStreetMap, intento del 2026-12-07:** los tres servidores públicos de Overpass probados (overpass-api.de, overpass.kumi.systems y overpass.private.coffee) fallaron (502 o «runtime error»). No se pudo medir qué campos trae (precio, cocina…). Conclusión: un servidor público de Overpass no es fiable para un producto; haría falta uno propio o una fuente de pago.

**Foursquare, prueba real del 2026-12-07** (clave guardada en `.env`, ignorada por git; endpoint `places-api.foursquare.com/places/search`, cabecera `X-Places-Api-Version: 2025-06-17`): la búsqueda básica funciona (50 resultados en 1,2 km de Malasaña, Madrid; con nombre, categoría, dirección, teléfono 98 %, web 86 %). **El precio y la valoración son campos Premium y devuelven 429 «sin créditos»**: exigen comprar créditos. El crédito gratis de 200 $/mes **no aparece** en la cuenta nueva; solo hay un tope gratis de llamadas Pro. Conclusión: con la capa gratis de Foursquare no hay precio por restaurante.

**Decisión (2026-12-07): sin precio de la fuente; lo pone el grupo.** Los restaurantes se muestran con «Precio por confirmar» y el tope del grupo se comprueba al reservar. `tools/fetch_restaurants.py` baja 50 restaurantes por zona (5 zonas de Madrid, Barcelona, Valencia y Sevilla) a `app/restaurants.json`, **ignorado por git**: no está comprobado que las condiciones de Foursquare permitan publicar sus datos, así que en Pages se ven 3 restaurantes de ejemplo y en local, los reales. La clave está en `.env` (también ignorado) y no sale del ordenador. Se filtran categorías no comida (librerías, cafeterías) y se prioriza la cocina elegida y tener web. Los datos son ruidosos (p. ej. una librería-café como «Mediterránea»).

Sin investigar: geocodificación (pasar barrios a coordenadas), coste real de Google Places a escala, y si Travelpayouts cubre precios por trayecto para el cálculo de «reparto justo».

## Backend: Supabase (propuesto 2026-12-07, pendiente de crear)

Comprobado en la documentación de Supabase y en guías de terceros; los números de la capa gratis **hay que confirmarlos en su página de precios**.

- **Capa gratis:** ~2 proyectos activos, 500 MB de base de datos por proyecto, ~50.000 usuarios activos al mes (una guía antigua decía 10.000), y los proyectos gratis **se pausan por inactividad** (una fuente dice 1 semana). Pro cuesta ~25 $/mes.
- **Región:** elegir una región concreta de la UE, no «Europe» genérica (esa incluye Londres y Zúrich, que no son UE): Irlanda, París, Frankfurt o Estocolmo. Recomendada: Frankfurt (`eu-central-1`).
- **Login por código de email:** el remitente de Supabase incluido envía **solo 2 emails/hora y solo a miembros del equipo**, así que el login sin contraseña **exige SMTP propio** (Brevo, Resend…). Con SMTP propio el límite por defecto sería ~30/hora (sin verificar). Para mandar bien conviene un dominio propio.
- **Apple y Google:** para más adelante; Apple exige cuenta de pago de desarrollador.
- **Git:** esquema en `supabase/migrations/` y despliegue con `supabase db push` desde GitHub Actions; funciona en todos los planes. La integración con ramas de vista previa es solo Pro. **No tocar el esquema desde el panel web** (rompe el historial de migraciones; si pasa, `supabase db pull`).
- **Claves:** `anon` es pública por diseño; la `service_role` y la contraseña de la base de datos **nunca** al repositorio ni al chat; van como secretos de GitHub Actions y en `.env`.

## Pendiente / ideas

- Elegir nombre y dominio; mirar SEO (landing por intención: "organizar viaje con amigos", "cuadrar fechas").
- Backend: grupos con enlace sin cuenta, respuestas por persona, plazo para confirmar.
- Datos de vuelos: ver «Fuentes de datos». Precios en caché (baratos, aproximados) vs. en vivo (caros).
- Restaurantes: fuente por decidir (Google Places u otra) y cómo se reparten las zonas.
- Modelo de ingresos: afiliados (vuelos, alojamiento, reservas). No reservar dentro de la app (responsabilidad legal de paquetes turísticos).
- Alojamiento compartido: fuera del MVP; empezar con enlaces filtrados por capacidad y precio por persona.
- Formulario de email del prototipo: **no guarda nada**.

## Nota de entorno

El servidor de vista previa de la app no pudo arrancar desde la carpeta `Desktop` por permisos de macOS; se sirvió con `python3 -m http.server` desde Bash.


## Backend: migraciones y CI (2026-12-07)

- `supabase/migrations/20261207100000_initial_schema.sql`: tablas `plans`, `members`, `responses`, `expenses`, `settlements`, RLS activada en todas.
- Organizador = cuenta Supabase Auth (RLS: solo ve/edita sus planes). Invitado = sin cuenta: el rol `anon` no tiene acceso a tablas; solo funciones `security definer`: `get_plan_public(token)`, `claim_member(token, member_id)` (devuelve secreto, se guarda su hash), `join_plan(token, nombre)`, `submit_response(token, member_id, secreto, respuestas)`. Organizador: `create_plan(...)`.
- Despliegue: `.github/workflows/supabase.yml` ejecuta `supabase db push` en cada push a `main` que toque `supabase/`. Secretos de GitHub (los pone la persona en Settings > Secrets > Actions): `SUPABASE_ACCESS_TOKEN`, `SUPABASE_DB_PASSWORD`, `SUPABASE_PROJECT_REF`.
- Verificado: sintaxis SQL/plpgsql con pglast (39 sentencias, 4 funciones plpgsql). **No ejecutado contra Postgres real** (sin Docker): el primer `db push` en CI es la primera prueba real. Nunca editar el esquema en el panel; todo por migraciones.
- Lección CI: la CLI de Supabase actual apunta por defecto a la base LOCAL; en Actions hay que usar `supabase db push --remote` (sin ello falla con ECONNREFUSED 127.0.0.1:54322).
- CI: en no interactivo `db push --remote` exige `--yes` para confirmar.

## Login del organizador (2026-12-07)

- `acceso.html`: página real de acceso con código por email (`signInWithOtp` → `verifyOtp`, supabase-js por CDN). Usa la clave PÚBLICA (publishable) y la URL del proyecto; es seguro publicarlas, la protección son las políticas RLS. Nunca poner aquí `service_role` ni `sb_secret_`.
- Para que llegue el CÓDIGO (no un enlace) hay que editar la plantilla "Magic link" en Supabase (Auth > Email Templates) e incluir `{{ .Token }}`.
- El remitente integrado de Supabase envía 2 correos/hora y solo a miembros del equipo: para uso real, SMTP propio (Resend/Brevo) en Auth > SMTP Settings.
- Auth > URL Configuration: Site URL y redirect = https://primosclub23.github.io/QUEDAMOS/app/ (más http://127.0.0.1:4174 para pruebas).
- Verificado: la página carga sin errores de consola. NO verificado: envío y verificación reales del código (depende de SMTP/plantilla).
- Login verificado de extremo a extremo (2026-12-07): código de 8 cifras por Resend en ~3 s y sesión iniciada. Limitación: sin dominio verificado en Resend solo se envía a la cuenta propietaria; para amigos hace falta dominio propio.

## Primer corte real conectado (2026-12-07)

- `plan.html` (una página, dos modos): sin `?t=` = organizador (necesita sesión): crea plan (tipo, nombre, su nombre, amigos, sábados propuestos) con `create_plan`, ve «Tus planes». Con `?t=TOKEN` = invitado/vista del plan: `get_plan_public` → elige su nombre (`claim_member`) o se une (`join_plan`) → marca Puedo/Quizá/No por día y tope opcional (`submit_response`). El organizador además ve el enlace y el resultado (consulta directa por RLS) con tope del grupo = el más bajo.
- El secreto del invitado se guarda en `localStorage` (`quedamos:<token>`); si `submit_response` dice que no puede comprobar quién es, se borra y vuelve a elegir nombre.
- `answers` = `{days:{AAAA-MM-DD:'si'|'qz'|'no'}, budget:number|null}`. Solo fechas y presupuesto: aeropuerto, vuelos, restaurantes, capitán y gastos siguen solo en el prototipo.
- Verificado: carga sin errores; enlace falso → «Enlace no válido» (RPC real); sin sesión → pide entrar. NO verificado: crear plan, claim y responder con datos reales (requiere sesión por código de email).
- Lección permisos: este proyecto Supabase NO concede permisos automáticos a tablas nuevas (error 42501 «permission denied for table»). Cada migración con tablas debe incluir su GRANT a `authenticated` (el RLS por sí solo no basta). Corregido en 20261207120000_grants_authenticated.sql tras la primera prueba real.
- Tras la 1ª prueba real: el organizador responde en su plan (RLS por user_id, sin secreto); `get_my_response` rellena el formulario con lo ya guardado; resultados por fecha con «mejor opción» y nombres de quizá. Migración 20261207130000.
- Recuperar identidad de invitado (sin cuenta): si pierde el navegador, el organizador pulsa «Liberar» en la lista Personas (limpia claim_hash/claimed_at por RLS, sin migración); la persona vuelve a elegir su nombre y get_my_response recupera sus respuestas. Diseño deliberado: nadie puede quedarse el nombre de otro sin que el organizador lo autorice.

## Despliegue en Hostinger (primosclub23.com/quedamos/) — preparado, sin subir

- Estructura del sitio (igual en GitHub Pages y Hostinger): `index.html` (redirige a `diseno/`), `acceso.html`, `plan.html` en la raíz; `diseno/` (landing) y `app/` (recorrido del prototipo, 61 pantallas). `acceso.html` y `plan.html` se movieron de `app/` a la raíz para quedar en `/quedamos/` sin `/app/` en medio. Las URLs antiguas `/QUEDAMOS/app/acceso.html` y `/QUEDAMOS/app/plan.html` de GitHub Pages ya no existen.
- Rutas: todo es relativo (`plan.html`, `../diseno/`, `fetch('airports.json')`) y los enlaces del plan se calculan con `location.origin + location.pathname`; no hay URLs fijas ni service worker/manifest.
- `.github/workflows/deploy-hostinger.yml`: en cada push a `main` (salvo cambios solo en `supabase/`, `tools/`, notas) arma `_site/` con lista blanca (index, acceso, plan, `.htaccess`, `diseno/`, `app/` sin `restaurants.json`) y la sube por FTPS con SamKirkland/FTP-Deploy-Action. Secretos de GitHub: `FTP_SERVER`, `FTP_USERNAME`, `FTP_PASSWORD`. `security: loose` (certificado FTPS de Hostinger no coincide con el host). `server-dir: ./` asume cuenta FTP limitada a `public_html/quedamos`.
- `.htaccess` (solo en `/quedamos/`): HTTPS forzado, `Options -Indexes`, `DirectoryIndex index.html`, bloquea `.env`, `.py`, `.md`, etc.
- Supabase (hay que ponerlo a mano): Site URL `https://primosclub23.com/quedamos/` y Redirect URLs `https://primosclub23.com/quedamos/` y `https://primosclub23.com/quedamos/acceso.html`.
- Login verificado en producción (2026-12-07): https://primosclub23.com/quedamos/acceso.html con un correo ajeno; remitente no-reply@primosclub23.com, sin spam.

## Aeropuerto de origen en el flujo real (2026-12-07)

- `plan.html`: en planes de tipo `escapada` cada persona elige su aeropuerto de salida (buscador sobre `app/airports.json`, mismo ranking que el prototipo: coincidencia ×10 − grande×4 − España×2 − popularidad/50). Se guarda en `answers.origin` (IATA) y es obligatorio para guardar; el organizador ve «Salidas» agrupadas.
- Precios (pendiente): Travelpayouts Data API, endpoint `GET https://api.travelpayouts.com/aviasales/v3/prices_for_dates` con cabecera `X-Access-Token`; devuelve precios en caché de búsquedas de usuarios de Aviasales (últimas ~48 h), límite 600 (según su tabla de límites, vigente desde 14-06-2024). Requiere cuenta Travelpayouts y programa Aviasales conectado. El token NO puede ir en el navegador: irá en una Edge Function de Supabase (secreto). Parámetros exactos de v3 sin verificar en docs oficiales.

## Precios de vuelos reales (2026-12-07)

- Edge Function `supabase/functions/flight-prices` (desplegada por CI con `supabase functions deploy --no-verify-jwt --yes`): proxy de Travelpayouts `GET /aviasales/v3/prices_for_dates`. Secreto `TRAVELPAYOUTS_TOKEN` (Supabase y GitHub). Exige un `token` de plan válido (comprueba `get_plan_public`) y una lista blanca de parámetros (origin, destination, departure_at, return_at, direct, limit≤50); devuelve ofertas recortadas. Con `verify_jwt` desactivado porque las claves publishable nuevas no son JWT.
- Verificado con llamada real: MAD→ enero 2027 devuelve el más barato por destino (con `unique=true` si no se indica destino); token falso → «Enlace no válido».
- `plan.html` (vista del organizador, escapadas): toma el mes de la «mejor opción», pide a la función los destinos más baratos desde cada aeropuerto de salida, cruza los destinos comunes y los ordena por coste total (precio × personas de cada salida), con aviso si supera el tope más bajo del grupo. Prueba con MAD+BCN en dic 2026: 35 destinos comunes (p. ej. PMI 33/35 €).
- Límites: son precios en caché de búsquedas recientes (ida y vuelta del mes, no del finde exacto); el tope del grupo es presupuesto total pero solo se compara con el vuelo. Códigos de ciudad (MIL, LON, PAR…) se traducen con un mapa corto. Pendiente: enlaces de afiliado (requieren el `marker` de Travelpayouts), alojamiento y precio del finde exacto.
- Enlaces de afiliado (2026-12-07): cada precio enlaza a `https://www.aviasales.com{link}&marker=818326` (marker de Travelpayouts, público; el agente lo leyó del perfil y dijo «casi seguro»). SIN verificar que la comisión se registre (revisar en el panel de Travelpayouts tras un clic de prueba) ni el dominio aviasales.com vs .es. La pantalla avisa de que los enlaces pueden dar comisión.
- UX: si un invitado escribe un nombre ya usado en «No estoy en la lista», se le explica que pida al organizador liberarlo.

## Alojamiento (2026-12-07)

- Fuentes: Travelpayouts cerró Hotellook (API desactivada el 20-10-2025, según su FAQ); Booking/Airbnb sin API abierta. Decisión (igual que restaurantes): sin precio de fuente; el grupo propone alojamientos (nombre, enlace opcional, precio TOTAL de la estancia) y vota. Enlaces de búsqueda a Booking y Airbnb con destino, fechas (sáb–dom, orientativas) y nº de personas; sin afiliación todavía.
- Flujo: el organizador pulsa «Elegir este destino» en un destino con vuelos baratos → `plans.settings.chosen = {dest, name, date, cap, flight:[{o,price}]}` (por RLS, sin migración). Todos ven el destino y la sección Alojamiento; cada persona ve «Tu viaje ≈ tu vuelo + alojamiento/personas» y si cabe en el tope.
- Migración 20261207140000: tablas `lodging` y `lodging_votes` (RLS solo organizador; invitados por funciones `add_lodging`, `vote_lodging`, `remove_lodging` con `auth_member` interna, solo ejecutable por el dueño de las funciones), y `get_plan_public` devuelve `lodging` con votos. Límite 15 alojamientos por plan.
- El precio por persona divide entre TODAS las personas del plan (no solo las que respondieron). Pendiente: elegir alojamiento ganador, capitán que reserva y gastos.

## Capitán y gastos (2026-12-07)

- Migración 20261207150000: `plans.captain_pending_member_id`; funciones (todas con `auth_member`): `request_captain_handover`, `respond_captain_handover`, `add_expense`, `remove_expense`, `mark_settlement`; `current_captain()` interna (capitán elegido o, si no hay, el organizador). `get_plan_public` devuelve `captain_member_id` efectivo, `captain_pending_member_id`, `expenses` y `settlements`.
- Reglas: el cargo de capitán SOLO cambia cuando la persona propuesta acepta (rechazar o cancelar deja al capitán actual). El gasto lo anota quien paga (`paid_by` = quien lo anota) y se reparte a partes iguales entre las personas marcadas; el reparto de céntimos no pierde ninguno (el resto va a los primeros por id). Quién debe a quién = `settle()` en `plan.html` (emparejamiento greedy deudor mayor ↔ acreedor mayor; verificado: suma neta 0). Las devoluciones se marcan pagadas por quien paga o quien cobra; la marca va por pareja (de→a) y no se resetea si cambian los gastos. El dinero se mueve fuera de la app.
- Solo aparece cuando el organizador ha elegido destino. Pendiente: persona imprescindible (bloquea reservar hasta su sí), restaurantes/cenas y «otro plan» en el flujo real.
- Fix tras la prueba: la marca de «pagado» guarda el importe marcado (`settlements.amount_cents`, migración 20261207160000, `mark_settlement` con `p_cents`); si la deuda cambia, la marca deja de valer y se avisa «vuelve a marcarlo». Marcas antiguas sin importe cuentan como no pagadas.

## Persona imprescindible (2026-12-07)

- Migración 20261207170000: `plans.key_status` (`pending`/`confirmed`/`declined`, por defecto `pending`) y `respond_key()` (solo la persona marcada en `key_member_id`, vía `auth_member`). `get_plan_public` devuelve `key_status`.
- El organizador la elige (o la quita) en su bloque «⭐ Persona imprescindible» con una actualización directa por RLS (`key_member_id` + `key_status='pending'`, así cambiar la persona siempre reinicia la confirmación). La persona ve «Sí, cuenten conmigo» / «No puedo».
- Bloqueo: mientras la persona no haya confirmado, se ocultan los enlaces para reservar (vuelos de afiliado y búsquedas de Booking/Airbnb) y se explica por qué; el resto (votar, anotar gastos) sigue disponible. Es un bloqueo de interfaz, NO de seguridad: la reserva ocurre fuera de la app. Si declina, el aviso pide cambiar fecha o persona.
- Con esto el flujo de escapadas del prototipo queda en el real salvo cenas/restaurantes y «otro plan».
- Lección: un `const` usado antes de declararse dentro de la misma función rompe la página entera (`Cannot access 'keyM' before initialization`) y `node --check` NO lo detecta. Antes de subir cambios de plan.html, cargar la página real (guest con el plan de prueba) en el navegador y mirar la consola.
- Cada persona ve SU vuelo (enlace de afiliado desde su aeropuerto) una vez elegido el destino: `settings.chosen.flight` guarda `{o, price, link}` por salida. Los destinos elegidos antes de este cambio no tienen enlace: el organizador debe volver a elegirlos.

## Cenas y restaurantes en el flujo real (2026-12-07)

- Crear plan «Cena» (`plan.html`): zona (8 zonas: 5 de Madrid, Barcelona, Valencia, Sevilla) y cocina opcional (`settings.zone`, `settings.cuisine`), y los próximos 14 días (viernes y sábados marcados). Los invitados marcan días, restricciones (`answers.diet`: vegetariano, vegano, sin gluten, sin lactosa, frutos secos, halal) y tope por persona.
- Edge Function `restaurants` (Foursquare Places nuevo, `categories=13065`, radio 1500 m, 30 resultados; secreto `FOURSQUARE_API_KEY` en Supabase): consulta en directo, NO guarda datos, solo con enlace de plan válido y zona/cocina de lista cerrada; sin precio (plan gratuito). El restaurante elegido sí se guarda en `settings.chosen.place` (nombre, categorías, dirección, web, teléfono): sin verificar que las condiciones de Foursquare lo permitan, revisar antes de abrir a más gente.
- Organizador: mejor fecha + restricciones del grupo + hasta 8 restaurantes + «Elegir este restaurante». Todos ven teléfono/web/mapa (ocultos si la persona imprescindible no ha confirmado), el capitán «reserva la mesa» y la cuenta se anota al acabar (mismos gastos y reparto que en escapadas).
- Verificado con un cliente simulado (stub de Supabase y de la función): formulario del organizador (alternar días/zona/cocina), formulario del invitado con restricciones y su prefill, resultados con restaurantes y vista con restaurante elegido, sin errores de consola. NO verificado contra Foursquare real hasta que se cargue el secreto, ni el flujo con sesión real.
- Pendiente: zona justa según dónde está cada persona (hoy se usa el centro de la zona), «otro plan» en el flujo real.
- Cenas verificadas con Foursquare real (2026-12-07): 8 italianos del centro de Madrid, sin precio; algunos sin dirección/web y alguno con dirección dudosa (datos de Foursquare). Categorías traducidas al español con `catEs` (mapa corto, el resto se muestra tal cual); «1 puede/pueden» corregido.

## Otro plan en el flujo real (2026-12-07)

- Crear «Otro plan»: nombre (con atajos Cumpleaños / Comida / Fiesta / Plan de finde), franja (`settings.slot`: Todo el día/Mañana/Tarde/Noche) y los próximos 14 días. Los invitados marcan días y tope opcional; el organizador ve el resultado por fecha y pulsa «Fijar esta fecha» (`settings.chosen = {name, date, slot, cap}`). Todos ven «Fecha fijada», y debajo capitán y gastos (textos adaptados).
- Con esto los tres tipos (escapada, cena, otro plan) están en el flujo real. Verificado con cliente simulado (organizador, invitado, fecha fijada, formulario con atajos) sin errores de consola; sin probar con sesión real.
- Pendiente general: revisar condiciones de Foursquare sobre guardar el restaurante elegido, política de privacidad/RGPD, zona justa por persona, enlace de la landing hacia la app real, app nativa.

## Privacidad y RGPD (2026-12-07) — borrador, pendiente de revisión legal

- `privacidad.html`: política de privacidad (borrador) con responsable, datos, base jurídica, terceros, conservación y derechos. **Campos por completar**: responsable (nombre/NIF/dirección/correo de contacto); **por verificar**: garantías de transferencia de Resend (EE. UU.) y ubicación de Hostinger. Enlazada en el pie de `plan.html`, en el aviso de `acceso.html` y en el aviso al invitado.
- Datos especiales: las restricciones alimentarias (`answers.diet`) pueden revelar salud/creencias → son opcionales, con aviso, consentimiento explícito por marcarlas, y se pueden quitar.
- Supresión: invitado → `erase_member()` (borra respuestas, votos y marcas de pago, anonimiza el nombre «Persona eliminada xxxx» para que los gastos sigan cuadrando, y quita sus cargos de capitán/imprescindible); organizador → «Borrar este plan» (cascada por RLS) y `delete_my_account()` (borra `auth.users`, cascada a planes). `delete_my_account` NO probada con una cuenta real.
- Conservación: migración 20261207190000 programa con `pg_cron` (diario 03:17) el borrado de planes con más de 12 meses y de cuentas sin planes ni actividad en 12 meses. Extensión `pg_cron` — si la migración fallase en CI, revisar permisos en Supabase.
- `supabase-js` 2.120.0 alojado en `vendor/supabase.js` (UMD) en vez de CDN de jsDelivr: evita enviar la IP a un tercero y el riesgo de cadena de suministro. Actualizar a mano al subir de versión. El despliegue copia `vendor/` y `privacidad.html`.
- Pendiente: alojar las tipografías de Google Fonts de `diseno/` y `app/` (envían la IP a Google); revisión por un profesional; exportar datos (portabilidad) hoy solo por correo.

## Landing enlazada con la app real (2026-12-07)

- `diseno/index.html`: los botones «Crear plan / Crear mi plan / Siguiente quedada» y el CTA final llevan a `../plan.html` (sin sesión pide entrar con código; con sesión abre «Nuevo plan»). El formulario falso «Avísame» (no guardaba nada) se eliminó, con su JS. «La app» pasa a llamarse «Recorrido» (el prototipo de 61 pantallas, `app/`). Pie con enlace a Privacidad.
- Verificado cargando la landing: sin errores de consola y todos los enlaces apuntan donde deben.

## Tarragona (2026-12-07)

- Zonas de cena nuevas: `Tarragona/Rambla Nova`, `Tarragona/Part Alta`, `Tarragona/Serrallo` (función `restaurants` y selector de `plan.html`). Coordenadas aproximadas, a comprobar con las direcciones que devuelve Foursquare.
- Aeropuertos: Tarragona no tiene; el buscador la asocia a Reus (REU) y Barcelona (BCN) mediante `ALIAS` (también Salou, Cambrils, Vila-seca). El buscador ya no repite aeropuertos.
- Bug encontrado al añadir Tarragona: el parámetro `categories=13065` (id numérico antiguo) NO filtraba en la API nueva de Foursquare y salían monumentos, plazas, supermercados y librerías. Solución: `fsq_category_ids=4d4b7105d754a06374d81259` (Dining and Drinking; incluye cafés y bares). El id hex de «Restaurant» devolvía 0. Afecta también a Madrid/Barcelona/Valencia/Sevilla (mejora). Zona Serrallo reajustada a (41.109, 1.259), a verificar.
- Tarragona: quedan 2 zonas verificadas con direcciones reales (Rambla Nova, Part Alta). «Serrallo» se retiró: el punto elegido caía en el mar (el restaurante más cercano a 525 m); hace falta una coordenada exacta de quien conozca la ciudad. Resultados ordenados por distancia (`sort=DISTANCE`, radio 1200 m).
