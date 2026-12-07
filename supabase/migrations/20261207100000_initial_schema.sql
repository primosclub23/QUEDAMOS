-- ¿Quedamos? · esquema inicial
-- Organizadores: cuenta de Supabase Auth. Invitados: SIN cuenta; entran con el
-- enlace (link_token), tocan su nombre y reciben un secreto que guarda su navegador.
-- Los invitados nunca leen tablas directamente: solo llaman a funciones (RPC).

-- ───────── Tablas ─────────

create table public.plans (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  kind text not null check (kind in ('escapada', 'cena', 'otro')),
  name text not null check (char_length(name) between 1 and 80),
  link_token text not null unique default replace(gen_random_uuid()::text, '-', ''),
  status text not null default 'collecting'
    check (status in ('collecting', 'proposed', 'confirming', 'closed', 'cancelled')),
  settings jsonb not null default '{}'::jsonb
    check (jsonb_typeof(settings) = 'object' and pg_column_size(settings) < 20000),
  key_member_id uuid,       -- persona imprescindible (sin su sí no se reserva nada)
  captain_member_id uuid,   -- quien reserva y adelanta el dinero
  respond_by timestamptz,
  created_at timestamptz not null default now()
);

create table public.members (
  id uuid primary key default gen_random_uuid(),
  plan_id uuid not null references public.plans (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 40),
  user_id uuid references auth.users (id) on delete set null,
  is_organizer boolean not null default false,
  claim_hash text,          -- sha256 del secreto del invitado; null = nombre libre
  claimed_at timestamptz,
  created_at timestamptz not null default now()
);
create unique index members_plan_name_key on public.members (plan_id, lower(btrim(name)));
create index members_plan_idx on public.members (plan_id);

alter table public.plans
  add constraint plans_key_member_fk foreign key (key_member_id) references public.members (id) on delete set null,
  add constraint plans_captain_member_fk foreign key (captain_member_id) references public.members (id) on delete set null;

create table public.responses (
  member_id uuid primary key references public.members (id) on delete cascade,
  plan_id uuid not null references public.plans (id) on delete cascade,
  answers jsonb not null default '{}'::jsonb
    check (jsonb_typeof(answers) = 'object' and pg_column_size(answers) < 20000),
  submitted_at timestamptz not null default now()
);
create index responses_plan_idx on public.responses (plan_id);

create table public.expenses (
  id uuid primary key default gen_random_uuid(),
  plan_id uuid not null references public.plans (id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 1 and 80),
  amount_cents integer not null check (amount_cents > 0 and amount_cents < 100000000),
  paid_by uuid not null references public.members (id) on delete cascade,
  split_among uuid[] not null check (cardinality(split_among) between 1 and 20),
  created_at timestamptz not null default now()
);
create index expenses_plan_idx on public.expenses (plan_id);

create table public.settlements (
  plan_id uuid not null references public.plans (id) on delete cascade,
  from_member uuid not null references public.members (id) on delete cascade,
  to_member uuid not null references public.members (id) on delete cascade,
  paid boolean not null default false,
  primary key (plan_id, from_member, to_member)
);

-- ───────── Seguridad por filas ─────────

alter table public.plans enable row level security;
alter table public.members enable row level security;
alter table public.responses enable row level security;
alter table public.expenses enable row level security;
alter table public.settlements enable row level security;

-- Los invitados (rol anon) no tocan ninguna tabla: solo funciones.
revoke all on public.plans, public.members, public.responses, public.expenses, public.settlements from anon;

create function public.is_plan_owner(p_plan_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.plans p where p.id = p_plan_id and p.owner_id = (select auth.uid()));
$$;
revoke all on function public.is_plan_owner(uuid) from public, anon;
grant execute on function public.is_plan_owner(uuid) to authenticated;

create policy plans_owner_all on public.plans
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy members_owner_all on public.members
  for all to authenticated
  using (public.is_plan_owner(plan_id))
  with check (public.is_plan_owner(plan_id));

create policy responses_owner_all on public.responses
  for all to authenticated
  using (public.is_plan_owner(plan_id))
  with check (public.is_plan_owner(plan_id));

create policy expenses_owner_all on public.expenses
  for all to authenticated
  using (public.is_plan_owner(plan_id))
  with check (public.is_plan_owner(plan_id));

create policy settlements_owner_all on public.settlements
  for all to authenticated
  using (public.is_plan_owner(plan_id))
  with check (public.is_plan_owner(plan_id));

-- ───────── Funciones: organizador (con cuenta) ─────────

-- Crea el plan, al organizador y a los amigos elegidos en una sola operación.
create function public.create_plan(
  p_kind text,
  p_name text,
  p_settings jsonb,
  p_organizer_name text,
  p_friends text[]
)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_plan public.plans;
  v_friend text;
