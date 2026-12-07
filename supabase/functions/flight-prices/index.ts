// ¿Quedamos? · precios de vuelos en caché (Travelpayouts / Aviasales Data API)
// El token vive como secreto (TRAVELPAYOUTS_TOKEN) y nunca llega al navegador.
// Solo responde si le llegan un enlace de plan válido: evita que cualquiera use la función como proxy gratuito.

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...CORS, "Content-Type": "application/json" } });

const IATA = /^[A-Z]{3}$/;
const DATE = /^\d{4}-\d{2}(-\d{2})?$/;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ error: "Método no permitido" }, 405);

  let b: Record<string, unknown>;
  try { b = await req.json(); } catch { return json({ error: "Petición no válida" }, 400); }

  // 1) El enlace del plan debe existir.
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

  // 2) Parámetros permitidos (lista blanca).
  const origin = String(b.origin ?? "").toUpperCase();
  const destination = b.destination ? String(b.destination).toUpperCase() : "";
  const dep = String(b.departure_at ?? "");
  const ret = b.return_at ? String(b.return_at) : "";
  if (!IATA.test(origin) || (destination && !IATA.test(destination))) return json({ error: "Aeropuerto no válido" }, 400);
  if (!DATE.test(dep) || (ret && !DATE.test(ret))) return json({ error: "Fecha no válida" }, 400);

  const q = new URLSearchParams({
    origin, departure_at: dep, currency: "eur", market: "es",
    sorting: "price", limit: String(Math.min(Number(b.limit) || 30, 50)), one_way: ret ? "false" : "true",
    unique: destination ? "false" : "true",
  });
  if (destination) q.set("destination", destination);
  if (ret) q.set("return_at", ret);
  if (b.direct === true) q.set("direct", "true");

  const r = await fetch(`https://api.travelpayouts.com/aviasales/v3/prices_for_dates?${q}`, {
    headers: { "X-Access-Token": Deno.env.get("TRAVELPAYOUTS_TOKEN") ?? "", Accept: "application/json" },
  });
  const text = await r.text();
  let data: any;
  try { data = JSON.parse(text); } catch { return json({ error: "Respuesta inesperada del proveedor", status: r.status }, 502); }
  if (!r.ok || data.success === false) return json({ error: "El proveedor no ha respondido bien", status: r.status, detail: data.error ?? null }, 502);

  const offers = (data.data ?? []).map((o: any) => ({
    origin: o.origin, destination: o.destination,
    depart: o.departure_at, back: o.return_at ?? null,
    price: o.price, transfers: o.transfers ?? null, duration: o.duration ?? null,
    airline: o.airline ?? null, link: o.link ?? null,
  }));
  return json({ currency: data.currency ?? "eur", offers });
});
