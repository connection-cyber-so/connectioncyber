-- VERIFICAÇÃO PÓS-APLICAÇÃO 0073 · M56-G1 · Espelho NDP: catálogo e estoque
-- Somente leitura. Cada linha deve sair com ok = true.

with esperadas(nome) as (
  values ('catalog_items'), ('catalog_grupos'), ('catalog_setores'), ('item_commercial_data'),
         ('item_fiscal_data'), ('item_prices'), ('item_images'), ('stock_locations'), ('item_stock'),
         ('item_stock_public'), ('item_stock_by_location'), ('stock_movements'), ('tenant_branding')
)
select 'tabela ' || e.nome || ' existe com RLS' as checagem,
       coalesce(c.relrowsecurity, false) as ok
  from esperadas e
  left join pg_class c
    on c.relname = e.nome
   and c.relnamespace = 'public'::regnamespace
   and c.relkind = 'r'

union all
select '8 tabelas com tenant_id: FK para tenants com on delete restrict',
       count(*) = 8
  from pg_constraint k
  join pg_class c on c.oid = k.conrelid
 where c.relnamespace = 'public'::regnamespace
   and c.relname in ('catalog_items', 'catalog_grupos', 'catalog_setores', 'item_fiscal_data',
                     'item_images', 'stock_locations', 'item_stock', 'stock_movements')
   and k.contype = 'f'
   and k.confrelid = 'public.tenants'::regclass
   and k.confdeltype = 'r'

union all
select 'tenant_branding: FK para tenants com on delete restrict',
       exists (select 1 from pg_constraint k
                where k.conrelid = 'public.tenant_branding'::regclass and k.contype = 'f'
                  and k.confrelid = 'public.tenants'::regclass and k.confdeltype = 'r')

union all
select '5 FKs compostas (tenant_id, item/grupo) garantem a mesma empresa',
       count(*) = 5
  from pg_constraint k
 where k.contype = 'f'
   and k.conname in ('catalog_setores_grupo_mesma_empresa_fkey', 'item_fiscal_data_item_mesma_empresa_fkey',
                     'item_images_item_mesma_empresa_fkey', 'item_stock_item_mesma_empresa_fkey',
                     'stock_movements_item_mesma_empresa_fkey')

union all
select 'GTIN único por empresa (4.2) e sem índice de GTIN global',
       exists (select 1 from pg_indexes where schemaname = 'public' and indexname = 'item_fiscal_data_tenant_gtin_key'
                 and indexdef like '%(tenant_id, gtin)%')
       and not exists (select 1 from pg_indexes where schemaname = 'public' and indexname = 'item_fiscal_data_gtin_key')

union all
select 'gatilho de tenant em item_fiscal_data e imutabilidade de stock_movements',
       count(*) = 3
  from pg_trigger t
 where not t.tgisinternal
   and t.tgname in ('trg_item_fiscal_data_define_tenant', 'trg_stock_movements_immutable',
                    'trg_item_stock_by_location_mesma_empresa')

union all
select 'catalog_items.tamanho existe (D22)',
       exists (select 1 from information_schema.columns
                where table_schema = 'public' and table_name = 'catalog_items' and column_name = 'tamanho')

union all
select 'item_images aceita só posições 0 a 5 (D21)',
       exists (select 1 from pg_constraint where conname = 'item_images_position_check'
                 and pg_get_constraintdef(oid) like '%0%5%')

union all
select 'view item_stock_cd_public sem empresa fixa e com tenant_id',
       pg_get_viewdef('public.item_stock_cd_public'::regclass) not like '%00000000-0000-0000-0000-000000000001%'
       and exists (select 1 from information_schema.columns
                    where table_schema = 'public' and table_name = 'item_stock_cd_public' and column_name = 'tenant_id')

union all
select 'anon sem escrita em nenhuma tabela da 0073',
       not exists (
         select 1 from information_schema.role_table_grants
          where grantee = 'anon' and table_schema = 'public'
            and privilege_type in ('INSERT', 'UPDATE', 'DELETE', 'TRUNCATE')
            and table_name in ('catalog_items', 'catalog_grupos', 'catalog_setores', 'item_commercial_data',
                               'item_fiscal_data', 'item_prices', 'item_images', 'stock_locations', 'item_stock',
                               'item_stock_public', 'item_stock_by_location', 'stock_movements', 'tenant_branding',
                               'item_stock_cd_public'))

union all
select 'anon e authenticated sem leitura de item_fiscal_data e item_commercial_data (4.5)',
       not exists (
         select 1 from information_schema.role_table_grants
          where grantee in ('anon', 'authenticated') and table_schema = 'public'
            and table_name in ('item_fiscal_data', 'item_commercial_data'))

union all
select 'register_stock_movement só para service_role',
       not has_function_privilege('anon', 'public.register_stock_movement(uuid,text,integer,text,uuid,text,uuid)', 'execute')
       and not has_function_privilege('authenticated', 'public.register_stock_movement(uuid,text,integer,text,uuid,text,uuid)', 'execute')
       and has_function_privilege('service_role', 'public.register_stock_movement(uuid,text,integer,text,uuid,text,uuid)', 'execute')

union all
select '8 policies de equipe usam varejo_tem_papel',
       count(*) = 8
  from pg_policies
 where schemaname = 'public'
   and policyname like '%_equipe_le'
   and qual like '%varejo_tem_papel%'
   and tablename in ('catalog_items', 'catalog_grupos', 'item_images', 'item_prices', 'stock_locations',
                     'item_stock', 'item_stock_by_location', 'stock_movements')

union all
select 'nenhuma policy da 0073 lê profiles',
       not exists (
         select 1 from pg_policies
          where schemaname = 'public'
            and tablename in ('catalog_items', 'catalog_grupos', 'catalog_setores', 'item_prices', 'item_images',
                              'stock_locations', 'item_stock', 'item_stock_public', 'item_stock_by_location',
                              'stock_movements', 'tenant_branding')
            and (coalesce(qual, '') ~ '\mprofiles\M' or coalesce(with_check, '') ~ '\mprofiles\M'))

union all
select 'bucket produtos existe e 3 policies de escrita por empresa em storage.objects',
       exists (select 1 from storage.buckets where id = 'produtos')
       and (select count(*) from pg_policies
             where schemaname = 'storage' and tablename = 'objects'
               and policyname like 'varejo_produtos_equipe_%') = 3;
