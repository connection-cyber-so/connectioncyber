-- PREFLIGHT 0074 · M56-G1 · Espelho NDP: financeiro
-- Somente leitura. Rodar antes de aplicar 0074 (estado 0072 e 0073 aplicadas).
-- Sem exceção = pronto para aplicar.

do $$
declare
  v_existentes text;
begin
  if to_regprocedure('public.varejo_tem_papel(uuid,text[])') is null then
    raise exception 'PREFLIGHT 1 FALHOU: public.varejo_tem_papel não existe (aplicar 0072 antes)';
  end if;
  if to_regclass('public.catalog_items') is null then
    raise exception 'PREFLIGHT 2 FALHOU: public.catalog_items não existe (aplicar 0073 antes)';
  end if;
  if current_setting('server_version_num')::integer < 150000 then
    raise exception 'PREFLIGHT 3 FALHOU: Postgres % não aceita "on delete set null (coluna)"; precisa 15 ou mais',
      current_setting('server_version');
  end if;

  select string_agg(c.relname, ', ' order by c.relname)
    into v_existentes
    from pg_class c
   where c.relnamespace = 'public'::regnamespace
     and c.relname = any (array[
       'account_catalog', 'tenant_accounts', 'cost_centers', 'caixa_sessions',
       'caixa_movements', 'financial_titles', 'financial_installments',
       'financial_settlements', 'journal_entries', 'journal_entry_lines', 'expenses',
       'bank_extratos', 'bank_linhas', 'v_dre',
       'idx_tenant_accounts_tenant', 'caixa_sessions_one_open', 'idx_caixa_movements_session',
       'idx_financial_titles_status', 'idx_financial_installments_due',
       'idx_financial_settlements_inst', 'idx_journal_entries_mes', 'idx_journal_lines_conta',
       'idx_journal_lines_entry', 'idx_expenses_mes', 'idx_bank_linhas_mes',
       'idx_bank_linhas_status', 'uq_bank_linhas_fitid'
     ]);
  if v_existentes is not null then
    raise exception 'PREFLIGHT 4 FALHOU: já existem no schema public: %', v_existentes;
  end if;

  select string_agg(p.proname, ', ' order by p.proname)
    into v_existentes
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace
     and p.proname in ('caixa_movements_immutable', 'financial_settlements_immutable',
                       'journal_entries_immutable', 'journal_lines_immutable',
                       'journal_check_balance', 'journal_line_leaf_check',
                       'seed_chart_of_accounts', 'seed_cost_centers', 'journal_post',
                       'financial_settle', 'post_expense_accounting',
                       'post_settlement_accounting', 'trg_post_expense', 'trg_post_settlement');
  if v_existentes is not null then
    raise exception 'PREFLIGHT 5 FALHOU: funções já existem: %', v_existentes;
  end if;

  raise notice 'PREFLIGHT 0074 OK: pode aplicar';
end;
$$;
