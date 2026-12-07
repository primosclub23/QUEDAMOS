-- Este proyecto no da permisos automáticos sobre tablas nuevas: hay que concederlos.
-- El organizador (authenticated) accede a sus filas; la seguridad real la ponen las políticas RLS.
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.plans, public.members, public.responses, public.expenses, public.settlements to authenticated;
