-- PREFLIGHT 0073 · M56-G1 · Espelho NDP: catálogo e estoque
-- Somente leitura. Rodar antes de aplicar 0073 (estado 0072 aplicada).
-- Sem exceção = pronto para aplicar.

do $$
declare
  v_existentes text;
begin
  if to_regprocedure('public.varejo_tem_papel(uuid,text[])') is null then
    raise exception 'PREFLIGHT 1 FALHOU: public.varejo_tem_papel não existe (aplicar 0072 antes)';
  end if;
  if to_regclass('storage.buckets') is null or to_regclass('storage.objects') is null then
    raise exception 'PREFLIGHT 2 FALHOU: storage.buckets/objects não existem';
  end if;
  if to_regprocedure('storage.foldername(text)') is null then
    raise exception 'PREFLIGHT 3 FALHOU: storage.foldername(text) não existe';
  end if;

  select string_agg(c.relname, ', ' order by c.relname)
    into v_existentes
    from pg_class c
   where c.relnamespace = 'public'::regnamespace
     and c.relname = any (array[
       'catalog_items', 'catalog_grupos', 'catalog_setores', 'item_commercial_data',
       'item_fiscal_data', 'item_prices', 'item_images', 'stock_locations', 'item_stock',
       'item_stock_public', 'item_stock_by_location', 'stock_movements', 'tenant_branding',
       'item_stock_cd_public', 'idx_catalog_items_grupo_pai', 'idx_catalog_setores_grupo',
       'item_fiscal_data_tenant_gtin_key', 'idx_item_images_item',
       'idx_item_stock_by_location_location', 'idx_stock_movements_item',
       'idx_stock_movements_ref', 'idx_stock_movements_tenant'
     ]);
  if v_existentes is not null then
    raise exception 'PREFLIGHT 4 FALHOU: já existem no schema public: %', v_existentes;
  end if;

  if to_regtype('public.sales_channel') is not null then
    raise exception 'PREFLIGHT 5 FALHOU: o tipo public.sales_channel já existe';
  end if;

  select string_agg(p.proname, ', ' order by p.proname)
    into v_existentes
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace
     and p.proname in ('ean_dv_valido', 'item_fiscal_data_define_tenant',
                       'item_stock_by_location_mesma_empresa', 'stock_movements_immutable',
                       'register_stock_movement', 'resolve_price');
  if v_existentes is not null then
    raise exception 'PREFLIGHT 6 FALHOU: funções já existem: %', v_existentes;
  end if;

  select string_agg(policyname, ', ' order by policyname)
    into v_existentes
    from pg_policies
   where schemaname = 'storage' and tablename = 'objects' and policyname like 'varejo_produtos_%';
  if v_existentes is not null then
    raise exception 'PREFLIGHT 7 FALHOU: policies do bucket já existem: %', v_existentes;
  end if;

  if exists (select 1 from storage.buckets where id = 'produtos') then
    raise notice 'PREFLIGHT AVISO: o bucket produtos já existe; a 0073 não o altera (on conflict do nothing)';
  end if;

  raise notice 'PREFLIGHT 0073 OK';
end;
$$;
