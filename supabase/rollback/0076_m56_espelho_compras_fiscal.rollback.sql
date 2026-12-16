-- ROLLBACK 0076 · M56-G1 · Espelho NDP: compras e fiscal
-- Só para banco local descartável ou TESTE antes da G4.
-- Recusa rodar se qualquer tabela da 0076 tiver linha (ncm_referencia é carga fixa e não conta).
-- Recebimentos deixam rastros na 0073 (stock_movements 'compra'), na 0074 (títulos
-- 'purchase_receipt' e lançamentos 'compra'): por isso a recusa vem antes de tudo.
-- Exige que 0077 e 0078 já tenham sido desfeitas.

begin;

do $$
declare
  t text;
  v_qtd bigint;
begin
  foreach t in array array[
    'tenant_company', 'sefaz_config', 'suppliers', 'purchase_orders', 'purchase_order_items',
    'purchase_receipts', 'purchase_receipt_items', 'compra_envios', 'compra_importacao',
    'compra_transporte', 'compra_transporte_eventos', 'nfe_recebidas', 'notas_entrada',
    'nfe_emissoes', 'supplier_item_map', 'item_supplier_data'
  ] loop
    if to_regclass('public.' || t) is not null then
      execute format('select count(*) from public.%I', t) into v_qtd;
      if v_qtd > 0 then
        raise exception 'ROLLBACK 0076 RECUSADO: public.% tem % linha(s). Exportar antes.', t, v_qtd;
      end if;
    end if;
  end loop;
end;
$$;

drop function if exists public.purchase_receive(uuid, uuid, jsonb, text, text, uuid, boolean);

drop table if exists public.item_supplier_data;
drop table if exists public.supplier_item_map;
drop table if exists public.nfe_emissoes;
drop table if exists public.notas_entrada;
drop table if exists public.nfe_recebidas;
drop table if exists public.compra_transporte_eventos;
drop table if exists public.compra_transporte;
drop table if exists public.compra_importacao;
drop table if exists public.compra_envios;
drop table if exists public.purchase_receipt_items;
drop table if exists public.purchase_receipts;
drop table if exists public.purchase_order_items;
drop table if exists public.purchase_orders;
drop table if exists public.suppliers;
drop table if exists public.ncm_referencia;
drop table if exists public.sefaz_config;
drop table if exists public.tenant_company;

drop function if exists public.trg_post_receipt();
drop function if exists public.post_purchase_receipt_accounting(uuid);
drop function if exists public.compra_proxima_entrada_direta(uuid);
drop function if exists public.compra_proximo_codigo(uuid);
drop function if exists public.dun14_dv_valido(text);

commit;
