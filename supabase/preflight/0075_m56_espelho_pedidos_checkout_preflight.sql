-- PREFLIGHT 0075 · M56-G1 · Espelho NDP: pedidos, PDV, vendas e checkout
-- Somente leitura. Rodar antes de aplicar 0075 (estado 0072, 0073 e 0074 aplicadas).
-- Sem exceção = pronto para aplicar.

do $$
declare
  v_existentes text;
begin
  if to_regprocedure('public.varejo_proximo_numero(uuid,text)') is null
     or to_regprocedure('public.varejo_tem_papel(uuid,text[])') is null then
    raise exception 'PREFLIGHT 1 FALHOU: funções da 0072 ausentes (aplicar 0072 antes)';
  end if;
  if to_regclass('public.item_stock') is null
     or to_regprocedure('public.register_stock_movement(uuid,text,integer,text,uuid,text,uuid)') is null then
    raise exception 'PREFLIGHT 2 FALHOU: estoque da 0073 ausente (aplicar 0073 antes)';
  end if;
  if to_regclass('public.caixa_sessions') is null
     or to_regprocedure('public.financial_settle(uuid,uuid,numeric,text,text,text)') is null
     or to_regprocedure('public.journal_post(uuid,date,text,uuid,text,text,uuid,jsonb,text)') is null then
    raise exception 'PREFLIGHT 3 FALHOU: financeiro da 0074 ausente (aplicar 0074 antes)';
  end if;
  if not exists (select 1 from pg_constraint where conname = 'caixa_sessions_tenant_id_id_key' and contype = 'u') then
    raise exception 'PREFLIGHT 4 FALHOU: caixa_sessions sem unique (tenant_id, id) da 0074';
  end if;
  if current_setting('server_version_num')::integer < 150000 then
    raise exception 'PREFLIGHT 5 FALHOU: Postgres % não aceita "on delete set null (coluna)"; precisa 15 ou mais',
      current_setting('server_version');
  end if;

  select string_agg(c.relname, ', ' order by c.relname)
    into v_existentes
    from pg_class c
   where c.relnamespace = 'public'::regnamespace
     and c.relname = any (array[
       'varejo_orders', 'varejo_order_items', 'quote_requests', 'quote_request_items',
       'corporate_alerts', 'webhook_events', 'v_comissao',
       'idx_varejo_orders_tenant', 'idx_varejo_orders_customer', 'idx_varejo_orders_etapa',
       'idx_varejo_orders_loja_pendente', 'idx_varejo_orders_seller', 'idx_varejo_orders_user',
       'idx_varejo_orders_corporate_account', 'varejo_orders_pedido_numero_key',
       'varejo_orders_venda_numero_key', 'varejo_orders_tenant_idempotency',
       'idx_varejo_order_items_order', 'idx_quote_requests_status', 'idx_quote_items_quote'
     ]);
  if v_existentes is not null then
    raise exception 'PREFLIGHT 6 FALHOU: já existem no schema public: %', v_existentes;
  end if;

  select string_agg(p.proname, ', ' order by p.proname)
    into v_existentes
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace
     and p.proname in ('reserve_order_stock', 'settle_order_stock', 'release_order_stock',
                       'enforce_orders_transition', 'garantir_titulo_web', 'orders_titulo_web',
                       'pdv_open_cash', 'pdv_cash_supply', 'pdv_close_cash', 'pdv_register_sale',
                       'post_order_accounting', 'trg_post_order', 'sale_cancel',
                       'manual_register_sale', 'vendas_convert_to_sale', 'vendas_import_loja',
                       'corporate_credit', 'corporate_place_order');
  if v_existentes is not null then
    raise exception 'PREFLIGHT 7 FALHOU: funções já existem: %', v_existentes;
  end if;

  select string_agg(conname, ', ' order by conname)
    into v_existentes
    from pg_constraint
   where connamespace = 'public'::regnamespace
     and conname in ('customers_tenant_id_id_key', 'sellers_tenant_id_id_key',
                     'corporate_accounts_tenant_id_id_key', 'caixa_movements_pedido_mesma_empresa_fkey');
  if v_existentes is not null then
    raise exception 'PREFLIGHT 8 FALHOU: constraints já existem: %', v_existentes;
  end if;

  raise notice 'PREFLIGHT 0075 OK: pode aplicar';
end;
$$;
