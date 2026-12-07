// ¿Quedamos? · restaurantes cercanos a una zona (Foursquare Places, en directo, sin guardar nada)
// La clave vive como secreto (FOURSQUARE_API_KEY). Foursquare no da el precio en el plan gratuito: no se devuelve.
// Solo responde con un enlace de plan válido y con zonas/cocinas de una lista cerrada.

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...CORS, "Content-Type": "application/json" } });

const ZONES: Record<string, [number, number]> = {
  "Madrid/Centro": [40.4168, -3.7038], "Madrid/Chamberí": [40.4340, -3.7040],
  "Madrid/Malasaña": [40.4256, -3.7036], "Madrid/Salamanca": [40.4300, -3.6830],
  "Madrid/Lavapiés": [40.4086, -3.7000],
  "Tarragona/Rambla Nova": [41.1170, 1.2475], "Tarragona/Part Alta": [41.1189, 1.2575], "Tarragona/Serrallo": [41.1090, 1.2590],
  "Barcelona": [41.3874, 2.1686], "Valencia": [39.4699, -0.3763], "Sevilla": [37.3891, -5.9845],
};
const CUISINES: Record<string, string> = {
  "": "", "Española": "spanish tapas", "Italiana": "italian", "Japonesa": "japanese", "Mexicana": "mexican",
  "Asiática": "asian", "Americana": "burger", "Mediterránea": "mediterranean", "Vegetariana": "vegetarian", "Pizza": "pizza",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ error: "Método no permitido" }, 405);
  let b: Record<string, unknown>;
  try { b = await req.json(); } catch { return json({ error: "Petición no válida" }, 400); }

  const token = String(b.token ?? "");
  if (!/^[a-f0-9]{32}$/.test(token)) return json({ error: "Enlace no válido" }, 400);
  const chk = await fetch(`${Deno.env.get("SUPABASE_URL")}/rest/v1/rpc/get_plan_public`, {
    method: "POST",
    headers: {
      apikey: Deno.env.get("SUPABASE_ANON_KEY")!,
      Authorization: `Bearer ${Deno.env.get("SUPABASE_ANON_KEY")!}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ p_token: token }),
  });
  if (!chk.ok || (await chk.json()) === null) return json({ error: "Enlace no válido" }, 403);

  const zone = String(b.zone ?? "");
  const cuisine = String(b.cuisine ?? "");
  if (!(zone in ZONES) || !(cuisine in CUISINES)) return json({ error: "Zona o cocina no válida" }, 400);
  const key = Deno.env.get("FOURSQUARE_API_KEY");
  if (!key) return json({ error: "Falta configurar la clave de restaurantes" }, 503);

  const [lat, lon] = ZONES[zone];
  const q = new URLSearchParams({
    ll: `${lat},${lon}`, radius: "1200", fsq_category_ids: "4d4b7105d754a06374d81259", sort: "DISTANCE", limit: "30",
    fields: "fsq_place_id,name,categories,location,website,tel,distance",
  });
  if (CUISINES[cuisine]) q.set("query", CUISINES[cuisine]);
  const r = await fetch(`https://places-api.foursquare.com/places/search?${q}`, {
    headers: { Authorization: `Bearer ${key}`, Accept: "application/json", "X-Places-Api-Version": "2025-06-17" },
  });
  if (!r.ok) return json({ error: "El proveedor no ha respondido bien", status: r.status }, 502);
  const data = await r.json();
  const places = (data.results ?? []).filter((p: any) => p.name).map((p: any) => ({
    id: p.fsq_place_id,
    name: p.name,
    cats: (p.categories ?? []).map((c: any) => c.short_name || c.name).slice(0, 2),
    address: p.location?.address ?? "",
    website: p.website ?? "",
    tel: p.tel ?? "",
    distance: p.distance ?? null,
  }));
  return json({ zone, cuisine, places });
});
