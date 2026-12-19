-- ConnectionCyber — M56 SYNC-NDP-02 — testes pgTAP da 0080 (cliente de e-mail, NDP 0064)
-- Executar em banco local descartável, depois de aplicar 0072 a 0080:
--   supabase test db supabase/tests/0080_m56_sync_ndp_email_cliente.test.sql
-- Todo dado sintético fica nesta transação e é descartado no rollback.
-- Confere:
--   1) mensagem de empresa sem conta cria a conta "empresa" com o endereço da mensagem;
--   2) pasta padrão: enviada -> Enviados, recebida -> Entrada, rascunho -> Rascunhos;
--   3) regras: remetente > domínio (com subdomínio) > assunto; spam; sem curinga no domínio;
--   4) pastas: ciclo recusado, mãe de outra conta recusada, apagar pasta devolve à Entrada;
--   5) dedupe da chegada por conta;
--   6) RLS: master vê tudo, gerente vê dono/chave, gerente sem chave e outra empresa não veem.

begin;

set local role postgres;

create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions, pgtap;

select plan(22);

insert into auth.users (id, email, aud, role) values
  ('d0800000-0000-4000-8000-0000000000d1', 'master-d@teste0080.test', 'authenticated', 'authenticated'),
  ('d0800000-0000-4000-8000-0000000000d2', 'gerente-d@teste0080.test', 'authenticated', 'authenticated'),
  ('d0800000-0000-4000-8000-0000000000d3', 'gerente2-d@teste0080.test', 'authenticated', 'authenticated'),
  ('e0800000-0000-4000-8000-0000000000e1', 'master-e@teste0080.test', 'authenticated', 'authenticated');

insert into public.tenants (id, nome, slug, vertical, ativo) values
  ('d0800000-0000-4000-8000-00000000000d', 'Empresa 0080 D', 'm56-0080-d', 'varejo', true),
  ('e0800000-0000-4000-8000-00000000000e', 'Empresa 0080 E', 'm56-0080-e', 'varejo', true);

insert into public.varejo_profiles (tenant_id, user_id, email, role, status) values
  ('d0800000-0000-4000-8000-00000000000d', 'd0800000-0000-4000-8000-0000000000d1', 'master-d@teste0080.test', 'master', 'ativo'),
  ('d0800000-0000-4000-8000-00000000000d', 'd0800000-0000-4000-8000-0000000000d2', 'gerente-d@teste0080.test', 'gerente', 'ativo'),
  ('d0800000-0000-4000-8000-00000000000d', 'd0800000-0000-4000-8000-0000000000d3', 'gerente2-d@teste0080.test', 'gerente', 'ativo'),
  ('e0800000-0000-4000-8000-00000000000e', 'e0800000-0000-4000-8000-0000000000e1', 'master-e@teste0080.test', 'master', 'ativo');

-- 1) a primeira mensagem cria a conta "empresa"
insert into public.email_messages (id, tenant_id, direction, status, from_email, to_emails, subject, external_message_id)
values ('d0800000-0000-4000-8000-000000000101', 'd0800000-0000-4000-8000-00000000000d', 'inbound', 'received',
        'cliente@fora.test', '["Loja D <loja@empresad.test>"]', 'Olá', 'm-1@fora');

select is(
  (select address from public.email_accounts where tenant_id = 'd0800000-0000-4000-8000-00000000000d' and kind = 'empresa'),
  'loja@empresad.test', 'mensagem sem conta cria a conta empresa com o endereço de destino');

select is(
  (select a.kind from public.email_messages m join public.email_accounts a on a.id = m.account_id
    where m.id = 'd0800000-0000-4000-8000-000000000101'),
  'empresa', 'a mensagem entra na conta empresa da própria empresa');

-- 2) pasta padrão
insert into public.email_messages (id, tenant_id, direction, status, from_email, subject) values
  ('d0800000-0000-4000-8000-000000000102', 'd0800000-0000-4000-8000-00000000000d', 'outbound', 'queued', 'loja@empresad.test', 'Pedido'),
  ('d0800000-0000-4000-8000-000000000103', 'd0800000-0000-4000-8000-00000000000d', 'outbound', 'draft', 'loja@empresad.test', 'Rascunho');

select is((select folder from public.email_messages where id = 'd0800000-0000-4000-8000-000000000101'), 'inbox', 'recebida vai para a Entrada');
select is((select folder from public.email_messages where id = 'd0800000-0000-4000-8000-000000000102'), 'sent', 'enviada vai para Enviados');
select is((select folder from public.email_messages where id = 'd0800000-0000-4000-8000-000000000103'), 'drafts', 'rascunho (status draft) vai para Rascunhos');
select is((select count(*)::int from public.email_accounts where tenant_id = 'd0800000-0000-4000-8000-00000000000d'), 1,
  'continua uma conta só (a empresa não duplica)');

