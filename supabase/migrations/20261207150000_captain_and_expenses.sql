-- Capitán (con relevo que debe aceptar la otra persona) y gastos con reparto.
-- El dinero se mueve fuera de la app: aquí solo se anota y se calcula quién debe a quién.

alter table public.plans
  add column captain_pending_member_id uuid references public.members (id) on delete set null;

-- Capitán actual: el elegido, o el organizador mientras no haya otro.
create function public.current_captain(p_plan_id uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select captain_member_id from public.plans where id = p_plan_id),
    (select id from public.members where plan_id = p_plan_id and is_organizer limit 1)
  );
$$;
revoke all on function public.current_captain(uuid) from public, anon, authenticated;

-- El capitán pide el relevo a otra persona; el cargo NO cambia hasta que acepte.
create function public.request_captain_handover(p_token text, p_member_id uuid, p_secret text, p_to uuid)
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
  if public.current_captain(v_plan) is distinct from p_member_id then
    raise exception 'Solo quien es capitán puede pasar el cargo.' using errcode = 'P0001';
  end if;
  if p_to is null then
    update public.plans set captain_pending_member_id = null where id = v_plan;  -- cancelar la petición
    return;
  end if;
  if p_to = p_member_id or not exists (select 1 from public.members where id = p_to and plan_id = v_plan) then
    raise exception 'Elige a otra persona del plan.' using errcode = 'P0001';
  end if;
  update public.plans set captain_pending_member_id = p_to where id = v_plan;
end;
$$;

-- La persona propuesta acepta o rechaza.
create function public.respond_captain_handover(p_token text, p_member_id uuid, p_secret text, p_accept boolean)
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
  if not exists (select 1 from public.plans where id = v_plan and captain_pending_member_id = p_member_id) then
    raise exception 'No tienes ninguna petición pendiente.' using errcode = 'P0001';
  end if;
  if p_accept then
    update public.plans set captain_member_id = p_member_id, captain_pending_member_id = null where id = v_plan;
  else
    update public.plans set captain_pending_member_id = null where id = v_plan;
  end if;
end;
$$;

-- Gastos: quien paga lo anota; se reparte entre las personas indicadas.
create function public.add_expense(p_token text, p_member_id uuid, p_secret text, p_title text, p_amount_eur numeric, p_split uuid[])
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
  if p_amount_eur is null or p_amount_eur <= 0 or p_amount_eur >= 1000000 then
    raise exception 'Importe no válido.' using errcode = 'P0001';
  end if;
  if coalesce(cardinality(p_split), 0) < 1
     or (select count(*) from public.members where plan_id = v_plan and id = any (p_split)) <> cardinality(p_split) then
    raise exception 'Elige entre quiénes se reparte.' using errcode = 'P0001';
  end if;
  if (select count(*) from public.expenses where plan_id = v_plan) >= 200 then
    raise exception 'Demasiados gastos en este plan.' using errcode = 'P0001';
  end if;
  insert into public.expenses (plan_id, title, amount_cents, paid_by, split_among)
  values (v_plan, btrim(p_title), round(p_amount_eur * 100)::int, p_member_id, p_split)
  returning id into v_id;
  return v_id;
end;
$$;

create function public.remove_expense(p_token text, p_member_id uuid, p_secret text, p_expense_id uuid)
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
  delete from public.expenses where id = p_expense_id and plan_id = v_plan and paid_by = p_member_id;
end;
$$;

-- Marcar una devolución como pagada (puede hacerlo quien paga o quien cobra).
create function public.mark_settlement(p_token text, p_member_id uuid, p_secret text, p_from uuid, p_to uuid, p_paid boolean)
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
  if p_member_id not in (p_from, p_to) or p_from = p_to
     or (select count(*) from public.members where plan_id = v_plan and id in (p_from, p_to)) <> 2 then
    raise exception 'Solo quien paga o quien cobra puede marcarlo.' using errcode = 'P0001';
  end if;
  insert into public.settlements (plan_id, from_member, to_member, paid)
  values (v_plan, p_from, p_to, p_paid)
  on conflict (plan_id, from_member, to_member) do update set paid = excluded.paid;
end;
$$;

revoke all on function public.request_captain_handover(text, uuid, text, uuid) from public;
revoke all on function public.respond_captain_handover(text, uuid, text, boolean) from public;
revoke all on function public.add_expense(text, uuid, text, text, numeric, uuid[]) from public;
revoke all on function public.remove_expense(text, uuid, text, uuid) from public;
revoke all on function public.mark_settlement(text, uuid, text, uuid, uuid, boolean) from public;
grant execute on function public.request_captain_handover(text, uuid, text, uuid) to anon, authenticated;
grant execute on function public.respond_captain_handover(text, uuid, text, boolean) to anon, authenticated;
grant execute on function public.add_expense(text, uuid, text, text, numeric, uuid[]) to anon, authenticated;
grant execute on function public.remove_expense(text, uuid, text, uuid) to anon, authenticated;
grant execute on function public.mark_settlement(text, uuid, text, uuid, uuid, boolean) to anon, authenticated;

-- Vista pública del plan: ahora con capitán efectivo, petición pendiente, gastos y devoluciones.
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
    'captain_member_id', public.current_captain(p.id),
    'captain_pending_member_id', p.captain_pending_member_id,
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
        'id', l.id, 'title', l.title, 'url', l.url, 'total_cents', l.total_cents, 'added_by', l.added_by,
        'votes', (select coalesce(jsonb_agg(v.member_id), '[]'::jsonb) from public.lodging_votes v where v.lodging_id = l.id)
      ) order by l.created_at), '[]'::jsonb)
      from public.lodging l where l.plan_id = p.id
    ),
    'expenses', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'id', e.id, 'title', e.title, 'amount_cents', e.amount_cents, 'paid_by', e.paid_by, 'split_among', e.split_among
      ) order by e.created_at), '[]'::jsonb)
      from public.expenses e where e.plan_id = p.id
    ),
    'settlements', (
      select coalesce(jsonb_agg(jsonb_build_object('from', s.from_member, 'to', s.to_member, 'paid', s.paid)), '[]'::jsonb)
      from public.settlements s where s.plan_id = p.id
    )
  )
  from public.plans p
  where p.link_token = p_token;
$$;
