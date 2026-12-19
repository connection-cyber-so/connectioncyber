-- ConnectionCyber — M56 SYNC-NDP-01 — testes adversariais da 0079
-- Executar em banco local descartável, depois de aplicar 0072 a 0079:
--   supabase test db supabase/tests/0079_m56_sync_ndp_estoque_baixa.adversarial.test.sql
-- Confere que as funções novas (security definer) não abrem porta para anon/authenticated:
-- ninguém de fora chama as funções nem grava saldo por local; a view não expõe local nem custo.

begin;

set local role postgres;

create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions, pgtap;

select plan(9);

select ok(not has_function_privilege('anon', 'public.estoque_local_aplicar_movimento()', 'execute'),
  'anon não executa estoque_local_aplicar_movimento');
select ok(not has_function_privilege('authenticated', 'public.estoque_local_aplicar_movimento()', 'execute'),
  'authenticated não executa estoque_local_aplicar_movimento');
select ok(not has_function_privilege('anon', 'public.estoque_local_para_ledger()', 'execute'),
  'anon não executa estoque_local_para_ledger');
select ok(not has_function_privilege('authenticated', 'public.estoque_local_para_ledger()', 'execute'),
  'authenticated não executa estoque_local_para_ledger');
select ok(not has_function_privilege('authenticated', 'public.register_stock_movement(uuid, text, integer, text, uuid, text, uuid)', 'execute'),
  'authenticated continua sem register_stock_movement (o gatilho não abre esse caminho)');
select ok(not has_table_privilege('authenticated', 'public.item_stock_by_location', 'insert')
          and not has_table_privilege('authenticated', 'public.item_stock_by_location', 'update')
          and not has_table_privilege('authenticated', 'public.item_stock_by_location', 'delete'),
  'authenticated não grava saldo por local (escrita só service_role)');
select ok(not has_table_privilege('anon', 'public.item_stock_cd_public', 'insert')
          and not has_table_privilege('anon', 'public.item_stock_cd_public', 'update'),
  'anon só lê a view');
select is(
  (select string_agg(column_name::text, ',' order by ordinal_position)
     from information_schema.columns where table_schema = 'public' and table_name = 'item_stock_cd_public'),
  'tenant_id,item_id,stock_on_hand',
  'a view só expõe empresa, item e saldo (sem local, custo ou reserva)');
select is(
  (select count(*)::int from pg_proc p
    where p.proname in ('estoque_local_aplicar_movimento', 'estoque_local_para_ledger')
      and p.prosecdef and p.proconfig @> array['search_path=""']
      and pg_get_functiondef(p.oid) not like '%00000000-0000-0000-0000-000000000001%'),
  2, 'as 2 funções são security definer, search_path vazio e sem a empresa fixa da NDP');

select * from finish();

rollback;
