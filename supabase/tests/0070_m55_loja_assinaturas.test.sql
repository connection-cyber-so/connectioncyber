-- TESTES 0070 · M55 · Loja ConnectionCyber (assinaturas)
-- Rodar no staging DEPOIS de aplicar 0070. Tudo dentro de begin/rollback: nada fica gravado.
-- Fixtures sintéticas (@example.invalid), nunca dado real.
-- O teste completo (18 casos) roda no CI em PGlite: apps/loja/tests-db/loja-0070.test.mjs.
-- Este arquivo confere o mesmo contrato no Postgres real do Supabase (RLS, grants, gatilho 0045).

begin;
set local role postgres;

insert into auth.users (id, aud, role, email, encrypted_password, raw_app_meta_data, raw_user_meta_data, created_at, updated_at) values
 ('7a550000-0000-4000-8000-00000000000a', 'authenticated', 'authenticated', 'm55-cliente-a@example.invalid', '',
  '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"M55 Cliente A","role":"admin"}'::jsonb, now(), now()),
 ('7a550000-0000-4000-8000-00000000000b', 'authenticated', 'authenticated', 'm55-cliente-b@example.invalid', '',
  '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"M55 Cliente B"}'::jsonb, now(), now()),
 ('7a550000-0000-4000-8000-0000000000ad', 'authenticated', 'authenticated', 'm55-admin@example.invalid', '',
  '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"M55 Admin"}'::jsonb, now(), now());
-- public.users vem do gatilho handle_new_user (0045).
insert into public.user_roles (user_id, role_id)
select '7a550000-0000-4000-8000-0000000000ad', id from public.roles where nome = 'admin';

-- 1) Fluxo do servidor (como o webhook e o painel usam).
do $$
declare
  v_a uuid := '7a550000-0000-4000-8000-00000000000a';
  v_b uuid := '7a550000-0000-4000-8000-00000000000b';
  v_adm uuid := '7a550000-0000-4000-8000-0000000000ad';
  v_sub uuid;
  v_ate timestamptz;
  v_caught text;
begin
  if not exists (select 1 from public.users where id = v_a and nome = 'M55 Cliente A') then
    raise exception 'FALHA 1A: cadastro não criou public.users';
  end if;
  if public.loja_usuario_eh_admin(v_a) then
    raise exception 'FALHA 1B: metadado role=admin virou admin';
  end if;
  if not public.loja_usuario_eh_admin(v_adm) then
    raise exception 'FALHA 1C: admin de user_roles não reconhecido';
  end if;

  insert into public.loja_subscriptions (owner_user_id, preapproval_id, plan, cycle, amount_cents)
  values (v_b, 'm55-pre-b', 'negocio', 'mensal', 14900) returning id into v_sub;

  perform public.loja_registrar_pagamento('m55-pre-b', 'm55-pay-1', 'approved', 14900, '2026-12-02T12:00:00Z');
  perform public.loja_registrar_pagamento('m55-pre-b', 'm55-pay-1', 'approved', 14900, '2026-12-02T12:00:00Z');
  select paid_until into v_ate from public.loja_subscriptions where id = v_sub;
  if v_ate is distinct from '2027-01-02T12:00:00Z'::timestamptz then
    raise exception 'FALHA 1D: paid_until % (esperado 2027-01-02, uma vez só)', v_ate;
  end if;

  v_caught := null;
  begin
    perform public.loja_conceder_acesso(v_b, 'pdv-adega', 'assinatura', v_sub, null, 'teste', v_a);
  exception when others then v_caught := sqlerrm;
  end;
  if v_caught is distinct from 'sem_permissao' then raise exception 'FALHA 1E: não-admin concedeu (%)', v_caught; end if;

  perform public.loja_conceder_acesso(v_b, 'pdv-adega', 'assinatura', v_sub, null, 'assinatura paga', v_adm);
  if not exists (
    select 1 from public.loja_entitlements
    where owner_user_id = v_b and product_slug = 'pdv-adega' and valid_until = v_ate and status = 'ativo'
  ) then
    raise exception 'FALHA 1F: direito não herdou o prazo pago';
  end if;

  perform public.loja_registrar_pagamento('m55-pre-b', 'm55-pay-1', 'refunded', 14900, null);
  if exists (select 1 from public.loja_entitlements where owner_user_id = v_b and status = 'ativo') then
    raise exception 'FALHA 1G: estorno não revogou o direito';
  end if;

  v_caught := null;
  begin
    delete from auth.users where id = v_b;
  exception when restrict_violation or foreign_key_violation then v_caught := 'bloqueado';
  end;
  if v_caught is distinct from 'bloqueado' then raise exception 'FALHA 1H: conta com pagamento foi apagada'; end if;
end
$$;

-- 2) Cliente A logado: não vê nada de B, não escreve, não chama função de servidor.
select set_config('request.jwt.claims', '{"role":"authenticated","sub":"7a550000-0000-4000-8000-00000000000a"}', true);
select set_config('request.jwt.claim.sub', '7a550000-0000-4000-8000-00000000000a', true);
set local role authenticated;

do $$
begin
  if exists (select 1 from public.loja_subscriptions)
     or exists (select 1 from public.loja_payments)
     or exists (select 1 from public.loja_entitlements) then
    raise exception 'FALHA 2A: cliente A vê dados de B';
  end if;
  if public.loja_eh_admin() then raise exception 'FALHA 2B: cliente A é admin'; end if;
  if public.loja_tem_acesso('pdv-adega') then raise exception 'FALHA 2C: cliente A tem acesso'; end if;

  begin
    insert into public.loja_entitlements (owner_user_id, product_slug, origin)
    values ('7a550000-0000-4000-8000-00000000000a', 'pdv-adega', 'cortesia');
    raise exception 'FALHA 2D: cliente gravou direito';
  exception when insufficient_privilege then null;
  end;
  begin
    perform 1 from public.loja_webhook_events;
    raise exception 'FALHA 2E: cliente leu webhooks';
  exception when insufficient_privilege then null;
  end;
  begin
    perform public.loja_sincronizar_assinatura('m55-pre-b', 'cancelled', null);
    raise exception 'FALHA 2F: cliente chamou função de servidor';
  exception when insufficient_privilege then null;
  end;
end
$$;

reset role;

-- 3) Anônimo: nenhuma tabela da loja.
select set_config('request.jwt.claims', '{"role":"anon"}', true);
select set_config('request.jwt.claim.sub', '', true);
set local role anon;

do $$
begin
  begin
    perform 1 from public.loja_subscriptions;
    raise exception 'FALHA 3A: anon leu assinaturas';
  exception when insufficient_privilege then null;
  end;
  begin
    perform public.loja_tem_acesso('pdv-adega');
    raise exception 'FALHA 3B: anon chamou loja_tem_acesso';
  exception when insufficient_privilege then null;
  end;
end
$$;

reset role;

-- 4) Estrutura: RLS em todas as tabelas, search_path vazio em todas as funções.
do $$
begin
  if exists (
    select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind = 'r' and c.relname like 'loja\_%' and not c.relrowsecurity
  ) then
    raise exception 'FALHA 4A: tabela loja_* sem RLS';
  end if;
  if exists (
    select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.proname like 'loja\_%'
      and coalesce(p.proconfig, '{}') <> array['search_path=""']
  ) then
    raise exception 'FALHA 4B: função loja_* sem search_path vazio';
  end if;
  raise notice 'TESTES 0070 PASSARAM';
end
$$;

rollback;
