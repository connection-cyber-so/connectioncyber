-- VERIFICAÇÃO PÓS-APLICAÇÃO 0074 · M56-G1 · Espelho NDP: financeiro
-- Somente leitura. Cada linha deve sair com ok = true.

with esperadas(nome) as (
  values ('account_catalog'), ('tenant_accounts'), ('cost_centers'), ('caixa_sessions'),
         ('caixa_movements'), ('financial_titles'), ('financial_installments'),
         ('financial_settlements'), ('journal_entries'), ('journal_entry_lines'),
         ('expenses'), ('bank_extratos'), ('bank_linhas')
)
select 'tabela ' || e.nome || ' existe com RLS' as checagem,
       coalesce(c.relrowsecurity, false) as ok
  from esperadas e
  left join pg_class c
    on c.relname = e.nome
   and c.relnamespace = 'public'::regnamespace
   and c.relkind = 'r'

union all
select '12 tabelas com tenant_id: FK para tenants com on delete restrict',
       count(*) = 12
  from pg_constraint k
  join pg_class c on c.oid = k.conrelid
 where c.relnamespace = 'public'::regnamespace
   and c.relname in ('tenant_accounts', 'cost_centers', 'caixa_sessions', 'caixa_movements',
                     'financial_titles', 'financial_installments', 'financial_settlements',
                     'journal_entries', 'journal_entry_lines', 'expenses', 'bank_extratos', 'bank_linhas')
   and k.contype = 'f'
   and k.confrelid = 'public.tenants'::regclass
   and k.confdeltype = 'r'

union all
select '7 FKs internas compostas (pai da mesma empresa)',
       count(*) = 7
  from pg_constraint k
 where k.contype = 'f'
   and k.connamespace = 'public'::regnamespace
   and k.conname in ('caixa_movements_sessao_mesma_empresa_fkey',
                     'financial_installments_titulo_mesma_empresa_fkey',
                     'financial_settlements_parcela_mesma_empresa_fkey',
                     'journal_entries_centro_mesma_empresa_fkey',
                     'journal_entry_lines_lancamento_mesma_empresa_fkey',
                     'expenses_centro_mesma_empresa_fkey',
                     'bank_linhas_extrato_mesma_empresa_fkey')
   and array_length(k.conkey, 1) = 2

union all
select 'caixa_sessions aceita FK composta (tenant_id, id) para a 0075',
       exists (select 1 from pg_constraint
                where conname = 'caixa_sessions_tenant_id_id_key' and contype = 'u')

union all
select 'um caixa aberto por empresa (indice unico parcial)',
       exists (select 1 from pg_indexes
                where schemaname = 'public' and indexname = 'caixa_sessions_one_open'
                  and indexdef ilike '%unique%' and indexdef ilike '%aberto%')

union all
select 'account_catalog: 60 contas, 39 aceitam lancamento',
       (select count(*) = 60 and count(*) filter (where aceita_lancamento) = 39
          from public.account_catalog)

union all
select 'tenant_accounts e cost_centers sem carga (fica para a 0078)',
       not exists (select 1 from public.tenant_accounts)
   and not exists (select 1 from public.cost_centers)

union all
select 'v_dre roda com quem consulta (security_invoker)',
       coalesce((select 'security_invoker=true' = any (c.reloptions)
                   from pg_class c
                  where c.relname = 'v_dre' and c.relnamespace = 'public'::regnamespace
                    and c.relkind = 'v'), false)

union all
select '13 policies de leitura nas tabelas da 0074',
       count(*) = 13
  from pg_policies
 where schemaname = 'public'
   and tablename in ('account_catalog', 'tenant_accounts', 'cost_centers', 'caixa_sessions',
                     'caixa_movements', 'financial_titles', 'financial_installments',
                     'financial_settlements', 'journal_entries', 'journal_entry_lines',
                     'expenses', 'bank_extratos', 'bank_linhas')
   and cmd = 'SELECT'

