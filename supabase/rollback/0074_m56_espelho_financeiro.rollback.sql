-- ROLLBACK 0074 · M56-G1 · Espelho NDP: financeiro
-- Só para banco local descartável ou TESTE antes da G4.
-- Recusa rodar se qualquer tabela da 0074 tiver linha. Exceção: account_catalog, que a
-- própria 0074 carrega (60 contas padrão); recusa se ela tiver conta fora dessas 60.
-- Exige que 0075 a 0078 já tenham sido desfeitas (elas dependem destas tabelas).

begin;

do $$
declare
  t text;
  v_qtd bigint;
begin
  foreach t in array array[
    'tenant_accounts', 'cost_centers', 'caixa_sessions', 'caixa_movements',
    'financial_titles', 'financial_installments', 'financial_settlements',
    'journal_entries', 'journal_entry_lines', 'expenses', 'bank_extratos', 'bank_linhas'
  ] loop
    if to_regclass('public.' || t) is not null then
      execute format('select count(*) from public.%I', t) into v_qtd;
      if v_qtd > 0 then
        raise exception 'ROLLBACK 0074 RECUSADO: public.% tem % linha(s). Exportar antes.', t, v_qtd;
      end if;
    end if;
  end loop;
  if to_regclass('public.account_catalog') is not null then
    select count(*) into v_qtd from public.account_catalog;
    if v_qtd <> 60 then
      raise exception 'ROLLBACK 0074 RECUSADO: account_catalog tem % contas (esperado 60). Exportar antes.', v_qtd;
    end if;
  end if;
end;
$$;

drop view if exists public.v_dre;

drop table if exists public.bank_linhas;
drop table if exists public.bank_extratos;
drop table if exists public.expenses;
drop table if exists public.journal_entry_lines;
drop table if exists public.journal_entries;
drop table if exists public.financial_settlements;
drop table if exists public.financial_installments;
drop table if exists public.financial_titles;
drop table if exists public.caixa_movements;
drop table if exists public.caixa_sessions;
drop table if exists public.cost_centers;
drop table if exists public.tenant_accounts;
drop table if exists public.account_catalog;

drop function if exists public.trg_post_settlement();
drop function if exists public.trg_post_expense();
drop function if exists public.post_settlement_accounting(uuid);
drop function if exists public.post_expense_accounting(uuid);
drop function if exists public.financial_settle(uuid, uuid, numeric, text, text, text);
drop function if exists public.journal_post(uuid, date, text, uuid, text, text, uuid, jsonb, text);
drop function if exists public.seed_cost_centers(uuid);
drop function if exists public.seed_chart_of_accounts(uuid);
drop function if exists public.journal_line_leaf_check();
drop function if exists public.journal_check_balance();
drop function if exists public.journal_lines_immutable();
drop function if exists public.journal_entries_immutable();
drop function if exists public.financial_settlements_immutable();
drop function if exists public.caixa_movements_immutable();

commit;
