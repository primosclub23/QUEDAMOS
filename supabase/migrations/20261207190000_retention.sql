-- Conservación limitada: cada día se borran los planes con más de 12 meses
-- y las cuentas de organizador sin planes y sin entrar en 12 meses.
create extension if not exists pg_cron with schema pg_catalog;

select cron.schedule(
  'quedamos-retencion',
  '17 3 * * *',
  $$
    delete from public.plans where created_at < now() - interval '12 months';
    delete from auth.users u
     where coalesce(u.last_sign_in_at, u.created_at) < now() - interval '12 months'
       and not exists (select 1 from public.plans p where p.owner_id = u.id);
  $$
);
