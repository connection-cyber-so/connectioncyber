-- ConnectionCyber — M56-G1 — testes pgTAP do espelho NDP (migrations 0072 a 0078)
-- Executar em banco local descartável, depois de aplicar todas as migrations:
--   supabase test db supabase/tests/0078_m56_espelho_ndp.test.sql
-- Todo dado sintético (@example.invalid) fica dentro desta transação e é descartado no rollback.
-- Confere o portão da G1 (handoff, item 3):
--   1) as 80 tabelas do espelho existem, têm RLS e têm tenant_id (ou estão na lista de globais/filhas);
--   2) a RLS isola as empresas: o gerente da empresa A não lê dados da B além do que a vitrine pública mostra;
--   3) nenhuma função ou view tem o UUID da empresa fixa da NDP (…0001) no corpo;
--   4) as tabelas orders e order_items do portal continuam iguais.

begin;

set local role postgres;

create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions, pgtap;

select plan(21);

-- Apoio do teste (schema descartável, some no rollback) ------------------------------
create schema m56_teste;
create table m56_teste.tabelas (tab text primary key);
insert into m56_teste.tabelas (tab) select unnest(array[
  'varejo_profiles', 'varejo_numeracao', 'customers', 'campaigns', 'addresses', 'audit_log',
  'sellers', 'corporate_accounts', 'corporate_buyers', 'catalog_items', 'catalog_grupos',
  'catalog_setores', 'item_commercial_data', 'item_fiscal_data', 'item_prices', 'item_images',
  'stock_locations', 'item_stock', 'item_stock_public', 'item_stock_by_location',
  'stock_movements', 'tenant_branding', 'account_catalog', 'tenant_accounts', 'cost_centers',
  'caixa_sessions', 'caixa_movements', 'financial_titles', 'financial_installments',
  'financial_settlements', 'journal_entries', 'journal_entry_lines', 'expenses', 'bank_extratos',
  'bank_linhas', 'varejo_orders', 'varejo_order_items', 'quote_requests', 'quote_request_items',
  'corporate_alerts', 'webhook_events', 'tenant_company', 'sefaz_config', 'ncm_referencia',
  'suppliers', 'purchase_orders', 'purchase_order_items', 'purchase_receipts',
  'purchase_receipt_items', 'compra_envios', 'compra_importacao', 'compra_transporte',
  'compra_transporte_eventos', 'nfe_recebidas', 'notas_entrada', 'nfe_emissoes',
  'supplier_item_map', 'item_supplier_data', 'entregas', 'entrega_eventos', 'freight_tabelas',
  'email_messages', 'club_plans', 'club_subscriptions', 'cobranca_reguas', 'cobranca_envios',
  'cart_recovery_rules', 'cart_recovery_sends', 'marketing_config', 'customer_reactivation',
  'review_requests', 'product_reviews', 'insight_cartas', 'publications', 'marketplace_channels',
  'marketplace_accounts', 'marketplace_listings', 'marketplace_jobs', 'marketplace_orders',
  'marketplace_webhooks'
]);
create table m56_teste.itens (item_id uuid primary key, tenant_id uuid not null);
create table m56_teste.base (quem text, tab text, tenant_id uuid, n bigint);

-- Linhas da empresa p_tenant em p_tab que o papel atual enxerga (respeita RLS).
-- Filha sem tenant_id é contada pelo item (catalog_items) da empresa.
create function m56_teste.linhas_de(p_tab text, p_tenant uuid)
returns bigint
language plpgsql
as $$
declare
  v_rel regclass := ('public.' || p_tab)::regclass;
  v bigint;
begin
  if exists (select 1 from pg_attribute where attrelid = v_rel and attname = 'tenant_id' and not attisdropped) then
    execute format('select count(*) from public.%I where tenant_id = $1', p_tab) into v using p_tenant;
  elsif exists (select 1 from pg_attribute where attrelid = v_rel and attname = 'item_id' and not attisdropped) then
    execute format('select count(*) from public.%I where item_id in (select i.item_id from m56_teste.itens i where i.tenant_id = $1)', p_tab)
      into v using p_tenant;
  else
    v := null; -- global (sem empresa)
  end if;
  return v;
end;
$$;

-- Grava o que o papel atual vê de p_tenant em cada tabela que ele pode ler.
create function m56_teste.registrar(p_quem text, p_tenant uuid)
returns void
language plpgsql
as $$
declare t text;
begin
  for t in select tab from m56_teste.tabelas order by tab loop
    if has_table_privilege(current_user, 'public.' || t, 'select') then
      insert into m56_teste.base (quem, tab, tenant_id, n)
      values (p_quem, t, p_tenant, m56_teste.linhas_de(t, p_tenant));
    end if;
  end loop;