begin
  if (select auth.uid()) is null then
    raise exception 'Necesitas iniciar sesión para crear un plan.' using errcode = '28000';
  end if;
  if coalesce(cardinality(p_friends), 0) > 19 then
    raise exception 'Máximo 20 personas por plan.' using errcode = 'P0001';
  end if;

  insert into public.plans (kind, name, settings)
  values (p_kind, btrim(p_name), coalesce(p_settings, '{}'::jsonb))
  returning * into v_plan;

  insert into public.members (plan_id, name, user_id, is_organizer, claimed_at)
  values (v_plan.id, btrim(p_organizer_name), (select auth.uid()), true, now());

  foreach v_friend in array coalesce(p_friends, '{}'::text[]) loop
    insert into public.members (plan_id, name) values (v_plan.id, btrim(v_friend));
  end loop;

  return jsonb_build_object('plan_id', v_plan.id, 'link_token', v_plan.link_token);
end;
$$;
revoke all on function public.create_plan(text, text, jsonb, text, text[]) from public, anon;
grant execute on function public.create_plan(text, text, jsonb, text, text[]) to authenticated;

-- ───────── Funciones: invitados (sin cuenta, con enlace) ─────────

-- Lo que ve un invitado al abrir el enlace. Nunca devuelve secretos ni hashes.
create function public.get_plan_public(p_token text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'kind', p.kind,
    'name', p.name,
    'status', p.status,
    'settings', p.settings,
    'respond_by', p.respond_by,
    'key_member_id', p.key_member_id,
    'captain_member_id', p.captain_member_id,
    'members', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'id', m.id,
        'name', m.name,
        'is_organizer', m.is_organizer,
        'claimed', m.claim_hash is not null or m.claimed_at is not null,
        'answered', exists (select 1 from public.responses r where r.member_id = m.id)
      ) order by m.created_at), '[]'::jsonb)
      from public.members m where m.plan_id = p.id
    )
  )
  from public.plans p
  where p.link_token = p_token;
$$;

-- «Soy yo»: reclama un nombre libre de la lista y devuelve el secreto (solo se ve una vez).
create function public.claim_member(p_token text, p_member_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_secret text := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
  v_id uuid;
begin
  update public.members m
     set claim_hash = encode(sha256(convert_to(v_secret, 'utf8')), 'hex'),
         claimed_at = now()
    from public.plans p
   where m.id = p_member_id
     and m.plan_id = p.id
     and p.link_token = p_token
     and m.claim_hash is null
     and m.is_organizer = false
  returning m.id into v_id;

  if v_id is null then
    raise exception 'Ese nombre ya está elegido o no existe.' using errcode = 'P0001';
  end if;
  return v_secret;
end;
$$;

-- «No estoy en la lista»: añade a la persona y devuelve su id y su secreto.
create function public.join_plan(p_token text, p_name text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_plan public.plans;
  v_secret text := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
  v_id uuid;
begin
  select * into v_plan from public.plans where link_token = p_token;
  if not found then
    raise exception 'Este enlace no existe.' using errcode = 'P0001';
  end if;
  if v_plan.status <> 'collecting' then
    raise exception 'Este plan ya no admite respuestas.' using errcode = 'P0001';
  end if;
  if (select count(*) from public.members where plan_id = v_plan.id) >= 20 then
    raise exception 'El plan ya tiene 20 personas.' using errcode = 'P0001';
  end if;

  begin
    insert into public.members (plan_id, name, claim_hash, claimed_at)
    values (v_plan.id, btrim(p_name), encode(sha256(convert_to(v_secret, 'utf8')), 'hex'), now())
    returning id into v_id;
  exception when unique_violation then
    raise exception 'Ya hay alguien con ese nombre en el plan.' using errcode = 'P0001';
  end;

  return jsonb_build_object('member_id', v_id, 'secret', v_secret);
end;
$$;

-- Guarda (o cambia) las respuestas de un invitado mientras el plan está abierto.
create function public.submit_response(p_token text, p_member_id uuid, p_secret text, p_answers jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_plan public.plans;
begin
  select p.* into v_plan
    from public.plans p
    join public.members m on m.plan_id = p.id
   where p.link_token = p_token
     and m.id = p_member_id
     and m.claim_hash = encode(sha256(convert_to(coalesce(p_secret, ''), 'utf8')), 'hex');

  if not found then
    raise exception 'No podemos comprobar quién eres. Vuelve a elegir tu nombre.' using errcode = 'P0001';
  end if;
  if v_plan.status <> 'collecting' then
    raise exception 'El plazo para responder ha terminado.' using errcode = 'P0001';
  end if;
  if p_answers is null or jsonb_typeof(p_answers) <> 'object' or pg_column_size(p_answers) >= 20000 then
    raise exception 'Respuesta no válida.' using errcode = 'P0001';
  end if;

  insert into public.responses (member_id, plan_id, answers)
  values (p_member_id, v_plan.id, p_answers)
  on conflict (member_id) do update set answers = excluded.answers, submitted_at = now();
end;
$$;

revoke all on function public.get_plan_public(text) from public;
revoke all on function public.claim_member(text, uuid) from public;
revoke all on function public.join_plan(text, text) from public;
revoke all on function public.submit_response(text, uuid, text, jsonb) from public;
grant execute on function public.get_plan_public(text) to anon, authenticated;
grant execute on function public.claim_member(text, uuid) to anon, authenticated;
grant execute on function public.join_plan(text, text) to anon, authenticated;
grant execute on function public.submit_response(text, uuid, text, jsonb) to anon, authenticated;
