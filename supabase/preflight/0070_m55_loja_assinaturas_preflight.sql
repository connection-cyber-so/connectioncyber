-- PREFLIGHT 0070 · M55 · Loja ConnectionCyber (assinaturas)
-- Somente leitura. Rodar antes de aplicar 0070 (estado 0069).
-- Sem exceção = pronto para aplicar.

do $$
begin
  if to_regclass('public.users') is null
     or to_regclass('public.roles') is null
     or to_regclass('public.user_roles') is null then
    raise exception 'PREFLIGHT 1 FALHOU: users/roles/user_roles ausente';
  end if;
  if not exists (select 1 from public.roles where nome = 'admin') then
    raise exception 'PREFLIGHT 2 FALHOU: papel admin ausente em public.roles';
  end if;
  if to_regprocedure('public.handle_new_user()') is null then
    raise exception 'PREFLIGHT 3 FALHOU: handle_new_user ausente (aplicar 0045 antes)';
  end if;
  if not exists (
    select 1 from pg_trigger
    where tgrelid = 'auth.users'::regclass and tgname = 'on_auth_user_created' and not tgisinternal
  ) then
    raise exception 'PREFLIGHT 4 FALHOU: trigger on_auth_user_created ausente';
  end if;
  if to_regclass('public.loja_subscriptions') is not null
     or to_regclass('public.loja_payments') is not null
     or to_regclass('public.loja_entitlements') is not null
     or to_regclass('public.loja_webhook_events') is not null
     or to_regclass('public.loja_audit_logs') is not null then
    raise exception 'PREFLIGHT 5 FALHOU: tabela loja_* já existe';
  end if;
  if exists (
    select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.proname like 'loja\_%'
  ) then
    raise exception 'PREFLIGHT 6 FALHOU: função loja_* já existe';
  end if;
  if exists (
    select 1 from auth.users u where not exists (select 1 from public.users w where w.id = u.id)
  ) then
    raise notice 'PREFLIGHT 7: há auth.users sem public.users (rodar o reparo da 0045 antes do 1º teste da loja)';
  end if;
  raise notice 'PREFLIGHT 0070 OK';
end
$$;
