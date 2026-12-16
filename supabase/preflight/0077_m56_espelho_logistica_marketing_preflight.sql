-- PREFLIGHT 0077 · M56-G1 · Espelho NDP: logística e marketing
-- Somente leitura. Rodar antes de aplicar 0077 (estado 0072 a 0076 aplicadas).
-- Sem exceção = pronto para aplicar.

do $$
declare
  v_existentes text;
begin
  if to_regprocedure('public.varejo_tem_papel(uuid,text[])') is null
     or to_regclass('public.varejo_profiles') is null
     or to_regclass('public.customers') is null then
    raise exception 'PREFLIGHT 1 FALHOU: equipe e clientes da 0072 ausentes (aplicar 0072 antes)';
  end if;
  if not exists (select 1 from pg_constraint where conname = 'catalog_items_tenant_id_id_key' and contype = 'u') then
    raise exception 'PREFLIGHT 2 FALHOU: catalog_items sem unique (tenant_id, id) da 0073';
  end if;
  if to_regclass('public.financial_installments') is null
     or not exists (select 1 from pg_constraint where conname = 'financial_installments_tenant_id_id_key' and contype = 'u') then
    raise exception 'PREFLIGHT 3 FALHOU: parcelas da 0074 ausentes ou sem unique (tenant_id, id)';
  end if;
  if not exists (select 1 from pg_constraint where conname = 'varejo_orders_tenant_id_id_key' and contype = 'u')
     or not exists (select 1 from pg_constraint where conname = 'customers_tenant_id_id_key' and contype = 'u')
     or to_regprocedure('public.sale_cancel(uuid,uuid,text,uuid)') is null then
    raise exception 'PREFLIGHT 4 FALHOU: pedidos e vendas da 0075 ausentes (aplicar 0075 antes)';
  end if;
  if current_setting('server_version_num')::integer < 150000 then
    raise exception 'PREFLIGHT 5 FALHOU: Postgres % não aceita "on delete set null (coluna)"; precisa 15 ou mais',
      current_setting('server_version');
  end if;
  if to_regclass('storage.buckets') is null then
    raise exception 'PREFLIGHT 6 FALHOU: schema storage ausente';
  end if;

  select string_agg(c.relname, ', ' order by c.relname)
    into v_existentes
    from pg_class c
   where c.relnamespace = 'public'::regnamespace
     and c.relname = any (array[
       'entregas', 'entrega_eventos', 'freight_tabelas', 'email_messages', 'club_plans',
       'club_subscriptions', 'cobranca_reguas', 'cobranca_envios', 'cart_recovery_rules',
       'cart_recovery_sends', 'marketing_config', 'customer_reactivation', 'review_requests',
       'product_reviews', 'insight_cartas', 'publications', 'marketplace_channels',
       'marketplace_accounts', 'marketplace_listings', 'marketplace_jobs', 'marketplace_orders',
       'marketplace_webhooks',
       'idx_entregas_status', 'idx_entrega_eventos_entrega', 'idx_freight_cotacao',
       'idx_email_messages_tenant_dir_created', 'idx_email_messages_nao_lidas',
       'uq_email_messages_dedupe_inbound', 'uq_email_messages_resend_id', 'idx_club_plans_tenant_active',
       'idx_club_subscriptions_profile', 'idx_club_subscriptions_preapproval', 'uq_club_subscriptions_ativa',
       'idx_cobranca_envios_inst', 'idx_cart_recovery_sends_order', 'idx_customer_reactivation_status',
       'idx_review_requests_reclamacao', 'idx_product_reviews_item', 'insight_cartas_tenant_created_idx',
       'marketplace_accounts_tenant_idx', 'marketplace_listings_externo_unico', 'marketplace_listings_item_idx',
       'marketplace_jobs_dedupe_ativo', 'marketplace_jobs_fila_idx', 'marketplace_orders_tenant_idx',
       'marketplace_webhooks_tenant_idx', 'varejo_profiles_tenant_id_id_key'
     ]);
  if v_existentes is not null then
    raise exception 'PREFLIGHT 7 FALHOU: já existem no schema public: %', v_existentes;
  end if;

  if exists (select 1 from pg_constraint where conname = 'varejo_profiles_tenant_id_id_key') then
    raise exception 'PREFLIGHT 8 FALHOU: varejo_profiles já tem a constraint varejo_profiles_tenant_id_id_key';
  end if;

  select string_agg(p.proname, ', ' order by p.proname)
    into v_existentes
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace
     and p.proname in ('marketplace_enqueue', 'marketplace_claim', 'marketplace_finish', 'marketplace_reprocess');
  if v_existentes is not null then
    raise exception 'PREFLIGHT 9 FALHOU: funções já existem: %', v_existentes;
  end if;

  if exists (select 1 from storage.buckets where id = 'email-attachments' and public) then
    raise exception 'PREFLIGHT 10 FALHOU: bucket email-attachments já existe e está PÚBLICO';
  end if;
  if exists (select 1 from storage.buckets where id = 'email-attachments') then
    raise notice 'PREFLIGHT 0077: bucket email-attachments já existe (privado); a 0077 não mexe nele';
  end if;

  raise notice 'PREFLIGHT 0077 OK: pode aplicar';
end;
$$;
