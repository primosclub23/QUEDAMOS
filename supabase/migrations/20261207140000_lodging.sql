-- Alojamiento: opciones que propone el grupo (sin precio de fuente externa) y votos.

create table public.lodging (
  id uuid primary key default gen_random_uuid(),
  plan_id uuid not null references public.plans (id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 1 and 80),
  url text check (url is null or (url ~* '^https?://' and char_length(url) <= 500)),
  total_cents integer not null check (total_cents > 0 and total_cents < 100000000),
  added_by uuid not null references public.members (id) on delete cascade,
  created_at timestamptz not null default now()
);
create index lodging_plan_idx on public.lodging (plan_id);

create table public.lodging_votes (
  lodging_id uuid not null references public.lodging (id) on delete cascade,
  member_id uuid not null references public.members (id) on delete cascade,
  primary key (lodging_id, member_id)
);

alter table public.lodging enable row level security;
alter table public.lodging_votes enable row level security;
revoke all on public.lodging, public.lodging_votes from anon;
grant select, insert, update, delete on public.lodging, public.lodging_votes to authenticated;

create policy lodging_owner_all on public.lodging
  for all to authenticated
  using (public.is_plan_owner(plan_id))
  with check (public.is_plan_owner(plan_id));

create policy lodging_votes_owner_all on public.lodging_votes
  for all to authenticated
  using (exists (select 1 from public.lodging l where l.id = lodging_id and public.is_plan_owner(l.plan_id)))
  with check (exists (select 1 from public.lodging l where l.id = lodging_id and public.is_plan_owner(l.plan_id)));

-- Comprueba quién es (secreto de invitado o sesión del organizador) y devuelve el plan.
-- Solo la usan otras funciones: nadie más puede ejecutarla.
create function public.auth_member(p_token text, p_member_id uuid, p_secret text)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select p.id
    from public.plans p
    join public.members m on m.plan_id = p.id
   where p.link_token = p_token
     and m.id = p_member_id
     and (
       m.claim_hash = encode(sha256(convert_to(coalesce(p_secret, ''), 'utf8')), 'hex')
       or (m.user_id is not null and m.user_id = (select auth.uid()))
     );
$$;
revoke all on function public.auth_member(text, uuid, text) from public, anon, authenticated;

create function public.add_lodging(p_token text, p_member_id uuid, p_secret text, p_title text, p_url text, p_total_eur numeric)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_plan uuid := public.auth_member(p_token, p_member_id, p_secret);
  v_id uuid;
begin
  if v_plan is null then
    raise exception 'No podemos comprobar quién eres. Vuelve a elegir tu nombre.' using errcode = 'P0001';
  end if;
  if (select count(*) from public.lodging where plan_id = v_plan) >= 15 then
    raise exception 'Ya hay 15 alojamientos propuestos.' using errcode = 'P0001';
  end if;
  if p_total_eur is null or p_total_eur <= 0 or p_total_eur >= 1000000 then
    raise exception 'Precio no válido.' using errcode = 'P0001';
  end if;
  insert into public.lodging (plan_id, title, url, total_cents, added_by)
  values (v_plan, btrim(p_title), nullif(btrim(coalesce(p_url, '')), ''), round(p_total_eur * 100)::int, p_member_id)
  returning id into v_id;
  return v_id;
end;
$$;

create function public.vote_lodging(p_token text, p_member_id uuid, p_secret text, p_lodging_id uuid, p_on boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_plan uuid := public.auth_member(p_token, p_member_id, p_secret);
begin
  if v_plan is null then
    raise exception 'No podemos comprobar quién eres. Vuelve a elegir tu nombre.' using errcode = 'P0001';
  end if;
  if not exists (select 1 from public.lodging where id = p_lodging_id and plan_id = v_plan) then
    raise exception 'Ese alojamiento no existe.' using errcode = 'P0001';
  end if;
  if p_on then
    insert into public.lodging_votes (lodging_id, member_id) values (p_lodging_id, p_member_id) on conflict do nothing;
  else
    delete from public.lodging_votes where lodging_id = p_lodging_id and member_id = p_member_id;
  end if;
end;
$$;

create function public.remove_lodging(p_token text, p_member_id uuid, p_secret text, p_lodging_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_plan uuid := public.auth_member(p_token, p_member_id, p_secret);
begin
  if v_plan is null then
    raise exception 'No podemos comprobar quién eres. Vuelve a elegir tu nombre.' using errcode = 'P0001';
  end if;
  delete from public.lodging where id = p_lodging_id and plan_id = v_plan and added_by = p_member_id;
end;
$$;

revoke all on function public.add_lodging(text, uuid, text, text, text, numeric) from public;
revoke all on function public.vote_lodging(text, uuid, text, uuid, boolean) from public;
revoke all on function public.remove_lodging(text, uuid, text, uuid) from public;
grant execute on function public.add_lodging(text, uuid, text, text, text, numeric) to anon, authenticated;
grant execute on function public.vote_lodging(text, uuid, text, uuid, boolean) to anon, authenticated;
grant execute on function public.remove_lodging(text, uuid, text, uuid) to anon, authenticated;

-- La vista pública del plan incluye ahora los alojamientos con sus votos.
create or replace function public.get_plan_public(p_token text)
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
    ),
    'lodging', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'id', l.id,
        'title', l.title,
        'url', l.url,
        'total_cents', l.total_cents,
        'added_by', l.added_by,
        'votes', (select coalesce(jsonb_agg(v.member_id), '[]'::jsonb) from public.lodging_votes v where v.lodging_id = l.id)
      ) order by l.created_at), '[]'::jsonb)
      from public.lodging l where l.plan_id = p.id
    )
  )
  from public.plans p
  where p.link_token = p_token;
$$;