union all
select '12 policies de equipe usam varejo_tem_papel e nenhuma usa profiles',
       count(*) filter (where qual ilike '%varejo_tem_papel%') = 12
   and count(*) filter (where qual ilike '%profiles%') = 0
  from pg_policies
 where schemaname = 'public'
   and tablename in ('tenant_accounts', 'cost_centers', 'caixa_sessions',
                     'caixa_movements', 'financial_titles', 'financial_installments',
                     'financial_settlements', 'journal_entries', 'journal_entry_lines',
                     'expenses', 'bank_extratos', 'bank_linhas')

union all
select 'anon sem leitura em nada do financeiro',
       not bool_or(has_table_privilege('anon', ('public.' || t)::regclass, 'SELECT'))
  from unnest(array['account_catalog', 'tenant_accounts', 'cost_centers', 'caixa_sessions',
                    'caixa_movements', 'financial_titles', 'financial_installments',
                    'financial_settlements', 'journal_entries', 'journal_entry_lines',
                    'expenses', 'bank_extratos', 'bank_linhas', 'v_dre']) t

union all
select 'authenticated so le (sem insert, update, delete)',
       not bool_or(has_table_privilege('authenticated', ('public.' || t)::regclass, 'INSERT, UPDATE, DELETE, TRUNCATE'))
  from unnest(array['account_catalog', 'tenant_accounts', 'cost_centers', 'caixa_sessions',
                    'caixa_movements', 'financial_titles', 'financial_installments',
                    'financial_settlements', 'journal_entries', 'journal_entry_lines',
                    'expenses', 'bank_extratos', 'bank_linhas', 'v_dre']) t

union all
select '14 funcoes da 0074 com search_path vazio',
       count(*) = 14
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('caixa_movements_immutable', 'financial_settlements_immutable',
                     'journal_entries_immutable', 'journal_lines_immutable',
                     'journal_check_balance', 'journal_line_leaf_check',
                     'seed_chart_of_accounts', 'seed_cost_centers', 'journal_post',
                     'financial_settle', 'post_expense_accounting',
                     'post_settlement_accounting', 'trg_post_expense', 'trg_post_settlement')
   and p.proconfig @> array['search_path=""']

union all
select 'nenhuma funcao da 0074 executavel por anon ou authenticated',
       not bool_or(has_function_privilege('anon', p.oid, 'EXECUTE')
                or has_function_privilege('authenticated', p.oid, 'EXECUTE'))
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('caixa_movements_immutable', 'financial_settlements_immutable',
                     'journal_entries_immutable', 'journal_lines_immutable',
                     'journal_check_balance', 'journal_line_leaf_check',
                     'seed_chart_of_accounts', 'seed_cost_centers', 'journal_post',
                     'financial_settle', 'post_expense_accounting',
                     'post_settlement_accounting', 'trg_post_expense', 'trg_post_settlement')

union all
select 'financial_settle recebe p_tenant (sem empresa fixa)',
       to_regprocedure('public.financial_settle(uuid,uuid,numeric,text,text,text)') is not null

union all
select 'nenhuma funcao da 0074 com a empresa fixa 0001 ou dado da NDP',
       not exists (
         select 1 from pg_proc p
          where p.pronamespace = 'public'::regnamespace
            and p.proname in ('seed_chart_of_accounts', 'seed_cost_centers', 'journal_post',
                              'financial_settle', 'post_expense_accounting', 'post_settlement_accounting')
            and (p.prosrc like '%00000000-0000-0000-0000-000000000001%' or p.prosrc ilike '%nuvemdepapel%'))

union all
select '8 gatilhos do financeiro (6 comuns + 2 de lancamento automatico)',
       count(*) = 8
  from pg_trigger g
  join pg_class c on c.oid = g.tgrelid
 where c.relnamespace = 'public'::regnamespace
   and not g.tgisinternal
   and g.tgname in ('trg_caixa_movements_immutable', 'trg_financial_settlements_immutable',
                    'trg_journal_entries_immutable', 'trg_journal_lines_immutable',
                    'trg_journal_line_leaf', 'trg_journal_balance',
                    'trg_post_expense_accounting', 'trg_post_settlement_accounting');
