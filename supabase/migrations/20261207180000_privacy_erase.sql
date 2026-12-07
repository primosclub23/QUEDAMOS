-- Derecho de supresión.
-- 1) Un invitado borra SUS datos de un plan (se conserva el hueco anónimo para que los gastos sigan cuadrando).
-- 2) Un organizador borra su cuenta y todo lo que creó.

create function public.erase_member(p_token text, p_member_id uuid, p_secret text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_plan uuid := public.auth_member(p_token, p_member_id, p_secret);
begin
  if v_plan is null then
    raise exception 'No podemos comprobar quién eres.' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.members where id = p_member_id and is_organizer) then
    raise exception 'El organizador borra su cuenta o el plan entero.' using errcode = 'P0001';
  end if;
  delete from public.responses where member_id = p_member_id;
  delete from public.lodging_votes where member_id = p_member_id;
  delete from public.settlements where plan_id = v_plan and p_member_id in (from_member, to_member);
  update public.plans set
    key_member_id = case when key_member_id = p_member_id then null else key_member_id end,
    captain_member_id = case when captain_member_id = p_member_id then null else captain_member_id end,
    captain_pending_member_id = case when captain_pending_member_id = p_member_id then null else captain_pending_member_id end
  where id = v_plan;
  update public.members set
    name = 'Persona eliminada ' || left(id::text, 4),
    claim_hash = null, claimed_at = null, user_id = null
  where id = p_member_id;
end;
$$;
revoke all on function public.erase_member(text, uuid, text) from public;
grant execute on function public.erase_member(text, uuid, text) to anon, authenticated;

-- Borra la cuenta de quien llama: sus planes (con todo lo que cuelga) se borran en cascada.
create function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    raise exception 'Necesitas iniciar sesión.' using errcode = '28000';
  end if;
  delete from auth.users where id = (select auth.uid());
end;
$$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
