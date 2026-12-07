-- Persona imprescindible (despedida, cumple…): sin su sí no se reserva nada.
-- Estados: pending (sin respuesta), confirmed (puede), declined (no puede).

alter table public.plans
  add column key_status text not null default 'pending' check (key_status in ('pending', 'confirmed', 'declined'));

create function public.respond_key(p_token text, p_member_id uuid, p_secret text, p_ok boolean)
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
  if not exists (select 1 from public.plans where id = v_plan and key_member_id = p_member_id) then
    raise exception 'No eres la persona imprescindible de este plan.' using errcode = 'P0001';
  end if;
  update public.plans set key_status = case when p_ok then 'confirmed' else 'declined' end where id = v_plan;
end;
$$;
revoke all on function public.respond_key(text, uuid, text, boolean) from public;
grant execute on function public.respond_key(text, uuid, text, boolean) to anon, authenticated;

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
    'key_status', p.key_status,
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
      select coalesce(jsonb_agg(jsonb_build_object('from', s.from_member, 'to', s.to_member, 'paid', s.paid, 'amount_cents', s.amount_cents)), '[]'::jsonb)
      from public.settlements s where s.plan_id = p.id
    )
  )
  from public.plans p
  where p.link_token = p_token;
$$;
