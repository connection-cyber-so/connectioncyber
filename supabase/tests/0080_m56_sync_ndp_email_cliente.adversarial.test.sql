-- ConnectionCyber — M56 SYNC-NDP-02 — testes ADVERSARIAIS da 0080 (cliente de e-mail)
-- Executar em banco local descartável, depois de aplicar 0072 a 0080. Tudo é desfeito no rollback.
-- Tenta misturar empresas e contas e chegar às tabelas novas sem ser service_role.

begin;

set local role postgres;

create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions, pgtap;

select plan(12);

insert into auth.users (id, email, aud, role) values
  ('f0800000-0000-4000-8000-0000000000f1', 'gerente-f@adv0080.test', 'authenticated', 'authenticated'),
  ('f0800000-0000-4000-8000-0000000000f9', 'gerente-g@adv0080.test', 'authenticated', 'authenticated');

insert into public.tenants (id, nome, slug, vertical, ativo) values
  ('f0800000-0000-4000-8000-00000000000f', 'Empresa 0080 F', 'm56-0080-f', 'varejo', true),
  ('f0800000-0000-4000-8000-000000000009', 'Empresa 0080 G', 'm56-0080-g', 'varejo', true);

insert into public.varejo_profiles (tenant_id, user_id, email, role, status) values
  ('f0800000-0000-4000-8000-00000000000f', 'f0800000-0000-4000-8000-0000000000f1', 'gerente-f@adv0080.test', 'gerente', 'ativo'),
  ('f0800000-0000-4000-8000-000000000009', 'f0800000-0000-4000-8000-0000000000f9', 'gerente-g@adv0080.test', 'gerente', 'ativo');

insert into public.email_accounts (id, tenant_id, kind, address) values
  ('f0800000-0000-4000-8000-000000000a0f', 'f0800000-0000-4000-8000-00000000000f', 'empresa', 'loja@f.test'),
  ('f0800000-0000-4000-8000-000000000a09', 'f0800000-0000-4000-8000-000000000009', 'empresa', 'loja@g.test'),
  ('f0800000-0000-4000-8000-000000000b0f', 'f0800000-0000-4000-8000-00000000000f', 'gmail', 'outra@f.test');

insert into public.email_folders (id, tenant_id, account_id, name) values
  ('f0800000-0000-4000-8000-000000000c09', 'f0800000-0000-4000-8000-000000000009', 'f0800000-0000-4000-8000-000000000a09', 'Pasta G'),
  ('f0800000-0000-4000-8000-000000000c0b', 'f0800000-0000-4000-8000-00000000000f', 'f0800000-0000-4000-8000-000000000b0f', 'Pasta do Gmail F');

insert into public.email_messages (id, tenant_id, direction, status, from_email, subject)
values ('f0800000-0000-4000-8000-000000000d0f', 'f0800000-0000-4000-8000-00000000000f', 'inbound', 'received', 'x@fora.test', 'Oi');

-- 1) mensagem da empresa F numa conta da empresa G
select throws_ok(
  $$insert into public.email_messages (tenant_id, account_id, direction, status, from_email)
    values ('f0800000-0000-4000-8000-00000000000f', 'f0800000-0000-4000-8000-000000000a09', 'inbound', 'received', 'x@fora.test')$$,
  '23503', null, 'mensagem não entra em conta de outra empresa');

-- 2) mover mensagem para pasta de outra conta (mesma empresa)
select throws_ok(
  $$update public.email_messages set folder = 'custom', folder_id = 'f0800000-0000-4000-8000-000000000c0b'
     where id = 'f0800000-0000-4000-8000-000000000d0f'$$,
  '23503', null, 'mensagem não vai para pasta de outra conta');

-- 3) pasta 'custom' sem pasta, ou pasta com folder normal
select throws_ok(
  $$update public.email_messages set folder = 'custom' where id = 'f0800000-0000-4000-8000-000000000d0f'$$,
  '23514', null, 'custom exige pasta');

-- 4) chave do master para pessoa de outra empresa
select throws_ok(
  $$insert into public.email_account_access (tenant_id, account_id, user_id)
    values ('f0800000-0000-4000-8000-00000000000f', 'f0800000-0000-4000-8000-000000000a0f', 'f0800000-0000-4000-8000-0000000000f9')$$,
  '23503', null, 'chave não vai para gestor de outra empresa');

-- 5) chave com tenant trocado (conta de G dita como de F)
select throws_ok(
  $$insert into public.email_account_access (tenant_id, account_id, user_id)
    values ('f0800000-0000-4000-8000-00000000000f', 'f0800000-0000-4000-8000-000000000a09', 'f0800000-0000-4000-8000-0000000000f1')$$,
  '23503', null, 'chave não aponta para conta de outra empresa');

-- 6) regra que manda para pasta de outra conta
select throws_ok(
  $$insert into public.email_rules (tenant_id, account_id, match_type, pattern, action, folder_id)
    values ('f0800000-0000-4000-8000-00000000000f', 'f0800000-0000-4000-8000-000000000a0f', 'assunto', 'x', 'pasta',
            'f0800000-0000-4000-8000-000000000c0b')$$,
  '23503', null, 'regra não usa pasta de outra conta');

-- 7) dono de conta de outra empresa
select throws_ok(
  $$insert into public.email_accounts (tenant_id, kind, address, owner_user_id)
    values ('f0800000-0000-4000-8000-00000000000f', 'gmail', 'invasor@f.test', 'f0800000-0000-4000-8000-0000000000f9')$$,
  '23503', null, 'dono da conta precisa ser da mesma empresa');

-- 8) segunda conta empresa
select throws_ok(
  $$insert into public.email_accounts (tenant_id, kind, address)
    values ('f0800000-0000-4000-8000-00000000000f', 'empresa', 'outra-loja@f.test')$$,
  '23505', null, 'só uma conta empresa por empresa');

-- 9) pasta numa conta de outra empresa
select throws_ok(
  $$insert into public.email_folders (tenant_id, account_id, name)
    values ('f0800000-0000-4000-8000-00000000000f', 'f0800000-0000-4000-8000-000000000a09', 'Invasão')$$,
  '23503', null, 'pasta não nasce em conta de outra empresa');

-- 10-12) sem ser service_role, nada nas tabelas novas
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"f0800000-0000-4000-8000-0000000000f1","role":"authenticated"}', true),
       set_config('request.jwt.claim.sub', 'f0800000-0000-4000-8000-0000000000f1', true);

select throws_ok($$select count(*) from public.email_accounts$$, '42501', null,
  'authenticated não lê email_accounts (credenciais cifradas)');
select throws_ok($$select public.email_conta_empresa('f0800000-0000-4000-8000-00000000000f', 'x@y.test')$$, '42501', null,
  'authenticated não cria conta empresa');

set local role anon;
select throws_ok($$select public.email_pode_ver_conta('f0800000-0000-4000-8000-000000000a0f')$$, '42501', null,
  'anon não chama a função da RLS');

reset role;
select * from finish();
rollback;
