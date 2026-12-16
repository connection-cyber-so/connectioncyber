-- ROLLBACK 0075 · M56-G1 · Espelho NDP: pedidos, PDV, vendas e checkout
-- Só para banco local descartável ou TESTE antes da G4.
-- Recusa rodar se qualquer tabela da 0075 tiver linha, ou se caixa_movements tiver
-- movimento ligado a pedido. Exige que 0076 a 0078 já tenham sido desfeitas.
-- Também desfaz as constraints que a 0075 acrescentou em customers, sellers,
-- corporate_accounts e caixa_movements (tabelas da 0072 e 0074 ficam).

begin;

do $$
declare
  t text;
  v_qtd bigint;
begin
  foreach t in array array[
    'varejo_orders', 'varejo_order_items', 'quote_requests', 'quote_request_items',
    'corporate_alerts', 'webhook_events'
  ] loop
    if to_regclass('public.' || t) is not null then
      execute format('select count(*) from public.%I', t) into v_qtd;
      if v_qtd > 0 then
        raise exception 'ROLLBACK 0075 RECUSADO: public.% tem % linha(s). Exportar antes.', t, v_qtd;
      end if;
    end if;
  end loop;
  if to_regclass('public.caixa_movements') is not null then
    select count(*) into v_qtd from public.caixa_movements where order_id is not null;
    if v_qtd > 0 then
      raise exception 'ROLLBACK 0075 RECUSADO: caixa_movements tem % movimento(s) de pedido. Exportar antes.', v_qtd;
    end if;
  end if;
end;
$$;

drop view if exists public.v_comissao;

drop function if exists public.corporate_place_order(uuid, uuid, jsonb, jsonb, text, text);
drop function if exists public.corporate_credit(uuid, uuid);
drop function if exists public.vendas_import_loja(uuid, uuid[]);
drop function if exists public.vendas_convert_to_sale(uuid, uuid);
drop function if exists public.manual_register_sale(uuid, jsonb, text, public.sales_channel, integer, numeric, uuid, jsonb, jsonb, text, text);
drop function if exists public.sale_cancel(uuid, uuid, text, uuid);
drop function if exists public.pdv_register_sale(uuid, jsonb, text, public.sales_channel, integer, uuid, text, numeric);
drop function if exists public.pdv_close_cash(uuid, numeric);
drop function if exists public.pdv_cash_supply(uuid, text, numeric, text, text);
drop function if exists public.pdv_open_cash(uuid, numeric, uuid, text);

alter table if exists public.caixa_movements drop constraint if exists caixa_movements_pedido_mesma_empresa_fkey;

drop table if exists public.webhook_events;
drop table if exists public.corporate_alerts;
drop table if exists public.quote_request_items;
drop table if exists public.quote_requests;
drop table if exists public.varejo_order_items;
drop table if exists public.varejo_orders;

drop function if exists public.trg_post_order();
drop function if exists public.post_order_accounting(uuid);
drop function if exists public.orders_titulo_web();
drop function if exists public.garantir_titulo_web(uuid, uuid, text, text, numeric, uuid);
drop function if exists public.enforce_orders_transition();
drop function if exists public.release_order_stock(uuid, uuid);
drop function if exists public.settle_order_stock(uuid, uuid);
drop function if exists public.reserve_order_stock(uuid, uuid);

alter table if exists public.corporate_accounts drop constraint if exists corporate_accounts_tenant_id_id_key;
alter table if exists public.sellers drop constraint if exists sellers_tenant_id_id_key;
alter table if exists public.customers drop constraint if exists customers_tenant_id_id_key;

commit;
