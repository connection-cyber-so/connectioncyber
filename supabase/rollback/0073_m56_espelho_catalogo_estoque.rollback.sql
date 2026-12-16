-- ROLLBACK 0073 · M56-G1 · Espelho NDP: catálogo e estoque
-- Só para banco local descartável ou TESTE antes da G4.
-- Recusa rodar se qualquer tabela da 0073 tiver linha ou se o bucket produtos tiver arquivo.
-- Exige que 0074 a 0078 já tenham sido desfeitas (elas dependem destas tabelas).
-- O bucket produtos NÃO é apagado (pode ter sido criado fora da 0073).

begin;

do $$
declare
  t text;
  v_qtd bigint;
begin
  foreach t in array array[
    'catalog_items', 'catalog_grupos', 'catalog_setores', 'item_commercial_data',
    'item_fiscal_data', 'item_prices', 'item_images', 'stock_locations', 'item_stock',
    'item_stock_public', 'item_stock_by_location', 'stock_movements', 'tenant_branding'
  ] loop
    if to_regclass('public.' || t) is not null then
      execute format('select count(*) from public.%I', t) into v_qtd;
      if v_qtd > 0 then
        raise exception 'ROLLBACK 0073 RECUSADO: public.% tem % linha(s). Exportar antes.', t, v_qtd;
      end if;
    end if;
  end loop;
  select count(*) into v_qtd from storage.objects where bucket_id = 'produtos';
  if v_qtd > 0 then
    raise exception 'ROLLBACK 0073 RECUSADO: o bucket produtos tem % arquivo(s).', v_qtd;
  end if;
end;
$$;

drop policy if exists varejo_produtos_equipe_apaga on storage.objects;
drop policy if exists varejo_produtos_equipe_altera on storage.objects;
drop policy if exists varejo_produtos_equipe_insere on storage.objects;

drop view if exists public.item_stock_cd_public;
drop function if exists public.resolve_price(uuid, public.sales_channel, integer);
drop function if exists public.register_stock_movement(uuid, text, integer, text, uuid, text, uuid);

drop table if exists public.tenant_branding;
drop table if exists public.stock_movements;
drop table if exists public.item_stock_by_location;
drop table if exists public.item_stock_public;
drop table if exists public.item_stock;
drop table if exists public.stock_locations;
drop table if exists public.item_images;
drop table if exists public.item_prices;
drop table if exists public.item_fiscal_data;
drop table if exists public.item_commercial_data;
drop table if exists public.catalog_setores;
drop table if exists public.catalog_grupos;
drop table if exists public.catalog_items;

drop function if exists public.stock_movements_immutable();
drop function if exists public.item_stock_by_location_mesma_empresa();
drop function if exists public.item_fiscal_data_define_tenant();
drop function if exists public.ean_dv_valido(text);
drop type if exists public.sales_channel;

commit;
