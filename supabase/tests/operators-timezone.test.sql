-- ATDE-33-T03: al editar su empresa, el owner no guarda una zona horaria inexistente.
begin;
create extension if not exists pgtap with schema extensions;
select plan(3);

insert into auth.users (id, phone) values ('00000000-0000-0000-0000-0000000033a1', '50633000001');
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000033aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role) values
  ('00000000-0000-0000-0000-0000000033a1', '00000000-0000-0000-0000-00000033aaaa', 'owner');

set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000033a1","role":"authenticated"}';
select throws_ok($$update public.operators set timezone = 'Mars/Base'$$, '22023', null,
  'owner no guarda una zona horaria inexistente');
select lives_ok($$update public.operators set timezone = 'America/Panama'$$, 'owner guarda una zona válida');
reset role;
select is((select timezone from public.operators where id = '00000000-0000-0000-0000-00000033aaaa'),
  'America/Panama', 'la zona válida queda guardada');

select * from finish();
rollback;
