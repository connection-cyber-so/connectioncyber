-- VERIFICAÇÃO PÓS-APLICAÇÃO 0075 · M56-G1 · Espelho NDP: pedidos, PDV, vendas e checkout
-- Somente leitura. Cada linha deve sair com ok = true.

with esperadas(nome) as (
  values ('varejo_orders'), ('varejo_order_items'), ('quote_requests'), ('quote_request_items'),
         ('corporate_alerts'), ('webhook_events')
)
select 'tabela ' || e.nome || ' existe com RLS' as checagem,
       coalesce(c.relrowsecurity, false) as ok
  from esperadas e
  left join pg_class c
    on c.relname = e.nome
   and c.relnamespace = 'public'::regnamespace
   and c.relkind = 'r'

union all
select '6 tabelas com tenant_id: FK para tenants com on delete restrict',
       count(*) = 6
  from pg_constraint k
  join pg_class c on c.oid = k.conrelid
 where c.relnamespace = 'public'::regnamespace
   and c.relname in ('varejo_orders', 'varejo_order_items', 'quote_requests', 'quote_request_items',
                     'corporate_alerts', 'webhook_events')
   and k.contype = 'f'
   and k.confrelid = 'public.tenants'::regclass
   and k.confdeltype = 'r'

union all
select '12 FKs compostas (pai da mesma empresa)',
       count(*) = 12
  from pg_constraint k
 where k.contype = 'f'
   and k.connamespace = 'public'::regnamespace
   and k.conname in ('varejo_orders_cliente_mesma_empresa_fkey', 'varejo_orders_caixa_mesma_empresa_fkey',
                     'varejo_orders_vendedor_mesma_empresa_fkey', 'varejo_orders_conta_corp_mesma_empresa_fkey',
                     'varejo_order_items_pedido_mesma_empresa_fkey', 'varejo_order_items_item_mesma_empresa_fkey',
                     'caixa_movements_pedido_mesma_empresa_fkey', 'quote_requests_cliente_mesma_empresa_fkey',
                     'quote_request_items_orcamento_mesma_empresa_fkey', 'quote_request_items_item_mesma_empresa_fkey',
                     'corporate_alerts_pedido_mesma_empresa_fkey', 'corporate_alerts_conta_mesma_empresa_fkey')
   and array_length(k.conkey, 1) = 2

union all
select '5 uniques (tenant_id, id) para as FKs compostas',
       count(*) = 5
  from pg_constraint
 where contype = 'u'
   and connamespace = 'public'::regnamespace
   and conname in ('customers_tenant_id_id_key', 'sellers_tenant_id_id_key',
                   'corporate_accounts_tenant_id_id_key', 'varejo_orders_tenant_id_id_key',
                   'quote_requests_tenant_id_id_key')

union all
select 'numeros de pedido, venda e idempotencia unicos por empresa',
       count(*) = 3
  from pg_indexes
 where schemaname = 'public'
   and indexname in ('varejo_orders_pedido_numero_key', 'varejo_orders_venda_numero_key',
                     'varejo_orders_tenant_idempotency')
   and indexdef ilike '%unique%'
   and indexdef ilike '%tenant_id%'

union all
select 'webhook_events: unicidade inclui a empresa',
       exists (select 1 from pg_constraint
                where conname = 'webhook_events_tenant_provider_external_event_key' and contype = 'u'
                  and array_length(conkey, 1) = 4)

union all
select 'v_comissao roda com quem consulta (security_invoker)',
       coalesce((select 'security_invoker=true' = any (c.reloptions)
                   from pg_class c
                  where c.relname = 'v_comissao' and c.relnamespace = 'public'::regnamespace
                    and c.relkind = 'v'), false)

union all
select '5 policies de leitura (comprador 2, equipe 2, gestao 1)',
       count(*) = 5
  from pg_policies
 where schemaname = 'public'
   and tablename in ('varejo_orders', 'varejo_order_items', 'corporate_alerts')
   and cmd = 'SELECT'

union all
select 'quote_* e webhook_events sem policy (so service_role)',
       not exists (select 1 from pg_policies
                    where schemaname = 'public'
                      and tablename in ('quote_requests', 'quote_request_items', 'webhook_events'))

union all
select '3 policies de equipe usam varejo_tem_papel e nenhuma usa profiles',
       count(*) filter (where qual ilike '%varejo_tem_papel%') = 3
   and count(*) filter (where qual ilike '%profiles%' and qual not ilike '%varejo_tem_papel%') = 0
  from pg_policies
 where schemaname = 'public'
   and policyname in ('varejo_orders_operacional_le', 'varejo_order_items_operacional_le',
                      'corporate_alerts_gestao_le')