end;
$$;

grant usage on schema m56_teste to anon, authenticated;
grant all on all tables in schema m56_teste to anon, authenticated;
grant execute on all functions in schema m56_teste to anon, authenticated;

-- 1) Estrutura -----------------------------------------------------------------------
select is((select count(*) from m56_teste.tabelas), 80::bigint, 'lista do espelho tem 80 tabelas');

select is(
  (select coalesce(array_agg(t.tab order by t.tab), '{}') from m56_teste.tabelas t
    where to_regclass('public.' || t.tab) is null),
  '{}'::text[],
  'as 80 tabelas do espelho existem'
);

select is(
  (select coalesce(array_agg(t.tab order by t.tab), '{}') from m56_teste.tabelas t
     join pg_class c on c.oid = ('public.' || t.tab)::regclass
    where not c.relrowsecurity),
  '{}'::text[],
  'as 80 tabelas têm RLS ligada'
);

select is(
  (select array_agg(t.tab order by t.tab) from m56_teste.tabelas t
    where not exists (select 1 from pg_attribute a
                       where a.attrelid = ('public.' || t.tab)::regclass
                         and a.attname = 'tenant_id' and not a.attisdropped)),
  array['account_catalog', 'item_commercial_data', 'item_prices', 'item_stock_by_location',
        'item_stock_public', 'marketplace_channels', 'ncm_referencia'],
  'sem tenant_id só as 3 globais (account_catalog, marketplace_channels, ncm_referencia) e as 4 filhas do item'
);

select is(
  (select coalesce(array_agg(t.tab order by t.tab), '{}') from m56_teste.tabelas t
     join pg_attribute a on a.attrelid = ('public.' || t.tab)::regclass
                        and a.attname = 'tenant_id' and not a.attisdropped
    where not exists (select 1 from pg_constraint k
                       where k.conrelid = a.attrelid and k.contype = 'f'
                         and k.confrelid = 'public.tenants'::regclass
                         and k.conkey = array[a.attnum]::int2[]
                         and k.confdeltype = 'r')),
  '{}'::text[],
  'toda tabela com tenant_id tem FK para tenants com on delete restrict (4.7)'
);

-- 2) Nenhuma empresa fixa da NDP -------------------------------------------------------
select is(
  (select coalesce(array_agg(p.oid::regprocedure::text order by 1), '{}') from pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and p.prosrc like '%00000000-0000-0000-0000-000000000001%'),
  '{}'::text[],
  'nenhuma função de public tem o UUID …0001 no corpo'
);

select is(
  (select coalesce(array_agg(c.relname::text order by 1), '{}') from pg_class c
    where c.relnamespace = 'public'::regnamespace and c.relkind in ('v', 'm')
      and pg_get_viewdef(c.oid) like '%00000000-0000-0000-0000-000000000001%'),
  '{}'::text[],
  'nenhuma view de public tem o UUID …0001'
);

select is(
  (select coalesce(array_agg(p.oid::regprocedure::text order by 1), '{}') from pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and (p.prosrc ilike '%nuvemdepapel%' or p.prosrc ilike '%nuvem de papel%')),
  '{}'::text[],
  'nenhuma função de public tem e-mail ou nome da Nuvem de Papel'
);

-- 3) orders e order_items do portal continuam iguais --------------------------------
select is(
  (select string_agg(column_name || ' ' || data_type || ' ' || is_nullable || ' ' || coalesce(column_default, '-'), ' | ' order by ordinal_position)
     from information_schema.columns where table_schema = 'public' and table_name = 'orders'),
  'id uuid NO gen_random_uuid() | user_id uuid YES - | total numeric NO 0 | status text NO ''pendente''::text | created_at timestamp with time zone NO now() | tenant_id uuid NO -',
  'orders: mesmas 6 colunas do portal'
);

select is(
  (select string_agg(column_name || ' ' || data_type || ' ' || is_nullable || ' ' || coalesce(column_default, '-'), ' | ' order by ordinal_position)
     from information_schema.columns where table_schema = 'public' and table_name = 'order_items'),
  'id uuid NO gen_random_uuid() | order_id uuid NO - | product_id text NO - | quantidade integer NO 1 | preco_unitario numeric NO 0',
  'order_items: mesmas 5 colunas do portal'
);

