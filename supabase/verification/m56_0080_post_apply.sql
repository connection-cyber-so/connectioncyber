-- VERIFICAÇÃO PÓS-APLICAÇÃO 0080 · M56 · SYNC-NDP-02
-- Somente leitura. Cada linha deve sair com ok = true.

select 'tabelas novas existem com RLS ligada e sem policy' as checagem,
       (select count(*) from pg_class c
         where c.oid in (to_regclass('public.email_accounts'), to_regclass('public.email_account_access'),
                         to_regclass('public.email_folders'), to_regclass('public.email_rules'))
           and c.relrowsecurity) = 4
       and not exists (select 1 from pg_policies where schemaname = 'public'
                          and tablename in ('email_accounts', 'email_account_access', 'email_folders', 'email_rules')) as ok

union all
select 'anon e authenticated sem acesso às tabelas novas',
       not exists (
         select 1 from unnest(array['public.email_accounts', 'public.email_account_access',
                                    'public.email_folders', 'public.email_rules']) t(tab)
                  cross join unnest(array['anon', 'authenticated']) r(papel)
          where has_table_privilege(r.papel, t.tab, 'select')
             or has_table_privilege(r.papel, t.tab, 'insert')
             or has_table_privilege(r.papel, t.tab, 'update')
             or has_table_privilege(r.papel, t.tab, 'delete'))

union all
select 'funções novas: security definer e search_path vazio',
       (select count(*) from pg_proc p
         where p.oid in (to_regprocedure('public.email_pode_ver_conta(uuid)'),
                         to_regprocedure('public.email_conta_empresa(uuid, text)'),
                         to_regprocedure('public.email_folders_conferir()'),
                         to_regprocedure('public.email_messages_antes_inserir()'),
                         to_regprocedure('public.email_folders_antes_apagar()'))
           and p.prosecdef and p.proconfig @> array['search_path=""']) = 5

union all
select 'anon não executa nenhuma função nova; authenticated só a da RLS',
       not has_function_privilege('anon', 'public.email_pode_ver_conta(uuid)', 'execute')
       and has_function_privilege('authenticated', 'public.email_pode_ver_conta(uuid)', 'execute')
       and not has_function_privilege('anon', 'public.email_conta_empresa(uuid, text)', 'execute')
       and not has_function_privilege('authenticated', 'public.email_conta_empresa(uuid, text)', 'execute')
       and not has_function_privilege('authenticated', 'public.email_endereco_de(text)', 'execute')

union all
select 'gatilhos ligados (mensagens e pastas)',
       (select count(*) from pg_trigger
         where tgname in ('trg_email_messages_antes_inserir', 'trg_email_folders_conferir', 'trg_email_folders_antes_apagar')
           and not tgisinternal and tgenabled = 'O') = 3

union all
select 'toda mensagem tem conta e pasta',
       not exists (select 1 from public.email_messages where account_id is null or folder is null)

union all
select 'conta da mensagem é da mesma empresa',
       not exists (select 1 from public.email_messages m
                     join public.email_accounts a on a.id = m.account_id
                    where a.tenant_id <> m.tenant_id)

union all
select 'no máximo uma conta empresa por empresa, e toda empresa com mensagem tem uma',
       not exists (select 1 from public.email_accounts where kind = 'empresa' group by tenant_id having count(*) > 1)
       and not exists (select 1 from public.email_messages m
                        where not exists (select 1 from public.email_accounts a
                                           where a.tenant_id = m.tenant_id and a.kind = 'empresa'))

union all
select 'sem o endereço fixo da Nuvem de Papel',
       not exists (select 1 from public.email_accounts where address ilike '%nuvemdepapel%')

union all
select 'policy da caixa trocada (caixa_le no lugar de gestao_le)',
       exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'email_messages'
                  and policyname = 'email_messages_caixa_le' and cmd = 'SELECT')
       and not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'email_messages'
                          and policyname = 'email_messages_gestao_le')

union all
select 'dedupe da chegada por conta e status draft aceito',
       pg_get_indexdef('public.uq_email_messages_dedupe_inbound'::regclass) like '%(account_id, external_message_id)%'
       and pg_get_constraintdef((select oid from pg_constraint where conname = 'email_messages_status_check'
                                    and conrelid = 'public.email_messages'::regclass)) like '%draft%'

union all
select 'FKs compostas (empresa e conta) nas tabelas novas e na mensagem',
       (select count(*) from pg_constraint
         where conname in ('email_account_access_conta_fkey', 'email_account_access_pessoa_fkey',
                           'email_folders_conta_fkey', 'email_folders_pai_fkey',
                           'email_rules_conta_fkey', 'email_rules_pasta_fkey',
                           'email_messages_conta_fkey', 'email_messages_pasta_fkey',
                           'email_accounts_dono_fkey')
           and contype = 'f' and array_length(conkey, 1) = 2) = 9
