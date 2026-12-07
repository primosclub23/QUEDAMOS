-- 1) El organizador (con sesión) puede responder en su propio plan sin secreto.
-- 2) Cada persona puede recuperar SUS respuestas para rellenar el formulario.

create or replace function public.submit_response(p_token text, p_member_id uuid, p_secret text, p_answers jsonb)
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
     and (
       m.claim_hash = encode(sha256(convert_to(coalesce(p_secret, ''), 'utf8')), 'hex')
       or (m.user_id is not null and m.user_id = (select auth.uid()))
     );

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

create function public.get_my_response(p_token text, p_member_id uuid, p_secret text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select r.answers
    from public.responses r
    join public.members m on m.id = r.member_id
    join public.plans p on p.id = m.plan_id
   where p.link_token = p_token
     and m.id = p_member_id
     and (
       m.claim_hash = encode(sha256(convert_to(coalesce(p_secret, ''), 'utf8')), 'hex')
       or (m.user_id is not null and m.user_id = (select auth.uid()))
     );
$$;
revoke all on function public.get_my_response(text, uuid, text) from public;
grant execute on function public.get_my_response(text, uuid, text) to anon, authenticated;
