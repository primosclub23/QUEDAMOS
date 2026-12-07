-- La marca de "pagado" guarda el importe que se marcó: si los gastos cambian y la deuda es otra,
-- deja de valer y hay que volver a marcarla.

alter table public.settlements add column amount_cents integer check (amount_cents is null or amount_cents > 0);

drop function public.mark_settlement(text, uuid, text, uuid, uuid, boolean);

create function public.mark_settlement(p_token text, p_member_id uuid, p_secret text, p_from uuid, p_to uuid, p_paid boolean, p_cents integer)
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
  if p_cents is null or p_cents <= 0 then
    raise exception 'Importe no válido.' using errcode = 'P0001';
  end if;
  insert into public.settlements (plan_id, from_member, to_member, paid, amount_cents)
  values (v_plan, p_from, p_to, p_paid, p_cents)
  on conflict (plan_id, from_member, to_member) do update set paid = excluded.paid, amount_cents = excluded.amount_cents;
end;
$$;
revoke all on function public.mark_settlement(text, uuid, text, uuid, uuid, boolean, integer) from public;
grant execute on function public.mark_settlement(text, uuid, text, uuid, uuid, boolean, integer) to anon, authenticated;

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
      select coalesce(jsonb_agg(jsonb_build_object('from', s.from_member, 'to', s.to_member, 'paid', s.paid, 'amount_cents', s.amount_cents)), '[]'::jsonb)
      from public.settlements s where s.plan_id = p.id
    )
  )
  from public.plans p
  where p.link_token = p_token;
$$;