union all
select 'anon sem leitura em nada da 0075',
       not bool_or(has_table_privilege('anon', ('public.' || t)::regclass, 'SELECT'))
  from unnest(array['varejo_orders', 'varejo_order_items', 'quote_requests', 'quote_request_items',
                    'corporate_alerts', 'webhook_events', 'v_comissao']) t

union all
select 'authenticated so le pedidos, itens, alertas e comissao; nada de quote/webhook',
       not bool_or(has_table_privilege('authenticated', ('public.' || t)::regclass, 'INSERT, UPDATE, DELETE, TRUNCATE'))
   and not has_table_privilege('authenticated', 'public.quote_requests', 'SELECT')
   and not has_table_privilege('authenticated', 'public.quote_request_items', 'SELECT')
   and not has_table_privilege('authenticated', 'public.webhook_events', 'SELECT')
  from unnest(array['varejo_orders', 'varejo_order_items', 'quote_requests', 'quote_request_items',
                    'corporate_alerts', 'webhook_events', 'v_comissao']) t

union all
select '18 funcoes da 0075 com search_path vazio',
       count(*) = 18
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('reserve_order_stock', 'settle_order_stock', 'release_order_stock',
                     'enforce_orders_transition', 'garantir_titulo_web', 'orders_titulo_web',
                     'pdv_open_cash', 'pdv_cash_supply', 'pdv_close_cash', 'pdv_register_sale',
                     'post_order_accounting', 'trg_post_order', 'sale_cancel',
                     'manual_register_sale', 'vendas_convert_to_sale', 'vendas_import_loja',
                     'corporate_credit', 'corporate_place_order')
   and p.proconfig @> array['search_path=""']

union all
select 'nenhuma funcao da 0075 executavel por anon ou authenticated',
       not bool_or(has_function_privilege('anon', p.oid, 'EXECUTE')
                or has_function_privilege('authenticated', p.oid, 'EXECUTE'))
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('reserve_order_stock', 'settle_order_stock', 'release_order_stock',
                     'enforce_orders_transition', 'garantir_titulo_web', 'orders_titulo_web',
                     'pdv_open_cash', 'pdv_cash_supply', 'pdv_close_cash', 'pdv_register_sale',
                     'post_order_accounting', 'trg_post_order', 'sale_cancel',
                     'manual_register_sale', 'vendas_convert_to_sale', 'vendas_import_loja',
                     'corporate_credit', 'corporate_place_order')

union all
select '14 RPCs da 0075 recebem p_tenant como 1o parametro',
       count(*) = 14
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('reserve_order_stock', 'settle_order_stock', 'release_order_stock',
                     'garantir_titulo_web', 'pdv_open_cash', 'pdv_cash_supply', 'pdv_close_cash',
                     'pdv_register_sale', 'sale_cancel', 'manual_register_sale',
                     'vendas_convert_to_sale', 'vendas_import_loja', 'corporate_credit',
                     'corporate_place_order')
   and p.proargnames[1] = 'p_tenant'

union all
select 'nenhuma funcao da 0075 com a empresa fixa 0001 ou dado da NDP',
       not exists (
         select 1 from pg_proc p
          where p.pronamespace = 'public'::regnamespace
            and p.proname in ('pdv_open_cash', 'pdv_cash_supply', 'pdv_close_cash', 'pdv_register_sale',
                              'post_order_accounting', 'sale_cancel', 'manual_register_sale',
                              'vendas_convert_to_sale', 'vendas_import_loja', 'corporate_credit',
                              'corporate_place_order', 'garantir_titulo_web')
            and (p.prosrc like '%00000000-0000-0000-0000-000000000001%' or p.prosrc ilike '%nuvemdepapel%'))

union all
select '3 gatilhos de pedido (transicao, titulo web, lancamento adiado)',
       count(*) = 3
   and bool_and(g.tgname <> 'trg_post_order_accounting' or (g.tgdeferrable and g.tginitdeferred))
  from pg_trigger g
  join pg_class c on c.oid = g.tgrelid
 where c.relnamespace = 'public'::regnamespace
   and c.relname = 'varejo_orders'
   and not g.tgisinternal
   and g.tgname in ('trg_orders_transition', 'trg_orders_titulo_web', 'trg_post_order_accounting')

union all
select 'varejo_orders vazia apos aplicar (sem carga de dados)',
       not exists (select 1 from public.varejo_orders);
