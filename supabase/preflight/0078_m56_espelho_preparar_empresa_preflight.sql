-- PREFLIGHT 0078 · M56-G1 · Espelho NDP: preparar empresa
-- Somente leitura. Rodar antes de aplicar 0078 (estado 0072 a 0077 aplicadas).
-- Sem exceção = pronto para aplicar.

do $$
begin
  if to_regclass('public.customers') is null
     or not exists (select 1 from pg_attribute
                     where attrelid = 'public.customers'::regclass and attname = 'balcao' and not attisdropped) then
    raise exception 'PREFLIGHT 1 FALHOU: customers.balcao da 0072 ausente (aplicar 0072 antes)';
  end if;
  if not exists (select 1 from pg_constraint where conname = 'stock_locations_tenant_id_code_key' and contype = 'u') then
    raise exception 'PREFLIGHT 2 FALHOU: stock_locations sem unique (tenant_id, code) da 0073';
  end if;
  if to_regprocedure('public.seed_chart_of_accounts(uuid)') is null
     or to_regprocedure('public.seed_cost_centers(uuid)') is null then
    raise exception 'PREFLIGHT 3 FALHOU: seed_chart_of_accounts / seed_cost_centers da 0074 ausentes';
  end if;
  if (select count(*) from public.account_catalog) = 0 then
    raise exception 'PREFLIGHT 4 FALHOU: account_catalog vazio (a 0074 carrega 60 contas)';
  end if;
  if not exists (select 1 from pg_constraint where conname = 'club_plans_tenant_id_code_key' and contype = 'u')
     or not exists (select 1 from pg_constraint where conname = 'cobranca_reguas_tenant_id_dias_key' and contype = 'u')
     or not exists (select 1 from pg_constraint where conname = 'cart_recovery_rules_tenant_id_dias_key' and contype = 'u')
     or to_regclass('public.marketing_config') is null then
    raise exception 'PREFLIGHT 5 FALHOU: clube, régua, carrinho ou marketing_config da 0077 ausentes (aplicar 0077 antes)';
  end if;
  if to_regprocedure('public.varejo_preparar_empresa(uuid)') is not null then
    raise exception 'PREFLIGHT 6 FALHOU: varejo_preparar_empresa(uuid) já existe';
  end if;
  raise notice 'PREFLIGHT 0078 OK: pode aplicar';
end;
$$;
