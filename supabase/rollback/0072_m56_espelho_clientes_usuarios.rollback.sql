-- ROLLBACK 0072 · M56-G1 · Espelho NDP: clientes e usuários
-- Só para banco local descartável ou TESTE antes da G4.
-- Recusa rodar se qualquer tabela da 0072 tiver linha (pode ser dado de cliente).
-- Exige que 0073 a 0078 já tenham sido desfeitas (elas dependem destas tabelas).

begin;

do $$
declare
  t text;
  v_qtd bigint;
begin
  foreach t in array array[
    'varejo_profiles', 'varejo_numeracao', 'customers', 'campaigns', 'addresses',
    'audit_log', 'sellers', 'corporate_accounts', 'corporate_buyers'
  ] loop
    if to_regclass('public.' || t) is not null then
      execute format('select count(*) from public.%I', t) into v_qtd;
      if v_qtd > 0 then
        raise exception 'ROLLBACK 0072 RECUSADO: public.% tem % linha(s). Exportar antes.', t, v_qtd;
      end if;
    end if;
  end loop;
end;
$$;

-- A policy de leitura de corporate_accounts consulta corporate_buyers: sai antes das tabelas.
-- Só se a tabela existir: assim o rollback pode rodar de novo sem erro.
do $$
begin
  if to_regclass('public.corporate_accounts') is not null then
    drop policy if exists corporate_accounts_comprador_ou_gestao_le on public.corporate_accounts;
  end if;
end;
$$;
drop table if exists public.corporate_buyers;
drop table if exists public.corporate_accounts;
drop table if exists public.sellers;
drop table if exists public.audit_log;
drop table if exists public.addresses;
drop table if exists public.campaigns;
drop table if exists public.customers;
drop function if exists public.varejo_proximo_numero(uuid, text);
drop table if exists public.varejo_numeracao;
-- As policies de varejo_profiles usam varejo_tem_papel: a tabela sai antes da função.
drop table if exists public.varejo_profiles;
drop function if exists public.varejo_tem_papel(uuid, text[]);

commit;