select is(
  (select array_agg(conname::text order by conname) from pg_constraint
    where conrelid in ('public.orders'::regclass, 'public.order_items'::regclass)),
  array['order_items_order_id_fkey', 'order_items_pkey', 'orders_pkey', 'orders_tenant_id_fkey', 'orders_user_id_fkey'],
  'orders e order_items: mesmas constraints'
);

select ok(
  (select bool_and(relrowsecurity) from pg_class
    where oid in ('public.orders'::regclass, 'public.order_items'::regclass))
  and (select count(*) from pg_policies where schemaname = 'public' and tablename in ('orders', 'order_items')) = 2,
  'orders e order_items: RLS ligada e as mesmas 2 policies'
);

-- 4) Duas empresas preparadas, com venda, e três usuários --------------------------
insert into public.tenants (id, nome, slug, vertical, ativo) values
  ('a7800000-0000-4000-8000-00000000000a', 'Empresa Teste A', 'm56-teste-a', 'varejo', true),
  ('b7800000-0000-4000-8000-00000000000b', 'Empresa Teste B', 'm56-teste-b', 'varejo', true);

insert into auth.users (id, aud, role, email, encrypted_password, raw_app_meta_data, raw_user_meta_data, created_at, updated_at) values
 ('a7800000-0000-4000-8000-0000000000a1', 'authenticated', 'authenticated', 'm56-gerente-a@example.invalid', '',
  '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"M56 Gerente A"}'::jsonb, now(), now()),
 ('b7800000-0000-4000-8000-0000000000b1', 'authenticated', 'authenticated', 'm56-gerente-b@example.invalid', '',
  '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"M56 Gerente B"}'::jsonb, now(), now()),
 ('c7800000-0000-4000-8000-0000000000c1', 'authenticated', 'authenticated', 'm56-sem-papel@example.invalid', '',
  '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"M56 Sem Papel"}'::jsonb, now(), now());

insert into public.varejo_profiles (tenant_id, user_id, email, role, status) values
  ('a7800000-0000-4000-8000-00000000000a', 'a7800000-0000-4000-8000-0000000000a1', 'm56-gerente-a@example.invalid', 'gerente', 'ativo'),
  ('b7800000-0000-4000-8000-00000000000b', 'b7800000-0000-4000-8000-0000000000b1', 'm56-gerente-b@example.invalid', 'gerente', 'ativo');

select ok(
  (public.varejo_preparar_empresa('a7800000-0000-4000-8000-00000000000a')->>'contas')::int = 60
  and (public.varejo_preparar_empresa('b7800000-0000-4000-8000-00000000000b')->>'contas')::int = 60,
  'varejo_preparar_empresa prepara as duas empresas (60 contas cada)'
);

do $$
declare
  r record;
begin
  for r in select * from (values
      ('a7800000-0000-4000-8000-00000000000a'::uuid, 'a7800000-0000-4000-8000-0000000000e1'::uuid, 'A'),
      ('b7800000-0000-4000-8000-00000000000b'::uuid, 'b7800000-0000-4000-8000-0000000000e1'::uuid, 'B')) v(tenant, item, letra)
  loop
    insert into public.catalog_items (id, tenant_id, sku, name, active)
    values (r.item, r.tenant, 'M56-' || r.letra, 'Blusa teste ' || r.letra, true);
    insert into public.item_prices (item_id, channel, price) values (r.item, 'varejo', 50);
    insert into public.item_commercial_data (item_id, cost_price) values (r.item, 20);
    insert into m56_teste.itens (item_id, tenant_id) values (r.item, r.tenant);
    perform public.register_stock_movement(r.item, 'entrada', 10, 'manual', null, 'carga do teste', null);
    perform public.manual_register_sale(r.tenant,
      jsonb_build_array(jsonb_build_object('item_id', r.item, 'quantity', 1)), 'pix',
      p_idempotency_key => 'm56-teste-' || r.letra);
  end loop;
end;
$$;

-- O que existe de verdade (postgres não passa pela RLS).
select m56_teste.registrar('real', 'a7800000-0000-4000-8000-00000000000a');
select m56_teste.registrar('real', 'b7800000-0000-4000-8000-00000000000b');

select ok(
  (select count(*) from m56_teste.base where quem = 'real' and tenant_id = 'b7800000-0000-4000-8000-00000000000b' and n > 0) >= 15,
  'a empresa B tem dados em pelo menos 15 tabelas (o teste de isolamento não roda no vazio)'
);

-- Visitante anônimo (a vitrine): base do que é público.
set local role anon;
select set_config('request.jwt.claims', '{"role":"anon"}', true);
select m56_teste.registrar('anon', 'a7800000-0000-4000-8000-00000000000a');
select m56_teste.registrar('anon', 'b7800000-0000-4000-8000-00000000000b');
do $$ begin
  perform public.varejo_preparar_empresa('a7800000-0000-4000-8000-00000000000a');
  insert into m56_teste.base (quem, tab) values ('anon_preparou', 'varejo_preparar_empresa');