-- 3) regras de chegada
insert into public.email_folders (id, tenant_id, account_id, name)
select 'd0800000-0000-4000-8000-000000000201', tenant_id, id, 'Fornecedores'
  from public.email_accounts where tenant_id = 'd0800000-0000-4000-8000-00000000000d' and kind = 'empresa';
insert into public.email_folders (id, tenant_id, account_id, parent_id, name)
select 'd0800000-0000-4000-8000-000000000202', tenant_id, account_id, id, 'Papel'
  from public.email_folders where id = 'd0800000-0000-4000-8000-000000000201';

insert into public.email_rules (tenant_id, account_id, match_type, pattern, action, folder_id)
select a.tenant_id, a.id, v.tipo, v.padrao, v.acao, v.pasta::uuid
  from public.email_accounts a
 cross join (values
   ('dominio', 'spam.test', 'spam', null),
   ('remetente', 'amigo@spam.test', 'pasta', 'd0800000-0000-4000-8000-000000000202'),
   ('assunto', 'cotação', 'pasta', 'd0800000-0000-4000-8000-000000000201'),
   ('dominio', 'a%', 'spam', null)
 ) v(tipo, padrao, acao, pasta)
 where a.tenant_id = 'd0800000-0000-4000-8000-00000000000d' and a.kind = 'empresa';

insert into public.email_messages (id, tenant_id, direction, status, from_email, subject, external_message_id) values
  ('d0800000-0000-4000-8000-000000000111', 'd0800000-0000-4000-8000-00000000000d', 'inbound', 'received', 'x@mail.spam.test', 'Oferta', 'm-11'),
  ('d0800000-0000-4000-8000-000000000112', 'd0800000-0000-4000-8000-00000000000d', 'inbound', 'received', 'amigo@spam.test', 'Oi', 'm-12'),
  ('d0800000-0000-4000-8000-000000000113', 'd0800000-0000-4000-8000-00000000000d', 'inbound', 'received', 'z@abc.test', 'Nova Cotação de papel', 'm-13'),
  ('d0800000-0000-4000-8000-000000000114', 'd0800000-0000-4000-8000-00000000000d', 'inbound', 'received', 'z@naospam.test', 'Oi', 'm-14');

select is((select folder from public.email_messages where id = 'd0800000-0000-4000-8000-000000000111'), 'spam',
  'regra de domínio pega subdomínio e manda para Spam');
select is((select folder_id from public.email_messages where id = 'd0800000-0000-4000-8000-000000000112'),
  'd0800000-0000-4000-8000-000000000202'::uuid, 'regra de remetente vence a de domínio');
select is((select folder_id from public.email_messages where id = 'd0800000-0000-4000-8000-000000000113'),
  'd0800000-0000-4000-8000-000000000201'::uuid, 'regra de assunto ignora maiúsculas');
select is((select folder from public.email_messages where id = 'd0800000-0000-4000-8000-000000000114'), 'inbox',
  'domínio parecido (naospam.test) e "a%" não casam: sem curinga');

-- 4) pastas
select throws_ok(
  $$update public.email_folders set parent_id = 'd0800000-0000-4000-8000-000000000202'
     where id = 'd0800000-0000-4000-8000-000000000201'$$,
  '23514', null, 'pasta não fica dentro da própria filha (ciclo)');

insert into public.email_accounts (id, tenant_id, kind, address, owner_user_id)
values ('d0800000-0000-4000-8000-000000000301', 'd0800000-0000-4000-8000-00000000000d', 'gmail', 'gerente.d@gmail.test',
        'd0800000-0000-4000-8000-0000000000d2');

select throws_ok(
  $$insert into public.email_folders (tenant_id, account_id, parent_id, name)
    values ('d0800000-0000-4000-8000-00000000000d', 'd0800000-0000-4000-8000-000000000301',
            'd0800000-0000-4000-8000-000000000201', 'Errada')$$,
  '23514', null, 'pasta-mãe de outra conta é recusada');

delete from public.email_folders where id = 'd0800000-0000-4000-8000-000000000201';

select is((select folder || coalesce(folder_id::text, '') from public.email_messages where id = 'd0800000-0000-4000-8000-000000000112'),
  'inbox', 'apagar a pasta (e a subpasta) devolve as mensagens para a Entrada');
