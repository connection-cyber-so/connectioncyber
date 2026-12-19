-- VERIFICAÇÃO PÓS-APLICAÇÃO 0079 · M56 · SYNC-NDP-01
-- Somente leitura. Cada linha deve sair com ok = true.

select 'funções da 0079 existem, security definer e search_path vazio' as checagem,
       (select count(*) from pg_proc p
         where p.oid in (to_regprocedure('public.estoque_local_aplicar_movimento()'),
                         to_regprocedure('public.estoque_local_para_ledger()'))
           and p.prosecdef and p.proconfig @> array['search_path=""']) = 2 as ok

union all
select 'anon e authenticated não executam as funções novas',
       not has_function_privilege('anon', 'public.estoque_local_aplicar_movimento()', 'execute')
       and not has_function_privilege('authenticated', 'public.estoque_local_aplicar_movimento()', 'execute')
       and not has_function_privilege('anon', 'public.estoque_local_para_ledger()', 'execute')
       and not has_function_privilege('authenticated', 'public.estoque_local_para_ledger()', 'execute')

union all
select 'gatilhos ligados (stock_movements e item_stock_by_location)',
       (select count(*) from pg_trigger
         where tgname in ('trg_stock_movements_espelho_local', 'trg_item_stock_by_location_ledger')
           and not tgisinternal and tgenabled = 'O') = 2

union all
select 'ordem Loja=1, Depósito=2, CD=3 em todas as empresas',
       not exists (select 1 from public.stock_locations
                    where (code = 'loja' and priority <> 1)
                       or (code = 'deposito' and priority <> 2)
                       or (code = 'cd' and priority <> 3))

union all
select 'varejo_preparar_empresa cria a Loja com prioridade 1',
       pg_get_functiondef('public.varejo_preparar_empresa(uuid)'::regprocedure) like '%''loja'', ''Loja'', ''loja'', 1)%'

union all
select 'view item_stock_cd_public com security_invoker',
       (select coalesce(c.reloptions, '{}') @> array['security_invoker=true']
          from pg_class c where c.oid = 'public.item_stock_cd_public'::regclass)

union all
select 'view lê item_stock_public, tem tenant_id e não tem a empresa fixa',
       pg_get_viewdef('public.item_stock_cd_public'::regclass) like '%item_stock_public%'
       and pg_get_viewdef('public.item_stock_cd_public'::regclass) not like '%00000000-0000-0000-0000-000000000001%'
       and exists (select 1 from information_schema.columns
                    where table_schema = 'public' and table_name = 'item_stock_cd_public' and column_name = 'tenant_id')

union all
select 'anon e authenticated só leem a view',
       has_table_privilege('anon', 'public.item_stock_cd_public', 'select')
       and has_table_privilege('authenticated', 'public.item_stock_cd_public', 'select')
       and not has_table_privilege('anon', 'public.item_stock_cd_public', 'insert')

union all
select 'ledger = soma dos locais em todo item com saldo por local',
       not exists (
         select 1
           from (select s.item_id, sum(s.stock_on_hand) as total
                   from public.item_stock_by_location s group by s.item_id) so
           left join public.item_stock i on i.item_id = so.item_id
          where so.total <> coalesce(i.stock_on_hand, 0));
