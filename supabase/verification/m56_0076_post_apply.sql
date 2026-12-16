-- VERIFICAÇÃO PÓS-APLICAÇÃO 0076 · M56-G1 · Espelho NDP: compras e fiscal
-- Somente leitura. Cada linha deve sair com ok = true.

with esperadas(nome) as (
  values ('tenant_company'), ('sefaz_config'), ('ncm_referencia'), ('suppliers'), ('purchase_orders'),
         ('purchase_order_items'), ('purchase_receipts'), ('purchase_receipt_items'), ('compra_envios'),
         ('compra_importacao'), ('compra_transporte'), ('compra_transporte_eventos'), ('nfe_recebidas'),
         ('notas_entrada'), ('nfe_emissoes'), ('supplier_item_map'), ('item_supplier_data')
)
select 'tabela ' || e.nome || ' existe com RLS' as checagem,
       coalesce(c.relrowsecurity, false) as ok
  from esperadas e
  left join pg_class c
    on c.relname = e.nome
   and c.relnamespace = 'public'::regnamespace
   and c.relkind = 'r'

union all
select '16 tabelas com tenant_id: FK para tenants com on delete restrict (ncm e global)',
       count(*) = 16
  from pg_constraint k
  join pg_class c on c.oid = k.conrelid
 where c.relnamespace = 'public'::regnamespace
   and c.relname in ('tenant_company', 'sefaz_config', 'ncm_referencia', 'suppliers', 'purchase_orders',
                    'purchase_order_items', 'purchase_receipts', 'purchase_receipt_items', 'compra_envios',
                    'compra_importacao', 'compra_transporte', 'compra_transporte_eventos', 'nfe_recebidas',
                    'notas_entrada', 'nfe_emissoes', 'supplier_item_map', 'item_supplier_data')
   and k.contype = 'f'
   and k.confrelid = 'public.tenants'::regclass
   and k.confdeltype = 'r'

union all
select 'ncm_referencia global, sem tenant_id',
       not exists (select 1 from information_schema.columns
                    where table_schema = 'public' and table_name = 'ncm_referencia' and column_name = 'tenant_id')

union all
select '19 FKs compostas (pai da mesma empresa)',
       count(*) = 19
  from pg_constraint k
 where k.contype = 'f'
   and k.connamespace = 'public'::regnamespace
   and k.conname like '%mesma_empresa_fkey'
   and k.conrelid::regclass::text in ('purchase_orders', 'purchase_order_items', 'purchase_receipts',
                                      'purchase_receipt_items', 'compra_envios', 'compra_importacao',
                                      'compra_transporte', 'compra_transporte_eventos', 'nfe_recebidas',
                                      'notas_entrada', 'nfe_emissoes', 'supplier_item_map', 'item_supplier_data')
   and array_length(k.conkey, 1) = 2

union all
select 'nfe_emissoes aponta para varejo_orders (0075)',
       exists (select 1 from pg_constraint
                where conname = 'nfe_emissoes_venda_mesma_empresa_fkey'
                  and confrelid = 'public.varejo_orders'::regclass)

union all
select '5 uniques (tenant_id, id) para as FKs compostas',
       count(*) = 5
  from pg_constraint
 where contype = 'u'
   and connamespace = 'public'::regnamespace
   and conname in ('suppliers_tenant_id_id_key', 'purchase_orders_tenant_id_id_key',
                   'purchase_order_items_tenant_id_id_key', 'purchase_receipts_tenant_id_id_key',
                   'nfe_recebidas_tenant_id_id_key')

union all
select 'codigo e idempotencia de compra e recebimento unicos por empresa',
       count(*) = 4
  from pg_constraint
 where contype = 'u'
   and connamespace = 'public'::regnamespace
   and conname in ('purchase_orders_tenant_id_code_key', 'purchase_orders_tenant_id_idempotency_key_key',
                   'purchase_receipts_tenant_id_code_key', 'purchase_receipts_tenant_id_idempotency_key_key')

union all
select '15 policies de gestao, todas com varejo_tem_papel e nenhuma com profiles',
       count(*) = 15
   and count(*) filter (where qual ilike '%varejo_tem_papel%') = 15
   and count(*) filter (where qual ilike '%profiles%' and qual not ilike '%varejo_tem_papel%') = 0
  from pg_policies
 where schemaname = 'public'
   and tablename in ('tenant_company', 'sefaz_config', 'ncm_referencia', 'suppliers', 'purchase_orders',
                    'purchase_order_items', 'purchase_receipts', 'purchase_receipt_items', 'compra_envios',
                    'compra_importacao', 'compra_transporte', 'compra_transporte_eventos', 'nfe_recebidas',
                    'notas_entrada', 'nfe_emissoes', 'supplier_item_map', 'item_supplier_data')
   and cmd = 'SELECT'

