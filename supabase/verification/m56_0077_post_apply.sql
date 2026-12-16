-- VERIFICAÇÃO PÓS-APLICAÇÃO 0077 · M56-G1 · Espelho NDP: logística e marketing
-- Somente leitura. Cada linha deve sair com ok = true.

with esperadas(nome) as (
  values ('entregas'), ('entrega_eventos'), ('freight_tabelas'), ('email_messages'), ('club_plans'),
         ('club_subscriptions'), ('cobranca_reguas'), ('cobranca_envios'), ('cart_recovery_rules'),
         ('cart_recovery_sends'), ('marketing_config'), ('customer_reactivation'), ('review_requests'),
         ('product_reviews'), ('insight_cartas'), ('publications'), ('marketplace_channels'),
         ('marketplace_accounts'), ('marketplace_listings'), ('marketplace_jobs'), ('marketplace_orders'),
         ('marketplace_webhooks')
)
select 'tabela ' || e.nome || ' existe com RLS' as checagem,
       coalesce(c.relrowsecurity, false) as ok
  from esperadas e
  left join pg_class c
    on c.relname = e.nome
   and c.relnamespace = 'public'::regnamespace
   and c.relkind = 'r'

union all
select '21 tabelas por empresa: FK para tenants com on delete restrict',
       count(*) = 21
  from pg_constraint k
  join pg_class c on c.oid = k.conrelid
 where c.relnamespace = 'public'::regnamespace
   and c.relname in ('entregas', 'entrega_eventos', 'freight_tabelas', 'email_messages', 'club_plans',
                    'club_subscriptions', 'cobranca_reguas', 'cobranca_envios', 'cart_recovery_rules',
                    'cart_recovery_sends', 'marketing_config', 'customer_reactivation', 'review_requests',
                    'product_reviews', 'insight_cartas', 'publications', 'marketplace_accounts',
                    'marketplace_listings', 'marketplace_jobs', 'marketplace_orders', 'marketplace_webhooks')
   and k.contype = 'f'
   and k.confrelid = 'public.tenants'::regclass
   and k.confdeltype = 'r'

union all
select 'marketplace_channels global, sem tenant_id',
       not exists (select 1 from information_schema.columns
                    where table_schema = 'public' and table_name = 'marketplace_channels' and column_name = 'tenant_id')

union all
select '22 FKs compostas (pai da mesma empresa)',
       count(*) = 22
  from pg_constraint k
 where k.contype = 'f'
   and k.connamespace = 'public'::regnamespace
   and k.conname like '%mesma_empresa_fkey'
   and k.conrelid::regclass::text in ('entregas', 'entrega_eventos', 'club_subscriptions', 'cobranca_envios',
                                      'cart_recovery_sends', 'customer_reactivation', 'review_requests',
                                      'product_reviews', 'marketplace_listings', 'marketplace_jobs',
                                      'marketplace_orders')
   and array_length(k.conkey, 1) = 2

union all
select 'entregas aponta para varejo_orders (0075)',
       exists (select 1 from pg_constraint
                where conname = 'entregas_order_mesma_empresa_fkey'
                  and confrelid = 'public.varejo_orders'::regclass)

union all
select 'club_subscriptions aponta para varejo_profiles (mapa 0004)',
       exists (select 1 from pg_constraint
                where conname = 'club_subscriptions_profile_mesma_empresa_fkey'
                  and confrelid = 'public.varejo_profiles'::regclass)

union all
select '8 uniques (tenant_id, id) para as FKs compostas, inclusive varejo_profiles',
       count(*) = 8
  from pg_constraint
 where contype = 'u'
   and connamespace = 'public'::regnamespace
   and conname in ('varejo_profiles_tenant_id_id_key', 'entregas_tenant_id_id_key', 'email_messages_tenant_id_id_key',
                   'club_plans_tenant_id_id_key', 'cobranca_reguas_tenant_id_id_key',
                   'cart_recovery_rules_tenant_id_id_key', 'marketplace_accounts_tenant_id_id_key',
                   'marketplace_listings_tenant_id_id_key')

union all
select 'webhook de marketplace unico por empresa (tenant, canal, evento)',
       exists (select 1 from pg_constraint
                where conname = 'marketplace_webhooks_tenant_id_channel_id_event_id_key' and contype = 'u')

union all
select '17 policies de leitura, nenhuma com profiles fora de varejo_tem_papel',
       count(*) = 17
   and count(*) filter (where qual ilike '%profiles%' and qual not ilike '%varejo_tem_papel%'
                          and policyname <> 'club_subscriptions_assinante_le') = 0
  from pg_policies
 where schemaname = 'public'
   and tablename in ('entregas', 'entrega_eventos', 'email_messages', 'club_plans', 'club_subscriptions',
                    'cobranca_reguas', 'cobranca_envios', 'cart_recovery_rules', 'cart_recovery_sends',
                    'marketing_config', 'customer_reactivation', 'review_requests', 'product_reviews',
                    'insight_cartas', 'publications')
   and cmd = 'SELECT'

