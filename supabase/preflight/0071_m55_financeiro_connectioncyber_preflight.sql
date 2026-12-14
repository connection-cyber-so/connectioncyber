-- PREFLIGHT 0071 · M55-G3 · Financeiro da Connection Cyber
-- Somente leitura. Rodar antes de aplicar 0071 (estado 0070).
-- Sem exceção = pronto para aplicar.

do $$
begin
  if to_regprocedure('public.loja_usuario_eh_admin(uuid)') is null
     or to_regprocedure('public.loja_definir_updated_at()') is null
     or to_regclass('public.loja_subscriptions') is null
     or to_regclass('public.loja_payments') is null then
    raise exception 'PREFLIGHT 1 FALHOU: 0070 não aplicada';
  end if;
  if to_regclass('public.tenants') is null
     or not exists (select 1 from information_schema.columns
                    where table_schema = 'public' and table_name = 'tenants' and column_name = 'cnpj') then
    raise exception 'PREFLIGHT 2 FALHOU: public.tenants sem cnpj (0005)';
  end if;
  if exists (select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
             where n.nspname = 'public' and c.relname like 'cc\_fin\_%') then
    raise exception 'PREFLIGHT 3 FALHOU: objeto cc_fin_* já existe';
  end if;
  if exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
             where n.nspname = 'public' and (p.proname like 'cc\_%' or p.proname like 'loja\_painel\_%')) then
    raise exception 'PREFLIGHT 4 FALHOU: função cc_* ou loja_painel_* já existe';
  end if;
  raise notice 'PREFLIGHT 0071 OK';
end;
$$;