union all
select 'sefaz_config e ncm_referencia sem policy (so service_role)',
       not exists (select 1 from pg_policies
                    where schemaname = 'public' and tablename in ('sefaz_config', 'ncm_referencia'))

union all
select 'item_supplier_data sem leitura publica (4.5)',
       not exists (select 1 from pg_policies
                    where schemaname = 'public' and tablename = 'item_supplier_data'
                      and (roles @> array['anon']::name[] or roles @> array['public']::name[]))

union all
select 'anon sem leitura em nada da 0076',
       not bool_or(has_table_privilege('anon', ('public.' || t)::regclass, 'SELECT'))
  from unnest(array['tenant_company', 'sefaz_config', 'ncm_referencia', 'suppliers', 'purchase_orders',
                    'purchase_order_items', 'purchase_receipts', 'purchase_receipt_items', 'compra_envios',
                    'compra_importacao', 'compra_transporte', 'compra_transporte_eventos', 'nfe_recebidas',
                    'notas_entrada', 'nfe_emissoes', 'supplier_item_map', 'item_supplier_data']) t

union all
select 'authenticated so le; nada em sefaz_config e ncm_referencia',
       not bool_or(has_table_privilege('authenticated', ('public.' || t)::regclass, 'INSERT, UPDATE, DELETE, TRUNCATE'))
   and not has_table_privilege('authenticated', 'public.sefaz_config', 'SELECT')
   and not has_table_privilege('authenticated', 'public.ncm_referencia', 'SELECT')
  from unnest(array['tenant_company', 'sefaz_config', 'ncm_referencia', 'suppliers', 'purchase_orders',
                    'purchase_order_items', 'purchase_receipts', 'purchase_receipt_items', 'compra_envios',
                    'compra_importacao', 'compra_transporte', 'compra_transporte_eventos', 'nfe_recebidas',
                    'notas_entrada', 'nfe_emissoes', 'supplier_item_map', 'item_supplier_data']) t

union all
select '6 funcoes da 0076 com search_path vazio',
       count(*) = 6
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('dun14_dv_valido', 'compra_proximo_codigo', 'compra_proxima_entrada_direta',
                     'post_purchase_receipt_accounting', 'trg_post_receipt', 'purchase_receive')
   and p.proconfig @> array['search_path=""']

union all
select 'nenhuma funcao da 0076 executavel por anon ou authenticated',
       not bool_or(has_function_privilege('anon', p.oid, 'EXECUTE')
                or has_function_privilege('authenticated', p.oid, 'EXECUTE'))
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('dun14_dv_valido', 'compra_proximo_codigo', 'compra_proxima_entrada_direta',
                     'post_purchase_receipt_accounting', 'trg_post_receipt', 'purchase_receive')

union all
select '3 RPCs da 0076 recebem p_tenant como 1o parametro',
       count(*) = 3
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('compra_proximo_codigo', 'compra_proxima_entrada_direta', 'purchase_receive')
   and p.proargnames[1] = 'p_tenant'

union all
select 'nenhuma funcao da 0076 com a empresa fixa 0001 ou dado da NDP',
       not exists (
         select 1 from pg_proc p
          where p.pronamespace = 'public'::regnamespace
            and p.proname in ('dun14_dv_valido', 'compra_proximo_codigo', 'compra_proxima_entrada_direta',
                     'post_purchase_receipt_accounting', 'trg_post_receipt', 'purchase_receive')
            and (p.prosrc like '%00000000-0000-0000-0000-000000000001%' or p.prosrc ilike '%nuvemdepapel%'))

union all
select 'gatilho de lancamento do recebimento adiado',
       exists (select 1 from pg_trigger g
                where g.tgrelid = 'public.purchase_receipts'::regclass
                  and g.tgname = 'trg_post_receipt_accounting'
                  and g.tgdeferrable and g.tginitdeferred)

union all
select 'ncm_referencia com as 22 linhas da NDP 0046',
       (select count(*) from public.ncm_referencia) = 22

union all
select 'tabelas por empresa vazias apos aplicar (sem carga de dados)',
       not exists (select 1 from public.suppliers)
   and not exists (select 1 from public.purchase_orders)
   and not exists (select 1 from public.tenant_company)
   and not exists (select 1 from public.sefaz_config)
   and not exists (select 1 from public.nfe_emissoes);