union all
select 'freight_tabelas e marketplace_* sem policy (so service_role)',
       not exists (select 1 from pg_policies
                    where schemaname = 'public'
                      and (tablename = 'freight_tabelas' or tablename like 'marketplace\_%'))

union all
select 'anon le so club_plans, product_reviews e publications',
       has_table_privilege('anon', 'public.club_plans', 'SELECT')
   and has_table_privilege('anon', 'public.product_reviews', 'SELECT')
   and has_table_privilege('anon', 'public.publications', 'SELECT')
   and not bool_or(has_table_privilege('anon', ('public.' || t)::regclass, 'SELECT'))
  from unnest(array['entregas', 'entrega_eventos', 'freight_tabelas', 'email_messages', 'club_subscriptions',
                    'cobranca_reguas', 'cobranca_envios', 'cart_recovery_rules', 'cart_recovery_sends',
                    'marketing_config', 'customer_reactivation', 'review_requests', 'insight_cartas',
                    'marketplace_channels', 'marketplace_accounts', 'marketplace_listings', 'marketplace_jobs',
                    'marketplace_orders', 'marketplace_webhooks']) t

union all
select 'policies publicas: plano so ativo, avaliacao so aprovada, publicacao so publicada',
       exists (select 1 from pg_policies where policyname = 'club_plans_vitrine_le' and qual = 'active')
   and exists (select 1 from pg_policies where policyname = 'product_reviews_vitrine_le' and qual ilike '%aprovado%')
   and exists (select 1 from pg_policies where policyname = 'publications_vitrine_le' and qual ilike '%published_at <= now()%')

union all
select 'authenticated so le; nada em frete e marketplace',
       not bool_or(has_table_privilege('authenticated', ('public.' || t)::regclass, 'INSERT, UPDATE, DELETE, TRUNCATE'))
   and not has_table_privilege('authenticated', 'public.freight_tabelas', 'SELECT')
   and not has_table_privilege('authenticated', 'public.marketplace_jobs', 'SELECT')
   and not has_table_privilege('authenticated', 'public.marketplace_accounts', 'SELECT')
  from unnest(array['entregas', 'entrega_eventos', 'freight_tabelas', 'email_messages', 'club_plans',
                    'club_subscriptions', 'cobranca_reguas', 'cobranca_envios', 'cart_recovery_rules',
                    'cart_recovery_sends', 'marketing_config', 'customer_reactivation', 'review_requests',
                    'product_reviews', 'insight_cartas', 'publications', 'marketplace_channels',
                    'marketplace_accounts', 'marketplace_listings', 'marketplace_jobs', 'marketplace_orders',
                    'marketplace_webhooks']) t

union all
select '4 funcoes de fila com search_path vazio e security definer',
       count(*) = 4
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('marketplace_enqueue', 'marketplace_claim', 'marketplace_finish', 'marketplace_reprocess')
   and p.proconfig @> array['search_path=""']
   and p.prosecdef

union all
select 'nenhuma funcao da fila executavel por anon ou authenticated',
       not bool_or(has_function_privilege('anon', p.oid, 'EXECUTE')
                or has_function_privilege('authenticated', p.oid, 'EXECUTE'))
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('marketplace_enqueue', 'marketplace_claim', 'marketplace_finish', 'marketplace_reprocess')

union all
select '4 funcoes da fila recebem p_tenant como 1o parametro',
       count(*) = 4
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('marketplace_enqueue', 'marketplace_claim', 'marketplace_finish', 'marketplace_reprocess')
   and p.proargnames[1] = 'p_tenant'

union all
select 'nenhuma funcao da 0077 com a empresa fixa 0001 ou dado da NDP',
       not exists (
         select 1 from pg_proc p
          where p.pronamespace = 'public'::regnamespace
            and p.proname in ('marketplace_enqueue', 'marketplace_claim', 'marketplace_finish', 'marketplace_reprocess')
            and (p.prosrc like '%00000000-0000-0000-0000-000000000001%' or p.prosrc ilike '%nuvemdepapel%'))

union all
select 'marketplace_channels com os 10 canais da NDP 0026',
       (select count(*) from public.marketplace_channels) = 10

union all
select 'bucket email-attachments privado',
       exists (select 1 from storage.buckets where id = 'email-attachments' and not public)

union all
select 'tabelas por empresa vazias apos aplicar (carga por empresa fica na 0078)',
       not exists (select 1 from public.club_plans)
   and not exists (select 1 from public.cobranca_reguas)
   and not exists (select 1 from public.cart_recovery_rules)
   and not exists (select 1 from public.marketing_config)
   and not exists (select 1 from public.entregas)
   and not exists (select 1 from public.marketplace_accounts);
