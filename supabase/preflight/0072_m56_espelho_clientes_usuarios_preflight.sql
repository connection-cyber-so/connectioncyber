-- PREFLIGHT 0072 · M56-G1 · Espelho NDP: clientes e usuários
-- Somente leitura. Rodar antes de aplicar 0072 (estado 0071).
-- Sem exceção = pronto para aplicar.

do $$
declare
  v_existentes text;
begin
  if to_regclass('public.tenants') is null then
    raise exception 'PREFLIGHT 1 FALHOU: public.tenants não existe';
  end if;
  if to_regclass('auth.users') is null then
    raise exception 'PREFLIGHT 2 FALHOU: auth.users não existe';
  end if;

  select string_agg(c.relname, ', ' order by c.relname)
    into v_existentes
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public'
     and c.relname = any (array[
       'varejo_profiles', 'varejo_numeracao', 'customers', 'campaigns', 'addresses',
       'audit_log', 'sellers', 'corporate_accounts', 'corporate_buyers',
       'customers_um_balcao_por_empresa', 'idx_customers_tenant', 'idx_campaigns_tenant',
       'idx_addresses_user', 'idx_audit_log_tenant_created', 'idx_corporate_accounts_status',
       'idx_corporate_buyers_account', 'sellers_tenant_id_name_key', 'idx_sellers_tenant_ativo'
     ]);
  if v_existentes is not null then
    raise exception 'PREFLIGHT 3 FALHOU: já existem no schema public: %', v_existentes;
  end if;

  if exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
              where n.nspname = 'public'
                and p.proname in ('varejo_tem_papel', 'varejo_proximo_numero')) then
    raise exception 'PREFLIGHT 4 FALHOU: função varejo_tem_papel ou varejo_proximo_numero já existe';
  end if;

  raise notice 'PREFLIGHT 0072 OK';
end;
$$;