exception when insufficient_privilege then null; end $$;

-- Gerente da A.
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a7800000-0000-4000-8000-0000000000a1","role":"authenticated"}', true);
select m56_teste.registrar('gerente_a', 'a7800000-0000-4000-8000-00000000000a');
select m56_teste.registrar('gerente_a', 'b7800000-0000-4000-8000-00000000000b');
do $$ begin
  perform public.varejo_preparar_empresa('a7800000-0000-4000-8000-00000000000a');
  insert into m56_teste.base (quem, tab) values ('gerente_preparou', 'varejo_preparar_empresa');
exception when insufficient_privilege then null; end $$;

-- Gerente da B.
select set_config('request.jwt.claims', '{"sub":"b7800000-0000-4000-8000-0000000000b1","role":"authenticated"}', true);
select m56_teste.registrar('gerente_b', 'a7800000-0000-4000-8000-00000000000a');

-- Usuário logado sem papel em nenhuma empresa.
select set_config('request.jwt.claims', '{"sub":"c7800000-0000-4000-8000-0000000000c1","role":"authenticated"}', true);
select m56_teste.registrar('sem_papel', 'a7800000-0000-4000-8000-00000000000a');
select m56_teste.registrar('sem_papel', 'b7800000-0000-4000-8000-00000000000b');

set local role postgres;

-- 5) Isolamento -------------------------------------------------------------------------
select is(
  (select coalesce(array_agg(g.tab order by g.tab), '{}') from m56_teste.base g
     left join m56_teste.base a on a.quem = 'anon' and a.tab = g.tab and a.tenant_id = g.tenant_id
    where g.quem = 'gerente_a' and g.tenant_id = 'b7800000-0000-4000-8000-00000000000b'
      and g.n > coalesce(a.n, 0)),
  '{}'::text[],
  'gerente da A não lê nada da B além do que a vitrine pública mostra'
);

select is(
  (select coalesce(array_agg(g.tab order by g.tab), '{}') from m56_teste.base g
     left join m56_teste.base a on a.quem = 'anon' and a.tab = g.tab and a.tenant_id = g.tenant_id
    where g.quem = 'gerente_b' and g.tenant_id = 'a7800000-0000-4000-8000-00000000000a'
      and g.n > coalesce(a.n, 0)),
  '{}'::text[],
  'gerente da B não lê nada da A além do que a vitrine pública mostra'
);

select is(
  (select coalesce(array_agg(g.tab || ':' || g.tenant_id order by g.tab), '{}') from m56_teste.base g
     left join m56_teste.base a on a.quem = 'anon' and a.tab = g.tab and a.tenant_id = g.tenant_id
    where g.quem = 'sem_papel' and g.n > coalesce(a.n, 0)),
  '{}'::text[],
  'usuário logado sem papel não lê de nenhuma empresa mais do que a vitrine'
);

select ok(
  (select n from m56_teste.base where quem = 'gerente_a' and tenant_id = 'a7800000-0000-4000-8000-00000000000a' and tab = 'tenant_accounts') = 60
  and (select n from m56_teste.base where quem = 'gerente_a' and tenant_id = 'a7800000-0000-4000-8000-00000000000a' and tab = 'stock_locations') = 3
  and (select n from m56_teste.base where quem = 'gerente_a' and tenant_id = 'a7800000-0000-4000-8000-00000000000a' and tab = 'varejo_orders') >= 1,
  'gerente da A lê a própria empresa (plano de contas, locais, pedidos)'
);

select ok(
  (select count(*) from m56_teste.base g
     left join m56_teste.base a on a.quem = 'anon' and a.tab = g.tab and a.tenant_id = g.tenant_id
    where g.quem = 'gerente_a' and g.tenant_id = 'a7800000-0000-4000-8000-00000000000a'
      and g.n > coalesce(a.n, 0)) >= 8,
  'gerente da A lê dados internos da própria empresa em pelo menos 8 tabelas'
);

-- 6) Só service_role prepara empresa -----------------------------------------------
select ok(
  not exists (select 1 from m56_teste.base where quem = 'anon_preparou'),
  'anon não executa varejo_preparar_empresa'
);

select ok(
  not exists (select 1 from m56_teste.base where quem = 'gerente_preparou'),
  'gerente (authenticated) não executa varejo_preparar_empresa'
);

select * from finish();

rollback;
