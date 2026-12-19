-- PREFLIGHT 0079 · M56 · SYNC-NDP-01 · Estoque por local com baixa automática + view com security_invoker
-- Somente leitura. Rodar antes de aplicar 0079 (estado: 0072 a 0078 aplicadas).
-- Sem exceção = pronto para aplicar. O SELECT do fim mostra o que o alinhamento vai mexer.

do $$
begin
  if current_setting('server_version_num')::int < 150000 then
    raise exception 'PREFLIGHT 1 FALHOU: security_invoker em view pede PostgreSQL 15 ou mais novo (está %)', current_setting('server_version');
  end if;
  if to_regprocedure('public.register_stock_movement(uuid, text, integer, text, uuid, text, uuid)') is null then
    raise exception 'PREFLIGHT 2 FALHOU: register_stock_movement da 0073 ausente';
  end if;
  if to_regprocedure('public.varejo_preparar_empresa(uuid)') is null then
    raise exception 'PREFLIGHT 3 FALHOU: varejo_preparar_empresa da 0078 ausente (aplicar 0078 antes)';
  end if;
  if to_regclass('public.item_stock_cd_public') is null
     or not exists (select 1 from information_schema.columns
                     where table_schema = 'public' and table_name = 'item_stock_cd_public' and column_name = 'tenant_id') then
    raise exception 'PREFLIGHT 4 FALHOU: view item_stock_cd_public da 0073 (com tenant_id) ausente';
  end if;
  if to_regprocedure('public.estoque_local_aplicar_movimento()') is not null
     or to_regprocedure('public.estoque_local_para_ledger()') is not null then
    raise exception 'PREFLIGHT 5 FALHOU: funções da 0079 já existem (0079 já aplicada?)';
  end if;
  if exists (select 1 from pg_trigger
              where tgname in ('trg_stock_movements_espelho_local', 'trg_item_stock_by_location_ledger')
                and not tgisinternal) then
    raise exception 'PREFLIGHT 6 FALHOU: gatilhos da 0079 já existem';
  end if;
  raise notice 'PREFLIGHT 0079 OK: pode aplicar';
end;
$$;

-- Para conferir antes (não muda nada): por empresa, locais e itens que o alinhamento vai mexer.
with soma as (
  select l.tenant_id, s.item_id, sum(s.stock_on_hand)::integer as total
    from public.item_stock_by_location s
    join public.stock_locations l on l.id = s.location_id
   group by l.tenant_id, s.item_id
)
select t.nome as empresa,
       (select count(*) from public.stock_locations l where l.tenant_id = t.id) as locais,
       (select count(*) from soma so left join public.item_stock i on i.item_id = so.item_id
         where so.tenant_id = t.id and so.total - coalesce(i.stock_on_hand, 0) <> 0) as itens_ledger_diferente_dos_locais,
       (select count(*) from public.item_stock i
         where i.tenant_id = t.id and i.stock_on_hand > 0
           and not exists (select 1 from public.item_stock_by_location s where s.item_id = i.item_id)) as itens_so_no_ledger_vao_para_loja
  from public.tenants t
 where exists (select 1 from public.stock_locations l where l.tenant_id = t.id)
 order by t.nome;
