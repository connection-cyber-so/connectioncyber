-- PREFLIGHT 0076 · M56-G1 · Espelho NDP: compras e fiscal
-- Somente leitura. Rodar antes de aplicar 0076 (estado 0072, 0073, 0074 e 0075 aplicadas).
-- Sem exceção = pronto para aplicar.

do $$
declare
  v_existentes text;
begin
  if to_regprocedure('public.varejo_proximo_numero(uuid,text)') is null
     or to_regprocedure('public.varejo_tem_papel(uuid,text[])') is null then
    raise exception 'PREFLIGHT 1 FALHOU: funções da 0072 ausentes (aplicar 0072 antes)';
  end if;
  if to_regclass('public.item_commercial_data') is null
     or to_regprocedure('public.ean_dv_valido(text)') is null
     or to_regprocedure('public.register_stock_movement(uuid,text,integer,text,uuid,text,uuid)') is null
     or not exists (select 1 from pg_constraint where conname = 'catalog_items_tenant_id_id_key' and contype = 'u') then
    raise exception 'PREFLIGHT 2 FALHOU: catálogo e estoque da 0073 ausentes (aplicar 0073 antes)';
  end if;
  if to_regclass('public.financial_installments') is null
     or to_regprocedure('public.seed_chart_of_accounts(uuid)') is null
     or to_regprocedure('public.journal_post(uuid,date,text,uuid,text,text,uuid,jsonb,text)') is null then
    raise exception 'PREFLIGHT 3 FALHOU: financeiro da 0074 ausente (aplicar 0074 antes)';
  end if;
  if not exists (select 1 from pg_constraint where conname = 'varejo_orders_tenant_id_id_key' and contype = 'u') then
    raise exception 'PREFLIGHT 4 FALHOU: varejo_orders sem unique (tenant_id, id) da 0075';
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
       'tenant_company', 'sefaz_config', 'ncm_referencia', 'suppliers', 'purchase_orders', 'purchase_order_items', 'purchase_receipts', 'purchase_receipt_items', 'compra_envios', 'compra_importacao', 'compra_transporte', 'compra_transporte_eventos', 'nfe_recebidas', 'notas_entrada', 'nfe_emissoes', 'supplier_item_map', 'item_supplier_data',
       'ncm_referencia_id_seq', 'idx_purchase_orders_supplier', 'purchase_order_items_po_item_key',
       'idx_purchase_receipts_po', 'idx_purchase_receipt_items_poi', 'idx_compra_envios_po',
       'idx_transporte_eventos_po', 'idx_nfe_recebidas_pendentes', 'idx_notas_entrada_status',
       'idx_nfe_emissoes_order', 'idx_nfe_emissoes_tenant_created', 'nfe_emissoes_chave_key',
       'item_supplier_data_item_sku_key', 'item_supplier_data_supplier_idx'
     ]);
  if v_existentes is not null then
    raise exception 'PREFLIGHT 6 FALHOU: já existem no schema public: %', v_existentes;
  end if;

  select string_agg(p.proname, ', ' order by p.proname)
    into v_existentes
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace
     and p.proname in ('dun14_dv_valido', 'compra_proximo_codigo', 'compra_proxima_entrada_direta',
                       'post_purchase_receipt_accounting', 'trg_post_receipt', 'purchase_receive');
  if v_existentes is not null then
    raise exception 'PREFLIGHT 7 FALHOU: funções já existem: %', v_existentes;
  end if;

  raise notice 'PREFLIGHT 0076 OK: pode aplicar';
end;
$$;