select is((select count(*)::int from public.email_rules r join public.email_accounts a on a.id = r.account_id
            where a.tenant_id = 'd0800000-0000-4000-8000-00000000000d' and r.action = 'pasta'), 0,
  'regras das pastas apagadas saem junto');

-- 5) dedupe por conta
insert into public.email_messages (tenant_id, account_id, direction, status, from_email, subject, external_message_id)
values ('d0800000-0000-4000-8000-00000000000d', 'd0800000-0000-4000-8000-000000000301', 'inbound', 'received',
        'cliente@fora.test', 'Olá', 'm-1@fora');
select is((select count(*)::int from public.email_messages where external_message_id = 'm-1@fora'), 2,
  'a mesma mensagem pode chegar em duas contas');
select throws_ok(
  $$insert into public.email_messages (tenant_id, account_id, direction, status, from_email, subject, external_message_id)
    values ('d0800000-0000-4000-8000-00000000000d', 'd0800000-0000-4000-8000-000000000301', 'inbound', 'received',
            'cliente@fora.test', 'Olá', 'm-1@fora')$$,
  '23505', null, 'mas não duas vezes na mesma conta');

-- 6) RLS da caixa
insert into public.email_account_access (tenant_id, account_id, user_id)
select tenant_id, id, 'd0800000-0000-4000-8000-0000000000d3'
  from public.email_accounts where tenant_id = 'd0800000-0000-4000-8000-00000000000d' and kind = 'empresa';

create temp table rls_0080 (pessoa text, empresa_d int, gmail_d int) on commit drop;
grant all on rls_0080 to authenticated;

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"d0800000-0000-4000-8000-0000000000d1","role":"authenticated"}', true),
       set_config('request.jwt.claim.sub', 'd0800000-0000-4000-8000-0000000000d1', true); -- auth.uid() novo e antigo
insert into rls_0080 select 'master', count(*) filter (where account_id <> 'd0800000-0000-4000-8000-000000000301'),
  count(*) filter (where account_id = 'd0800000-0000-4000-8000-000000000301') from public.email_messages
  where tenant_id = 'd0800000-0000-4000-8000-00000000000d';
select set_config('request.jwt.claims', '{"sub":"d0800000-0000-4000-8000-0000000000d2","role":"authenticated"}', true),
       set_config('request.jwt.claim.sub', 'd0800000-0000-4000-8000-0000000000d2', true); -- auth.uid() novo e antigo
insert into rls_0080 select 'dono', count(*) filter (where account_id <> 'd0800000-0000-4000-8000-000000000301'),
  count(*) filter (where account_id = 'd0800000-0000-4000-8000-000000000301') from public.email_messages
  where tenant_id = 'd0800000-0000-4000-8000-00000000000d';
select set_config('request.jwt.claims', '{"sub":"d0800000-0000-4000-8000-0000000000d3","role":"authenticated"}', true),
       set_config('request.jwt.claim.sub', 'd0800000-0000-4000-8000-0000000000d3', true); -- auth.uid() novo e antigo
insert into rls_0080 select 'chave', count(*) filter (where account_id <> 'd0800000-0000-4000-8000-000000000301'),
  count(*) filter (where account_id = 'd0800000-0000-4000-8000-000000000301') from public.email_messages
  where tenant_id = 'd0800000-0000-4000-8000-00000000000d';
select set_config('request.jwt.claims', '{"sub":"e0800000-0000-4000-8000-0000000000e1","role":"authenticated"}', true),
       set_config('request.jwt.claim.sub', 'e0800000-0000-4000-8000-0000000000e1', true); -- auth.uid() novo e antigo
insert into rls_0080 select 'outra', count(*), 0 from public.email_messages
  where tenant_id = 'd0800000-0000-4000-8000-00000000000d';
reset role;
set local role postgres;

select is((select empresa_d || '/' || gmail_d from rls_0080 where pessoa = 'master'), '7/1', 'master vê todas as contas da empresa');
select is((select empresa_d || '/' || gmail_d from rls_0080 where pessoa = 'dono'), '0/1', 'gerente dono vê só a conta dele (sem chave da empresa)');
select is((select empresa_d || '/' || gmail_d from rls_0080 where pessoa = 'chave'), '7/0', 'gerente com chave vê a conta empresa e não a do colega');
select is((select empresa_d from rls_0080 where pessoa = 'outra'), 0, 'master de outra empresa não vê nada');
select ok(not public.email_pode_ver_conta('d0800000-0000-4000-8000-000000000301'), 'sem sessão, ninguém vê conta');
select is((select count(*)::int from public.email_messages where status = 'draft'
            and tenant_id = 'd0800000-0000-4000-8000-00000000000d'), 1, 'status draft gravado');

select * from finish();
rollback;
